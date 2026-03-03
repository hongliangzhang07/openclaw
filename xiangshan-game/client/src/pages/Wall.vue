<template>
  <div class="wall-page">
    <div class="wall-header">
      <h2>📝 景点留言墙</h2>
      <p class="wall-desc">在石浦古城留下你的足迹，便签 7 天后会随风飘走~</p>
    </div>

    <!-- 墙面 -->
    <div class="wall-board" ref="boardRef">
      <div class="wall-texture"></div>
      <!-- 装饰钉 -->
      <div class="corner-pin tl">📌</div>
      <div class="corner-pin tr">📌</div>

      <transition-group name="note-pop">
        <div v-for="note in notes" :key="note.id" class="sticky-note"
          :style="{
            left: note.x + '%',
            top: note.y + '%',
            '--color': note.color,
            '--rot': note.rotation + 'deg'
          }">
          <div class="note-pin">📌</div>
          <div class="note-body">
            <p class="note-content">{{ note.content }}</p>
            <div class="note-footer">
              <span class="note-author">— {{ note.nickname }}</span>
              <span class="note-time">{{ formatTime(note.created_at) }}</span>
            </div>
          </div>
          <button v-if="note.isMine" class="note-delete" @click="deleteNote(note.id)">✕</button>
        </div>
      </transition-group>

      <div v-if="!notes.length" class="wall-empty">
        <span class="empty-icon">🍃</span>
        <p>还没有人留言，做第一个吧！</p>
      </div>
    </div>

    <!-- 写留言 -->
    <div class="write-area">
      <div class="write-preview" :style="{'--color': previewColor}">
        <textarea v-model="newContent" maxlength="50" placeholder="写下你的心情（50字以内）" rows="2"></textarea>
        <div class="char-count">{{ newContent.length }}/50</div>
      </div>
      <div class="write-bottom">
        <input v-model="newNickname" placeholder="署名（选填）" maxlength="8" class="nick-input" />
        <button class="post-btn" :disabled="!newContent.trim() || posting" @click="postNote">
          {{ posting ? '贴上去...' : '📌 贴便签' }}
        </button>
      </div>
    </div>

    <!-- 奖励提示 -->
    <transition name="fade">
      <div v-if="showReward" class="reward-tip">+2 积分 ✨</div>
    </transition>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { api } from '../api'
import { useGameStore } from '../stores/game'

const gameStore = useGameStore()
const notes = ref([])
const newContent = ref('')
const newNickname = ref('')
const posting = ref(false)
const showReward = ref(false)
const boardRef = ref(null)

const previewColor = ref('#fff5d4')
const colors = ['#fff5d4', '#d4f5ff', '#ffd4e8', '#d4ffd8', '#f0d4ff', '#ffe4d4', '#d4e8ff']

onMounted(async () => {
  previewColor.value = colors[Math.floor(Math.random() * colors.length)]
  await loadNotes()
})

async function loadNotes() {
  try {
    const res = await api.getWallNotes()
    const userId = localStorage.getItem('xs_user_id')
    notes.value = (res.notes || []).map(n => ({
      ...n,
      isMine: n.user_id === userId
    }))
  } catch (e) { console.error(e) }
}

async function postNote() {
  if (!newContent.value.trim() || posting.value) return
  posting.value = true
  try {
    const res = await api.postWallNote(newContent.value.trim(), newNickname.value.trim())
    if (res.error) { alert(res.error); return }
    newContent.value = ''
    previewColor.value = colors[Math.floor(Math.random() * colors.length)]
    if (res.pointsAwarded) {
      gameStore.points = res.points
      showReward.value = true
      setTimeout(() => { showReward.value = false }, 2000)
    }
    await loadNotes()
  } catch (e) { console.error(e) }
  posting.value = false
}

async function deleteNote(id) {
  try {
    await api.deleteWallNote(id)
    notes.value = notes.value.filter(n => n.id !== id)
  } catch (e) { console.error(e) }
}

function formatTime(t) {
  if (!t) return ''
  const d = new Date(t + 'Z')
  const now = new Date()
  const diff = (now - d) / 1000 / 60
  if (diff < 60) return Math.floor(diff) + '分钟前'
  if (diff < 1440) return Math.floor(diff / 60) + '小时前'
  return Math.floor(diff / 1440) + '天前'
}
</script>

<style scoped>
.wall-page { padding-bottom: 20px; }
.wall-header { text-align: center; margin-bottom: 16px; }
.wall-header h2 { color: var(--gold); font-family: 'Noto Serif SC', serif; font-size: 22px; margin-bottom: 4px; }
.wall-desc { color: rgba(255,255,255,0.5); font-size: 12px; }

