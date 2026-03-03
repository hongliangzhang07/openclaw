<template>
  <div class="app-container">
    <div v-if="userStore.isLoggedIn && showTopBar" class="global-top-bar">
      <div class="points-display" @click="$router.push('/exchange')">💰 {{ gameStore.points }}</div>
    </div>
    <transition name="float-up">
      <div v-if="gameStore.pointsAnim" :key="gameStore.pointsAnim.id" class="points-float">
        +{{ gameStore.pointsAnim.amount }} 积分
      </div>
    </transition>
    <router-view v-slot="{ Component }">
      <transition name="fade" mode="out-in">
        <component :is="Component" />
      </transition>
    </router-view>
  </div>
</template>

<script setup>
import { computed, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import { useUserStore } from './stores/user'
import { useGameStore } from './stores/game'

const route = useRoute()
const userStore = useUserStore()
const gameStore = useGameStore()

const showTopBar = computed(() => route.path !== '/')

onMounted(() => {
  if (userStore.isLoggedIn) {
    gameStore.loadPoints()
  }
})
</script>

<style>
.app-container {
  max-width: 480px;
  margin: 0 auto;
  min-height: 100vh;
  position: relative;
  overflow: hidden;
  background: var(--bg);
}
.global-top-bar {
  position: fixed;
  top: 8px;
  right: calc(50% - 230px);
  z-index: 150;
}
.points-display {
  background: linear-gradient(135deg, rgba(201,169,110,0.9), rgba(168,133,74,0.9));
  color: #fff;
  padding: 6px 16px;
  border-radius: 20px;
  font-size: 14px;
  font-weight: 700;
  cursor: pointer;
  backdrop-filter: blur(10px);
  box-shadow: 0 2px 10px rgba(0,0,0,0.3);
}
.points-float {
  position: fixed;
  top: 50px;
  left: 50%;
  transform: translateX(-50%);
  background: linear-gradient(135deg, #c9a96e, #a8854a);
  color: #fff;
  padding: 8px 24px;
  border-radius: 20px;
  font-size: 16px;
  font-weight: 700;
  z-index: 200;
  box-shadow: 0 4px 20px rgba(201,169,110,0.5);
  pointer-events: none;
}
.float-up-enter-active { animation: floatUp 2s ease-out; }
.float-up-leave-active { display: none; }
@keyframes floatUp {
  0% { opacity: 1; transform: translateX(-50%) translateY(0); }
  70% { opacity: 1; }
  100% { opacity: 0; transform: translateX(-50%) translateY(-60px); }
}
</style>
