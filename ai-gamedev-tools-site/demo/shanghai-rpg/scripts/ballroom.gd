extends Node2D

@onready var crystal_item: Area2D = $CrystalItem
@onready var bg_texture: TextureRect = $BgTexture

func _ready():
	var bg = load("res://assets/backgrounds/ballroom.png")
	if bg:
		bg_texture.texture = bg

	# Crystal pickup
	if GameState.has_item("crystal"):
		crystal_item.queue_free()
	else:
		crystal_item.body_entered.connect(_on_crystal_body_entered)

	_setup_singer()
	_setup_bartender()
	_setup_dancer()
	_setup_charge_station()

	# First visit
	if not GameState.get_flag("ballroom_visited"):
		GameState.set_flag("ballroom_visited", true)
		await get_tree().create_timer(0.5).timeout
		var intro: Array = [
			"百乐门舞厅——1935年上海最奢华的娱乐场所。",
			"爵士乐从舞台上飘来，水晶吊灯折射出迷离的光芒。",
			"（心想：这地方要是开到2035年，一杯鸡尾酒怕是要500块……）",
			"[ARIA]检测到时间异常波动，源头在舞池中央区域。",
		]
		DialogueUI.show_dialogue(intro, "旁白", Color(0.7, 0.8, 1.0))

func _on_crystal_body_entered(body: Node2D):
	if body.is_in_group("player"):
		GameState.add_item({
			"id": "crystal",
			"name": "时间碎片·百乐门",
			"desc": "在舞池中央发现的时间碎片",
			"icon": "res://assets/items/crystal.png"
		})
		GameState.collected_fragments += 1
		crystal_item.queue_free()
		var lines: Array = [
			"[ARIA]时间碎片已收集。碎片总数：" + str(GameState.collected_fragments),
			"[ARIA]碎片散发的能量与失踪事件的时空扭曲频率一致。",
			"（这就是让人凭空消失的东西？看起来像个发光的水晶球……）",
		]
		DialogueUI.show_dialogue(lines, "ARIA", Color(0.3, 0.6, 1.0))

func _setup_singer():
	var npc = $Singer
	npc.set_dialogue_stages([
		{
			"condition": func(): return not GameState.get_flag("talked_singer"),
			"lines": [
				"欢迎来到百乐门，今晚的爵士之夜可热闹了~",
				"（她的歌声带着一丝忧郁）",
				"你问失踪的人？上周有个洋行买办在舞池中央突然消失了。",
				"当时我正在唱《夜上海》，唱到一半灯光闪了一下——",
				"等大家回过神来，人就不见了。只剩下地上一滩蓝色的光。",
				"舞池那边地上好像还留着什么发光的东西，你去看看？",
				"（她压低声音）还有件怪事……消失之前，那个买办说他看到了'未来'。",
				"[ARIA]'看到未来'——可能是时间裂隙导致的时空视觉重叠。",
			]
		},
		{
			"condition": func(): return GameState.get_flag("talked_singer") and not GameState.has_item("crystal"),
			"lines": [
				"舞池中央那个发光的东西还在呢，你不去看看吗？",
				"我可不敢碰，万一我也消失了，今晚的演出谁来唱？",
				"（她笑了笑）开玩笑的。不过说真的，那东西让我发毛。",
			]
		},
		{
			"condition": func(): return GameState.has_item("crystal"),
			"lines": [
				"你把那个发光的东西拿走了？太好了，我终于能安心唱歌了。",
				"对了，刚才有个穿黑衣服的男人来过，问了很多关于失踪案的事。",
				"他的眼神很冷，说话带着一种……怎么说呢，像是从很远的地方来的感觉。",
				"（K先生？他也在调查百乐门？）",
				"他往法租界小巷那边去了。你要小心。",
			]
		},
	])
	npc.interact_callback = func(_p):
		if not GameState.get_flag("talked_singer"):
			GameState.set_flag("talked_singer", true)
		npc.interact_callback = Callable()
		npc.interact(_p)

func _setup_bartender():
	var npc = $Bartender
	npc.set_dialogue_stages([
		{
			"condition": func(): return not GameState.get_flag("talked_bartender"),
			"lines": [
				"来一杯？哦，你不是来喝酒的。",
				"（调酒师一边擦杯子一边打量你）",
				"你这身打扮……挺新潮的。从哪儿来的？",
				"（你含糊其辞）呃……从很远的地方。",
				"哈，神秘人。行吧，我也不多问。",
				"不过我跟你说，最近这舞厅不太平。",
				"除了失踪案，我还注意到一件事——",
				"每次出事之前，舞厅的钟都会走快整整一个小时。",
				"一个小时！你说邪不邪门？",
				"[ARIA]时间加速现象——裂隙附近的典型时空扭曲特征。",
			]
		},
		{
			"condition": func(): return GameState.get_flag("talked_bartender"),
			"lines": [
				"又来了？要不要来杯特调？我管它叫'时间漩涡'。",
				"（他晃了晃手中蓝色的鸡尾酒）",
				"开玩笑的，这就是普通的蓝柑橘酒。",
				"对了，我想起来了——失踪的那个买办，他口袋里掉出过一张纸条。",
				"上面写着什么'共振频率'之类的，被一个戴眼镜的老头捡走了。",
				"那老头好像是什么研究所的教授。",
				"（方伯教授？看来他和失踪案的关系比想象中更深。）",
			]
		},
	])
	npc.interact_callback = func(_p):
		if not GameState.get_flag("talked_bartender"):
			GameState.set_flag("talked_bartender", true)
		npc.interact_callback = Callable()
		npc.interact(_p)

func _setup_dancer():
	var npc = $Dancer
	npc.set_dialogue_stages([
		{
			"condition": func(): return true,
			"lines": [
				"（一个穿着旗袍的女子正在优雅地跳舞）",
				"哎呀，你踩到我裙子了！……开玩笑的，你离我还有三米远呢。",
				"你也是来调查失踪案的？最近来了好多奇怪的人。",
				"有个记者姑娘来问过我，还有个穿黑衣服的冷面男人。",
				"我跟你说个秘密——我其实是法租界巡捕房的线人。",
				"失踪案的受害者有个共同点：他们都在消失前说过同一句话。",
				"'我看到了另一个上海。'",
				"[ARIA]'另一个上海'——平行时间线的视觉投影？需要更多数据。",
				"（穿越者看到的'另一个上海'……会不会是2035年的上海？）",
			]
		},
	])

func _setup_charge_station():
	var station = $ChargeStation2
	if station:
		station.interact_callback = func(_p):
			if GameState.get_flag("ballroom_charged"):
				var lines: Array = ["[ARIA]此能量源已耗尽。舞池的时空残留能量已被完全吸收。"]
				DialogueUI.show_dialogue(lines, "ARIA", Color(0.3, 0.6, 1.0))
			elif GameState.aria_battery >= 100:
				var lines2: Array = ["[ARIA]电量已满。虽然免费充电很诱人，但物理定律不允许超过100%。"]
				DialogueUI.show_dialogue(lines2, "ARIA", Color(0.3, 0.6, 1.0))
			else:
				GameState.set_flag("ballroom_charged", true)
				GameState.charge_battery(10)
				var lines3: Array = [
					"[ARIA]检测到舞池残留的时空能量，正在转化……",
					"[ARIA]充电完成。+10%。这些失踪者留下的能量倒是挺好用的……呃，这么说是不是不太道德？",
				]
				DialogueUI.show_dialogue(lines3, "ARIA", Color(0.3, 0.6, 1.0))
