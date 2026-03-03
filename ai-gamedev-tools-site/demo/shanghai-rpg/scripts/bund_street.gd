extends Node2D

@onready var bg_texture: TextureRect = $BgTexture

# NPC references - will be set up in _ready
var password_solved: bool = false
var puzzle_ui: Control = null

func _ready():
	var bg = load("res://assets/backgrounds/bund_street.png")
	if bg:
		bg_texture.texture = bg

	# Check if already solved
	password_solved = GameState.get_flag("bund_password_solved")

	_setup_shenyue()
	_setup_newspaper_vendor()
	_setup_old_fisherman()
	_setup_password_lock()
	_setup_charge_station()

	# Intro dialogue on first visit
	if not GameState.get_flag("bund_visited"):
		GameState.set_flag("bund_visited", true)
		GameState.current_chapter = "chapter1"
		await get_tree().create_timer(0.5).timeout
		var intro: Array = [
			"你睁开眼，发现自己站在1935年的外滩。",
			"黄浦江的汽笛声远远传来，空气中弥漫着煤烟和桂花的味道。",
			"[ARIA]系统启动。当前时间坐标：1935年10月17日。电量87%。",
			"[ARIA]建议：与周围的人交谈获取情报。按Q键可以使用ARIA扫描。",
			"（心想：好家伙，穿越了。早知道出门前多吃两个包子……）",
		]
		DialogueUI.show_dialogue(intro, "旁白", Color(0.7, 0.8, 1.0))

func _setup_shenyue():
	var npc = $Shenyue
	npc.set_dialogue_stages([
		{
			"condition": func(): return not GameState.get_flag("talked_shenyue"),
			"lines": [
				"你好，我叫沈月华，是《申报》的记者。你看起来……不像本地人。",
				"（她上下打量你手腕上发光的手环）",
				"最近外滩接连发生离奇失踪案，已经有五个人凭空消失了。",
				"失踪的人都在同一个地点最后被目击——百乐门舞厅附近。",
				"我正在调查此事。你手腕上那个发光的东西是什么？",
				"[ARIA]检测到时间异常信号，建议与此人合作收集情报。",
				"（你决定暂时隐瞒穿越者身份）",
				"这个……呃……是外国进口的新式手表，会发光的那种。",
				"沈月华挑了挑眉：'外国手表能自己说话？算了，你的秘密我不追问。'",
				"如果你愿意帮忙调查，左边可以去百乐门，右边是远东物理研究所。",
				"对了，街角那个报童知道不少八卦，码头的老渔夫也见过奇怪的事。",
			]
		},
		{
			"condition": func(): return GameState.get_flag("talked_shenyue") and not GameState.get_flag("bund_password_solved"),
			"lines": [
				"调查得怎么样了？",
				"我听说外滩仓库有个密码锁，里面可能藏着线索。",
				"密码好像和这条街上的数字有关……报童和渔夫可能知道些什么。",
				"[ARIA]建议：收集NPC提供的数字线索来破解密码。",
			]
		},
		{
			"condition": func(): return GameState.get_flag("bund_password_solved") and not GameState.get_flag("met_kman"),
			"lines": [
				"你找到了仓库里的东西？太好了！",
				"我觉得研究所的方伯教授可能知道更多。他是研究物理的。",
				"百乐门那边也该去看看，失踪案的现场在那里。",
				"小心点，我总觉得有人在暗中观察我们。",
			]
		},
		{
			"condition": func(): return GameState.get_flag("met_kman"),
			"lines": [
				"你遇到K先生了？！那个人很危险。",
				"我调查过他，他突然出现在上海，没有任何身份记录。",
				"（她压低声音）而且他身边的人……穿的衣服料子我从没见过。",
				"林远，不管他说了什么，别轻易相信他。",
			]
		},
	])
	npc.interact_callback = func(_p):
		if not GameState.get_flag("talked_shenyue"):
			GameState.set_flag("talked_shenyue", true)
			GameState.trust_shenyue += 1
			GameState.advance_quest("explore_ballroom")
		npc.interact_callback = Callable()
		npc.interact(_p)

func _setup_newspaper_vendor():
	var npc = $NewspaperVendor
	npc.set_dialogue_stages([
		{
			"condition": func(): return not GameState.get_flag("talked_vendor"),
			"lines": [
				"号外号外！外滩又有人失踪啦！买份报纸看看吧！",
				"（你掏了掏口袋，发现2035年的人民币在这里不能用）",
				"算了算了，看你面生，送你一份。",
				"你知道吗，失踪的人都是在月圆之夜消失的。",
				"上次月圆是十五号，下次就是十七号——就是今天！",
				"对了，我每天在这里卖报，门牌号是19号。记住了啊，19。",
				"（他意味深长地眨了眨眼）",
			]
		},
		{
			"condition": func(): return GameState.get_flag("talked_vendor"),
			"lines": [
				"又来啦？今天的报纸卖完了。",
				"不过我跟你说个事——昨晚我看到码头那边有蓝光闪过。",
				"蓝光！跟你手上那个东西一样的蓝光！",
				"记住我说的数字，19，说不定用得上。",
			]
		},
	])
	npc.interact_callback = func(_p):
		if not GameState.get_flag("talked_vendor"):
			GameState.set_flag("talked_vendor", true)
		npc.interact_callback = Callable()
		npc.interact(_p)

