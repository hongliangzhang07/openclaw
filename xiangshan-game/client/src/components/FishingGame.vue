<template>
  <div class="fishing-game">
    <!-- 难度选择 -->
    <div class="difficulty-select" v-if="!started">
      <p class="game-intro">在东海垂钓！等待鱼儿上钩，在最佳时机收杆！<br>手速和耐心缺一不可！</p>
      <div class="diff-cards">
        <div v-for="d in difficulties" :key="d.key" class="diff-card" @click="startGame(d.key)">
          <div class="diff-icon">{{ d.icon }}</div>
          <div class="diff-name">{{ d.name }}</div>
          <div class="diff-desc">{{ d.desc }}</div>
        </div>
      </div>
    </div>

    <!-- 游戏主体 -->
    <div v-else class="game-main">
      <!-- 状态栏 -->
      <div class="status-bar">
        <div class="stat"><span class="stat-icon">⏱️</span>{{ timeLeft }}s</div>
        <div class="stat"><span class="stat-icon">🐟</span>{{ caught.length }}条</div>
        <div class="stat"><span class="stat-icon">⭐</span>{{ score }}分</div>
      </div>
      <div class="time-bar"><div class="time-fill" :style="{width: timeLeft/totalTime*100+'%'}"></div></div>

      <!-- 海面场景 -->
      <div class="ocean" :class="{shaking: screenShake}">
        <div class="sky">
          <div class="cloud c1">☁️</div>
          <div class="cloud c2">⛅</div>
          <div class="moon">🌙</div>
        </div>

        <!-- 水面 -->
        <div class="water-surface">
          <svg class="wave-svg" viewBox="0 0 1200 60" preserveAspectRatio="none">
            <path class="wave-path w1" d="M0,30 C200,10 400,50 600,30 C800,10 1000,50 1200,30 L1200,60 L0,60 Z"/>
            <path class="wave-path w2" d="M0,35 C150,15 350,55 550,35 C750,15 950,55 1200,35 L1200,60 L0,60 Z"/>
          </svg>
        </div>

        <!-- 浮漂区域 -->
        <div class="float-area">
          <div class="float-bob" :class="floatClass">
            <div class="float-body">🔴</div>
            <div v-if="state==='waiting'" class="ripple-ring"></div>
            <div v-if="state==='hooked'" class="big-splash">
              <span v-for="i in 8" :key="i" class="splash-drop" :style="{
                '--angle': (i*45)+'deg',
                '--dist': (20+Math.random()*25)+'px',
                animationDelay: (i*0.04)+'s'
              }">💧</span>
            </div>
            <!-- 咬钩感叹号 -->
            <transition name="pop">
              <div v-if="state==='hooked'" class="hook-alert">
                <span class="alert-icon">‼️</span>
                <span class="alert-text">上钩了!</span>
              </div>
            </transition>
          </div>
          <!-- 钓线 -->
          <svg v-if="state!=='idle'" class="fishing-line" :class="{taut: state==='reeling', hooked: state==='hooked'}">
            <line x1="50%" y1="0" x2="50%" y2="100%" stroke="rgba(255,255,255,0.5)" stroke-width="1.5" stroke-dasharray="4,3"/>
          </svg>
        </div>

        <!-- 水下 -->
        <div class="underwater">
          <!-- 光线 -->
          <div class="light-rays">
            <div v-for="i in 5" :key="i" class="ray" :style="{left:(10+i*18)+'%', '--delay':(i*0.8)+'s', '--dur':(4+i)+'s'}"></div>
          </div>
          <div class="bubbles">
            <span v-for="i in 15" :key="i" class="bub" :style="{left:5+i*6+'%', '--dur':(2+Math.random()*4)+'s', '--delay':(Math.random()*3)+'s', '--size':(3+Math.random()*6)+'px'}"></span>
          </div>
          <div class="seabed">
            <span v-for="i in 7" :key="i" class="weed" :style="{left:3+i*14+'%', '--delay':(i*0.3)+'s'}">🌿</span>
            <span v-for="i in 4" :key="'c'+i" class="coral" :style="{left:(8+i*22)+'%'}">🪸</span>
          </div>
          <!-- 鱼群 -->
          <div v-for="fish in swimFish" :key="fish.uid" class="swim-fish"
            :class="['r-'+fish.rarity, 'dir-'+fish.dir, {hooked: state==='reeling' && fish.uid===targetFish?.uid}]"
            :style="{
              top: fish.y+'%',
              '--startX': fish.startX+'px',
              '--endX': fish.endX+'px',
              '--speed': fish.speed+'s',
              '--delay': fish.delay+'s',
              '--wobble': fish.wobble+'px',
              fontSize: fish.size+'px'
            }">
            <span class="fish-body">{{ fish.icon }}</span>
            <span v-if="fish.rarity==='legend'" class="fish-sparkle">✨</span>
          </div>
        </div>
      </div>

      <!-- 操作区 -->
      <div class="controls">
        <!-- 抛竿 -->
        <button v-if="state==='idle' && !ended" class="action-btn cast" @click="cast">
          🎣 抛竿
        </button>

        <!-- 等待 -->
        <div v-if="state==='waiting'" class="wait-hint">
          <p :class="{nibble: nibbling}">{{ nibbling ? '🐟 有动静...' : '等待鱼儿上钩...' }}</p>
        </div>

        <!-- 咬钩 - 收杆 -->
        <div v-if="state==='hooked'" class="hook-action">
          <button class="action-btn reel-now" @click="reelIn">
            ⚡ 快收杆！
          </button>
          <div class="hook-timer">
            <div class="hook-timer-fill" :style="{width: hookCountdown+'%'}"></div>
          </div>
        </div>

        <!-- 拉杆博弈 -->
        <div v-if="state==='reeling'" class="reel-game">
          <!-- 目标鱼 -->
          <div class="target-info">
            <span class="ti-icon" :class="{fighting: fishFighting}">{{ targetFish?.icon }}</span>
            <span class="ti-name">{{ targetFish?.name }}</span>
            <span class="ti-badge" :class="'r-'+targetFish?.rarity">{{ {common:'普通',rare:'稀有',legend:'传说'}[targetFish?.rarity] }}</span>
            <span class="ti-weight">{{ targetFish?.weight }}kg</span>
          </div>

          <!-- 张力仪表 -->
          <div class="meter tension-meter">
            <div class="meter-label">🧵 张力</div>
            <div class="meter-track">
              <div class="meter-fill tension-fill" :class="tensionClass" :style="{width: tension+'%'}"></div>
              <div class="meter-marks">
                <span class="mark" style="left:60%"></span>
                <span class="mark danger" style="left:85%"></span>
              </div>
            </div>
            <div class="meter-val" :class="tensionClass">{{ Math.round(tension) }}</div>
          </div>

          <!-- 收线进度 -->
          <div class="meter progress-meter">
            <div class="meter-label">📏 进度</div>
            <div class="meter-track">
              <div class="meter-fill progress-fill" :style="{width: reelProgress+'%'}"></div>
              <div class="progress-icon" :style="{left: reelProgress+'%'}">
                <span :class="{flip: reelProgress > 50}">🐟</span>
              </div>
            </div>
            <div class="meter-val">{{ Math.round(reelProgress) }}%</div>
          </div>

          <!-- 鱼的状态 -->
          <div class="fish-status">
            <div class="struggle-arrows">
              <span class="arrow left" :class="{active: struggleDir==='left'}">◀◀</span>
              <span class="fish-state-text">{{ fishStateText }}</span>
              <span class="arrow right" :class="{active: struggleDir==='right'}">▶▶</span>
            </div>
            <div class="fish-energy-bar">
              <div class="fish-energy-fill" :style="{width: fishEnergy+'%'}"></div>
            </div>
            <span class="energy-label">鱼体力 {{ Math.round(fishEnergy) }}%</span>
          </div>

          <!-- 操作按钮 -->
          <div class="reel-controls">
            <button class="ctrl-btn pull" :class="{pressing: pulling}"
              @mousedown="startPull" @mouseup="stopPull" @mouseleave="stopPull"
              @touchstart.prevent="startPull" @touchend.prevent="stopPull">
              <span class="ctrl-icon">{{ pulling ? '💪' : '🎣' }}</span>
              <span>{{ pulling ? '收线中...' : '按住收线' }}</span>
            </button>
            <button class="ctrl-btn slack" @click="slackLine">
              <span class="ctrl-icon">🌊</span>
              <span>放松</span>
            </button>
          </div>
        </div>

        <!-- 钓到了 -->
        <transition name="catch-pop">
          <div v-if="state==='caught'" class="catch-panel" :class="'r-'+lastCatch?.rarity">
            <div class="catch-particles">
              <span v-for="i in 12" :key="i" class="particle" :style="{
                '--angle': (i*30)+'deg', '--dist': (40+Math.random()*40)+'px',
                '--color': ['#ffd700','#ff6b6b','#4ecdc4','#45b7d1','#96ceb4','#ffeaa7'][i%6]
              }">✦</span>
            </div>
            <div class="catch-fish-big">{{ lastCatch?.icon }}</div>
            <div class="catch-name">{{ lastCatch?.name }}</div>
            <div class="catch-badge" :class="'r-'+lastCatch?.rarity">{{ {common:'普通',rare:'稀有',legend:'传说'}[lastCatch?.rarity] }}</div>
            <div class="catch-detail">{{ lastCatch?.weight }}kg</div>
            <div class="catch-score">+{{ lastCatch?.points }} 分</div>
            <button v-if="!ended" class="action-btn cast" @click="cast">继续钓鱼</button>
          </div>
        </transition>

        <!-- 跑了 -->
        <transition name="fade">
          <div v-if="state==='escaped'" class="escape-panel">
            <div class="escape-anim">💨🐟</div>
            <p>{{ escapeReason }}</p>
            <button v-if="!ended" class="action-btn cast" @click="cast">再来</button>
          </div>
        </transition>
      </div>

      <!-- 鱼篓 -->
      <div v-if="caught.length" class="basket">
        <div class="basket-head">🧺 鱼篓 ({{ caught.length }}) — {{ totalWeight }}kg</div>
        <div class="basket-items">
          <span v-for="f in caught" :key="f.uid" class="basket-tag" :class="'r-'+f.rarity" :title="f.name+' '+f.weight+'kg'">{{ f.icon }}</span>
        </div>
      </div>

      <!-- 结算 -->
      <div v-if="ended" class="result-panel">
        <h3>🎣 收竿！</h3>
        <p>钓到 {{ caught.length }} 条鱼 · 总重 {{ totalWeight }}kg</p>
        <p>得分：{{ score }}</p>
        <p class="reward-text">获得 {{ earnedPoints }} 积分</p>
        <button class="btn-gold" @click="$emit('claim', earnedPoints)">领取奖励</button>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onUnmounted, defineEmits } from 'vue'
