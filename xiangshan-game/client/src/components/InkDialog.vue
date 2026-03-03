<template>
  <transition name="slide-up">
    <div v-if="visible" class="ink-dialog-overlay" @click.self="$emit('close')">
      <div class="ink-dialog">
        <div class="scroll-top"></div>
        <div class="dialog-body">
          <div class="npc-header">
            <div class="npc-avatar">{{ npcEmoji }}</div>
            <span class="npc-name">{{ npcName }}</span>
            <button class="shop-btn" @click="$emit('close'); $router.push('/shop')">🏪 商店</button>
          </div>
          <div class="dialog-content">
            <div class="chat-messages" ref="messagesRef">
              <div v-for="(msg, i) in messages" :key="i"
                :class="['chat-msg', msg.role === 'user' ? 'msg-user' : 'msg-npc']">
                <span>{{ msg.content }}</span>
              </div>
              <div v-if="loading" class="chat-msg msg-npc">
                <span class="typing">思索中···</span>
              </div>
              <!-- 奖励弹出 -->
              <transition name="reward-pop">
                <div v-if="showReward" class="reward-toast">
                  <div class="reward-glow"></div>
                  <div class="reward-content">
                    <span v-if="rewardData.item" class="reward-icon">{{ rewardData.item.icon }}</span>
                    <span v-else class="reward-icon">🎉</span>
                    <div class="reward-info">
                      <div v-if="rewardData.item" class="reward-item-name">
                        获得图鉴：{{ rewardData.item.name }}
                        <span class="rarity-tag" :class="'r-'+rewardData.item.rarity">{{ {common:'普通',rare:'稀有',legend:'传说'}[rewardData.item.rarity] }}</span>
                      </div>
                      <div class="reward-points">+{{ rewardData.points }} 积分</div>
                    </div>
                  </div>
                </div>
              </transition>
            </div>
          </div>
          <div v-if="pointsMsg" class="points-hint">{{ pointsMsg }}</div>
          <div class="quick-replies">
            <button v-for="q in quickReplies" :key="q" class="quick-btn" @click="sendQuick(q)">{{ q }}</button>
          </div>
          <div class="input-area">
            <input v-model="inputText" @keyup.enter="send" placeholder="回答NPC的问题..." :disabled="loading" />
            <button @click="send" :disabled="loading || !inputText.trim()">发送</button>
          </div>
        </div>
        <div class="scroll-bottom"></div>
      </div>
    </div>
  </transition>
</template>

<script setup>
import { ref, nextTick, watch, computed } from 'vue'
import { useRouter } from 'vue-router'
import { api } from '../api'
import { useGameStore } from '../stores/game'

const router = useRouter()
const gameStore = useGameStore()

const props = defineProps({
  visible: Boolean,
  npcId: String,
  npcName: String,
  npcEmoji: { type: String, default: '👤' }
})
const emit = defineEmits(['close', 'collect'])

const messages = ref([])
const inputText = ref('')
const loading = ref(false)
const messagesRef = ref(null)
const pointsMsg = ref('')
const showReward = ref(false)
const rewardData = ref({ points: 0, item: null })

// 快捷回复按钮
const quickReplies = computed(() => {
  const replies = {
    laoyuweng: ['你好老渔翁', '给我讲讲象山', '考考我吧'],
    miaozhulaochen: ['参拜关帝', '请出个题', '古城的故事'],
    xiabingapo: ['来份虾饼', '教我做菜', '考考我美食'],
  }
  return replies[props.npcId] || ['你好', '考考我', '讲个故事']
})

watch(() => props.visible, (v) => {
  if (v && messages.value.length === 0) {
    // 首次打开，NPC主动打招呼并提问
    loading.value = true
    initChat()
  }
})

async function initChat() {
  try {
    const res = await api.npcChat(props.npcId, '你好')
    messages.value.push({ role: 'assistant', content: res.reply })
    handleReward(res)
  } catch (e) {
    messages.value.push({ role: 'assistant', content: getGreeting() })
  }
  loading.value = false
  await scrollToBottom()
}

