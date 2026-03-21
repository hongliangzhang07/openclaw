# OpenClaw 记忆与会话上下文系统设计分析

> 内部架构分析文档，基于源码阅读整理。

---

## 一、整体架构

系统由两个独立但协作的子系统组成：

```
┌─────────────────────────────────────────────────────────┐
│                     Agent Runtime                        │
│                                                          │
│  ┌────────────────┐   memory flush   ┌────────────────┐  │
│  │  Memory (长期)  │◄───────────────►│ Session (短期)  │  │
│  │                │                  │                 │  │
│  │ Markdown 文件   │                  │ JSONL 持久化    │  │
│  │ SQLite + 向量   │                  │ Compaction 压缩 │  │
│  │ 语义检索        │                  │ Pruning 剪枝    │  │
│  └────────────────┘                  └────────────────┘  │
└─────────────────────────────────────────────────────────┘
```

- **Memory**：持久化长期记忆，基于 Markdown 文件 + SQLite 向量索引，跨会话可召回
- **Session Context**：单次会话上下文，JSONL 格式存储完整对话历史，通过 compaction 压缩保持在模型上下文窗口内

两者通过 **memory flush** 机制在 compaction 前桥接：将即将被压缩的重要信息沉淀到长期记忆。

---

## 二、Memory 长期记忆系统

### 2.1 文件系统层

| 文件                   | 用途             | 加载时机                       |
| ---------------------- | ---------------- | ------------------------------ |
| `MEMORY.md`            | 策展长期记忆索引 | 仅私有会话加载，不在群组中加载 |
| `memory/YYYY-MM-DD.md` | 每日追加日志     | 会话启动时读取今天+昨天        |
| `memory/*.md`          | 主题化/常青笔记  | 按需通过 `memory_search` 检索  |

文件位于 workspace 目录下（默认 `~/.openclaw/workspace`）。

**关键源码**：`src/auto-reply/reply/memory-flush.ts:14`

```typescript
const MEMORY_FLUSH_TARGET_HINT =
  "Store durable memories only in memory/YYYY-MM-DD.md (create memory/ if needed).";
```

### 2.2 SQLite 索引层

数据库路径：`~/.openclaw/memory/<agentId>.sqlite`

**关键源码**：`src/memory/memory-schema.ts`

四张核心表：

```sql
-- 元数据
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);

-- 文件跟踪（路径、hash、修改时间、大小、来源）
CREATE TABLE files (
  path TEXT PRIMARY KEY, source TEXT NOT NULL DEFAULT 'memory',
  hash TEXT NOT NULL, mtime INTEGER NOT NULL, size INTEGER NOT NULL
);

-- 文本块 + embedding 向量
CREATE TABLE chunks (
  id TEXT PRIMARY KEY, path TEXT NOT NULL, source TEXT NOT NULL DEFAULT 'memory',
  start_line INTEGER NOT NULL, end_line INTEGER NOT NULL,
  hash TEXT NOT NULL, model TEXT NOT NULL, text TEXT NOT NULL,
  embedding TEXT NOT NULL, updated_at INTEGER NOT NULL
);

-- embedding 缓存（避免重复计算）
CREATE TABLE embedding_cache (
  provider TEXT NOT NULL, model TEXT NOT NULL, provider_key TEXT NOT NULL,
  hash TEXT NOT NULL, embedding TEXT NOT NULL, dims INTEGER,
  updated_at INTEGER NOT NULL,
  PRIMARY KEY (provider, model, provider_key, hash)
);
```

可选扩展：

- `chunks_fts`：FTS5 全文检索虚拟表
- `chunks_vec`：sqlite-vec 向量搜索虚拟表

### 2.3 Embedding 管道

**分块策略**：400 token/块，80 token 重叠

**支持的 embedding 提供者**（`src/memory/manager.ts`）：

| 提供者  | 默认模型                 | 说明                    |
| ------- | ------------------------ | ----------------------- |
| OpenAI  | `text-embedding-3-small` | 默认首选                |
| Gemini  | `gemini-embedding-001`   | 支持多模态（图片/音频） |
| Voyage  | `voyage-4-large`         |                         |
| Mistral | `mistral-embed`          |                         |
| Ollama  | `nomic-embed-text`       | 本地部署                |
| Local   | GGUF 模型                | 通过 node-llama-cpp     |

