# OpenClaw 记忆压缩（Compaction）实现分析

> 基于最新版源码阅读整理，覆盖完整压缩流水线。

---

## 一、整体架构

压缩系统采用**两层入口**设计，上层负责排队和引擎分发，下层执行实际压缩：

```
/compact 命令 或 自动溢出触发
        │
        ▼
compactEmbeddedPiSession()              ← 外层：Lane 排队 + Context Engine 分发
  │
  ├── resolveContextEngine()            ← 解析使用哪个引擎
  │     │
  │     ├── 第三方引擎 → engine.compact()    （自定义实现）
  │     │
  │     └── legacy 内置引擎 → delegateCompactionToRuntime()
  │                                          │
  │                                          ▼
  └───────────────────────► compactEmbeddedPiSessionDirect()  ← 内层：实际压缩
```

**关键源码**：

- 外层入口：`src/agents/pi-embedded-runner/compact.ts:1126`
- 内层实现：`src/agents/pi-embedded-runner/compact.ts:384`
- 压缩算法：`src/agents/compaction.ts`
- 安全超时：`src/agents/pi-embedded-runner/compaction-safety-timeout.ts`
- Context Engine 委托：`src/context-engine/delegate.ts`

---

## 二、核心压缩算法

**关键源码**：`src/agents/compaction.ts`

### 2.1 常量定义

```typescript
const BASE_CHUNK_RATIO = 0.4; // 基础分块比率
const MIN_CHUNK_RATIO = 0.15; // 最低分块比率
const SAFETY_MARGIN = 1.2; // 20% token 估算安全缓冲
const SUMMARIZATION_OVERHEAD_TOKENS = 4096; // 摘要 prompt 本身的 token 开销
const DEFAULT_PARTS = 2; // 默认分 2 块
```

### 2.2 分块策略

**按 token 份额切分**（`splitMessagesByTokenShare`）：

```
输入：[msg1, msg2, msg3, msg4, msg5, msg6]  总计 12000 tokens
分块数：2
目标：每块 6000 tokens

输出：
  chunk1: [msg1, msg2, msg3]  ≈ 6000 tokens
  chunk2: [msg4, msg5, msg6]  ≈ 6000 tokens
```

实现逻辑：贪心累积，当当前块累积 token 超过 `totalTokens / parts` 时切分。

**自适应分块比率**（`computeAdaptiveChunkRatio`）：

```typescript
// 如果平均消息 > 10% 上下文窗口 → 动态缩小比率
const safeAvgTokens = avgTokens * SAFETY_MARGIN;
const avgRatio = safeAvgTokens / contextWindow;

if (avgRatio > 0.1) {
  const reduction = Math.min(avgRatio * 2, BASE_CHUNK_RATIO - MIN_CHUNK_RATIO);
  return Math.max(MIN_CHUNK_RATIO, BASE_CHUNK_RATIO - reduction);
}
return BASE_CHUNK_RATIO; // 0.4
```

用途：当消息体积很大时（如大量工具结果），自动缩小分块，避免单块超过模型上下文。

**按最大 token 切分**（`chunkMessagesByMaxTokens`）：

```typescript
const effectiveMax = Math.max(1, Math.floor(maxTokens / SAFETY_MARGIN));
// 贪心累积，超过 effectiveMax 就切分
// 单条消息超过上限时也强制切分
```

### 2.3 安全清洗

```typescript
export function estimateMessagesTokens(messages: AgentMessage[]): number {
  // SECURITY: toolResult.details 可能包含不可信/冗长的载荷，永远不送入 LLM
  const safe = stripToolResultDetails(messages);
  return safe.reduce((sum, message) => sum + estimateTokens(message), 0);
}
```

所有进入摘要流程的消息都先经过 `stripToolResultDetails()` 清洗。

### 2.4 超大消息检测

```typescript
export function isOversizedForSummary(msg: AgentMessage, contextWindow: number): boolean {
  const tokens = estimateCompactionMessageTokens(msg) * SAFETY_MARGIN;
  return tokens > contextWindow * 0.5; // 单条消息超过 50% 上下文窗口
}
```

---

## 三、分阶段摘要流程

### 3.1 总体流程（`summarizeInStages`）

