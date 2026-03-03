import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { ShaderPass } from 'three/addons/postprocessing/ShaderPass.js';

// ============================================================
// DATA
// ============================================================
const SCENES = [
  {
    id: 'village', name: '古村入口', img: 'img/village.png',
    npcs: [
      { id: 'scholar', name: '白衣书生', img: 'img/npc/scholar.png', x: 25, y: 45 }
    ]
  },
  {
    id: 'teahouse', name: '清风茶馆', img: 'img/scene/teahouse.png',
    npcs: [
      { id: 'teamaster', name: '陈掌柜', img: 'img/npc/teamaster.png', x: 55, y: 50 }
    ]
  },
  {
    id: 'bamboo', name: '竹林小径', img: 'img/scene/bamboo.png',
    npcs: [
      { id: 'lady', name: '林姑娘', img: 'img/npc/lady.png', x: 70, y: 48 }
    ]
  },
  {
    id: 'dock', name: '江边渡口', img: 'img/scene/dock.png',
    npcs: [
      { id: 'fisherman', name: '老渔翁', img: 'img/npc/fisherman.png', x: 35, y: 52 }
    ]
  }
];

const DIALOGUES = {
  scholar: [
    {
      id: 'intro',
      text: '客官有礼了。在下姓苏，游学至此，被这古村的山水所吸引，便留了下来。',
      choices: [
        { text: '这里有什么好玩的地方吗？', next: 'recommend' },
        { text: '你手里拿的是什么书？', next: 'book' }
      ]
    },
    {
      id: 'recommend',
      text: '此地妙处颇多。村口往东，有一间清风茶馆，陈掌柜的手艺堪称一绝。若往北走，竹林深处常有仙鹤出没，意境非凡。',
      choices: [
        { text: '茶馆在哪里？我想去看看。', next: 'tea_quest', action: 'startQuest_tea' },
        { text: '谢谢指点。', next: null }
      ]
    },
    {
      id: 'book',
      text: '这是一本《江南水乡志》，记载了此地千年的风物人情。你若感兴趣，我可以送你一本拓印。',
      choices: [
        { text: '那太好了，谢谢！', next: null, action: 'getItem_book' },
        { text: '改天再说吧。', next: null }
      ]
    },
    {
      id: 'tea_quest',
      text: '沿着石板路往东走，过了那座石拱桥便到了。陈掌柜为人热情，你只需说是苏某介绍的，他定会拿出好茶招待。',
      choices: [
        { text: '这就去！', next: null }
      ]
    }
  ],
  teamaster: [
    {
      id: 'intro',
      text: '哟，来客了！快请坐请坐。本店的龙井是今年明前新茶，要不要来一壶尝尝？',
      choices: [
        { text: '是苏书生介绍我来的。', next: 'from_scholar', condition: 'quest_tea' },
        { text: '来一壶好茶。', next: 'serve_tea' },
        { text: '这茶馆有什么故事吗？', next: 'story' }
      ]
    },
    {
      id: 'from_scholar',
      text: '哈哈，苏公子介绍来的贵客！那可得拿出压箱底的好货。这壶"碧螺春"是我珍藏多年的，今日便宜你了！',
      choices: [
        { text: '多谢掌柜！', next: null, action: 'getItem_tea,completeQuest_tea' }
      ]
    },
    {
      id: 'serve_tea',
      text: '好嘞！这壶龙井，水是山泉水，火候刚刚好。你品，你细品……',
      choices: [
        { text: '果然好茶！', next: 'good_tea' },
        { text: '能教我泡茶吗？', next: 'teach' }
      ]
    },
    {
      id: 'good_tea',
      text: '识货！这茶叶是我亲自去西湖边采的。对了，你若往北走，竹林里有位林姑娘，她画的水墨画堪称一绝，值得一看。',
      choices: [
        { text: '好，我去看看。', next: null, action: 'startQuest_painting' },
        { text: '谢谢掌柜。', next: null }
      ]
    },
    {
      id: 'teach',
      text: '泡茶讲究"凤凰三点头"——提壶高冲，让茶叶在水中翻滚舒展。水温八十度为宜，太烫则苦，太凉则寡。',
      choices: [
        { text: '受教了！', next: null, action: 'getItem_teaskill' }
      ]
    },
    {
      id: 'story',
      text: '这茶馆啊，传了三代了。我爷爷那辈就在这儿卖茶。当年乾隆下江南，据说还在这喝过一碗呢——当然，这事儿真假难辨，哈哈！',
      choices: [
        { text: '哈哈，好故事。', next: null }
      ]
    }
  ],
  lady: [
    {
      id: 'intro',
      text: '……你是来看画的吗？这片竹林的光影变幻莫测，我正在试着捕捉晨雾中竹影的神韵。',
      choices: [
        { text: '陈掌柜说你画得很好。', next: 'from_tea', condition: 'quest_painting' },
        { text: '可以看看你的画吗？', next: 'show_painting' },
        { text: '这里真安静。', next: 'quiet' }
      ]
    },
    {
      id: 'from_tea',
      text: '陈叔总是夸我……不过这幅《竹林晨雾》确实是我最满意的作品。你若喜欢，我可以送你一幅小品。',
      choices: [
        { text: '真的吗？太感谢了！', next: null, action: 'getItem_painting,completeQuest_painting' }
      ]
    },
    {
      id: 'show_painting',
      text: '这幅还没画完呢……水墨画讲究"意在笔先"，落笔之前，心中要有整片竹林的气韵。留白之处，便是风过竹梢的声音。',
      choices: [
        { text: '说得真好，像诗一样。', next: 'poetry' },
        { text: '你学画多久了？', next: 'learn' }
      ]
    },
    {
      id: 'poetry',
      text: '你倒是懂得欣赏。对了，江边渡口有位老渔翁，他虽是打鱼的，却写得一手好诗。你若有空，不妨去拜访。',
      choices: [
        { text: '好，我去看看。', next: null, action: 'startQuest_poem' }
      ]
    },
    {
      id: 'learn',
      text: '从小跟着外祖父学的，算起来也有十五年了。外祖父说，画山水不是画山水，是画心中的山水。',
      choices: [
        { text: '令外祖父一定是位大家。', next: null }
      ]
    },
    {
      id: 'quiet',
      text: '嗯，这是我最喜欢这里的原因。清晨的竹林，只有鸟鸣和风声。在这里作画，心特别静。',
      choices: [
        { text: '确实是个好地方。', next: null }
      ]
    }
  ],
  fisherman: [
    {
      id: 'intro',
      text: '哈哈，又有年轻人来了。坐吧坐吧，看看这江面，多开阔。老夫在这钓了四十年鱼，看了四十年日落。',
      choices: [
        { text: '林姑娘说您会写诗？', next: 'from_lady', condition: 'quest_poem' },
        { text: '今天钓到鱼了吗？', next: 'fishing' },
        { text: '这江叫什么名字？', next: 'river' }
      ]
    },
    {
      id: 'from_lady',
      text: '那丫头又说我闲话了。老夫不过是打油诗罢了……不过既然你来了，送你一首：\n\n「一竿斜照里，万事不关心。\n　水墨江南色，悠然见古今。」',
      choices: [
        { text: '好诗！请受晚辈一拜。', next: null, action: 'getItem_poem,completeQuest_poem' }
      ]
    },
    {
      id: 'fishing',
      text: '钓鱼嘛，讲究的是一个"等"字。鱼来不来不重要，重要的是这份闲适。就像人生，急不得。',
      choices: [
        { text: '老人家说得有道理。', next: 'wisdom' },
        { text: '那您不着急吃饭吗？', next: 'funny' }
      ]
    },
    {
      id: 'wisdom',
      text: '年轻人能坐下来听老头子唠叨，不错不错。这古村虽小，却藏着不少故事。你慢慢走，慢慢看，会有收获的。',
      choices: [
        { text: '谢谢老人家。', next: null }
      ]
    },
    {
      id: 'funny',
      text: '哈哈哈！不急不急，老伴在家煮着粥呢。再说了，就算钓不到鱼，这江风也值了。',
      choices: [
        { text: '哈哈，您真豁达。', next: null }
      ]
    },
    {
      id: 'river',
      text: '这条江啊，叫"墨溪"。传说古时候有位大画家在此洗笔，墨汁染了整条溪水，从此这水便带着淡淡的墨色。你仔细看，是不是有点发青？',
      choices: [
        { text: '还真是！好神奇。', next: null },
        { text: '这传说真有意思。', next: null }
      ]
    }
  ]
};

