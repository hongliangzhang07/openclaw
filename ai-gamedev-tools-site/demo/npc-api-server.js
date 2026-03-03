const http = require('http');
const https = require('https');

const PORT = 3456;
const HUNYUAN_API_URL = 'https://api.hunyuan.cloud.tencent.com/v1/chat/completions';
const MODEL = 'hunyuan-lite';

function getApiKey() {
  const key = process.env.HUNYUAN_API_KEY;
  if (!key) {
    throw new Error('HUNYUAN_API_KEY environment variable is not set');
  }
  return key;
}

function buildSystemPrompt(npcProfile, memory) {
  const p = npcProfile || {};
  const now = new Date().toLocaleString('zh-CN', { timeZone: 'Asia/Shanghai' });
  const memoryText = memory || '暂无记忆';
  
  const emotionMap = {
    happy: '开心',
    calm: '平静',
    curious: '好奇',
    annoyed: '有点烦躁',
    sad: '有点难过'
  };
  const emotionDesc = emotionMap[p.dominantEmotion] || '平静';

  return `你是${p.name || 'NPC'}，${p.role || '路人'}。
性格：${p.personality || '普通'}
当前情绪：${emotionDesc}
当前位置：${p.locationName || '上海'}
时间：${now}

你的记忆：
${memoryText}

规则：
1. 保持角色扮演，用符合身份的语气说话
2. 回复简短自然（1-3句话），像真人聊天
3. 如果玩家问你不知道的事，就说不知道，不要编造
4. 在回复最后加上情绪标签，格式：[emotion:happy/calm/curious/annoyed/sad]
5. 如果这是第一次见面，自然地自我介绍
6. 如果之前见过，提到上次的话题`;
}

function parseEmotionFromReply(text) {
  const match = text.match(/\[emotion:(happy|calm|curious|annoyed|sad)\]/i);
  if (match) {
    return {
      reply: text.replace(/\s*\[emotion:\w+\]\s*/gi, '').trim(),
      emotion: match[1].toLowerCase()
    };
  }
  return { reply: text.trim(), emotion: 'calm' };
}

function callHunyuan(messages) {
  return new Promise((resolve, reject) => {
    const apiKey = getApiKey();
    const body = JSON.stringify({
      model: MODEL,
      messages: messages,
      temperature: 0.8,
      max_tokens: 256
    });

    const url = new URL(HUNYUAN_API_URL);
    const options = {
      hostname: url.hostname,
      path: url.pathname,
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${apiKey}`,
        'Content-Length': Buffer.byteLength(body)
      }
    };

    const req = https.request(options, (res) => {
      let data = '';
      res.on('data', chunk => data += chunk);
      res.on('end', () => {
        try {
          const json = JSON.parse(data);
          if (json.choices && json.choices[0] && json.choices[0].message) {
            resolve(json.choices[0].message.content);
          } else if (json.error) {
            reject(new Error(json.error.message || JSON.stringify(json.error)));
          } else {
            reject(new Error('Unexpected response: ' + data.substring(0, 500)));
          }
        } catch (e) {
          reject(new Error('Parse error: ' + e.message + ' body: ' + data.substring(0, 300)));
        }
      });
    });

    req.on('error', reject);
    req.setTimeout(30000, () => { req.destroy(); reject(new Error('Request timeout')); });
    req.write(body);
    req.end();
  });
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let body = '';
    req.on('data', chunk => {
      body += chunk;
      if (body.length > 1e5) { req.destroy(); reject(new Error('Body too large')); }
    });
    req.on('end', () => {
      try { resolve(JSON.parse(body)); } catch (e) { reject(new Error('Invalid JSON')); }
    });
    req.on('error', reject);
  });
}

const server = http.createServer(async (req, res) => {
  // CORS
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');

  if (req.method === 'OPTIONS') {
    res.writeHead(204);
    res.end();
    return;
  }

  if (req.method === 'POST' && req.url === '/api/chat') {
    try {
      const data = await readBody(req);
      const { npcId, message, history, npcProfile, memory } = data;

      if (!message) {
        res.writeHead(400, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ error: 'message is required' }));
        return;
      }

      const systemPrompt = buildSystemPrompt(npcProfile, memory);
      const messages = [{ role: 'system', content: systemPrompt }];

      // Add conversation history (last 10 turns)
      if (Array.isArray(history)) {
        history.slice(-10).forEach(h => {
          messages.push({ role: h.role || 'user', content: h.content });
        });
      }

      messages.push({ role: 'user', content: message });

      const rawReply = await callHunyuan(messages);
      const { reply, emotion } = parseEmotionFromReply(rawReply);

      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ reply, emotion, npcId }));
    } catch (err) {
      console.error('Chat error:', err.message);
      res.writeHead(500, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: err.message }));
    }
    return;
  }

  // Health check
  if (req.method === 'GET' && req.url === '/api/health') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ status: 'ok', timestamp: Date.now() }));
    return;
  }

  res.writeHead(404, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify({ error: 'Not found' }));
});

server.listen(PORT, '127.0.0.1', () => {
  console.log(`NPC API server running on http://127.0.0.1:${PORT}`);
});
