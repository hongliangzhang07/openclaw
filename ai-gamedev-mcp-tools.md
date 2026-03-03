# AI 游戏开发 MCP 工具链整理

> 面向 Unity WebGL + 水墨风文旅项目的 AI 辅助开发工具

---

## 一、Unity 编辑器自动化

### 1. UnityNaturalMCP ⭐162
- 仓库：https://github.com/notargs/UnityNaturalMCP
- 协议：MIT
- 功能：AI 直接操控 Unity 编辑器，创建 GameObject、调整参数、搭建场景
- 特点：追求"自然"的交互体验，像跟人说话一样操作 Unity
- 用途：让 AI 帮你在 Unity 里摆放物体、配置组件、调整场景布局

### 2. UnityMCP ⭐124
- 仓库：https://github.com/isuzu-shiranui/UnityMCP
- 协议：MIT
- 功能：Unity Editor 与 MCP 协议集成，AI 助手（如 Claude）可直接与 Unity 项目交互
- 特点：TypeScript MCP 服务端 + C# Unity 插件，TCP/IP 通信，支持插件扩展
- 用途：AI 读取项目结构、修改场景、执行编辑器命令

---

## 二、3D 建模自动化

### 3. Blender MCP Server ⭐19
- 仓库：https://github.com/poly-mcp/Blender-MCP-Server
- 协议：MIT
- 功能：通过 MCP 协议用 AI 控制 Blender，提供 51 个工具
- 特点：线程安全执行、自动依赖安装、完整 3D 工作流自动化
- 覆盖：建模、材质、灯光、渲染、动画
- 用途：AI 直接在 Blender 里创建建筑、道具等 3D 模型

### 4. blender-mcp-n8n ⭐19
- 仓库：https://github.com/seehiong/blender-mcp-n8n
- 协议：MIT
- 功能：通过 n8n 工作流自动化 Blender 3D 建模，45+ 工具
- 特点：可与 n8n 自动化平台集成，实现批量建模流水线
- 用途：批量生成场景资产，自动化建模流程

### 5. blender_mcp_new ⭐10
- 仓库：https://github.com/2132660698/blender_mcp_new
- 协议：未标注
- 功能：通过 MCP 协议操作 Blender 建模，让 LLM 直接创建 3D 模型
- 特点：中文开发者项目，文档友好
- 用途：用自然语言描述，AI 自动在 Blender 中建模

### 6. TRELLIS Blender 插件 ⭐55
- 仓库：https://github.com/FishWoWater/trellis_blender
- 协议：未标注
- 功能：集成 TRELLIS / TRELLIS.2 模型，支持文字→3D、图片→3D
- 特点：直接在 Blender 内使用，生成后可立即编辑
- 用途：输入"水墨风牌坊"或一张概念图，直接生成 3D 模型

---

## 三、3D 场景生成

### 7. Vibe3DScene ⭐23
- 仓库：https://github.com/3DSceneAgent/Vibe3DScene
- 协议：Apache 2.0
- 功能：用文字描述直接生成完整 3D 场景
- 特点：端到端场景生成，不只是单个模型
- 用途：描述"一个江南水乡的小桥流水场景"，自动生成整个 3D 场景

---

## 四、图片/纹理生成

### 8. image-gen-mcp ⭐30
- 仓库：https://github.com/Ichigo3766/image-gen-mcp
- 协议：MIT
- 功能：基于 Stable Diffusion WebUI API 的 MCP 图片生成服务
- 支持：ForgeUI / AUTOMATIC-1111
- 用途：AI 调用生成水墨风纹理、UI 素材、概念图

### 9. DiffuGen ⭐17
- 仓库：https://github.com/CLOUDWERX-DEV/DiffuGen
- 协议：MIT
- 功能：本地图片生成 MCP 接口
- 支持模型：Flux、SDXL、SD3、SD1.5
- 特点：同时提供 OpenAPI Server，支持 OpenWebUI 工具调用
- 用途：本地部署，批量生成游戏素材

### 10. fal.ai MCP ⭐0（但功能强大）
- 仓库：https://github.com/wynandw87/claude-code-fal_ai-mcp
- 协议：MIT
- 功能：22 个工具，集成 fal.ai 全家桶
- 覆盖能力：
  - 图片生成（Flux Pro）
  - 视频生成（Kling v3）
  - 图片超分辨率（Topaz）
  - 背景移除（Bria）
  - 人脸替换
  - 图像分割（SAM 3）
  - 音乐生成（Beatoven）
  - TTS 语音合成
  - 音效生成
  - 3D 模型生成
- 用途：一站式多媒体素材生成，覆盖图片、视频、音频、3D

---

## 五、推荐工具链组合

### 完整工作流

```
文字描述需求
    │
    ├─► image-gen-mcp / DiffuGen ──► 生成水墨风纹理、贴图、UI 素材
    │
    ├─► TRELLIS Blender 插件 ──► 文字/图片 → 3D 模型
    │
    ├─► Blender MCP Server ──► AI 精修模型、调材质、打灯光
    │
    ├─► Vibe3DScene ──► 快速生成完整场景原型
    │
    ├─► UnityNaturalMCP / UnityMCP ──► 导入模型、搭建场景、配置组件
    │
    └─► AI 写代码 ──► Shader、交互逻辑、UI、后端
```

### 最小起步方案（推荐先装这三个）

| 优先级 | 工具 | 解决什么问题 |
|--------|------|-------------|
| 1 | UnityNaturalMCP | AI 操控 Unity 编辑器 |
| 2 | Blender MCP Server + TRELLIS | AI 生成和编辑 3D 模型 |
| 3 | image-gen-mcp | AI 生成纹理和 2D 素材 |

### 进阶方案（效率最大化）

在最小方案基础上加：
- fal.ai MCP → 一站式多媒体生成（图片、视频、音频、3D）
- Vibe3DScene → 快速生成场景原型
- blender-mcp-n8n → 批量自动化建模流水线

---

## 六、环境要求

| 软件 | 版本建议 | 用途 |
|------|---------|------|
| Unity | 2022.3 LTS 或 6000.x | 游戏引擎 |
| Blender | 4.0+ | 3D 建模 |
| Node.js | 18+ | MCP 服务端 |
| Python | 3.10+ | Blender 插件、AI 模型 |
| Stable Diffusion WebUI | ForgeUI 推荐 | 本地图片生成 |
| GPU | 8GB+ 显存（推荐） | AI 模型推理 |

---

## 七、注意事项

1. 这些工具大多处于早期阶段，可能有 bug，建议关注 GitHub Issues
2. 3D 模型生成质量参差不齐，复杂模型仍需手动调整
3. 本地运行 AI 模型需要较好的 GPU，云端 API（如 fal.ai）可以降低硬件要求
4. Unity MCP 工具能做基础操作，复杂场景编排仍需人工介入
5. 建议先从最小方案开始，验证流程跑通后再扩展

---

*整理时间：2025 年*
*适用项目：Unity WebGL 文旅互动体验*
