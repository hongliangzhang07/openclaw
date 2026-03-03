<template>
  <div class="home">
    <div class="bg-layer">
      <div class="mist mist-1"></div>
      <div class="mist mist-2"></div>
    </div>

    <div class="content">
      <div class="title-area">
        <h1 class="main-title">海上仙山</h1>
        <h2 class="sub-title">象山奇遇</h2>
        <p class="tagline">集齐七枚海灵珠，唤醒东海龙宫</p>
      </div>

      <div v-if="!userStore.isLoggedIn" class="auth-panel">
        <input v-model="username" placeholder="输入你的名字" @keyup.enter="handleAuth" />
        <button class="btn-gold" @click="handleAuth">{{ isNew ? '开始冒险' : '继续旅途' }}</button>
        <p class="toggle-auth" @click="isNew = !isNew">
          {{ isNew ? '已有账号？点此登录' : '新旅人？点此注册' }}
        </p>
        <p v-if="authError" class="error">{{ authError }}</p>
      </div>

      <div v-else class="main-area">
        <p class="welcome">欢迎回来，{{ userStore.nickname }}</p>

        <!-- 核心入口：开始冒险 + 图鉴 -->
        <div class="hero-actions">
          <div class="hero-card adventure" @click="enterChapter(1)">
            <span class="hero-icon">🏮</span>
            <div class="hero-text">
              <p class="hero-title">开始冒险</p>
              <p class="hero-sub">第一章 · 古城迷踪</p>
            </div>
            <span class="hero-arrow">▶</span>
          </div>
          <div class="hero-card collection" @click="$router.push('/collection')">
            <span class="hero-icon">📖</span>
            <div class="hero-text">
              <p class="hero-title">图鉴收藏</p>
              <p class="hero-sub">{{ gameStore.collectedCount || 0 }}/53 已收集</p>
            </div>
            <span class="hero-arrow">▶</span>
          </div>
        </div>

        <!-- 快捷功能 -->
        <div class="quick-grid">
          <div class="quick-item" @click="$router.push('/checkin')">
            <span class="qi-icon">📅</span>
            <span class="qi-label">每日签到</span>
          </div>
          <div class="quick-item" @click="$router.push('/wall')">
            <span class="qi-icon">📝</span>
            <span class="qi-label">留言墙</span>
          </div>
          <div class="quick-item" @click="$router.push('/shop')">
            <span class="qi-icon">🏪</span>
            <span class="qi-label">商店</span>
          </div>
          <div class="quick-item" @click="$router.push('/exchange')">
            <span class="qi-icon">🎁</span>
            <span class="qi-label">积分兑换</span>
          </div>
        </div>

        <!-- 章节预览 -->
        <div class="section-title">📜 章节一览</div>
        <div class="chapters">
          <div class="chapter-card playable" @click="enterChapter(1)">
            <div class="chapter-icon">🏮</div>
            <div class="chapter-info">
              <h3>第一章</h3>
              <p>古城迷踪</p>
              <span class="chapter-loc">石浦渔港古城</span>
            </div>
            <div class="chapter-arrow">▶</div>
          </div>
          <div v-for="ch in lockedChapters" :key="ch.num" class="chapter-card locked">
            <div class="chapter-icon">{{ ch.icon }}</div>
            <div class="chapter-info">
              <h3>第{{ ch.num }}章</h3>
              <p>{{ ch.name }}</p>
              <span class="chapter-loc">{{ ch.loc }}</span>
            </div>
            <div class="chapter-lock">🔒</div>
          </div>
        </div>
      </div>
    </div>

    <div class="wave-bottom">
      <svg viewBox="0 0 1440 120" preserveAspectRatio="none">
        <path d="M0,60 C360,120 720,0 1080,60 C1260,90 1380,30 1440,60 L1440,120 L0,120Z" fill="var(--sea-deep)" opacity="0.3"/>
        <path d="M0,80 C360,40 720,100 1080,60 C1260,40 1380,80 1440,60 L1440,120 L0,120Z" fill="var(--sea-deep)" opacity="0.2"/>
      </svg>
    </div>
  </div>
</template>

<script setup>
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { useUserStore } from '../stores/user'
import { useGameStore } from '../stores/game'

const router = useRouter()
const userStore = useUserStore()
const gameStore = useGameStore()

const username = ref('')
const isNew = ref(true)
const authError = ref('')

const lockedChapters = [
  { num: 2, name: '影视奇缘', loc: '象山影视城', icon: '🎬' },
  { num: 3, name: '渔歌唱晚', loc: '中国渔村', icon: '🎣' },
  { num: 4, name: '龙吟松兰', loc: '松兰山海滨', icon: '🐉' },
  { num: 5, name: '石林秘境', loc: '花岙岛', icon: '🪨' },
  { num: 6, name: '东海钓神', loc: '渔山列岛', icon: '🎏' },
  { num: 7, name: '龙宫现世', loc: '东门岛', icon: '🏯' },
]

async function handleAuth() {
  if (!username.value.trim()) { authError.value = '请输入名字'; return }
  authError.value = ''
  const res = isNew.value
    ? await userStore.register(username.value.trim(), username.value.trim())
    : await userStore.login(username.value.trim())
  if (res.error) { authError.value = res.error }
  else {
    gameStore.loadProgress()
    gameStore.loadPoints()
    gameStore.loadCollections()
  }
}

function enterChapter(ch) {
  router.push('/game')
}
</script>

