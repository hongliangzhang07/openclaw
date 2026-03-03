const express = require('express');
const { all, get, run } = require('../db');
const auth = require('../middleware/auth');
const npcs = require('../data/npcs');
const { shops } = require('../data/shops');
const collections = require('../data/collections');
const router = express.Router();

const HUNYUAN_API_KEY = process.env.HUNYUAN_API_KEY;
const HUNYUAN_URL = 'https://api.hunyuan.cloud.tencent.com/v1/chat/completions';

// 获取该NPC可奖励的图鉴物品
function getRewardableItems(npcId) {
  const allItems = [];
  for (const [type, items] of Object.entries(collections)) {
    for (const item of items) {
      if (item.howTo && item.howTo.includes('对话')) {
        allItems.push({ ...item, type });
      }
    }
  }
  // 每个NPC关联不同类型
  const npcItems = {
    laoyuweng: allItems.filter(i => i.type === 'fish' || i.type === 'intangible'),
    miaozhulaochen: allItems.filter(i => i.type === 'intangible' || i.type === 'shell'),
    xiabingapo: allItems.filter(i => i.type === 'food'),
  };
  return npcItems[npcId] || allItems.slice(0, 5);
}

// 调用混元AI
async function callAI(messages, maxTokens = 250) {
  if (!HUNYUAN_API_KEY) return null;
  try {
    const resp = await fetch(HUNYUAN_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${HUNYUAN_API_KEY}` },
      body: JSON.stringify({ model: 'hunyuan-turbos-latest', messages, max_tokens: maxTokens, temperature: 0.8 })
    });
    if (!resp.ok) { console.error('Hunyuan error:', await resp.text()); return null; }
    const data = await resp.json();
    return data.choices?.[0]?.message?.content || null;
  } catch (e) { console.error('AI call failed:', e.message); return null; }
}

router.post('/npc/chat', auth, (req, res, next) => {
  (async () => {
    const { npcId, message } = req.body;
    const npc = npcs[npcId];
    if (!npc) return res.status(404).json({ error: 'NPC 不存在' });
    if (!message) return res.status(400).json({ error: '消息不能为空' });

    // 对话积分（2分/次，每日上限20）
    let chatPointsAwarded = 0;
    const today = new Date().toISOString().slice(0, 10);
    const todayTotal = get(
      "SELECT COALESCE(SUM(amount),0) as total FROM points_log WHERE user_id = ? AND reason = 'npc_chat' AND date(created_at) = ?",
      [req.user.id, today]
    );
    if ((todayTotal?.total || 0) < 20) {
      chatPointsAwarded = 2;
      run('UPDATE users SET points = points + 2 WHERE id = ?', [req.user.id]);
      run('INSERT INTO points_log (user_id, amount, reason, detail) VALUES (?, ?, ?, ?)',
        [req.user.id, 2, 'npc_chat', `与${npc.name}对话`]);
    }

    // 保存用户消息
    run('INSERT INTO npc_chats (user_id, npc_id, role, content) VALUES (?, ?, ?, ?)', [req.user.id, npcId, 'user', message]);

    // 获取对话历史
    const history = all('SELECT role, content FROM npc_chats WHERE user_id = ? AND npc_id = ? ORDER BY created_at DESC LIMIT 10', [req.user.id, npcId]).reverse();

    // 获取用户已收集的图鉴
    const userCollections = all('SELECT item_id FROM collections WHERE user_id = ?', [req.user.id]);
    const collectedSet = new Set(userCollections.map(c => c.item_id));

    // 获取可奖励物品（未收集的）
    const rewardable = getRewardableItems(npcId).filter(i => !collectedSet.has(i.id));
    const progress = get('SELECT * FROM game_progress WHERE user_id = ?', [req.user.id]);
    const pearlCount = progress ? JSON.parse(progress.pearls_collected || '[]').length : 0;

    // 构建系统提示词 - 让AI主动提问并判断回答
    const quizItems = rewardable.slice(0, 3).map(i => `${i.name}(${i.id})`).join('、');
    const systemPrompt = `你是微信小程序游戏「海上仙山·象山奇遇」中的NPC角色。游戏背景设定在浙江省宁波市象山县。

${npc.systemPrompt}

当前场景：石浦古城
玩家已收集海灵珠：${pearlCount}/7

【重要：互动问答机制】
你在对话中要自然地向玩家提出关于象山文化、美食、历史、海洋知识的问题。
提问要符合你的角色身份，自然融入对话，不要生硬。

当玩家回答了你的问题时，你需要判断回答是否正确或合理。

回复格式要求：
- 如果玩家回答正确/合理，在回复末尾加上标记：[REWARD:物品ID:积分数]
  例如：[REWARD:f_xiabing:15] 表示奖励虾饼图鉴+15积分
- 如果玩家回答错误，给予鼓励和提示，不加REWARD标记
- 如果是普通对话（非问答），正常回复并在合适时机抛出新问题
- 每次只奖励一个物品，积分5-30之间

可奖励的图鉴物品（玩家尚未收集的）：${quizItems || '暂无可奖励物品'}
如果没有可奖励物品，仍然可以提问互动，奖励积分：[REWARD:none:10]

问题示例（根据角色选择合适的）：
- 老渔翁：东海四大经济鱼类是哪些？象山开渔节是几月？带鱼为什么叫带鱼？
- 庙祝老陈：关帝庙供奉的是谁？"义薄云天"说的是谁的故事？石浦古城有多少年历史？
- 虾饼阿婆：虾饼的主要食材是什么？食饼筒里最不能少的是什么？象山最有名的海鲜是什么？

回复控制在80字以内。保持角色性格。`;

    const messages = [
      { role: 'system', content: systemPrompt },
      ...history.map(h => ({ role: h.role, content: h.content })),
    ];

    let reply = await callAI(messages);
    if (!reply) {
      reply = npc.presets[0]?.a || '老朽一时语塞，稍后再来吧。';
    }

    // 解析奖励标记
    let reward = null;
    const rewardMatch = reply.match(/\[REWARD:([^:]+):(\d+)\]/);
    if (rewardMatch) {
      const itemId = rewardMatch[1];
      const points = Math.min(30, Math.max(5, parseInt(rewardMatch[2])));
      // 去掉标记
      reply = reply.replace(/\[REWARD:[^\]]+\]/, '').trim();

      // 发放奖励
      reward = { points };
      run('UPDATE users SET points = points + ? WHERE id = ?', [points, req.user.id]);
      run('INSERT INTO points_log (user_id, amount, reason, detail) VALUES (?, ?, ?, ?)',
        [req.user.id, points, 'quiz_reward', `答题奖励-${npc.name}`]);

      if (itemId !== 'none') {
        // 收集图鉴
        const item = Object.values(collections).flat().find(i => i.id === itemId);
        if (item && !collectedSet.has(itemId)) {
          run('INSERT OR IGNORE INTO collections (user_id, item_id, item_type) VALUES (?, ?, ?)',
            [req.user.id, itemId, item.type || 'food']);
          reward.item = { id: itemId, name: item.name, icon: item.icon, rarity: item.rarity, type: item.type };
        }
      }
    }

    // 保存AI回复
    run('INSERT INTO npc_chats (user_id, npc_id, role, content) VALUES (?, ?, ?, ?)', [req.user.id, npcId, 'assistant', reply]);

    const user = get('SELECT points FROM users WHERE id = ?', [req.user.id]);
    res.json({
      reply,
      source: 'ai',
      pointsAwarded: chatPointsAwarded + (reward?.points || 0),
      points: user?.points || 0,
      reward
    });
  })().catch(next);
});

router.get('/npc/:id', (req, res) => {
  const npc = npcs[req.params.id];
  if (!npc) return res.status(404).json({ error: 'NPC 不存在' });
  res.json({ id: npc.id, name: npc.name, scene: npc.scene, avatar: npc.avatar });
});

router.get('/npcs', (req, res) => {
  const list = Object.values(npcs).map(n => ({ id: n.id, name: n.name, scene: n.scene, avatar: n.avatar }));
  res.json({ npcs: list });
});

router.get('/npc/:id/shop', (req, res) => {
  const shop = Object.values(shops).find(s => s.npcId === req.params.id);
  if (!shop) return res.status(404).json({ error: '该NPC没有商店' });
  res.json({ shop });
});

module.exports = router;
