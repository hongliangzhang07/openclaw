const express = require('express');
const { all, get, run } = require('../db');
const auth = require('../middleware/auth');
const { exchangeProducts } = require('../data/shops');
const router = express.Router();

function generateCode() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  let code = '';
  for (let i = 0; i < 8; i++) code += chars[Math.floor(Math.random() * chars.length)];
  return code;
}

// List exchange products
router.get('/products', (req, res) => {
  res.json({ products: exchangeProducts });
});

// Redeem points for exchange code
router.post('/redeem', auth, (req, res) => {
  const { productId } = req.body;
  const product = exchangeProducts.find(p => p.id === productId);
  if (!product) return res.status(404).json({ error: '兑换商品不存在' });

  const user = get('SELECT points FROM users WHERE id = ?', [req.user.id]);
  if ((user?.points || 0) < product.cost) {
    return res.status(400).json({ error: '积分不足', need: product.cost, have: user?.points || 0 });
  }

  // Generate unique code
  let code;
  for (let i = 0; i < 10; i++) {
    code = generateCode();
    const exists = get('SELECT id FROM exchange_codes WHERE code = ?', [code]);
    if (!exists) break;
  }

  // Deduct points and create code
  run('UPDATE users SET points = points - ? WHERE id = ?', [product.cost, req.user.id]);
  run('INSERT INTO points_log (user_id, amount, reason, detail) VALUES (?, ?, ?, ?)',
    [req.user.id, -product.cost, 'exchange', product.name]);
  run('INSERT INTO exchange_codes (user_id, code, product_id, product_name, points_cost) VALUES (?, ?, ?, ?, ?)',
    [req.user.id, code, product.id, product.name, product.cost]);

  const newUser = get('SELECT points FROM users WHERE id = ?', [req.user.id]);
  res.json({ success: true, code, product: product.name, points: newUser?.points || 0 });
});

// Exchange history
router.get('/history', auth, (req, res) => {
  const records = all(
    'SELECT code, product_name, points_cost, status, created_at, verified_at FROM exchange_codes WHERE user_id = ? ORDER BY created_at DESC',
    [req.user.id]
  );
  res.json({ records });
});

// Verify exchange code (for merchants)
router.post('/verify', (req, res) => {
  const { code } = req.body;
  if (!code) return res.status(400).json({ error: '请提供兑换码' });

  const record = get('SELECT * FROM exchange_codes WHERE code = ?', [code.toUpperCase()]);
  if (!record) return res.status(404).json({ error: '兑换码不存在' });
  if (record.status === 'used') return res.status(400).json({ error: '兑换码已使用', verified_at: record.verified_at });

  run("UPDATE exchange_codes SET status = 'used', verified_at = datetime('now') WHERE id = ?", [record.id]);
  res.json({ success: true, product: record.product_name, message: '核销成功！' });
});

module.exports = router;
