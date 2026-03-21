# OpenClaw 对话压缩深度剖析

> 覆盖压缩在 Run Loop 中的完整生命周期、三层触发机制、溢出恢复、工具结果截断、竞态处理等全部细节。

---

## 一、压缩在 Run Loop 中的位置

一次用户消息的处理是一个 **run loop**（`src/agents/pi-embedded-runner/run.ts:887`），压缩发生在多个时机：

```
用户消息到达
    │
    ▼
run loop 开始 (while(true))
    │
    ▼
┌─ runEmbeddedAttempt() ──────────────────────────────────┐
│                                                          │
│  ① Context Engine bootstrap（首次会话）                    │
│  ② 历史清洗 + 截断 + 格式校验                              │
│  ③ Context Engine assemble（组装上下文）                   │
│  ④ session.prompt()（发送给 LLM）                         │
│     ├── LLM 推理中，pi-coding-agent SDK 可能触发          │
│     │   SDK 级自动压缩（auto-compaction）                  │
│     │   → SDK 内部检测到 token 超限时自动触发              │
│     │   → 生成摘要替换旧历史                               │
│     │                                                    │
│  ⑤ 等待压缩完成（最多 60 秒聚合超时）                       │
│  ⑥ Context Engine afterTurn + ingest                     │
└──────────────────────────────────────────────────────────┘
    │
    ▼
检查 attempt 结果
    │
    ├── 正常完成 → 返回回复
    │
    ├── 上下文溢出错误 → 进入溢出恢复流程
    │
    └── 其他错误 → failover / 重试
```

**关键源码**：

- Run loop：`src/agents/pi-embedded-runner/run.ts:887`
- Attempt 执行：`src/agents/pi-embedded-runner/run/attempt.ts`
- 扩展注册：`src/agents/pi-embedded-runner/extensions.ts`
- 工具结果截断：`src/agents/pi-embedded-runner/tool-result-truncation.ts`

---

## 二、三层压缩触发机制

### 2.1 第一层：SDK 自动压缩（attempt 内部）

`pi-coding-agent` SDK 内部有自己的压缩逻辑。当 LLM 推理过程中检测到 token 接近上下文窗口时，SDK 自动触发压缩。

OpenClaw 通过 `extensions.ts` 注册 SDK 扩展来控制这个行为：

```typescript
// src/agents/pi-embedded-runner/extensions.ts:60-62
function resolveCompactionMode(cfg): "default" | "safeguard" {
  return cfg?.agents?.defaults?.compaction?.mode === "safeguard" ? "safeguard" : "default";
}
```

两种模式：

- **default**：SDK 内置压缩策略
- **safeguard**：注册 `compactionSafeguardExtension`，增加质量守护（检查压缩结果是否合理）

SDK 压缩完成后，attempt 通过 `compactionCount` 记录本次 attempt 内发生了多少次 SDK 压缩。

### 2.2 第二层：溢出恢复压缩（run loop 级）

当 attempt 返回**上下文溢出错误**时，run loop 执行四步恢复：

**关键源码**：`src/agents/pi-embedded-runner/run.ts:1050-1263`

```
上下文溢出错误
    │
    ▼
步骤 1：检测溢出来源
  isLikelyContextOverflowError(errorText)
  extractObservedOverflowTokenCount(errorText)
  - 从 promptError 检查（提交 prompt 时就失败了）
  - 从 assistantErrorText 检查（LLM 返回了错误）
  - 从错误信息中解析实际 token 数（用于精确压缩）
    │
    ▼
步骤 2：判断是否已经 SDK 自动压缩过
  hadAttemptLevelCompaction = attemptCompactionCount > 0
  │
  ├── 已经 SDK 压缩过但仍溢出
  │    → 不再额外压缩，直接重试 prompt
  │    → "context overflow persisted after in-attempt compaction"
  │
  └── SDK 没有压缩过
       │
       ▼
步骤 3：显式调用 Context Engine 压缩
  contextEngine.compact({
    tokenBudget: ctxInfo.tokens,
    currentTokenCount: observedOverflowTokens,  // 从错误信息解析
    force: true,
    compactionTarget: "budget",
    trigger: "overflow",
  })
  │
  ├── 压缩成功 → continue（重试 prompt）
  │
  └── 压缩失败
       │
       ▼
步骤 4：超大工具结果截断（最后手段）
  sessionLikelyHasOversizedToolResults()
  truncateOversizedToolResultsInSession()
  │
  ├── 截断成功 → continue（重试 prompt）
  │
  └── 截断失败 → 放弃
       → "Context overflow: prompt too large for the model."
```

