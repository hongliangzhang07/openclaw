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

### 模型配置
- kimi-code 已移除（2026-02-26，402额度问题）
- 当前 fallback：anthropic-backup → moonshot → zhipu → hunyuan → qcloudlkeap
- 子任务如果 fallback 到非 anthropic 模型可能质量下降

详见：`memory/p0-secret-leak-postmortem.md`

---

## Godot Web 导出经验

### AudioWorklet HTTP 补丁（必须每次导出后重新打）
- HTTP 非安全上下文下 `audioContext.audioWorklet` 为 undefined，导致崩溃
- 导出后必须 patch `export/index.js` 两处：
  1. `GodotAudio.audioPositionWorkletPromise=(ctx.audioWorklet?ctx.audioWorklet.addModule(path):Promise.resolve())`
  2. `GodotAudioWorklet.promise=(GodotAudio.ctx.audioWorklet?GodotAudio.ctx.audioWorklet.addModule(path):Promise.resolve())`
- `_godot_audio_has_worklet` 已有安全检查，会自动 fallback 到 ScriptProcessor
- Godot 导出命令：`/usr/local/bin/godot --headless --export-release "Web" export/index.html`

### iOS 导出
- Godot 4 原生支持 iOS 导出，但需要 Mac + Xcode + Apple 开发者账号($99/年)
- Linux 服务器无法直接导出 iOS

---

## 上海 3D 城市项目经验

### 架构
- 视觉小说: `demo/shanghai-story.html` (单文件，132节点，TTS语音)
- 3D城市: `demo/cities/shanghai/index.html` (主文件) + `demo/shanghai.html` (副本，路径不同)
- Godot RPG: `demo/shanghai-rpg/` (导出到 `export/`)
- 2.5D视差画廊: `demo/parallax-gallery.html`

### nginx 踩坑
- `/npc-demo/` → `demo/` 目录
- 自定义 `types {}` 块会**覆盖**默认 MIME types，必须先 `include /etc/nginx/mime.types;`
- Godot Web 导出需要 HTTP 补丁：`isSecureContext` 替换 + `ensureCrossOriginIsolationHeaders: false`
- nginx 路径: `/usr/sbin/nginx`

### 陆家嘴布局经验
- 四大塔需要宽敞布局，扇形分布：东方明珠(15,0)、金茂(40,-5)、SWFC(48,18)、上海中心(60,35)
- 四塔之间留中心绿地，不堆办公楼
- 办公楼推到外围 x:70+，离塔至少15-20单位
- 城市整体扩展后：雾气0.001、视距1200、懒加载120、天空球1000

### 双文件同步问题
- `cities/shanghai/index.html` 用 `../../` 相对路径
- `demo/shanghai.html` 是副本，需要 sed 替换所有 `../../` 路径
- **必须替换所有相对路径**，不只是图片路径（Three.js、链接等都要改）

### 3D 模型生成
- 智谱 cogview-3-flash: 2D 纹理图，有 "AI生成" 水印需裁掉
- Tripo3D API: 图片转3D，~30 credits/个，生成 glb，质量不错
- 腾讯混元 3D: `ai3d.tencentcloudapi.com`, Version `2025-05-13`, Action `SubmitHunyuanTo3DProJob`
- 模型加载优化：86MB 太大，需要压缩纹理或减面

### API Keys（环境变量管理）
- 智谱: 两个 key 轮换使用
- Tripo3D: `tsk_3u4HnF...` (余额 30 credits)
- 腾讯云 SecretId: `AKIDuqZ5OVPHfsxoRs59zc2ECxUnsmTBfuxn`
- 腾讯云 SecretKey: 已获取（不记录明文）
- 腾讯云 AppId: `1312053703`
- 混元 OpenAI key: `sk-pvLb...`

### 混元 3D API 经验
- Host: `ai3d.tencentcloudapi.com`（不是 hunyuan3d！）
- Service: `ai3d`, Version: `2025-05-13`
- Action: `SubmitHunyuanTo3DProJob` / `QueryHunyuanTo3DProJob`
- 并发限制 3 个任务
- 每个专业版模型消耗约 50 积分（不是 25）
- 模型坐标系可能不标准（高度在 Z 轴），需要自动检测旋转
- 生成质量不稳定（东方明珠生成了粉色球体）

### GLB 模型加载踩坑
- 模型可能"躺着"：检测 size.y < size.z * 0.5 时旋转 -PI/2
- 旋转后必须 updateMatrixWorld(true) 再重新计算 bounding box
- 用容器 Group 包裹旋转+缩放，避免 position 和 rotation 冲突
- 替换几何体时只删地标，保留平台和发光环

---

## GLB 模型黑色渲染问题（2026-02-27 已解决）

