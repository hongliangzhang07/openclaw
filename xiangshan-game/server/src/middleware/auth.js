const { get } = require('../db');

function auth(req, res, next) {
  const token = req.headers.authorization?.replace('Bearer ', '');
  if (!token) return res.status(401).json({ error: '未登录' });

  const user = get('SELECT * FROM users WHERE token = ?', [token]);
  if (!user) return res.status(401).json({ error: 'token 无效' });

  req.user = user;
  next();
}

module.exports = auth;
