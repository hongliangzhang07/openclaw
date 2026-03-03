<template>
  <div class="collection-page">
    <div class="top-bar">
      <button class="back-btn" @click="$router.push('/')">← 返回</button>
      <div class="page-title">图鉴收藏</div>
      <div class="count">{{ totalCollected }}/{{ totalItems }}</div>
    </div>

    <div class="progress-bar">
      <div class="progress-fill" :style="{ width: progressPct + '%' }"></div>
      <span class="progress-text">{{ progressPct }}%</span>
    </div>

    <div class="tabs">
      <button v-for="tab in tabs" :key="tab.key"
        :class="['tab-btn', activeTab === tab.key ? 'active' : '']"
        @click="activeTab = tab.key">
        {{ tab.icon }} {{ tab.label }}
      </button>
    </div>

    <div class="grid">
      <div v-for="item in currentItems" :key="item.id"
        :class="['card', item.collected ? 'unlocked' : 'locked', 'rarity-' + item.rarity]"
        @click="showDetail(item)">
        <div class="rarity-badge" v-if="item.collected">{{ rarityLabel(item.rarity) }}</div>
        <div class="card-img-wrap" v-if="item.image" :class="{ locked: !item.collected }">
          <img :src="imgSrc(item.image)" class="card-img" :alt="item.collected ? item.name : '未发现'" loading="lazy" />
          <div v-if="!item.collected" class="lock-overlay">🔒</div>
        </div>
        <div class="card-img-wrap placeholder" v-else-if="item.collected && item.placeholder">
          <span class="placeholder-emoji">{{ item.placeholder }}</span>
        </div>
        <div v-else class="card-icon">{{ item.collected ? item.icon : '❓' }}</div>
        <div class="card-name">{{ item.collected ? item.name : '???' }}</div>
        <div v-if="item.collected" class="card-desc">{{ item.desc }}</div>
        <div v-else-if="item.image" class="card-hint">{{ item.howTo || '探索获取' }}</div>
        <div v-if="!item.collected" class="card-hint">{{ item.howTo }}</div>
      </div>
    </div>

    <transition name="fade">
      <div v-if="detailItem" class="detail-overlay" @click.self="detailItem = null">
        <div :class="['detail-card', 'rarity-' + detailItem.rarity, {locked: !detailItem.collected}]">
          <div v-if="detailItem.image" class="detail-img-wrap" :class="{locked: !detailItem.collected}">
            <img :src="imgSrc(detailItem.image)" class="detail-img" :alt="detailItem.name" />
            <div v-if="!detailItem.collected" class="detail-lock-overlay">🔒</div>
          </div>
          <div v-else-if="detailItem.placeholder" class="detail-img-wrap placeholder">
            <span class="placeholder-emoji-lg">{{ detailItem.placeholder }}</span>
          </div>
          <div v-else class="detail-icon">{{ detailItem.collected ? detailItem.icon : '❓' }}</div>
          <h3>{{ detailItem.collected ? detailItem.name : '??? ' + rarityLabel(detailItem.rarity) }}</h3>
          <span class="detail-rarity">{{ rarityLabel(detailItem.rarity) }}</span>
          <p class="detail-desc">{{ detailItem.desc }}</p>
          <p class="detail-how">{{ detailItem.collected ? '' : '🔑 ' }}获取方式：{{ detailItem.howTo }}</p>
          <div class="detail-actions">
            <button class="close-btn" @click="detailItem = null">关闭</button>
          </div>
        </div>
      </div>
    </transition>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { api } from '../api'

const activeTab = ref('food')
const catalog = ref({})
const totalItems = ref(0)
const totalCollected = ref(0)
const detailItem = ref(null)

const BASE = import.meta.env.VITE_API_URL || '/game-api'

const tabs = [
  { key: 'food', label: '美食', icon: '🍜' },
  { key: 'fish', label: '鱼类', icon: '🐟' },
  { key: 'intangible', label: '非遗', icon: '🏮' },
  { key: 'shell', label: '贝壳', icon: '🐚' },
]

