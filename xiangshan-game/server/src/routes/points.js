const express = require('express');
const { all, get, run } = require('../db');
const auth = require('../middleware/auth');
const router = express.Router();

// Get user points
router.get('/', auth, (req, res) => {
  const user = get('SELECT points FROM users WHERE id = ?', [req.user.id]);
  const logs = all('SELECT amount, reason, detail, created_at FROM points_log WHERE user_id = ? ORDER BY created_at DESC LIMIT 50', [req.user.id]);
  res.json({ points: user?.points || 0, logs });
});

// Add points (internal helper, also exposed for game completion)
function addPoints(userId, amount, reason, detail = '') {
  run('UPDATE users SET points = points + ? WHERE id = ?', [amount, userId]);
  run('INSERT INTO points_log (user_id, amount, reason, detail) VALUES (?, ?, ?, ?)', [userId, amount, reason, detail]);
  const user = get('SELECT points FROM users WHERE id = ?', [userId]);
  return user?.points || 0;
}

// Game completion - award points
router.post('/award', auth, (req, res) => {
  const { reason, detail, amount } = req.body;
  if (!reason || !amount) return res.status(400).json({ error: '参数不完整' });

  // Validate amount range
  const safeAmount = Math.min(Math.max(Math.floor(amount), 1), 100);

  // Check daily limits for certain reasons
  if (reason === 'npc_chat') {
    const today = new Date().toISOString().slice(0, 10);
    const todayTotal = get(
      "SELECT COALESCE(SUM(amount),0) as total FROM points_log WHERE user_id = ? AND reason = 'npc_chat' AND date(created_at) = ?",
      [req.user.id, today]
    );
    if ((todayTotal?.total || 0) >= 20) {
      return res.json({ points: get('SELECT points FROM users WHERE id = ?', [req.user.id])?.points || 0, awarded: 0, message: '今日对话积分已达上限' });
    }
  }

  if (reason === 'share') {
    const today = new Date().toISOString().slice(0, 10);
    const shared = get(
      "SELECT COUNT(*) as cnt FROM points_log WHERE user_id = ? AND reason = 'share' AND date(created_at) = ?",
      [req.user.id, today]
    );
    if ((shared?.cnt || 0) >= 1) {
      return res.json({ points: get('SELECT points FROM users WHERE id = ?', [req.user.id])?.points || 0, awarded: 0, message: '今日分享积分已领取' });
    }
  }

  const newPoints = addPoints(req.user.id, safeAmount, reason, detail || '');
  res.json({ points: newPoints, awarded: safeAmount });
});

module.exports = router;
module.exports.addPoints = addPoints;
