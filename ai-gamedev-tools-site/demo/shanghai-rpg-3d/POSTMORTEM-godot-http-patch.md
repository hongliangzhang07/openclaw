# Godot Web 导出 HTTP 兼容性补丁 — 复盘文档

## 问题描述
Godot 4 Web 导出默认要求 HTTPS 安全上下文，在 HTTP 环境下会出现以下问题：
1. `ensureCrossOriginIsolationHeaders: true` → 页面白屏/canvas 不加载
2. `audioContext.audioWorklet` 为 undefined → JS 崩溃 `Cannot read properties of undefined (reading 'addModule')`

## 根因
Godot 4 Web 导出假设运行在 HTTPS 环境：
- `ensureCrossOriginIsolationHeaders` 尝试注册 Service Worker 设置 COOP/COEP 头，HTTP 下 Service Worker 不可用
- `AudioWorklet` API 仅在安全上下文（HTTPS/localhost）下可用，HTTP 下 `audioContext.audioWorklet` 为 `undefined`

## 必须打的 3 个补丁（每次导出后都要重新打）

### 补丁 1: ensureCrossOriginIsolationHeaders (index.html)
```bash
sed -i 's/"ensureCrossOriginIsolationHeaders":true/"ensureCrossOriginIsolationHeaders":false/g' export/index.html
```

### 补丁 2: AudioPositionWorklet (index.js)
```bash
sed -i 's/GodotAudio.audioPositionWorkletPromise=ctx.audioWorklet.addModule(path)/GodotAudio.audioPositionWorkletPromise=(ctx.audioWorklet?ctx.audioWorklet.addModule(path):Promise.resolve())/g' export/index.js
```

### 补丁 3: AudioWorklet (index.js)
```bash
sed -i 's/GodotAudioWorklet.promise=GodotAudio.ctx.audioWorklet.addModule(path)/GodotAudioWorklet.promise=(GodotAudio.ctx.audioWorklet?GodotAudio.ctx.audioWorklet.addModule(path):Promise.resolve())/g' export/index.js
```

## 一键补丁脚本
```bash
#!/bin/bash
# patch_godot_http.sh — Godot Web 导出 HTTP 兼容补丁
# 用法: ./patch_godot_http.sh <export_dir>
DIR=${1:-.}
echo "Patching $DIR for HTTP compatibility..."
sed -i 's/"ensureCrossOriginIsolationHeaders":true/"ensureCrossOriginIsolationHeaders":false/g' "$DIR/index.html"
sed -i 's/GodotAudio.audioPositionWorkletPromise=ctx.audioWorklet.addModule(path)/GodotAudio.audioPositionWorkletPromise=(ctx.audioWorklet?ctx.audioWorklet.addModule(path):Promise.resolve())/g' "$DIR/index.js"
sed -i 's/GodotAudioWorklet.promise=GodotAudio.ctx.audioWorklet.addModule(path)/GodotAudioWorklet.promise=(GodotAudio.ctx.audioWorklet?GodotAudio.ctx.audioWorklet.addModule(path):Promise.resolve())/g' "$DIR/index.js"
echo "Done. Verify:"
grep "ensureCrossOriginIsolationHeaders" "$DIR/index.html"
grep -c "audioWorklet?.*addModule" "$DIR/index.js"
```

## 为什么反复出现
- 每次 Godot 重新导出都会生成全新的 index.html 和 index.js，覆盖之前的补丁
- 子任务/自动化流程中容易遗漏补丁步骤
- **没有自动化脚本**，全靠手动记忆

## 防止复发措施
1. ✅ 创建 `patch_godot_http.sh` 一键补丁脚本，放在项目根目录
2. ✅ 导出流程标准化：`godot --headless --export-release "Web" export/index.html && ./patch_godot_http.sh export/`
3. ✅ 本文档作为永久参考
4. ⚠️ 长期方案：上 HTTPS（Let's Encrypt），彻底消除问题

## 受影响的项目
- `demo/shanghai-rpg/export/` — 旧版 2D RPG
- `demo/shanghai-rpg-3d/export/` — 新版 3D RPG（墨痕仙途）
- 未来所有 Godot Web 导出项目
