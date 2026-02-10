---
name: zhipu-cogview
description: Generate images using Zhipu AI's CogView API and send to Feishu. Use when the user requests image generation or asks to create/draw/generate pictures.
---

# Zhipu CogView Image Generation

## Workflow

When user requests an image:

1. **Generate image** using the script:
   ```bash
   python3 scripts/zhipu_cogview.py "图片描述"
   ```
   The script outputs the saved image path, e.g., `/root/.openclaw/workspace/images/cogview_1234567890.png`

2. **Send to Feishu** using the message tool with these exact parameters:
   - action: "send"
   - channel: "feishu"
   - media: "<the-generated-image-path>"
   - message: "🎨 <brief description>"

3. **Reply with:** `NO_REPLY` (to avoid duplicate messages)

## Example

User: "画一只猫"

Step 1 - Generate:
```bash
python3 scripts/zhipu_cogview.py "一只可爱的猫"
# Output: /root/.openclaw/workspace/images/cogview_1770396304.png
```

Step 2 - Send via message tool:
```
action: send
channel: feishu
media: /root/.openclaw/workspace/images/cogview_1770396304.png
message: 🎨 一只可爱的猫
```

Step 3 - Reply:
```
NO_REPLY
```