const emit = defineEmits(['claim'])

const difficulties = [
  { key: 'easy', icon: '🏖️', name: '近海浅滩', desc: '小鱼多，适合新手' },
  { key: 'medium', icon: '⛵', name: '深海礁石', desc: '稀有鱼出没' },
  { key: 'hard', icon: '🐉', name: '龙宫秘境', desc: '传说级鱼种' },
]

const fishPool = {
  easy: [
    { icon: '🐟', name: '小黄鱼', id: 'fi_daiyu', type: 'fish', rarity: 'common', points: 10, fight: 15, minW: 0.2, maxW: 1.5 },
    { icon: '🐟', name: '鲈鱼', id: 'fi_luyu', type: 'fish', rarity: 'common', points: 15, fight: 20, minW: 0.5, maxW: 3 },
    { icon: '🦐', name: '对虾', id: 'fi_duixa', type: 'fish', rarity: 'common', points: 10, fight: 10, minW: 0.05, maxW: 0.3 },
    { icon: '🦐', name: '皮皮虾', id: 'fi_pipixa', type: 'fish', rarity: 'common', points: 12, fight: 15, minW: 0.1, maxW: 0.4 },
    { icon: '🐙', name: '章鱼', id: 'fi_zhangyu', type: 'fish', rarity: 'common', points: 15, fight: 25, minW: 0.3, maxW: 2 },
    { icon: '🪼', name: '海蜇', id: 'fi_hailuobo', type: 'fish', rarity: 'common', points: 8, fight: 5, minW: 0.5, maxW: 3 },
    { icon: '🐠', name: '鲳鱼', id: 'fi_changyu', type: 'fish', rarity: 'rare', points: 30, fight: 35, minW: 0.3, maxW: 2 },
  ],
  medium: [
    { icon: '🐟', name: '鲈鱼', id: 'fi_luyu', type: 'fish', rarity: 'common', points: 15, fight: 25, minW: 1, maxW: 5 },
    { icon: '🐠', name: '石斑鱼', id: 'fi_shiban', type: 'fish', rarity: 'rare', points: 35, fight: 45, minW: 1, maxW: 8 },
    { icon: '🦀', name: '梭子蟹', id: 'fi_suozixie', type: 'fish', rarity: 'rare', points: 30, fight: 40, minW: 0.3, maxW: 1 },
    { icon: '🦑', name: '墨鱼', id: 'fi_moyu', type: 'fish', rarity: 'common', points: 20, fight: 30, minW: 0.5, maxW: 3 },
    { icon: '🐍', name: '海鳗', id: 'fi_haiman', type: 'fish', rarity: 'rare', points: 40, fight: 55, minW: 2, maxW: 10 },
    { icon: '🐠', name: '大黄鱼', id: 'fi_huangyu', type: 'fish', rarity: 'legend', points: 80, fight: 65, minW: 1, maxW: 5 },
    { icon: '🐟', name: '鮸鱼', id: 'fi_nianyu', type: 'fish', rarity: 'rare', points: 35, fight: 50, minW: 3, maxW: 15 },
  ],
  hard: [
    { icon: '🐠', name: '大黄鱼', id: 'fi_huangyu', type: 'fish', rarity: 'legend', points: 80, fight: 70, minW: 2, maxW: 8 },
    { icon: '🦞', name: '龙虾', id: 'fi_longxia', type: 'fish', rarity: 'legend', points: 100, fight: 80, minW: 1, maxW: 5 },
    { icon: '🐍', name: '海鳗', id: 'fi_haiman', type: 'fish', rarity: 'rare', points: 40, fight: 60, minW: 3, maxW: 12 },
    { icon: '🐠', name: '石斑鱼', id: 'fi_shiban', type: 'fish', rarity: 'rare', points: 35, fight: 50, minW: 2, maxW: 10 },
    { icon: '🐟', name: '鮸鱼', id: 'fi_nianyu', type: 'fish', rarity: 'rare', points: 35, fight: 55, minW: 5, maxW: 20 },
    { icon: '✨', name: '神仙鱼', id: 'fi_shenxianyu', type: 'fish', rarity: 'legend', points: 200, fight: 90, minW: 0.1, maxW: 1 },
  ]
}

