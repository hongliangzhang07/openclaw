#!/usr/bin/env python3
"""Generate character and scene images for 时间裂隙·上海 using ZhipuAI glm-image API."""
import os, time, json, requests, base64, sys

API_KEY = "9aaf25943494e0f414e1d74f5c02e8f5.ECAIGXwAEX1kdcvr"
API_URL = "https://open.bigmodel.cn/api/paas/v4/images/generations"
BASE = "/root/.openclaw/workspace/ai-gamedev-tools-site/demo/img/shanghai/story"
CHARS_DIR = os.path.join(BASE, "chars")
SCENES_DIR = os.path.join(BASE, "scenes")
os.makedirs(CHARS_DIR, exist_ok=True)
os.makedirs(SCENES_DIR, exist_ok=True)

CHARS = {
    "linyuan": "科幻风格全身人物画，中国年轻男子28岁，短发，穿灰色运动服外套，手腕戴着发光蓝色智能手环，表情冷静理性，都市背景虚化，高清",
    "shenyue": "复古与现代结合风格全身人物画，1930年代上海女记者，25岁，短发齐耳，穿深蓝旗袍外搭西式外套，手持老式相机，眼神锐利，高清",
    "fangbo": "复古科幻风格全身人物画，60多岁中国老教授，穿旧式西装戴圆框眼镜，白发精神矍铄，手持发光小装置，实验室背景虚化，高清",
    "kman": "赛博朋克风格全身人物画，神秘男子穿黑色长风衣，半张脸有金属植入物，手持发光时间碎片，冷酷危险，暗色调，高清",
}

SCENES = {
    "s_lab2035": "科幻风格，2035年粒子加速器实验室，巨大环形加速器，全息显示屏，蓝色光芒，未来感，高清",
    "s_explosion": "科幻风格，粒子加速器爆炸瞬间，白色光芒吞噬一切，能量波扩散，时空扭曲，震撼，高清",
    "s_bund1935": "复古风格，1935年上海外滩全景，万国建筑群，黄包车旗袍行人，天空有微弱蓝色裂纹，科幻复古交融，高清",
    "s_bund_street": "复古风格，1935年上海外滩街头近景，黄包车老爷车穿梭，旗袍长衫行人，霓虹灯招牌，繁华热闹，高清",
    "s_crash": "复古都市风格，1930年代上海街头，穿运动服男子与旗袍女子相撞，相机掉落，行人侧目，动态场面，高清",
    "s_newspaper": "复古风格，1930年代上海报社内部，打字机堆叠报纸，墙上剪报，窗外霓虹灯，忙碌氛围，高清",
    "s_ballroom": "复古奢华风格，1930年代上海百乐门舞厅，水晶吊灯爵士乐队旗袍舞者，金碧辉煌暗藏诡异，高清",
    "s_rift_alley": "科幻复古混搭，1930年代上海法租界小巷，青砖墙上一道发蓝光裂缝，时空扭曲，诡异神秘，高清",
    "s_institute": "复古科幻风格，1930年代远东物理研究所，老旧建筑内部超前实验设备，特斯拉线圈真空管，复古未来感，高清",
    "s_professor": "复古风格，老教授办公室，堆满书籍图纸，桌上发光装置，窗外梧桐树，学术氛围，高清",
    "s_alarm": "科幻复古混搭，研究所走廊红色警报灯闪烁，烟雾弥漫，紧张氛围，高清",
    "s_kman_appear": "赛博朋克复古混搭，黑衣男子站在烟雾中手持发光武器，背后1930年代建筑，科幻复古碰撞，高清",
    "s_chase_alley": "动态场面，1930年代上海弄堂追逐，几人在狭窄弄堂奔跑，身后蓝色光芒追来，紧张刺激，高清",
    "s_getaway": "复古动作风格，1930年代上海街头老爷车急速行驶，女司机开车后座两人，街灯飞掠，紧张逃亡，高清",
    "s_wukang_rift": "科幻复古混搭，1935年武康路法国梧桐，天空巨大蓝色闪电裂隙，时空扭曲超现实震撼，高清",
    "s_secret_lab": "科幻复古混搭，地下实验室，1930年代设备与未来科技混搭，特斯拉线圈连接发光手环，蒸汽朋克感，高清",
    "s_confrontation": "科幻复古混搭，武康路对峙两个男人面对面，背后撕裂天空蓝色能量波动，紧张对决，高清",
    "s_final_battle": "科幻史诗风格，武康路决战巨大时间裂隙撕裂天空，蓝色闪电能量风暴，几人站在裂隙前，史诗感，高清",
    "s_void": "纯科幻风格，时间裂隙内部无数时间线交错，上海不同时代影像重叠1935外滩2035天际线废墟，梦幻超现实，高清",
}


def generate_image(prompt, save_path):
    """Call ZhipuAI API to generate an image and save it."""
    if os.path.exists(save_path):
        print(f"  [SKIP] {save_path} already exists")
        return True
    headers = {
        "Authorization": f"Bearer {API_KEY}",
        "Content-Type": "application/json",
    }
    payload = {"model": "cogview-3-flash", "prompt": prompt}
    for attempt in range(3):
        try:
            print(f"  [API] Attempt {attempt+1} for {os.path.basename(save_path)}...")
            resp = requests.post(API_URL, headers=headers, json=payload, timeout=120)
            if resp.status_code == 429:
                wait = 30 * (attempt + 1)
                print(f"  [RATE] Rate limited, waiting {wait}s...")
                time.sleep(wait)
                continue
            resp.raise_for_status()
            data = resp.json()
            # Extract image URL from response
            img_url = data.get("data", [{}])[0].get("url", "")
            if not img_url:
                # Try b64 format
                b64 = data.get("data", [{}])[0].get("b64_json", "")
                if b64:
                    with open(save_path, "wb") as f:
                        f.write(base64.b64decode(b64))
                    print(f"  [OK] Saved {save_path} (base64)")
                    return True
                print(f"  [ERR] No image in response: {json.dumps(data, ensure_ascii=False)[:200]}")
                return False
            # Download image from URL
            img_resp = requests.get(img_url, timeout=60)
            img_resp.raise_for_status()
            with open(save_path, "wb") as f:
                f.write(img_resp.content)
            print(f"  [OK] Saved {save_path} ({len(img_resp.content)//1024}KB)")
            return True
        except Exception as e:
            print(f"  [ERR] {e}")
            if attempt < 2:
                time.sleep(10 * (attempt + 1))
    return False


def main():
    total = len(CHARS) + len(SCENES)
    done = 0
    failed = []

    print(f"=== Generating {total} images for 时间裂隙·上海 ===\n")

    print("--- Characters ---")
    for name, prompt in CHARS.items():
        path = os.path.join(CHARS_DIR, f"{name}.png")
        print(f"[{done+1}/{total}] {name}")
        if not generate_image(prompt, path):
            failed.append(f"char:{name}")
        done += 1
        time.sleep(3)

    print("\n--- Scenes ---")
    for name, prompt in SCENES.items():
        path = os.path.join(SCENES_DIR, f"{name}.png")
        print(f"[{done+1}/{total}] {name}")
        if not generate_image(prompt, path):
            failed.append(f"scene:{name}")
        done += 1
        time.sleep(3)

    print(f"\n=== Done: {done-len(failed)}/{total} succeeded ===")
    if failed:
        print(f"Failed: {', '.join(failed)}")
        sys.exit(1)


if __name__ == "__main__":
    main()
