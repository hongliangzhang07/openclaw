# MEMORY.md - 长期记忆

## 飞书卡片经验

### 客户端兼容性
- 用户的飞书客户端**不支持 schema 2.0 卡片**，所有 2.0 卡片（包括 chart 图表组件）都会显示"加载失败"/"请升级至最新版本客户端"
- **旧版卡片格式**（无 schema 字段，用 `config` + `header` + `elements` 结构）可以正常显示

### 发送图表的可行方案
1. **旧版卡片 + QuickChart 图片**（推荐）：用 QuickChart API 生成图表 PNG → 上传飞书获取 image_key → 嵌入旧版卡片的 `img` 组件
2. **旧版卡片 + 文字模拟**：用 `█` 方块模拟柱状图，兼容性最好但不够美观
3. ❌ **schema 2.0 chart 组件**：不可用

### 旧版卡片模板（带图表图片）
```javascript
// 1. 生成图表图片
const chartConfig = { type: 'bar', data: {...}, options: {...} };
const chartUrl = `https://quickchart.io/chart?c=${encodeURIComponent(JSON.stringify(chartConfig))}&w=900&h=450&bkg=white&f=png`;

// 2. 下载并上传到飞书
const imgRes = await fetch(chartUrl);
const imgBuffer = Buffer.from(await imgRes.arrayBuffer());
// upload via POST /im/v1/images (FormData: image_type=message, image=blob)

// 3. 旧版卡片结构
const card = {
  "config": { "wide_screen_mode": true },
  "header": {
    "title": { "content": "标题", "tag": "plain_text" },
    "template": "blue"  // blue/green/red/orange/purple 等
  },
  "elements": [
    {
      "tag": "img",
      "img_key": imageKey,
      "alt": { "tag": "plain_text", "content": "图表描述" }
    },
    { "tag": "hr" },
    {
      "tag": "div",
      "fields": [
        { "is_short": true, "text": { "tag": "lark_md", "content": "**标签**\n值" } },
        // ... 更多字段
      ]
    }
  ]
};

// 4. 发送：POST /im/v1/messages, msg_type: "interactive", content: JSON.stringify(card)
```

### 飞书 API 凭据
- APP_ID: cli_a9f84482a2f8dced
- APP_SECRET: **从环境变量 `FEISHU_APP_SECRET` 获取，绝不硬编码**
- API_BASE: https://open.feishu.cn/open-apis
- 获取 token: POST /auth/v3/tenant_access_token/internal
- 群聊 chat_id: oc_c5fddd47fb1857e1b50d9351194be90f

---

## ⚠️ P0 安全教训（2025-06-11）

**事故**：在 exec 脚本中硬编码了飞书 APP_SECRET，导致明文凭据出现在聊天记录中。

**铁律**：
1. **永远不在代码/脚本/命令中硬编码任何密钥** — 一律用 `process.env.XXX`
2. **输出内容前扫描敏感信息** — 发现密钥/token 必须脱敏
3. **如果不能发到聊天里的值，也不能写在脚本明文里**
4. 环境变量未设置时报错提示，不要自行填入凭据值

详见：`memory/p0-secret-leak-postmortem.md`
