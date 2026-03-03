<template>
  <div class="shop-page">
    <div class="top-bar">
      <button class="back-btn" @click="$router.push('/')">← 返回</button>
      <div class="page-title">🏪 商店</div>
      <div class="points-show">💰 {{ gameStore.points }}</div>
    </div>

    <div class="shop-tabs">
      <button v-for="s in shops" :key="s.id"
        :class="['tab-btn', activeShop === s.id ? 'active' : '']"
        @click="activeShop = s.id">
        {{ s.icon }} {{ s.name.replace(/的.*/, '') }}
      </button>
    </div>

    <div v-if="currentShop" class="shop-content">
      <div class="shop-header">
        <span class="shop-icon">{{ currentShop.icon }}</span>
        <div>
          <h3>{{ currentShop.name }}</h3>
          <p>{{ currentShop.desc }}</p>
        </div>
      </div>

      <div class="items-grid">
        <div v-for="item in currentShop.items" :key="item.id" class="item-card" @click="confirmBuy(item)">
          <div class="item-icon">{{ item.icon }}</div>
          <div class="item-info">
            <div class="item-name">{{ item.name }}</div>
            <div class="item-desc">{{ item.desc }}</div>
            <div class="item-price">💰 {{ item.price }}</div>
          </div>
        </div>
      </div>
    </div>

    <!-- 购买确认弹窗 -->
    <transition name="fade">
      <div v-if="buyingItem" class="modal-overlay" @click.self="buyingItem = null">
        <div class="modal-card">
          <div class="modal-icon">{{ buyingItem.icon }}</div>
          <h3>确认购买</h3>
          <p class="modal-name">{{ buyingItem.name }}</p>
          <p class="modal-price">花费 💰 {{ buyingItem.price }} 积分</p>
          <p v-if="buyError" class="modal-error">{{ buyError }}</p>
          <div class="modal-btns">
            <button class="btn-cancel" @click="buyingItem = null">取消</button>
            <button class="btn-confirm" @click="doBuy" :disabled="buying">
              {{ buying ? '购买中...' : '确认' }}
            </button>
          </div>
        </div>
      </div>
    </transition>

    <!-- 购买成功 -->
    <transition name="fade">
      <div v-if="buySuccess" class="success-overlay">
        <div class="success-card">
          <div class="success-icon">🎉</div>
          <p>购买成功！</p>
          <p class="success-name">{{ buySuccess }}</p>
        </div>
      </div>
    </transition>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { api } from '../api'
import { useGameStore } from '../stores/game'

const gameStore = useGameStore()
const shops = ref([])
const activeShop = ref('')
const buyingItem = ref(null)
const buying = ref(false)
const buyError = ref('')
const buySuccess = ref('')

onMounted(async () => {
  const res = await api.getShops()
  shops.value = res.shops || []
  if (shops.value.length) activeShop.value = shops.value[0].id
})

const currentShop = computed(() => shops.value.find(s => s.id === activeShop.value))

function confirmBuy(item) {
  buyingItem.value = item
  buyError.value = ''
}

async function doBuy() {
  if (buying.value) return
  buying.value = true; buyError.value = ''
  const res = await api.buyItem(activeShop.value, buyingItem.value.id)
  buying.value = false
  if (res.error) { buyError.value = res.error; return }
  if (res.points != null) gameStore.points = res.points
  const name = buyingItem.value.name
  buyingItem.value = null
  buySuccess.value = name
  setTimeout(() => { buySuccess.value = '' }, 2000)
}
</script>

