#!/usr/bin/env python3
"""批量生成象山游戏素材图片"""
import subprocess, shutil, os, time

SCRIPT = "/root/.openclaw/workspace/skills/zhipu-cogview/scripts/zhipu_cogview.py"
IMGDIR = "/root/.openclaw/workspace/xiangshan-game/server/public/images"
SRCDIR = "/root/.openclaw/workspace/images"

tasks = [
    # 美食
    ("food/shibing.png", "水墨风格中国传统美食插画，象山食饼筒，薄饼卷菜，精致摆盘，米色背景"),
    ("food/fishball.png", "水墨风格中国传统美食插画，手工鱼丸汤，清汤白丸，葱花点缀，米色背景"),
    ("food/seafood_noodle.png", "水墨风格中国传统美食插画，象山海鲜面，大碗面条配虾蟹，热气腾腾，米色背景"),
    ("food/huangjia_baozi.png", "水墨风格中国传统美食插画，黄家桥包子，白胖蒸笼包子，竹笼蒸屉，米色背景"),
    ("food/fish_noodle.png", "水墨风格中国传统美食插画，象山鱼面，手工鱼肉面条，清淡鲜美，米色背景"),
    # 鱼类
    ("fish/yellow_croaker.png", "水墨风格中国画，大黄鱼在海中游动，金色鳞片，淡蓝色水波，留白构图"),
    ("fish/bass.png", "水墨风格中国画，鲈鱼在海中游动，银白色身体，淡蓝色水波，留白构图"),
    ("fish/grouper.png", "水墨风格中国画，石斑鱼在珊瑚礁间游动，斑纹花色，深蓝海水"),
    ("fish/hairtail.png", "水墨风格中国画，带鱼银色修长身体在深海游动，闪闪发光，水墨留白"),
    # 场景
    ("scenes/film_city.png", "水墨山水画风格，中国古代宫殿建筑群，唐代风格飞檐斗拱，红柱金瓦，樱花飘落，气势恢宏"),
    ("scenes/fishing_village.png", "水墨山水画风格，中国传统渔村日落，渔船归港，金色沙滩，晒鱼架，海鸥飞翔，温暖怀旧"),
    ("scenes/songlan_beach.png", "水墨山水画风格，中国海滨日出，金色沙滩延伸远方，礁石海浪，灯塔远眺，碧海蓝天"),
    ("scenes/huaao_island.png", "水墨山水画风格，火山岩石林奇观，六角形玄武岩柱从海中升起，海浪拍打，苍茫壮观"),
    # 拼图游戏用图
    ("puzzles/fish_lantern.png", "水墨风格精美鱼灯插画，传统手工鱼形灯笼，红色金色，发光通透，黑色背景，非遗工艺"),
    ("puzzles/dragon_palace.png", "水墨风格东海龙宫插画，珊瑚珍珠宫殿，金色琉璃瓦，发光宝珠，深海蓝色，神话瑰丽"),
]

os.makedirs(f"{IMGDIR}/food", exist_ok=True)
os.makedirs(f"{IMGDIR}/fish", exist_ok=True)
os.makedirs(f"{IMGDIR}/scenes", exist_ok=True)
os.makedirs(f"{IMGDIR}/puzzles", exist_ok=True)

for dest, prompt in tasks:
    dest_path = f"{IMGDIR}/{dest}"
    if os.path.exists(dest_path):
        print(f"⏭️ 已存在: {dest}")
        continue
    print(f"🎨 生成: {dest}")
    result = subprocess.run(["python3", SCRIPT, prompt], capture_output=True, text=True, timeout=60)
    # 找到最新生成的文件
    files = sorted([f for f in os.listdir(SRCDIR) if f.startswith("cogview_")], key=lambda x: os.path.getmtime(f"{SRCDIR}/{x}"), reverse=True)
    if files:
        shutil.copy2(f"{SRCDIR}/{files[0]}", dest_path)
        print(f"✅ 完成: {dest}")
    else:
        print(f"❌ 失败: {dest}")
    time.sleep(1)  # 避免限频

print("\n🎉 全部完成!")
print(f"共生成 {len(tasks)} 张素材图片")
