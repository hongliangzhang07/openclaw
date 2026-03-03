#!/usr/bin/env python3
"""
Generate parallax layers from a 2D scene image using simple depth heuristics.
Splits image into 3 layers (far/mid/near) based on vertical position + brightness.
Outputs PNG layers with transparency for 2.5D parallax effect.
"""
from PIL import Image, ImageFilter
import numpy as np
import sys, os

def estimate_depth(img_array):
    """Simple depth estimation: top=far, bottom=near, darker=farther"""
    h, w = img_array.shape[:2]
    # Vertical gradient (top=0 far, bottom=1 near)
    y_depth = np.linspace(0, 1, h).reshape(h, 1)
    y_depth = np.broadcast_to(y_depth, (h, w))
    # Brightness component (darker = farther)
    if len(img_array.shape) == 3:
        gray = np.mean(img_array[:,:,:3], axis=2) / 255.0
    else:
        gray = img_array / 255.0
    bright_depth = gray * 0.3  # subtle influence
    # Combined depth map 0=far, 1=near
    depth = y_depth * 0.7 + bright_depth
    # Normalize to 0-1
    depth = (depth - depth.min()) / (depth.max() - depth.min() + 1e-8)
    return depth

def split_layers(img, depth, num_layers=3):
    """Split image into layers based on depth ranges"""
    arr = np.array(img)
    h, w = arr.shape[:2]
    layers = []
    thresholds = np.linspace(0, 1, num_layers + 1)
    
    for i in range(num_layers):
        lo, hi = thresholds[i], thresholds[i+1]
        mask = ((depth >= lo) & (depth < hi)).astype(np.uint8) * 255
        # Smooth mask edges
        mask_img = Image.fromarray(mask).filter(ImageFilter.GaussianBlur(3))
        mask = np.array(mask_img)
        # Create RGBA layer
        if arr.shape[2] == 4:
            layer = arr.copy()
        else:
            layer = np.concatenate([arr, np.full((h,w,1), 255, dtype=np.uint8)], axis=2)
        layer[:,:,3] = mask
        layers.append(Image.fromarray(layer, 'RGBA'))
    return layers

def main():
    if len(sys.argv) < 2:
        print("Usage: python3 gen_parallax.py <image_path> [output_dir]")
        sys.exit(1)
    
    img_path = sys.argv[1]
    out_dir = sys.argv[2] if len(sys.argv) > 2 else os.path.dirname(img_path)
    base_name = os.path.splitext(os.path.basename(img_path))[0]
    
    img = Image.open(img_path).convert('RGB')
    arr = np.array(img)
    
    print(f"Processing {img_path} ({img.width}x{img.height})")
    
    # Generate depth map
    depth = estimate_depth(arr)
    
    # Save depth map as grayscale
    depth_img = Image.fromarray((depth * 255).astype(np.uint8))
    depth_path = os.path.join(out_dir, f"{base_name}_depth.png")
    depth_img.save(depth_path)
    print(f"Saved depth map: {depth_path}")
    
    # Split into 3 layers
    layers = split_layers(img, depth, 3)
    layer_names = ['far', 'mid', 'near']
    for layer, name in zip(layers, layer_names):
        layer_path = os.path.join(out_dir, f"{base_name}_{name}.png")
        layer.save(layer_path)
        print(f"Saved layer: {layer_path}")
    
    print("Done!")

if __name__ == '__main__':
    main()
