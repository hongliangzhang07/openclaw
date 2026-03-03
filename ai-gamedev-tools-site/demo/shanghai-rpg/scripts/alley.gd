extends Node2D

@onready var bg_texture: TextureRect = $BgTexture
@onready var rift_effect: ColorRect = $RiftEffect

var rift_time: float = 0.0
var combat_ui: Control = null
var combat_active: bool = false
var enemy_hp: int = 0
var enemy_max_hp: int = 0
var enemy_name: String = ""
var player_turn: bool = true

func _ready():
	var bg = load("res://assets/backgrounds/alley.png")
	if bg:
		bg_texture.texture = bg
	_setup_informant()
	_setup_beggar()
	_setup_kman()
	_setup_charge_station()
	_setup_thug_trigger()
	if not GameState.get_flag("alley_visited"):
		GameState.set_flag("alley_visited", true)
		GameState.current_chapter = "chapter3"
		await get_tree().create_timer(0.5).timeout
		var intro: Array = [
			"法租界的小巷阴暗潮湿，两旁是斑驳的石库门建筑。",
			"远处传来留声机的声音，混着猫叫和麻将声。",
			"（心想：这条巷子要是在2035年，早就被改造成网红打卡点了……）",
			"[ARIA]警告：检测到多个异常能量信号。此区域危险等级：高。",
			"[ARIA]建议保持警惕，有人在跟踪我们。",
		]
		DialogueUI.show_dialogue(intro, "旁白", Color(0.7, 0.8, 1.0))

func _process(delta):
	rift_time += delta
	var alpha = 0.2 + 0.25 * sin(rift_time * 2.0)
	rift_effect.color = Color(0.2, 0.4, 1.0, alpha)
	rift_effect.offset_left = 580.0 + sin(rift_time * 1.5) * 5.0
	rift_effect.offset_right = 600.0 + sin(rift_time * 1.5) * 5.0

func _setup_informant():
	var npc = $Informant
	npc.set_dialogue_stages([
		{"condition": func(): return not GameState.get_flag("talked_informant"), "lines": [
			"（一个戴礼帽的男人靠在墙角，抽着雪茄）",
			"嘘——别大声说话。你是沈记者介绍来的？",
			"我叫阿德，在法租界混了十几年，什么都见过。",
			"但最近这条巷子里发生的事……我从没见过。",
			"有人半夜在巷子里走着走着，突然就——噗——消失了。",
			"不是被绑架，是真的凭空消失。连影子都没留下。",
			"而且每次出事之前，巷子尽头都会出现蓝色的光。",
			"[ARIA]又是蓝色光芒——时间裂隙的典型特征。",
			"（你注意到他手上有一道奇怪的伤疤，像是被电击过）",
			"这个？别问。我只告诉你一件事——",
			"那个穿黑衣服的男人，他不是人。我亲眼看到他从蓝光里走出来。",
		]},
		{"condition": func(): return GameState.get_flag("talked_informant") and not GameState.get_flag("combat_won"), "lines": [
			"你还在这里？小心K先生的手下。",
			"他们穿着奇怪的黑色紧身衣，动作快得不像话。",
			"巷子深处好像有动静，你要不要去看看？",
		]},
		{"condition": func(): return GameState.get_flag("combat_won"), "lines": [
			"你居然打赢了那些家伙？！",
			"（阿德目瞪口呆）你那个'手表'还能当武器用？",
			"行吧，我不问了。K先生就在前面，你自己小心。",
		]},
	])
	npc.interact_callback = func(_p):
		if not GameState.get_flag("talked_informant"):
			GameState.set_flag("talked_informant", true)
		npc.interact_callback = Callable()
		npc.interact(_p)

