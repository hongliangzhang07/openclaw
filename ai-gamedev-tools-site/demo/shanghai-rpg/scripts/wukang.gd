extends Node2D

@onready var bg_texture: TextureRect = $BgTexture
@onready var rift_big: ColorRect = $RiftBig
@onready var rift_glow: ColorRect = $RiftGlow1
@onready var choice_trigger: Area2D = $ChoiceTrigger

var rift_time: float = 0.0
var choice_shown: bool = false

func _ready():
	var bg = load("res://assets/backgrounds/wukang.png")
	if bg:
		bg_texture.texture = bg
	GameState.current_chapter = "finale"
	choice_trigger.body_entered.connect(_on_choice_trigger)
	GameState.choice_made.connect(_on_choice_made)
	_setup_shenyue_finale()
	_setup_fangbo_finale()
	_setup_refugee()
	if not GameState.get_flag("wukang_visited"):
		GameState.set_flag("wukang_visited", true)
		await get_tree().create_timer(0.5).timeout
		var intro: Array = [
			"武康路——梧桐树的叶子在蓝色光芒中飘舞。",
			"巨大的时间裂隙横贯整条街道，像一道撕裂天空的伤口。",
			"空气中弥漫着臭氧的味道，远处传来时空扭曲的嗡鸣声。",
			"[ARIA]时间裂隙能量已达临界值。周围时空结构极不稳定。",
			"[ARIA]检测到沈月华和方伯教授的信号。他们也来了。",
			"（心想：最终决战……说实话我还挺紧张的。深呼吸，深呼吸。）",
		]
		DialogueUI.show_dialogue(intro, "旁白", Color(0.7, 0.8, 1.0))

func _process(delta):
	rift_time += delta
	var alpha = 0.3 + 0.25 * sin(rift_time * 1.8)
	rift_big.color = Color(0.15, 0.35, 1.0, alpha)
	rift_glow.color = Color(0.1, 0.25, 0.8, alpha * 0.3)
	rift_big.offset_left = 550.0 + sin(rift_time) * 8.0
	rift_big.offset_right = 620.0 + sin(rift_time) * 8.0

func _setup_shenyue_finale():
	var npc = $ShenyueFinale
	npc.set_dialogue_stages([
		{"condition": func(): return not choice_shown, "lines": [
			"林远！你终于来了。",
			"（沈月华的眼眶微红，但语气坚定）",
			"我跟踪K先生到了这里。这道裂隙……比我想象的大得多。",
			"方伯教授说，只要把所有碎片投入裂隙，就能修复它。",
			"但K先生想用碎片改写历史。他说2077年的世界已经毁了。",
			"我不懂什么时间物理，但我知道一件事——",
			"每个时代的人都有权利活在自己的时代里。",
			"不管你做什么决定，我都支持你。",
			"（她握了握你的手）别怕。不管结果如何，你不是一个人。",
			"[ARIA]沈月华心率升高，情绪波动明显。她很担心你。",
			"（心想：ARIA你能不能别在这种时候播报别人的心率……）",
		]},
		{"condition": func(): return choice_shown, "lines": [
			"一切都结束了吗？",
			"（她望着天空，裂隙的光芒映在她的眼中）",
			"不管怎样……谢谢你，林远。谢谢你来到1935年。",
		]},
	])

func _setup_fangbo_finale():
	var npc = $FangboFinale
	npc.set_dialogue_stages([
		{"condition": func(): return not choice_shown, "lines": [
			"（方伯教授站在裂隙前，手里拿着一个仪器）",
			"年轻人，你来了。我一直在监测裂隙的能量变化。",
			"情况比我预想的更糟——裂隙正在加速扩张。",
			"如果不在一小时内处理，整个上海都会被卷入时间湍流。",
			"我造成了这一切……是我的实验撕开了时间的裂缝。",
			"（他摘下眼镜，擦了擦眼角）",
			"修复裂隙需要所有碎片的能量。你收集的碎片够了。",
			"但要小心K先生。他的目的和我们不同。",
			"[ARIA]方伯教授的仪器读数显示裂隙能量在指数级增长。时间紧迫。",
			"（心想：一个1935年的物理学家，一个2035年的穿越者，一个2077年的来客……）",
			"（心想：这大概是人类历史上最奇怪的聚会了。）",
		]},
		{"condition": func(): return choice_shown, "lines": [
			"（方伯教授长叹一声）",
			"不管结果如何，这段经历……我会记一辈子。",
			"谢谢你，来自未来的朋友。",
		]},
	])