**关键限制**：

```typescript
const MAX_OVERFLOW_COMPACTION_ATTEMPTS = 3;
```

溢出恢复最多压缩 3 次。计数器跨所有迭代共享，不会因截断重置（防止无限循环，OC-65）。

### 2.3 第三层：手动压缩（/compact 命令）

用户发送 `/compact` 时，走 `compactEmbeddedPiSession()`，通过 Lane 排队 + Context Engine 分发。

---

## 三、工具结果截断细节

**关键源码**：`src/agents/pi-embedded-runner/tool-result-truncation.ts`

### 3.1 阈值计算

```typescript
const MAX_TOOL_RESULT_CONTEXT_SHARE = 0.3; // 单个工具结果最多占 30% 上下文
const HARD_MAX_TOOL_RESULT_CHARS = 400_000; // 硬上限 400K 字符

function calculateMaxToolResultChars(contextWindowTokens: number): number {
  const maxTokens = Math.floor(contextWindowTokens * 0.3);
  const maxChars = maxTokens * 4; // ≈4 chars/token
  return Math.min(maxChars, 400_000);
}
```

示例：128K 上下文窗口 → `0.3 × 128K × 4 = 153,600` 字符上限。

### 3.2 智能截断策略（head + tail）

```
工具结果文本过长
    │
    ▼
检查尾部是否包含重要内容（hasImportantTail）
  检测关键词：error, exception, failed, fatal, traceback, panic
  检测结构：JSON 闭合 }, summary/result/total/complete
    │
    ├── 尾部重要 → head(70%) + "⚠️ middle omitted" + tail(30%, 最多 4K 字符)
    │    在换行符边界切割（lastIndexOf("\n")，≥80% 位置）
    │
    └── 尾部不重要 → 保留开头 + "⚠️ Content truncated"
         同样在换行符边界切割
```

截断后追加的提示：

```
⚠️ [Content truncated — original was too large for the model's context window.
The content above is a partial view. If you need more, request specific sections
or use offset/limit parameters to read smaller chunks.]
```

### 3.3 多文本块按比例分配

如果一个 toolResult 包含多个 text content block：

```typescript
// 按每个块的文本长度占总长度的比例分配预算
const blockShare = textBlock.text.length / totalTextChars;
const blockBudget = Math.max(minKeepChars + suffix.length, Math.floor(maxChars * blockShare));
```

### 3.4 会话级截断（持久化修改 JSONL）

```typescript
async function truncateOversizedToolResultsInSession(params) {
  // 1. 打开 SessionManager
  // 2. 遍历当前分支的所有 entry
  // 3. 找到所有超大 toolResult 的索引
  // 4. 从第一个超大 entry 的 parent 处 branch（创建新分支）
  // 5. 重新追加所有 entry：
  //    - 超大 toolResult → 截断后追加
  //    - compaction entry → 原样追加
  //    - thinking_level_change → 原样追加
  //    - model_change → 原样追加
  //    - branch_summary / label → 跳过（避免 ID 不一致）
  //    - 其他 → 原样追加
  // → 结果：会话文件被永久修改
}
```

### 3.5 内存级截断（不修改 JSONL）

```typescript
function truncateOversizedToolResultsInMessages(messages, contextWindowTokens) {
  // 遍历所有消息，只截断 toolResult 角色的消息
  // 返回新数组，不修改原数组
  // 用于 prompt 前的预防性保护
}
```

---

## 四、Context Engine 在 Attempt 中的完整生命周期

**关键源码**：`src/agents/pi-embedded-runner/run/attempt.ts`

