<template>
  <div class="minigame-page">
    <div class="top-bar">
      <button class="back-btn" @click="$router.push('/game')">← 返回</button>
      <div class="game-title">{{ gameTitle }}</div>
      <div class="score-display">⭐ {{ score }}</div>
    </div>

    <!-- 渔网编织 (节奏类) -->
    <div v-if="type === 'fishing-net'" class="game-body">
      <div class="difficulty-select" v-if="!netStarted">
        <p class="game-intro">屏幕上方掉落绳结，在正确时机点击编织！连击加分！</p>
        <button v-for="d in [1,2,3]" :key="d" class="diff-btn" @click="startNet(d)">
          {{ ['简单','普通','困难'][d-1] }}
        </button>
      </div>
      <div v-else class="net-arena">
        <div class="net-time-bar"><div class="net-time-fill" :style="{width: netTimeLeft/netTotalTime*100+'%'}"></div></div>
        <div class="combo-display" v-if="combo > 1">🔥 {{ combo }} 连击!</div>
        <div class="net-field" ref="netFieldRef">
          <div v-for="knot in knots" :key="knot.id"
            class="knot" :class="{hit: knot.hit, miss: knot.miss}"
            :style="{left: knot.x + '%', top: knot.y + '%'}"
            @click="hitKnot(knot)">
            {{ knot.hit ? '✅' : '🪢' }}
          </div>
          <div class="hit-zone"></div>
        </div>
        <div v-if="netEnded" class="result-panel">
          <h3>编织完成！</h3>
          <p>得分：{{ score }}</p>
          <p>最高连击：{{ maxCombo }}</p>
          <p class="reward-text">获得 {{ earnedPoints }} 积分</p>
          <button class="btn-gold-sm" @click="claimReward">领取奖励</button>
        </div>
      </div>
    </div>

    <!-- 海鲜翻牌配对 (记忆类) -->
    <div v-if="type === 'card-match'" class="game-body">
      <div class="difficulty-select" v-if="!matchStarted">
        <p class="game-intro">翻开卡片找到配对！限时挑战，配对成功的海鲜加入图鉴！</p>
        <button class="diff-btn" @click="startMatch()">开始游戏</button>
      </div>
      <div v-else class="match-arena">
        <div class="net-time-bar"><div class="net-time-fill" :style="{width: matchTimeLeft/60*100+'%'}"></div></div>
        <p class="match-info">配对：{{ matchPairs }}/{{ matchTotal }} | 剩余：{{ matchTimeLeft }}s</p>
        <div class="match-grid" :class="'cols-' + matchCols">
          <div v-for="(card, i) in matchCards" :key="i"
            :class="['match-card', card.flipped || card.matched ? 'flipped' : '', card.matched ? 'matched' : '']"
            @click="flipCard(i)">
            <div class="card-inner">
              <div class="card-front">🌊</div>
              <div class="card-back">{{ card.icon }}</div>
            </div>
          </div>
        </div>
        <div v-if="matchEnded" class="result-panel">
          <h3>{{ matchPairs === matchTotal ? '全部配对！' : '时间到！' }}</h3>
          <p>配对：{{ matchPairs }}/{{ matchTotal }}</p>
          <p>得分：{{ score }}</p>
          <p class="reward-text">获得 {{ earnedPoints }} 积分</p>
          <button class="btn-gold-sm" @click="claimReward">领取奖励</button>
        </div>
      </div>
    </div>

    <!-- 鱼灯拼图 -->
    <div v-if="type === 'fish-lamp'" class="game-body">
      <div class="difficulty-select" v-if="!puzzleStarted">
        <p class="game-intro">把打乱的鱼灯拼回原样！限时+限步数双重挑战！</p>
        <!-- 选图 -->
        <div class="puzzle-img-select">
          <div v-for="(img, idx) in puzzleImages" :key="idx"
            :class="['puzzle-img-card', {selected: selectedImg === idx}]"
            @click="selectedImg = idx">
            <img :src="imgSrc(img.url)" :alt="img.name" />
            <span>{{ img.name }}</span>
          </div>
        </div>
        <button v-for="d in [{s:3,l:'3×3 简单'},{s:4,l:'4×4 普通'},{s:5,l:'5×5 困难'}]" :key="d.s"
          class="diff-btn" @click="startPuzzle(d.s)">{{ d.l }}</button>
      </div>
      <div v-else class="puzzle-arena">
        <div class="net-time-bar"><div class="net-time-fill" :style="{width: puzzleTimeLeft/puzzleTotalTime*100+'%'}"></div></div>
        <p class="match-info">步数：{{ puzzleMoves }}/{{ puzzleMaxMoves }} | 剩余：{{ puzzleTimeLeft }}s</p>
        <!-- 参考小图 -->
        <div class="puzzle-ref">
          <img :src="imgSrc(puzzleImages[selectedImg].url)" alt="参考图" />
        </div>
        <div class="puzzle-grid" :style="{gridTemplateColumns: `repeat(${puzzleSize}, 1fr)`}">
          <div v-for="(tile, i) in puzzleTiles" :key="i"
            :class="['p-tile', tile === 0 ? 'empty' : '', puzzleSolved ? 'solved' : '']"
            :style="tile ? getTileStyle(tile) : {}"
            @click="movePuzzleTile(i)">
          </div>
        </div>
        <div v-if="puzzleEnded" class="result-panel">
          <h3>{{ puzzleSolved ? '拼图完成！' : (puzzleMoves >= puzzleMaxMoves ? '步数用尽！' : '时间到！') }}</h3>
          <p>得分：{{ score }}</p>
          <p class="reward-text">获得 {{ earnedPoints }} 积分</p>
          <button class="btn-gold-sm" @click="claimReward">领取奖励</button>
        </div>
      </div>
    </div>

    <!-- 赶海寻宝 (点击类) -->
    <div v-if="type === 'beach-treasure'" class="game-body">
      <div class="difficulty-select" v-if="!beachStarted">
        <p class="game-intro">退潮了！沙滩上出现各种宝贝，30秒内尽可能多地收集！</p>
        <button class="diff-btn" @click="startBeach()">开始赶海</button>
      </div>
      <div v-else class="beach-arena">
        <div class="net-time-bar"><div class="net-time-fill" :style="{width: beachTimeLeft/30*100+'%'}"></div></div>
        <p class="match-info">收集：{{ beachCollected }} | 剩余：{{ beachTimeLeft }}s</p>
        <div class="beach-field" ref="beachFieldRef">
          <div v-for="item in beachItems" :key="item.id"
            class="beach-item" :class="{caught: item.caught}"
            :style="{left: item.x + '%', top: item.y + '%'}"
            @click="catchItem(item)">
            {{ item.caught ? '✨' : item.icon }}
          </div>
        </div>
        <div v-if="beachEnded" class="result-panel">
          <h3>赶海结束！</h3>
          <p>收集 {{ beachCollected }} 个宝贝</p>
          <p>得分：{{ score }}</p>
          <p class="reward-text">获得 {{ earnedPoints }} 积分</p>
          <button class="btn-gold-sm" @click="claimReward">领取奖励</button>
        </div>
      </div>
    </div>

    <!-- 🎣 东海钓鱼 -->
    <div v-if="type === 'fishing'" class="game-body">
      <FishingGame @claim="onFishingClaim" />
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onUnmounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useGameStore } from '../stores/game'

