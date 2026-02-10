---
name: feishu-chart
description: 在飞书群聊中生成并发送数据图表。支持柱状图、折线图、饼图、雷达图等。使用 QuickChart API 生成图表图片，上传至飞书后以旧版交互卡片形式发送。当用户要求生成图表、数据可视化、统计展示时使用此技能。
---

# 飞书图表生成技能

## 概述

本技能实现了在飞书群聊中生成精美数据图表的完整流程：

1. 使用 **QuickChart API** 将 Chart.js 配置渲染为 PNG 图片
2. 将图片**上传至飞书**获取 `image_key`
3. 构建**旧版交互卡片**（兼容性最佳）嵌入图表并发送

> ⚠️ **重要**：目标用户的飞书客户端不支持 schema 2.0 卡片，所有卡片必须使用旧版格式（无 `schema` 字段）。

---

## 前置条件

### 飞书 API 凭据

| 配置项 | 值 |
|--------|-----|
| APP_ID | `cli_a9f84482a2f8dced` |
| APP_SECRET | 从环境变量 `FEISHU_APP_SECRET` 获取 |
| API_BASE | `https://open.feishu.cn/open-apis` |
| 群聊 chat_id | `oc_c5fddd47fb1857e1b50d9351194be90f` |

### 依赖

- Node.js 环境（已内置）
- 网络访问（QuickChart API + 飞书 API）
- 无需额外安装任何包，使用原生 `fetch`

---

## 完整工作流

### 第一步：构造 Chart.js 配置