func _setup_beggar():
	var npc = $Beggar
	npc.set_dialogue_stages([
		{"condition": func(): return not GameState.get_flag("talked_beggar"), "lines": [
			"（一个衣衫褴褛的老人蹲在角落，面前放着一个破碗）",
			"行行好，赏口饭吃……",
			"（你蹲下来，发现他的眼睛异常明亮）",
			"你不是普通人。我看得出来。",
			"（他突然压低声音，语气完全变了）",
			"我以前是大学教授，研究量子物理的。",
			"三个月前我走进那道蓝光，出来就变成了这样。",
			"时间……在那里面不一样。我在里面待了三个月，外面只过了三秒。",
			"但我的身体老了三十年。",
			"[ARIA]时间加速效应——裂隙内部时间流速异常。这与方伯教授的理论一致。",
			"年轻人，别碰那道蓝光。除非你有办法控制它。",
			"（他看了看你的手环）也许……你真的有办法。",
		]},
		{"condition": func(): return GameState.get_flag("talked_beggar"), "lines": [
			"又来了？我没什么新消息。",
			"不过……我想起一件事。",
			"那道蓝光出现之前，地面会轻微震动。",
			"如果你感觉到脚下在抖，赶紧跑。",
			"[ARIA]记录：时间裂隙出现前有地震前兆。有用的预警信息。",
		]},
	])
	npc.interact_callback = func(_p):
		if not GameState.get_flag("talked_beggar"):
			GameState.set_flag("talked_beggar", true)
		npc.interact_callback = Callable()
		npc.interact(_p)

func _setup_kman():
	var npc = $KMan
	npc.set_dialogue_stages([
		{"condition": func(): return not GameState.get_flag("combat_won"), "lines": [
			"（K先生站在裂隙前，背对着你）",
			"你来得比我预想的快。看来方伯的装置帮了你不少忙。",
			"[ARIA]警告：目标携带2077年科技植入物。威胁等级：极高。",
			"别紧张，我暂时不打算对你动手。但我的手下可不一定听话。",
		]},
		{"condition": func(): return GameState.get_flag("combat_won") and not GameState.get_flag("kman_talked_full"), "lines": [
			"……你也能看到裂隙？有意思。",
			"我从2077年来，和你一样是穿越者。不过我来这里可不是为了观光。",
			"2077年的世界……你无法想象。战争、瘟疫、生态崩溃。",
			"人类文明只剩下最后一口气。",
			"时间碎片是修复裂隙的关键，但也是改写历史的钥匙。",
			"方伯那个老头只想修复裂隙，恢复原状。但你想过没有——",
			"如果能改写历史，阻止那些本不该发生的悲剧，难道不值得吗？",
			"[ARIA]警告：改写历史可能导致时间悖论，后果不可预测。",
			"你的AI助手很警觉嘛。放心，我暂时不是你的敌人。",
			"（他转过身，你第一次看清他的脸——疲惫、苍老，眼中带着绝望）",
			"我见过2077年的废墟。如果有机会改变一切……你会怎么选？",
			"[CHOICE]我理解你的想法|历史不该被改写|我还没想好",
		]},
		{"condition": func(): return GameState.get_flag("kman_talked_full"), "lines": [
			"去武康路吧，最大的裂隙就在那里。到时候你得做出选择。",
			"我会在那里等你。",
			"（他的身影在蓝光中若隐若现）",
			"记住——不管你选什么，都会有代价。",
		]},
	])
	npc.interact_callback = func(_p):
		if not GameState.get_flag("combat_won"):
			var lines: Array = [
				"（K先生的手下挡住了去路）",
				"[ARIA]前方有敌意目标。建议先解决威胁再与K先生对话。",
			]
			DialogueUI.show_dialogue(lines, "ARIA", Color(0.3, 0.6, 1.0))
			return
		if not GameState.get_flag("kman_talked_full"):
			GameState.set_flag("met_kman", true)
			npc.interact_callback = Callable()
			DialogueUI.show_dialogue_with_choices(
				npc.get_current_lines(), npc.npc_name, npc.npc_color, npc.portrait_path,
				func(choice_idx):
					GameState.set_flag("kman_talked_full", true)
					GameState.advance_quest("goto_wukang")
					match choice_idx:
						0:
							GameState.know_kman_truth = true
							var r: Array = ["K先生露出一丝苦笑：'你是第一个说理解的人。'", "'也许在武康路，我们能找到两全其美的办法。'", "[ARIA]注意：与K先生建立信任可能影响最终结局。"]
							DialogueUI.show_dialogue(r, "K先生", Color(0.8, 0.2, 0.2))
						1:
							var r2: Array = ["K先生冷笑：'你没见过2077年的地狱，所以才能说得这么轻松。'", "'去武康路吧。等你站在裂隙面前，也许会改变想法。'"]
							DialogueUI.show_dialogue(r2, "K先生", Color(0.8, 0.2, 0.2))
						2:
							var r3: Array = ["K先生点了点头：'至少你是诚实的。'", "'去武康路，在裂隙面前做出你的选择。'"]
							DialogueUI.show_dialogue(r3, "K先生", Color(0.8, 0.2, 0.2))
			)
			return
		npc.interact_callback = Callable()
		var klines = npc.get_current_lines()
		DialogueUI.show_dialogue(klines, npc.npc_name, npc.npc_color, npc.portrait_path)