const BASE = import.meta.env.VITE_API_URL || '/game-api'
function imgSrc(url) {
  if (!url) return ''
  if (url.startsWith('http')) return url
  const base = BASE.replace('/game-api', '/game')
  return base + url
}
import FishingGame from '../components/FishingGame.vue'

const route = useRoute()
const router = useRouter()
const gameStore = useGameStore()
const type = computed(() => route.params.type)
const score = ref(0)
const earnedPoints = ref(0)
const claimed = ref(false)

const gameTitle = computed(() => ({
  'fishing-net': '🕸️ 渔网编织',
  'card-match': '🃏 海鲜翻牌',
  'fish-lamp': '🏮 鱼灯拼图',
  'beach-treasure': '🏖️ 赶海寻宝',
  'fishing': '🎣 东海钓鱼',
}[type.value] || '小游戏'))

let timers = []
function addTimer(fn, ms) { const t = setInterval(fn, ms); timers.push(t); return t }
function addTimeout(fn, ms) { const t = setTimeout(fn, ms); timers.push(t); return t }
onUnmounted(() => timers.forEach(t => { clearInterval(t); clearTimeout(t) }))

async function claimReward() {
  if (claimed.value) return
  claimed.value = true
  earnedPoints.value = Math.min(50, Math.max(10, Math.floor(score.value / 10)))
  await gameStore.awardPoints('minigame', earnedPoints.value, gameTitle.value)
  addTimeout(() => router.push('/game'), 1500)
}

