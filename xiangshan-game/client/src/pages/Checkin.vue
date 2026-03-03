<template>
  <div class="checkin-page">
    <div class="top-bar">
      <button class="back-btn" @click="$router.push('/')">← 返回</button>
      <div class="page-title">📅 每日签到</div>
      <div class="points-show">💰 {{ gameStore.points }}</div>
    </div>

    <div class="checkin-card">
      <div class="streak-info">
        <div class="streak-num">{{ currentStreak }}</div>
        <div class="streak-label">连续签到</div>
      </div>

      <div class="week-grid">
        <div v-for="d in 7" :key="d" :class="['day-cell', getDayClass(d)]">
          <div class="day-num">第{{ d }}天</div>
          <div class="day-reward">+{{ getReward(d) }}</div>
          <div class="day-icon">{{ getDayIcon(d) }}</div>
        </div>
      </div>

      <button v-if="!checkedInToday" class="btn-checkin" @click="doCheckin" :disabled="checking">
        {{ checking ? '签到中...' : '✨ 签到领奖' }}
      </button>
      <div v-else class="checked-text">✅ 今日已签到</div>
    </div>

    <div class="calendar-section">
      <h3>签到日历</h3>
      <div class="calendar-grid">
        <div v-for="day in calendarDays" :key="day.date"
          :class="['cal-day', day.checked ? 'checked' : '', day.today ? 'today' : '']">
          <span class="cal-date">{{ day.day }}</span>
          <span v-if="day.checked" class="cal-mark">✓</span>
        </div>
      </div>
    </div>

    <!-- 签到成功动画 -->
    <transition name="fade">
      <div v-if="checkinResult" class="checkin-toast">
        <div class="toast-card">
          <div class="toast-icon">🎉</div>
          <p>签到成功！</p>
          <p class="toast-streak">连续 {{ checkinResult.streak }} 天</p>
          <p class="toast-reward">+{{ checkinResult.reward }} 积分</p>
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
const checkedInToday = ref(false)
const currentStreak = ref(0)
const recentCheckins = ref([])
const checking = ref(false)
const checkinResult = ref(null)

const REWARDS = { 1: 10, 2: 10, 3: 30, 4: 10, 5: 10, 6: 10, 7: 100 }

onMounted(async () => {
  const res = await api.getCheckinStatus()
  checkedInToday.value = res.checkedInToday
  currentStreak.value = res.currentStreak || 0
  recentCheckins.value = res.recentCheckins || []
  gameStore.loadPoints()
})

function getReward(d) { return REWARDS[d] || 10 }

function getDayClass(d) {
  const streakDay = currentStreak.value % 7 || (checkedInToday.value ? 7 : 0)
  if (d <= streakDay) return 'done'
  if (d === streakDay + 1 && !checkedInToday.value) return 'current'
  return ''
}

function getDayIcon(d) {
  const streakDay = currentStreak.value % 7 || (checkedInToday.value ? 7 : 0)
  if (d <= streakDay) return '✅'
  if (d === 3) return '🎁'
  if (d === 7) return '🏆'
  return '⭕'
}

async function doCheckin() {
  if (checking.value) return
  checking.value = true
  const res = await api.doCheckin()
  checking.value = false
  if (res.success) {
    checkedInToday.value = true
    currentStreak.value = res.streak
    if (res.points != null) gameStore.points = res.points
    checkinResult.value = { streak: res.streak, reward: res.reward }
    setTimeout(() => { checkinResult.value = null }, 3000)
    // Reload status
    const s = await api.getCheckinStatus()
    recentCheckins.value = s.recentCheckins || []
  }
}

const calendarDays = computed(() => {
  const now = new Date()
  const year = now.getFullYear()
  const month = now.getMonth()
  const daysInMonth = new Date(year, month + 1, 0).getDate()
  const today = now.getDate()
  const checkedDates = new Set(recentCheckins.value.map(c => c.checkin_date))
  const days = []
  for (let d = 1; d <= daysInMonth; d++) {
    const dateStr = `${year}-${String(month + 1).padStart(2, '0')}-${String(d).padStart(2, '0')}`
    days.push({ day: d, date: dateStr, checked: checkedDates.has(dateStr), today: d === today })
  }
  return days
})
</script>