onMounted(async () => {
  const res = await api.getCatalog()
  catalog.value = res.catalog || {}
  totalItems.value = res.total || 0
  totalCollected.value = res.collected || 0
})

const currentItems = computed(() => catalog.value[activeTab.value] || [])
const progressPct = computed(() => totalItems.value ? Math.round(totalCollected.value / totalItems.value * 100) : 0)

function rarityLabel(r) {
  return { common: '普通', rare: '稀有', legend: '传说' }[r] || r
}

function imgSrc(url) {
  if (!url) return ''
  if (url.startsWith('http')) return url
  // 通过 nginx /game/ 路径访问时，图片在 /game/images/ 下
  const base = BASE.replace('/game-api', '/game')
  return base + url
}

function showDetail(item) {
  detailItem.value = item
}
</script>

<style scoped>
.collection-page { min-height: 100vh; background: linear-gradient(180deg, #1a1a2e, #0a3d62 50%, var(--bg) 100%); padding-bottom: 40px; }
.top-bar { display: flex; align-items: center; justify-content: space-between; padding: 16px; }
.back-btn { background: none; border: none; color: var(--gold); font-size: 16px; cursor: pointer; }
.page-title { color: #fff; font-family: 'Noto Serif SC', serif; font-size: 20px; letter-spacing: 4px; }
.count { color: var(--sea-light); font-size: 14px; }
.progress-bar { margin: 0 16px 16px; height: 8px; background: rgba(255,255,255,0.1); border-radius: 4px; position: relative; overflow: hidden; }
.progress-fill { height: 100%; background: linear-gradient(90deg, var(--gold), #e8b84a); border-radius: 4px; transition: width 0.5s; }
.progress-text { position: absolute; right: 8px; top: -18px; color: var(--gold); font-size: 12px; }
.tabs { display: flex; gap: 8px; padding: 0 16px; margin-bottom: 16px; overflow-x: auto; }
.tab-btn { padding: 8px 16px; border: 1px solid rgba(201,169,110,0.3); border-radius: 20px; background: rgba(255,255,255,0.05); color: rgba(255,255,255,0.6); font-size: 13px; cursor: pointer; white-space: nowrap; }
.tab-btn.active { background: rgba(201,169,110,0.2); border-color: var(--gold); color: var(--gold); }
.grid { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; padding: 0 16px; }
.card { background: rgba(244,228,193,0.08); border: 2px solid rgba(138,138,154,0.3); border-radius: 12px; padding: 16px 12px; text-align: center; transition: transform 0.2s; position: relative; overflow: hidden; }
.card.unlocked { cursor: pointer; }
.card.unlocked:active { transform: scale(0.97); }
.card.locked { opacity: 0.7; cursor: pointer; }
.card.locked:active { transform: scale(0.97); }
.card.rarity-common.unlocked { border-color: #8a8a9a; }
.card.rarity-rare.unlocked { border-color: #1e90ff; box-shadow: 0 0 12px rgba(30,144,255,0.2); }
.card.rarity-legend.unlocked { border-color: #c9a96e; box-shadow: 0 0 16px rgba(201,169,110,0.3); background: rgba(201,169,110,0.1); }
.rarity-badge { position: absolute; top: 6px; right: 6px; font-size: 10px; padding: 2px 8px; border-radius: 10px; z-index: 2; }
.rarity-common .rarity-badge { background: rgba(138,138,154,0.3); color: #aaa; }
.rarity-rare .rarity-badge { background: rgba(30,144,255,0.2); color: #1e90ff; }
.rarity-legend .rarity-badge { background: rgba(201,169,110,0.2); color: #c9a96e; }
.card-img-wrap { width: 80px; height: 80px; margin: 0 auto 8px; border-radius: 8px; overflow: hidden; position: relative; }
.card-img-wrap.locked { filter: brightness(0.4) saturate(0.3); }
.lock-overlay { position: absolute; inset: 0; display: flex; align-items: center; justify-content: center; font-size: 24px; background: rgba(0,0,0,0.3); }
.card-img-wrap.placeholder { display: flex; align-items: center; justify-content: center; background: rgba(201,169,110,0.1); border: 1px dashed rgba(201,169,110,0.3); }
.placeholder-emoji { font-size: 40px; }
.card-img { width: 100%; height: 100%; object-fit: cover; }
.card-icon { font-size: 44px; margin-bottom: 8px; }
.card-name { color: var(--gold); font-size: 15px; font-weight: 700; font-family: 'Noto Serif SC', serif; }
.card-desc { color: var(--sea-light); font-size: 11px; margin-top: 6px; line-height: 1.5; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden; }
.card-hint { color: rgba(255,255,255,0.3); font-size: 11px; margin-top: 6px; }
.detail-overlay { position: fixed; inset: 0; background: rgba(0,0,0,0.6); display: flex; align-items: center; justify-content: center; z-index: 100; padding: 24px; }
.detail-card { background: linear-gradient(135deg, #1a1a2e, #0a3d62); border-radius: 16px; padding: 24px; text-align: center; max-width: 340px; width: 100%; max-height: 85vh; overflow-y: auto; }
.detail-card.rarity-common { border: 2px solid #8a8a9a; }
.detail-card.rarity-rare { border: 2px solid #1e90ff; box-shadow: 0 0 30px rgba(30,144,255,0.3); }
.detail-card.rarity-legend { border: 2px solid #c9a96e; box-shadow: 0 0 30px rgba(201,169,110,0.4); }
.detail-img-wrap { width: 200px; height: 200px; margin: 0 auto 12px; border-radius: 12px; overflow: hidden; border: 2px solid rgba(201,169,110,0.3); }
.detail-img-wrap.placeholder { display: flex; align-items: center; justify-content: center; background: rgba(201,169,110,0.1); }
.placeholder-emoji-lg { font-size: 100px; }
.detail-img { width: 100%; height: 100%; object-fit: cover; }
.detail-icon { font-size: 64px; margin-bottom: 12px; }
.detail-card h3 { color: var(--gold); font-size: 22px; font-family: 'Noto Serif SC', serif; margin-bottom: 8px; }
.detail-rarity { display: inline-block; padding: 2px 12px; border-radius: 10px; font-size: 12px; margin-bottom: 12px; }
.rarity-common .detail-rarity { background: rgba(138,138,154,0.3); color: #aaa; }
.rarity-rare .detail-rarity { background: rgba(30,144,255,0.2); color: #1e90ff; }
.rarity-legend .detail-rarity { background: rgba(201,169,110,0.2); color: #c9a96e; }
.detail-desc { color: rgba(255,255,255,0.85); font-size: 14px; line-height: 1.8; margin-bottom: 12px; }
.detail-how { color: var(--sea-light); font-size: 12px; margin-bottom: 16px; }
.detail-actions { display: flex; gap: 10px; justify-content: center; }
.gen-btn { padding: 8px 20px; border: 1px solid var(--gold); border-radius: 20px; background: rgba(201,169,110,0.15); color: var(--gold); cursor: pointer; font-size: 13px; }
.gen-btn:active { transform: scale(0.97); background: rgba(201,169,110,0.3); }
.gen-loading { color: var(--gold); font-size: 13px; padding: 8px; animation: pulse 1s infinite; }
@keyframes pulse { 0%,100% { opacity: 1; } 50% { opacity: 0.5; } }
.close-btn { padding: 8px 24px; border: 1px solid rgba(255,255,255,0.3); border-radius: 20px; background: transparent; color: rgba(255,255,255,0.6); cursor: pointer; font-size: 13px; }
.detail-img-wrap.locked { filter: brightness(0.5) saturate(0.3); position: relative; }
.detail-lock-overlay { position: absolute; inset: 0; display: flex; align-items: center; justify-content: center; font-size: 48px; background: rgba(0,0,0,0.3); }
.detail-card.locked h3 { color: rgba(255,255,255,0.5); }
.detail-card.locked .detail-desc { color: rgba(255,255,255,0.6); font-style: italic; }
.detail-card.locked .detail-how { color: var(--gold); font-weight: 700; }
</style>
