const express = require('express');
const { all, get, run } = require('../db');
const auth = require('../middleware/auth');
const router = express.Router();

// 获取留言墙（只显示7天内的）
router.get('/notes', (req, res) => {
  const notes = all(
    `SELECT id, nickname, content, color, x, y, rotation, created_at
     FROM wall_notes
     WHERE created_at > datetime('now', '-7 days')
     ORDER BY created_at DESC
     LIMIT 50`
  );
  res.json({ notes });
});

// 发布留言（需登录，每人每天最多3条）
router.post('/notes', auth, (req, res) => {
  const { content, nickname } = req.body;
  if (!content || !content.trim()) return res.status(400).json({ error: '留言不能为空' });
  if (content.length > 50) return res.status(400).json({ error: '留言最多50字' });

  const today = new Date().toISOString().slice(0, 10);
  const todayCount = get(
    "SELECT COUNT(*) as cnt FROM wall_notes WHERE user_id = ? AND date(created_at) = ?",
    [req.user.id, today]
  );
  if ((todayCount?.cnt || 0) >= 3) {
    return res.status(429).json({ error: '今天已经贴了3张便签啦，明天再来吧' });
  }

  const colors = ['#fff5d4', '#d4f5ff', '#ffd4e8', '#d4ffd8', '#f0d4ff', '#ffe4d4', '#d4e8ff'];
  const color = colors[Math.floor(Math.random() * colors.length)];
  const x = 5 + Math.random() * 75;
  const y = 5 + Math.random() * 70;
  const rotation = -12 + Math.random() * 24;
  const name = (nickname || '').trim().slice(0, 8) || '匿名旅人';

  run(
    'INSERT INTO wall_notes (user_id, nickname, content, color, x, y, rotation) VALUES (?, ?, ?, ?, ?, ?, ?)',
    [req.user.id, name, content.trim(), color, x, y, rotation]
  );

  // 奖励2积分
  run('UPDATE users SET points = points + 2 WHERE id = ?', [req.user.id]);
  run('INSERT INTO points_log (user_id, amount, reason, detail) VALUES (?, ?, ?, ?)',
    [req.user.id, 2, 'wall_note', '景点留言']);

  const user = get('SELECT points FROM users WHERE id = ?', [req.user.id]);
  const note = get('SELECT * FROM wall_notes WHERE user_id = ? ORDER BY id DESC LIMIT 1', [req.user.id]);

  res.json({ note, points: user?.points || 0, pointsAwarded: 2 });
});

// 删除自己的留言
router.delete('/notes/:id', auth, (req, res) => {
  const note = get('SELECT * FROM wall_notes WHERE id = ?', [req.params.id]);
  if (!note) return res.status(404).json({ error: '留言不存在' });
  if (note.user_id !== req.user.id) return res.status(403).json({ error: '只能删除自己的留言' });
  run('DELETE FROM wall_notes WHERE id = ?', [req.params.id]);
  res.json({ ok: true });
});

module.exports = router;