func _setup_charge_station():
	var station = $ChargeStation4
	if station:
		station.interact_callback = func(_p):
			if GameState.get_flag("alley_charged"):
				var lines: Array = ["[ARIA]此能量源已耗尽。巷子里的时空残留能量已被完全吸收。"]
				DialogueUI.show_dialogue(lines, "ARIA", Color(0.3, 0.6, 1.0))
			elif GameState.aria_battery >= 100:
				var lines2: Array = ["[ARIA]电量已满。虽然这里能量不少，但我又不是充电宝。"]
				DialogueUI.show_dialogue(lines2, "ARIA", Color(0.3, 0.6, 1.0))
			else:
				GameState.set_flag("alley_charged", true)
				GameState.charge_battery(15)
				var lines3: Array = [
					"[ARIA]检测到裂隙泄漏的时空能量，正在转化……",
					"[ARIA]充电完成。+15%。裂隙虽然危险，但当充电桩用还挺方便的。",
				]
				DialogueUI.show_dialogue(lines3, "ARIA", Color(0.3, 0.6, 1.0))

func _setup_thug_trigger():
	var trigger = $ThugTrigger
	if trigger and not GameState.get_flag("combat_won"):
		trigger.body_entered.connect(_on_thug_trigger)

func _on_thug_trigger(body: Node2D):
	if body.is_in_group("player") and not GameState.get_flag("combat_won") and not combat_active:
		var lines: Array = [
			"（突然，两个黑衣人从暗处窜出，挡住了你的去路！）",
			"黑衣人：K先生说了，不许任何人靠近裂隙。",
			"黑衣人：乖乖交出时间碎片，否则别怪我们不客气。",
			"[ARIA]检测到敌意目标。启动防御协议。建议使用ARIA电击功能。",
			"（看来只能打了！）",
		]
		DialogueUI.show_dialogue(lines, "旁白", Color(0.7, 0.8, 1.0), "", func(): _start_combat())

func _start_combat():
	combat_active = true
	enemy_hp = 80
	enemy_max_hp = 80
	enemy_name = "K先生的手下"
	GameState.player_hp = GameState.player_max_hp
	GameState.player.set_interacting(true)
	_show_combat_ui()

