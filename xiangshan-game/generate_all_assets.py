#!/usr/bin/env python3
"""用智谱 GLM-Image 批量生成象山游戏素材"""
import requests, os, time, shutil
from pathlib import Path

API_KEY = os.environ.get('ZHIPU_API_KEY') or (_ for _ in ()).throw(SystemExit('请设置环境变量 ZHIPU_API_KEY'))
API_URL = "https://open.bigmodel.cn/api/paas/v4/images/generations"
IMGDIR = Path("/root/.openclaw/workspace/xiangshan-game/server/public/images")

def gen(prompt, dest, size="1024x1024", retries=3):
    dest_path = IMGDIR / dest
    if dest_path.exists():
        print(f"⏭️  已存在: {dest}")
        return True
    dest_path.parent.mkdir(parents=True, exist_ok=True)
    for attempt in range(retries):
        print(f"🎨 生成: {dest} (尝试 {attempt+1}/{retries}) ...")
        try:
            resp = requests.post(API_URL, headers={
                "Authorization": f"Bearer {API_KEY}",
                "Content-Type": "application/json"
            }, json={"model": "glm-image", "prompt": prompt, "size": size}, timeout=120)
            data = resp.json()
            if "error" in data:
                code = data["error"].get("code", "")
                msg = data["error"].get("message", "")
                print(f"⚠️  API错误: {code} - {msg}")
                if code == "1302":  # 限频
                    wait = 30 * (attempt + 1)
                    print(f"⏳ 限频，等待 {wait}s ...")
                    time.sleep(wait)
                    continue
                return False
            url = data.get("data", [{}])[0].get("url")
            if not url:
                print(f"❌ 无URL: {data}")
                return False
            img = requests.get(url, timeout=30)
            img.raise_for_status()
            dest_path.write_bytes(img.content)
            print(f"✅ 完成: {dest} ({len(img.content)//1024}KB)")
            return True
        except Exception as e:
            print(f"❌ 异常: {dest} - {e}")
            if attempt < retries - 1:
                time.sleep(20)
    return False