```
attempt 开始
    │
    ▼
① bootstrap（仅首次，attempt.ts:1805-1815）
   contextEngine.bootstrap({ sessionId, sessionKey, sessionFile })
   → 引擎初始化，可导入历史上下文
   → 仅在 hadSessionFile && contextEngine.bootstrap 存在时调用
    │
    ▼
② assemble（每次 prompt 前，attempt.ts:2163-2189）
   contextEngine.assemble({
     sessionId, sessionKey,
     messages: activeSession.messages,
     tokenBudget
   })
   → 返回 { messages, estimatedTokens, systemPromptAddition? }
   → 如果返回的 messages !== 原始引用，替换 session 消息
   → 如果有 systemPromptAddition，prepend 到 system prompt
   → 失败时降级到 pipeline 原始消息
    │
    ▼
③ session.prompt()
   → LLM 推理 + 工具调用循环
   → SDK 可能触发自动压缩
    │
    ▼
④ 等待压缩完成（attempt.ts:2637-2668）
   waitForCompactionRetryWithAggregateTimeout({
     aggregateTimeoutMs: 60_000  // 60 秒
   })
   → 超时就使用压缩前的快照
    │
    ▼
⑤ afterTurn（attempt.ts:2732-2782）
   if (contextEngine.afterTurn) {
     contextEngine.afterTurn({
       sessionId, sessionKey, sessionFile,
       messages: messagesSnapshot,
       prePromptMessageCount,
       tokenBudget,
       runtimeContext
     })
   } else {
     // 降级：逐条 ingest 新消息
     newMessages = messagesSnapshot.slice(prePromptMessageCount)
     if (contextEngine.ingestBatch) {
       contextEngine.ingestBatch({ messages: newMessages })
     } else {
       for (msg of newMessages) contextEngine.ingest({ message: msg })
     }
   }
    │
    ▼
attempt 结束
```

---

## 五、压缩等待与超时的竞态处理

**关键源码**：`src/agents/pi-embedded-runner/run/attempt.ts:2615-2712`

### 5.1 快照拍摄的竞态保护

```typescript
// 问题：快照拍摄期间如果压缩正在运行，快照内容不可信
const wasCompactingBefore = activeSession.isCompacting;
const snapshot = activeSession.messages.slice();
const wasCompactingAfter = activeSession.isCompacting;

// 只有两次检查都是 false 才信任快照
const preCompactionSnapshot = wasCompactingBefore || wasCompactingAfter ? null : snapshot;
```

### 5.2 压缩等待

```typescript
const COMPACTION_RETRY_AGGREGATE_TIMEOUT_MS = 60_000;

const compactionRetryWait = yieldAborted
  ? { timedOut: false } // yield 已中止 → 跳过等待
  : await waitForCompactionRetryWithAggregateTimeout({
      waitForCompactionRetry,
      abortable,
      aggregateTimeoutMs: 60_000,
      isCompactionStillInFlight,
    });

if (compactionRetryWait.timedOut) {
  timedOutDuringCompaction = true;
  // 使用压缩前快照（如果可信）
}
```

### 5.3 cache-TTL 条目的插入保护

```typescript
// 问题：cache-TTL 条目插在压缩和下次 prompt 之间，会破坏
// prepareCompaction() 守护，导致双重压缩（#9282, #28491）

if (!timedOutDuringCompaction && !compactionOccurredThisAttempt) {
  if (shouldTrackCacheTtl) {
    appendCacheTtlTimestamp(sessionManager, { ... });
  }
}
// → 只在没有压缩发生时才追加 cache-TTL 时间戳
```

### 5.4 超时快照选择

```typescript
const snapshotSelection = selectCompactionTimeoutSnapshot({
  timedOutDuringCompaction,
  preCompactionSnapshot, // 压缩前的快照（可能为 null）
  preCompactionSessionId,
  currentSnapshot: activeSession.messages.slice(), // 当前状态
  currentSessionId: activeSession.sessionId,
});
// → 超时时优先使用压缩前快照，避免使用压缩中间态
```

---

## 六、压缩超时的宽限期机制

**关键源码**：`src/agents/pi-embedded-runner/run/attempt.ts:2322-2348`

