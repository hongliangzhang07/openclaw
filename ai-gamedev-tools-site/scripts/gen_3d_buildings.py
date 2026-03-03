#!/usr/bin/env python3
"""
Generate 3D models from building images via Tripo3D API.
Flow: upload image → create task → poll until done → download glb
"""
import json, urllib.request, urllib.error, os, sys, time

API_KEY = os.environ.get("TRIPO_API_KEY", "tsk_3u4HnFuQHMnomZeqCamjDXbq-ok1tlGyydvbaUrq0RU")
API_BASE = "https://api.tripo3d.ai/v2/openapi"
IMG_DIR = "/root/.openclaw/workspace/ai-gamedev-tools-site/demo/img/shanghai/buildings"
OUT_DIR = "/root/.openclaw/workspace/ai-gamedev-tools-site/demo/models/buildings"

buildings = [
    "pearl_tower",
    "shanghai_tower", 
    "swfc",
    "jinmao",
    "bund_customs",
    "bund_hsbc",
    "peace_hotel",
    "yuyuan"
]

os.makedirs(OUT_DIR, exist_ok=True)

def api_request(endpoint, method="GET", data=None, files=None):
    url = f"{API_BASE}/{endpoint}"
    if files:
        import io
        boundary = "----TripoFormBoundary"
        body = b""
        for k, (fname, fdata, ftype) in files.items():
            body += f"--{boundary}\r\nContent-Disposition: form-data; name=\"{k}\"; filename=\"{fname}\"\r\nContent-Type: {ftype}\r\n\r\n".encode()
            body += fdata + b"\r\n"
        body += f"--{boundary}--\r\n".encode()
        req = urllib.request.Request(url, data=body, headers={
            "Authorization": f"Bearer {API_KEY}",
            "Content-Type": f"multipart/form-data; boundary={boundary}"
        })
    elif data:
        req = urllib.request.Request(url, data=json.dumps(data).encode(), headers={
            "Authorization": f"Bearer {API_KEY}",
            "Content-Type": "application/json"
        })
    else:
        req = urllib.request.Request(url, headers={"Authorization": f"Bearer {API_KEY}"})
    
    resp = urllib.request.urlopen(req, timeout=120)
    return json.loads(resp.read())

def upload_image(img_path):
    with open(img_path, "rb") as f:
        img_data = f.read()
    fname = os.path.basename(img_path)
    result = api_request("upload", files={"file": (fname, img_data, "image/png")})
    if result["code"] != 0:
        raise Exception(f"Upload failed: {result}")
    return result["data"]["image_token"]

def create_task(image_token):
    result = api_request("task", data={
        "type": "image_to_model",
        "file": {"type": "png", "file_token": image_token},
        "model_version": "v2.0-20240919",
        "face_limit": 10000,
        "texture": True,
        "pbr": True
    })
    if result["code"] != 0:
        raise Exception(f"Task creation failed: {result}")
    return result["data"]["task_id"]

def poll_task(task_id, timeout=300):
    start = time.time()
    while time.time() - start < timeout:
        result = api_request(f"task/{task_id}")
        if result["code"] != 0:
            raise Exception(f"Poll failed: {result}")
        status = result["data"]["status"]
        progress = result["data"].get("progress", 0)
        print(f"    status: {status}, progress: {progress}%")
        if status == "success":
            return result["data"]
        elif status == "failed":
            raise Exception(f"Task failed: {result['data']}")
        time.sleep(5)
    raise Exception("Timeout waiting for task")

def download_model(task_data, out_path):
    # Find glb output
    output = task_data.get("output", {})
    model_url = output.get("model")
    if not model_url:
        # Try rendered_image or pbr_model
        model_url = output.get("pbr_model") or output.get("base_model")
    if not model_url:
        raise Exception(f"No model URL in output: {output}")
    
    urllib.request.urlretrieve(model_url, out_path)
    sz = os.path.getsize(out_path)
    print(f"    Downloaded: {out_path} ({sz//1024}KB)")

def main():
    print(f"Processing {len(buildings)} buildings...\n")
    
    for i, name in enumerate(buildings):
        img_path = os.path.join(IMG_DIR, f"{name}.png")
        out_path = os.path.join(OUT_DIR, f"{name}.glb")
        
        if not os.path.exists(img_path):
            print(f"[{i+1}/{len(buildings)}] SKIP {name} - image not found")
            continue
        
        print(f"[{i+1}/{len(buildings)}] {name}")
        
        try:
            # Upload
            print("  Uploading...")
            token = upload_image(img_path)
            print(f"  Token: {token}")
            
            # Create task
            print("  Creating 3D task...")
            task_id = create_task(token)
            print(f"  Task ID: {task_id}")
            
            # Poll
            print("  Waiting for generation...")
            task_data = poll_task(task_id)
            
            # Download
            print("  Downloading model...")
            download_model(task_data, out_path)
            
            print(f"  ✓ Done!\n")
        except Exception as e:
            print(f"  ✗ Error: {e}\n")
        
        # Small delay between tasks
        if i < len(buildings) - 1:
            time.sleep(2)
    
    # Check balance
    result = api_request("user/balance")
    print(f"\nRemaining balance: {result['data']['balance']}")
    print(f"Files in: {OUT_DIR}")

if __name__ == "__main__":
    main()
