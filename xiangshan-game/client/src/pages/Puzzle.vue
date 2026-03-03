<template>
  <div class="puzzle-page">
    <div class="top-bar">
      <button class="back-btn" @click="$router.push('/game')">← 返回</button>
      <div class="puzzle-title">{{ puzzleConfig.title }}</div>
    </div>

    <!-- 对联填字 -->
    <div v-if="type === 'couplet'" class="puzzle-body">
      <div class="scroll-panel">
        <p class="couplet-line">上联：忠心贯日月</p>
        <p class="couplet-line">下联：<span class="blank" :class="{ filled: coupletAnswer }">{{ coupletAnswer || '___' }}</span>气满乾坤</p>
      </div>
      <div class="options">
        <button v-for="opt in ['仁','义','礼','信']" :key="opt"
          :class="['opt-btn', coupletAnswer === opt ? (opt === '义' ? 'correct' : 'wrong') : '']"
          @click="checkCouplet(opt)" :disabled="!!coupletAnswer">
          {{ opt }}
        </button>
      </div>
      <div v-if="coupletAnswer === '义'" class="result success">
        ✅ 正确！"义气满乾坤"——关公最看重的品德。<br/>庙祝老陈说：古城东面石壁，日落时分会显现奇异光芒……
      </div>
      <div v-else-if="coupletAnswer" class="result fail">
        ❌ 不对哦，再想想关公最看重什么品德？
        <button class="retry-btn" @click="coupletAnswer = ''">重试</button>
      </div>
    </div>

    <!-- 方位选择 -->
    <div v-if="type === 'direction'" class="puzzle-body">
      <div class="scroll-panel">
        <p class="song-text">🎵 渔歌号子 🎵</p>
        <p class="song-lyric">"日出东方照渔港，</p>
        <p class="song-lyric">潮起南风送船忙。</p>
        <p class="song-lyric">珠藏不在西山下，</p>
        <p class="song-lyric">灯引古城____方。"</p>
      </div>
      <div class="options">
        <button v-for="d in ['东','南','西','北']" :key="d"
          :class="['opt-btn', dirAnswer === d ? (d === '东' ? 'correct' : 'wrong') : '']"
          @click="checkDir(d)" :disabled="!!dirAnswer">
          {{ d }}
        </button>
      </div>
      <div v-if="dirAnswer === '东'" class="result success">
        ✅ 正确！"日出东方"——海灵珠藏在古城东面！<br/>船长阿海的渔歌暗藏玄机……
      </div>
      <div v-else-if="dirAnswer" class="result fail">
        ❌ 仔细听渔歌的第一句……
        <button class="retry-btn" @click="dirAnswer = ''">重试</button>
      </div>
    </div>

    <!-- 藏宝图拼图 -->
    <div v-if="type === 'jigsaw'" class="puzzle-body">
      <div class="scroll-panel">
        <p>阿婆食谱背面的藏宝图碎成了 9 片，把它们拼回原样吧！</p>
      </div>
      <div class="jigsaw-grid">
        <div v-for="(tile, i) in tiles" :key="i"
          class="jigsaw-tile"
          :class="{ empty: tile === 0, correct: isJigsawSolved }"
          @click="moveTile(i)">
          <span v-if="tile !== 0">{{ tile }}</span>
        </div>
      </div>
      <div v-if="isJigsawSolved" class="result success">
        ✅ 藏宝图复原了！图上标记着古城东面石壁的位置……<br/>三条线索汇聚，海灵珠就在那里！
      </div>
      <button v-if="!isJigsawSolved" class="retry-btn" @click="shuffleTiles" style="margin-top:12px">🔄 重新打乱</button>
    </div>

    <!-- 通关按钮 -->
    <div v-if="allSolved" class="final-area">
      <button class="btn-gold" @click="findPearl">🔮 前往石壁寻找海灵珠</button>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import { useGameStore } from '../stores/game'

const route = useRoute()
const gameStore = useGameStore()
const type = computed(() => route.params.type)

const puzzleConfig = computed(() => ({
  couplet: { title: '📜 对联填字' },
  direction: { title: '🧭 方位选择' },
  jigsaw: { title: '🗺️ 藏宝图拼图' },
}[type.value] || { title: '解谜' }))

// Couplet
const coupletAnswer = ref('')
function checkCouplet(opt) { coupletAnswer.value = opt }

// Direction
const dirAnswer = ref('')
function checkDir(d) { dirAnswer.value = d }

// Jigsaw (8-puzzle)
const tiles = ref([1,2,3,4,5,6,7,8,0])
const isJigsawSolved = computed(() => {
  for (let i = 0; i < 8; i++) { if (tiles.value[i] !== i + 1) return false }
  return tiles.value[8] === 0
})

