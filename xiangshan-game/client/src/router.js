import { createRouter, createWebHashHistory } from 'vue-router'

const routes = [
  { path: '/', name: 'Home', component: () => import('./pages/Home.vue') },
  { path: '/game', name: 'Game', component: () => import('./pages/Game.vue') },
  { path: '/collection', name: 'Collection', component: () => import('./pages/Collection.vue') },
  { path: '/puzzle/:type', name: 'Puzzle', component: () => import('./pages/Puzzle.vue') },
  { path: '/minigame/:type', name: 'MiniGame', component: () => import('./pages/MiniGame.vue') },
  { path: '/shop', name: 'Shop', component: () => import('./pages/Shop.vue') },
  { path: '/exchange', name: 'Exchange', component: () => import('./pages/Exchange.vue') },
  { path: '/checkin', name: 'Checkin', component: () => import('./pages/Checkin.vue') },
  { path: '/wall', name: 'Wall', component: () => import('./pages/Wall.vue') },
]

export default createRouter({
  history: createWebHashHistory(),
  routes
})
