extends Node2D

@onready var bg_texture: TextureRect = $BgTexture
@onready var tesla1: ColorRect = $TeslaCoil1
@onready var tesla2: ColorRect = $TeslaCoil2
@onready var core_device: ColorRect = $CoreDevice
@onready var chip_item: Area2D = $ChipItem
@onready var upgrade_trigger: Area2D = $UpgradeTrigger

var tesla_time: float = 0.0
var upgrade_done: bool = false
var circuit_puzzle_ui: Control = null

func _ready():
	var bg = load("res://assets/backgrounds/secret_lab.png")
	if bg:
		bg_texture.texture = bg

	upgrade_done = GameState.get_flag("aria_upgraded")

	# Chip pickup
	if GameState.has_item("chip"):
		chip_item.queue_free()
	else:
		chip_item.body_entered.connect(_on_chip_body_entered)

	# ARIA upgrade trigger
	upgrade_trigger.body_entered.connect(_on_upgrade_trigger)

	_setup_circuit_panel()
	_setup_charge_station()

	if not GameState.get_flag("lab_visited"):
		GameState.set_flag("lab_visited", true)
		await get_tree().create_timer(0.5).timeout
		var intro: Array = [
			"你走下狭窄的楼梯，进入了地下实验室。",
			"空气中弥漫着臭氧的味道，两根特斯拉线圈发出蓝色电弧。",
			"中央是一台巨大的装置，散发着幽蓝的光芒。",
			"[ARIA]警告：时空扭曲强度极高。这里就是裂隙的源头。",
			"（心想：这实验室的科技水平……1935年不应该有这种东西啊。）",
			"[ARIA]检测到电路系统异常，部分开关未正确连接。修复后可启动升级程序。",
		]
		DialogueUI.show_dialogue(intro, "旁白", Color(0.7, 0.8, 1.0))

func _process(delta):
	tesla_time += delta
	var a1 = 0.4 + 0.3 * sin(tesla_time * 5.0)
	var a2 = 0.4 + 0.3 * sin(tesla_time * 5.0 + 1.5)
	tesla1.color = Color(0.3, 0.5, 1.0, a1)
	tesla2.color = Color(0.3, 0.5, 1.0, a2)
	var ac = 0.5 + 0.2 * sin(tesla_time * 2.0)
	if GameState.get_flag("circuit_solved"):
		core_device.color = Color(0.2, 0.8, 0.4, ac)
	else:
		core_device.color = Color(0.2, 0.3, 0.6, ac)

func _on_chip_body_entered(body: Node2D):
	if body.is_in_group("player"):
		GameState.add_item({
			"id": "chip",
			"name": "2077芯片",
			"desc": "来自未来的神秘芯片，上面刻着K的标记"
		})
		chip_item.queue_free()
		var lines: Array = [
			"[ARIA]检测到未来科技组件！制造时间戳：2077年。",
			"这是一块微型芯片，上面刻着一个字母：K。",
			"（K先生来过这里？他在实验室里留下了自己的芯片？）",
			"[ARIA]芯片包含加密数据，需要更高权限才能解读。",
		]
		DialogueUI.show_dialogue(lines, "ARIA", Color(0.3, 0.6, 1.0))

func _on_upgrade_trigger(body: Node2D):
	if body.is_in_group("player") and not upgrade_done:
		if not GameState.get_flag("circuit_solved"):
			var lines: Array = [
				"[ARIA]核心装置电路未连接，无法启动升级程序。",
				"[ARIA]请先修复电路面板。就在旁边那个控制台上。",
			]
			DialogueUI.show_dialogue(lines, "ARIA", Color(0.3, 0.6, 1.0))
			return
		upgrade_done = true
		GameState.set_flag("aria_upgraded", true)
		GameState.drain_battery(15)
		if not GameState.aria_unlocked_skills.has("time_sense"):
			GameState.aria_unlocked_skills.append("time_sense")
		GameState.advance_quest("find_alley")
		var lines: Array = [
			"[ARIA]检测到共振装置核心……正在分析。",
			"[ARIA]发现可用能量接口，启动系统升级……",
			"你将ARIA手环靠近核心装置，蓝色能量流入手环。",
			"手环表面的纹路开始变化，新的符号浮现出来。",
			"[ARIA]升级完成。解锁新能力：时间感知。",
			"[ARIA]现在可以感应时间碎片的精确位置。扫描范围扩大200%。",
			"[ARIA]警告：升级消耗了15%电量。当前电量：" + str(GameState.aria_battery) + "%",
			"[ARIA]建议前往法租界小巷，那里有强烈的时间碎片信号。",
			"（心想：ARIA越来越强了，就是电量消耗也越来越快……得省着用。）",
		]
		DialogueUI.show_dialogue(lines, "系统", Color(0.3, 0.6, 1.0))

