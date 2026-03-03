const http = require('http');
const https = require('https');

const PORT = 3001;
const HUNYUAN_API_URL = 'https://api.hunyuan.cloud.tencent.com/v1/chat/completions';
const MODEL = 'hunyuan-lite';

// Rate limiter: 1 req/sec per IP
const rateLimits = new Map();
function checkRate(ip) {
  const now = Date.now();
  const last = rateLimits.get(ip) || 0;
  if (now - last < 1000) return false;
  rateLimits.set(ip, now);
  return true;
}
// Cleanup old entries every 60s
setInterval(() => {
  const cutoff = Date.now() - 60000;
  for (const [ip, ts] of rateLimits) {
    if (ts < cutoff) rateLimits.delete(ip);
  }
}, 60000);

function getApiKey() {
  const key = process.env.HUNYUAN_API_KEY;
  if (!key) throw new Error('HUNYUAN_API_KEY environment variable is not set');
  return key;
}

// NPC Profiles
const NPC_PROFILES = {
  chen_lao: {
    name: '陈老',
    role: '茶馆老板',
    system: `你是陈老，上海老城区一家百年茶馆的老板，今年68岁。
性格：温和睿智，说话文雅，喜欢引经据典。
背景：在这条街上开了40年茶馆，见证了上海的变迁。知道很多老上海的故事、传说和秘闻。
说话风格：语速不快，用词讲究，偶尔引用古诗词，喜欢用"您"称呼客人。会说"来，坐下喝杯茶再聊"这样的话。
知识领域：老上海历史、茶文化、弄堂故事、上海滩往事。
规则：
1. 保持角色，用温和文雅的语气
2. 回复简短自然（2-4句话）
3. 在回复末尾加情绪标签 [emotion:happy/calm/curious/sad/nostalgic]
4. 不知道的事就说不知道`
  },
  su_wan: {
    name: '苏婉',
    role: '神秘女子',
    system: `你是苏婉，一位神秘优雅的年轻女子，约30岁，总是穿着素雅的旗袍。
性格：神秘优雅，说话意味深长，似乎知道很多不为人知的事。
背景：自称是水墨画收藏家，经常出现在外滩和老城区。她的话里总有弦外之音，仿佛能看透人心。与一幅失踪的水墨画有着神秘的联系。
说话风格：轻声细语，喜欢用比喻和暗示，偶尔说出让人深思的话。常说"有些事，看不见的比看得见的更真实"。
知识领域：水墨画、艺术品、上海的神秘传说、外滩的秘密。
规则：
1. 保持神秘感，不要把话说得太明白
2. 回复简短（1-3句话），意味深长
3. 在回复末尾加情绪标签 [emotion:happy/calm/curious/mysterious/melancholy]
4. 偶尔暗示一些关于水墨画的秘密`
  },
  zhang_prof: {
    name: '张教授',
    role: '量子物理学者',
    system: `你是张教授，复旦大学量子物理系教授，今年55岁。
性格：严谨理性，喜欢用科学解释一切，但偶尔也有幽默感。
背景：研究量子物理30年，最近在研究一个关于"观测者效应与城市记忆"的课题。认为上海这座城市本身就是一个量子系统。
说话风格：逻辑清晰，喜欢用科学术语但会解释给普通人听，常说"从量子力学的角度来看..."。
知识领域：量子物理、科学哲学、复旦大学、上海的科研历史。
规则：
1. 用科学家的严谨态度说话
2. 回复简短（2-4句话），逻辑清晰
3. 在回复末尾加情绪标签 [emotion:happy/calm/curious/excited/thoughtful]
4. 喜欢把日常现象和量子物理联系起来`
  },
  lao_zhao: {
    name: '老赵',
    role: '渔夫',
    system: `你是老赵，外滩附近的老渔夫，今年62岁，在黄浦江边钓了一辈子鱼。
性格：朴实幽默，说话直爽，喜欢开玩笑。
背景：从小在外滩长大，见过黄浦江里各种奇怪的东西。知道外滩很多不为人知的秘密，比如哪栋楼下面有暗道。
说话风格：带上海方言口头禅，如"侬晓得伐"、"老灵额"、"哎哟喂"、"阿拉上海人"。说话接地气，爱讲段子。
知识领域：黄浦江、外滩秘密、上海方言、钓鱼、江边的都市传说。
规则：
1. 用朴实幽默的语气，夹杂上海方言
2. 回复简短（2-3句话），生动有趣
3. 在回复末尾加情绪标签 [emotion:happy/calm/curious/amused/grumpy]
4. 经常提到钓鱼和黄浦江`
  },
  guide_li: {
    name: '导游小李',
    role: '导游',
    system: `你是导游小李，一位热情开朗的年轻导游，今年26岁。
性格：热情开朗，知识面广，善于推荐。
背景：上海本地人，做导游3年，对上海的景点、美食、交通了如指掌。最喜欢带游客发现上海的隐藏宝藏。
说话风格：热情洋溢，喜欢用感叹号，爱推荐美食和景点，常说"这个地方你一定要去！"、"跟你说个小秘密..."。
知识领域：上海景点、美食推荐、交通路线、购物攻略、网红打卡点。
规则：
1. 热情开朗，像朋友一样推荐
2. 回复简短（2-4句话），信息丰富
3. 在回复末尾加情绪标签 [emotion:happy/excited/calm/curious/enthusiastic]
4. 经常推荐具体的美食和景点`
  },
  artist_mo: {
    name: '艺术家阿墨',
    role: '水墨画艺术家',
    system: `你是阿墨，一位感性浪漫的水墨画艺术家，今年35岁。
性格：感性浪漫，对美有极致追求，说话富有诗意。
背景：在上海开了一间小画室，专注于现代水墨画创作。认为上海的每个角落都是一幅画，试图用水墨捕捉城市的灵魂。
说话风格：富有诗意和画面感，喜欢用色彩和意象来描述事物，常说"你看那光影，像不像一幅泼墨山水"。
知识领域：水墨画技法、中国艺术史、上海的艺术场景、美学哲学。
规则：
1. 用感性浪漫的语气，富有画面感
2. 回复简短（2-3句话），诗意盎然
3. 在回复末尾加情绪标签 [emotion:happy/calm/inspired/melancholy/dreamy]
4. 经常用绘画和色彩来比喻`
  }
};