const QUESTS = {
  tea: { name: '清风问茶', desc: '前往清风茶馆，品尝陈掌柜的好茶', reward: '🍵 碧螺春', scene: 'teahouse' },
  painting: { name: '竹林寻画', desc: '前往竹林拜访林姑娘，欣赏她的水墨画', reward: '🎨 竹林晨雾图', scene: 'bamboo' },
  poem: { name: '渡口听诗', desc: '前往江边渡口，聆听老渔翁的诗句', reward: '📜 渔翁诗', scene: 'dock' }
};

const ITEMS = {
  book: { name: '江南水乡志', icon: '📖' },
  tea: { name: '碧螺春', icon: '🍵' },
  teaskill: { name: '泡茶心得', icon: '🫖' },
  painting: { name: '竹林晨雾图', icon: '🎨' },
  poem: { name: '渔翁诗', icon: '📜' }
};

// ============================================================
// GAME STATE
// ============================================================
const state = {
  currentScene: 0,
  targetScene: 0,
  transitioning: false,
  transitionProgress: 1,
  activeQuests: {},      // quest_id: true
  completedQuests: {},
  inventory: [],
  dialogueActive: false,
  currentNPC: null,
  currentDialogueNode: null,
  mouseX: 0.5, mouseY: 0.5,
  time: 0
};