func _setup_old_fisherman():
	var npc = $OldFisherman
	npc.set_dialogue_stages([
		{
			"condition": func(): return not GameState.get_flag("talked_fisherman"),
			"lines": [
				"（一个老渔夫坐在江边，悠闲地抽着旱烟）",
				"年轻人，来看黄浦江啊？今天的江水颜色不对劲。",
				"我在这条江上打了35年鱼，从没见过水底发蓝光。",
				"35年……我记得我是光绪二十六年开始打鱼的。",
				"（他掰着手指算）对，35年整。这个数字跟我有缘。",
				"你说什么？密码？我不懂什么密码。",
				"不过我孙子在仓库那边玩的时候说，门上的锁要按三个数字。",
				"[ARIA]记录关键数字：35。结合其他线索推理密码。",
			]
		},
		{
			"condition": func(): return GameState.get_flag("talked_fisherman"),
			"lines": [
				"又来啦？鱼还没上钩呢。",
				"你知道吗，我年轻的时候力气可大了，一网能捞10条大鱼。",
				"10条！现在老了，能捞到3条就不错了。",
				"（他似乎很喜欢数字10）",
				"对了，昨晚江面上飘过一个奇怪的东西，发着蓝光就沉下去了。",
			]
		},
	])
	npc.interact_callback = func(_p):
		if not GameState.get_flag("talked_fisherman"):
			GameState.set_flag("talked_fisherman", true)
		npc.interact_callback = Callable()
		npc.interact(_p)

func _setup_password_lock():
	# Password puzzle: combine clues from NPCs
	# Vendor: 19, Fisherman: 35, together: 1935 (but lock is 3 digits)
	# Actual password: the YEAR digits rearranged = 935
	# Or simpler: vendor=19, fisherman=35, date=10/17 → 1-9-3-5 → password is 935
	# Hint: "三个数字" from fisherman
	var lock_area = $PasswordLock
	if lock_area:
		lock_area.interact_callback = func(_p):
			if password_solved:
				var lines: Array = ["仓库门已经打开了，里面空荡荡的，只剩下你之前找到的东西。"]
				DialogueUI.show_dialogue(lines, "旁白", Color(0.7, 0.8, 1.0))
				return
			_show_password_puzzle()

