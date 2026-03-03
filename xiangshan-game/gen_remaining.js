const fs = require('fs');
const path = require('path');

const API_KEY = process.env.ZHIPU_API_KEY || (() => { throw new Error('请设置环境变量 ZHIPU_API_KEY'); })();
const API_URL = 'https://open.bigmodel.cn/api/paas/v4/images/generations';

const tasks = [
  // 非遗 8张
  { file: 'intangible/fish_lantern.png', prompt: '中国象山鱼灯，竹篾骨架绸布蒙面，彩绘金鱼造型，元宵花灯，暖黄灯光，中国传统工艺，水墨画风格，白色背景' },
  { file: 'intangible/fishing_song.png', prompt: '中国渔民在海边拉网唱号子，日出大海，渔船桅杆，劳动场景，水墨画风格，中国传统绘画，白色背景' },
  { file: 'intangible/fishing_net_craft.png', prompt: '中国渔家老人手工编织渔网，竹梭穿线，渔村院落，传统手工艺，水墨画风格，白色背景' },
  { file: 'intangible/shipu_ancient.png', prompt: '中国石浦古城全景，明清古建筑，青石板街巷，依山面海，古城门楼，水墨画风格，中国传统绘画，白色背景' },
  { file: 'intangible/kaiyujie.png', prompt: '中国象山开渔节，千帆竞发，渔船挂红旗出海，祭海仪式，壮观场面，水墨画风格，中国传统绘画，白色背景' },
  { file: 'intangible/bamboo_carving.png', prompt: '中国竹雕工艺品，精美竹刻山水花鸟，毛竹材质，匠人雕刻，传统手工艺，水墨画风格，白色背景' },
  { file: 'intangible/sea_salt.png', prompt: '中国传统海盐制作，盐田晒盐，海水结晶，白色盐堆，海边盐场，水墨画风格，中国传统绘画，白色背景' },
  { file: 'intangible/mazu_temple.png', prompt: '中国妈祖庙天后宫，香火鼎盛，渔民祈福，妈祖神像，红色庙宇，水墨画风格，中国传统绘画，白色背景' },
  // 贝壳补充 6张
  { file: 'shell/fan_shell.png', prompt: '扇贝壳，优雅扇形，放射状纹理，米白色，沙滩上的贝壳，水彩画风格，白色背景' },
  { file: 'shell/horn_shell.png', prompt: '牛角贝，弯月形贝壳，深棕色有光泽，海洋贝壳标本，水彩画风格，白色背景' },
  { file: 'shell/sky_snail.png', prompt: '天螺，小巧玲珑螺壳，精致螺旋纹，浅粉色，海边贝壳，水彩画风格，白色背景' },
  { file: 'shell/purple_shell.png', prompt: '紫贝，罕见紫色贝壳，神秘紫光，光滑表面，珍稀海洋贝壳，水彩画风格，白色背景' },
  { file: 'shell/golden_snail.png', prompt: '金丝螺壳，金色螺壳，表面金丝纹路，华丽珍贵，传说级海洋宝物，水彩画风格，白色背景' },
  { file: 'shell/mandarin_shell.png', prompt: '鸳鸯贝，成双心形贝壳，天然水墨纹理，粉白色，爱情象征，水彩画风格，白色背景' },
];

const BASE = '/root/.openclaw/workspace/xiangshan-game/server/public/images';

async function generate(task) {
  const outPath = path.join(BASE, task.file);
  const dir = path.dirname(outPath);
  if (!fs.existsSync(dir)) fs.mkdirSync(dir, { recursive: true });
  if (fs.existsSync(outPath)) { console.log(`SKIP ${task.file}`); return true; }

  for (let retry = 0; retry < 3; retry++) {
    try {
      console.log(`GEN ${task.file} (attempt ${retry+1})...`);
      const resp = await fetch(API_URL, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${API_KEY}` },
        body: JSON.stringify({ model: 'glm-image', prompt: task.prompt, size: '1024x1024' })
      });
      const data = await resp.json();
      if (data.error) {
        console.log(`  ERR: ${data.error.message}`);
        if (data.error.code === '1302') { await new Promise(r => setTimeout(r, 20000)); continue; }
        return false;
      }
      const imgUrl = data.data?.[0]?.url;
      if (!imgUrl) { console.log('  No URL'); return false; }
      const imgResp = await fetch(imgUrl);
      const buf = Buffer.from(await imgResp.arrayBuffer());
      fs.writeFileSync(outPath, buf);
      console.log(`  OK ${task.file} (${(buf.length/1024).toFixed(0)}KB)`);
      return true;
    } catch (e) {
      console.log(`  FAIL: ${e.message}`);
      await new Promise(r => setTimeout(r, 15000));
    }
  }
  return false;
}

(async () => {
  let ok = 0, fail = 0;
  for (const task of tasks) {
    const success = await generate(task);
    if (success) ok++; else fail++;
    await new Promise(r => setTimeout(r, 16000));
  }
  console.log(`\nDONE: ${ok} ok, ${fail} fail`);
})();
