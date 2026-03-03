const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const HUNYUAN_API_KEY = process.env.HUNYUAN_API_KEY;
const HUNYUAN_IMAGE_URL = 'https://api.hunyuan.cloud.tencent.com/v1/images/generations';
const IMAGE_DIR = path.join(__dirname, '..', '..', 'public', 'images');
const IMAGE_URL_PREFIX = '/images';

if (!fs.existsSync(IMAGE_DIR)) fs.mkdirSync(IMAGE_DIR, { recursive: true });

const PROMPT_TEMPLATES = {
  food: (name, desc) => `水墨风格的中国传统美食插画，${name}，${desc}，精致摆盘，米色背景，东方美学，细腻笔触`,
  fish: (name, desc) => `水墨风格的中国画，${name}在海中游动，${desc}，淡蓝色水波，留白构图，传统工笔画风格`,
  intangible: (name, desc) => `水墨风格的中国非遗文化插画，${name}，${desc}，传统技艺展示，古朴典雅，东方意境`,
  shell: (name, desc) => `水墨风格的贝壳插画，${name}，${desc}，沙滩背景，细腻质感，淡雅色调，中国画风格`,
  scene: (desc) => `水墨山水画风格，${desc}，远山近水，渔船点缀，意境悠远，中国传统绘画`,
  shop_item: (name, desc) => `水墨风格的中国特产小图标，${name}，${desc}，简洁构图，白色背景，精致细腻`,
};

// Emoji placeholders for when AI generation is unavailable
const EMOJI_PLACEHOLDERS = {
  food: ['🍜', '🥟', '🍡', '🍘', '🥢', '🍲', '🦐', '🦀'],
  fish: ['🐟', '🐠', '🦑', '🐙', '🦐', '🦞', '🦀', '🐚'],
  intangible: ['🏮', '🎋', '🎭', '🎨', '📜', '⛩️', '🎐', '🧧'],
  shell: ['🐚', '🐌', '🦪', '🐡', '🐠', '🐙', '🦑', '🐟'],
  scene: ['🏔️', '🌊', '⛵', '🌅', '🏯', '🌁', '🏖️', '🌄'],
  shop_item: ['🎁', '🛍️', '🏷️', '🎀', '💝', '🎊', '🎉', '🎈'],
};

function promptHash(prompt) {
  return crypto.createHash('md5').update(prompt).digest('hex').slice(0, 12);
}

function getCachedImage(hash) {
  try {
    const files = fs.readdirSync(IMAGE_DIR);
    const match = files.find(f => f.startsWith(hash));
    if (match) return `${IMAGE_URL_PREFIX}/${match}`;
  } catch (e) {}
  return null;
}

function getPlaceholderImage(category, name) {
  const emojis = EMOJI_PLACEHOLDERS[category] || EMOJI_PLACEHOLDERS.food;
  const index = name.length % emojis.length;
  return { url: null, placeholder: emojis[index], cached: false };
}

async function generateImage(prompt, size = '1024x1024', category = 'food', name = '') {
  const hash = promptHash(prompt);
  const cached = getCachedImage(hash);
  if (cached) return { url: cached, cached: true };

  // Try Hunyuan Image API (OpenAI-compatible format)
  if (HUNYUAN_API_KEY) {
    try {
      const resp = await fetch(HUNYUAN_IMAGE_URL, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${HUNYUAN_API_KEY}`
        },
        body: JSON.stringify({ model: 'hunyuan-image-gen', prompt, n: 1, size })
      });

      if (!resp.ok) {
        const errText = await resp.text();
        console.log(`Hunyuan Image API returned ${resp.status}:`, errText.slice(0, 200));
        // API not available or quota exceeded, return placeholder
        return getPlaceholderImage(category, name);
      }

      const data = await resp.json();
      const imageUrl = data.data?.[0]?.url;
      const b64 = data.data?.[0]?.b64_json;

      if (b64) {
        const filename = `${hash}.png`;
        fs.writeFileSync(path.join(IMAGE_DIR, filename), Buffer.from(b64, 'base64'));
        return { url: `${IMAGE_URL_PREFIX}/${filename}`, cached: false };
      } else if (imageUrl) {
        const imgResp = await fetch(imageUrl);
        if (!imgResp.ok) return { url: imageUrl, cached: false };
        const buffer = Buffer.from(await imgResp.arrayBuffer());
        const ext = imageUrl.includes('.jpg') ? 'jpg' : 'png';
        const filename = `${hash}.${ext}`;
        fs.writeFileSync(path.join(IMAGE_DIR, filename), buffer);
        return { url: `${IMAGE_URL_PREFIX}/${filename}`, cached: false };
      }
    } catch (e) {
      console.error('Image generation error:', e.message);
    }
  }

  // Return placeholder if API not available
  return getPlaceholderImage(category, name);
}

module.exports = { generateImage, PROMPT_TEMPLATES, promptHash, getPlaceholderImage };
