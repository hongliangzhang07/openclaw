#!/usr/bin/env node

/**
 * 飞书图表生成脚本
 *
 * 功能：使用 QuickChart 生成图表图片 → 上传飞书 → 以旧版交互卡片发送
 *
 * 用法：
 *   # 简单模式
 *   node generate-chart.mjs --title "标题" --type bar \
 *     --labels '["A","B","C"]' --datasets '[{"label":"数据","data":[1,2,3]}]'
 *
 *   # 完整配置模式
 *   node generate-chart.mjs --config '{ "type": "bar", "data": {...} }'
 *
 * 可选参数：
 *   --color <string>    卡片头部颜色 (blue/green/red/orange/purple/...)，默认 blue
 *   --note <string>     卡片底部备注文字
 *   --fields <json>     卡片摘要字段 [{"label":"名称","value":"值"}, ...]
 *   --width <number>    图片宽度，默认 900
 *   --height <number>   图片高度，默认 500
 *   --chat-id <string>  目标群聊 ID（可选，默认使用内置值）
 */

// ─── 参数解析 ───────────────────────────────────────────────

function parseArgs() {
  const args = process.argv.slice(2);
  const parsed = {};
  for (let i = 0; i < args.length; i++) {
    if (args[i].startsWith('--')) {
      const key = args[i].slice(2);
      const val = args[i + 1] && !args[i + 1].startsWith('--') ? args[++i] : true;
      parsed[key] = val;
    }
  }
  return parsed;
}

const args = parseArgs();

// ─── 常量 ───────────────────────────────────────────────────

const APP_ID = 'cli_a9f84482a2f8dced';
const APP_SECRET = process.env.FEISHU_APP_SECRET;
const API_BASE = 'https://open.feishu.cn/open-apis';
const DEFAULT_CHAT_ID = 'oc_c5fddd47fb1857e1b50d9351194be90f';

const CHAT_ID = args['chat-id'] || DEFAULT_CHAT_ID;
const WIDTH = parseInt(args.width) || 900;
const HEIGHT = parseInt(args.height) || 500;
const CARD_COLOR = args.color || 'blue';
const TITLE = args.title || '数据图表';
const NOTE = args.note || null;

// Tableau 10 色板
const COLORS = [
  '#4e79a7', '#f28e2b', '#e15759', '#76b7b2', '#59a14f',
  '#edc948', '#b07aa1', '#ff9da7', '#9c755f', '#bab0ac'
];
const COLORS_ALPHA = COLORS.map(c => c + 'cc'); // 80% opacity

// ─── 图表配置构建 ─────────────────────────────────────────

function buildChartConfig() {
  // 完整配置模式
  if (args.config) {
    return JSON.parse(args.config);
  }

  // 简单模式
  const type = args.type || 'bar';
  const labels = JSON.parse(args.labels || '[]');
  const rawDatasets = JSON.parse(args.datasets || '[]');

  const datasets = rawDatasets.map((ds, i) => {
    const base = {
      label: ds.label || `数据${i + 1}`,
      data: ds.data || [],
    };

    if (type === 'pie' || type === 'doughnut') {
      base.backgroundColor = ds.data.map((_, j) => COLORS[j % COLORS.length]);
    } else if (type === 'line' || type === 'radar') {
      base.borderColor = ds.borderColor || COLORS[i % COLORS.length];
      base.backgroundColor = ds.backgroundColor || COLORS_ALPHA[i % COLORS.length];
      base.fill = ds.fill !== undefined ? ds.fill : false;
      base.tension = ds.tension !== undefined ? ds.tension : 0.3;
    } else {
      // bar, horizontalBar
      if (rawDatasets.length === 1) {
        base.backgroundColor = ds.data.map((_, j) => COLORS_ALPHA[j % COLORS.length]);
        base.borderColor = ds.data.map((_, j) => COLORS[j % COLORS.length]);
      } else {
        base.backgroundColor = COLORS_ALPHA[i % COLORS.length];
        base.borderColor = COLORS[i % COLORS.length];
      }
      base.borderWidth = 1;
    }

    return { ...base, ...ds, data: ds.data }; // ds overrides take priority
  });

  const config = { type, data: { labels, datasets } };

  // 默认 options
  config.options = {
    title: { display: true, text: TITLE, fontSize: 18 },
  };

  if (['bar', 'horizontalBar', 'line'].includes(type)) {
    config.options.scales = {
      yAxes: [{ ticks: { beginAtZero: true } }]
    };
  }

  if (['pie', 'doughnut'].includes(type)) {
    config.options.plugins = {
      datalabels: {
        display: true,
        color: '#fff',
        font: { weight: 'bold', size: 14 },
        formatter: (value, ctx) => {
          const sum = ctx.dataset.data.reduce((a, b) => a + b, 0);
          return (value / sum * 100).toFixed(1) + '%';
        }
      }
    };
  } else {
    config.options.plugins = {
      datalabels: {
        display: true,
        color: '#333',
        anchor: 'end',
        align: 'top',
        font: { weight: 'bold' }
      }
    };
  }

  return config;
}