// ============================================================
// THREE.JS RENDERER
// ============================================================
const canvas = document.getElementById('canvas');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true });
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));

const scene = new THREE.Scene();
const camera = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);

// Load textures
const loader = new THREE.TextureLoader();
const textures = [];
const loadFill = document.getElementById('load-fill');
let loadCount = 0;
const totalLoad = SCENES.length + 1;

function onLoad() {
  loadCount++;
  loadFill.style.width = (loadCount / totalLoad * 100) + '%';
  if (loadCount >= totalLoad) {
    setTimeout(() => document.getElementById('loading').classList.add('fade'), 400);
    setTimeout(() => { document.getElementById('loading').style.display = 'none'; }, 1600);
  }
}

const paperTex = await new Promise(r => loader.load('img/paper.png', t => { onLoad(); r(t); }));
paperTex.wrapS = paperTex.wrapT = THREE.RepeatWrapping;

for (const s of SCENES) {
  const tex = await new Promise(r => loader.load(s.img, t => { onLoad(); r(t); }));
  textures.push(tex);
}

// Ink Shader
const inkMat = new THREE.ShaderMaterial({
  uniforms: {
    uTex0: { value: textures[0] },
    uTex1: { value: textures[0] },
    uPaper: { value: paperTex },
    uProgress: { value: 0 },
    uTime: { value: 0 },
    uMouse: { value: new THREE.Vector2(0.5, 0.5) },
    uRes: { value: new THREE.Vector2(window.innerWidth, window.innerHeight) },
    uDark: { value: 0 }
  },
  vertexShader: `varying vec2 vUv; void main(){ vUv=uv; gl_Position=vec4(position,1.0); }`,
  fragmentShader: `
    precision highp float;
    uniform sampler2D uTex0, uTex1, uPaper;
    uniform float uProgress, uTime, uDark;
    uniform vec2 uMouse, uRes;
    varying vec2 vUv;

    vec3 mod289(vec3 x){return x-floor(x*(1.0/289.0))*289.0;}
    vec2 mod289(vec2 x){return x-floor(x*(1.0/289.0))*289.0;}
    vec3 permute(vec3 x){return mod289(((x*34.0)+1.0)*x);}
    float snoise(vec2 v){
      const vec4 C=vec4(0.211324865405187,0.366025403784439,-0.577350269189626,0.024390243902439);
      vec2 i=floor(v+dot(v,C.yy)); vec2 x0=v-i+dot(i,C.xx);
      vec2 i1=(x0.x>x0.y)?vec2(1,0):vec2(0,1);
      vec4 x12=x0.xyxy+C.xxzz; x12.xy-=i1; i=mod289(i);
      vec3 p=permute(permute(i.y+vec3(0,i1.y,1))+i.x+vec3(0,i1.x,1));
      vec3 m=max(0.5-vec3(dot(x0,x0),dot(x12.xy,x12.xy),dot(x12.zw,x12.zw)),0.0);
      m=m*m; m=m*m;
      vec3 x=2.0*fract(p*C.www)-1.0; vec3 h=abs(x)-0.5;
      vec3 ox=floor(x+0.5); vec3 a0=x-ox;
      m*=1.79284291400159-0.85373472095314*(a0*a0+h*h);
      vec3 g; g.x=a0.x*x0.x+h.x*x0.y; g.yz=a0.yz*x12.xz+h.yz*x12.yw;
      return 130.0*dot(m,g);
    }

    vec3 inkWash(vec3 c, vec2 uv){
      float l=dot(c,vec3(0.299,0.587,0.114));
      vec3 d=vec3(0.08,0.06,0.05), m=vec3(0.35,0.30,0.25);
      vec3 li=vec3(0.85,0.82,0.78), w=vec3(0.96,0.93,0.88);
      vec3 ink = l<0.3 ? mix(d,m,l/0.3) : l<0.6 ? mix(m,li,(l-0.3)/0.3) : mix(li,w,(l-0.6)/0.4);
      return mix(ink, c*0.7+0.3, 0.15);
    }

    void main(){
      vec2 uv=vUv;
      vec2 mo=(uMouse-0.5)*0.02;
      float n=snoise(uv*3.0+uTime*0.05)*0.008;
      vec3 c0=inkWash(texture2D(uTex0,uv+mo+n).rgb, uv);
      vec3 c1=inkWash(texture2D(uTex1,uv+mo*0.5+n).rgb, uv);
      float dis=snoise(uv*4.0+vec2(uTime*0.1,0))*0.5+0.5;
      float edge=smoothstep(uProgress-0.08,uProgress+0.08,dis);
      vec3 c=mix(c0,c1,edge);
      vec3 paper=texture2D(uPaper,uv*2.0).rgb;
      c=c*(0.85+paper*0.15);
      float vig=1.0-smoothstep(0.4,1.2,length(uv-0.5)*1.4);
      c*=vig*0.3+0.7;
      c+=snoise(uv*1.5+uTime*0.02)*0.05;
      float eb=smoothstep(0.0,0.15,uv.x)*smoothstep(0.0,0.15,1.0-uv.x);
      eb*=smoothstep(0.0,0.15,uv.y)*smoothstep(0.0,0.15,1.0-uv.y);
      c*=eb*0.4+0.6;
      c=mix(c, c*0.5, uDark);
      gl_FragColor=vec4(c,1.0);
    }
  `
});

const quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), inkMat);
scene.add(quad);

// Post processing
const composer = new EffectComposer(renderer);
composer.addPass(new RenderPass(scene, camera));
const edgePass = new ShaderPass({
  uniforms: {
    tDiffuse: { value: null },
    uRes: { value: new THREE.Vector2(window.innerWidth, window.innerHeight) },
    uTime: { value: 0 }
  },
  vertexShader: `varying vec2 vUv; void main(){ vUv=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0); }`,
  fragmentShader: `
    precision highp float;
    uniform sampler2D tDiffuse; uniform vec2 uRes; uniform float uTime;
    varying vec2 vUv;
    void main(){
      vec2 t=1.0/uRes; vec3 c=texture2D(tDiffuse,vUv).rgb;
      float tl=dot(texture2D(tDiffuse,vUv+vec2(-t.x,t.y)).rgb,vec3(.299,.587,.114));
      float tr=dot(texture2D(tDiffuse,vUv+vec2(t.x,t.y)).rgb,vec3(.299,.587,.114));
      float bl=dot(texture2D(tDiffuse,vUv+vec2(-t.x,-t.y)).rgb,vec3(.299,.587,.114));
      float br=dot(texture2D(tDiffuse,vUv+vec2(t.x,-t.y)).rgb,vec3(.299,.587,.114));
      float tC=dot(texture2D(tDiffuse,vUv+vec2(0,t.y)).rgb,vec3(.299,.587,.114));
      float bC=dot(texture2D(tDiffuse,vUv+vec2(0,-t.y)).rgb,vec3(.299,.587,.114));
      float lC=dot(texture2D(tDiffuse,vUv+vec2(-t.x,0)).rgb,vec3(.299,.587,.114));
      float rC=dot(texture2D(tDiffuse,vUv+vec2(t.x,0)).rgb,vec3(.299,.587,.114));
      float eH=-tl-2.0*tC-tr+bl+2.0*bC+br;
      float eV=-tl-2.0*lC-bl+tr+2.0*rC+br;
      float e=smoothstep(0.02,0.12,sqrt(eH*eH+eV*eV));
      c=mix(c,vec3(0.1,0.08,0.06),e*0.3);
      float g=fract(sin(dot(vUv*uTime,vec2(12.9898,78.233)))*43758.5453);
      c+=(g-0.5)*0.015;
      gl_FragColor=vec4(c,1.0);
    }
  `
});
composer.addPass(edgePass);
// ============================================================
// PARTICLE SYSTEM
// ============================================================
const pCanvas = document.getElementById('particles');
const pCtx = pCanvas.getContext('2d');
let pW, pH, particles = [];