func _setup_refugee():
	var npc = $Refugee
	npc.set_dialogue_stages([
		{"condition": func(): return true, "lines": [
			"（一个衣衫不整的年轻人蹲在路边，浑身发抖）",
			"你……你也能看到那道光吗？我不是在做梦？",
			"我叫张明，是附近的居民。今天早上出门买菜，就看到了这个。",
			"整条街的人都跑光了，只有我跑不动……腿软了。",
			"那道光里面……我看到了奇怪的东西。高楼、铁鸟、会发光的盒子。",
			"[ARIA]他描述的是现代城市景观。裂隙正在投射其他时间线的影像。",
			"（心想：他看到的大概是2035年的上海……对他来说确实像做梦。）",
			"求求你，不管你是谁，把那道光关掉吧。我想回家。",
		]},
	])

func _on_choice_trigger(body: Node2D):
	if body.is_in_group("player") and not choice_shown:
		choice_shown = true
		_show_finale_dialogue()

func _show_finale_dialogue():
	var lines: Array = [
		"你站在巨大的时间裂隙前，蓝色的光芒照亮了整条武康路。",
		"身后是沈月华和方伯教授，远处K先生的身影若隐若现。",
		"ARIA手环上的碎片开始共振，发出耀眼的光芒。",
		"[ARIA]时间裂隙能量达到临界值。碎片共振已启动。必须立即做出决定。",
		"[ARIA]选项分析：修复=恢复原状，改写=风险极高，摧毁=不可逆。",
		"（心想：这一刻终于来了。三条路，每一条都有代价。）",
		"三条路摆在你面前——",
		"[CHOICE]修复裂隙，恢复时间线|利用裂隙，改写历史|摧毁装置，永封裂隙",
	]
	DialogueUI.show_dialogue(lines, "旁白", Color(0.7, 0.8, 1.0))

func _on_choice_made(index: int):
	match index:
		0: _ending_restore()
		1: _ending_rewrite()
		2: _ending_destroy()

func _ending_restore():
	var lines: Array = [
		"你将收集的时间碎片投入裂隙，ARIA引导能量修复了时空断层。",
		"裂隙缓缓闭合，蓝光渐渐消散。失踪的人们从时间湍流中回归。",
		"方伯教授含泪看着裂隙消失：'谢谢你，年轻人。'",
		"沈月华在笔记本上写下最后一行：'1935年的上海，终于恢复了平静。'",
		"K先生站在远处，沉默地看着这一切。他的身影开始变得透明。",
		"K先生：'你做了正确的选择……也许2077年的问题，应该由2077年的人来解决。'",
		"[ARIA]任务完成。时间线已修复。所有碎片能量已释放。",
		"[ARIA]检测到回程通道正在开启……林远，欢迎回家。",
		"（你最后看了一眼1935年的上海，心中五味杂陈）",
		"（心想：再见了，1935。再见了，沈月华。再见了，方伯教授。）",
		"【结局A · 时间守护者】— 你选择了守护历史的完整。",
	]
	DialogueUI.show_dialogue(lines, "旁白", Color(0.5, 0.8, 1.0))

func _ending_rewrite():
	var lines: Array = [
		"你接受了K先生的提议，将碎片注入裂隙核心，改写时间线。",
		"历史开始重组——你看到无数可能性在眼前闪过。",
		"K先生露出满意的笑容：'新的时代开始了。'",
		"方伯教授绝望地喊道：'不！你不知道你在做什么！'",
		"沈月华试图拉住你，但蓝光已经将你们隔开。",
		"但ARIA发出警告，改写的代价是你自己的时间线也将被重写。",
		"[ARIA]警告：检测到时间悖论。操作者存在将被……",
		"[ARIA]信号中断。系统崩溃。再见，林远。很高兴认识你。",
		"（你感觉自己的记忆开始模糊，像沙子一样从指缝间流走）",
		"（最后一个念头：如果重来一次，我还会做同样的选择吗？）",
		"【结局B · 时间改写者】— 你改变了历史，但也失去了自己。",
	]
	DialogueUI.show_dialogue(lines, "旁白", Color(1.0, 0.7, 0.3))

func _ending_destroy():
	var lines: Array = [
		"你启动ARIA的过载模式，释放所有能量摧毁了共振装置。",
		"爆炸的冲击波封印了所有裂隙，时间恢复了正常流动。",
		"K先生被冲击波弹飞，消失在蓝光中。他最后说了一句：'可惜了。'",
		"但装置的毁灭也意味着——你再也无法回到2035年。",
		"方伯教授走过来：'对不起，年轻人。是我的实验害了你。'",
		"沈月华走过来：'留下来也不错，我可以教你用这个时代的相机。'",
		"你看着手腕上熄灭的ARIA，微微笑了。",
		"[ARIA]……（微弱的声音）电量……1%……最后一条消息……",
		"[ARIA]林远，这87天是我最充实的运行周期。保重。系统关闭。",
		"（你摘下熄灭的手环，放进口袋。从今天起，你是1935年的人了。）",
		"（心想：也许……这就是最好的结局。）",
		"【结局C · 时间旅人】— 你永远留在了1935年的上海。",
	]
	DialogueUI.show_dialogue(lines, "旁白", Color(0.6, 1.0, 0.6))
