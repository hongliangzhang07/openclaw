#!/bin/bash
# Build and export Godot project for Web

PROJECT_DIR="/root/.openclaw/workspace/ai-gamedev-tools-site/demo/shanghai-rpg"
EXPORT_DIR="/root/.openclaw/workspace/ai-gamedev-tools-site/demo/shanghai-rpg/export"

cd "$PROJECT_DIR"

# Check for export templates
if [ ! -d "$HOME/.local/share/godot/export_templates/4.4.1.stable" ]; then
    echo "Export templates not found. Downloading..."
    mkdir -p /tmp/godot_templates
    cd /tmp/godot_templates
    wget -q "https://ghfast.top/https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_export_templates.tpz" -O templates.tpz
    unzip -o templates.tpz -d "$HOME/.local/share/godot/export_templates/4.4.1.stable"
fi

# Create export preset for Web
cat > "$PROJECT_DIR/export_presets.cfg" << 'EOF'
[preset:0]
name="Web"
platform="Web"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="export/index.html"
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false

[preset:0.options]
custom_template/debug=""
custom_template/release=""
variant/extensions_support=false
variant/thread_support=true
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/export_icon=true
html/custom_html_shell=""
html/head_include=""
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=false
progressive_web_app/enabled=false
EOF

# Export
mkdir -p "$EXPORT_DIR"
godot --headless --export-release "Web" "$EXPORT_DIR/index.html"

echo "Export complete: $EXPORT_DIR/"