function getGreeting() {
  const greetings = {
    laoyuweng: '哟，年轻人，你也是来寻宝的？老头子我在这石浦港等你很久了……',
    miaozhulaochen: '施主有礼了。关帝庙香火旺盛，施主可是来求签问卦的？',
    xiabingapo: '来来来，先吃块虾饼再说！刚出锅的，香着呢！'
  }
  return greetings[props.npcId] || '你好，旅人。'
}

function sendQuick(text) {
  inputText.value = text
  send()
}

async function send() {
  const text = inputText.value.trim()
  if (!text || loading.value) return
  messages.value.push({ role: 'user', content: text })
  inputText.value = ''
  loading.value = true
  pointsMsg.value = ''
  showReward.value = false
  await scrollToBottom()

  try {
    const res = await api.npcChat(props.npcId, text)
    messages.value.push({ role: 'assistant', content: res.reply })
    handleReward(res)
  } catch (e) {
    messages.value.push({ role: 'assistant', content: '……（风声太大，没听清）' })
  }
  loading.value = false
  await scrollToBottom()
}

function handleReward(res) {
  // 基础对话积分
  if (res.pointsAwarded && !res.reward) {
    pointsMsg.value = `+${res.pointsAwarded} 积分`
    gameStore.points = res.points
    setTimeout(() => { pointsMsg.value = '' }, 2000)
  }

  // 答题奖励
  if (res.reward) {
    rewardData.value = res.reward
    showReward.value = true
    gameStore.points = res.points

    if (res.reward.item) {
      emit('collect', { itemId: res.reward.item.id, itemType: res.reward.item.type, name: res.reward.item.name })
    }

    setTimeout(() => { showReward.value = false }, 4000)
  }
}

async function scrollToBottom() {
  await nextTick()
  if (messagesRef.value) messagesRef.value.scrollTop = messagesRef.value.scrollHeight
}
</script>

