#!/usr/bin/env python3
"""Batch generate 3D models from images using Tripo3D API."""

import json
import time
import urllib.request
import urllib.error
import os
import sys

API_KEY = "tsk_3u4HnFuQHMnomZeqCamjDXbq-ok1tlGyydvbaUrq0RU"
API_BASE = "https://api.tripo3d.ai/v2/openapi"
IMG_DIR = "/root/.openclaw/workspace/ai-gamedev-tools-site/demo/img/shanghai/buildings"
OUT_DIR = "/root/.openclaw/workspace/ai-gamedev-tools-site/demo/models/buildings"

BUILDINGS = [
    ("swfc.png", "swfc.glb"),
    ("jinmao.png", "jinmao.glb"),
    ("bund_customs.png", "bund_customs.glb"),
    ("bund_hsbc.png", "bund_hsbc.glb"),
    ("peace_hotel.png", "peace_hotel.glb"),
    ("yuyuan.png", "yuyuan.glb"),
]

HEADERS = {"Authorization": f"Bearer {API_KEY}"}


def api_get(path):
    req = urllib.request.Request(f"{API_BASE}{path}", headers=HEADERS)
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.loads(resp.read())


def api_post_json(path, data):
    body = json.dumps(data).encode()
    req = urllib.request.Request(
        f"{API_BASE}{path}", data=body,
        headers={**HEADERS, "Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.loads(resp.read())


def upload_image(filepath):
    """Upload image via multipart/form-data using urllib."""
    boundary = "----TripoUploadBoundary"
    filename = os.path.basename(filepath)
    with open(filepath, "rb") as f:
        file_data = f.read()

    body = (
        f"--{boundary}\r\n"
        f'Content-Disposition: form-data; name="file"; filename="{filename}"\r\n'
        f"Content-Type: image/png\r\n\r\n"
    ).encode() + file_data + f"\r\n--{boundary}--\r\n".encode()

    req = urllib.request.Request(
        f"{API_BASE}/upload", data=body,
        headers={
            **HEADERS,
            "Content-Type": f"multipart/form-data; boundary={boundary}",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        return json.loads(resp.read())


def poll_task(task_id, max_wait=300):
    """Poll task status every 5s until success/failure."""
    start = time.time()
    while time.time() - start < max_wait:
        result = api_get(f"/task/{task_id}")
        status = result.get("data", {}).get("status", "unknown")
        progress = result.get("data", {}).get("progress", 0)
        print(f"  status={status} progress={progress}", flush=True)
        if status == "success":
            return result
        if status in ("failed", "cancelled", "unknown"):
            print(f"  Task failed with status: {status}", flush=True)
            return None
        time.sleep(5)
    print("  Timed out waiting for task", flush=True)
    return None


def download_file(url, dest):
    req = urllib.request.Request(url)
    with urllib.request.urlopen(req, timeout=120) as resp:
        with open(dest, "wb") as f:
            while True:
                chunk = resp.read(65536)
                if not chunk:
                    break
                f.write(chunk)


def get_balance():
    result = api_get("/user/balance")
    return result.get("data", {}).get("balance", "?")


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    results = []
    
    print(f"Starting batch generation of {len(BUILDINGS)} buildings...\n", flush=True)

    for i, (img_name, glb_name) in enumerate(BUILDINGS):
        img_path = os.path.join(IMG_DIR, img_name)
        out_path = os.path.join(OUT_DIR, glb_name)

        # Skip if already exists
        if os.path.exists(out_path):
            size = os.path.getsize(out_path)
            print(f"[{i+1}/{len(BUILDINGS)}] {glb_name} already exists ({size/1024/1024:.1f}MB), skipping", flush=True)
            results.append((glb_name, "skipped", size))
            continue

        print(f"[{i+1}/{len(BUILDINGS)}] Processing {img_name} → {glb_name}", flush=True)

        try:
            # Step 1: Upload
            print("  Uploading image...", flush=True)
            upload_resp = upload_image(img_path)
            token = upload_resp.get("data", ).get("image_token")
            if not token:
                print(f"  Upload failed: {upload_resp}", flush=True)
                results.append((glb_name, "upload_failed", 0))
                continue
            print(f"  image_token: {token[:20]}...", flush=True)

            # Step 2: Create task
            print("  Creating task...", flush=True)
            task_resp = api_post_json("/task", {
                "type": "image_to_model",
                "file": {"type": "png", "file_token": token},
            })
            task_id = task_resp.get("data", {}).get("task_id")
            if not task_id:
                print(f"  Task creation failed: {task_resp}", flush=True)
                results.append((glb_name, "task_failed", 0))
                continue
            print(f"  task_id: {task_id}", flush=True)

            # Step 3: Poll
            print("  Waiting for generation...", flush=True)
            result = poll_task(task_id)
            if not result:
                results.append((glb_name, "generation_failed", 0))
                continue

            # Step 4: Download
            model_url = result["data"]["output"]["model"]
            print(f"  Downloading model...", flush=True)
            download_file(model_url, out_path)
            size = os.path.getsize(out_path)
            print(f"  ✓ Saved {glb_name} ({size/1024/1024:.1f}MB)\n", flush=True)
            results.append((glb_name, "success", size))

        except Exception as e:
            print(f"  ✗ Error: {e}\n", flush=True)
            results.append((glb_name, "error", 0))

        # Delay between tasks
        if i < len(BUILDINGS) - 1:
            time.sleep(2)

    # Summary
    print("\n" + "=" * 50)
    print("RESULTS:")
    for name, status, size in results:
        sz = f"({size/1024/1024:.1f}MB)" if size else ""
        print(f"  {name}: {status} {sz}")

    try:
        balance = get_balance()
        print(f"\nRemaining balance: {balance} credits")
    except Exception as e:
        print(f"\nCould not fetch balance: {e}")

    # List all files in output dir
    print(f"\nAll files in {OUT_DIR}:")
    for f in sorted(os.listdir(OUT_DIR)):
        fp = os.path.join(OUT_DIR, f)
        sz = os.path.getsize(fp) / 1024 / 1024
        print(f"  {f} ({sz:.1f}MB)")


if __name__ == "__main__":
    main()
