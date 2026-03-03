<template>
  <div class="exchange-page">
    <div class="top-bar">
      <button class="back-btn" @click="$router.push('/')">← 返回</button>
      <div class="page-title">🎁 积分兑换</div>
      <div class="points-show">💰 {{ gameStore.points }}</div>
    </div>

    <div class="tabs">
      <button :class="['tab-btn', tab === 'products' ? 'active' : '']" @click="tab = 'products'">兑换商品</button>
      <button :class="['tab-btn', tab === 'history' ? 'active' : '']" @click="tab = 'history'; loadHistory()">兑换记录</button>
      <button :class="['tab-btn', tab === 'log' ? 'active' : '']" @click="tab = 'log'; loadPointsLog()">积分明细</button>
    </div>

    <!-- 兑换商品 -->
    <div v-if="tab === 'products'" class="section">
      <div v-for="p in products" :key="p.id" class="product-card" @click="confirmRedeem(p)">
        <div class="product-icon">{{ p.icon }}</div>
        <div class="product-info">
          <div class="product-name">{{ p.name }}</div>
          <div class="product-desc">{{ p.desc }}</div>
          <div class="product-cost">💰 {{ p.cost }} 积分</div>
        </div>
        <div class="product-arrow">▶</div>
      </div>
    </div>

    <!-- 兑换记录 -->
    <div v-if="tab === 'history'" class="section">
      <div v-if="!history.length" class="empty-text">暂无兑换记录</div>
      <div v-for="r in history" :key="r.code" class="history-card">
        <div class="history-info">
          <div class="history-name">{{ r.product_name }}</div>
          <div class="history-code">兑换码：{{ r.code }}</div>
          <div class="history-time">{{ r.created_at }}</div>
        </div>
        <div :class="['history-status', r.status]">
          {{ r.status === 'used' ? '已核销' : '未使用' }}
        </div>
      </div>
    </div>

    <!-- 积分明细 -->
    <div v-if="tab === 'log'" class="section">
      <div v-if="!pointsLog.length" class="empty-text">暂无积分记录</div>
      <div v-for="l in pointsLog" :key="l.created_at" class="log-item">
        <div class="log-info">
          <span class="log-reason">{{ reasonLabel(l.reason) }}</span>
          <span class="log-detail" v-if="l.detail">{{ l.detail }}</span>
        </div>
        <div :class="['log-amount', l.amount > 0 ? 'plus' : 'minus']">
          {{ l.amount > 0 ? '+' : '' }}{{ l.amount }}
        </div>
      </div>
    </div>

    <!-- 兑换确认弹窗 -->
    <transition name="fade">
      <div v-if="redeemItem" class="modal-overlay" @click.self="redeemItem = null">
        <div class="modal-card">
          <div class="modal-icon">{{ redeemItem.icon }}</div>
          <h3>确认兑换</h3>
          <p class="modal-name">{{ redeemItem.name }}</p>
          <p class="modal-cost">花费 💰 {{ redeemItem.cost }} 积分</p>
          <p class="modal-note">兑换后将获得 8 位兑换码，到象山实地商家出示核销</p>
          <p v-if="redeemError" class="modal-error">{{ redeemError }}</p>
          <div class="modal-btns">
            <button class="btn-cancel" @click="redeemItem = null">取消</button>
            <button class="btn-confirm" @click="doRedeem" :disabled="redeeming">
              {{ redeeming ? '兑换中...' : '确认兑换' }}
            </button>
          </div>
        </div>
      </div>
    </transition>

    <!-- 兑换成功 -->
    <transition name="fade">
      <div v-if="redeemCode" class="modal-overlay" @click.self="redeemCode = ''">
        <div class="modal-card success">
          <div class="modal-icon">🎉</div>
          <h3>兑换成功！</h3>
          <p class="code-display">{{ redeemCode }}</p>
          <p class="code-hint">请截图保存兑换码，到象山实地商家出示核销</p>
          <button class="btn-confirm" @click="redeemCode = ''">知道了</button>
        </div>
      </div>
    </transition>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { api } from '../api'
import { useGameStore } from '../stores/game'

const gameStore = useGameStore()
const tab = ref('products')
const products = ref([])
const history = ref([])
const pointsLog = ref([])
const redeemItem = ref(null)
const redeeming = ref(false)
const redeemError = ref('')
const redeemCode = ref('')

onMounted(async () => {
  const res = await api.getExchangeProducts()
  products.value = res.products || []
  gameStore.loadPoints()
})

async function loadHistory() {
  const res = await api.getExchangeHistory()
  history.value = res.records || []
}

async function loadPointsLog() {
  const res = await api.getPoints()
  pointsLog.value = res.logs || []
  gameStore.points = res.points || 0
}

function confirmRedeem(p) {
  redeemItem.value = p; redeemError.value = ''
}

async function doRedeem() {
  if (redeeming.value) return
  redeeming.value = true; redeemError.value = ''
  const res = await api.redeem(redeemItem.value.id)
  redeeming.value = false
  if (res.error) { redeemError.value = res.error; return }
  if (res.points != null) gameStore.points = res.points
  redeemCode.value = res.code
  redeemItem.value = null
}