async function onFishingClaim(points) {
  await gameStore.awardPoints('minigame', points, '东海钓鱼')
  addTimeout(() => router.push('/game'), 1500)
}

// ===== 渔网编织 =====
const netStarted = ref(false)
const netEnded = ref(false)
const knots = ref([])
const combo = ref(0)
const maxCombo = ref(0)
const netTimeLeft = ref(0)
const netTotalTime = ref(30)
let knotIdCounter = 0

function startNet(diff) {
  netStarted.value = true
  netEnded.value = false
  score.value = 0; combo.value = 0; maxCombo.value = 0
  const speeds = [1500, 1000, 700]
  const duration = [30, 25, 20]
  netTotalTime.value = duration[diff - 1]
  netTimeLeft.value = netTotalTime.value

  addTimer(() => {
    if (netEnded.value) return
    netTimeLeft.value--
    if (netTimeLeft.value <= 0) { netEnded.value = true; earnedPoints.value = Math.min(50, Math.max(10, Math.floor(score.value / 10))) }
  }, 1000)

  addTimer(() => {
    if (netEnded.value) return
    const knot = { id: knotIdCounter++, x: 10 + Math.random() * 80, y: -5, hit: false, miss: false }
    knots.value.push(knot)
    // Animate falling
    const fall = addTimer(() => {
      knot.y += 2
      if (knot.y > 75 && !knot.hit) {
        knot.miss = true; combo.value = 0
        addTimeout(() => { knots.value = knots.value.filter(k => k.id !== knot.id) }, 300)
        clearInterval(fall)
      }
      if (knot.y > 100) { knots.value = knots.value.filter(k => k.id !== knot.id); clearInterval(fall) }
    }, 50)
  }, speeds[diff - 1])
}

function hitKnot(knot) {
  if (knot.hit || knot.miss || netEnded.value) return
  if (knot.y >= 55 && knot.y <= 85) {
    knot.hit = true; combo.value++
    if (combo.value > maxCombo.value) maxCombo.value = combo.value
    const comboBonus = Math.min(combo.value, 5)
    score.value += 10 * comboBonus
    addTimeout(() => { knots.value = knots.value.filter(k => k.id !== knot.id) }, 200)
  } else {
    knot.miss = true; combo.value = 0
  }
}

// ===== 海鲜翻牌 =====
const matchStarted = ref(false)
const matchEnded = ref(false)
const matchCards = ref([])
const matchTimeLeft = ref(60)
const matchPairs = ref(0)
const matchTotal = ref(0)
const matchCols = ref(4)
let flippedIndices = []
let matchLock = false

const seafoodIcons = [
  { icon: '🦐', id: 'fi_pipixa', type: 'fish' },
  { icon: '🦀', id: 'fi_suozixie', type: 'fish' },
  { icon: '🦑', id: 'fi_moyu', type: 'fish' },
  { icon: '🐙', id: 'fi_zhangyu', type: 'fish' },
  { icon: '🐟', id: 'fi_daiyu', type: 'fish' },
  { icon: '🐠', id: 'fi_huangyu', type: 'fish' },
  { icon: '🦞', id: 'fi_longxia', type: 'fish' },
  { icon: '🪼', id: 'fi_hailuobo', type: 'fish' },
]