自动选择优先级：local（如果配置了） > openai > gemini > voyage > mistral

### 2.4 混合搜索流程

**关键源码**：`src/memory/search-manager.ts`

```
用户查询
    │
    ├──► BM25 关键词搜索 (FTS5)
    │       textScore = 1 / (1 + max(0, bm25Rank))
    │
    ├──► 向量语义搜索 (cosine similarity)
    │       vectorScore = cosineSim(query_embedding, chunk_embedding)
    │
    └──► 加权合并
            finalScore = vectorWeight × vectorScore + textWeight × textScore
                │
                ▼
         时间衰减 (Temporal Decay)
         decayedScore = score × e^(-λ × ageInDays)    λ = ln(2) / halfLifeDays
                │                                       默认 halfLife = 30天
                ▼
         MMR 去重 (Maximal Marginal Relevance)
         λ × relevance − (1−λ) × max_similarity         默认 λ = 0.7
                │
                ▼
           返回 Top-K 结果
```

### 2.5 Agent 工具接口

**关键源码**：`src/agents/tools/memory-tool.ts`

注册两个 agent-facing 工具：

```typescript
// 语义搜索
memory_search({ query: string, maxResults?: number, minScore?: number })
  → MemorySearchResult[] // { path, startLine, endLine, score, snippet, source }

// 按路径读取
memory_get({ path: string, from?: number, lines?: number })
  → { text: string, path: string }
```

### 2.6 QMD 后端（实验性）

配置 `memory.backend = "qmd"` 启用外部 QMD sidecar：

- BM25 + 向量 + 重排序
- 自动下载 GGUF 模型用于 reranking/query expansion
- 数据存储在 `~/.openclaw/agents/<agentId>/qmd/`
- 失败时自动降级到内置 SQLite 后端

---

## 三、Session Context 会话上下文系统

### 3.1 持久化存储

**存储格式**：JSONL（每行一条 JSON 消息）

```
~/.openclaw/agents/<agentId>/sessions/
├── sessions.json              # 会话元数据索引 (sessionKey → SessionEntry)
├── <sessionId>.jsonl          # 完整对话记录
└── <sessionId>-topic-<threadId>.jsonl  # Telegram topic 会话
```

**关键源码**：`src/config/sessions/types.ts`

SessionEntry 包含：sessionId、文件路径、token 计数、compaction 次数、spawn 关系等。

**安全机制**：

- **文件锁**（`src/agents/session-write-lock.ts`）：PID 锁防止并发写入
- **自动修复**（`src/agents/session-file-repair.ts`）：丢弃无效 JSON 行，创建备份

### 3.2 会话 Key 映射规则

| 来源                  | Key 格式                                    | 说明                 |
| --------------------- | ------------------------------------------- | -------------------- |
| DM (main)             | `agent:<agentId>:<mainKey>`                 | 所有 DM 共享一个会话 |
| DM (per-peer)         | `agent:<agentId>:direct:<peerId>`           | 按发送者隔离         |
| DM (per-channel-peer) | `agent:<agentId>:<channel>:direct:<peerId>` | 按频道+发送者隔离    |
| 群组                  | `agent:<agentId>:<channel>:group:<id>`      | 群组独立会话         |
| Cron                  | `cron:<job.id>`                             | 隔离                 |
| Webhook               | `hook:<uuid>`                               | 隔离                 |

### 3.3 上下文窗口管理

**关键源码**：`src/agents/context-window-guard.ts`

```typescript
const CONTEXT_WINDOW_HARD_MIN_TOKENS = 16_000; // 低于此值阻断
const CONTEXT_WINDOW_WARN_BELOW_TOKENS = 32_000; // 低于此值警告
```

上下文窗口解析优先级：

```
config models.providers[provider].models[id].contextWindow  (最高)
  → model metadata contextWindow
    → agents.defaults.contextTokens (cap)
      → DEFAULT_CONTEXT_TOKENS (兜底)
```

### 3.4 历史轮次截断

**关键源码**：`src/agents/pi-embedded-runner/history.ts`