const started = ref(false)
const ended = ref(false)
const state = ref('idle')
const diff = ref('easy')
const score = ref(0)
const earnedPoints = ref(0)
const timeLeft = ref(90)
const totalTime = ref(90)
const caught = ref([])
const lastCatch = ref(null)
const swimFish = ref([])
const targetFish = ref(null)
const nibbling = ref(false)
const tension = ref(0)
const reelProgress = ref(0)
const hookCountdown = ref(100)
const struggleDir = ref('none')
const fishEnergy = ref(100)
const fishFighting = ref(false)
const escapeReason = ref('')
const screenShake = ref(false)
const pulling = ref(false)
let fishUid = 0
let timers = []

const totalWeight = computed(() => caught.value.reduce((s, f) => s + f.weight, 0).toFixed(1))

const floatClass = computed(() => ({
  idle: state.value === 'idle',
  waiting: state.value === 'waiting',
  nibble: nibbling.value && state.value === 'waiting',
  hooked: state.value === 'hooked',
  reeling: state.value === 'reeling',
}))

const tensionClass = computed(() => {
  if (tension.value > 85) return 'danger'
  if (tension.value > 60) return 'warning'
  return 'safe'
})

const fishStateText = computed(() => {
  if (fishEnergy.value < 20) return '🥱 鱼快没力了！'
  if (fishFighting.value) return '💢 鱼在猛烈挣扎！'
  if (struggleDir.value === 'left') return '⬅️ 鱼往左冲！'
  if (struggleDir.value === 'right') return '➡️ 鱼往右冲！'
  return '🐟 鱼在游动...'
})

function addTimer(fn, ms) { const t = setInterval(fn, ms); timers.push(t); return t }
function addTimeout(fn, ms) { const t = setTimeout(fn, ms); timers.push(t); return t }
onUnmounted(() => timers.forEach(t => { clearInterval(t); clearTimeout(t) }))

function shake(dur = 300) {
  screenShake.value = true
  addTimeout(() => { screenShake.value = false }, dur)
}