func _show_combat_ui():
	if combat_ui and is_instance_valid(combat_ui):
		combat_ui.queue_free()
	combat_ui = Control.new()
	combat_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	var overlay = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.6)
	combat_ui.add_child(overlay)
	var panel = Panel.new()
	panel.position = Vector2(190, 80)
	panel.size = Vector2(900, 560)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.12, 0.95)
	style.border_color = Color(0.8, 0.2, 0.2, 0.7)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", style)
	combat_ui.add_child(panel)
	var title = Label.new()
	title.text = "⚔ 战斗 ⚔"
	title.position = Vector2(380, 10)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	panel.add_child(title)
	# Enemy visual
	var enemy_visual = ColorRect.new()
	enemy_visual.position = Vector2(600, 80)
	enemy_visual.size = Vector2(80, 120)
	enemy_visual.color = Color(0.15, 0.15, 0.15, 1)
	panel.add_child(enemy_visual)
	var enemy_eye1 = ColorRect.new()
	enemy_eye1.position = Vector2(615, 100)
	enemy_eye1.size = Vector2(12, 8)
	enemy_eye1.color = Color(1.0, 0.2, 0.2)
	panel.add_child(enemy_eye1)
	var enemy_eye2 = ColorRect.new()
	enemy_eye2.position = Vector2(653, 100)
	enemy_eye2.size = Vector2(12, 8)
	enemy_eye2.color = Color(1.0, 0.2, 0.2)
	panel.add_child(enemy_eye2)
	var enemy_label = Label.new()
	enemy_label.text = enemy_name
	enemy_label.position = Vector2(570, 55)
	enemy_label.size = Vector2(140, 25)
	enemy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enemy_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	panel.add_child(enemy_label)
	# Enemy HP
	var ehp_bg = ColorRect.new()
	ehp_bg.position = Vector2(560, 210)
	ehp_bg.size = Vector2(160, 18)
	ehp_bg.color = Color(0.2, 0.1, 0.1, 0.8)
	panel.add_child(ehp_bg)
	var ehp_fill = ColorRect.new()
	ehp_fill.name = "EnemyHPFill"
	ehp_fill.position = Vector2(560, 210)
	ehp_fill.size = Vector2(160.0 * enemy_hp / enemy_max_hp, 18)
	ehp_fill.color = Color(0.8, 0.2, 0.2, 0.9)
	panel.add_child(ehp_fill)
	var ehp_label = Label.new()
	ehp_label.name = "EnemyHPLabel"
	ehp_label.text = "HP " + str(enemy_hp) + "/" + str(enemy_max_hp)
	ehp_label.position = Vector2(560, 210)
	ehp_label.size = Vector2(160, 18)
	ehp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ehp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ehp_label.add_theme_font_size_override("font_size", 12)
	panel.add_child(ehp_label)
	# Player visual
	var player_visual = ColorRect.new()
	player_visual.position = Vector2(200, 100)
	player_visual.size = Vector2(60, 100)
	player_visual.color = Color(0.2, 0.4, 0.8, 1)
	panel.add_child(player_visual)
	var player_label = Label.new()
	player_label.text = "林远"
	player_label.position = Vector2(190, 75)
	player_label.size = Vector2(80, 25)
	player_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	player_label.add_theme_color_override("font_color", Color(0.4, 0.7, 1.0))
	panel.add_child(player_label)
	# Player HP
	var php_bg = ColorRect.new()
	php_bg.position = Vector2(160, 210)
	php_bg.size = Vector2(160, 18)
	php_bg.color = Color(0.1, 0.1, 0.2, 0.8)
	panel.add_child(php_bg)
	var php_fill = ColorRect.new()
	php_fill.name = "PlayerHPFill"
	php_fill.position = Vector2(160, 210)
	php_fill.size = Vector2(160.0 * GameState.player_hp / GameState.player_max_hp, 18)
	php_fill.color = Color(0.3, 0.6, 1.0, 0.9)
	panel.add_child(php_fill)
	var php_label = Label.new()
	php_label.name = "PlayerHPLabel"
	php_label.text = "HP " + str(GameState.player_hp) + "/" + str(GameState.player_max_hp)
	php_label.position = Vector2(160, 210)
	php_label.size = Vector2(160, 18)
	php_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	php_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	php_label.add_theme_font_size_override("font_size", 12)
	panel.add_child(php_label)
	# Battle log
	var log_label = Label.new()
	log_label.name = "BattleLog"
	log_label.text = "K先生的手下挡住了去路！选择你的行动。"
	log_label.position = Vector2(100, 250)
	log_label.size = Vector2(700, 80)
	log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	log_label.add_theme_font_size_override("font_size", 16)
	log_label.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
	panel.add_child(log_label)
	# Action buttons
	var actions = [
		{"text": "⚡ ARIA电击 (-8%)", "action": "shock"},
		{"text": "🛡 防御闪避", "action": "defend"},
		{"text": "📡 ARIA干扰 (-12%)", "action": "disrupt"},
		{"text": "💊 紧急修复 (-10%)", "action": "heal"},
	]
	for i in range(actions.size()):
		var btn = Button.new()
		btn.name = "Action_" + actions[i]["action"]
		btn.text = actions[i]["text"]
		btn.position = Vector2(150 + (i % 2) * 350, 360 + int(i / 2) * 70)
		btn.size = Vector2(320, 55)
		var bst = StyleBoxFlat.new()
		bst.bg_color = Color(0.1, 0.15, 0.3, 0.9)
		bst.border_color = Color(0.3, 0.5, 0.9, 0.7)
		bst.set_border_width_all(1)
		bst.set_corner_radius_all(8)
		bst.set_content_margin_all(6)
		btn.add_theme_stylebox_override("normal", bst)
		var hst = bst.duplicate()
		hst.bg_color = Color(0.15, 0.25, 0.5, 0.95)
		hst.border_color = Color(0.4, 0.6, 1.0, 1.0)
		btn.add_theme_stylebox_override("hover", hst)
		var act = actions[i]["action"]
		btn.pressed.connect(func(): _do_player_action(act))
		panel.add_child(btn)
	var aria_label = Label.new()
	aria_label.name = "ARIABattery"
	aria_label.text = "ARIA电量: " + str(GameState.aria_battery) + "%"
	aria_label.position = Vector2(350, 510)
	aria_label.size = Vector2(200, 25)
	aria_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aria_label.add_theme_color_override("font_color", Color(0.3, 0.6, 1.0))
	panel.add_child(aria_label)
	get_tree().current_scene.add_child(combat_ui)