<style scoped>
.ink-dialog-overlay {
  position: fixed; inset: 0; background: rgba(26,26,46,0.5);
  display: flex; align-items: flex-end; justify-content: center; z-index: 100;
}
.ink-dialog {
  width: 100%; max-width: 480px;
  background: linear-gradient(to bottom, #f4e4c1, #ede0b8);
  border-top: 3px solid var(--gold);
  border-radius: 16px 16px 0 0;
  max-height: 75vh; display: flex; flex-direction: column;
}
.scroll-top, .scroll-bottom {
  height: 8px;
  background: linear-gradient(90deg, transparent, var(--gold), transparent);
  opacity: 0.5;
}
.dialog-body { flex: 1; display: flex; flex-direction: column; overflow: hidden; padding: 12px 16px; }
.npc-header { display: flex; align-items: center; gap: 8px; margin-bottom: 12px; }
.npc-avatar {
  width: 44px; height: 44px; border-radius: 50%;
  background: var(--sea-deep); display: flex; align-items: center; justify-content: center;
  font-size: 24px; border: 2px solid var(--gold);
}
.npc-name { font-family: 'Noto Serif SC', serif; font-size: 18px; color: var(--ink-dark); font-weight: 700; flex: 1; }
.shop-btn { padding: 4px 12px; border: 1px solid var(--gold); border-radius: 14px; background: rgba(201,169,110,0.15); color: var(--ink-dark); font-size: 12px; cursor: pointer; }
.dialog-content { flex: 1; overflow: hidden; }
.chat-messages { height: 220px; overflow-y: auto; padding: 8px 0; }
.chat-msg {
  margin-bottom: 10px; padding: 10px 14px; border-radius: 14px;
  max-width: 85%; font-size: 14px; line-height: 1.7;
}
.msg-npc { background: rgba(10,61,98,0.1); color: var(--ink-dark); border-bottom-left-radius: 4px; }
.msg-user { background: var(--sea-deep); color: #fff; margin-left: auto; border-bottom-right-radius: 4px; }
.typing { animation: blink 1s infinite; }
@keyframes blink { 50% { opacity: 0.3; } }

/* 奖励弹出 */
.reward-toast {
  margin: 8px 0; padding: 12px 16px; border-radius: 14px;
  background: linear-gradient(135deg, rgba(201,169,110,0.2), rgba(255,215,0,0.15));
  border: 2px solid var(--gold);
  position: relative; overflow: hidden;
  animation: rewardShine 2s ease-in-out infinite;
}
@keyframes rewardShine { 0%,100%{box-shadow:0 0 10px rgba(201,169,110,0.2)} 50%{box-shadow:0 0 25px rgba(201,169,110,0.5)} }
.reward-glow {
  position: absolute; inset: -50%; background: radial-gradient(circle, rgba(255,215,0,0.15) 0%, transparent 70%);
  animation: glowSpin 3s linear infinite;
}
@keyframes glowSpin { 0%{transform:rotate(0)} 100%{transform:rotate(360deg)} }
.reward-content { display: flex; align-items: center; gap: 12px; position: relative; z-index: 1; }
.reward-icon { font-size: 36px; animation: rewardBounce 0.5s ease-out; }
@keyframes rewardBounce { 0%{transform:scale(0) rotate(-20deg)} 60%{transform:scale(1.3) rotate(5deg)} 100%{transform:scale(1) rotate(0)} }
.reward-info { flex: 1; }
.reward-item-name { color: var(--ink-dark); font-size: 14px; font-weight: 700; margin-bottom: 2px; }
.rarity-tag { font-size: 11px; padding: 1px 8px; border-radius: 8px; margin-left: 4px; }
.r-common { background: rgba(138,138,154,0.3); color: #666; }
.r-rare { background: rgba(30,144,255,0.2); color: #1e90ff; }
.r-legend { background: rgba(201,169,110,0.3); color: #8b6914; }
.reward-points { color: #8b6914; font-size: 18px; font-weight: 700; animation: pointsPop 0.4s ease-out 0.3s both; }
@keyframes pointsPop { 0%{transform:scale(0);opacity:0} 60%{transform:scale(1.2)} 100%{transform:scale(1);opacity:1} }

.reward-pop-enter-active { animation: rewardSlideIn 0.4s cubic-bezier(0.34,1.56,0.64,1); }
.reward-pop-leave-active { animation: rewardSlideIn 0.3s ease-in reverse; }
@keyframes rewardSlideIn { 0%{transform:translateY(20px) scale(0.8);opacity:0} 100%{transform:translateY(0) scale(1);opacity:1} }

.points-hint { text-align: center; color: #8b6914; font-size: 14px; font-weight: 700; padding: 4px; animation: pulse 0.5s ease-in-out; }
@keyframes pulse { 0%,100% { transform: scale(1); } 50% { transform: scale(1.2); } }

/* 快捷回复 */
.quick-replies { display: flex; gap: 6px; flex-wrap: wrap; margin: 8px 0; }
.quick-btn {
  padding: 6px 14px; border: 1px solid rgba(10,61,98,0.3); border-radius: 16px;
  background: rgba(10,61,98,0.08); color: var(--ink-dark); font-size: 12px;
  cursor: pointer; transition: all 0.15s; white-space: nowrap;
}
.quick-btn:active { transform: scale(0.95); background: rgba(10,61,98,0.15); }

.input-area { display: flex; gap: 8px; margin-top: 8px; }
.input-area input {
  flex: 1; padding: 10px 14px; border: 1px solid var(--gold); border-radius: 20px;
  background: rgba(255,255,255,0.7); font-size: 14px; outline: none;
  font-family: 'Noto Sans SC', sans-serif;
}
.input-area input:focus { border-color: var(--sea-deep); }
.input-area button {
  padding: 10px 20px; border: none; border-radius: 20px;
  background: linear-gradient(135deg, var(--gold), #a8854a); color: #fff;
  font-size: 14px; cursor: pointer; font-family: 'Noto Sans SC', sans-serif;
}
.input-area button:disabled { opacity: 0.5; cursor: not-allowed; }

.slide-up-enter-active { animation: slideUp 0.3s ease-out; }
.slide-up-leave-active { animation: slideUp 0.2s ease-in reverse; }
@keyframes slideUp { 0%{transform:translateY(100%)} 100%{transform:translateY(0)} }
</style>