function startMatch() {
  matchStarted.value = true; matchEnded.value = false
  score.value = 0; matchPairs.value = 0
  matchCols.value = 4; matchTotal.value = 8
  const pairs = seafoodIcons.slice(0, 8)
  const cards = [...pairs, ...pairs].map((s, i) => ({ ...s, flipped: false, matched: false }))
  // Shuffle
  for (let i = cards.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [cards[i], cards[j]] = [cards[j], cards[i]]
  }
  matchCards.value = cards
  matchTimeLeft.value = 60
  addTimer(() => {
    if (matchEnded.value) return
    matchTimeLeft.value--
    if (matchTimeLeft.value <= 0) {
      matchEnded.value = true
      earnedPoints.value = Math.min(50, Math.max(10, Math.floor(score.value / 10)))
    }
  }, 1000)
}

function flipCard(i) {
  if (matchLock || matchEnded.value) return
  const card = matchCards.value[i]
  if (card.flipped || card.matched) return
  card.flipped = true
  flippedIndices.push(i)
  if (flippedIndices.length === 2) {
    matchLock = true
    const [a, b] = flippedIndices
    if (matchCards.value[a].icon === matchCards.value[b].icon) {
      matchCards.value[a].matched = true
      matchCards.value[b].matched = true
      matchPairs.value++
      score.value += 50
      // Auto collect to album
      const item = matchCards.value[a]
      gameStore.collectItem(item.id, item.type)
      if (matchPairs.value >= matchTotal.value) {
        matchEnded.value = true
        earnedPoints.value = Math.min(50, Math.max(10, Math.floor(score.value / 10)))
      }
      flippedIndices = []; matchLock = false
    } else {
      addTimeout(() => {
        matchCards.value[a].flipped = false
        matchCards.value[b].flipped = false
        flippedIndices = []; matchLock = false
      }, 800)
    }
  }
}

// ===== 鱼灯拼图 =====
const puzzleImages = [
  { name: '鱼灯', url: '/images/puzzles/fish_lantern.png' },
  { name: '石浦夜景', url: '/images/puzzles/shipu_night.png' },
  { name: '龙宫', url: '/images/puzzles/dragon_palace.png' },
  { name: '渔场', url: '/images/puzzles/fishing_scene.png' },
]
const selectedImg = ref(0)
const puzzleStarted = ref(false)
const puzzleEnded = ref(false)
const puzzleTiles = ref([])
const puzzleSize = ref(3)
const puzzleMoves = ref(0)
const puzzleMaxMoves = ref(50)
const puzzleTimeLeft = ref(120)
const puzzleTotalTime = ref(120)
const puzzleSolved = computed(() => {
  for (let i = 0; i < puzzleTiles.value.length - 1; i++) {
    if (puzzleTiles.value[i] !== i + 1) return false
  }
  return puzzleTiles.value[puzzleTiles.value.length - 1] === 0
})

function startPuzzle(size) {
  puzzleStarted.value = true; puzzleEnded.value = false
  puzzleSize.value = size; puzzleMoves.value = 0
  score.value = 0
  const maxM = { 3: 50, 4: 100, 5: 200 }
  const maxT = { 3: 120, 4: 180, 5: 300 }
  puzzleMaxMoves.value = maxM[size]
  puzzleTotalTime.value = maxT[size]
  puzzleTimeLeft.value = puzzleTotalTime.value
  const total = size * size
  const arr = Array.from({ length: total - 1 }, (_, i) => i + 1).concat(0)
  // Shuffle with solvability check
  do {
    for (let i = arr.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [arr[i], arr[j]] = [arr[j], arr[i]]
    }
  } while (!isSolvable(arr, size))
  puzzleTiles.value = arr
  addTimer(() => {
    if (puzzleEnded.value) return
    puzzleTimeLeft.value--
    if (puzzleTimeLeft.value <= 0) {
      puzzleEnded.value = true
      earnedPoints.value = Math.min(50, Math.max(10, Math.floor(score.value / 10)))
    }
  }, 1000)
}