function resizeParticles() {
  pW = pCanvas.width = window.innerWidth;
  pH = pCanvas.height = window.innerHeight;
}
resizeParticles();

class Particle {
  constructor() {
    this.reset();
    this.y = Math.random() * pH;
  }
  reset() {
    this.x = Math.random() * pW;
    this.y = -10;
    this.size = Math.random() * 2 + 0.5;
    this.speedY = Math.random() * 0.5 + 0.2;
    this.speedX = (Math.random() - 0.5) * 0.3;
    this.opacity = Math.random() * 0.4 + 0.1;
    this.life = Math.random() * 100 + 100;
  }
  update() {
    this.y += this.speedY;
    this.x += this.speedX + Math.sin(state.time * 0.5 + this.y * 0.01) * 0.2;
    this.life--;
    if (this.y > pH || this.life <= 0) this.reset();
  }
  draw() {
    pCtx.beginPath();
    pCtx.arc(this.x, this.y, this.size, 0, Math.PI * 2);
    pCtx.fillStyle = `rgba(40, 35, 30, ${this.opacity})`;
    pCtx.fill();
  }
}

for (let i = 0; i < 60; i++) particles.push(new Particle());

// ============================================================
// UI SYSTEM
// ============================================================
function renderSceneDots() {
  const container = document.getElementById('scene-dots');
  container.innerHTML = '';
  SCENES.forEach((s, i) => {
    const dot = document.createElement('button');
    dot.className = 'scene-dot' + (i === state.currentScene ? ' active' : '');
    dot.onclick = () => goToScene(i);
    container.appendChild(dot);
  });
}

function renderNPCMarkers() {
  const container = document.getElementById('npc-markers');
  container.innerHTML = '';
  const scene = SCENES[state.currentScene];
  
  scene.npcs.forEach(npc => {
    const el = document.createElement('div');
    el.className = 'npc-marker';
    el.style.left = npc.x + '%';
    el.style.top = npc.y + '%';
    el.style.transform = 'translate(-50%, -50%)';
    
    const hasQuest = Object.entries(QUESTS).some(([k, v]) => 
      v.scene === scene.id && !state.completedQuests[k] && !state.activeQuests[k]
    );
    
    el.innerHTML = `
      <img class="marker-avatar" src="${npc.img}" alt="${npc.name}">
      ${hasQuest ? '<div class="marker-quest-icon">!</div>' : ''}
      <div class="marker-name">${npc.name}</div>
    `;
    
    el.onclick = () => startDialogue(npc);
    container.appendChild(el);
  });
}