function reasonLabel(r) {
  const map = { minigame: '小游戏', npc_chat: 'NPC对话', collect: '收集图鉴', checkin: '每日签到', share: '分享游戏', shop_purchase: '商店购买', exchange: '积分兑换', chapter: '章节通关' }
  return map[r] || r
}
</script>

<style scoped>
.exchange-page { min-height: 100vh; background: linear-gradient(180deg, #1a1a2e, #0a3d62 50%, var(--bg) 100%); padding-bottom: 40px; }
.top-bar { display: flex; align-items: center; justify-content: space-between; padding: 16px; }
.back-btn { background: none; border: none; color: var(--gold); font-size: 16px; cursor: pointer; }
.page-title { color: #fff; font-family: 'Noto Serif SC', serif; font-size: 20px; }
.points-show { color: var(--gold); font-size: 14px; font-weight: 700; }
.tabs { display: flex; gap: 8px; padding: 0 16px; margin-bottom: 16px; }
.tab-btn { flex: 1; padding: 8px; border: 1px solid rgba(201,169,110,0.3); border-radius: 20px; background: rgba(255,255,255,0.05); color: rgba(255,255,255,0.6); font-size: 13px; cursor: pointer; }
.tab-btn.active { background: rgba(201,169,110,0.2); border-color: var(--gold); color: var(--gold); }
.section { padding: 0 16px; }
.empty-text { text-align: center; color: rgba(255,255,255,0.4); padding: 40px; font-size: 14px; }
.product-card { display: flex; align-items: center; gap: 12px; padding: 16px; background: rgba(255,255,255,0.08); border: 1px solid rgba(201,169,110,0.2); border-radius: 12px; margin-bottom: 10px; cursor: pointer; }
.product-card:active { transform: scale(0.98); }
.product-icon { font-size: 36px; }
.product-info { flex: 1; }
.product-name { color: #fff; font-size: 15px; font-weight: 700; }
.product-desc { color: var(--sea-light); font-size: 12px; margin-top: 2px; }
.product-cost { color: var(--gold); font-size: 14px; font-weight: 700; margin-top: 4px; }
.product-arrow { color: var(--gold); font-size: 16px; }
.history-card { display: flex; align-items: center; justify-content: space-between; padding: 14px 16px; background: rgba(255,255,255,0.08); border: 1px solid rgba(201,169,110,0.15); border-radius: 12px; margin-bottom: 8px; }
.history-name { color: #fff; font-size: 14px; font-weight: 700; }
.history-code { color: var(--gold); font-size: 16px; font-family: monospace; margin-top: 4px; letter-spacing: 2px; }
.history-time { color: var(--sea-light); font-size: 11px; margin-top: 4px; }
.history-status { padding: 4px 12px; border-radius: 12px; font-size: 12px; }
.history-status.unused { background: rgba(201,169,110,0.2); color: var(--gold); }
.history-status.used { background: rgba(138,138,154,0.2); color: #8a8a9a; }
.log-item { display: flex; align-items: center; justify-content: space-between; padding: 10px 0; border-bottom: 1px solid rgba(255,255,255,0.05); }
.log-reason { color: rgba(255,255,255,0.8); font-size: 13px; }
.log-detail { color: var(--sea-light); font-size: 11px; display: block; margin-top: 2px; }
.log-amount { font-size: 16px; font-weight: 700; }
.log-amount.plus { color: var(--gold); }
.log-amount.minus { color: #e74c3c; }
.modal-overlay { position: fixed; inset: 0; background: rgba(0,0,0,0.6); display: flex; align-items: center; justify-content: center; z-index: 100; }
.modal-card { background: linear-gradient(135deg, #1a1a2e, #0a3d62); border: 2px solid var(--gold); border-radius: 16px; padding: 32px 24px; text-align: center; max-width: 320px; width: 90%; }
.modal-card.success { border-color: #2e8b57; }
.modal-icon { font-size: 48px; margin-bottom: 12px; }
.modal-card h3 { color: var(--gold); font-size: 20px; font-family: 'Noto Serif SC', serif; margin-bottom: 8px; }
.modal-name { color: #fff; font-size: 16px; }
.modal-cost { color: var(--gold); font-size: 18px; font-weight: 700; margin: 8px 0; }
.modal-note { color: var(--sea-light); font-size: 12px; margin-bottom: 12px; line-height: 1.6; }
.modal-error { color: #e74c3c; font-size: 13px; margin-bottom: 8px; }
.modal-btns { display: flex; gap: 12px; }
.btn-cancel { flex: 1; padding: 10px; border: 1px solid rgba(255,255,255,0.3); border-radius: 20px; background: transparent; color: rgba(255,255,255,0.6); cursor: pointer; }
.btn-confirm { flex: 1; padding: 10px; border: none; border-radius: 20px; background: linear-gradient(135deg, var(--gold), #a8854a); color: #fff; cursor: pointer; font-weight: 700; }
.btn-confirm:disabled { opacity: 0.5; }
.code-display { font-size: 28px; font-family: monospace; color: var(--gold); letter-spacing: 4px; margin: 16px 0; padding: 12px; background: rgba(201,169,110,0.1); border-radius: 8px; }
.code-hint { color: var(--sea-light); font-size: 12px; margin-bottom: 16px; line-height: 1.6; }
</style>