func _setup_circuit_panel():
	var panel_npc = $CircuitPanel
	if panel_npc:
		panel_npc.interact_callback = func(_p):
			if GameState.get_flag("circuit_solved"):
				var lines: Array = ["电路已修复，核心装置运转正常。绿色指示灯亮着呢。"]
				DialogueUI.show_dialogue(lines, "旁白", Color(0.7, 0.8, 1.0))
				return
			_show_circuit_puzzle()

func _show_circuit_puzzle():
	if circuit_puzzle_ui and is_instance_valid(circuit_puzzle_ui):
		return
	GameState.player.set_interacting(true)

	circuit_puzzle_ui = Control.new()
	circuit_puzzle_ui.set_anchors_preset(Control.PRESET_FULL_RECT)

	var overlay = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.7)
	circuit_puzzle_ui.add_child(overlay)

	var panel = Panel.new()
	panel.position = Vector2(290, 110)
	panel.size = Vector2(700, 500)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.15, 0.95)
	style.border_color = Color(0.2, 0.5, 0.9, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", style)
	circuit_puzzle_ui.add_child(panel)

	var title = Label.new()
	title.text = "电路连接面板"
	title.position = Vector2(260, 15)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.3, 0.8, 0.5))
	panel.add_child(title)

	var hint = Label.new()
	hint.text = "按正确顺序激活四个开关（提示：从低到高的能量频率）\n频率标注：α=1 β=2 γ=3 δ=4"
	hint.position = Vector2(120, 55)
	hint.size = Vector2(460, 50)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(0.5, 0.7, 0.6))
	panel.add_child(hint)

	# Correct order: α(1) → β(2) → γ(3) → δ(4)
	# But switches are displayed in scrambled order: γ, α, δ, β
	var switches_data = [
		{"label": "γ 开关", "freq": "频率 3", "order": 3, "color": Color(0.3, 0.8, 0.3)},
		{"label": "α 开关", "freq": "频率 1", "order": 1, "color": Color(0.8, 0.3, 0.3)},
		{"label": "δ 开关", "freq": "频率 4", "order": 4, "color": Color(0.8, 0.8, 0.3)},
		{"label": "β 开关", "freq": "频率 2", "order": 2, "color": Color(0.3, 0.3, 0.8)},
	]

	var activated_order: Array = []
	var switch_buttons: Array = []
	var status_label = Label.new()
	status_label.name = "Status"
	status_label.position = Vector2(150, 420)
	status_label.size = Vector2(400, 40)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 18)
	status_label.add_theme_color_override("font_color", Color(0.5, 0.8, 1.0))
	status_label.text = "已激活顺序：无"
	panel.add_child(status_label)

	for i in range(switches_data.size()):
		var sw = switches_data[i]
		var card = Panel.new()
		card.position = Vector2(30 + i * 165, 120)
		card.size = Vector2(150, 270)
		var cs = StyleBoxFlat.new()
		cs.bg_color = Color(0.08, 0.1, 0.18, 0.9)
		cs.border_color = sw["color"] * 0.5
		cs.set_border_width_all(2)
		cs.set_corner_radius_all(8)
		card.add_theme_stylebox_override("panel", cs)
		panel.add_child(card)

		# Switch visual
		var sw_visual = ColorRect.new()
		sw_visual.name = "Light"
		sw_visual.position = Vector2(45, 20)
		sw_visual.size = Vector2(60, 60)
		sw_visual.color = sw["color"] * 0.3
		card.add_child(sw_visual)

		var lbl = Label.new()
		lbl.text = sw["label"]
		lbl.position = Vector2(10, 90)
		lbl.size = Vector2(130, 25)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", sw["color"])
		card.add_child(lbl)

		var freq_lbl = Label.new()
		freq_lbl.text = sw["freq"]
		freq_lbl.position = Vector2(10, 115)
		freq_lbl.size = Vector2(130, 25)
		freq_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		freq_lbl.add_theme_font_size_override("font_size", 14)
		freq_lbl.add_theme_color_override("font_color", Color(0.5, 0.6, 0.7))
		card.add_child(freq_lbl)

		var btn = Button.new()
		btn.text = "激活"
		btn.position = Vector2(30, 160)
		btn.size = Vector2(90, 35)
		var bst = StyleBoxFlat.new()
		bst.bg_color = Color(0.12, 0.18, 0.3, 0.9)
		bst.border_color = sw["color"] * 0.7
		bst.set_border_width_all(1)
		bst.set_corner_radius_all(6)
		btn.add_theme_stylebox_override("normal", bst)
		var order_val = sw["order"]
		var sw_color = sw["color"]
		var light_ref = sw_visual
		btn.pressed.connect(func():
			activated_order.append(order_val)
			light_ref.color = sw_color
			btn.disabled = true
			var order_str = ""
			for o in activated_order:
				match o:
					1: order_str += "α "
					2: order_str += "β "
					3: order_str += "γ "
					4: order_str += "δ "
			status_label.text = "已激活顺序：" + order_str
			if activated_order.size() == 4:
				if activated_order == [1, 2, 3, 4]:
					_on_circuit_correct()
				else:
					status_label.text = "顺序错误！电路短路，重置中……"
					status_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
					await get_tree().create_timer(1.5).timeout
					activated_order.clear()
					status_label.text = "已激活顺序：无"
					status_label.add_theme_color_override("font_color", Color(0.5, 0.8, 1.0))
					for child in panel.get_children():
						if child is Panel:
							var l = child.get_node_or_null("Light")
							if l:
								l.color = l.color * 0.3
					for b in switch_buttons:
						if is_instance_valid(b):
							b.disabled = false
		)
		switch_buttons.append(btn)
		card.add_child(btn)

	# Reset button
	var reset = Button.new()
	reset.text = "重置"
	reset.position = Vector2(250, 460)
	reset.size = Vector2(80, 30)
	reset.pressed.connect(func():
		activated_order.clear()
		status_label.text = "已激活顺序：无"
		status_label.add_theme_color_override("font_color", Color(0.5, 0.8, 1.0))
		for b in switch_buttons:
			if is_instance_valid(b):
				b.disabled = false
	)
	panel.add_child(reset)

	# Close
	var close = Button.new()
	close.text = "离开"
	close.position = Vector2(600, 15)
	close.size = Vector2(80, 35)
	close.pressed.connect(func():
		circuit_puzzle_ui.queue_free()
		GameState.player.set_interacting(false)
	)
	panel.add_child(close)

	get_tree().current_scene.add_child(circuit_puzzle_ui)