func _do_player_action(action: String):
	if not player_turn or not combat_active:
		return
	player_turn = false
	var log_text = ""
	var damage = 0
	match action:
		"shock":
			if GameState.aria_battery < 8:
				_update_log("ARIA电量不足！换个招式吧。")
				player_turn = true
				return
			GameState.drain_battery(8)
			damage = randi_range(18, 28)
			enemy_hp = max(0, enemy_hp - damage)
			log_text = "ARIA释放电击！造成 " + str(damage) + " 点伤害！"
		"defend":
			log_text = "你侧身闪避，准备防御下一次攻击。"
			GameState.set_flag("defending", true)
		"disrupt":
			if GameState.aria_battery < 12:
				_update_log("ARIA电量不足！换个招式吧。")
				player_turn = true
				return
			GameState.drain_battery(12)
			damage = randi_range(25, 40)
			enemy_hp = max(0, enemy_hp - damage)
			log_text = "ARIA发射电磁干扰波！造成 " + str(damage) + " 点伤害！"
		"heal":
			if GameState.aria_battery < 10:
				_update_log("ARIA电量不足！换个招式吧。")
				player_turn = true
				return
			GameState.drain_battery(10)
			var heal_amt = randi_range(20, 35)
			GameState.player_hp = min(GameState.player_max_hp, GameState.player_hp + heal_amt)
			log_text = "ARIA启动紧急修复！恢复 " + str(heal_amt) + " HP！"
	_update_combat_display()
	_update_log(log_text)
	if enemy_hp <= 0:
		_on_combat_win()
		return
	await get_tree().create_timer(1.2).timeout
	_enemy_turn()

