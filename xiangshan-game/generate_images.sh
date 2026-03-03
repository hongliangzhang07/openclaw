#!/bin/bash
set -e

API_URL="https://open.bigmodel.cn/api/paas/v4/images/generations"
API_KEY="${ZHIPU_API_KEY:?请设置环境变量 ZHIPU_API_KEY}"
BASE_DIR="/root/.openclaw/workspace/xiangshan-game/server/public/images"
DELAY=20
RETRY_DELAY=60
MAX_RETRIES=3

generate_image() {
  local filepath="$1"
  local prompt="$2"
  local full_path="${BASE_DIR}/${filepath}"
  
  if [ -f "$full_path" ]; then
    echo "SKIP: $filepath (already exists)"
    return 0
  fi
  
  echo "GENERATING: $filepath"
  echo "  Prompt: $prompt"
  
  local retries=0
  while [ $retries -lt $MAX_RETRIES ]; do
    local response=$(curl -s -X POST "$API_URL" \
      -H "Authorization: Bearer $API_KEY" \
      -H "Content-Type: application/json" \
      -d "{\"model\": \"glm-image\", \"prompt\": \"$prompt\", \"size\": \"1024x1024\"}")
    
    # Check for error
    local error_code=$(echo "$response" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('error',{}).get('code',''))" 2>/dev/null)
    
    if [ "$error_code" = "1302" ]; then
      echo "  Rate limited, waiting ${RETRY_DELAY}s..."
      sleep $RETRY_DELAY
      retries=$((retries + 1))
      continue
    fi
    
    if [ -n "$error_code" ] && [ "$error_code" != "" ]; then
      echo "  ERROR: code=$error_code, response=$response"
      sleep $RETRY_DELAY
      retries=$((retries + 1))
      continue
    fi
    
    # Extract URL
    local img_url=$(echo "$response" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['data'][0]['url'])" 2>/dev/null)
    
    if [ -z "$img_url" ]; then
      echo "  ERROR: No URL in response: $response"
      sleep $RETRY_DELAY
      retries=$((retries + 1))
      continue
    fi
    
    # Download
    curl -s -o "$full_path" "$img_url"
    
    if [ -f "$full_path" ] && [ -s "$full_path" ]; then
      echo "  OK: saved to $filepath ($(du -h "$full_path" | cut -f1))"
      return 0
    else
      echo "  ERROR: Download failed"
      rm -f "$full_path"
      retries=$((retries + 1))
      continue
    fi
  done
  
  echo "  FAILED after $MAX_RETRIES retries: $filepath"
  return 1
}

TOTAL=0
SUCCESS=0
SKIPPED=0
FAILED=0

process_image() {
  TOTAL=$((TOTAL + 1))
  if [ -f "${BASE_DIR}/$1" ]; then
    SKIPPED=$((SKIPPED + 1))
    echo "SKIP: $1 (already exists)"
  else
    generate_image "$1" "$2"
    if [ $? -eq 0 ]; then
      SUCCESS=$((SUCCESS + 1))
    else
      FAILED=$((FAILED + 1))
    fi
    echo "  Waiting ${DELAY}s before next request..."
    sleep $DELAY
  fi
}

echo "=== Starting batch image generation ==="
echo "Time: $(date)"
echo ""

# NPC avatars
echo "--- NPC Avatars ---"
process_image "npcs/priest_v2.png" "水墨风格游戏角色立绘，中国古代庙祝道长，中年儒雅，青色道袍，手持拂尘，庄重肃穆，关帝庙背景隐约可见，高品质插画"
process_image "npcs/grandma_v2.png" "水墨风格游戏角色立绘，中国古代慈祥老太太，围裙发髻，手端一盘金黄虾饼，温暖笑容，街边小吃摊背景，高品质插画"

