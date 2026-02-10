---
name: zhipu-cogview
description: Generate images using Zhipu AI's CogView API and send to Feishu. Use when the user requests image generation or asks to create/draw/generate pictures.
---

# Zhipu CogView Image Generation

## Workflow

When user requests an image:

1. **Generate image:**
   ```bash
   python3 scripts/zhipu_cogview.py "图片描述"
   ```

2. **Send to Feishu:**
   ```
   message(
     action="send",
     channel="feishu",
     media="<generated-image-path>",
     message="🎨 <description>"
   )
   ```

3. **Reply:** `NO_REPLY`

That's it.
