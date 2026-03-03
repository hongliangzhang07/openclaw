const express = require('express');
const { all, get, run } = require('../db');
const auth = require('../middleware/auth');
const router = express.Router();

const STREAK_REWARDS = { 1: 10, 2: 10, 3: 30, 4: 10, 5: 10, 6: 10, 7: 100 };

function getReward(streak) {
  return STREAK_REWARDS[streak] || 10;
}

// Get checkin status
router.get('/status', auth, (req, res) => {
  const today = new Date().toISOString().slice(0, 10);
  const todayCheckin = get('SELECT * FROM daily_checkin WHERE user_id = ? AND checkin_date = ?', [req.user.id, today]);
  const recent = all(
    'SELECT checkin_date, streak, points_earned FROM daily_checkin WHERE user_id = ? ORDER BY checkin_date DESC LIMIT 30',
    [req.user.id]
  );
  const lastCheckin = recent[0];
  let currentStreak = lastCheckin?.streak || 0;

  res.json({
    checkedInToday: !!todayCheckin,
    currentStreak,
    recentCheckins: recent,
    nextReward: todayCheckin ? null : getReward((currentStreak % 7) + 1)
  });
});

// Do checkin
router.post('/', auth, (req, res) => {
  const today = new Date().toISOString().slice(0, 10);
  const existing = get('SELECT * FROM daily_checkin WHERE user_id = ? AND checkin_date = ?', [req.user.id, today]);
  if (existing) return res.json({ success: false, message: '今日已签到', points: get('SELECT points FROM users WHERE id = ?', [req.user.id])?.points || 0 });

  // Calculate streak
  const yesterday = new Date(Date.now() - 86400000).toISOString().slice(0, 10);
  const lastCheckin = get('SELECT streak FROM daily_checkin WHERE user_id = ? AND checkin_date = ?', [req.user.id, yesterday]);
  let streak = lastCheckin ? (lastCheckin.streak % 7) + 1 : 1;
  const reward = getReward(streak);

  run('INSERT INTO daily_checkin (user_id, checkin_date, streak, points_earned) VALUES (?, ?, ?, ?)',
    [req.user.id, today, streak, reward]);
  run('UPDATE users SET points = points + ? WHERE id = ?', [reward, req.user.id]);
  run('INSERT INTO points_log (user_id, amount, reason, detail) VALUES (?, ?, ?, ?)',
    [req.user.id, reward, 'checkin', `连续签到第${streak}天`]);

  const user = get('SELECT points FROM users WHERE id = ?', [req.user.id]);
  res.json({ success: true, streak, reward, points: user?.points || 0, message: `签到成功！连续${streak}天，获得${reward}积分` });
});

module.exports = router;
