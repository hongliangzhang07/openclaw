#!/usr/bin/env python3
"""生成穿越系统流新角色立绘和场景图"""
import os, sys, time, json, subprocess

API_KEY = "9aaf25943494e0f414e1d74f5c02e8f5.ECAIGXwAEX1kdcvr"
API_URL = "https://open.bigmodel.cn/api/paas/v4/images/generations"
BASE_DIR = "/root/.openclaw/workspace/ai-gamedev-tools-site/demo/img/shanghai/story"

# 新角色
NEW_CHARS = {
    "chenmo": "水墨画风格全身人物画，中国年轻男子，二十二岁，现代短发但穿民国长衫，眉目清秀带着困惑和好奇，背着一个不合时代的双肩包，手持毛笔，站立姿态，留白背景，工笔细描，高清",
    "suwan": "水墨画风格全身人物画，1930年代上海名门闺秀，二十岁，穿淡蓝色旗袍，发髻精致插着玉簪，手持画卷，气质温婉但眼神坚毅，站立姿态优雅，留白背景，工笔细描，高清",
    "laozhou": "水墨画风格全身人物画，七十多岁中国老人，穿旧式灰色长袍，戴圆框眼镜，满头白发但精神矍铄，眼中有穿越时空的沧桑，手持古董放大镜，站在古董铺前，留白背景，高清",
    "shadow": "水墨画风格全身人物画，神秘男子，穿黑色长衫，面容半隐在阴影中，手中黑墨缠绕如蛇，气质阴沉危险，周围有扭曲的墨痕，暗色调，留白背景，高清",
}

# 新场景
NEW_SCENES = {
    "s_museum": "水墨画风格，现代博物馆修复室内部，工作台上摊开残破古画，放大镜灯光聚焦，周围是修复工具，安静专注的氛围，高清",
    "s_portal": "水墨画风格，古画突然发光，墨水从画中流出形成漩涡，光芒四射，时空扭曲效果，黑白墨色与金光交织，震撼场面，高清",
    "s_bund1935": "水墨画风格，1935年上海外滩全景，万国建筑群，黄包车，穿旗袍长衫的行人，老爷车，黄浦江上帆船，复古繁华，水墨晕染，高清",
    "s_system": "水墨画风格，半透明的水墨风界面浮现在空中，显示等级条和技能图标，墨色光芒，科幻与古风结合，玄幻氛围，高清",
    "s_collision": "水墨画风格，1930年代上海街头，年轻男子与旗袍女子相撞，画卷散落一地，周围行人侧目，黄包车经过，动态场面，高清",
    "s_gallery": "水墨画风格，民国画社内部，四壁挂满水墨画作，红木桌椅，笔墨纸砚，窗外梧桐树影，文雅氛围，光影柔和，高清",
    "s_inkglow": "水墨画风格，古画特写，笔触间有微光流动，墨色中隐藏着金色灵气，神秘而美丽，高清",
    "s_yuyuan1935": "水墨画风格，1935年上海豫园，九曲桥上行人，湖心亭飘出茶香，飞檐翘角，荷花池塘，复古热闹，水墨渲染，高清",
    "s_teahouse": "水墨画风格，豫园老茶楼内部，木质桌椅，茶壶冒热气，窗外园林景色，两个男人对坐，气氛微妙，高清",
    "s_rift": "水墨画风格，茶楼墙上一幅画开始渗出黑墨，画中景象扭曲变形，黑色墨水流淌，恐怖诡异氛围，高清",
    "s_alley": "水墨画风格，1930年代上海石库门弄堂深夜，昏暗路灯，青砖墙上有黑色墨痕，神秘阴森，水墨晕染，高清",
    "s_darkstudio": "水墨画风格，地下密室，墙上挂着被抽取灵气的古画（画面灰暗褪色），中央有奇怪仪器发出黑光，反派站在阴影中，高清",
    "s_duel": "水墨画风格，两人画技对决，墨龙与墨凤在空中交锋，水墨飞溅如战场，气势磅礴，黑白对比强烈，高清",
    "s_chase": "水墨画风格，弄堂追逐战，年轻人抱着画卷在狭窄弄堂中奔跑，身后黑影追赶，晾衣绳飘动，紧张动感，高清",
    "s_wukang1935": "水墨画风格，1935年武康路，法国梧桐金黄落叶，老洋房，天空有墨色裂纹如碎玻璃，时空交错的超现实感，高清",
    "s_overlap": "水墨画风格，时空重叠的上海，1935年的外滩与现代陆家嘴天际线半透明叠加，亦真亦幻，墨色与霓虹交织，震撼，高清",
    "s_painting": "水墨画风格，一幅完整的水墨画特写，画中是武康路场景，画中有一个穿长衫的年轻人背影，画框古朴，博物馆灯光，高清",
}

def generate(prompt, out_path):
    if os.path.exists(out_path):
        print(f"  ⏭️  已存在: {os.path.basename(out_path)}")
        return True
    print(f"  🎨 生成中: {os.path.basename(out_path)}...", flush=True)
    body = json.dumps({"model": "glm-image", "prompt": prompt})
    result = subprocess.run([
        "curl", "-s", "--max-time", "180",
        "-X", "POST", API_URL,
        "-H", "Content-Type: application/json",
        "-H", f"Authorization: Bearer {API_KEY}",
        "-d", body
    ], capture_output=True, text=True)
    if result.returncode != 0:
        print(f"  ❌ curl 失败")
        return False
    try:
        data = json.loads(result.stdout)
    except:
        print(f"  ❌ 解析失败")
        return False
    if "error" in data:
        print(f"  ❌ API 错误: {data['error'].get('message', '')}")
        return False
    img_url = data.get("data", [{}])[0].get("url")
    if not img_url:
        print("  ❌ 无图片 URL")
        return False
    dl = subprocess.run(["curl", "-s", "--max-time", "60", "-o", out_path, img_url], capture_output=True)
    if dl.returncode == 0 and os.path.exists(out_path) and os.path.getsize(out_path) > 1000:
        print(f"  ✅ 完成: {os.path.basename(out_path)} ({os.path.getsize(out_path)//1024}KB)")
        return True
    print(f"  ❌ 下载失败")
    return False

if __name__ == "__main__":
    chars_dir = os.path.join(BASE_DIR, "chars")
    scenes_dir = os.path.join(BASE_DIR, "scenes")
    os.makedirs(chars_dir, exist_ok=True)
    os.makedirs(scenes_dir, exist_ok=True)

    print("=" * 50)
    print("🎭 生成新角色立绘")
    print("=" * 50)
    for name, prompt in NEW_CHARS.items():
        generate(prompt, os.path.join(chars_dir, f"{name}.png"))
        time.sleep(1)

    print("\n" + "=" * 50)
    print("🏞️  生成新场景图")
    print("=" * 50)
    for name, prompt in NEW_SCENES.items():
        generate(prompt, os.path.join(scenes_dir, f"{name}.png"))
        time.sleep(1)

    print("\n✨ 全部完成！")
    total_c = len([f for f in os.listdir(chars_dir) if f.endswith('.png')])
    total_s = len([f for f in os.listdir(scenes_dir) if f.endswith('.png')])
    print(f"角色: {total_c} 张, 场景: {total_s} 张")