根据用户数据构造标准的 [Chart.js 配置对象](https://www.chartjs.org/docs/latest/)。QuickChart 兼容 Chart.js 2.x/3.x/4.x 语法。

**支持的图表类型：**

| 类型 | `type` 值 | 适用场景 |
|------|-----------|----------|
| 柱状图 | `bar` | 分类对比 |
| 折线图 | `line` | 趋势变化 |
| 饼图 | `pie` | 占比分布 |
| 环形图 | `doughnut` | 占比分布（中空） |
| 雷达图 | `radar` | 多维对比 |
| 水平柱状图 | `horizontalBar` | 分类对比（横向） |
| 散点图 | `scatter` | 相关性分析 |

**配置示例（柱状图）：**

```javascript
const chartConfig = {
  type: 'bar',
  data: {
    labels: ['一月', '二月', '三月', '四月', '五月'],
    datasets: [{
      label: '销售额（万元）',
      data: [120, 190, 150, 210, 180],
      backgroundColor: [
        'rgba(54, 162, 235, 0.8)',
        'rgba(75, 192, 192, 0.8)',
        'rgba(255, 206, 86, 0.8)',
        'rgba(153, 102, 255, 0.8)',
        'rgba(255, 99, 132, 0.8)'
      ],
      borderColor: [
        'rgba(54, 162, 235, 1)',
        'rgba(75, 192, 192, 1)',
        'rgba(255, 206, 86, 1)',
        'rgba(153, 102, 255, 1)',
        'rgba(255, 99, 132, 1)'
      ],
      borderWidth: 1
    }]
  },
  options: {
    title: { display: true, text: '月度销售额', fontSize: 18 },
    scales: {
      yAxes: [{ ticks: { beginAtZero: true } }]
    },
    plugins: {
      datalabels: {
        display: true,
        color: '#333',
        anchor: 'end',
        align: 'top',
        font: { weight: 'bold' }
      }
    }
  }
};
```

**配置示例（饼图）：**

```javascript
const chartConfig = {
  type: 'pie',
  data: {
    labels: ['产品A', '产品B', '产品C', '产品D'],
    datasets: [{
      data: [35, 25, 22, 18],
      backgroundColor: [
        '#4e79a7', '#f28e2b', '#e15759', '#76b7b2'
      ]
    }]
  },
  options: {
    title: { display: true, text: '产品销售占比', fontSize: 18 },
    plugins: {
      datalabels: {
        display: true,
        color: '#fff',
        font: { weight: 'bold', size: 14 },
        formatter: (value, ctx) => {
          const sum = ctx.dataset.data.reduce((a, b) => a + b, 0);
          return (value / sum * 100).toFixed(1) + '%';
        }
      }
    }
  }
};
```

**配置示例（多数据集折线图）：**

```javascript
const chartConfig = {
  type: 'line',
  data: {
    labels: ['Q1', 'Q2', 'Q3', 'Q4'],
    datasets: [
      {
        label: '2023年',
        data: [300, 450, 520, 610],
        borderColor: '#4e79a7',
        fill: false,
        tension: 0.3
      },
      {
        label: '2024年',
        data: [350, 480, 590, 700],
        borderColor: '#e15759',
        fill: false,
        tension: 0.3
      }
    ]
  },
  options: {
    title: { display: true, text: '年度营收对比', fontSize: 18 },
    scales: {
      yAxes: [{ ticks: { beginAtZero: true } }]
    }
  }
};
```

### 第二步：调用 QuickChart API 生成图片

将配置编码为 URL 参数，请求 QuickChart 渲染 PNG：

```javascript
const chartUrl = `https://quickchart.io/chart?c=${encodeURIComponent(JSON.stringify(chartConfig))}&w=900&h=500&bkg=white&f=png`;
```

**参数说明：**

| 参数 | 说明 | 推荐值 |
|------|------|--------|
| `c` | Chart.js 配置 JSON（URL 编码） | — |
| `w` | 图片宽度（像素） | `900` |
| `h` | 图片高度（像素） | `450`~`550` |
| `bkg` | 背景色 | `white` |
| `f` | 输出格式 | `png` |

> 💡 如果 URL 过长（>8000 字符），改用 POST 请求：
> ```javascript
> const resp = await fetch('https://quickchart.io/chart', {
>   method: 'POST',
>   headers: { 'Content-Type': 'application/json' },
>   body: JSON.stringify({
>     chart: chartConfig,
>     width: 900,
>     height: 500,
>     backgroundColor: 'white',
>     format: 'png'
>   })
> });
> const imgBuffer = Buffer.from(await resp.arrayBuffer());
> ```

### 第三步：获取飞书 Tenant Access Token

```javascript
const tokenResp = await fetch('https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({
    app_id: 'cli_a9f84482a2f8dced',
    app_secret: process.env.FEISHU_APP_SECRET
  })
});
const { tenant_access_token } = await tokenResp.json();
```

### 第四步：上传图片到飞书

```javascript
const formData = new FormData();
formData.append('image_type', 'message');
formData.append('image', new Blob([imgBuffer], { type: 'image/png' }), 'chart.png');

const uploadResp = await fetch('https://open.feishu.cn/open-apis/im/v1/images', {
  method: 'POST',
  headers: { 'Authorization': `Bearer ${tenant_access_token}` },
  body: formData
});
const { data: { image_key } } = await uploadResp.json();
```

### 第五步：构建旧版交互卡片并发送

```javascript
const card = {
  "config": { "wide_screen_mode": true },
  "header": {
    "title": { "content": "📊 月度销售额", "tag": "plain_text" },
    "template": "blue"
  },
  "elements": [
    {
      "tag": "img",
      "img_key": image_key,
      "alt": { "tag": "plain_text", "content": "月度销售额图表" }
    },
    { "tag": "hr" },
    {
      "tag": "div",
      "fields": [
        { "is_short": true, "text": { "tag": "lark_md", "content": "**最高月份**\n四月 210万" } },
        { "is_short": true, "text": { "tag": "lark_md", "content": "**平均值**\n170万" } }
      ]
    },
    {
      "tag": "note",
      "elements": [
        { "tag": "plain_text", "content": "数据更新时间：2025-01-15" }
      ]
    }
  ]
};