# Food
echo "--- Food ---"
process_image "food/shrimp_cake.png" "水墨风格美食插画，金黄酥脆的象山虾饼，精致摆盘，米色背景"
process_image "food/shibing.png" "水墨风格美食插画，食饼筒，薄饼卷菜，精致摆盘，米色背景"
process_image "food/fishball.png" "水墨风格美食插画，手工鱼丸汤，清汤白丸葱花点缀，米色背景"
process_image "food/seafood_noodle.png" "水墨风格美食插画，象山海鲜面，大碗面条配虾蟹，热气腾腾，米色背景"
process_image "food/maixiagao.png" "水墨风格美食插画，麦虾糕，面糊片状如虾配鲜蔬海味，砂锅，米色背景"
process_image "food/tangci.png" "水墨风格美食插画，糖糍，糯米裹黄豆粉红糖，软糯圆球，米色背景"
process_image "food/qingtuanzi.png" "水墨风格美食插画，青团子，碧绿如玉糯米团，艾草清香，米色背景"
process_image "food/haishenzhou.png" "水墨风格美食插画，海参粥，砂锅慢熬粳米粥配海参，米色背景"
process_image "food/kaoyouyu.png" "水墨风格美食插画，烤鱿鱼串，炭火微焦刷酱料，夜市氛围，米色背景"
process_image "food/yugeng.png" "水墨风格美食插画，象山鱼羹，鲜鱼茸勾芡成羹撒蛋丝香菜，米色背景"
process_image "food/niangao_jiao.png" "水墨风格美食插画，年糕饺，金黄煎制年糕皮包馅，米色背景"
process_image "food/xunyu.png" "水墨风格美食插画，熏鱼，红亮色泽油炸鱼块浸卤汁，米色背景"
process_image "food/yuci.png" "水墨风格美食插画，东海鱼鲞，剖开晾晒半干鱼，渔村晒场背景"
process_image "food/haixian_doufu.png" "水墨风格美食插画，海鲜豆腐煲，嫩豆腐配虾仁蛤蜊，砂锅，米色背景"
process_image "food/chao_hailuo.png" "水墨风格美食插画，炒海螺，爆炒海螺配姜葱辣椒，米色背景"
process_image "food/zongzi.png" "水墨风格美食插画，象山粽子，箬叶包裹三角粽，米色背景"
process_image "food/tudoubing.png" "水墨风格美食插画，土豆饼，金黄煎饼配葱花，米色背景"
process_image "food/mantou_xie.png" "水墨风格美食插画，馒头烧蟹，大梭子蟹与白馒头同蒸，蟹黄流油"
process_image "food/haixian_baofan.png" "水墨风格美食插画，海鲜煲饭，砂锅米饭配虾蟹鱼贝，金黄锅巴，米色背景"
process_image "food/yuwan_tang.png" "水墨风格美食插画，东海鱼丸汤，白色鱼丸配紫菜蛋花汤，米色背景"

echo "--- Fish ---"
process_image "fish/yellow_croaker.png" "水墨风格中国画，大黄鱼金色鳞片在海中游动，淡蓝水波留白"
process_image "fish/bass.png" "水墨风格中国画，鲈鱼银白色在海中游动，淡蓝水波留白"
process_image "fish/grouper.png" "水墨风格中国画，石斑鱼在珊瑚礁间游动，斑纹花色"
process_image "fish/hairtail.png" "水墨风格中国画，带鱼银色修长身体在深海游动"
process_image "fish/cuttlefish.png" "水墨风格中国画，墨鱼乌贼在深海游动，喷墨姿态，水墨晕染"
process_image "fish/pomfret.png" "水墨风格中国画，银鲳鱼体扁如盘，银色闪光，淡蓝海水"
process_image "fish/mianfish.png" "水墨风格中国画，鮸鱼大型海鱼在海中游动，气势雄壮"
process_image "fish/lobster.png" "水墨风格中国画，东海龙虾通体红亮威武，岩礁海底"
process_image "fish/crab.png" "水墨风格中国画，梭子蟹膏满黄肥，秋日海滩金色暖调"
process_image "fish/mantis_shrimp.png" "水墨风格中国画，皮皮虾虾蛄壳硬色彩斑斓，浅海沙底"
process_image "fish/prawn.png" "水墨风格中国画，对虾体大肉肥粉红透明，清澈海水"
process_image "fish/eel.png" "水墨风格中国画，海鳗体长如蛇在礁石间穿行"
process_image "fish/octopus.png" "水墨风格中国画，章鱼八爪舒展灵动，珊瑚礁背景"
process_image "fish/jellyfish.png" "水墨风格中国画，海蜇半透明伞状漂浮海中，梦幻光影"
process_image "fish/fairy_fish.png" "水墨风格中国画，神仙鱼通体七彩流光，月光海面，仙气飘飘"