`limitHistoryTurns()` 截断到最近 N 个用户轮次，支持：

- 按 channel 配置不同限制
- 按 DM 用户配置不同限制（`config.channels[provider].dms[userId].historyLimit`）

### 3.5 Compaction 压缩（核心机制）

**关键源码**：`src/agents/compaction.ts`

当 token 数接近上下文窗口时触发：

```
① 检测溢出：tokens > contextWindow
        │
② 按 token 份额分割消息
   splitMessagesByTokenShare(messages, parts=2)
   BASE_CHUNK_RATIO = 0.4, SAFETY_MARGIN = 1.2
        │
③ 并行对每个分块生成 LLM 摘要
   generateSummary() via pi-coding-agent
        │
④ 合并摘要（MERGE_SUMMARIES_INSTRUCTIONS）
        │
⑤ 替换旧消息历史，持久化回 JSONL
```

**摘要指令要求保留**（`src/agents/compaction.ts:17-30`）：

```typescript
const MERGE_SUMMARIES_INSTRUCTIONS = [
  "MUST PRESERVE:",
  "- Active tasks and their current status",
  "- Batch operation progress (e.g., '5/17 items completed')",
  "- The last thing the user requested and what was being done about it",
  "- Decisions made and their rationale",
  "- TODOs, open questions, and constraints",
  "- Any commitments or follow-ups promised",
  "",
  "PRIORITIZE recent context over older history.",
];
```

**标识符保留策略**（`identifierPolicy`）：

- `strict`（默认）：严格保留所有 UUID、hash、URL、文件名等
- `custom`：用户自定义保留规则
- `off`：不做特殊保留

### 3.6 Context Pruning 剪枝（可选）

**关键源码**：`src/agents/pi-extensions/context-pruning/`

与 compaction 不同，pruning 是**内存中的临时操作**，不写入 JSONL：

- 基于 token 预算移除/截断旧的工具结果和图片
- 保留最近消息不被剪枝
- 由 cache-TTL 触发

**Compaction vs Pruning**：

| 特性     | Compaction         | Pruning           |
| -------- | ------------------ | ----------------- |
| 持久化   | 写入 JSONL         | 仅内存            |
| 粒度     | LLM 生成摘要       | 移除工具结果/图片 |
| 触发     | 接近上下文窗口上限 | 每次 LLM 调用前   |
| 信息损失 | 有（摘要压缩）     | 有（丢弃详情）    |

### 3.7 会话生命周期

- **Daily reset**：默认每天凌晨 4:00（网关主机本地时间）
- **Idle reset**（可选）：`idleMinutes` 滑动窗口，与 daily reset 取先到者
- **手动 reset**：用户发送 `/new` 或 `/reset`
- **维护策略**：`session.maintenance` 配置自动清理
  - `pruneAfter`：默认 30 天
  - `maxEntries`：默认 500
  - `rotateBytes`：默认 10MB
  - `maxDiskBytes`：可选硬上限

---

## 四、Memory Flush：两个系统的桥梁

**关键源码**：`src/auto-reply/reply/memory-flush.ts`

这是连接短期会话上下文与长期记忆的**最关键机制**。

### 4.1 触发条件

```typescript
// Token 触发
shouldRunMemoryFlush({
  totalTokens >= contextWindow - reserveTokensFloor - softThresholdTokens
})
// 默认 softThresholdTokens = 4000

// 字节触发
DEFAULT_MEMORY_FLUSH_FORCE_TRANSCRIPT_BYTES = 2 * 1024 * 1024  // 2MB
```

### 4.2 执行流程

```
会话 token 接近阈值
        │
        ▼
触发 memory flush（一次静默 agentic turn）
        │
        ▼
Agent 将重要信息追加写入 memory/YYYY-MM-DD.md
  - 使用 agent 时区确定日期
  - 追加模式，不覆盖已有内容
  - MEMORY.md / SOUL.md / TOOLS.md / AGENTS.md 视为只读
        │
        ▼
返回 NO_REPLY（对用户不可见）
        │
        ▼
执行 Compaction 压缩历史
```

### 4.3 安全约束

