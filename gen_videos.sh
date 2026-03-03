#!/bin/bash
set -e

API_URL="https://open.bigmodel.cn/api/paas/v4/videos/generations"
ASYNC_URL="https://open.bigmodel.cn/api/paas/v4/async-result"
AUTH="Bearer 9aaf25943494e0f414e1d74f5c02e8f5.ECAIGXwAEX1kdcvr"
OUT_DIR="/home/project/ai-agent-blog/demo/images"
MODEL="cogvideox-flash"

mkdir -p "$OUT_DIR"

PROMPTS=(
  "仙侠水墨画风格，云海之下的仙人洞府，从云层中下沉进入一个晶莹剔透的冰晶宫殿，墙壁由凝固的云雾构成半透明如玉，中央有一位白衣仙子在抚琴，琴声化为可见的金色音符飘散在空中，地面是流动的云海"
  "仙侠水墨画风格，封印中的远古邪神，一团漆黑的蠕动暗影被金色锁链层层缠绕，暗影中隐约可见一张扭曲的巨大面孔在无声嘶吼，金色锁链上的符文正在逐渐暗淡，裂缝中黑色的邪气如触手般向外伸展"
  "仙侠水墨画风格，飞升成仙的壮丽时刻，一个人物身穿白色道袍在黄山之巅腾空而起，周身环绕七彩祥云和金色光芒，脚下的群峰云海越来越远，头顶是旋转的星河银河，数十只仙鹤编队在两侧护航，漫天花瓣如雨般飘落"
)

NAMES=("hs_fairy_video" "hs_demon_video" "hs_ascend_video")
TASK_IDS=()

# Submit all 3 tasks with 10s gap to avoid rate limit
for i in 0 1 2; do
  echo "[$(date)] Submitting ${NAMES[$i]}..."
  if [ $i -gt 0 ]; then
    echo "Waiting 15s before next submission..."
    sleep 15
  fi
  
  RESP=$(curl -s -X POST "$API_URL" \
    -H "Authorization: $AUTH" \
    -H "Content-Type: application/json" \
    -d "{\"model\":\"$MODEL\",\"prompt\":\"${PROMPTS[$i]}\"}")
  
  echo "Response: $RESP"
  
  # Check for error
  ERR=$(echo "$RESP" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('error',{}).get('code',''))" 2>/dev/null || echo "")
  if [ -n "$ERR" ]; then
    echo "Error submitting ${NAMES[$i]}, retrying in 60s..."
    sleep 60
    RESP=$(curl -s -X POST "$API_URL" \
      -H "Authorization: $AUTH" \
      -H "Content-Type: application/json" \
      -d "{\"model\":\"$MODEL\",\"prompt\":\"${PROMPTS[$i]}\"}")
    echo "Retry response: $RESP"
  fi
  
  TASK_ID=$(echo "$RESP" | python3 -c "import sys,json; print(json.load(sys.stdin).get('id',''))" 2>/dev/null || echo "")
  echo "Task ID for ${NAMES[$i]}: $TASK_ID"
  TASK_IDS+=("$TASK_ID")
done

echo ""
echo "All tasks submitted. Task IDs: ${TASK_IDS[@]}"
echo "Waiting 210s (3.5 min) before polling..."
sleep 210

# Poll and download each
for i in 0 1 2; do
  TID="${TASK_IDS[$i]}"
  NAME="${NAMES[$i]}"
  echo ""
  echo "[$(date)] Polling $NAME (task: $TID)..."
  
  for attempt in $(seq 1 20); do
    RESULT=$(curl -s -H "Authorization: $AUTH" "$ASYNC_URL/$TID")
    STATUS=$(echo "$RESULT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('task_status',''))" 2>/dev/null || echo "")
    echo "  Attempt $attempt: status=$STATUS"
    
    if [ "$STATUS" = "SUCCESS" ]; then
      VIDEO_URL=$(echo "$RESULT" | python3 -c "
import sys,json
d=json.load(sys.stdin)
results=d.get('video_result',[])
if results:
    print(results[0].get('url',''))
else:
    print('')
" 2>/dev/null || echo "")
      
      if [ -z "$VIDEO_URL" ]; then
        echo "  Trying alternate response format..."
        VIDEO_URL=$(echo "$RESULT" | python3 -c "
import sys,json
d=json.load(sys.stdin)
# Try different possible structures
for key in ['video_result','task_result','result']:
    v = d.get(key)
    if isinstance(v, list) and len(v)>0:
        url = v[0].get('url','') or v[0].get('video_url','')
        if url: print(url); sys.exit()
    elif isinstance(v, dict):
        url = v.get('url','') or v.get('video_url','')
        if url: print(url); sys.exit()
print('')
" 2>/dev/null || echo "")
      fi
      
      if [ -n "$VIDEO_URL" ]; then
        echo "  Downloading $NAME from $VIDEO_URL ..."
        curl -s -L -o "$OUT_DIR/${NAME}.mp4" "$VIDEO_URL"
        echo "  Saved to $OUT_DIR/${NAME}.mp4"
      else
        echo "  Full response: $RESULT"
        echo "  Could not extract video URL!"
      fi
      break
    elif [ "$STATUS" = "FAIL" ]; then
      echo "  Task FAILED: $RESULT"
      break
    else
      echo "  Not ready yet, waiting 30s..."
      sleep 30
    fi
  done
done

echo ""
echo "=== Final Report ==="
for NAME in "${NAMES[@]}"; do
  FILE="$OUT_DIR/${NAME}.mp4"
  if [ -f "$FILE" ]; then
    SIZE=$(ls -lh "$FILE" | awk '{print $5}')
    echo "$NAME.mp4: $SIZE"
  else
    echo "$NAME.mp4: NOT FOUND"
  fi
done
echo "=== Done ==="
