const shops = {
  xiabingapo: {
    id: 'xiabingapo',
    name: '虾饼阿婆的小吃铺',
    npcId: 'xiabingapo',
    icon: '👵',
    desc: '古城美食街上飘香四十年的老字号',
    items: [
      { id: 'shop_xiabing', name: '虾饼', price: 10, icon: '🍘', desc: '刚出锅的金黄虾饼，酥脆鲜香', collectId: 'f_xiabing' },
      { id: 'shop_shibing', name: '食饼筒', price: 15, icon: '🌯', desc: '薄饼卷万物，一筒尝百味', collectId: 'f_shibing' },
      { id: 'shop_yuwan', name: '鱼丸', price: 8, icon: '🍡', desc: '手打鱼丸，Q弹鲜美', collectId: 'f_yuwan' },
      { id: 'shop_haixianmian', name: '海鲜面', price: 20, icon: '🍜', desc: '码头鲜味，一碗入魂', collectId: 'f_haixianmian' },
    ]
  },
  chuanzhangahai: {
    id: 'chuanzhangahai',
    name: '船长阿海的渔具店',
    npcId: 'laoyuweng',
    icon: '🎣',
    desc: '老渔翁经营的渔具铺，件件都是好货',
    items: [
      { id: 'shop_yugou', name: '鱼钩', price: 5, icon: '🪝', desc: '锋利的东海鱼钩，百发百中' },
      { id: 'shop_yuwang', name: '渔网', price: 30, icon: '🕸️', desc: '手工编织渔网，结实耐用' },
      { id: 'shop_chuanmo', name: '船模', price: 50, icon: '⛵', desc: '精致的石浦渔船模型，匠心之作' },
      { id: 'shop_luopan', name: '罗盘', price: 100, icon: '🧭', desc: '古铜罗盘，据说能指引海灵珠方向' },
    ]
  },
  miaozhulaochen: {
    id: 'miaozhulaochen',
    name: '庙祝老陈的文创坊',
    npcId: 'miaozhulaochen',
    icon: '🏮',
    desc: '关帝庙旁的文创小店，满是古城记忆',
    items: [
      { id: 'shop_yudeng', name: '鱼灯挂件', price: 20, icon: '🏮', desc: '迷你鱼灯挂件，流光溢彩' },
      { id: 'shop_pinganfu', name: '平安符', price: 15, icon: '🧧', desc: '关帝庙开光平安符，保佑出入平安' },
      { id: 'shop_mingxinpian', name: '古城明信片', price: 10, icon: '🖼️', desc: '手绘石浦古城明信片，水墨风情' },
      { id: 'shop_yugecd', name: '渔歌CD', price: 25, icon: '💿', desc: '象山渔歌号子精选集，非遗传承' },
    ]
  }
};

const exchangeProducts = [
  { id: 'ex_xiabing', name: '象山虾饼 1 份', cost: 100, icon: '🍘', desc: '到石浦古城美食街兑换正宗虾饼一份' },
  { id: 'ex_ticket90', name: '景区门票 9 折券', cost: 200, icon: '🎫', desc: '象山主要景区门票九折优惠券' },
  { id: 'ex_seafood80', name: '海鲜大礼包 8 折券', cost: 500, icon: '🦐', desc: '象山海鲜大礼包八折优惠券' },
  { id: 'ex_tour70', name: '象山两日游套餐 7 折券', cost: 1000, icon: '🏝️', desc: '象山精品两日游套餐七折优惠券' },
];

module.exports = { shops, exchangeProducts };