// 发送卡片消息
await fetch('https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=chat_id', {
  method: 'POST',
  headers: {
    'Authorization': `Bearer ${tenant_access_token}`,
    'Content-Type': 'application/json'
  },
  body: JSON.stringify({
    receive_id: 'oc_c5fddd47fb1857e1b50d9351194be90f',
    msg_type: 'interactive',
    content: JSON.stringify(card)
  })
});
```

---

## 旧版卡片元素参考

### 可用元素

| 元素 | `tag` | 说明 |
|------|-------|------|
| 富文本 | `div` | 支持 `lark_md` 格式文本 |
| 图片 | `img` | 需要 `img_key` |
| 分割线 | `hr` | 无参数 |
| 备注 | `note` | 底部灰色小字 |
| 多列布局 | `div` + `fields` | `is_short: true` 实现两列 |
| 按钮 | `action` | 交互按钮组 |

### 卡片头部颜色

`header.template` 可选值：`blue`、`green`、`red`、`orange`、`purple`、`indigo`、`turquoise`、`yellow`、`grey`、`wathet`

### lark_md 语法

- **加粗**：`**文本**`
- *斜体*：`*文本*`
- ~~删除线~~：`~~文本~~`
- 链接：`[文本](url)`
- @用户：`<at id=ou_xxx></at>`

---

## 一键脚本

为方便使用，提供了一个完整的 Node.js 脚本 `scripts/generate-chart.mjs`。

### 用法

```bash
# 基本用法：传入 JSON 格式的图表数据
node scripts/generate-chart.mjs \
  --title "月度销售额" \
  --type bar \
  --labels '["一月","二月","三月","四月","五月"]' \
  --datasets '[{"label":"销售额","data":[120,190,150,210,180]}]'

# 高级用法：直接传入完整 Chart.js 配置
node scripts/generate-chart.mjs \
  --config '{"type":"pie","data":{"labels":["A","B","C"],"datasets":[{"data":[40,30,30]}]}}'

# 指定卡片颜色和附加信息
node scripts/generate-chart.mjs \
  --title "产品占比" \
  --type pie \
  --labels '["产品A","产品B","产品C"]' \
  --datasets '[{"data":[45,30,25]}]' \
  --color purple \
  --note "数据来源：2025年Q1报告" \
  --fields '[{"label":"最大占比","value":"产品A 45%"},{"label":"总产品数","value":"3"}]'
```

### 脚本输出

成功时输出 JSON：
```json
{
  "success": true,
  "image_key": "img_v3_xxx",
  "message_id": "om_xxx"
}
```

失败时输出错误信息并以非零状态码退出。

---

## 常见问题

### Q: 图表中文显示为方块/乱码？
QuickChart 默认支持中文，但如果遇到问题，可在 URL 中添加 `&encoding=url` 参数。

### Q: 卡片显示"加载失败"或"请升级客户端"？
检查是否误用了 schema 2.0 格式。卡片 JSON 中**不能**有 `"schema": "2.0"` 字段。必须使用旧版格式。

### Q: 图片上传失败？
1. 检查 `tenant_access_token` 是否过期（有效期 2 小时）
2. 确认应用有 `im:resource` 权限
3. 图片大小不超过 10MB

### Q: URL 太长导致 QuickChart 返回错误？
改用 POST 方式请求（见第二步的备注）。

### Q: 如何在图表上显示数据标签？
在 `options.plugins.datalabels` 中配置，QuickChart 内置支持 `chartjs-plugin-datalabels`。

---

## 设计建议

1. **配色**：使用协调的色板，推荐 Tableau 10 色板：`#4e79a7` `#f28e2b` `#e15759` `#76b7b2` `#59a14f` `#edc948` `#b07aa1` `#ff9da7` `#9c755f` `#bab0ac`
2. **标题**：始终设置 `options.title`，让图表含义一目了然
3. **数据标签**：饼图/环形图建议显示百分比，柱状图建议显示数值
4. **卡片补充信息**：在图表下方用 `fields` 展示关键指标摘要（最大值、平均值、同比等）
5. **尺寸**：宽度 `900px` 在飞书中显示效果最佳，高度根据数据量调整（`400`~`600px`）