function shuffleTiles() {
  const arr = [1,2,3,4,5,6,7,8,0]
  for (let i = arr.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [arr[i], arr[j]] = [arr[j], arr[i]]
  }
  tiles.value = arr
}

function moveTile(i) {
  const empty = tiles.value.indexOf(0)
  const row = Math.floor(i / 3), col = i % 3
  const eRow = Math.floor(empty / 3), eCol = empty % 3
  if ((Math.abs(row - eRow) + Math.abs(col - eCol)) === 1) {
    [tiles.value[i], tiles.value[empty]] = [tiles.value[empty], tiles.value[i]]
    tiles.value = [...tiles.value]
  }
}

onMounted(shuffleTiles)

const allSolved = computed(() => false) // Only show when all 3 puzzles done in full game

function findPearl() {
  gameStore.collectPearl('pearl_1')
  alert('🔮 恭喜！你找到了第一枚海灵珠！')
}
</script>

<style scoped>
.puzzle-page { min-height: 100vh; background: linear-gradient(180deg, #1a1a2e, #0a3d62 40%, var(--bg) 100%); }
.top-bar { display: flex; align-items: center; justify-content: space-between; padding: 16px; }
.back-btn { background: none; border: none; color: var(--gold); font-size: 16px; cursor: pointer; font-family: 'Noto Sans SC', sans-serif; }
.puzzle-title { color: #fff; font-family: 'Noto Serif SC', serif; font-size: 20px; }
.puzzle-body { padding: 0 16px; }
.scroll-panel { background: rgba(244,228,193,0.12); border: 1px solid rgba(201,169,110,0.3); border-radius: 12px; padding: 20px; margin-bottom: 20px; }
.scroll-panel p { color: rgba(255,255,255,0.9); font-size: 15px; line-height: 2; }
.couplet-line { font-family: 'Noto Serif SC', serif; font-size: 22px !important; text-align: center; letter-spacing: 4px; }
.blank { color: var(--gold); border-bottom: 2px solid var(--gold); padding: 0 8px; min-width: 30px; display: inline-block; text-align: center; }
.blank.filled { border-bottom-color: transparent; }
.song-text { text-align: center; font-size: 18px !important; color: var(--gold) !important; margin-bottom: 8px; }
.song-lyric { font-family: 'Noto Serif SC', serif; text-align: center; font-size: 18px !important; letter-spacing: 2px; }
.options { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; margin-bottom: 16px; }
.opt-btn { padding: 14px; border: 1px solid rgba(201,169,110,0.5); border-radius: 12px; background: rgba(255,255,255,0.08); color: #fff; font-size: 20px; cursor: pointer; font-family: 'Noto Serif SC', serif; transition: all 0.2s; }
.opt-btn:active { transform: scale(0.95); }
.opt-btn.correct { background: rgba(46,139,87,0.4); border-color: #2e8b57; color: #90ee90; }
.opt-btn.wrong { background: rgba(231,76,60,0.3); border-color: #e74c3c; color: #ff9999; }
.opt-btn:disabled { cursor: not-allowed; opacity: 0.7; }
.result { padding: 16px; border-radius: 12px; font-size: 14px; line-height: 1.8; margin-top: 8px; }
.result.success { background: rgba(46,139,87,0.15); border: 1px solid rgba(46,139,87,0.3); color: #90ee90; }
.result.fail { background: rgba(231,76,60,0.1); border: 1px solid rgba(231,76,60,0.3); color: #ff9999; }
.retry-btn { margin-top: 10px; padding: 8px 20px; border: 1px solid var(--gold); border-radius: 16px; background: transparent; color: var(--gold); cursor: pointer; font-size: 14px; }
.jigsaw-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 4px; max-width: 240px; margin: 0 auto; }
.jigsaw-tile { aspect-ratio: 1; display: flex; align-items: center; justify-content: center; background: rgba(201,169,110,0.2); border: 1px solid rgba(201,169,110,0.4); border-radius: 8px; font-size: 24px; color: #fff; font-family: 'Noto Serif SC', serif; cursor: pointer; transition: all 0.15s; }
.jigsaw-tile.empty { background: transparent; border-color: transparent; }
.jigsaw-tile.correct { background: rgba(46,139,87,0.3); border-color: #2e8b57; }
.jigsaw-tile:active { transform: scale(0.9); }
.final-area { padding: 24px 16px; text-align: center; }
.btn-gold { width: 100%; padding: 14px; border: none; border-radius: 24px; background: linear-gradient(135deg, var(--gold), #a8854a); color: #fff; font-size: 18px; cursor: pointer; font-family: 'Noto Serif SC', serif; letter-spacing: 4px; }
</style>
