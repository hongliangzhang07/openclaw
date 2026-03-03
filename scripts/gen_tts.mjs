import { createRequire } from 'module';
const require = createRequire(import.meta.url);
const { ttsSave } = require('./node_modules/edge-tts/out/index.js');
import { readFileSync, existsSync, mkdirSync } from 'fs';
import { join } from 'path';

const OUT_DIR = '/root/.openclaw/workspace/ai-gamedev-tools-site/demo/audio/tts';
mkdirSync(OUT_DIR, { recursive: true });

const VOICES = {
  linyuan: 'zh-CN-YunxiNeural',
  shenyue: 'zh-CN-XiaoyiNeural',
  fangbo: 'zh-CN-YunjianNeural',
  kman: 'zh-CN-YunxiaNeural',
  narration: 'zh-CN-XiaoxiaoNeural'
};

const html = readFileSync('/root/.openclaw/workspace/ai-gamedev-tools-site/demo/shanghai-story.html', 'utf8');
const m = html.match(/const STORY=(\{[\s\S]*?\});/);
if (!m) { console.error('STORY not found'); process.exit(1); }
let STORY;
eval('STORY=' + m[1]);

const keys = Object.keys(STORY);
const textNodes = keys.filter(k => STORY[k].text && STORY[k].text.trim());
console.log(`Found ${textNodes.length} nodes with text`);

async function main() {
  let done = 0, skip = 0, fail = 0;
  for (const key of textNodes) {
    const node = STORY[key];
    const voice = node.speaker ? (VOICES[node.speaker] || VOICES.narration) : VOICES.narration;
    const outFile = join(OUT_DIR, `${key}.mp3`);
    
    if (existsSync(outFile)) {
      skip++;
      continue;
    }
    
    let text = node.text.replace(/「ARIA」/g, '').replace(/「|」/g, '').trim();
    console.log(`🎙️  [${++done}/${textNodes.length}] ${key} (${node.speaker || '旁白'})`);
    
    try {
      await ttsSave({ text, voice, path: outFile });
      console.log(`  ✅ 完成: ${key}.mp3`);
    } catch (e) {
      console.error(`  ❌ 失败: ${key} - ${e.message}`);
      fail++;
    }
    
    await new Promise(r => setTimeout(r, 300));
  }
  console.log(`\n✨ 完成！生成: ${done-fail}, 跳过: ${skip}, 失败: ${fail}`);
}

main().catch(e => { console.error(e); process.exit(1); });