```typescript
const compactionTimeoutMs = resolveCompactionTimeoutMs(params.config);
let compactionGraceUsed = false;

const scheduleAbortTimer = (delayMs, reason) => {
  setTimeout(() => {
    // 主超时到了，检查是否正在压缩
    if (reason === "initial" && activeSession.isCompacting && !compactionGraceUsed) {
      // 正在压缩 → 给一个压缩超时时间的宽限期
      compactionGraceUsed = true;
      scheduleAbortTimer(compactionTimeoutMs, "compaction-grace");
      return;
    }
    // 宽限期到了或不在压缩 → 真正中止
    runAbortController.abort();
  }, delayMs);
};
```

示例：

- 用户配置 run 超时 30 秒，压缩超时 15 分钟
- 30 秒到 → 检测到正在压缩 → 延长 15 分钟宽限
- 15 分钟宽限到 → 真正中止

---

## 七、压缩质量守护（safeguard 模式）

**关键源码**：`src/agents/pi-embedded-runner/extensions.ts:64-100`

```typescript
if (resolveCompactionMode(params.cfg) === "safeguard") {
  const qualityGuardCfg = compactionCfg?.qualityGuard;
  setCompactionSafeguardRuntime(sessionManager, {
    qualityGuard: qualityGuardCfg,
    contextWindowTokens,
  });
  factories.push(compactionSafeguardExtension);
}
```

safeguard 扩展在 SDK 压缩后做质量检查：

- 摘要是否过短（信息丢失过多）
- tool_result 裁剪是否合理
- 压缩后 token 是否真的减少了

已修复的 safeguard 相关 Bug：

- **#44133**：toolResult trim/prune 流程不稳定
- **#41981 / #42215**：无可摘要消息时 safeguard 进入取消死循环

---

## 八、Context Pruning（cache-ttl 模式）

与压缩不同，pruning 是**内存中操作**，不修改 JSONL。

**关键源码**：`src/agents/pi-embedded-runner/extensions.ts:30-58`

```typescript
if (raw?.mode === "cache-ttl" && isCacheTtlEligibleProvider(provider, modelId)) {
  setContextPruningRuntime(sessionManager, {
    settings,
    contextWindowTokens,
    isToolPrunable: makeToolPrunablePredicate(settings.tools),
    lastCacheTouchAt: readLastCacheTtlTimestamp(sessionManager),
  });
  return contextPruningExtension;
}
```

工作原理：

1. 每次 prompt 后记录 cache-TTL 时间戳到会话
2. 下次 prompt 前，pruning 扩展检查哪些工具结果已超过 TTL
3. 超过 TTL 的工具结果被**从内存中移除**（不影响 JSONL 文件）
4. 只对支持 prompt cache 的 provider 有效（Anthropic、部分 OpenAI 模型）

---

## 九、完整数据流时序图

```
时间 →

用户消息  ①写入JSONL  ②清洗截断  ③assemble  ④prompt()  ⑤SDK自动压缩?  ⑥等待压缩  ⑦afterTurn  ⑧检查结果
   │          │          │          │          │             │            │           │           │
   ▼          ▼          ▼          ▼          ▼             ▼            ▼           ▼           ▼
   ┌──────────┬──────────┬──────────┬──────────┬─────────────┬────────────┬───────────┬───────────┐
   │ persist  │ sanitize │ context  │ send to  │ SDK detects │ wait ≤60s  │ ingest    │ overflow? │
   │ to JSONL │ validate │ engine   │ LLM API  │ overflow →  │ for SDK    │ new msgs  │ → retry   │
   │          │ truncate │ assemble │          │ auto-compact│ compact    │ to engine │ → truncate│
   │          │ repair   │          │          │ (if needed) │ to finish  │           │ → give up │
   └──────────┴──────────┴──────────┴──────────┴─────────────┴────────────┴───────────┴───────────┘
                                                                                          │
                                                                            如果溢出 ─────┘
                                                                                │
                                                                    ┌──────────▼──────────┐
                                                                    │  溢出恢复循环(≤3次)  │
                                                                    │                     │
                                                                    │  1. 已SDK压缩?→重试  │
                                                                    │  2. 显式压缩 →重试   │
                                                                    │  3. 截断工具结果→重试 │
                                                                    │  4. 都失败 →报错     │
                                                                    └─────────────────────┘
```

---

## 十、关键数字汇总