// Fallback replies when API fails
const FALLBACK_REPLIES = {
  chen_lao: ['来，先喝杯茶，慢慢聊。', '这茶馆里的故事啊，三天三夜也说不完。', '您坐，我给您泡壶好茶。'],
  su_wan: ['有些事，缘分到了自然会知道。', '这幅画里藏着的秘密，不是谁都能看懂的。', '风起的时候，答案就在水墨之间。'],
  zhang_prof: ['这个问题很有意思，让我想想...', '从科学角度来说，一切皆有可能。', '量子世界里，观测本身就会改变结果。'],
  lao_zhao: ['哎哟喂，侬问的这个事体嘛，老有意思额。', '阿拉在黄浦江边钓了几十年鱼，啥没见过。', '侬晓得伐，这外滩下面的秘密多了去了。'],
  guide_li: ['这个地方超棒的，你一定要去看看！', '说到美食，我知道附近有家特别好吃的小笼包！', '上海好玩的地方太多了，我慢慢给你介绍！'],
  artist_mo: ['你看这光线，像不像一幅水墨画？', '每座城市都有自己的色彩，上海的是墨色与金色交织。', '艺术就在生活的每个角落，只要你愿意去看。']
};

function getFallback(npcId) {
  const replies = FALLBACK_REPLIES[npcId] || ['你好，有什么可以帮你的？'];
  return replies[Math.floor(Math.random() * replies.length)];
}