```
输入消息
    │
    ├── 消息 < 4 条 或 总 token ≤ maxChunkTokens
    │       → 直接走 summarizeWithFallback（单次摘要）
    │
    └── 消息 ≥ 4 条 且 总 token > maxChunkTokens
            │
            ▼
        splitMessagesByTokenShare(messages, parts=2)
            │
            ▼
        对每个分块独立调用 summarizeWithFallback
            │
            ▼
        将所有分块摘要作为"消息"传入
        用 MERGE_SUMMARIES_INSTRUCTIONS 合并
            │
            ▼
        返回最终合并摘要
```

### 3.2 三级降级（`summarizeWithFallback`）

```
第一级：完整摘要
  summarizeChunks(所有消息)
      │
      ├── 成功 → 返回
      │
      └── 失败
            │
            ▼
第二级：过滤超大消息后摘要
  过滤掉 isOversizedForSummary() 的消息
  summarizeChunks(小消息)
  + 附加 "[Large assistant (~12K tokens) omitted from summary]"
      │
      ├── 成功 → 返回拼接结果
      │
      └── 失败
            │
            ▼
第三级：纯文本兜底
  "Context contained N messages (M oversized). Summary unavailable due to size limits."
```

### 3.3 摘要生成（`summarizeChunks`）

```typescript
for (const chunk of chunks) {
  summary = await retryAsync(
    () =>
      generateSummary(
        chunk, // 当前块消息
        model, // 摘要模型（可独立配置）
        reserveTokens, // 预留 token
        apiKey,
        signal,
        instructions, // 标识符保留 + 自定义指令
        summary, // 上一块的摘要（累积式）
      ),
    {
      attempts: 3, // 3 次重试
      minDelayMs: 500, // 最短 500ms
      maxDelayMs: 5000, // 最长 5s
      jitter: 0.2, // 20% 抖动
      shouldRetry: (
        err, // AbortError 不重试
      ) => !(err instanceof Error && err.name === "AbortError"),
    },
  );
}
```

注意：多块摘要是**串行累积**的，每块摘要时会带上前一块的 summary 作为上下文。

### 3.4 摘要指令

**合并摘要指令**（`MERGE_SUMMARIES_INSTRUCTIONS`）：

```
Merge these partial summaries into a single cohesive summary.

MUST PRESERVE:
- Active tasks and their current status (in-progress, blocked, pending)
- Batch operation progress (e.g., '5/17 items completed')
- The last thing the user requested and what was being done about it
- Decisions made and their rationale
- TODOs, open questions, and constraints
- Any commitments or follow-ups promised

PRIORITIZE recent context over older history. The agent needs to know
what it was doing, not just what was discussed.
```

**标识符保留指令**（`identifierPolicy: "strict"`，默认）：

```
Preserve all opaque identifiers exactly as written (no shortening or reconstruction),
including UUIDs, hashes, IDs, tokens, API keys, hostnames, IPs, ports, URLs, and file names.
```

支持三种策略：

- `strict`（默认）：严格保留所有标识符
- `custom`：用户自定义保留规则
- `off`：不做特殊保留

---

## 四、完整执行流水线

`compactEmbeddedPiSessionDirect`（`compact.ts:384-1119`）是实际执行压缩的核心函数，
共 735 行，流程如下：

### 4.1 模型解析

```typescript
// 优先使用配置的独立压缩模型
const compactionModelOverride = config?.agents?.defaults?.compaction?.model?.trim();

if (compactionModelOverride) {
  // 支持 "provider/model" 格式，如 "openrouter/anthropic/claude-sonnet-4-5"
  // 如果 provider 变了，清除主 auth profile 避免发错凭据
  if (provider !== params.provider) {
    authProfileId = undefined;
  }
} else {
  // 使用 agent 的主模型
  provider = params.provider ?? DEFAULT_PROVIDER;
  modelId = params.model ?? DEFAULT_MODEL;
}
```

### 4.2 认证 + 环境准备

```
getApiKeyForModel()
    → prepareProviderRuntimeAuth()
        → resolveSandboxContext()
            → fs.mkdir(workspace)
                → ensureSessionHeader()
```

### 4.3 会话加载与清洗

```
acquireSessionWriteLock()              // PID 文件锁
    → repairSessionFileIfNeeded()      // 修复损坏 JSONL
        → prewarmSessionFile()         // 预热 OS page cache（45s TTL）
            → SessionManager.open()
                → sanitizeSessionHistory()     // 清洗无效消息
                    → validateGeminiTurns()    // Gemini 格式校验
                        → validateAnthropicTurns() // Anthropic 格式校验
                            → limitHistoryTurns()          // 截断到 N 轮
                                → sanitizeToolUseResultPairing()  // 修复孤儿 tool_result
```

