#!/usr/bin/env python3
"""GLM-Image 图片生成工具 - 使用 curl 调用"""
import os, sys, time, json, subprocess

API_KEY = "9aaf25943494e0f414e1d74f5c02e8f5.ECAIGXwAEX1kdcvr"
API_URL = "https://open.bigmodel.cn/api/paas/v4/images/generations"
OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "images")

def generate(prompt, size="1024x1024"):
    os.makedirs(OUT_DIR, exist_ok=True)
    print(f"🎨 正在生成图片...", flush=True)
    print(f"📝 提示词: {prompt}", flush=True)
    print(f"🤖 模型: glm-image | 📐 尺寸: {size}", flush=True)

    body = json.dumps({"model": "glm-image", "prompt": prompt, "size": size})
    result = subprocess.run([
        "curl", "-s", "--max-time", "120",
        "-X", "POST", API_URL,
        "-H", "Content-Type: application/json",
        "-H", f"Authorization: Bearer {API_KEY}",
        "-d", body
    ], capture_output=True, text=True)

    if result.returncode != 0:
        print(f"❌ curl 失败: {result.stderr}", flush=True)
        sys.exit(1)

    try:
        data = json.loads(result.stdout)
    except:
        print(f"❌ 解析失败: {result.stdout[:200]}", flush=True)
        sys.exit(1)

    if "error" in data:
        print(f"❌ 生成失败: {data['error'].get('message', data['error'])}", flush=True)
        sys.exit(1)

    img_url = data.get("data", [{}])[0].get("url")
    if not img_url:
        print("❌ 未获取到图片 URL", flush=True)
        sys.exit(1)

    print(f"🔗 图片URL: {img_url[:80]}...", flush=True)

    ts = int(time.time())
    filepath = os.path.join(OUT_DIR, f"glm_{ts}.png")
    subprocess.run(["curl", "-s", "-o", filepath, img_url], check=True)
    print(f"💾 已保存: {filepath}", flush=True)
    return filepath

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("用法: python3 glm_image.py \"提示词\"")
        sys.exit(1)
    generate(sys.argv[1])
