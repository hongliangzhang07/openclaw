const express = require('express');
const { get, run, all } = require('../db');
const auth = require('../middleware/auth');
const { generateImage, PROMPT_TEMPLATES } = require('../utils/imageGen');
const router = express.Router();

// Generate image for a collection item
router.post('/collection', auth, async (req, res) => {
  try {
    const { itemId, itemType, name, desc } = req.body;
    if (!itemId || !itemType || !name) {
      return res.status(400).json({ error: '参数不完整' });
    }

    const templateFn = PROMPT_TEMPLATES[itemType];
    if (!templateFn) return res.status(400).json({ error: '不支持的图鉴类型' });

    const prompt = templateFn(name, desc || '');
    const result = await generateImage(prompt, '1024x1024', itemType, name);

    if (result.url) {
      try {
        run('INSERT OR REPLACE INTO item_images (item_id, image_url, prompt) VALUES (?, ?, ?)',
          [itemId, result.url, prompt]);
      } catch (e) { /* ignore */ }
    }

    res.json({ url: result.url, placeholder: result.placeholder, cached: result.cached, error: result.error });
  } catch (e) {
    console.error('Collection image error:', e);
    res.status(500).json({ error: '生成失败' });
  }
});

// Generate scene background
router.post('/scene', auth, async (req, res) => {
  try {
    const { description, size } = req.body;
    if (!description) return res.status(400).json({ error: '请提供场景描述' });

    const prompt = PROMPT_TEMPLATES.scene(description);
    const result = await generateImage(prompt, size || '1024x1024', 'scene', description);
    res.json({ url: result.url, placeholder: result.placeholder, cached: result.cached, error: result.error });
  } catch (e) {
    console.error('Scene image error:', e);
    res.status(500).json({ error: '生成失败' });
  }
});

// Generate shop item icon
router.post('/shop-item', auth, async (req, res) => {
  try {
    const { name, desc } = req.body;
    if (!name) return res.status(400).json({ error: '请提供商品名称' });

    const prompt = PROMPT_TEMPLATES.shop_item(name, desc || '');
    const result = await generateImage(prompt, '512x512', 'shop_item', name);
    res.json({ url: result.url, placeholder: result.placeholder, cached: result.cached, error: result.error });
  } catch (e) {
    console.error('Shop item image error:', e);
    res.status(500).json({ error: '生成失败' });
  }
});

// Get cached image for an item
router.get('/item/:itemId', (req, res) => {
  const record = get('SELECT image_url FROM item_images WHERE item_id = ?', [req.params.itemId]);
  if (record) return res.json({ url: record.image_url });
  res.json({ url: null });
});

// Batch get images for multiple items
router.post('/batch', (req, res) => {
  const { itemIds } = req.body;
  if (!itemIds || !Array.isArray(itemIds)) return res.status(400).json({ error: '参数不完整' });

  const result = {};
  for (const id of itemIds) {
    const record = get('SELECT image_url FROM item_images WHERE item_id = ?', [id]);
    if (record) result[id] = record.image_url;
  }
  res.json({ images: result });
});

module.exports = router;
