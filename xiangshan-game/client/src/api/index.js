const BASE = import.meta.env.VITE_API_URL || '/game-api'

function getToken() {
  return localStorage.getItem('xs_token') || ''
}

async function request(path, options = {}) {
  const res = await fetch(`${BASE}${path}`, {
    ...options,
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${getToken()}`,
      ...options.headers
    }
  })
  return res.json()
}

export const api = {
  // Auth
  register: (username, nickname) => request('/auth/register', { method: 'POST', body: JSON.stringify({ username, nickname }) }),
  login: (username) => request('/auth/login', { method: 'POST', body: JSON.stringify({ username }) }),
  health: () => request('/health'),

  // Game
  getProgress: () => request('/game/progress'),
  saveProgress: (data) => request('/game/progress', { method: 'POST', body: JSON.stringify(data) }),

  // Collection
  getCollections: () => request('/collection'),
  getCatalog: () => request('/collection/catalog'),
  collect: (itemId, itemType) => request('/collection/collect', { method: 'POST', body: JSON.stringify({ itemId, itemType }) }),

  // AI / NPC
  npcChat: (npcId, message) => request('/ai/npc/chat', { method: 'POST', body: JSON.stringify({ npcId, message }) }),
  getNpcs: () => request('/ai/npcs'),
  getNpcShop: (npcId) => request(`/ai/npc/${npcId}/shop`),

  // Points
  getPoints: () => request('/points'),
  awardPoints: (reason, amount, detail) => request('/points/award', { method: 'POST', body: JSON.stringify({ reason, amount, detail }) }),

  // Shop
  getShops: () => request('/shop'),
  buyItem: (shopId, itemId) => request('/shop/buy', { method: 'POST', body: JSON.stringify({ shopId, itemId }) }),

  // Exchange
  getExchangeProducts: () => request('/exchange/products'),
  redeem: (productId) => request('/exchange/redeem', { method: 'POST', body: JSON.stringify({ productId }) }),
  getExchangeHistory: () => request('/exchange/history'),

  // Checkin
  getCheckinStatus: () => request('/checkin/status'),
  doCheckin: () => request('/checkin', { method: 'POST' }),

  // Image
  genCollectionImage: (itemId, itemType, name, desc) => request('/image/collection', { method: 'POST', body: JSON.stringify({ itemId, itemType, name, desc }) }),
  genSceneImage: (description, size) => request('/image/scene', { method: 'POST', body: JSON.stringify({ description, size }) }),
  getItemImage: (itemId) => request(`/image/item/${itemId}`),
  batchImages: (itemIds) => request('/image/batch', { method: 'POST', body: JSON.stringify({ itemIds }) }),

  // Wall
  getWallNotes: () => request('/wall/notes'),
  postWallNote: (content, nickname) => request('/wall/notes', { method: 'POST', body: JSON.stringify({ content, nickname }) }),
  deleteWallNote: (id) => request(`/wall/notes/${id}`, { method: 'DELETE' }),
}