- 每个 compaction 周期**只 flush 一次**（`hasAlreadyFlushedForCurrentCompaction`）
- workspace 必须可写（`workspaceAccess != "ro" | "none"`）
- 必须包含安全提示（`ensureMemoryFlushSafetyHints`）

---

## 五、会话访问控制与子 Agent

### 5.1 访问策略

**关键源码**：`src/agents/tools/sessions-access.ts`

| 可见性模式 | 说明                      |
| ---------- | ------------------------- |
| `self`     | 仅自身会话                |
| `tree`     | 自身 + spawn 树中的子会话 |
| `agent`    | 同一 agent 下所有会话     |
| `all`      | 所有 agent 的所有会话     |

### 5.2 子 Agent 会话

**关键源码**：`src/agents/tools/sessions-spawn-tool.ts`

- 创建带继承上下文的子会话
- 跟踪 spawn 深度（0=主 Agent，1+=子 Agent）
- 工作目录继承 + 隔离边界

---

## 六、端到端数据流

```
用户消息
    │
    ▼
写入 Session JSONL（持久化）
    │
    ▼
历史轮次截断 (limitHistoryTurns)
    │
    ▼
Token 估算 (estimateMessagesTokens)
    │
    ├── 未超限 ──────────────────────────────────┐
    │                                             │
    ▼ 接近上限                                     │
Memory Flush                                      │
(静默写入 memory/YYYY-MM-DD.md)                    │
    │                                             │
    ▼                                             │
Compaction                                        │
(LLM 摘要压缩，保留标识符/任务/决策)                  │
    │                                             │
    ▼                                             ▼
Context Pruning (移除旧工具结果，仅内存)
    │
    ▼
构建完整 LLM 请求
├── System Prompt (规则/工具/技能/时间/workspace 文件)
├── Compaction 摘要（如有）
├── 最近消息历史
└── memory_search 检索结果（按需注入）
    │
    ▼
LLM 推理 → 回复用户
    │
    ▼
回复写入 Session JSONL
```

---

## 七、Context Engine：可插拔上下文管理架构

### 7.1 设计动机

OpenClaw 内置了一套完整的上下文管理流程（组装、压缩、剪枝），但不同场景对上下文策略的需求差异很大：

- 有人想用 **RAG**（检索增强生成）替代简单的历史拼接
- 有人想接入 **外部向量数据库** 做上下文检索
- 有人想用 **自定义压缩算法** 替代默认的 LLM 摘要

硬编码的上下文管理无法满足这些需求。因此 OpenClaw 将整套上下文生命周期抽象为 **ContextEngine 接口**，内置实现作为默认 `legacy` 引擎，第三方可通过插件槽完全替换。

### 7.2 核心接口

**关键源码**：`src/context-engine/types.ts`

```typescript
interface ContextEngine {
  readonly info: ContextEngineInfo;

  // 生命周期方法
  bootstrap?(params); // 初始化会话状态，可导入历史上下文
  ingest(params); // 写入单条消息到引擎存储
  ingestBatch?(params); // 批量写入一轮完整消息
  afterTurn?(params); // 每轮结束后处理（持久化、后台压缩决策）

  // 上下文组装与压缩
  assemble(params); // 在 token 预算内组装模型上下文 → AssembleResult
  compact(params); // 压缩上下文（摘要、裁剪等） → CompactResult

  // 子 Agent 生命周期
  prepareSubagentSpawn?(params); // 子 agent 启动前准备状态
  onSubagentEnded?(params); // 子 agent 结束通知

  dispose?(); // 释放资源
}
```

每个方法职责明确，引擎只需实现关心的部分：

| 方法          | 必须 | 职责                                       |
| ------------- | ---- | ------------------------------------------ |
| `assemble`    | 是   | 决定"模型看到什么"——从存储中检索并排序消息 |
| `compact`     | 是   | 决定"怎么压缩"——超限时如何缩减上下文       |
| `ingest`      | 是   | 决定"怎么存"——消息写入引擎自己的存储       |
| `bootstrap`   | 否   | 首次会话初始化                             |
| `afterTurn`   | 否   | 后处理钩子（如异步写入外部 DB）            |
| `ingestBatch` | 否   | 批量写入优化                               |

