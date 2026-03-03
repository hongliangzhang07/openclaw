#!/bin/bash
AUTH="Bearer 9aaf25943494e0f414e1d74f5c02e8f5.ECAIGXwAEX1kdcvr"
ASYNC_URL="https://open.bigmodel.cn/api/paas/v4/async-result"
OUT_DIR="/home/project/ai-agent-blog/demo/images"

TASK_IDS=("20260228160504afaa1e7da56645a8" "20260228160630e831deff77e8493f" "20260228160639d0b25f3697244af5")
NAMES=("hs_fairy_video" "hs_demon_video" "hs_ascend_video")

echo "Waiting 210s before first poll..."
sleep 210
echo "Starting polls at $(date)"

for i in 0 1 2; do
  TID="${TASK_IDS[$i]}"
  NAME="${NAMES[$i]}"
  echo ""
  echo "=== Polling $NAME (task: $TID) ==="
  
  for attempt in $(seq 1 30); do
    RESULT=$(curl -s -H "Authorization: $AUTH" "$ASYNC_URL/$TID")
    STATUS=$(echo "$RESULT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('task_status',''))" 2>/dev/null)
    echo "  Attempt $attempt: status=$STATUS"
    
    if [ "$STATUS" = "SUCCESS" ]; then
      VIDEO_URL=$(echo "$RESULT" | python3 -c "
import sys,json
d=json.load(sys.stdin)
vr=d.get('video_result',[])
if isinstance(vr,list) and len(vr)>0:
    print(vr[0].get('url',''))
else:
    print('')
" 2>/dev/null)
      
      if [ -n "$VIDEO_URL" ] && [ "$VIDEO_URL" != "" ]; then
        echo "  Downloading from: $VIDEO_URL"
        curl -s -L -o "$OUT_DIR/${NAME}.mp4" "$VIDEO_URL"
        echo "  Saved: $OUT_DIR/${NAME}.mp4"
      else
        echo "  FULL RESPONSE: $RESULT"
      fi
      break
    elif [ "$STATUS" = "FAIL" ]; then
      echo "  FAILED: $RESULT"
      break
    else
      sleep 30
    fi
  done
done

echo ""
echo "=== FINAL REPORT ==="
for NAME in "${NAMES[@]}"; do
  FILE="$OUT_DIR/${NAME}.mp4"
  if [ -f "$FILE" ]; then
    SIZE=$(ls -lh "$FILE" | awk '{print $5}')
    echo "$NAME.mp4: $SIZE"
  else
    echo "$NAME.mp4: NOT FOUND"
  fi
done
echo "=== DONE ==="