func _show_password_puzzle():
	if puzzle_ui and is_instance_valid(puzzle_ui):
		return
	GameState.player.set_interacting(true)

	puzzle_ui = Control.new()
	puzzle_ui.set_anchors_preset(Control.PRESET_FULL_RECT)

	# Dark overlay
	var overlay = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.7)
	puzzle_ui.add_child(overlay)

	# Panel
	var panel = Panel.new()
	panel.position = Vector2(340, 160)
	panel.size = Vector2(600, 400)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.2, 0.95)
	style.border_color = Color(0.3, 0.5, 0.9, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", style)
	puzzle_ui.add_child(panel)

	# Title
	var title = Label.new()
	title.text = "仓库密码锁"
	title.position = Vector2(200, 20)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.5, 0.8, 1.0))
	panel.add_child(title)

	# Hint
	var hint = Label.new()
	hint.text = "请输入三位数密码\n提示：街上的人们似乎都在暗示一些数字……"
	hint.position = Vector2(100, 70)
	hint.size = Vector2(400, 60)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(0.6, 0.7, 0.8))
	panel.add_child(hint)

	# Number display
	var display = Label.new()
	display.name = "Display"
	display.text = "_ _ _"
	display.position = Vector2(200, 140)
	display.size = Vector2(200, 50)
	display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	display.add_theme_font_size_override("font_size", 36)
	display.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5))
	panel.add_child(display)

	# Number buttons 0-9
	var entered = []
	for i in range(10):
		var btn = Button.new()
		btn.text = str(i)
		btn.position = Vector2(100 + (i % 5) * 85, 210 + int(i / 5) * 55)
		btn.size = Vector2(70, 45)
		var bstyle = StyleBoxFlat.new()
		bstyle.bg_color = Color(0.15, 0.2, 0.35, 0.9)
		bstyle.border_color = Color(0.3, 0.5, 0.8, 0.7)
		bstyle.set_border_width_all(1)
		bstyle.set_corner_radius_all(6)
		btn.add_theme_stylebox_override("normal", bstyle)
		var hstyle = bstyle.duplicate()
		hstyle.bg_color = Color(0.2, 0.3, 0.5, 0.95)
		btn.add_theme_stylebox_override("hover", hstyle)
		var num = i
		btn.pressed.connect(func():
			if entered.size() < 3:
				entered.append(num)
				var txt = ""
				for d in entered:
					txt += str(d) + " "
				for j in range(3 - entered.size()):
					txt += "_ "
				display.text = txt.strip_edges()
		)
		panel.add_child(btn)

	# Confirm button
	var confirm = Button.new()
	confirm.text = "确认"
	confirm.position = Vector2(180, 340)
	confirm.size = Vector2(100, 40)
	var cstyle = StyleBoxFlat.new()
	cstyle.bg_color = Color(0.1, 0.3, 0.15, 0.9)
	cstyle.border_color = Color(0.3, 0.8, 0.4, 0.8)
	cstyle.set_border_width_all(1)
	cstyle.set_corner_radius_all(6)
	confirm.add_theme_stylebox_override("normal", cstyle)
	confirm.pressed.connect(func():
		if entered.size() == 3:
			var code = entered[0] * 100 + entered[1] * 10 + entered[2]
			if code == 935:
				_on_password_correct()
			else:
				display.text = "密码错误！"
				display.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
				entered.clear()
				await get_tree().create_timer(1.0).timeout
				display.text = "_ _ _"
				display.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5))
	)
	panel.add_child(confirm)

	# Clear button
	var clear_btn = Button.new()
	clear_btn.text = "清除"
	clear_btn.position = Vector2(320, 340)
	clear_btn.size = Vector2(100, 40)
	clear_btn.add_theme_stylebox_override("normal", cstyle.duplicate())
	clear_btn.pressed.connect(func():
		entered.clear()
		display.text = "_ _ _"
		display.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5))
	)
	panel.add_child(clear_btn)

	# Close button
	var close = Button.new()
	close.text = "离开"
	close.position = Vector2(500, 10)
	close.size = Vector2(80, 35)
	close.pressed.connect(func():
		puzzle_ui.queue_free()
		GameState.player.set_interacting(false)
	)
	panel.add_child(close)

	get_tree().current_scene.add_child(puzzle_ui)

func _on_password_correct():
	if puzzle_ui and is_instance_valid(puzzle_ui):
		puzzle_ui.queue_free()
	password_solved = true
	GameState.set_flag("bund_password_solved", true)
	GameState.add_item({"id": "warehouse_key", "name": "仓库钥匙", "desc": "打开了一个神秘仓库"})
	GameState.add_item({"id": "fragment_bund", "name": "时间碎片·外滩", "desc": "在仓库中发现的时间碎片"})
	GameState.collected_fragments += 1
	GameState.advance_quest("visit_institute")
	GameState.puzzle_completed.emit("bund_password")

	var lines: Array = [
		"咔嚓——密码锁打开了！",
		"仓库里灰尘飞扬，角落里有一个发着蓝光的晶体。",
		"[ARIA]检测到时间碎片！这是修复裂隙的关键材料。",
		"你小心翼翼地将碎片收入口袋。手环上的碎片计数+1。",
		"（心想：9-3-5，1935年去掉1……这个时代的人真会玩密码。）",
		"[ARIA]建议前往研究所，方伯教授可能知道碎片的用途。",
	]
	DialogueUI.show_dialogue(lines, "旁白", Color(0.7, 0.8, 1.0))
	GameState.player.set_interacting(false)

func _setup_charge_station():
	var station = $ChargeStation
	if station:
		station.interact_callback = func(_p):
			if GameState.aria_battery >= 100:
				var lines: Array = ["[ARIA]电量已满，无需充电。省着点用，这可不是2035年到处都有充电宝。"]
				DialogueUI.show_dialogue(lines, "ARIA", Color(0.3, 0.6, 1.0))
			elif GameState.get_flag("bund_charged"):
				var lines2: Array = ["[ARIA]此充电点已耗尽。需要寻找其他能量源。"]
				DialogueUI.show_dialogue(lines2, "ARIA", Color(0.3, 0.6, 1.0))
			else:
				GameState.set_flag("bund_charged", true)
				GameState.charge_battery(15)
				var lines3: Array = [
					"[ARIA]检测到微弱的时空能量残留，正在转化为电能……",
					"[ARIA]充电完成。+15%。别问我怎么把时空能量变成电的，这是商业机密。",
				]
				DialogueUI.show_dialogue(lines3, "ARIA", Color(0.3, 0.6, 1.0))