function isSolvable(arr, size) {
  let inv = 0
  const flat = arr.filter(x => x !== 0)
  for (let i = 0; i < flat.length; i++)
    for (let j = i + 1; j < flat.length; j++)
      if (flat[i] > flat[j]) inv++
  if (size % 2 === 1) return inv % 2 === 0
  const emptyRow = Math.floor(arr.indexOf(0) / size)
  return (inv + emptyRow) % 2 === 1
}

function movePuzzleTile(i) {
  if (puzzleEnded.value || puzzleSolved.value) return
  const empty = puzzleTiles.value.indexOf(0)
  const size = puzzleSize.value
  const row = Math.floor(i / size), col = i % size
  const eRow = Math.floor(empty / size), eCol = empty % size
  if (Math.abs(row - eRow) + Math.abs(col - eCol) === 1) {
    [puzzleTiles.value[i], puzzleTiles.value[empty]] = [puzzleTiles.value[empty], puzzleTiles.value[i]]
    puzzleTiles.value = [...puzzleTiles.value]
    puzzleMoves.value++
    if (puzzleSolved.value) {
      score.value = Math.max(100, 500 - puzzleMoves.value * 3)
      puzzleEnded.value = true
      earnedPoints.value = Math.min(50, Math.max(10, Math.floor(score.value / 10)))
    } else if (puzzleMoves.value >= puzzleMaxMoves.value) {
      puzzleEnded.value = true
      earnedPoints.value = Math.min(50, Math.max(10, Math.floor(score.value / 10)))
    }
  }
}

function getTileStyle(tile) {
  const size = puzzleSize.value
  const col = (tile - 1) % size
  const row = Math.floor((tile - 1) / size)
  const pct = 100 / (size - 1)
  const imgUrl = imgSrc(puzzleImages[selectedImg.value].url)
  return {
    backgroundImage: `url(${imgUrl})`,
    backgroundSize: `${size * 100}% ${size * 100}%`,
    backgroundPosition: `${col * pct}% ${row * pct}%`,
  }
}

// ===== 赶海寻宝 =====
const beachStarted = ref(false)
const beachEnded = ref(false)
const beachItems = ref([])
const beachTimeLeft = ref(30)
const beachCollected = ref(0)
let beachItemId = 0

const beachThings = [
  { icon: '🐚', points: 10, id: 's_baobeike', type: 'shell' },
  { icon: '⭐', points: 15, id: 's_shanbei', type: 'shell' },
  { icon: '🦀', points: 20, id: 'fi_suozixie', type: 'fish' },
  { icon: '🐚', points: 10, id: 's_hailuoke', type: 'shell' },
  { icon: '🦐', points: 15, id: 'fi_pipixa', type: 'fish' },
  { icon: '🪸', points: 25, id: 's_shanhu', type: 'shell' },
  { icon: '🐚', points: 30, id: 's_feiluo', type: 'shell' },
  { icon: '🐚', points: 50, id: 's_jinsiluoke', type: 'shell' },
]

function startBeach() {
  beachStarted.value = true; beachEnded.value = false
  score.value = 0; beachCollected.value = 0; beachItems.value = []
  beachTimeLeft.value = 30
  spawnBeachItems()
  addTimer(() => {
    if (beachEnded.value) return
    beachTimeLeft.value--
    if (beachTimeLeft.value <= 0) {
      beachEnded.value = true
      earnedPoints.value = Math.min(50, Math.max(10, Math.floor(score.value / 10)))
    }
  }, 1000)
  addTimer(() => {
    if (beachEnded.value) return
    spawnBeachItems()
  }, 2000)
}

