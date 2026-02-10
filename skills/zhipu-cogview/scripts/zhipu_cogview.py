#!/usr/bin/env python3
"""
智谱 CogView 图像生成脚本
使用方法: python zhipu_cogview.py "你的提示词"
"""

import requests
import sys
import json
import os
from pathlib import Path

# 从环境变量或配置文件读取 API Key
API_KEY = os.getenv('ZHIPU_API_KEY', 'a6c3ccf62abf66c73c300273fb06ccc6.72nGfnjs8euNVuYz')
API_URL = "https://open.bigmodel.cn/api/paas/v4/images/generations"

def generate_image(prompt, model="cogview-3-plus", size="1024x1024"):
    """
    调用智谱 CogView API 生成图片
    
    Args:
        prompt: 图片描述提示词
        model: 模型名称，可选 cogview-3, cogview-3-plus
        size: 图片尺寸，可选 1024x1024, 768x1024, 1024x768
    
    Returns:
        图片URL或本地保存路径
    """
    headers = {
        "Authorization": f"Bearer {API_KEY}",
        "Content-Type": "application/json"
    }
    
    payload = {
        "model": model,
        "prompt": prompt,
        "size": size
    }
    
    print(f"🎨 正在生成图片...")
    print(f"📝 提示词: {prompt}")
    print(f"🤖 模型: {model}")
    print(f"📐 尺寸: {size}")
    
    try:
        response = requests.post(API_URL, headers=headers, json=payload, timeout=60)
        response.raise_for_status()
        
        result = response.json()
        
        if 'data' in result and len(result['data']) > 0:
            image_url = result['data'][0]['url']
            print(f"\n✅ 图片生成成功!")
            print(f"🔗 图片URL: {image_url}")
            
            # 下载图片到本地
            img_response = requests.get(image_url, timeout=30)
            img_response.raise_for_status()
            
            # 保存到工作区
            output_dir = Path("/root/.openclaw/workspace/images")
            output_dir.mkdir(exist_ok=True)
            
            # 使用时间戳命名
            import time
            filename = f"cogview_{int(time.time())}.png"
            output_path = output_dir / filename
            
            with open(output_path, 'wb') as f:
                f.write(img_response.content)
            
            print(f"💾 图片已保存: {output_path}")
            return str(output_path)
        else:
            print(f"❌ 生成失败: {result}")
            return None
            
    except requests.exceptions.RequestException as e:
        print(f"❌ 请求失败: {e}")
        if hasattr(e, 'response') and e.response is not None:
            print(f"响应内容: {e.response.text}")
        return None
    except Exception as e:
        print(f"❌ 错误: {e}")
        return None

def main():
    if len(sys.argv) < 2:
        print("使用方法: python zhipu_cogview.py '你的提示词'")
        print("示例: python zhipu_cogview.py '一只可爱的猫咪在草地上玩耍'")
        sys.exit(1)
    
    prompt = sys.argv[1]
    
    # 可选参数
    model = sys.argv[2] if len(sys.argv) > 2 else "cogview-3-plus"
    size = sys.argv[3] if len(sys.argv) > 3 else "1024x1024"
    
    image_path = generate_image(prompt, model, size)
    
    if image_path:
        print(f"\n🎉 完成! 图片路径: {image_path}")
    else:
        print("\n😞 生成失败")
        sys.exit(1)

if __name__ == "__main__":
    main()