### 4.4 Hook 触发

压缩前后各触发两类 hook：

```typescript
// 压缩前
triggerInternalHook("session", "compact:before", sessionKey, {
  sessionId,
  messageCount,
  tokenCount,
  messageCountOriginal,
  tokenCountOriginal,
});
hookRunner.runBeforeCompaction({ messageCount, tokenCount }, hookCtx);

// 压缩后
triggerInternalHook("session", "compact:after", sessionKey, {
  sessionId,
  messageCount,
  tokenCount,
  compactedCount,
  summaryLength,
  tokensBefore,
  tokensAfter,
  firstKeptEntryId,
});
hookRunner.runAfterCompaction({ messageCount, tokenCount, compactedCount, sessionFile }, hookCtx);
```

### 4.5 执行压缩（带安全超时）

```typescript
const result = await compactWithSafetyTimeout(
  () => session.compact(customInstructions),
  compactionTimeoutMs, // 默认 900_000ms（15 分钟）
  {
    abortSignal: params.abortSignal,
    onCancel: () => session.abortCompaction(),
  },
);
```

超时机制：

- 使用 `withTimeout` + `AbortSignal` 双保险
- 超时时调用 `session.abortCompaction()` 中止 LLM 调用
- 支持外部 AbortSignal 提前取消

### 4.6 后处理

```typescript
// 通知 transcript 变更（触发 UI 刷新等）
emitSessionTranscriptUpdate(sessionFile);

// 同步 session 索引到 memory search（如果开启了 session memory）
syncPostCompactionSessionMemory({
  mode: "async" | "await" | "off", // 默认 async
});
```

### 4.7 Token 健全性检查

```typescript
// 压缩后估算 token
let tokensAfter = session.messages.reduce((sum, msg) => sum + estimateTokens(msg), 0);

// 健全性检查：如果压缩后 token 比压缩前还多，说明估算有误
const sanityCheckBaseline = observedTokenCount ?? fullSessionTokensBefore;
if (tokensAfter > sanityCheckBaseline * 1.1) {
  tokensAfter = undefined; // 丢弃不可信的估算
}
```

---

## 五、外层入口：Lane 排队 + Context Engine 分发

`compactEmbeddedPiSession`（`compact.ts:1126-1252`）处理并发控制和引擎分发：

```typescript
// 双层 Lane 排队：session lane → global lane
enqueueCommandInLane(sessionLane, () =>
  enqueueGlobal(async () => {
    const contextEngine = await resolveContextEngine(config);

    // 解析 token budget
    const ceCtxInfo = resolveContextWindowInfo({ ... });

    // 调用 Context Engine 的 compact()
    const result = await contextEngine.compact({
      sessionId, sessionKey, sessionFile,
      tokenBudget: ceCtxInfo.tokens,
      currentTokenCount,
      customInstructions,
      force: trigger === "manual",
      runtimeContext: params,
    });

    // 如果引擎自己管压缩（ownsCompaction），手动触发后处理
    if (engineOwnsCompaction && result.ok && result.compacted) {
      await runPostCompactionSideEffects({ ... });
    }

    return result;
  })
);
```

关键点：

- **双层 Lane**：先进入 session lane（同一会话串行），再进入 global lane（全局串行），避免死锁
- **Context Engine 分发**：legacy 引擎最终走 `compactEmbeddedPiSessionDirect`，第三方引擎走自己的实现
- **Hook 包装**：无论哪个引擎，before/after hook 都会触发

---

## 六、历史裁剪辅助（`pruneHistoryForContextShare`）

用于在摘要前裁剪过长历史到 token 预算内：

```
输入：messages + maxContextTokens + maxHistoryShare(默认 0.5)
budgetTokens = maxContextTokens × 0.5

while (estimateTokens(messages) > budgetTokens) {
    splitMessagesByTokenShare(messages, 2)
    丢弃第一块（最旧的）
    修复孤儿 tool_result（repairToolUseResultPairing）
    记录丢弃统计
}

输出：{
    messages,          // 保留的消息
    droppedMessagesList, // 被丢弃的消息（可用于摘要）
    droppedChunks,     // 丢弃了几块
    droppedMessages,   // 丢弃了几条
    droppedTokens,     // 丢弃了多少 token
    keptTokens,        // 保留了多少 token
    budgetTokens       // 预算是多少
}
```

