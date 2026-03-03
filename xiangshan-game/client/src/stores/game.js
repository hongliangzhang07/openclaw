import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { api } from '../api'

export const useGameStore = defineStore('game', () => {
  const currentChapter = ref(1)
  const chapterProgress = ref({})
  const pearlsCollected = ref([])
  const flags = ref({})
  const collections = ref([])
  const points = ref(0)
  const pointsAnim = ref(null) // { amount, id } for floating animation

  async function loadProgress() {
    const res = await api.getProgress()
    if (res.currentChapter != null) {
      currentChapter.value = res.currentChapter
      chapterProgress.value = res.chapterProgress || {}
      pearlsCollected.value = res.pearlsCollected || []
      flags.value = res.flags || {}
    }
  }

  async function saveProgress() {
    await api.saveProgress({
      currentChapter: currentChapter.value,
      chapterProgress: chapterProgress.value,
      pearlsCollected: pearlsCollected.value,
      flags: flags.value
    })
  }

  function setFlag(key, value) {
    flags.value[key] = value
    saveProgress()
  }

  function collectPearl(id) {
    if (!pearlsCollected.value.includes(id)) {
      pearlsCollected.value.push(id)
      saveProgress()
    }
  }

  async function loadCollections() {
    const res = await api.getCollections()
    collections.value = res.items || []
  }

  async function collectItem(itemId, itemType) {
    const res = await api.collect(itemId, itemType)
    if (res.success) {
      await loadCollections()
      if (res.points != null) points.value = res.points
      if (res.pointsAwarded) showPointsAnim(res.pointsAwarded)
    }
    return res
  }

  async function loadPoints() {
    const res = await api.getPoints()
    points.value = res.points || 0
  }

  function showPointsAnim(amount) {
    pointsAnim.value = { amount, id: Date.now() }
    setTimeout(() => { pointsAnim.value = null }, 2000)
  }

  async function awardPoints(reason, amount, detail) {
    const res = await api.awardPoints(reason, amount, detail)
    if (res.points != null) points.value = res.points
    if (res.awarded) showPointsAnim(res.awarded)
    return res
  }

  const collectedCount = computed(() => collections.value.length)

  return {
    currentChapter, chapterProgress, pearlsCollected, flags, collections,
    points, pointsAnim, collectedCount,
    loadProgress, saveProgress, setFlag, collectPearl,
    loadCollections, collectItem, loadPoints, awardPoints, showPointsAnim
  }
})