func _on_circuit_correct():
	if circuit_puzzle_ui and is_instance_valid(circuit_puzzle_ui):
		circuit_puzzle_ui.queue_free()
	GameState.set_flag("circuit_solved", true)
	GameState.advance_quest("explore_lab")
	GameState.puzzle_completed.emit("circuit")

	var lines: Array = [
		"嗡——所有开关按正确顺序激活，电路连通了！",
		"核心装置发出明亮的绿色光芒，整个实验室都在震动。",
		"[ARIA]电路修复成功。核心装置已进入可操作状态。",
		"[ARIA]现在可以靠近核心装置进行系统升级。",
		"（心想：α→β→γ→δ，从低到高……这不就是物理课上学的频率排序吗？）",
		"（心想：方伯教授的谜题设计得还挺有教育意义的。）",
	]
	DialogueUI.show_dialogue(lines, "旁白", Color(0.3, 0.8, 0.5))
	GameState.player.set_interacting(false)

func _setup_charge_station():
	var station = $ChargeStation3
	if station:
		station.interact_callback = func(_p):
			if GameState.get_flag("lab_charged"):
				var lines: Array = ["[ARIA]此能量源已耗尽。特斯拉线圈的残余能量已被完全吸收。"]
				DialogueUI.show_dialogue(lines, "ARIA", Color(0.3, 0.6, 1.0))
			elif GameState.aria_battery >= 100:
				var lines2: Array = ["[ARIA]电量已满。虽然这里能量充沛，但我的电池容量就这么大。"]
				DialogueUI.show_dialogue(lines2, "ARIA", Color(0.3, 0.6, 1.0))
			else:
				GameState.set_flag("lab_charged", true)
				GameState.charge_battery(20)
				var lines3: Array = [
					"[ARIA]特斯拉线圈的能量非常纯净，正在高效转化……",
					"[ARIA]充电完成。+20%。特斯拉不愧是特斯拉，连残留能量都这么给力。",
				]
				DialogueUI.show_dialogue(lines3, "ARIA", Color(0.3, 0.6, 1.0))
