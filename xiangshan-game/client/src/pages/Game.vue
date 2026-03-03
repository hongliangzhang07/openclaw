<template>
  <div class="game-page">
    <div class="scene-bg">
      <div class="fog fog-1"></div>
      <div class="fog fog-2"></div>
    </div>

    <div class="top-bar">
      <button class="back-btn" @click="$router.push('/')">← 返回</button>
      <div class="chapter-title">第一章 · 古城迷踪</div>
      <div class="pearl-count">🔮 {{ gameStore.pearlsCollected.length }}/7</div>
    </div>

    <div class="scene-content">
      <div class="scene-desc">
        <p>石浦古城，六百年渔港。青石板路蜿蜒而上，两旁是斑驳的明清老屋。</p>
        <p>老渔翁交给你一盏鱼灯，说道："跟着灯光走……"</p>
      </div>

      <div class="npc-area">
        <div v-for="npc in npcList" :key="npc.id" class="npc-card" @click="openNpc(npc)">
          <div class="npc-emoji">{{ npc.emoji }}</div>
          <div class="npc-label">{{ npc.name }}</div>
          <div class="npc-location">{{ npc.location }}</div>
        </div>
      </div>

      <!-- 留言墙 - 醒目位置 -->
      <div class="wall-banner" @click="$router.push('/wall')">
        <div class="wall-banner-bg"></div>
        <div class="wall-banner-content">
          <span class="wall-banner-icon">📝</span>
          <div class="wall-banner-text">
            <p class="wall-banner-title">古城留言墙</p>
            <p class="wall-banner-desc">在石浦古城留下你的足迹 · 每次+2积分</p>
          </div>
          <span class="wall-banner-arrow">›</span>
        </div>
      </div>

      <div class="action-area">
        <h3>🎮 趣味小游戏</h3>
        <div class="puzzle-list">
          <div class="puzzle-card" @click="$router.push('/minigame/fishing')">
            <span class="puzzle-icon">🎣</span>
            <div>
              <p class="puzzle-name">东海钓鱼</p>
              <p class="puzzle-desc">垂钓东海，收杆博弈</p>
            </div>
            <span class="puzzle-reward">+10~50</span>
          </div>
          <div class="puzzle-card" @click="$router.push('/minigame/card-match')">
            <span class="puzzle-icon">🃏</span>
            <div>
              <p class="puzzle-name">海鲜翻牌</p>
              <p class="puzzle-desc">记忆配对，收集海鲜图鉴</p>
            </div>
            <span class="puzzle-reward">+10~50</span>
          </div>
          <div class="puzzle-card" @click="$router.push('/minigame/fish-lamp')">
            <span class="puzzle-icon">🏮</span>
            <div>
              <p class="puzzle-name">鱼灯拼图</p>
              <p class="puzzle-desc">拼出精美鱼灯</p>
            </div>
            <span class="puzzle-reward">+10~50</span>
          </div>
        </div>
      </div>

      <div class="action-area">
        <h3>🧩 经典解谜</h3>
        <div class="puzzle-list">
          <div class="puzzle-card" @click="$router.push('/puzzle/couplet')">
            <span class="puzzle-icon">📜</span>
            <div>
              <p class="puzzle-name">对联填字</p>
              <p class="puzzle-desc">庙祝老陈的对联谜题</p>
            </div>
          </div>
          <div class="puzzle-card" @click="$router.push('/puzzle/direction')">
            <span class="puzzle-icon">🧭</span>
            <div>
              <p class="puzzle-name">方位选择</p>
              <p class="puzzle-desc">渔歌号子中的方位密码</p>
            </div>
          </div>
        </div>
      </div>

    </div>

    <InkDialog
      :visible="showDialog"
      :npc-id="currentNpc?.id"
      :npc-name="currentNpc?.name"
      :npc-emoji="currentNpc?.emoji"
      @close="showDialog = false"
      @collect="onCollect"
    />

    <transition name="fade">
      <div v-if="collectMsg" class="collect-toast">
        🎉 获得图鉴：{{ collectMsg }}
      </div>
    </transition>
  </div>
</template>

<script setup>
import { ref } from 'vue'
import { useGameStore } from '../stores/game'
import InkDialog from '../components/InkDialog.vue'

const gameStore = useGameStore()
const showDialog = ref(false)
const currentNpc = ref(null)
const collectMsg = ref('')

const npcList = [
  { id: 'laoyuweng', name: '老渔翁', emoji: '🎣', location: '古城入口' },
  { id: 'miaozhulaochen', name: '庙祝老陈', emoji: '🏮', location: '关帝庙' },
  { id: 'xiabingapo', name: '虾饼阿婆', emoji: '👵', location: '美食街' },
]

function openNpc(npc) {
  currentNpc.value = npc
  showDialog.value = true
}