function pickFish() {
  const pool = fishPool[diff.value]
  const weights = pool.map(f => f.rarity === 'legend' ? 1 : f.rarity === 'rare' ? 3 : 6)
  const total = weights.reduce((a, b) => a + b, 0)
  let r = Math.random() * total
  for (let i = 0; i < pool.length; i++) {
    r -= weights[i]
    if (r <= 0) {
      const f = pool[i]
      return { ...f, uid: fishUid++, weight: +(f.minW + Math.random() * (f.maxW - f.minW)).toFixed(1), size: 24 + Math.random() * 16 }
    }
  }
  const f = pool[0]
  return { ...f, uid: fishUid++, weight: +(f.minW + Math.random() * (f.maxW - f.minW)).toFixed(1), size: 28 }
}

function spawnSwimFish() {
  const pool = fishPool[diff.value]
  const containerW = 360 // 大致宽度
  swimFish.value = Array.from({ length: 8 + Math.floor(Math.random() * 5) }, () => {
    const f = pool[Math.floor(Math.random() * pool.length)]
    const goRight = Math.random() > 0.5
    const startX = goRight ? -(30 + Math.random() * 40) : containerW + 30 + Math.random() * 40
    const endX = goRight ? containerW + 30 + Math.random() * 40 : -(30 + Math.random() * 40)
    return {
      ...f, uid: fishUid++,
      y: 8 + Math.random() * 78,
      startX, endX,
      dir: goRight ? 'right' : 'left',
      speed: 5 + Math.random() * 8,
      delay: Math.random() * 6,
      wobble: 3 + Math.random() * 8,
      size: 22 + Math.random() * 18
    }
  })
}

function startGame(d) {
  diff.value = d; started.value = true; ended.value = false
  state.value = 'idle'; score.value = 0; caught.value = []
  const times = { easy: 90, medium: 75, hard: 60 }
  totalTime.value = times[d]; timeLeft.value = totalTime.value
  spawnSwimFish()
  addTimer(() => {
    if (ended.value) return
    timeLeft.value--
    if (timeLeft.value <= 0) {
      ended.value = true; state.value = 'idle'
      earnedPoints.value = Math.min(50, Math.max(10, Math.floor(score.value / 10)))
    }
  }, 1000)
  addTimer(() => { if (!ended.value) spawnSwimFish() }, 4000)
}

function cast() {
  if (ended.value) return
  state.value = 'waiting'; nibbling.value = false
  waitBite()
}

function waitBite() {
  // 假动作：鱼试探性咬钩 1-3 次
  const fakes = 1 + Math.floor(Math.random() * 3)
  let delay = 1500 + Math.random() * 2000
  for (let i = 0; i < fakes; i++) {
    addTimeout(() => {
      if (state.value !== 'waiting') return
      nibbling.value = true
      shake(150)
      addTimeout(() => { nibbling.value = false }, 300 + Math.random() * 400)
    }, delay)
    delay += 800 + Math.random() * 1200
  }
  // 真正咬钩
  addTimeout(() => {
    if (state.value !== 'waiting' || ended.value) return
    state.value = 'hooked'
    hookCountdown.value = 100
    shake(500)
    // 倒计时 2.5 秒必须收杆
    const cd = addTimer(() => {
      hookCountdown.value -= 2.5
      if (hookCountdown.value <= 0) {
        clearInterval(cd)
        if (state.value === 'hooked') {
          escapeReason.value = '收杆太慢，鱼跑了！'
          state.value = 'escaped'
          addTimeout(() => { if (!ended.value && state.value === 'escaped') state.value = 'idle' }, 2000)
        }
      }
    }, 60)
  }, delay + 300 + Math.random() * 1000)
}

function reelIn() {
  if (state.value !== 'hooked') return
  state.value = 'reeling'
  targetFish.value = pickFish()
  tension.value = 15; reelProgress.value = 0; fishEnergy.value = 100
  pulling.value = false; fishFighting.value = false

  const fight = targetFish.value.fight
  let fightCycle = 0

  const tick = addTimer(() => {
    if (state.value !== 'reeling') { clearInterval(tick); return }
    fightCycle++

    // 鱼的挣扎模式：周期性猛烈挣扎
    const isBurst = fightCycle % 40 < 10 && fishEnergy.value > 20
    fishFighting.value = isBurst

    // 挣扎方向
    if (fightCycle % 20 === 0) {
      const r = Math.random()
      struggleDir.value = r < 0.35 ? 'left' : r < 0.7 ? 'right' : 'none'
    }

    // 鱼体力消耗
    if (pulling.value) {
      fishEnergy.value -= 0.15 + (100 - fight) / 500
    }
    fishEnergy.value = Math.max(0, fishEnergy.value)
    const energyMult = 0.3 + fishEnergy.value / 140 // 体力越低挣扎越弱

    // 张力计算
    if (pulling.value) {
      const pullForce = 1.0 + fight / 100
      tension.value += pullForce
      // 鱼挣扎加张力
      if (isBurst) {
        tension.value += 1.5 * energyMult
        if (fightCycle % 5 === 0) shake(100)
      } else {
        tension.value += (Math.random() - 0.3) * energyMult * (fight / 40)
      }
      // 收线进度
      const reelSpeed = 0.8 + (1 - energyMult) * 0.6 // 鱼没力时收得快
      reelProgress.value += reelSpeed * (isBurst ? 0.3 : 1)
    } else {
      // 不拉时张力下降，进度微退
      tension.value -= 2.0
      reelProgress.value -= 0.15 * energyMult
      // 鱼挣扎时退得更多
      if (isBurst) reelProgress.value -= 0.4 * energyMult
    }

    tension.value = Math.max(0, Math.min(100, tension.value))
    reelProgress.value = Math.max(0, Math.min(100, reelProgress.value))

    // 线断
    if (tension.value >= 100) {
      clearInterval(tick)
      escapeReason.value = '💥 线断了！鱼跑了...'
      shake(600)
      state.value = 'escaped'
      addTimeout(() => { if (!ended.value && state.value === 'escaped') state.value = 'idle' }, 2000)
      return
    }
    // 钓到
    if (reelProgress.value >= 100) {
      clearInterval(tick)
      lastCatch.value = targetFish.value
      score.value += targetFish.value.points
      caught.value.push(targetFish.value)
      shake(400)
      state.value = 'caught'
    }
  }, 60)
}

