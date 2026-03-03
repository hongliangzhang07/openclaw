#!/usr/bin/env python3
"""批量生成墨痕录所有场景图和人物立绘"""
import os, sys, time, json, subprocess

API_KEY = "9aaf25943494e0f414e1d74f5c02e8f5.ECAIGXwAEX1kdcvr"
API_URL = "https://open.bigmodel.cn/api/paas/v4/images/generations"
BASE_DIR = "/root/.openclaw/workspace/ai-gamedev-tools-site/demo/img/shanghai/story"

CHARS = {
    "linmo": "水墨画风格全身人物画，年轻中国男子，二十五岁左右，清秀面容，短发，穿白色素衣长衫，手持毛笔，背着画具包，画师气质，神情专注而忧虑，站立姿态，留白背景，工笔细描，高清",
    "subai": "水墨画风格全身人物画，年轻中国男子，二十六岁左右，略显憔悴但眼神坚定明亮，艺术家气质，穿深灰棉麻长衫，头发微乱，手中握着一卷画轴，站立姿态，留白背景，高清",
    "zhang": "水墨画风格全身人物画，中国老年男子，七十岁左右，满头白发，穿深色旧式长衫，手持古旧印章，面容清瘦但精神矍铄，拄着拐杖，站立姿态，留白背景，高清",
    "qingyi": "水墨画风格全身人物画，中国女子三十出头，穿素色旗袍，眉眼沉静，气质淡雅，发髻简洁，手持一把折扇，站立姿态优雅，留白背景，工笔细描，高清",
}

SCENES = {
    "p1": "水墨画风格，中国传统画室，窗外细雨朦胧，青瓦屋檐滴水，室内宣纸毛笔墨砚，意境空灵，留白",
    "p3": "水墨画风格，一封泛黄信件特写，宣纸上毛笔字迹，旁边墨砚印章，光影柔和，留白意境",
    "c1n1": "水墨画风格，上海外滩夜景，万国建筑群剪影，月光倒映黄浦江，远处轮船灯火，水墨晕染，留白",
    "c1n2": "水墨画风格，老上海洋楼内部，铜门壁灯昏黄，旋转楼梯，百年石砌建筑，怀旧氛围，水墨渲染",
    "c1n4": "水墨画风格，老人手中古旧印章特写，篆体墨字，藤椅一角，昏黄灯光，留白",
    "c2n1": "水墨画风格，上海豫园九曲桥，湖心亭，荷花池塘，游人剪影，飞檐翘角，淡墨渲染，留白意境",
    "c2n2": "水墨画风格，中式茶馆雅间内部，茶具冒热气，竹帘半卷，窗外园林一角，安静氛围，留白",
    "c2n4": "水墨画风格，残缺水墨画卷展开在茶桌上，画中弄堂场景被撕去一半，茶具旁，灯光柔和",
    "c3n1": "水墨画风格，上海石库门弄堂暮色，晾衣绳飘着衣物，老式路灯昏黄，青砖墙梧桐树影，怀旧水墨晕染",
    "c3n2": "水墨画风格，旧画社内部，四面墙壁挂满水墨画作，天井光线洒落，灰尘飞舞，岁月感，留白",
    "c3n3": "水墨画风格，两半残画拼合成完整画面，画中弄堂尽头站着孤独背影，角落有小字，光影交错",
    "c3n4a": "水墨画风格，墙上集体肖像画特写，十几位画师意气风发，旧照片质感，岁月痕迹，留白",
    "c3n4b": "水墨画风格，画中弄堂墙上隐约门牌号，背影衣角绣着白字，灯光下细节浮现",
    "c3n4c": "水墨画风格，落满灰尘旧书桌，抽屉打开露出泛黄日记，光线从天井洒下，留白",
    "c4n1": "水墨画风格，上海武康路深秋，法国梧桐金黄落叶铺满街道，阳光斑驳，武康大楼远景，温暖水墨色调",
    "c4n2": "水墨画风格，一扇门打开瞬间，门口年轻男子背光剪影，梧桐落叶飘入，温暖光线，重逢氛围",
    "c4n3": "水墨画风格，室内墙上巨幅水墨画，画的是上海天际线从外滩到陆家嘴，笔触精妙，窗户光线洒入",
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
        print(f"  ❌ curl 失败: {result.stderr[:100]}")
        return False
    try:
        data = json.loads(result.stdout)
    except:
        print(f"  ❌ 解析失败: {result.stdout[:100]}")
        return False
    if "error" in data:
        print(f"  ❌ API 错误: {data['error'].get('message', str(data['error']))}")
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
    print("🎭 生成人物立绘")
    print("=" * 50)
    for name, prompt in CHARS.items():
        generate(prompt, os.path.join(chars_dir, f"{name}.png"))
        time.sleep(1)

    print("\n" + "=" * 50)
    print("🏞️  生成场景图")
    print("=" * 50)
    for name, prompt in SCENES.items():
        generate(prompt, os.path.join(scenes_dir, f"{name}.png"))
        time.sleep(1)

    print("\n✨ 全部完成！")
    total = len([f for f in os.listdir(chars_dir) if f.endswith('.png')]) + len([f for f in os.listdir(scenes_dir) if f.endswith('.png')])
    print(f"共 {total} 张图片")