tasks = [
    # === NPC 头像（重新用GLM-Image生成更高质量的） ===
    ("npcs/fisherman_v2.png", "水墨风格游戏角色立绘，中国古代老渔翁，白须长髯，身穿蓑衣斗笠，手持鱼灯，慈祥而神秘，海风吹拂，背景留白，高品质插画"),
    ("npcs/priest_v2.png", "水墨风格游戏角色立绘，中国古代庙祝道长，中年儒雅，青色道袍，手持拂尘，庄重肃穆，关帝庙背景隐约可见，高品质插画"),
    ("npcs/grandma_v2.png", "水墨风格游戏角色立绘，中国古代慈祥老太太，围裙发髻，手端一盘金黄虾饼，温暖笑容，街边小吃摊背景，高品质插画"),

    # === 美食图鉴（补充缺失的） ===
    ("food/maixiagao.png", "水墨风格美食插画，麦虾糕，面糊片状如虾配鲜蔬海味，热气腾腾砂锅，米色背景"),
    ("food/tangci.png", "水墨风格美食插画，糖糍，糯米裹黄豆粉红糖，软糯圆球，竹签串起，米色背景"),
    ("food/qingtuanzi.png", "水墨风格美食插画，青团子，碧绿如玉的糯米团，艾草清香，竹叶衬托，米色背景"),
    ("food/haishenzhou.png", "水墨风格美食插画，海参粥，砂锅慢熬粳米粥配海参，浓稠滋补，米色背景"),
    ("food/kaoyouyu.png", "水墨风格美食插画，烤鱿鱼串，炭火微焦刷酱料，外焦里嫩，夜市氛围，米色背景"),
    ("food/yugeng.png", "水墨风格美食插画，象山鱼羹，鲜鱼茸勾芡成羹撒蛋丝香菜，精致瓷碗，米色背景"),
    ("food/niangao_jiao.png", "水墨风格美食插画，年糕饺，金黄煎制年糕皮包馅，外脆内糯，米色背景"),
    ("food/xunyu.png", "水墨风格美食插画，熏鱼，红亮色泽油炸鱼块浸卤汁，甜咸诱人，米色背景"),
    ("food/yuci.png", "水墨风格美食插画，东海鱼鲞，剖开晾晒半干鱼，海风阳光，渔村晒场背景"),
    ("food/haixian_doufu.png", "水墨风格美食插画，海鲜豆腐煲，嫩豆腐配虾仁蛤蜊，砂锅热气，米色背景"),
    ("food/chao_hailuo.png", "水墨风格美食插画，炒海螺，爆炒海螺配姜葱辣椒，铁锅翻炒，米色背景"),
    ("food/zongzi.png", "水墨风格美食插画，象山粽子，箬叶包裹三角粽，解开露出糯米鲜肉，米色背景"),
    ("food/tudoubing.png", "水墨风格美食插画，土豆饼，金黄煎饼配葱花，朴实家常，米色背景"),
    ("food/mantou_xie.png", "水墨风格美食插画，馒头烧蟹，大梭子蟹与白馒头同蒸，蟹黄流油，豪华海鲜大餐"),
    ("food/haixian_baofan.png", "水墨风格美食插画，海鲜煲饭，砂锅米饭配虾蟹鱼贝，金黄锅巴，米色背景"),
    ("food/yuwan_tang.png", "水墨风格美食插画，东海鱼丸汤，白色鱼丸配紫菜蛋花汤，清淡鲜美，米色背景"),

    # === 鱼类图鉴（补充缺失的） ===
    ("fish/cuttlefish.png", "水墨风格中国画，墨鱼乌贼在深海游动，喷墨姿态，水墨晕染效果"),
    ("fish/pomfret.png", "水墨风格中国画，银鲳鱼体扁如盘，银色闪光，淡蓝海水留白"),
    ("fish/mianfish.png", "水墨风格中国画，鮸鱼大型海鱼在海中游动，深色鳞片，气势雄壮"),
    ("fish/lobster.png", "水墨风格中国画，东海龙虾通体红亮威武，岩礁海底，霸气侧漏"),
    ("fish/crab.png", "水墨风格中国画，梭子蟹膏满黄肥，秋日海滩，金色暖调"),
    ("fish/mantis_shrimp.png", "水墨风格中国画，皮皮虾虾蛄，壳硬色彩斑斓，浅海沙底"),
    ("fish/prawn.png", "水墨风格中国画，对虾体大肉肥，粉红透明，清澈海水"),
    ("fish/eel.png", "水墨风格中国画，海鳗体长如蛇在礁石间穿行，深海幽暗"),
    ("fish/octopus.png", "水墨风格中国画，章鱼八爪舒展，灵动聪慧，珊瑚礁背景"),
    ("fish/jellyfish.png", "水墨风格中国画，海蜇半透明伞状漂浮海中，梦幻光影"),
    ("fish/fairy_fish.png", "水墨风格中国画，神仙鱼通体七彩流光，月光海面，仙气飘飘，传说级"),

    # === 贝壳图鉴 ===
    ("shell/emerald_snail.png", "水墨风格贝壳插画，翡翠螺，壳面翠绿宝光流转，沙滩背景，淡彩晕染"),
    ("shell/coral_shell.png", "水墨风格贝壳插画，珊瑚贝，粉红色珊瑚纹理贝壳，细腻质感"),
    ("shell/cowrie.png", "水墨风格贝壳插画，宝贝螺，光滑圆润小贝壳，古代货币，沙滩"),
    ("shell/conch.png", "水墨风格贝壳插画，大海螺壳，螺旋形优美，贴耳听海，沙滩"),
    ("shell/scallop.png", "水墨风格贝壳插画，扇贝壳，优雅扇形放射纹理，沙滩"),
    ("shell/horn_shell.png", "水墨风格贝壳插画，牛角贝，弯月牛角形，坚硬光泽，渔船背景"),
    ("shell/sky_snail.png", "水墨风格贝壳插画，天螺，小巧玲珑精致螺旋纹，礁石间"),
    ("shell/purple_shell.png", "水墨风格贝壳插画，紫贝，罕见紫色贝壳，夕阳紫光，神秘"),
    ("shell/golden_snail.png", "水墨风格贝壳插画，金丝螺壳，金色螺壳金丝纹路，龙宫信物，传说级华丽"),
    ("shell/mandarin_shell.png", "水墨风格贝壳插画，鸳鸯贝，成双心形贝壳，水墨纹理，爱情象征"),

    # === 非遗图鉴（补充） ===
    ("intangible/fishsong.png", "水墨风格插画，渔歌号子，渔民海上拉网齐声高歌，波涛壮阔，劳动场景"),
    ("intangible/net_weaving.png", "水墨风格插画，渔网编织，老渔民手工编织渔网，一梭一结，传统技艺"),
    ("intangible/ancient_city.png", "水墨风格插画，石浦古城营造，明清建筑依山而建，街巷曲折，古韵悠长"),
    ("intangible/fishing_festival.png", "水墨风格插画，开渔节，千帆竞发壮观场面，祭海仪式，盛大节庆"),
    ("intangible/bamboo_carving.png", "水墨风格插画，竹艺雕刻，匠人刀法精妙雕刻竹器，山水花鸟"),
    ("intangible/sea_salt.png", "水墨风格插画，海盐制作，盐田日晒风吹结晶，海边盐场，朴素劳作"),
    ("intangible/mazu.png", "水墨风格插画，妈祖信俗，天后宫香火鼎盛，渔民虔诚祈福，庄严神圣"),

    # === 拼图游戏场景 ===
    ("puzzles/fishing_scene.png", "水墨风格插画，东海渔船出海捕鱼场景，波涛汹涌，渔网撒开，壮观"),
    ("puzzles/shipu_night.png", "水墨风格插画，石浦古城夜景，红灯笼映照石板街，月光如水，宁静美好"),
]

ok = 0
fail = 0
for dest, prompt in tasks:
    if gen(prompt, dest):
        ok += 1
    else:
        fail += 1
    time.sleep(15)  # 避免限频，间隔15秒

print(f"\n🎉 全部完成! 成功 {ok} 张，失败 {fail} 张")