function spawnBeachItems() {
  const count = 3 + Math.floor(Math.random() * 3)
  for (let i = 0; i < count; i++) {
    const thing = beachThings[Math.floor(Math.random() * beachThings.length)]
    beachItems.value.push({
      ...thing, uid: beachItemId++,
      x: 5 + Math.random() * 85, y: 5 + Math.random() * 80,
      caught: false
    })
  }
  // Remove old uncaught items if too many
  if (beachItems.value.length > 20) {
    beachItems.value = beachItems.value.filter(i => !i.caught).slice(-15)
  }
}

function catchItem(item) {
  if (item.caught || beachEnded.value) return
  item.caught = true
  score.value += item.points
  beachCollected.value++
  gameStore.collectItem(item.id, item.type)
  addTimeout(() => { beachItems.value = beachItems.value.filter(i => i.uid !== item.uid) }, 300)
}
</script>

<style scoped>
.minigame-page { min-height: 100vh; background: linear-gradient(180deg, #1a1a2e, #0a3d62 40%, var(--bg) 100%); }
.top-bar { display: flex; align-items: center; justify-content: space-between; padding: 16px; }
.back-btn { background: none; border: none; color: var(--gold); font-size: 16px; cursor: pointer; }
.game-title { color: #fff; font-family: 'Noto Serif SC', serif; font-size: 18px; }
.score-display { color: var(--gold); font-size: 16px; font-weight: 700; }
.game-body { padding: 0 16px; }
.game-intro { color: rgba(255,255,255,0.8); font-size: 14px; line-height: 1.8; text-align: center; margin-bottom: 20px; padding: 16px; background: rgba(244,228,193,0.1); border-radius: 12px; border: 1px solid rgba(201,169,110,0.2); }
.difficulty-select { text-align: center; padding-top: 40px; }
.diff-btn { display: block; width: 100%; max-width: 280px; margin: 0 auto 12px; padding: 14px; border: 1px solid var(--gold); border-radius: 24px; background: rgba(201,169,110,0.15); color: var(--gold); font-size: 16px; cursor: pointer; font-family: 'Noto Serif SC', serif; }
.diff-btn:active { transform: scale(0.97); background: rgba(201,169,110,0.3); }
.net-time-bar { height: 6px; background: rgba(255,255,255,0.1); border-radius: 3px; margin-bottom: 12px; overflow: hidden; }
.net-time-fill { height: 100%; background: linear-gradient(90deg, #e74c3c, var(--gold)); border-radius: 3px; transition: width 1s linear; }
.combo-display { text-align: center; color: #ff6b6b; font-size: 20px; font-weight: 700; animation: pulse 0.5s ease-in-out; }
@keyframes pulse { 0%,100% { transform: scale(1); } 50% { transform: scale(1.2); } }
.net-field { position: relative; height: 400px; background: rgba(244,228,193,0.05); border-radius: 12px; border: 1px solid rgba(201,169,110,0.2); overflow: hidden; }
.hit-zone { position: absolute; bottom: 15%; left: 0; right: 0; height: 30%; border-top: 2px dashed rgba(201,169,110,0.3); border-bottom: 2px dashed rgba(201,169,110,0.3); background: rgba(201,169,110,0.05); }
.knot { position: absolute; font-size: 32px; cursor: pointer; transition: transform 0.1s; user-select: none; }
.knot:active { transform: scale(1.3); }
.knot.hit { animation: hitAnim 0.3s ease-out; }
.knot.miss { opacity: 0.3; }
@keyframes hitAnim { 0% { transform: scale(1); } 50% { transform: scale(1.5); } 100% { transform: scale(0); } }
.match-arena { padding-bottom: 20px; }
.match-info { color: var(--sea-light); font-size: 13px; text-align: center; margin-bottom: 12px; }
.match-grid { display: grid; gap: 8px; }
.match-grid.cols-4 { grid-template-columns: repeat(4, 1fr); }
.match-card { aspect-ratio: 1; perspective: 600px; cursor: pointer; }
.card-inner { width: 100%; height: 100%; position: relative; transition: transform 0.4s; transform-style: preserve-3d; }
.match-card.flipped .card-inner { transform: rotateY(180deg); }
.card-front, .card-back { position: absolute; inset: 0; backface-visibility: hidden; border-radius: 8px; display: flex; align-items: center; justify-content: center; font-size: 28px; }
.card-front { background: linear-gradient(135deg, #0a3d62, #1a1a2e); border: 1px solid rgba(201,169,110,0.3); }
.card-back { background: rgba(244,228,193,0.15); border: 1px solid var(--gold); transform: rotateY(180deg); }
.match-card.matched .card-back { background: rgba(46,139,87,0.2); border-color: #2e8b57; }
.puzzle-arena { padding-bottom: 20px; }
.puzzle-grid { display: grid; gap: 3px; max-width: 320px; margin: 0 auto; }
.p-tile { aspect-ratio: 1; display: flex; align-items: center; justify-content: center; border-radius: 6px; font-size: 20px; color: #fff; font-weight: 700; cursor: pointer; border: 1px solid rgba(201,169,110,0.3); transition: all 0.15s; background-size: cover; }
.p-tile.empty { background: transparent !important; border-color: transparent; }
.p-tile.solved { border-color: #2e8b57; box-shadow: 0 0 10px rgba(46,204,113,0.4); }
.p-tile:active:not(.empty) { transform: scale(0.9); }

/* 拼图选图 */
.puzzle-img-select { display: flex; gap: 8px; flex-wrap: wrap; justify-content: center; margin-bottom: 16px; }
.puzzle-img-card { width: 72px; text-align: center; cursor: pointer; border-radius: 10px; padding: 6px; border: 2px solid transparent; transition: all 0.15s; background: rgba(255,255,255,0.05); }
.puzzle-img-card.selected { border-color: var(--gold); background: rgba(201,169,110,0.15); }
.puzzle-img-card:active { transform: scale(0.95); }
.puzzle-img-card img { width: 60px; height: 60px; border-radius: 6px; object-fit: cover; }
.puzzle-img-card span { display: block; color: rgba(255,255,255,0.7); font-size: 10px; margin-top: 4px; }
.puzzle-ref { text-align: center; margin-bottom: 10px; }
.puzzle-ref img { width: 80px; height: 80px; border-radius: 8px; object-fit: cover; border: 1px solid rgba(201,169,110,0.3); opacity: 0.7; }
.beach-arena { padding-bottom: 20px; }
.beach-field { position: relative; height: 400px; background: linear-gradient(180deg, rgba(135,206,235,0.1), rgba(244,228,193,0.15)); border-radius: 12px; border: 1px solid rgba(201,169,110,0.2); overflow: hidden; }
.beach-item { position: absolute; font-size: 32px; cursor: pointer; transition: all 0.2s; user-select: none; }
.beach-item:active { transform: scale(1.3); }
.beach-item.caught { animation: catchAnim 0.3s ease-out forwards; }
@keyframes catchAnim { 0% { transform: scale(1); opacity: 1; } 100% { transform: scale(0) translateY(-30px); opacity: 0; } }
.result-panel { text-align: center; padding: 24px; margin-top: 16px; background: rgba(244,228,193,0.1); border: 1px solid var(--gold); border-radius: 16px; }
.result-panel h3 { color: var(--gold); font-size: 22px; font-family: 'Noto Serif SC', serif; margin-bottom: 8px; }
.result-panel p { color: rgba(255,255,255,0.8); font-size: 14px; margin-bottom: 4px; }
.reward-text { color: var(--gold) !important; font-size: 18px !important; font-weight: 700; margin: 8px 0 16px !important; }
.btn-gold-sm { padding: 12px 32px; border: none; border-radius: 24px; background: linear-gradient(135deg, var(--gold), #a8854a); color: #fff; font-size: 16px; cursor: pointer; font-family: 'Noto Serif SC', serif; }
.btn-gold-sm:active { transform: scale(0.97); }
</style>