<style scoped>
.checkin-page { min-height: 100vh; background: linear-gradient(180deg, #1a1a2e, #0a3d62 50%, var(--bg) 100%); padding-bottom: 40px; }
.top-bar { display: flex; align-items: center; justify-content: space-between; padding: 16px; }
.back-btn { background: none; border: none; color: var(--gold); font-size: 16px; cursor: pointer; }
.page-title { color: #fff; font-family: 'Noto Serif SC', serif; font-size: 20px; }
.points-show { color: var(--gold); font-size: 14px; font-weight: 700; }
.checkin-card { margin: 0 16px; padding: 24px; background: rgba(244,228,193,0.1); border: 1px solid rgba(201,169,110,0.3); border-radius: 16px; text-align: center; }
.streak-info { margin-bottom: 20px; }
.streak-num { font-size: 48px; color: var(--gold); font-weight: 700; font-family: 'Noto Serif SC', serif; }
.streak-label { color: var(--sea-light); font-size: 14px; }
.week-grid { display: grid; grid-template-columns: repeat(7, 1fr); gap: 6px; margin-bottom: 20px; }
.day-cell { padding: 8px 2px; border-radius: 8px; background: rgba(255,255,255,0.05); border: 1px solid rgba(255,255,255,0.1); text-align: center; }
.day-cell.done { background: rgba(201,169,110,0.15); border-color: var(--gold); }
.day-cell.current { background: rgba(30,144,255,0.15); border-color: #1e90ff; }
.day-num { color: rgba(255,255,255,0.6); font-size: 10px; }
.day-reward { color: var(--gold); font-size: 10px; font-weight: 700; }
.day-icon { font-size: 16px; margin-top: 2px; }
.btn-checkin { width: 100%; padding: 14px; border: none; border-radius: 24px; background: linear-gradient(135deg, var(--gold), #a8854a); color: #fff; font-size: 18px; cursor: pointer; font-family: 'Noto Serif SC', serif; letter-spacing: 4px; }
.btn-checkin:active { transform: scale(0.97); }
.btn-checkin:disabled { opacity: 0.5; }
.checked-text { color: var(--gold); font-size: 16px; padding: 14px; }
.calendar-section { margin: 24px 16px 0; }
.calendar-section h3 { color: var(--gold); font-family: 'Noto Serif SC', serif; font-size: 16px; margin-bottom: 12px; }
.calendar-grid { display: grid; grid-template-columns: repeat(7, 1fr); gap: 4px; }
.cal-day { aspect-ratio: 1; display: flex; flex-direction: column; align-items: center; justify-content: center; border-radius: 6px; background: rgba(255,255,255,0.05); border: 1px solid rgba(255,255,255,0.08); }
.cal-day.today { border-color: #1e90ff; background: rgba(30,144,255,0.1); }
.cal-day.checked { background: rgba(201,169,110,0.15); border-color: rgba(201,169,110,0.3); }
.cal-date { color: rgba(255,255,255,0.6); font-size: 12px; }
.cal-mark { color: var(--gold); font-size: 10px; }
.checkin-toast { position: fixed; inset: 0; display: flex; align-items: center; justify-content: center; z-index: 200; pointer-events: none; }
.toast-card { background: linear-gradient(135deg, #1a1a2e, #0a3d62); border: 2px solid var(--gold); border-radius: 16px; padding: 32px; text-align: center; animation: popIn 0.4s ease-out; box-shadow: 0 8px 40px rgba(0,0,0,0.5); }
.toast-icon { font-size: 48px; }
.toast-card p { color: #fff; font-size: 16px; margin-top: 8px; }
.toast-streak { color: var(--sea-light) !important; }
.toast-reward { color: var(--gold) !important; font-size: 24px !important; font-weight: 700; }
@keyframes popIn { 0% { transform: scale(0.5); opacity: 0; } 100% { transform: scale(1); opacity: 1; } }
</style>