/* 墙面 */
.wall-board {
  position: relative; min-height: 400px; margin: 0 -4px;
  background: linear-gradient(135deg, #5a3e28 0%, #7a5a3e 30%, #6b4c32 60%, #5a3e28 100%);
  border-radius: 12px; padding: 20px; overflow: hidden;
  border: 3px solid #4a3020;
  box-shadow: inset 0 2px 20px rgba(0,0,0,0.4), 0 4px 12px rgba(0,0,0,0.3);
}
.wall-texture {
  position: absolute; inset: 0; opacity: 0.08;
  background-image: repeating-linear-gradient(0deg, transparent, transparent 20px, rgba(255,255,255,0.1) 20px, rgba(255,255,255,0.1) 21px),
    repeating-linear-gradient(90deg, transparent, transparent 30px, rgba(255,255,255,0.05) 30px, rgba(255,255,255,0.05) 31px);
  pointer-events: none;
}
.corner-pin { position: absolute; font-size: 16px; opacity: 0.6; z-index: 2; }
.corner-pin.tl { top: 6px; left: 8px; }
.corner-pin.tr { top: 6px; right: 8px; }

/* 便签 */
.sticky-note {
  position: absolute; width: 120px;
  transform: rotate(var(--rot));
  transition: transform 0.2s, box-shadow 0.2s;
  z-index: 1;
}
.sticky-note:active { transform: rotate(var(--rot)) scale(1.08); z-index: 10; }
.note-pin { text-align: center; font-size: 14px; margin-bottom: -6px; position: relative; z-index: 2; }
.note-body {
  background: var(--color);
  padding: 10px 8px 6px;
  border-radius: 2px;
  box-shadow: 2px 3px 8px rgba(0,0,0,0.25), 0 1px 2px rgba(0,0,0,0.15);
  position: relative;
  min-height: 60px;
}
.note-body::after {
  content: ''; position: absolute; bottom: 0; right: 0;
  width: 20px; height: 20px;
  background: linear-gradient(135deg, transparent 50%, rgba(0,0,0,0.06) 50%);
  border-radius: 0 0 2px 0;
}
.note-content {
  color: #3a2a1a; font-size: 12px; line-height: 1.6;
  word-break: break-all; margin: 0;
  font-family: 'Noto Sans SC', sans-serif;
}
.note-footer { margin-top: 6px; display: flex; justify-content: space-between; align-items: center; }
.note-author { color: #8a6a4a; font-size: 10px; font-style: italic; }
.note-time { color: #aaa; font-size: 9px; }
.note-delete {
  position: absolute; top: 2px; right: 2px;
  width: 18px; height: 18px; border: none; border-radius: 50%;
  background: rgba(200,50,50,0.7); color: #fff; font-size: 10px;
  cursor: pointer; display: flex; align-items: center; justify-content: center;
  opacity: 0; transition: opacity 0.2s;
}
.sticky-note:hover .note-delete { opacity: 1; }

.wall-empty { text-align: center; padding: 80px 20px; }
.empty-icon { font-size: 48px; display: block; margin-bottom: 12px; animation: leafFloat 3s ease-in-out infinite; }
@keyframes leafFloat { 0%,100%{transform:translateY(0) rotate(0)} 50%{transform:translateY(-10px) rotate(10deg)} }
.wall-empty p { color: rgba(255,255,255,0.4); font-size: 14px; }

/* 写留言 */
.write-area { margin-top: 16px; }
.write-preview {
  background: var(--color); border-radius: 4px; padding: 12px;
  box-shadow: 2px 3px 8px rgba(0,0,0,0.15);
  position: relative;
}
.write-preview textarea {
  width: 100%; border: none; background: transparent; resize: none;
  font-size: 14px; color: #3a2a1a; outline: none; line-height: 1.6;
  font-family: 'Noto Sans SC', sans-serif;
}
.write-preview textarea::placeholder { color: #b8a88a; }
.char-count { text-align: right; color: #b8a88a; font-size: 11px; }
.write-bottom { display: flex; gap: 8px; margin-top: 10px; }
.nick-input {
  flex: 1; padding: 10px 14px; border: 1px solid rgba(201,169,110,0.3);
  border-radius: 20px; background: rgba(255,255,255,0.06); color: #fff;
  font-size: 13px; outline: none;
}
.nick-input::placeholder { color: rgba(255,255,255,0.3); }
.post-btn {
  padding: 10px 24px; border: none; border-radius: 20px;
  background: linear-gradient(135deg, var(--gold), #a8854a); color: #fff;
  font-size: 14px; cursor: pointer; font-family: 'Noto Sans SC', sans-serif;
  white-space: nowrap;
}
.post-btn:disabled { opacity: 0.5; cursor: not-allowed; }
.post-btn:active:not(:disabled) { transform: scale(0.96); }

.reward-tip {
  position: fixed; top: 20%; left: 50%; transform: translateX(-50%);
  background: rgba(201,169,110,0.9); color: #fff; padding: 10px 24px;
  border-radius: 20px; font-size: 16px; font-weight: 700; z-index: 200;
  animation: rewardFloat 2s ease-out forwards;
}
@keyframes rewardFloat { 0%{opacity:1;transform:translateX(-50%) translateY(0)} 100%{opacity:0;transform:translateX(-50%) translateY(-40px)} }

.note-pop-enter-active { animation: noteIn 0.4s cubic-bezier(0.34,1.56,0.64,1); }
.note-pop-leave-active { animation: noteIn 0.3s ease-in reverse; }
@keyframes noteIn { 0%{transform:rotate(var(--rot)) scale(0);opacity:0} 100%{transform:rotate(var(--rot)) scale(1);opacity:1} }

.fade-enter-active,.fade-leave-active { transition: opacity 0.3s; }
.fade-enter-from,.fade-leave-to { opacity: 0; }
</style>