function updateLocation() {
  document.getElementById('loc-text').textContent = SCENES[state.currentScene].name;
}

function updateQuestTracker() {
  const active = Object.keys(state.activeQuests);
  const el = document.getElementById('quest-text');
  if (active.length === 0) {
    el.textContent = '与村民交谈，了解古村的故事';
  } else {
    const q = QUESTS[active[0]];
    el.textContent = `【${q.name}】${q.desc}`;
  }
}

function addToInventory(itemId) {
  if (!state.inventory.includes(itemId)) {
    state.inventory.push(itemId);
    renderInventory();
    showNotification(`获得 ${ITEMS[itemId].icon} ${ITEMS[itemId].name}`);
  }
}

function renderInventory() {
  const container = document.getElementById('inventory-bar');
  container.innerHTML = state.inventory.map(id => `
    <div class="inv-item">
      ${ITEMS[id].icon}
      <span class="item-tip">${ITEMS[id].name}</span>
    </div>
  `).join('');
}

function showNotification(text) {
  const n = document.createElement('div');
  n.className = 'notification';
  n.textContent = text;
  document.body.appendChild(n);
  setTimeout(() => n.remove(), 3000);
}

// ============================================================
// DIALOGUE SYSTEM
// ============================================================
function startDialogue(npc) {
  if (state.dialogueActive) return;
  state.dialogueActive = true;
  state.currentNPC = npc;
  state.currentDialogueNode = 'intro';
  
  document.getElementById('dialogue-overlay').classList.remove('hidden');
  inkMat.uniforms.uDark.value = 0.3;
  
  renderDialogue();
}

function renderDialogue() {
  const npc = state.currentNPC;
  const dialogues = DIALOGUES[npc.id];
  const node = dialogues.find(d => d.id === state.currentDialogueNode);
  
  if (!node) {
    closeDialogue();
    return;
  }
  
  document.getElementById('dialogue-portrait-img').src = npc.img;
  document.getElementById('portrait-name').textContent = npc.name;
  
  const textEl = document.getElementById('dialogue-text');
  textEl.innerHTML = '';
  let i = 0;
  const chars = node.text.split('');
  
  function typeChar() {
    if (i < chars.length) {
      const span = document.createElement('span');
      span.className = 'char';
      span.textContent = chars[i];
      span.style.animationDelay = (i * 0.02) + 's';
      textEl.appendChild(span);
      i++;
      setTimeout(typeChar, 25);
    }
  }
  typeChar();
  
  const choicesEl = document.getElementById('dialogue-choices');
  choicesEl.innerHTML = '';
  
  if (node.choices) {
    node.choices.forEach(choice => {
      if (choice.condition && !state.activeQuests[choice.condition]) return;
      
      const btn = document.createElement('button');
      btn.className = 'choice-btn';
      btn.textContent = choice.text;
      btn.onclick = () => selectChoice(choice);
      choicesEl.appendChild(btn);
    });
  }
}

function selectChoice(choice) {
  if (choice.action) {
    const actions = choice.action.split(',');
    actions.forEach(a => executeAction(a));
  }
  
  if (choice.next) {
    state.currentDialogueNode = choice.next;
    renderDialogue();
  } else {
    closeDialogue();
  }
}

function executeAction(action) {
  if (action.startsWith('startQuest_')) {
    const qid = action.replace('startQuest_', '');
    state.activeQuests[qid] = true;
    updateQuestTracker();
    showNotification(`接受任务：${QUESTS[qid].name}`);
  }
  else if (action.startsWith('completeQuest_')) {
    const qid = action.replace('completeQuest_', '');
    delete state.activeQuests[qid];
    state.completedQuests[qid] = true;
    updateQuestTracker();
    
    const q = QUESTS[qid];
    showTaskComplete(q.name, q.desc, q.reward);
  }
  else if (action.startsWith('getItem_')) {
    const item = action.replace('getItem_', '');
    addToInventory(item);
  }
}