---

## 七、安全机制汇总

| 机制                | 源码位置                             | 作用                                                 |
| ------------------- | ------------------------------------ | ---------------------------------------------------- |
| **安全超时**        | `compaction-safety-timeout.ts`       | 默认 15 分钟，可配置 `compaction.timeoutSeconds`     |
| **AbortSignal**     | `compaction-safety-timeout.ts:62-74` | 支持外部取消，调用 `session.abortCompaction()`       |
| **会话写锁**        | `session-write-lock.ts`              | PID 锁防止并发压缩同一会话                           |
| **Lane 队列**       | `compact.ts:1126-1252`               | session lane + global lane 双层排队防死锁            |
| **toolResult 清洗** | `compaction.ts:72-76`                | `stripToolResultDetails()` 永远不把 details 送入 LLM |
| **孤儿修复**        | `session-transcript-repair.ts`       | 截断后修复 tool_use/tool_result 配对，防止 API 报错  |
| **降级摘要**        | `compaction.ts:264-331`              | 三级降级：完整 → 过滤超大 → 纯文本兜底               |
| **Token 健全性**    | `compact.ts:1015-1021`               | 压缩后 token > before\*1.1 则丢弃估算                |
| **重试**            | `compaction.ts:235-254`              | 3 次重试，500-5000ms 退避 + 20% 抖动                 |
| **JSONL 修复**      | `session-file-repair.ts`             | 压缩前自动修复损坏的会话文件                         |
| **Page cache 预热** | `session-manager-cache.ts`           | 45s TTL 预热，避免冷读                               |

---

## 八、配置项

```jsonc
{
  "agents": {
    "defaults": {
      "compaction": {
        // 独立压缩模型（不用主模型压缩）
        "model": "openrouter/anthropic/claude-sonnet-4-5",

        // 标识符保留策略：strict | custom | off
        "identifierPolicy": "strict",
        "identifierInstructions": "自定义保留规则...",

        // 超时（秒）
        "timeoutSeconds": 900,

        // 压缩后是否同步 session memory 索引
        "postIndexSync": "async", // async | await | off

        // Memory Flush（压缩前记忆沉淀）
        "memoryFlush": {
          "enabled": true,
          "softThresholdTokens": 4000,
          "forceFlushTranscriptBytes": "2mb",
          "systemPrompt": "...",
          "prompt": "...",
        },

        // 预留 token 下限
        "reserveTokensFloor": 20000,
      },
      // 上下文窗口上限
      "contextTokens": 128000,
    },
  },
}
```

---

## 九、与 Memory Flush 的协作

压缩前，系统会先检查是否需要 Memory Flush：

```
会话 token 接近阈值
        │
        ▼
shouldRunMemoryFlush()
  totalTokens ≥ contextWindow - reserveTokensFloor - softThresholdTokens(4000)
        │
        ├── 否 → 直接压缩
        │
        └── 是 → 触发静默 Memory Flush
                  │
                  ▼
              Agent 将重要信息追加写入 memory/YYYY-MM-DD.md
              （对用户不可见，返回 NO_REPLY）
                  │
                  ▼
              标记 memoryFlushCompactionCount = compactionCount
              （本周期不再重复 flush）
                  │
                  ▼
              执行 Compaction
```

这确保了压缩前，重要信息已经沉淀到长期记忆中，不会因为摘要压缩而丢失。

---

## 十、设计亮点

1. **分阶段摘要**：先分块独立摘要，再合并，避免单次 LLM 调用超限
2. **三级降级**：完整 → 过滤超大 → 纯文本兜底，确保压缩永远不会彻底失败
3. **独立压缩模型**：可配置专门的摘要模型，主模型小/本地时用更强模型压缩
4. **双层 Lane 排队**：session lane + global lane 防止并发死锁
5. **Context Engine 可插拔**：第三方引擎可通过 `delegateCompactionToRuntime` 选择性复用内置压缩
6. **Memory Flush 前置**：压缩前主动沉淀重要信息到长期记忆
7. **串行累积摘要**：多块摘要串行执行，每块带上前一块的 summary，保持上下文连贯
8. **Token 健全性检查**：压缩后 token 反增则丢弃估算，避免误导后续决策
