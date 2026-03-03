#!/usr/bin/env python3
"""Generate RPG art assets using Zhipu GLM-Image API."""

import os
import sys
import time
import json
import base64
import urllib.request
import urllib.error

API_KEY = os.environ.get("ZHIPU_API_KEY", "9aaf25943494e0f414e1d74f5c02e8f5.ECAIGXwAEX1kdcvr")
API_URL = "https://open.bigmodel.cn/api/paas/v4/images/generations"
MODEL = "glm-image"
BASE_DIR = "/root/.openclaw/workspace/ai-gamedev-tools-site/demo/shanghai-rpg/assets"

ASSETS = [
    # Portraits
    ("portraits/linyuan.png", "像素风格游戏角色立绘，中国年轻男子，短发，穿灰色运动服，手腕戴蓝色发光手环，科幻风格，白色背景，高清"),
    ("portraits/shenyue.png", "像素风格游戏角色立绘，1930年代上海女记者，短发齐耳，穿深蓝旗袍，手持老式相机，复古风格，白色背景，高清"),
    ("portraits/fangbo.png", "像素风格游戏角色立绘，60多岁中国老教授，穿旧式西装戴圆框眼镜，白发，手持发光装置，白色背景，高清"),
    ("portraits/kman.png", "像素风格游戏角色立绘，神秘男子穿黑色长风衣，半张脸有金属植入物，赛博朋克风格，白色背景，高清"),
    # Backgrounds
    ("backgrounds/bund_street.png", "俯视角2D游戏场景，1935年上海外滩街道，万国建筑群，黄包车，旗袍行人，复古色调，像素风格，高清"),
    ("backgrounds/institute.png", "俯视角2D游戏场景，1930年代物理研究所内部，实验设备，特斯拉线圈，真空管，复古科幻风格，像素风格，高清"),
    ("backgrounds/ballroom.png", "俯视角2D游戏场景，1930年代上海百乐门舞厅，水晶吊灯，舞池，爵士乐队，奢华复古，像素风格，高清"),
    ("backgrounds/alley.png", "俯视角2D游戏场景，1930年代上海法租界小巷，青砖墙，石板路，墙上有蓝色发光裂缝，神秘氛围，像素风格，高清"),
    ("backgrounds/wukang.png", "俯视角2D游戏场景，1935年武康路，法国梧桐，天空有蓝色闪电裂隙，科幻复古混搭，像素风格，高清"),
    ("backgrounds/secret_lab.png", "俯视角2D游戏场景，地下秘密实验室，特斯拉线圈，发光设备，蒸汽朋克风格，像素风格，高清"),
    # UI
    ("ui/title_bg.png", "游戏标题画面背景，1935年上海外滩夜景，霓虹灯，黄浦江，天空有蓝色时间裂隙，科幻复古混搭，电影感，高清"),
    # Items
    ("items/aria_watch.png", "游戏物品图标，蓝色发光智能手环，科幻风格，透明背景，像素风格，高清"),
    ("items/camera.png", "游戏物品图标，老式蔡司相机，复古风格，透明背景，像素风格，高清"),
    ("items/crystal.png", "游戏物品图标，发蓝光的水晶碎片，时间碎片，科幻风格，透明背景，像素风格，高清"),
    ("items/chip.png", "游戏物品图标，未来科技芯片，印着2077字样，科幻风格，透明背景，像素风格，高清"),
]

def generate_image(prompt: str, output_path: str) -> bool:
    """Call Zhipu API to generate an image and save it."""
    payload = json.dumps({"model": MODEL, "prompt": prompt}).encode("utf-8")
    req = urllib.request.Request(
        API_URL,
        data=payload,
        headers={
            "Content-Type": "application/json",
            "Authorization": f"Bearer {API_KEY}",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        # Extract image - could be base64 or url
        img_data = data.get("data", [{}])[0]
        if "b64_json" in img_data:
            img_bytes = base64.b64decode(img_data["b64_json"])
        elif "url" in img_data:
            with urllib.request.urlopen(img_data["url"], timeout=60) as img_resp:
                img_bytes = img_resp.read()
        else:
            print(f"  ERROR: Unexpected response format: {json.dumps(data, ensure_ascii=False)[:200]}")
            return False
        os.makedirs(os.path.dirname(output_path), exist_ok=True)
        with open(output_path, "wb") as f:
            f.write(img_bytes)
        return True
    except urllib.error.HTTPError as e:
        body = e.read().decode("utf-8", errors="replace")[:300]
        print(f"  HTTP {e.code}: {body}")
        return False
    except Exception as e:
        print(f"  ERROR: {e}")
        return False

def main():
    total = len(ASSETS)
    success = 0
    skipped = 0
    failed = 0
    for i, (rel_path, prompt) in enumerate(ASSETS, 1):
        full_path = os.path.join(BASE_DIR, rel_path)
        print(f"[{i}/{total}] {rel_path}")
        if os.path.exists(full_path):
            print(f"  SKIP (already exists)")
            skipped += 1
            continue
        print(f"  Generating...")
        if generate_image(prompt, full_path):
            fsize = os.path.getsize(full_path)
            print(f"  OK ({fsize} bytes)")
            success += 1
        else:
            print(f"  FAILED")
            failed += 1
        if i < total:
            time.sleep(2)
    print(f"\nDone: {success} generated, {skipped} skipped, {failed} failed")

if __name__ == "__main__":
    main()