async function onCollect({ itemId, itemType, name }) {
  const res = await gameStore.collectItem(itemId, itemType)
  if (res.success) {
    collectMsg.value = name
    setTimeout(() => { collectMsg.value = '' }, 2500)
  }
}
</script>

<style scoped>
.game-page { min-height: 100vh; background: linear-gradient(180deg, #1a1a2e, #0a3d62 30%, #1a3a4a 60%, var(--bg) 100%); position: relative; }
.scene-bg { position: absolute; inset: 0; overflow: hidden; }
.fog { position: absolute; width: 200%; height: 80px; background: white; opacity: 0.08; filter: blur(30px); }
.fog-1 { top: 15%; animation: drift 18s ease-in-out infinite; }
.fog-2 { top: 25%; animation: drift 22s ease-in-out infinite reverse; }
@keyframes drift { 0%,100% { transform: translateX(-10%); } 50% { transform: translateX(5%); } }
.top-bar { position: relative; z-index: 2; display: flex; align-items: center; justify-content: space-between; padding: 16px; }
.back-btn { background: none; border: none; color: var(--gold); font-size: 16px; cursor: pointer; font-family: 'Noto Sans SC', sans-serif; }
.chapter-title { color: #fff; font-family: 'Noto Serif SC', serif; font-size: 18px; letter-spacing: 2px; }
.pearl-count { color: var(--sea-light); font-size: 14px; }
.scene-content { position: relative; z-index: 2; padding: 0 16px 100px; }
.scene-desc { background: rgba(244,228,193,0.12); border: 1px solid rgba(201,169,110,0.2); border-radius: 12px; padding: 16px; margin-bottom: 24px; }
.scene-desc p { color: rgba(255,255,255,0.85); font-size: 14px; line-height: 1.8; margin-bottom: 4px; }
.npc-area { display: flex; gap: 10px; margin-bottom: 24px; }
.npc-card { flex: 1; background: rgba(255,255,255,0.1); border: 1px solid rgba(201,169,110,0.3); border-radius: 12px; padding: 16px 8px; text-align: center; cursor: pointer; transition: transform 0.2s; }
.npc-card:active { transform: scale(0.95); }
.npc-emoji { font-size: 36px; margin-bottom: 6px; }
.npc-label { color: var(--gold); font-size: 14px; font-weight: 700; }
.npc-location { color: var(--sea-light); font-size: 11px; margin-top: 2px; }
.action-area { margin-bottom: 24px; }
.action-area h3 { color: var(--gold); font-family: 'Noto Serif SC', serif; font-size: 18px; margin-bottom: 12px; }
.puzzle-list { display: flex; flex-direction: column; gap: 10px; }
.puzzle-card { display: flex; align-items: center; gap: 12px; background: rgba(255,255,255,0.1); border: 1px solid rgba(201,169,110,0.2); border-radius: 12px; padding: 14px 16px; cursor: pointer; transition: transform 0.2s; }
.puzzle-card:active { transform: scale(0.97); }
.puzzle-icon { font-size: 28px; }
.puzzle-name { color: #fff; font-size: 15px; font-weight: 700; }
.puzzle-desc { color: var(--sea-light); font-size: 12px; margin-top: 2px; }
.puzzle-reward { margin-left: auto; color: var(--gold); font-size: 12px; font-weight: 700; }
.collect-toast { position: fixed; top: 80px; left: 50%; transform: translateX(-50%); background: linear-gradient(135deg, var(--gold), #a8854a); color: #fff; padding: 12px 24px; border-radius: 24px; font-size: 15px; z-index: 200; box-shadow: 0 4px 20px rgba(0,0,0,0.3); }

/* 留言墙 banner */
.wall-banner {
  position: relative; margin-bottom: 24px; border-radius: 14px; overflow: hidden;
  cursor: pointer; transition: transform 0.15s;
}
.wall-banner:active { transform: scale(0.97); }
.wall-banner-bg {
  position: absolute; inset: 0;
  background: linear-gradient(135deg, #5a3e28, #7a5a3e, #6b4c32);
  opacity: 0.9;
}
.wall-banner-bg::after {
  content: ''; position: absolute; inset: 0;
  background-image: repeating-linear-gradient(0deg, transparent, transparent 12px, rgba(255,255,255,0.04) 12px, rgba(255,255,255,0.04) 13px);
}
.wall-banner-content {
  position: relative; z-index: 1; display: flex; align-items: center; gap: 14px;
  padding: 16px 18px;
  border: 1px solid rgba(201,169,110,0.4); border-radius: 14px;
}
.wall-banner-icon { font-size: 32px; }
.wall-banner-text { flex: 1; }
.wall-banner-title { color: var(--gold); font-size: 16px; font-weight: 700; font-family: 'Noto Serif SC', serif; }
.wall-banner-desc { color: rgba(255,255,255,0.6); font-size: 12px; margin-top: 2px; }
.wall-banner-arrow { color: var(--gold); font-size: 28px; font-weight: 300; opacity: 0.6; }
</style>