func _enemy_turn():
	if not combat_active:
		return
	var attack_type = randi_range(0, 2)
	var damage = 0
	var log_text = ""
	var is_defending = GameState.get_flag("defending")
	GameState.set_flag("defending", false)
	match attack_type:
		0:
			damage = randi_range(12, 22)
			if is_defending:
				damage = int(damage * 0.3)
				log_text = "黑衣人挥拳攻击！你成功防御，只受到 " + str(damage) + " 点伤害！"
			else:
				log_text = "黑衣人挥拳攻击！造成 " + str(damage) + " 点伤害！"
		1:
			damage = randi_range(18, 30)
			if is_defending:
				damage = int(damage * 0.3)
				log_text = "黑衣人使出未来格斗术！你闪避了大部分，受到 " + str(damage) + " 点伤害！"
			else:
				log_text = "黑衣人使出未来格斗术！造成 " + str(damage) + " 点伤害！"
		2:
			damage = randi_range(5, 12)
			log_text = "黑衣人试图抢夺碎片！你护住口袋，受到 " + str(damage) + " 点轻伤。"
	GameState.player_hp = max(0, GameState.player_hp - damage)
	_update_combat_display()
	_update_log(log_text)
	if GameState.player_hp <= 0:
		_on_combat_lose()
		return
	await get_tree().create_timer(0.8).timeout
	player_turn = true
	_update_log(log_text + "\n你的回合！选择行动。")

func _update_log(text: String):
	if combat_ui and is_instance_valid(combat_ui):
		var panel = combat_ui.get_child(1)
		var log_l = panel.get_node_or_null("BattleLog")
		if log_l:
			log_l.text = text

func _update_combat_display():
	if not combat_ui or not is_instance_valid(combat_ui):
		return
	var panel = combat_ui.get_child(1)
	var ehp_fill = panel.get_node_or_null("EnemyHPFill")
	if ehp_fill:
		ehp_fill.size.x = 160.0 * max(0, enemy_hp) / enemy_max_hp
	var ehp_label = panel.get_node_or_null("EnemyHPLabel")
	if ehp_label:
		ehp_label.text = "HP " + str(max(0, enemy_hp)) + "/" + str(enemy_max_hp)
	var php_fill = panel.get_node_or_null("PlayerHPFill")
	if php_fill:
		php_fill.size.x = 160.0 * max(0, GameState.player_hp) / GameState.player_max_hp
	var php_label = panel.get_node_or_null("PlayerHPLabel")
	if php_label:
		php_label.text = "HP " + str(max(0, GameState.player_hp)) + "/" + str(GameState.player_max_hp)
	var aria_l = panel.get_node_or_null("ARIABattery")
	if aria_l:
		aria_l.text = "ARIA电量: " + str(GameState.aria_battery) + "%"

func _on_combat_win():
	combat_active = false
	if combat_ui and is_instance_valid(combat_ui):
		combat_ui.queue_free()
	GameState.set_flag("combat_won", true)
	GameState.advance_quest("confront_k")
	GameState.collected_fragments += 1
	GameState.add_item({"id": "fragment_alley", "name": "时间碎片·小巷", "desc": "从黑衣人身上掉落的时间碎片"})
	var lines: Array = [
		"黑衣人倒下了！他身上掉落了一枚发光的碎片。",
		"[ARIA]战斗胜利。时间碎片+1。消耗了不少电量，建议寻找充电点。",
		"（心想：2077年的打手也不过如此嘛……好吧，其实挺吓人的。）",
		"[ARIA]前方检测到K先生的信号。他似乎在等你。",
		"（黑衣人的身体变得透明，最终消失在蓝光中）",
		"[ARIA]有趣——他们似乎是时间投影，而非实体。K先生的科技比想象中更先进。",
	]
	DialogueUI.show_dialogue(lines, "旁白", Color(0.7, 0.8, 1.0))
	GameState.player.set_interacting(false)

func _on_combat_lose():
	combat_active = false
	if combat_ui and is_instance_valid(combat_ui):
		combat_ui.queue_free()
	GameState.player_hp = 50
	var lines: Array = [
		"你被打倒了……但ARIA启动了紧急防护，用最后的能量弹开了敌人。",
		"[ARIA]紧急防护已启动。HP恢复至50。建议调整策略后再战。",
		"（黑衣人退后几步，似乎在等你恢复）",
	]
	DialogueUI.show_dialogue(lines, "旁白", Color(1.0, 0.5, 0.3), "", func():
		GameState.player.set_interacting(false)
	)