| 参数                                    | 值             | 含义                          | 源码位置                         |
| --------------------------------------- | -------------- | ----------------------------- | -------------------------------- |
| `MAX_OVERFLOW_COMPACTION_ATTEMPTS`      | 3              | 溢出恢复最多压缩 3 次         | `run.ts:818`                     |
| `COMPACTION_RETRY_AGGREGATE_TIMEOUT_MS` | 60,000         | 等待 SDK 压缩完成最多 60 秒   | `attempt.ts:2624`                |
| `EMBEDDED_COMPACTION_TIMEOUT_MS`        | 900,000        | 单次压缩执行最多 15 分钟      | `compaction-safety-timeout.ts:4` |
| `BASE_CHUNK_RATIO`                      | 0.4            | 默认分块比率 40%              | `compaction.ts:12`               |
| `MIN_CHUNK_RATIO`                       | 0.15           | 最低分块比率 15%              | `compaction.ts:13`               |
| `SAFETY_MARGIN`                         | 1.2            | Token 估算安全缓冲 20%        | `compaction.ts:14`               |
| `SUMMARIZATION_OVERHEAD_TOKENS`         | 4,096          | 摘要 prompt 本身 token 开销   | `compaction.ts:133`              |
| `MAX_TOOL_RESULT_CONTEXT_SHARE`         | 0.3            | 单个工具结果最多占 30% 上下文 | `tool-result-truncation.ts:11`   |
| `HARD_MAX_TOOL_RESULT_CHARS`            | 400,000        | 工具结果硬上限 400K 字符      | `tool-result-truncation.ts:19`   |
| `MIN_KEEP_CHARS`                        | 2,000          | 截断最少保留 2K 字符          | `tool-result-truncation.ts:26`   |
| 摘要重试次数                            | 3              | 500-5000ms 退避 + 20% 抖动    | `compaction.ts:247-253`          |
| 质量检查                                | safeguard 模式 | 检查摘要长度、token 减少量    | `extensions.ts:72`               |

---

## 十一、压缩相关已修复 Bug 清单

| Bug ID              | 问题                                                           | 修复方式                                   |
| ------------------- | -------------------------------------------------------------- | ------------------------------------------ |
| **#15691 / #16095** | 压缩后残留孤儿 tool_result → API 报错 "unexpected tool_use_id" | 压缩后运行 `repairToolUseResultPairing()`  |
| **#41981 / #42215** | 无可摘要消息时 safeguard 取消死循环                            | 检查 `hasRealConversationContent` 后跳过   |
| **#44133**          | safeguard toolResult trim/prune 流程不稳定                     | 稳定化裁剪流程                             |
| **#40781**          | after_compaction hook 缺少 sessionFile 和 sessionKey           | 传递完整参数                               |
| **#44779**          | Context Engine sessionKey 兼容 — 旧版引擎不认识 sessionKey     | Proxy 自动降级                             |
| **#9282**           | cache-TTL 条目插在压缩后导致双重压缩                           | 压缩发生时不追加 cache-TTL                 |
| **#28491**          | 同上问题的另一触发路径                                         | 同上                                       |
| **#35074**          | 压缩期间 block reply 被阻塞，用户等待数分钟                    | 压缩等待前先 flush 缓冲的 block replies    |
| **OC-65**           | 截断后未重置压缩计数器导致无限循环                             | 截断不重置 overflowCompactionAttempts      |
| **#34019**          | Ollama "prompt too long" 未识别为上下文溢出                    | 添加到 `isLikelyContextOverflowError` 检测 |

---

## 十二、设计亮点

1. **三层渐进式压缩**：SDK 自动 → 显式溢出恢复 → 工具结果截断，逐层应对
2. **智能工具截断**：head+tail 策略保留错误信息和结构化尾部，在换行边界切割
3. **竞态安全**：双重 isCompacting 检查、快照可信性判断、cache-TTL 插入保护
4. **压缩宽限期**：主超时到达时如果正在压缩，自动延长一个压缩超时周期
5. **溢出 token 提取**：从 API 错误信息中解析实际 token 数，用于精确压缩
6. **全局计数器不重置**：溢出压缩计数器跨所有恢复手段共享，防止无限循环
7. **压缩前 flush 回复**：等待压缩前先把缓冲的 block replies 发出去，用户不用干等