### 根本原因
1. **`renderer.outputEncoding` 未设置** — 默认 LinearEncoding(3000)，但 GLTFLoader 把纹理标记为 sRGBEncoding，颜色空间不匹配导致偏暗
2. **metalness=1 的模型没有 envMap** — MeshStandardMaterial 纯金属材质只靠反射，没有 `scene.environment` 就反射黑色

### 修复
```javascript
// 1. 设置 sRGB 输出
renderer.outputEncoding = THREE.sRGBEncoding;

// 2. 生成环境贴图
var pmrem = new THREE.PMREMGenerator(renderer);
var envScene = new THREE.Scene();
envScene.background = new THREE.Color(0xccddee);
envScene.add(new THREE.AmbientLight(0xffffff, 1.0));
var dl = new THREE.DirectionalLight(0xfff5e0, 1.5);
dl.position.set(5, 10, 7); envScene.add(dl);
scene.environment = pmrem.fromScene(envScene, 0, 0.1, 100).texture;
pmrem.dispose();
```

### 关键教训
- Three.js r128 是项目实际版本（不是 r152）
- r147 的 GLTFLoader 与 r128 不兼容（纹理丢失），不要混用版本
- `outputEncoding = sRGBEncoding` 对 GLB/glTF 模型是必须的
- headless SwiftShader 可以验证基本渲染，但颜色偏差大
- 用独立测试页（glb-simple-test.html）隔离问题比在复杂页面里调试高效得多

### 模型 metalness 数据
- pearl_tower: metal=0, rough=1 → 不需要 envMap 也正常
- bund_customs: metal=1, rough=1 → 必须有 envMap
- player.glb: metal=1 → 必须有 envMap

---

## JS 单引号冲突修复经验（2026-02-28）

### 问题
- 剧情游戏 text 字段用单引号包裹，中文文本中有 '词语' 导致 JS 语法错误
- 例：`text:'此地名为'黄山仙境'，乃上古...'` → SyntaxError

### ❌ 错误方法（反复踩坑）
1. 正则批量替换 `'中文'` → 误伤 choices 里的 `{text:'短文本',next:'xxx'}`
2. 把 text 字段改反引号 `` ` `` → 结束引号匹配错乱，搞乱整个文件
3. 宽松正则 → 误伤代码中的合法单引号（如 endings 对象的 title）

### ✅ 正确方法
1. 先用脚本列出所有冲突词：在 text/poem 行中找 `'中文词'` 模式
2. 用 sed 精确替换每个冲突词为中文书名号 `「词」`
3. 每次替换后立即 `node --check` 验证

### 关键教训
- **不要用正则批量替换引号** — 太容易误伤
- **每改一处就验证** — 不要攒一堆再验证
- **保留部署目录的备份** — 改坏了可以从部署目录恢复

---

## 子任务并发限制（2026-02-28）

- 36个子任务同时派出 → 大部分被 403 blocked
- **正确做法**：每批 2-3 个，等完成再派下一批
- 子任务返回 "no output" + 2秒完成 = 被 blocked，不是真的完成

---

## openclaw.json 修改注意事项

- 用 python json.dump 重写配置会丢失某些字段（如 gateway.remote.token）
- 修改后必须检查 gateway 连接是否正常
- 建议用 `gateway config.patch` 而不是直接改文件

---

## 腾讯混元生图 API

- 接口：SubmitHunyuanImageJob / QueryHunyuanImageJob（异步）
- 域名：hunyuan.tencentcloudapi.com，Region: ap-guangzhou
- 需要腾讯云签名（TC3-HMAC-SHA256），不支持 OpenAI 兼容接口
- 支持水墨画风格（shuimo）、3D渲染、国潮等
- 脚本：tools/gen-image.js
- 需要 TC_SECRET_ID + TC_SECRET_KEY 环境变量

---

## 腾讯混元生图极速版 API（aiart）

- 文档：https://cloud.tencent.com/document/product/1668/120721
- 域名：aiart.tencentcloudapi.com
- Service: aiart
- Action: TextToImageLite
- Version: 2022-12-29
- Region: ap-guangzhou
- 同步接口，直接返回图片（base64 或 url）
- 需要腾讯云签名（TC3-HMAC-SHA256），需要 SecretId + SecretKey
- 支持分辨率最高 4096，支持 1:1/3:4/4:3/9:16/16:9
- LogoAdd: 0 可去水印
- 并发限制：默认 1 个
- 用户有"文生图轻量版-免费资源包"

### 与 hunyuan 生图的区别
- aiart 版（product/1668）：域名 aiart.tencentcloudapi.com，Version 2022-12-29
- hunyuan 版（product/1729）：域名 hunyuan.tencentcloudapi.com，Version 2023-09-01
- 两个都叫 TextToImageLite，但参数和域名不同

### 当前生图方案
- 实际使用：智谱 cogview-3-flash（免费，key: 9aaf25...）
- 腾讯生图需要腾讯云 SecretKey（sk-pvLb 不是 SecretKey，是混元对话 API Key）
