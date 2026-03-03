const express = require('express');
const { get, run } = require('../db');
const auth = require('../middleware/auth');
const { shops } = require('../data/shops');
const router = express.Router();

// List all shops
router.get('/', (req, res) => {
  const list = Object.values(shops).map(s => ({
    id: s.id, name: s.name, icon: s.icon, desc: s.desc,
    items: s.items.map(i => ({ id: i.id, name: i.name, price: i.price, icon: i.icon, desc: i.desc }))
  }));
  res.json({ shops: list });
});

// Get single shop
router.get('/:id', (req, res) => {
  const shop = shops[req.params.id];
  if (!shop) return res.status(404).json({ error: '商店不存在' });
  res.json({ shop: { id: shop.id, name: shop.name, icon: shop.icon, desc: shop.desc, items: shop.items } });
});

// Purchase item
router.post('/buy', auth, (req, res) => {
  const { shopId, itemId } = req.body;
  const shop = shops[shopId];
  if (!shop) return res.status(404).json({ error: '商店不存在' });

  const item = shop.items.find(i => i.id === itemId);
  if (!item) return res.status(404).json({ error: '商品不存在' });

  const user = get('SELECT points FROM users WHERE id = ?', [req.user.id]);
  if ((user?.points || 0) < item.price) {
    return res.status(400).json({ error: '积分不足', need: item.price, have: user?.points || 0 });
  }

  // Deduct points
  run('UPDATE users SET points = points - ? WHERE id = ?', [item.price, req.user.id]);
  run('INSERT INTO points_log (user_id, amount, reason, detail) VALUES (?, ?, ?, ?)',
    [req.user.id, -item.price, 'shop_purchase', `${shop.name}: ${item.name}`]);

  // Record purchase
  run('INSERT INTO purchases (user_id, shop_id, item_id, item_name, price) VALUES (?, ?, ?, ?, ?)',
    [req.user.id, shopId, itemId, item.name, item.price]);

  // If item has collectId, auto-collect
  if (item.collectId) {
    try {
      run('INSERT INTO collections (user_id, item_id, item_type) VALUES (?, ?, ?)',
        [req.user.id, item.collectId, 'food']);
    } catch (e) { /* already collected */ }
  }

  const newUser = get('SELECT points FROM users WHERE id = ?', [req.user.id]);
  res.json({ success: true, points: newUser?.points || 0, message: `成功购买 ${item.name}！` });
});

module.exports = router;