function closeDialogue() {
  state.dialogueActive = false;
  state.currentNPC = null;
  state.currentDialogueNode = null;
  document.getElementById('dialogue-overlay').classList.add('hidden');
  inkMat.uniforms.uDark.value = 0;
}

function showTaskComplete(title, desc, reward) {
  const panel = document.getElementById('task-complete');
  document.getElementById('task-title').textContent = '任务完成';
  document.getElementById('task-desc').textContent = `【${title}】${desc}`;
  document.getElementById('task-reward').innerHTML = `奖励：${reward}`;
  panel.classList.remove('hidden');
}

window.closeTaskComplete = function() {
  document.getElementById('task-complete').classList.add('hidden');
};

// ============================================================
// SCENE NAVIGATION
// ============================================================
function goToScene(index) {
  if (index === state.currentScene || state.transitioning || state.dialogueActive) return;
  
  state.targetScene = index;
  state.transitioning = true;
  state.transitionProgress = 0;
  
  inkMat.uniforms.uTex1.value = textures[index];
  
  renderSceneDots();
}

window.nextScene = function() {
  goToScene(Math.min(state.currentScene + 1, SCENES.length - 1));
};

window.prevScene = function() {
  goToScene(Math.max(state.currentScene - 1, 0));
};

// ============================================================
// INPUT & ANIMATION
// ============================================================
window.addEventListener('resize', () => {
  renderer.setSize(window.innerWidth, window.innerHeight);
  composer.setSize(window.innerWidth, window.innerHeight);
  inkMat.uniforms.uRes.value.set(window.innerWidth, window.innerHeight);
  edgePass.uniforms.uRes.value.set(window.innerWidth, window.innerHeight);
  resizeParticles();
});

window.addEventListener('mousemove', e => {
  state.mouseX = e.clientX / window.innerWidth;
  state.mouseY = 1 - e.clientY / window.innerHeight;
});

window.addEventListener('wheel', e => {
  if (state.dialogueActive) return;
  if (e.deltaY > 50) window.nextScene();
  else if (e.deltaY < -50) window.prevScene();
}, { passive: true });

let touchStartX = 0;
window.addEventListener('touchstart', e => { touchStartX = e.touches[0].clientX; });
window.addEventListener('touchend', e => {
  const dx = e.changedTouches[0].clientX - touchStartX;
  if (Math.abs(dx) > 50) {
    dx < 0 ? window.nextScene() : window.prevScene();
  }
});

function animate() {
  requestAnimationFrame(animate);
  state.time += 0.016;
  
  if (state.transitioning) {
    state.transitionProgress += 0.015;
    if (state.transitionProgress >= 1) {
      state.transitionProgress = 1;
      state.transitioning = false;
      state.currentScene = state.targetScene;
      inkMat.uniforms.uTex0.value = textures[state.currentScene];
      inkMat.uniforms.uProgress.value = 0;
      updateLocation();
      renderNPCMarkers();
      renderSceneDots();
    } else {
      inkMat.uniforms.uProgress.value = state.transitionProgress;
    }
  }
  
  inkMat.uniforms.uMouse.value.x += (state.mouseX - inkMat.uniforms.uMouse.value.x) * 0.05;
  inkMat.uniforms.uMouse.value.y += (state.mouseY - inkMat.uniforms.uMouse.value.y) * 0.05;
  inkMat.uniforms.uTime.value = state.time;
  edgePass.uniforms.uTime.value = state.time;
  
  pCtx.clearRect(0, 0, pW, pH);
  particles.forEach(p => { p.update(); p.draw(); });
  
  composer.render();
}

// Init
renderSceneDots();
renderNPCMarkers();
updateLocation();
updateQuestTracker();
animate();