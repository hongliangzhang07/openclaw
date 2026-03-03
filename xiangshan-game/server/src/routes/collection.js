const express = require('express');
const { all, run, get } = require('../db');
const auth = require('../middleware/auth');
const collections = require('../data/collections');
const { generateImage, PROMPT_TEMPLATES } = require('../utils/imageGen');
const router = express.Router();

// Get user's collected items
router.get('/', auth, (req, res) => {
  const items = all('SELECT item_id, item_type, collected_at FROM collections WHERE user_id = ?', [req.user.id]);
  res.json({ items });
});

// Get full catalog with user's collection status
router.get('/catalog', auth, (req, res) => {
  const userItems = all('SELECT item_id FROM collections WHERE user_id = ?', [req.user.id]);
  const collectedSet = new Set(userItems.map(i => i.item_id));

  // Load all cached images
  const allImages = {};
  try {
    const imgs = all('SELECT item_id, image_url FROM item_images');
    for (const img of imgs) allImages[img.item_id] = img.image_url;
  } catch (e) { /* table may not exist yet */ }

  const catalog = {};
  for (const [type, items] of Object.entries(collections)) {
    catalog[type] = items.map(item => ({
      ...item,
      collected: collectedSet.has(item.id),
      image: allImages[item.id] || null
    }));
  }
  const total = Object.values(collections).reduce((s, arr) => s + arr.length, 0);
  const collected = userItems.length;
  res.json({ catalog, total, collected });
});

// Collect an item
router.post('/collect', auth, (req, res) => {
  const { itemId, itemType } = req.body;
  if (!itemId || !itemType) return res.status(400).json({ error: '参数不完整' });

  // Verify item exists in catalog
  const typeItems = collections[itemType];
  const item = typeItems?.find(i => i.id === itemId);
  if (!item) return res.status(404).json({ error: '图鉴项不存在' });

  try {
    run('INSERT INTO collections (user_id, item_id, item_type) VALUES (?, ?, ?)', [req.user.id, itemId, itemType]);

    // Award points based on rarity
    const pointsMap = { common: 5, rare: 15, legend: 30 };
    const pts = pointsMap[item.rarity] || 5;
    run('UPDATE users SET points = points + ? WHERE id = ?', [pts, req.user.id]);
    run('INSERT INTO points_log (user_id, amount, reason, detail) VALUES (?, ?, ?, ?)',
      [req.user.id, pts, 'collect', `收集图鉴: ${item.name}`]);

    const user = get('SELECT points FROM users WHERE id = ?', [req.user.id]);

    // Async generate AI image (don't block response)
    const templateFn = PROMPT_TEMPLATES[itemType];
    if (templateFn) {
      const prompt = templateFn(item.name, item.desc || '');
      generateImage(prompt, '1024x1024', itemType, item.name).then(result => {
        if (result.url) {
          try {
            run('INSERT OR REPLACE INTO item_images (item_id, image_url, prompt) VALUES (?, ?, ?)',
              [itemId, result.url, prompt]);
          } catch (e) { /* ignore */ }
        }
      }).catch(e => console.error('Auto image gen error:', e.message));
    }

    res.json({ success: true, message: `收集成功！获得${pts}积分`, points: user?.points || 0, pointsAwarded: pts });
  } catch (e) {
    if (e.message?.includes('UNIQUE')) return res.json({ success: false, message: '已经收集过了' });
    throw e;
  }
});

module.exports = router;
