const express = require('express');
const { v4: uuidv4 } = require('uuid');
const { get, run } = require('../db');
const router = express.Router();

router.post('/register', (req, res) => {
  const { username, nickname } = req.body;
  if (!username) return res.status(400).json({ error: '用户名不能为空' });

  const existing = get('SELECT id FROM users WHERE username = ?', [username]);
  if (existing) return res.status(400).json({ error: '用户名已存在' });

  const token = uuidv4();
  const { lastId } = run('INSERT INTO users (username, nickname, token) VALUES (?, ?, ?)', [username, nickname || username, token]);
  run('INSERT INTO game_progress (user_id) VALUES (?)', [lastId]);

  res.json({ token, userId: lastId, nickname: nickname || username });
});

router.post('/login', (req, res) => {
  const { username } = req.body;
  if (!username) return res.status(400).json({ error: '用户名不能为空' });

  const user = get('SELECT * FROM users WHERE username = ?', [username]);
  if (!user) return res.status(404).json({ error: '用户不存在' });

  run('UPDATE users SET last_login_at = datetime("now") WHERE id = ?', [user.id]);
  res.json({ token: user.token, userId: user.id, nickname: user.nickname });
});

module.exports = router;