function startPull() { pulling.value = true }
function stopPull() { pulling.value = false }
function slackLine() {
  tension.value = Math.max(0, tension.value - 20)
  reelProgress.value = Math.max(0, reelProgress.value - 5)
}
</script>

<style scoped>
.fishing-game { color: #fff; }
.game-intro { color: rgba(255,255,255,0.8); font-size: 14px; line-height: 1.8; text-align: center; margin-bottom: 24px; padding: 16px; background: rgba(244,228,193,0.1); border-radius: 12px; border: 1px solid rgba(201,169,110,0.2); }
.diff-cards { display: flex; gap: 10px; justify-content: center; flex-wrap: wrap; }
.diff-card { flex: 1; min-width: 100px; max-width: 140px; padding: 20px 12px; background: rgba(244,228,193,0.08); border: 1px solid rgba(201,169,110,0.3); border-radius: 16px; text-align: center; cursor: pointer; transition: all 0.2s; }
.diff-card:active { transform: scale(0.95); background: rgba(201,169,110,0.15); }
.diff-icon { font-size: 36px; margin-bottom: 8px; }
.diff-name { color: var(--gold); font-size: 15px; font-weight: 700; margin-bottom: 4px; }
.diff-desc { color: rgba(255,255,255,0.5); font-size: 11px; }

.status-bar { display: flex; justify-content: space-around; padding: 8px 0; }
.stat { font-size: 14px; color: rgba(255,255,255,0.8); }
.stat-icon { margin-right: 4px; }
.time-bar { height: 4px; background: rgba(255,255,255,0.1); border-radius: 2px; margin-bottom: 12px; overflow: hidden; }
.time-fill { height: 100%; background: linear-gradient(90deg, #e74c3c, var(--gold)); transition: width 1s linear; }

/* 海洋 */
.ocean { position: relative; height: 300px; border-radius: 16px; overflow: hidden; background: linear-gradient(180deg, #0c1445 0%, #0a3d62 25%, #0d5f8a 45%, #1a8ab5 50%, #0a3d62 55%, #072a45 100%); border: 1px solid rgba(201,169,110,0.15); transition: transform 0.1s; }
.ocean.shaking { animation: screenShake 0.15s ease-in-out; }
@keyframes screenShake { 0%,100%{transform:translate(0)} 20%{transform:translate(-3px,2px)} 40%{transform:translate(3px,-2px)} 60%{transform:translate(-2px,3px)} 80%{transform:translate(2px,-1px)} }

.sky { position: absolute; top: 0; left: 0; right: 0; height: 45%; }
.cloud { position: absolute; font-size: 24px; opacity: 0.4; animation: drift 25s linear infinite; }
.c1 { top: 10%; left: -10%; }
.c2 { top: 22%; left: 30%; animation-duration: 35s; font-size: 20px; }
@keyframes drift { 0%{transform:translateX(0)} 100%{transform:translateX(120vw)} }
.moon { position: absolute; top: 8%; right: 12%; font-size: 22px; opacity: 0.7; }

.water-surface { position: absolute; top: 43%; left: 0; right: 0; height: 30px; z-index: 5; }
.wave-svg { width: 100%; height: 100%; }
.wave-path { fill: rgba(10,61,98,0.6); }
.w1 { animation: sway 3s ease-in-out infinite; }
.w2 { animation: sway 4s ease-in-out infinite reverse; fill: rgba(10,61,98,0.4); }
@keyframes sway { 0%,100%{d:path("M0,30 C200,10 400,50 600,30 C800,10 1000,50 1200,30 L1200,60 L0,60 Z")} 50%{d:path("M0,30 C200,50 400,10 600,30 C800,50 1000,10 1200,30 L1200,60 L0,60 Z")} }

/* 浮漂 */
.float-area { position: absolute; top: 30%; left: 50%; transform: translateX(-50%); z-index: 10; width: 60px; text-align: center; }
.float-bob { position: relative; transition: all 0.15s; }
.float-body { font-size: 24px; }
.float-bob.waiting .float-body { animation: bobFloat 2.5s ease-in-out infinite; }
.float-bob.nibble { animation: nibbleShake 0.1s ease-in-out infinite !important; }
.float-bob.nibble .float-body { animation: none; transform: translateY(4px); }
.float-bob.hooked { animation: hookedPlunge 0.3s ease-in forwards; }
.float-bob.reeling .float-body { animation: reelingBob 0.4s ease-in-out infinite; }
@keyframes bobFloat { 0%,100%{transform:translateY(0)} 50%{transform:translateY(-6px)} }
@keyframes nibbleShake { 0%,100%{transform:translate(0,3px) rotate(0)} 25%{transform:translate(-3px,5px) rotate(-8deg)} 75%{transform:translate(3px,5px) rotate(8deg)} }
@keyframes hookedPlunge { 0%{transform:translateY(0)} 40%{transform:translateY(20px) scale(0.8)} 70%{transform:translateY(12px) scale(1.1)} 100%{transform:translateY(15px) scale(0.9)} }
@keyframes reelingBob { 0%,100%{transform:translateY(10px) rotate(-3deg)} 50%{transform:translateY(5px) rotate(3deg)} }

.ripple-ring { position: absolute; top: 50%; left: 50%; width: 30px; height: 10px; border: 1px solid rgba(255,255,255,0.3); border-radius: 50%; transform: translate(-50%,-50%); animation: ripple 2s ease-out infinite; }
@keyframes ripple { 0%{width:20px;height:8px;opacity:0.5} 100%{width:80px;height:25px;opacity:0} }

.big-splash { position: absolute; top: 50%; left: 50%; }
.splash-drop { position: absolute; font-size: 10px; animation: splashOut 0.6s ease-out forwards; }
@keyframes splashOut { 0%{transform:translate(0) scale(1);opacity:1} 100%{transform:translate(calc(cos(var(--angle))*var(--dist)),calc(sin(var(--angle))*var(--dist) - 20px)) scale(0);opacity:0} }

.hook-alert { position: absolute; top: -55px; left: 50%; transform: translateX(-50%); background: #ff2222; padding: 6px 14px; border-radius: 20px; white-space: nowrap; box-shadow: 0 0 30px rgba(255,0,0,0.6); animation: alertPulse 0.3s ease-in-out infinite alternate; z-index: 20; }
.alert-icon { font-size: 18px; }
.alert-text { font-size: 13px; font-weight: 700; margin-left: 4px; }
@keyframes alertPulse { 0%{transform:translateX(-50%) scale(1);box-shadow:0 0 20px rgba(255,0,0,0.4)} 100%{transform:translateX(-50%) scale(1.1);box-shadow:0 0 40px rgba(255,0,0,0.8)} }

.fishing-line { position: absolute; top: 0; left: 0; width: 100%; height: 100%; z-index: 3; }
.fishing-line.hooked line { stroke: #ff4444 !important; stroke-width: 2.5 !important; animation: lineTug 0.15s ease-in-out infinite alternate; }
.fishing-line.taut line { stroke: #ffd700 !important; stroke-width: 2 !important; }
@keyframes lineTug { 0%{transform:translateX(-2px)} 100%{transform:translateX(2px)} }

/* 水下 */
.underwater { position: absolute; top: 48%; bottom: 0; left: 0; right: 0; overflow: hidden; }
.light-rays { position: absolute; inset: 0; overflow: hidden; pointer-events: none; }
.ray { position: absolute; top: -20%; width: 2px; height: 120%; background: linear-gradient(180deg, rgba(255,255,200,0.12) 0%, transparent 80%); transform: rotate(15deg); animation: rayPulse var(--dur) ease-in-out infinite alternate; animation-delay: var(--delay); opacity: 0; }
@keyframes rayPulse { 0%{opacity:0;width:2px} 50%{opacity:0.15;width:6px} 100%{opacity:0;width:2px} }
.bub { position: absolute; bottom: -10px; width: var(--size); height: var(--size); background: rgba(255,255,255,0.12); border-radius: 50%; animation: rise var(--dur) ease-in infinite; animation-delay: var(--delay); }
@keyframes rise { 0%{transform:translateY(0) scale(1);opacity:0.3} 50%{transform:translateY(-120px) scale(1.2);opacity:0.2} 100%{transform:translateY(-250px) scale(0.8);opacity:0} }
.seabed { position: absolute; bottom: 0; left: 0; right: 0; height: 40px; }
.weed { position: absolute; bottom: 0; font-size: 26px; animation: weave 3s ease-in-out infinite alternate; animation-delay: var(--delay); transform-origin: bottom; }
@keyframes weave { 0%{transform:rotate(-12deg)} 100%{transform:rotate(12deg)} }
.coral { position: absolute; bottom: 0; font-size: 20px; opacity: 0.7; }

/* 鱼群游动 */
.swim-fish {
  position: absolute; left: 0;
  animation:
    fishSwim var(--speed) linear var(--delay) infinite,
    fishWobble 1.5s ease-in-out infinite alternate;
  transition: filter 0.3s;
}
.swim-fish .fish-body {
  display: inline-block;
  animation: fishTail 0.6s ease-in-out infinite alternate;
}
.swim-fish.dir-left .fish-body { transform: scaleX(-1); }
.swim-fish .fish-sparkle {
  position: absolute; top: -8px; right: -6px; font-size: 10px;
  animation: sparkle 1s ease-in-out infinite alternate;
}
@keyframes sparkle { 0%{opacity:0.3;transform:scale(0.7)} 100%{opacity:1;transform:scale(1.2)} }

@keyframes fishSwim {
  0% { transform: translateX(var(--startX)); }
  100% { transform: translateX(var(--endX)); }
}
@keyframes fishWobble {
  0% { margin-top: calc(var(--wobble) * -1); }
  100% { margin-top: var(--wobble); }
}
@keyframes fishTail {
  0% { transform: rotate(-4deg) scaleX(1.02); }
  100% { transform: rotate(4deg) scaleX(0.98); }
}
.swim-fish.dir-left .fish-body {
  animation: fishTailFlip 0.6s ease-in-out infinite alternate;
}
@keyframes fishTailFlip {
  0% { transform: scaleX(-1) rotate(-4deg); }
  100% { transform: scaleX(-1) rotate(4deg); }
}

.swim-fish.r-common { filter: drop-shadow(0 0 3px rgba(255,255,255,0.15)); }
.swim-fish.r-rare { filter: drop-shadow(0 0 8px rgba(30,144,255,0.5)); }
.swim-fish.r-legend { filter: drop-shadow(0 0 14px rgba(255,215,0,0.6)); }
.swim-fish.hooked {
  animation: panicSwim 0.2s ease-in-out infinite alternate !important;
  filter: drop-shadow(0 0 12px rgba(255,68,68,0.7)) !important;
}
@keyframes panicSwim {
  0% { transform: translateX(-8px) rotate(-20deg) scale(1.15); }
  100% { transform: translateX(8px) rotate(20deg) scale(0.85); }
}

/* 操作区 */
.controls { padding: 16px 0; text-align: center; }
.action-btn { display: inline-block; padding: 14px 36px; border: none; border-radius: 28px; font-size: 18px; cursor: pointer; font-family: 'Noto Serif SC', serif; transition: all 0.15s; }
.action-btn:active { transform: scale(0.93); }
.action-btn.cast { background: rgba(201,169,110,0.15); border: 1px solid var(--gold); color: var(--gold); }
.action-btn.reel-now { background: linear-gradient(135deg, #ff2222, #cc0000); color: #fff; font-size: 22px; padding: 18px 48px; animation: reelPulse 0.35s ease-in-out infinite alternate; box-shadow: 0 0 30px rgba(255,0,0,0.4); }
@keyframes reelPulse { 0%{transform:scale(1);box-shadow:0 0 20px rgba(255,0,0,0.3)} 100%{transform:scale(1.08);box-shadow:0 0 40px rgba(255,0,0,0.6)} }

.hook-action { display: flex; flex-direction: column; align-items: center; gap: 8px; }
.hook-timer { width: 200px; height: 6px; background: rgba(255,255,255,0.1); border-radius: 3px; overflow: hidden; }
.hook-timer-fill { height: 100%; background: linear-gradient(90deg, #e74c3c, #ff6b6b); transition: width 0.06s linear; }

.wait-hint { padding: 20px; }
.wait-hint p { color: rgba(255,255,255,0.5); font-size: 15px; transition: all 0.15s; }
.wait-hint p.nibble { color: #ffd700; font-weight: 700; transform: scale(1.1); }

/* 拉杆博弈 */
.reel-game { padding: 8px; }
.target-info { display: flex; align-items: center; justify-content: center; gap: 8px; margin-bottom: 12px; padding: 8px 16px; background: rgba(244,228,193,0.08); border-radius: 20px; border: 1px solid rgba(201,169,110,0.2); }
.ti-icon { font-size: 32px; transition: transform 0.15s; }
.ti-icon.fighting { animation: fightWiggle 0.15s ease-in-out infinite alternate; }
@keyframes fightWiggle { 0%{transform:rotate(-15deg) scale(1.1)} 100%{transform:rotate(15deg) scale(0.9)} }
.ti-name { color: #fff; font-size: 16px; font-weight: 700; }
.ti-badge { font-size: 11px; padding: 2px 10px; border-radius: 10px; }
.ti-weight { color: rgba(255,255,255,0.5); font-size: 12px; }
.r-common { background: rgba(138,138,154,0.3); color: #aaa; }
.r-rare { background: rgba(30,144,255,0.2); color: #1e90ff; }
.r-legend { background: rgba(201,169,110,0.2); color: #c9a96e; }

.meter { display: flex; align-items: center; gap: 8px; margin-bottom: 8px; }
.meter-label { color: rgba(255,255,255,0.5); font-size: 12px; width: 52px; text-align: right; }
.meter-track { flex: 1; height: 18px; background: rgba(255,255,255,0.08); border-radius: 9px; overflow: visible; position: relative; border: 1px solid rgba(255,255,255,0.1); }
.meter-fill { height: 100%; border-radius: 9px; transition: width 0.08s; }
.tension-fill.safe { background: linear-gradient(90deg, #2ecc71, #27ae60); }
.tension-fill.warning { background: linear-gradient(90deg, #f1c40f, #e67e22); }
.tension-fill.danger { background: linear-gradient(90deg, #e74c3c, #c0392b); animation: dangerFlash 0.2s infinite alternate; }
@keyframes dangerFlash { 0%{opacity:1} 100%{opacity:0.5} }
.meter-marks { position: absolute; inset: 0; }
.mark { position: absolute; top: 0; bottom: 0; width: 2px; background: rgba(255,255,255,0.2); }
.mark.danger { background: rgba(255,0,0,0.4); }
.meter-val { width: 36px; font-size: 13px; color: rgba(255,255,255,0.7); text-align: right; }
.meter-val.warning { color: #f1c40f; }
.meter-val.danger { color: #e74c3c; font-weight: 700; }
.progress-fill { background: linear-gradient(90deg, #0a3d62, #1e90ff, #4ecdc4); }
.progress-icon { position: absolute; top: -3px; transition: left 0.08s; transform: translateX(-50%); font-size: 16px; }
.progress-icon .flip { display: inline-block; transform: scaleX(-1); }

.fish-status { margin: 10px 0; padding: 8px; background: rgba(255,255,255,0.03); border-radius: 10px; }
.struggle-arrows { display: flex; align-items: center; justify-content: center; gap: 12px; margin-bottom: 6px; }
.arrow { color: rgba(255,255,255,0.15); font-size: 14px; transition: all 0.15s; }
.arrow.active { color: #ff6b6b; transform: scale(1.4); text-shadow: 0 0 10px rgba(255,100,100,0.5); }
.fish-state-text { color: rgba(255,255,255,0.6); font-size: 12px; min-width: 120px; text-align: center; }
.fish-energy-bar { height: 6px; background: rgba(255,255,255,0.08); border-radius: 3px; overflow: hidden; margin-bottom: 2px; }
.fish-energy-fill { height: 100%; background: linear-gradient(90deg, #e74c3c, #f39c12, #2ecc71); transition: width 0.2s; }
.energy-label { color: rgba(255,255,255,0.35); font-size: 10px; }

.reel-controls { display: flex; gap: 10px; margin-top: 12px; }
.ctrl-btn { flex: 1; padding: 16px 8px; border: none; border-radius: 20px; font-size: 16px; cursor: pointer; font-family: 'Noto Serif SC', serif; display: flex; flex-direction: column; align-items: center; gap: 4px; transition: all 0.1s; user-select: none; -webkit-user-select: none; }
.ctrl-btn.pull { background: linear-gradient(135deg, var(--gold), #a8854a); color: #fff; flex: 2; }
.ctrl-btn.pull.pressing { background: linear-gradient(135deg, #e8b84a, #d4a03a); transform: scale(0.96); box-shadow: inset 0 3px 8px rgba(0,0,0,0.3); }
.ctrl-btn.slack { background: rgba(255,255,255,0.06); border: 1px solid rgba(255,255,255,0.15); color: rgba(255,255,255,0.6); }
.ctrl-btn.slack:active { background: rgba(255,255,255,0.12); }
.ctrl-icon { font-size: 24px; }

/* 钓到 */
.catch-panel { text-align: center; padding: 24px; background: rgba(244,228,193,0.08); border-radius: 16px; border: 1px solid rgba(201,169,110,0.3); position: relative; overflow: hidden; }
.catch-panel.r-legend { border-color: var(--gold); box-shadow: 0 0 40px rgba(201,169,110,0.3); }
.catch-panel.r-rare { border-color: #1e90ff; box-shadow: 0 0 30px rgba(30,144,255,0.2); }
.catch-particles { position: absolute; inset: 0; pointer-events: none; }
.particle { position: absolute; top: 40%; left: 50%; font-size: 14px; color: var(--color); animation: particleBurst 0.8s ease-out forwards; }
@keyframes particleBurst { 0%{transform:translate(0) scale(1);opacity:1} 100%{transform:translate(calc(cos(var(--angle))*var(--dist)),calc(sin(var(--angle))*var(--dist))) scale(0);opacity:0} }
.catch-fish-big { font-size: 80px; position: relative; z-index: 1; animation: catchDrop 0.5s cubic-bezier(0.34,1.56,0.64,1); }
@keyframes catchDrop { 0%{transform:translateY(-60px) scale(0) rotate(-30deg);opacity:0} 60%{transform:translateY(5px) scale(1.2) rotate(5deg);opacity:1} 100%{transform:translateY(0) scale(1) rotate(0)} }
.catch-name { font-size: 22px; font-weight: 700; font-family: 'Noto Serif SC', serif; margin: 8px 0 4px; }
.catch-badge { display: inline-block; padding: 2px 14px; border-radius: 12px; font-size: 13px; margin-bottom: 4px; }
.catch-detail { color: rgba(255,255,255,0.5); font-size: 14px; }
.catch-score { color: var(--gold); font-size: 28px; font-weight: 700; margin: 8px 0 16px; animation: scorePopIn 0.4s ease-out; }
@keyframes scorePopIn { 0%{transform:scale(0);opacity:0} 60%{transform:scale(1.3)} 100%{transform:scale(1);opacity:1} }

.escape-panel { text-align: center; padding: 20px; }
.escape-anim { font-size: 48px; animation: escapeRun 0.6s ease-out; }
@keyframes escapeRun { 0%{transform:translateX(0);opacity:1} 100%{transform:translateX(80px);opacity:0} }
.escape-panel p { color: rgba(255,255,255,0.6); font-size: 16px; margin: 12px 0; }

/* 鱼篓 */
.basket { margin-top: 12px; padding: 10px; background: rgba(244,228,193,0.06); border-radius: 12px; border: 1px solid rgba(201,169,110,0.15); }
.basket-head { color: var(--gold); font-size: 13px; font-weight: 700; margin-bottom: 6px; }
.basket-items { display: flex; flex-wrap: wrap; gap: 4px; }
.basket-tag { font-size: 24px; padding: 2px 6px; border-radius: 8px; background: rgba(255,255,255,0.04); border: 1px solid rgba(255,255,255,0.08); }
.basket-tag.r-rare { border-color: rgba(30,144,255,0.3); }
.basket-tag.r-legend { border-color: rgba(201,169,110,0.4); background: rgba(201,169,110,0.08); }

/* 结算 */
.result-panel { text-align: center; padding: 24px; margin-top: 16px; background: rgba(244,228,193,0.1); border: 1px solid var(--gold); border-radius: 16px; }
.result-panel h3 { color: var(--gold); font-size: 22px; font-family: 'Noto Serif SC', serif; margin-bottom: 8px; }
.result-panel p { color: rgba(255,255,255,0.8); font-size: 14px; margin-bottom: 4px; }
.reward-text { color: var(--gold) !important; font-size: 18px !important; font-weight: 700; margin: 8px 0 16px !important; }
.btn-gold { padding: 12px 32px; border: none; border-radius: 24px; background: linear-gradient(135deg, var(--gold), #a8854a); color: #fff; font-size: 16px; cursor: pointer; }
.btn-gold:active { transform: scale(0.97); }

/* 过渡 */
.pop-enter-active { animation: popIn 0.35s cubic-bezier(0.34,1.56,0.64,1); }
.pop-leave-active { animation: popIn 0.2s ease-in reverse; }
@keyframes popIn { 0%{transform:scale(0);opacity:0} 100%{transform:scale(1);opacity:1} }
.catch-pop-enter-active { animation: catchReveal 0.5s cubic-bezier(0.34,1.56,0.64,1); }
@keyframes catchReveal { 0%{transform:scale(0.3) translateY(30px);opacity:0} 100%{transform:scale(1) translateY(0);opacity:1} }
.fade-enter-active,.fade-leave-active { transition: opacity 0.3s; }
.fade-enter-from,.fade-leave-to { opacity: 0; }
</style>
