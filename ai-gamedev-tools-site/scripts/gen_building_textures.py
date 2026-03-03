#!/usr/bin/env python3
"""
Generate building textures for Shanghai 3D city via 智谱 CogView API.
"""
import json, urllib.request, urllib.error, os, sys, time

API_KEY = "a6c3ccf62abf66c73c300273fb06ccc6.72nGfnjs8euNVuYz"
API_URL = "https://open.bigmodel.cn/api/paas/v4/images/generations"
OUT_DIR = "/root/.openclaw/workspace/ai-gamedev-tools-site/demo/img/shanghai/buildings"

buildings = [
    {
        "id": "pearl_tower",
        "prompt": "Oriental Pearl Tower Shanghai, front elevation view, pixel art style, detailed facade texture, night scene with colorful lights, dark background, game asset, 1930s retro-futuristic"
    },
    {
        "id": "shanghai_tower",
        "prompt": "Shanghai Tower skyscraper, front elevation view, pixel art style, twisted glass facade texture, blue-green glass panels, night scene, dark background, game asset"
    },
    {
        "id": "swfc",
        "prompt": "Shanghai World Financial Center building, front elevation view, pixel art style, dark glass facade with bottle opener top, night scene, dark background, game asset"
    },
    {
        "id": "jinmao",
        "prompt": "Jin Mao Tower Shanghai, front elevation view, pixel art style, art deco tiered facade, golden brown color, night scene, dark background, game asset"
    },
    {
        "id": "bund_customs",
        "prompt": "Shanghai Bund Customs House with clock tower, front elevation view, pixel art style, neoclassical European architecture, beige stone facade, night scene, game asset"
    },
    {
        "id": "bund_hsbc",
        "prompt": "HSBC Building on the Bund Shanghai, front elevation view, pixel art style, neoclassical dome and columns, beige stone, night scene, game asset"
    },
    {
        "id": "peace_hotel",
        "prompt": "Fairmont Peace Hotel Shanghai Bund, front elevation view, pixel art style, art deco green pyramid roof, 1930s architecture, night scene, game asset"
    },
    {
        "id": "yuyuan",
        "prompt": "Yu Garden Shanghai traditional Chinese architecture, front view, pixel art style, curved roofs, red walls, lanterns, night scene, game asset"
    }
]

os.makedirs(OUT_DIR, exist_ok=True)

def generate_image(prompt, filename):
    body = json.dumps({"model": "cogview-3-flash", "prompt": prompt, "size": "1024x1024"}).encode()
    req = urllib.request.Request(API_URL, data=body, headers={
        "Authorization": f"Bearer {API_KEY}",
        "Content-Type": "application/json"
    })
    try:
        resp = urllib.request.urlopen(req, timeout=60)
        data = json.loads(resp.read())
        img_url = data["data"][0]["url"]
        # Download image
        out_path = os.path.join(OUT_DIR, filename)
        urllib.request.urlretrieve(img_url, out_path)
        sz = os.path.getsize(out_path)
        print(f"  ✓ {filename} ({sz//1024}KB)")
        return True
    except Exception as e:
        print(f"  ✗ {filename}: {e}")
        return False

print(f"Generating {len(buildings)} building textures...")
for i, b in enumerate(buildings):
    print(f"[{i+1}/{len(buildings)}] {b['id']}")
    generate_image(b["prompt"], f"{b['id']}.png")
    if i < len(buildings) - 1:
        time.sleep(1)

print("\nDone! Files in:", OUT_DIR)