<style scoped>
.home { min-height: 100vh; position: relative; background: linear-gradient(180deg, #1a1a2e 0%, #0a3d62 40%, var(--bg) 100%); }
.bg-layer { position: absolute; inset: 0; overflow: hidden; }
.mist { position: absolute; width: 200%; height: 100px; opacity: 0.15; background: white; filter: blur(40px); }
.mist-1 { top: 20%; left: -50%; animation: drift 20s ease-in-out infinite; }
.mist-2 { top: 35%; left: -30%; animation: drift 25s ease-in-out infinite reverse; }
@keyframes drift { 0%,100% { transform: translateX(0); } 50% { transform: translateX(10%); } }
.content { position: relative; z-index: 1; padding: 50px 20px 40px; }
.title-area { text-align: center; margin-bottom: 36px; }
.main-title { font-size: 42px; color: var(--gold); letter-spacing: 8px; text-shadow: 0 2px 20px rgba(201,169,110,0.5); margin-bottom: 4px; }
.sub-title { font-size: 28px; color: #fff; letter-spacing: 12px; font-weight: 400; margin-bottom: 16px; }
.tagline { color: var(--sea-light); font-size: 14px; letter-spacing: 2px; }

/* 登录 */
.auth-panel { max-width: 300px; margin: 0 auto; text-align: center; }
.auth-panel input { width: 100%; padding: 12px 16px; border: 1px solid var(--gold); border-radius: 24px; background: rgba(255,255,255,0.1); color: #fff; font-size: 16px; text-align: center; outline: none; margin-bottom: 16px; font-family: 'Noto Sans SC', sans-serif; }
.auth-panel input::placeholder { color: rgba(255,255,255,0.5); }
.btn-gold { width: 100%; padding: 14px; border: none; border-radius: 24px; background: linear-gradient(135deg, var(--gold), #a8854a); color: #fff; font-size: 18px; cursor: pointer; font-family: 'Noto Serif SC', serif; letter-spacing: 4px; }
.btn-gold:active { transform: scale(0.97); }
.toggle-auth { color: var(--sea-light); font-size: 13px; margin-top: 12px; cursor: pointer; }
.error { color: var(--sunset); font-size: 13px; margin-top: 8px; }

/* 主区域 */
.main-area { max-width: 420px; margin: 0 auto; }
.welcome { text-align: center; color: var(--gold); font-size: 16px; margin-bottom: 20px; }

/* 核心双入口 */
.hero-actions { display: flex; flex-direction: column; gap: 12px; margin-bottom: 20px; }
.hero-card {
  display: flex; align-items: center; gap: 14px;
  padding: 18px 20px; border-radius: 16px;
  cursor: pointer; transition: transform 0.15s;
}
.hero-card:active { transform: scale(0.97); }
.hero-card.adventure {
  background: linear-gradient(135deg, rgba(201,169,110,0.2), rgba(201,169,110,0.08));
  border: 2px solid var(--gold);
  box-shadow: 0 0 20px rgba(201,169,110,0.15);
}
.hero-card.collection {
  background: linear-gradient(135deg, rgba(30,144,255,0.15), rgba(30,144,255,0.05));
  border: 2px solid rgba(30,144,255,0.5);
  box-shadow: 0 0 20px rgba(30,144,255,0.1);
}
.hero-icon { font-size: 36px; }
.hero-text { flex: 1; }
.hero-title { color: #fff; font-size: 18px; font-weight: 700; font-family: 'Noto Serif SC', serif; }
.hero-card.adventure .hero-title { color: var(--gold); }
.hero-card.collection .hero-title { color: #5dade2; }
.hero-sub { color: rgba(255,255,255,0.5); font-size: 12px; margin-top: 2px; }
.hero-arrow { color: rgba(255,255,255,0.3); font-size: 22px; }

/* 快捷功能 */
.quick-grid {
  display: grid; grid-template-columns: repeat(4, 1fr); gap: 10px;
  margin-bottom: 24px;
}
.quick-item {
  display: flex; flex-direction: column; align-items: center; gap: 6px;
  padding: 14px 4px; border-radius: 14px;
  background: rgba(255,255,255,0.05); border: 1px solid rgba(255,255,255,0.08);
  cursor: pointer; transition: all 0.15s;
}
.quick-item:active { transform: scale(0.93); background: rgba(255,255,255,0.1); }
.qi-icon { font-size: 26px; }
.qi-label { color: rgba(255,255,255,0.6); font-size: 11px; }

/* 章节 */
.section-title { color: var(--gold); font-size: 15px; font-family: 'Noto Serif SC', serif; margin-bottom: 12px; letter-spacing: 2px; }
.chapters { display: flex; flex-direction: column; gap: 10px; margin-bottom: 24px; padding-bottom: 60px; }
.chapter-card { display: flex; align-items: center; gap: 12px; padding: 14px; border-radius: 12px; background: rgba(255,255,255,0.06); border: 1px solid rgba(201,169,110,0.2); }
.chapter-card.playable { cursor: pointer; border-color: var(--gold); background: rgba(201,169,110,0.08); }
.chapter-card.playable:active { transform: scale(0.98); }
.chapter-card.locked { opacity: 0.4; }
.chapter-icon { font-size: 28px; width: 40px; text-align: center; }
.chapter-info { flex: 1; }
.chapter-info h3 { color: #fff; font-size: 14px; font-family: 'Noto Serif SC', serif; }
.chapter-info p { color: var(--gold); font-size: 13px; }
.chapter-loc { color: var(--sea-light); font-size: 11px; }
.chapter-arrow { color: var(--gold); font-size: 18px; margin-left: auto; }
.chapter-lock { margin-left: auto; font-size: 16px; }

.wave-bottom { position: fixed; bottom: 0; left: 0; right: 0; height: 60px; pointer-events: none; }
.wave-bottom svg { width: 100%; height: 100%; }
</style>