<style scoped>
.shop-page { min-height: 100vh; background: linear-gradient(180deg, #1a1a2e, #0a3d62 50%, var(--bg) 100%); padding-bottom: 40px; }
.top-bar { display: flex; align-items: center; justify-content: space-between; padding: 16px; }
.back-btn { background: none; border: none; color: var(--gold); font-size: 16px; cursor: pointer; }
.page-title { color: #fff; font-family: 'Noto Serif SC', serif; font-size: 20px; }
.points-show { color: var(--gold); font-size: 14px; font-weight: 700; }
.shop-tabs { display: flex; gap: 8px; padding: 0 16px; margin-bottom: 16px; overflow-x: auto; }
.tab-btn { padding: 8px 14px; border: 1px solid rgba(201,169,110,0.3); border-radius: 20px; background: rgba(255,255,255,0.05); color: rgba(255,255,255,0.6); font-size: 12px; cursor: pointer; white-space: nowrap; }
.tab-btn.active { background: rgba(201,169,110,0.2); border-color: var(--gold); color: var(--gold); }
.shop-content { padding: 0 16px; }
.shop-header { display: flex; align-items: center; gap: 12px; margin-bottom: 20px; padding: 16px; background: rgba(244,228,193,0.1); border: 1px solid rgba(201,169,110,0.2); border-radius: 12px; }
.shop-icon { font-size: 40px; }
.shop-header h3 { color: var(--gold); font-size: 16px; font-family: 'Noto Serif SC', serif; }
.shop-header p { color: var(--sea-light); font-size: 12px; margin-top: 4px; }
.items-grid { display: flex; flex-direction: column; gap: 10px; }
.item-card { display: flex; align-items: center; gap: 12px; padding: 14px 16px; background: rgba(255,255,255,0.08); border: 1px solid rgba(201,169,110,0.2); border-radius: 12px; cursor: pointer; transition: transform 0.2s; }
.item-card:active { transform: scale(0.97); }
.item-icon { font-size: 36px; }
.item-info { flex: 1; }
.item-name { color: #fff; font-size: 15px; font-weight: 700; }
.item-desc { color: var(--sea-light); font-size: 12px; margin-top: 2px; }
.item-price { color: var(--gold); font-size: 14px; font-weight: 700; margin-top: 4px; }
.modal-overlay { position: fixed; inset: 0; background: rgba(0,0,0,0.6); display: flex; align-items: center; justify-content: center; z-index: 100; }
.modal-card { background: linear-gradient(135deg, #1a1a2e, #0a3d62); border: 2px solid var(--gold); border-radius: 16px; padding: 32px 24px; text-align: center; max-width: 300px; width: 90%; }
.modal-icon { font-size: 48px; margin-bottom: 12px; }
.modal-card h3 { color: var(--gold); font-size: 20px; font-family: 'Noto Serif SC', serif; margin-bottom: 8px; }
.modal-name { color: #fff; font-size: 16px; margin-bottom: 4px; }
.modal-price { color: var(--gold); font-size: 18px; font-weight: 700; margin-bottom: 16px; }
.modal-error { color: #e74c3c; font-size: 13px; margin-bottom: 8px; }
.modal-btns { display: flex; gap: 12px; }
.btn-cancel { flex: 1; padding: 10px; border: 1px solid rgba(255,255,255,0.3); border-radius: 20px; background: transparent; color: rgba(255,255,255,0.6); cursor: pointer; font-size: 14px; }
.btn-confirm { flex: 1; padding: 10px; border: none; border-radius: 20px; background: linear-gradient(135deg, var(--gold), #a8854a); color: #fff; cursor: pointer; font-size: 14px; font-weight: 700; }
.btn-confirm:disabled { opacity: 0.5; }
.success-overlay { position: fixed; inset: 0; display: flex; align-items: center; justify-content: center; z-index: 200; pointer-events: none; }
.success-card { background: linear-gradient(135deg, var(--gold), #a8854a); padding: 24px 40px; border-radius: 16px; text-align: center; animation: popIn 0.4s ease-out; }
.success-icon { font-size: 48px; }
.success-card p { color: #fff; font-size: 16px; }
.success-name { font-size: 20px !important; font-weight: 700; }
@keyframes popIn { 0% { transform: scale(0.5); opacity: 0; } 100% { transform: scale(1); opacity: 1; } }
</style>
