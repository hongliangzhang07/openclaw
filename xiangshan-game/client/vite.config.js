import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

export default defineConfig({
  plugins: [vue()],
  base: '/game/',
  server: {
    proxy: {
      '/game-api': {
        target: 'http://127.0.0.1:3001',
        rewrite: (path) => path.replace(/^\/game-api/, '/api')
      }
    }
  }
})
