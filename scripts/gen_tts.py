#!/usr/bin/env python3
"""Generate TTS audio for all story nodes using Edge TTS (Python)"""
import asyncio, json, re, os

OUT_DIR = '/root/.openclaw/workspace/ai-gamedev-tools-site/demo/audio/tts'
HTML_FILE = '/root/.openclaw/workspace/ai-gamedev-tools-site/demo/shanghai-story.html'
os.makedirs(OUT_DIR, exist_ok=True)

VOICES = {
    'linyuan': 'zh-CN-YunxiNeural',
    'shenyue': 'zh-CN-XiaoyiNeural',
    'fangbo': 'zh-CN-YunjianNeural',
    'kman': 'zh-CN-YunxiaNeural',
    'narration': 'zh-CN-XiaoxiaoNeural',
}

# Extract story nodes from HTML
with open(HTML_FILE, 'r') as f:
    html = f.read()

# Find all nodes with text
nodes = []
# Match patterns like: key:{...,text:'...',...}
pattern = r"(\w+):\{[^}]*text:'([^']+)'"
speaker_pattern = r"(\w+):\{[^}]*speaker:'(\w+)'[^}]*text:'([^']+)'"

# First get nodes with speakers
for m in re.finditer(speaker_pattern, html):
    key, speaker, text = m.group(1), m.group(2), m.group(3)
    nodes.append((key, speaker, text))

# Then get nodes without speakers (narration)
found_keys = {n[0] for n in nodes}
for m in re.finditer(pattern, html):
    key, text = m.group(1), m.group(2)
    if key not in found_keys and text.strip():
        nodes.append((key, 'narration', text))

# Sort by appearance order
all_keys_order = re.findall(r"^(\w+):\{", html[html.index('const STORY='):], re.MULTILINE)
key_order = {k: i for i, k in enumerate(all_keys_order)}
nodes.sort(key=lambda n: key_order.get(n[0], 999))

print(f"Found {len(nodes)} nodes with text")

async def generate_one(key, speaker, text):
    import edge_tts
    outfile = os.path.join(OUT_DIR, f"{key}.mp3")
    if os.path.exists(outfile) and os.path.getsize(outfile) > 100:
        return 'skip'
    
    voice = VOICES.get(speaker, VOICES['narration'])
    # Clean text
    text = text.replace('「ARIA」', '').replace('「', '').replace('」', '').strip()
    if not text:
        return 'empty'
    
    try:
        communicate = edge_tts.Communicate(text, voice)
        await communicate.save(outfile)
        size = os.path.getsize(outfile)
        print(f"  ✅ {key}.mp3 ({size//1024}KB) [{speaker}]")
        return 'ok'
    except Exception as e:
        print(f"  ❌ {key} - {e}")
        return 'fail'

async def main():
    ok = skip = fail = 0
    for i, (key, speaker, text) in enumerate(nodes):
        print(f"🎙️  [{i+1}/{len(nodes)}] {key}")
        result = await generate_one(key, speaker, text)
        if result == 'ok': ok += 1
        elif result == 'skip': skip += 1
        else: fail += 1
        await asyncio.sleep(0.2)
    
    print(f"\n✨ 完成！生成: {ok}, 跳过: {skip}, 失败: {fail}")

asyncio.run(main())
