import { defineStore } from 'pinia'
import { ref } from 'vue'
import { api } from '../api'

export const useUserStore = defineStore('user', () => {
  const token = ref(localStorage.getItem('xs_token') || '')
  const userId = ref(localStorage.getItem('xs_userId') || '')
  const nickname = ref(localStorage.getItem('xs_nickname') || '')
  const isLoggedIn = ref(!!token.value)

  async function register(username, nick) {
    const res = await api.register(username, nick)
    if (res.token) {
      token.value = res.token
      userId.value = res.userId
      nickname.value = res.nickname
      isLoggedIn.value = true
      localStorage.setItem('xs_token', res.token)
      localStorage.setItem('xs_userId', res.userId)
      localStorage.setItem('xs_nickname', res.nickname)
    }
    return res
  }

  async function login(username) {
    const res = await api.login(username)
    if (res.token) {
      token.value = res.token
      userId.value = res.userId
      nickname.value = res.nickname
      isLoggedIn.value = true
      localStorage.setItem('xs_token', res.token)
      localStorage.setItem('xs_userId', res.userId)
      localStorage.setItem('xs_nickname', res.nickname)
    }
    return res
  }

  function logout() {
    token.value = ''
    userId.value = ''
    nickname.value = ''
    isLoggedIn.value = false
    localStorage.removeItem('xs_token')
    localStorage.removeItem('xs_userId')
    localStorage.removeItem('xs_nickname')
  }

  return { token, userId, nickname, isLoggedIn, register, login, logout }
})