// ─── QuickChart 生成图片 ──────────────────────────────────

async function generateChartImage(chartConfig) {
  const configStr = JSON.stringify(chartConfig);

  // URL 长度超过 6000 时用 POST
  if (configStr.length > 5000) {
    console.error('[info] 配置较大，使用 POST 方式请求 QuickChart');
    const resp = await fetch('https://quickchart.io/chart', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        chart: chartConfig,
        width: WIDTH,
        height: HEIGHT,
        backgroundColor: 'white',
        format: 'png'
      })
    });
    if (!resp.ok) throw new Error(`QuickChart POST failed: ${resp.status} ${await resp.text()}`);
    return Buffer.from(await resp.arrayBuffer());
  }

  const url = `https://quickchart.io/chart?c=${encodeURIComponent(configStr)}&w=${WIDTH}&h=${HEIGHT}&bkg=white&f=png`;
  console.error(`[info] QuickChart URL length: ${url.length}`);
  const resp = await fetch(url);
  if (!resp.ok) throw new Error(`QuickChart GET failed: ${resp.status} ${await resp.text()}`);
  return Buffer.from(await resp.arrayBuffer());
}

// ─── 飞书 API ─────────────────────────────────────────────

async function getAccessToken() {
  if (!APP_SECRET) throw new Error('缺少 FEISHU_APP_SECRET 环境变量');
  const resp = await fetch(`${API_BASE}/auth/v3/tenant_access_token/internal`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ app_id: APP_ID, app_secret: APP_SECRET })
  });
  const data = await resp.json();
  if (data.code !== 0) throw new Error(`获取 token 失败: ${JSON.stringify(data)}`);
  return data.tenant_access_token;
}

async function uploadImage(token, imgBuffer) {
  const formData = new FormData();
  formData.append('image_type', 'message');
  formData.append('image', new Blob([imgBuffer], { type: 'image/png' }), 'chart.png');

  const resp = await fetch(`${API_BASE}/im/v1/images`, {
    method: 'POST',
    headers: { 'Authorization': `Bearer ${token}` },
    body: formData
  });
  const data = await resp.json();
  if (data.code !== 0) throw new Error(`上传图片失败: ${JSON.stringify(data)}`);
  return data.data.image_key;
}

async function sendCard(token, imageKey) {
  const elements = [
    {
      tag: 'img',
      img_key: imageKey,
      alt: { tag: 'plain_text', content: TITLE }
    }
  ];

  // 添加摘要字段
  if (args.fields) {
    const fields = JSON.parse(args.fields);
    elements.push({ tag: 'hr' });
    elements.push({
      tag: 'div',
      fields: fields.map(f => ({
        is_short: true,
        text: { tag: 'lark_md', content: `**${f.label}**\n${f.value}` }
      }))
    });
  }

  // 添加备注
  if (NOTE) {
    elements.push({
      tag: 'note',
      elements: [{ tag: 'plain_text', content: NOTE }]
    });
  }

  const card = {
    config: { wide_screen_mode: true },
    header: {
      title: { content: `📊 ${TITLE}`, tag: 'plain_text' },
      template: CARD_COLOR
    },
    elements
  };

  const resp = await fetch(`${API_BASE}/im/v1/messages?receive_id_type=chat_id`, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${token}`,
      'Content-Type': 'application/json'
    },
    body: JSON.stringify({
      receive_id: CHAT_ID,
      msg_type: 'interactive',
      content: JSON.stringify(card)
    })
  });
  const data = await resp.json();
  if (data.code !== 0) throw new Error(`发送卡片失败: ${JSON.stringify(data)}`);
  return data.data.message_id;
}

// ─── 主流程 ───────────────────────────────────────────────

async function main() {
  try {
    // 1. 构建图表配置
    const chartConfig = buildChartConfig();
    console.error('[1/4] 图表配置已构建');

    // 2. 生成图片
    const imgBuffer = await generateChartImage(chartConfig);
    console.error(`[2/4] 图片已生成 (${(imgBuffer.length / 1024).toFixed(1)} KB)`);

    // 3. 获取 token 并上传
    const token = await getAccessToken();
    const imageKey = await uploadImage(token, imgBuffer);
    console.error(`[3/4] 图片已上传: ${imageKey}`);

    // 4. 发送卡片
    const messageId = await sendCard(token, imageKey);
    console.error(`[4/4] 卡片已发送: ${messageId}`);

    // 输出结果 JSON
    console.log(JSON.stringify({ success: true, image_key: imageKey, message_id: messageId }));
  } catch (err) {
    console.error(`[error] ${err.message}`);
    console.log(JSON.stringify({ success: false, error: err.message }));
    process.exit(1);
  }
}

main();