### 7.3 插件槽机制

**关键源码**：`src/context-engine/registry.ts`

注册表采用 `Symbol.for()` + `globalThis` 单例模式，确保 bundler 代码分割后各 chunk 共享同一个注册表：

```typescript
const CONTEXT_ENGINE_REGISTRY_STATE = Symbol.for("openclaw.contextEngineRegistryState");

function getContextEngineRegistryState(): ContextEngineRegistryState {
  const globalState = globalThis as typeof globalThis & {
    [CONTEXT_ENGINE_REGISTRY_STATE]?: ContextEngineRegistryState;
  };
  if (!globalState[CONTEXT_ENGINE_REGISTRY_STATE]) {
    globalState[CONTEXT_ENGINE_REGISTRY_STATE] = { engines: new Map() };
  }
  return globalState[CONTEXT_ENGINE_REGISTRY_STATE];
}
```

**注册方式**：

- `registerContextEngineForOwner(id, factory, owner)` — 内部可信注册（core 专用）
- `registerContextEngine(id, factory)` — 公共 SDK 入口（第三方插件用）

**解析优先级**：

1. `config.plugins.slots.contextEngine`（显式配置）
2. 默认值 `"legacy"`（内置引擎）

**安全约束**：

- 公共 SDK 注册不能覆盖 core 拥有的引擎 ID
- 同一 owner 默认不允许重复注册（除非 `allowSameOwnerRefresh`）

### 7.4 Compaction Delegate：选择性复用内置压缩

**关键源码**：`src/context-engine/delegate.ts`

这是 Context Engine 设计中最精巧的部分。第三方引擎可能想自定义 `assemble()`（用 RAG 组装上下文），但**不想从零实现压缩算法**。`delegateCompactionToRuntime` 提供了桥接：

```typescript
export async function delegateCompactionToRuntime(params): Promise<CompactResult> {
  // 懒加载内置压缩实现（保持 lazy-loading 边界有效）
  const { compactEmbeddedPiSessionDirect } =
    await import("../agents/pi-embedded-runner/compact.runtime.js");

  // 将公共 ContextEngine.compact() 参数映射到内置压缩参数
  return compactEmbeddedPiSessionDirect({
    ...runtimeContext,
    sessionId,
    sessionFile,
    tokenBudget,
    force,
    customInstructions,
    workspaceDir: runtimeContext.workspaceDir ?? process.cwd(),
  });
}
```

**用法示例**：

```typescript
import { registerContextEngine } from "openclaw/plugin-sdk";
import { delegateCompactionToRuntime } from "openclaw/plugin-sdk/context-engine";

registerContextEngine("my-rag-engine", () => ({
  info: { id: "my-rag-engine", name: "RAG Engine", version: "1.0" },
  assemble: myRagAssemble, // 自定义：从向量 DB 检索上下文
  compact: delegateCompactionToRuntime, // 复用：内置 LLM 摘要压缩
  ingest: myCustomIngest, // 自定义：写入外部向量 DB
}));
```

### 7.5 sessionKey 兼容层

**关键源码**：`src/context-engine/registry.ts:150-210`

为兼容早期不支持 `sessionKey` 参数的第三方引擎，注册表在解析时自动包裹一层 Proxy：

```
调用 engine.compact({ sessionKey: "xxx", ... })
    │
    ├── 正常执行 → 返回结果
    │
    └── 抛出 "unrecognized key: sessionKey" 错误
            │
            ▼
        自动降级：去掉 sessionKey 重试
        标记 isLegacy = true，后续调用直接跳过
```

这确保了旧版第三方引擎在新版 OpenClaw 中无缝运行。

### 7.6 设计思想总结

```
┌─────────────────────────────────────────────────────┐
│              OpenClaw Agent Runtime                   │
│                                                      │
│  ┌────────────────────────────────────────────────┐  │
│  │         ContextEngine Interface                │  │
│  │   bootstrap → ingest → assemble → compact      │  │
│  └───────────┬─────────────────┬──────────────────┘  │
│              │                 │                      │
│     ┌────────▼────────┐  ┌────▼───────────────┐      │
│     │  legacy (内置)   │  │ 第三方插件引擎       │      │
│     │  JSONL + LLM    │  │ RAG / 向量DB / ...  │      │
│     │  摘要压缩        │  │                     │      │
│     └─────────────────┘  │  compact() 可选：    │      │
│                          │  ├─ 自己实现          │      │
│                          │  └─ delegate 复用内置 │      │
│                          └─────────────────────┘      │
└─────────────────────────────────────────────────────┘
```

