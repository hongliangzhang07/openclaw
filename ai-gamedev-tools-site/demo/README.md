# 文旅 3D 探索游戏 — 项目结构

## 目录架构

```
demo/
├── china-3d.html              # 🌏 入口：3D中国地图（21城市）
│
├── assets/                    # 📦 公共资源
│   ├── js/
│   │   ├── three.min.js       # Three.js r128
│   │   └── GLTFLoader.js      # GLTF模型加载器
│   ├── models/                # 3D模型（GLB格式）
│   │   ├── fox.glb            # 🦊 狐狸
│   │   ├── horse.glb          # 🐴 马
│   │   ├── flamingo.glb       # 🦩 火烈鸟
│   │   ├── parrot.glb         # 🦜 鹦鹉
│   │   ├── soldier.glb        # 🪖 士兵
│   │   └── tokyo.glb          # 🏙️ 东京场景
│   └── img/
│       ├── common/            # 公共图片
│       ├── npc/               # 通用NPC图片
│       └── scene/             # 通用场景图片
│
├── cities/                    # 🏙️ 城市级地图
│   ├── shanghai/
│   │   ├── index.html         # 上海3D地图（陆家嘴/外滩/豫园...）
│   │   └── img/               # 上海图片资源
│   ├── yunnan/
│   │   ├── index.html         # 云南3D地图（6景点+动物）
│   │   └── img/               # 云南图片资源
│   └── anhui/
│       └── index.html         # 安徽3D地图（6景点+徽派建筑）
│
├── scenes/                    # 🎮 景区/街道级场景
│   ├── shanghai/
│   │   └── pearl-tower/
│   │       └── index.html     # 东方明珠内部（4层+电梯+NPC+小游戏）
│   ├── yunnan/
│   │   └── dali/
│   │       ├── index.html     # 大理古城街道（可行走+NPC+任务+背包）
│   │       └── img/           # 大理场景图片
│   └── anhui/
│       └── huangshan/
│           └── index.html     # 黄山登山（地形+收集+小游戏+印章）
│
├── legacy/                    # 📜 旧版2D页面（保留）
│   ├── shanghai.html          # 旧版上海（2D水墨）
│   ├── yunnan.html            # 旧版云南（2D）
│   ├── china-map.html         # 旧版中国地图（2D）
│   ├── npc.html               # NPC demo v1
│   └── npc2.html              # NPC demo v2
│
├── model-test.html            # 🧪 3D模型加载测试页
└── docs/                      # 📄 设计文档
```

## 导航层级

```
中国3D地图 (china-3d.html)
  ├── 上海 (cities/shanghai/)
  │     └── 东方明珠 (scenes/shanghai/pearl-tower/)
  ├── 云南 (cities/yunnan/)
  │     └── 大理古城 (scenes/yunnan/dali/)
  └── 安徽 (cities/anhui/)
        └── 黄山 (scenes/anhui/huangshan/)
```

## 技术栈

- Three.js r128（本地部署，非CDN）
- GLTFLoader（加载 .glb 3D模型）
- 纯原生 JS，无框架依赖
- GLM-Image API 生成场景图片
- nginx 静态部署

## 3D模型来源

| 模型 | 来源 | 协议 | 用途 |
|------|------|------|------|
| fox.glb | Three.js官方示例 | MIT | 山林动物 |
| horse.glb | Three.js官方示例 | MIT | 草原/山脚 |
| flamingo.glb | Three.js官方示例 | MIT | 湖边/水域 |
| parrot.glb | Three.js官方示例 | MIT | 热带/山林 |
| soldier.glb | Three.js官方示例 | MIT | 角色参考 |
| tokyo.glb | Three.js官方示例 | MIT | 城市场景参考 |

## 待扩展城市

北京、成都、西安、杭州、广州、重庆、拉萨、哈尔滨...（共18个待开放）
