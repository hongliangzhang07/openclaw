#!/bin/bash
# patch_godot_http.sh — Godot Web 导出 HTTP 兼容补丁
# 用法: ./patch_godot_http.sh <export_dir>
# 每次 Godot 导出后必须运行！
DIR=${1:-.}
echo "🔧 Patching $DIR for HTTP compatibility..."

# 补丁1: ensureCrossOriginIsolationHeaders
sed -i 's/"ensureCrossOriginIsolationHeaders":true/"ensureCrossOriginIsolationHeaders":false/g' "$DIR/index.html"

# 补丁2: AudioPositionWorklet
sed -i 's/GodotAudio.audioPositionWorkletPromise=ctx.audioWorklet.addModule(path)/GodotAudio.audioPositionWorkletPromise=(ctx.audioWorklet?ctx.audioWorklet.addModule(path):Promise.resolve())/g' "$DIR/index.js"

# 补丁3: AudioWorklet
sed -i 's/GodotAudioWorklet.promise=GodotAudio.ctx.audioWorklet.addModule(path)/GodotAudioWorklet.promise=(GodotAudio.ctx.audioWorklet?GodotAudio.ctx.audioWorklet.addModule(path):Promise.resolve())/g' "$DIR/index.js"

# 补丁4: Secure Context 检查绕过
sed -i "s/return window\['isSecureContext'\] === true;/return true;/" "$DIR/index.js"

echo "✅ Done. Verify:"
grep -o '"ensureCrossOriginIsolationHeaders":[a-z]*' "$DIR/index.html"
echo "AudioWorklet patches: $(grep -c 'audioWorklet?.*addModule' "$DIR/index.js")/2"
echo "SecureContext bypass: $(grep -c 'return true;' "$DIR/index.js" | head -1)"