**核心设计原则**：

1. **接口隔离**：每个生命周期方法独立，引擎按需实现
2. **选择性复用**：`delegateCompactionToRuntime` 让引擎可以"自定义组装，复用压缩"，降低实现门槛
3. **渐进兼容**：sessionKey Proxy 自动检测并适配旧版引擎
4. **全局单例安全**：`Symbol.for()` + `globalThis` 抵御 bundler 代码分割导致的注册表碎片化
5. **所有权保护**：core 引擎 ID 不可被第三方覆盖，防止恶意/意外替换

---

## 八、核心源码文件索引

| 模块                  | 文件                                        | 职责                                         |
| --------------------- | ------------------------------------------- | -------------------------------------------- |
| Context Engine 接口   | `src/context-engine/types.ts`               | ContextEngine 可插拔契约定义                 |
| Context Engine 注册表 | `src/context-engine/registry.ts`            | 引擎注册、解析、sessionKey 兼容层            |
| Compaction Delegate   | `src/context-engine/delegate.ts`            | 第三方引擎复用内置压缩的桥接函数             |
| Memory 类型           | `src/memory/types.ts`                       | MemorySearchResult、MemorySearchManager 接口 |
| Memory 索引           | `src/memory/manager.ts`                     | MemoryIndexManager，SQLite + embedding       |
| Memory Schema         | `src/memory/memory-schema.ts`               | 数据库表结构                                 |
| Memory 搜索入口       | `src/memory/search-manager.ts`              | getMemorySearchManager()                     |
| Memory 配置           | `src/config/types.memory.ts`                | ResolvedMemorySearchConfig                   |
| Memory 工具           | `src/agents/tools/memory-tool.ts`           | memory_search / memory_get                   |
| Memory 插件           | `extensions/memory-core/index.ts`           | 注册工具和 CLI                               |
| Memory CLI            | `src/cli/memory-cli.ts`                     | openclaw memory status/search/index          |
| Memory Flush          | `src/auto-reply/reply/memory-flush.ts`      | 预压缩记忆沉淀                               |
| 上下文窗口            | `src/agents/context-window-guard.ts`        | 上下文窗口阈值和保护                         |
| Compaction            | `src/agents/compaction.ts`                  | 会话压缩/摘要                                |
| 历史截断              | `src/agents/pi-embedded-runner/history.ts`  | limitHistoryTurns                            |
| 会话修复              | `src/agents/session-file-repair.ts`         | JSONL 自动修复                               |
| 会话锁                | `src/agents/session-write-lock.ts`          | PID 文件锁                                   |
| 上下文剪枝            | `src/agents/pi-extensions/context-pruning/` | 内存中 token 剪枝                            |
| 会话类型              | `src/config/sessions/types.ts`              | SessionEntry 定义                            |
| 访问控制              | `src/agents/tools/sessions-access.ts`       | 会话可见性策略                               |
| 子 Agent              | `src/agents/tools/sessions-spawn-tool.ts`   | 子会话 spawn                                 |

---

## 九、设计亮点总结

1. **双层记忆架构**：短期精确（JSONL 完整记录）+ 长期语义（Embedding 检索），兼顾精度与召回
2. **Memory Flush 桥接**：compaction 前主动沉淀重要信息到长期存储，避免压缩丢失关键上下文
3. **混合搜索**：BM25 + 向量语义搜索，兼顾精确匹配和语义相似
4. **渐进式降级**：QMD 失败降级到 SQLite，远程 embedding 失败降级到本地，FTS5 不可用降级到纯向量
5. **多级上下文管理**：历史截断 → Memory Flush → Compaction → Pruning，逐层控制上下文大小
6. **安全隔离**：会话级 PID 锁、DM 隔离策略、子 Agent 访问控制