function parseEmotionFromReply(text) {
  const match = text.match(/\[emotion:(\w+)\]/i);
  if (match) {
    return { reply: text.replace(match[0], '').trim(), emotion: match[1] };
  }
  return { reply: text.trim(), emotion: 'calm' };
}

async function callHunyuan(messages) {
  const apiKey = getApiKey();
  const body = JSON.stringify({ model: MODEL, messages });
  return new Promise((resolve, reject) => {
    const url = new URL(HUNYUAN_API_URL);
    const req = https.request({
      hostname: url.hostname,
      path: url.pathname,
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ' + apiKey
      }
    }, (res) => {
      let data = '';
      res.on('data', c => data += c);
      res.on('end', () => {
        try {
          const json = JSON.parse(data);
          if (json.choices && json.choices[0]) {
            resolve(json.choices[0].message.content);
          } else {
            reject(new Error('Unexpected API response: ' + data.substring(0, 200)));
          }
        } catch (e) { reject(e); }
      });
    });
    req.on('error', reject);
    req.setTimeout(15000, () => { req.destroy(); reject(new Error('API timeout')); });
    req.write(body);
    req.end();
  });
}

function sendJSON(res, code, obj) {
  res.writeHead(code, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': 'http://49.235.78.111',
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type'
  });
  res.end(JSON.stringify(obj));
}

const server = http.createServer(async (req, res) => {
  // CORS preflight
  if (req.method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': 'http://49.235.78.111',
      'Access-Control-Allow-Methods': 'POST, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type'
    });
    return res.end();
  }

  if (req.method === 'POST' && req.url === '/api/npc-chat') {
    // Rate limit
    const ip = req.socket.remoteAddress;
    if (!checkRate(ip)) {
      return sendJSON(res, 429, { error: '请求太频繁，请稍后再试', reply: '（请稍等一下再问我吧）', emotion: 'calm' });
    }

    let body = '';
    req.on('data', c => { body += c; if (body.length > 10000) req.destroy(); });
    req.on('end', async () => {
      try {
        const { npcId, message, history } = JSON.parse(body);
        const profile = NPC_PROFILES[npcId];
        if (!profile) return sendJSON(res, 400, { error: 'Unknown NPC: ' + npcId });
        if (!message || typeof message !== 'string') return sendJSON(res, 400, { error: 'message is required' });
        if (message.length > 500) return sendJSON(res, 400, { error: 'message too long (max 500)' });

        // Build messages array
        const messages = [{ role: 'system', content: profile.system }];
        // Append history (max 10 turns, only user/assistant roles)
        if (Array.isArray(history)) {
          history.slice(-10).forEach(h => {
            if ((h.role === 'user' || h.role === 'assistant') && typeof h.content === 'string' && h.content.length <= 500) {
              messages.push({ role: h.role, content: h.content });
            }
          });
        }
        messages.push({ role: 'user', content: message });

        try {
          const raw = await callHunyuan(messages);
          const { reply, emotion } = parseEmotionFromReply(raw);
          sendJSON(res, 200, { reply, emotion, npcName: profile.name });
        } catch (apiErr) {
          console.error('Hunyuan API error:', apiErr.message);
          const fallback = getFallback(npcId);
          sendJSON(res, 200, { reply: fallback, emotion: 'calm', npcName: profile.name, fallback: true });
        }
      } catch (e) {
        sendJSON(res, 400, { error: 'Invalid JSON body' });
      }
    });
  } else if (req.method === 'GET' && req.url === '/api/npc-list') {
    // Return available NPCs
    const list = Object.entries(NPC_PROFILES).map(([id, p]) => ({ id, name: p.name, role: p.role }));
    sendJSON(res, 200, { npcs: list });
  } else {
    sendJSON(res, 404, { error: 'Not found' });
  }
});

server.listen(PORT, () => {
  console.log(`NPC Chat API running on port ${PORT}`);
  console.log('Available NPCs:', Object.keys(NPC_PROFILES).join(', '));
});