echo "--- Shells ---"
process_image "shell/emerald_snail.png" "水墨风格贝壳插画，翡翠螺壳面翠绿宝光流转，沙滩背景"
process_image "shell/coral_shell.png" "水墨风格贝壳插画，珊瑚贝粉红色珊瑚纹理"
process_image "shell/cowrie.png" "水墨风格贝壳插画，宝贝螺光滑圆润小贝壳，沙滩"
process_image "shell/conch.png" "水墨风格贝壳插画，大海螺壳螺旋形优美，沙滩"
process_image "shell/scallop.png" "水墨风格贝壳插画，扇贝壳优雅扇形放射纹理"
process_image "shell/horn_shell.png" "水墨风格贝壳插画，牛角贝弯月牛角形坚硬光泽"
process_image "shell/sky_snail.png" "水墨风格贝壳插画，天螺小巧玲珑精致螺旋纹"
process_image "shell/purple_shell.png" "水墨风格贝壳插画，紫贝罕见紫色贝壳夕阳紫光神秘"
process_image "shell/golden_snail.png" "水墨风格贝壳插画，金丝螺壳金色金丝纹路，传说级华丽"
process_image "shell/mandarin_shell.png" "水墨风格贝壳插画，鸳鸯贝成双心形贝壳水墨纹理"

echo "--- Intangible Heritage ---"
process_image "intangible/fish_lantern.png" "水墨风格插画，精美鱼灯，传统手工鱼形灯笼红色金色发光"
process_image "intangible/fishsong.png" "水墨风格插画，渔歌号子，渔民海上拉网齐声高歌"
process_image "intangible/net_weaving.png" "水墨风格插画，渔网编织，老渔民手工编织渔网"
process_image "intangible/ancient_city.png" "水墨风格插画，石浦古城营造，明清建筑依山而建"
process_image "intangible/fishing_festival.png" "水墨风格插画，开渔节千帆竞发壮观场面"
process_image "intangible/bamboo_carving.png" "水墨风格插画，竹艺雕刻匠人刀法精妙"
process_image "intangible/sea_salt.png" "水墨风格插画，海盐制作盐田日晒风吹结晶"
process_image "intangible/mazu.png" "水墨风格插画，妈祖信俗天后宫香火鼎盛"

echo "--- Scenes ---"
process_image "scenes/ancient_town.png" "水墨山水画风格，中国古代渔港小镇，明清建筑石板街巷，红灯笼晨雾渔船"
process_image "scenes/film_city.png" "水墨山水画风格，中国古代宫殿建筑群唐代风格飞檐斗拱"
process_image "scenes/fishing_village.png" "水墨山水画风格，中国传统渔村日落渔船归港金色沙滩"
process_image "scenes/songlan_beach.png" "水墨山水画风格，中国海滨日出金色沙滩礁石海浪灯塔"
process_image "scenes/huaao_island.png" "水墨山水画风格，火山岩石林奇观六角形玄武岩柱海浪拍打"

echo "--- Puzzles ---"
process_image "puzzles/dragon_palace.png" "水墨风格东海龙宫插画，珊瑚珍珠宫殿金色琉璃瓦深海蓝色"
process_image "puzzles/fishing_scene.png" "水墨风格插画，东海渔船出海捕鱼场景波涛汹涌渔网撒开"
process_image "puzzles/shipu_night.png" "水墨风格插画，石浦古城夜景红灯笼映照石板街月光如水"

echo ""
echo "=== Generation Complete ==="
echo "Total: $TOTAL | Success: $SUCCESS | Skipped: $SKIPPED | Failed: $FAILED"
echo "Time: $(date)"
