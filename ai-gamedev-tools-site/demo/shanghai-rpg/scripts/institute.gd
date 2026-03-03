extends Node2D

@onready var bg_texture: TextureRect = $BgTexture

var artifact_puzzle_ui: Control = null

func _ready():
	var bg = load("res://assets/backgrounds/institute.png")
	if bg:
		bg_texture.texture = bg

	_setup_fangbo()
	_setup_assistant()
	_setup_guard()
	_setup_artifact_table()

	if not GameState.get_flag("institute_visited"):
		GameState.set_flag("institute_visited", true)
		GameState.current_chapter = "chapter2"
		await get_tree().create_timer(0.5).timeout
		var intro: Array = [
			"远东物理研究所——一栋西式洋楼，门口挂着铜牌。",
			"走廊里弥漫着旧书和化学试剂的味道。",
			"（心想：这年头的研究所居然比我2035年的实验室还气派……）",
			"[ARIA]检测到强烈的时空扭曲残留，源头在建筑下方。",
		]
		DialogueUI.show_dialogue(intro, "旁白", Color(0.7, 0.8, 1.0))

func _setup_fangbo():
	var npc = $Fangbo
	npc.set_dialogue_stages([
		{
			"condition": func(): return not GameState.get_flag("talked_fangbo"),
			"lines": [
				"你是……从裂隙那边来的？",
				"（方伯教授推了推眼镜，眼中闪过一丝激动）",
				"我研究时间物理三十年，终于等到了活生生的证据！",
				"1933年，特斯拉给我寄了一份手稿，描述了时空折叠的可能性。",
				"我按照手稿建造了共振装置，没想到真的撕开了时间的裂缝。",
				"那些失踪的人……他们没有死，而是被卷入了时间湍流。",
				"[ARIA]检测到强烈的时空扭曲残留，源头在下方地下室。",
				"地下实验室里有我的核心装置。但在那之前——",
				"我需要你帮我做一件事。桌上有几件文物，只有一件是真正的时间文物。",
				"用你手上那个……呃……'外国手表'鉴定一下？",
				"小心一个叫K的人，他也在寻找碎片，但目的和我们不同。",
			]
		},
		{
			"condition": func(): return GameState.get_flag("talked_fangbo") and not GameState.get_flag("artifact_solved"),
			"lines": [
				"文物鉴定做了吗？桌上那几件东西，只有一件是真的。",
				"真正的时间文物会散发微弱的时空能量，你的设备应该能检测到。",
				"[ARIA]建议使用扫描功能辅助鉴定，但最终还是要靠推理。",
			]
		},
		{
			"condition": func(): return GameState.get_flag("artifact_solved") and not GameState.get_flag("aria_upgraded"),
			"lines": [
				"太好了！你找到了真正的时间文物！",
				"这证实了我的理论——时间碎片可以被收集和利用。",
				"地下实验室的入口在下面，去看看核心装置吧。",
				"也许能用碎片的能量升级你的……'手表'。",
				"（他意味深长地笑了笑）我虽然是1935年的人，但我不傻。",
				"你那个东西不是手表，对吧？没关系，我不追问。",
			]
		},
		{
			"condition": func(): return GameState.get_flag("aria_upgraded"),
			"lines": [
				"ARIA升级成功了？太好了。",
				"有了时间感知能力，你应该能找到更多碎片。",
				"法租界小巷那边有异常能量反应，但也很危险。",
				"K先生……他不是这个时代的人，这点我很确定。",
				"（方伯叹了口气）我造出了裂隙，也要为后果负责。",
				"拜托你了，年轻人。修复裂隙，让一切回到正轨。",
			]
		},
	])
	npc.interact_callback = func(_p):
		if not GameState.get_flag("talked_fangbo"):
			GameState.set_flag("talked_fangbo", true)
			GameState.trust_fangbo += 1
			if not GameState.get_flag("artifact_solved"):
				GameState.advance_quest("solve_artifact")
		npc.interact_callback = Callable()
		npc.interact(_p)

func _setup_assistant():
	var npc = $Assistant
	npc.set_dialogue_stages([
		{
			"condition": func(): return not GameState.get_flag("talked_assistant"),
			"lines": [
				"你好，我是方伯教授的助手，小周。",
				"（他看起来很紧张，不停地擦汗）",
				"教授最近状态不太好，整天把自己关在实验室里。",
				"他总说什么'时间裂隙'、'共振频率'，我听不太懂。",
				"不过有件事我知道——教授桌上那些文物，大部分是假的。",
				"真正的时间文物摸起来是冰凉的，而且……会轻微发光。",
				"假的那些是教授从古董市场买来做对比实验的。",
				"[ARIA]有用的线索：真正的时间文物温度低于环境温度，且有微弱发光。",
			]
		},
		{
			"condition": func(): return GameState.get_flag("talked_assistant"),
			"lines": [
				"教授又在念叨特斯拉了……",
				"你知道吗，教授年轻时去美国留学，据说真的见过特斯拉本人。",
				"那时候特斯拉已经很老了，但还是给教授看了一些不可思议的东西。",
				"教授说，特斯拉临终前把最重要的研究成果寄给了他。",
				"（他压低声音）但我怀疑……那份手稿可能不是特斯拉写的。",
				"笔迹太工整了，不像一个八十多岁老人的字。",
			]
		},
	])
	npc.interact_callback = func(_p):
		if not GameState.get_flag("talked_assistant"):
			GameState.set_flag("talked_assistant", true)
		npc.interact_callback = Callable()
		npc.interact(_p)

func _setup_guard():
	var npc = $Guard
	npc.set_dialogue_stages([
		{
			"condition": func(): return true,
			"lines": [
				"（一个穿制服的门卫靠在墙上打瞌睡）",
				"嗯？什么？我没睡觉！我在……闭目养神！",
				"你找方伯教授？他在里面。最近来找他的人可多了。",
				"昨天还来了个穿黑衣服的，说是什么'未来考古学家'。",
				"未来考古学家？这什么新鲜职业？",
				"（心想：2077年的人管自己叫考古学家？K先生的幽默感真是……）",
				"反正那人看着就不像好人，眼神冷得跟冰窖似的。",
			]
		},
	])

func _setup_artifact_table():
	var table = $ArtifactTable
	if table:
		table.interact_callback = func(_p):
			if GameState.get_flag("artifact_solved"):
				var lines: Array = ["桌上只剩下那些假文物了。真正的时间文物已经被你收好了。"]
				DialogueUI.show_dialogue(lines, "旁白", Color(0.7, 0.8, 1.0))
				return
			if not GameState.get_flag("talked_fangbo"):
				var lines2: Array = ["桌上摆着几件古董，看起来很有年头。也许该先和教授谈谈。"]
				DialogueUI.show_dialogue(lines2, "旁白", Color(0.7, 0.8, 1.0))
				return
			_show_artifact_puzzle()

func _show_artifact_puzzle():
	if artifact_puzzle_ui and is_instance_valid(artifact_puzzle_ui):
		return
	GameState.player.set_interacting(true)

	artifact_puzzle_ui = Control.new()
	artifact_puzzle_ui.set_anchors_preset(Control.PRESET_FULL_RECT)

	var overlay = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.7)
	artifact_puzzle_ui.add_child(overlay)

	var panel = Panel.new()
	panel.position = Vector2(240, 120)
	panel.size = Vector2(800, 480)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.18, 0.95)
	style.border_color = Color(0.3, 0.5, 0.9, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", style)
	artifact_puzzle_ui.add_child(panel)

	var title = Label.new()
	title.text = "文物鉴定"
	title.position = Vector2(340, 15)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.5, 0.8, 1.0))
	panel.add_child(title)

	var hint = Label.new()
	hint.text = "选择真正的时间文物（提示：冰凉、微弱发光）"
	hint.position = Vector2(180, 55)
	hint.add_theme_color_override("font_color", Color(0.6, 0.7, 0.8))
	panel.add_child(hint)

	var artifacts = [
		{"name": "青铜鼎", "desc": "商代青铜器，表面有铜绿锈迹\n触感：温热，无异常", "correct": false, "color": Color(0.6, 0.5, 0.3)},
		{"name": "玉璧", "desc": "汉代玉璧，通体碧绿\n触感：冰凉！表面有微弱蓝色荧光", "correct": true, "color": Color(0.3, 0.7, 0.5)},
		{"name": "瓷瓶", "desc": "宋代青花瓷，釉面完好\n触感：常温，无异常", "correct": false, "color": Color(0.4, 0.5, 0.7)},
		{"name": "铜镜", "desc": "唐代铜镜，背面有精美花纹\n触感：微温，镜面模糊", "correct": false, "color": Color(0.7, 0.6, 0.4)},
	]

	var result_label = Label.new()
	result_label.name = "Result"
	result_label.position = Vector2(200, 420)
	result_label.size = Vector2(400, 40)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 20)
	panel.add_child(result_label)

	for i in range(artifacts.size()):
		var art = artifacts[i]
		var card = Panel.new()
		card.position = Vector2(30 + i * 190, 90)
		card.size = Vector2(175, 310)
		var card_style = StyleBoxFlat.new()
		card_style.bg_color = Color(0.12, 0.12, 0.22, 0.9)
		card_style.border_color = art["color"]
		card_style.set_border_width_all(2)
		card_style.set_corner_radius_all(8)
		card.add_theme_stylebox_override("panel", card_style)
		panel.add_child(card)

		# Artifact visual
		var visual = ColorRect.new()
		visual.position = Vector2(47, 20)
		visual.size = Vector2(80, 80)
		visual.color = art["color"]
		card.add_child(visual)

		if art["correct"]:
			# Add glow effect for the correct one
			var glow = ColorRect.new()
			glow.position = Vector2(42, 15)
			glow.size = Vector2(90, 90)
			glow.color = Color(0.3, 0.5, 1.0, 0.15)
			card.add_child(glow)

		var name_l = Label.new()
		name_l.text = art["name"]
		name_l.position = Vector2(10, 110)
		name_l.size = Vector2(155, 25)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_l.add_theme_font_size_override("font_size", 18)
		name_l.add_theme_color_override("font_color", art["color"])
		card.add_child(name_l)

		var desc_l = Label.new()
		desc_l.text = art["desc"]
		desc_l.position = Vector2(10, 140)
		desc_l.size = Vector2(155, 100)
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD
		desc_l.add_theme_font_size_override("font_size", 13)
		desc_l.add_theme_color_override("font_color", Color(0.7, 0.75, 0.8))
		card.add_child(desc_l)

		var btn = Button.new()
		btn.text = "选择"
		btn.position = Vector2(40, 260)
		btn.size = Vector2(95, 35)
		var bstyle = StyleBoxFlat.new()
		bstyle.bg_color = Color(0.15, 0.2, 0.35, 0.9)
		bstyle.border_color = Color(0.3, 0.5, 0.8, 0.7)
		bstyle.set_border_width_all(1)
		bstyle.set_corner_radius_all(6)
		btn.add_theme_stylebox_override("normal", bstyle)
		var is_correct = art["correct"]
		btn.pressed.connect(func():
			if is_correct:
				_on_artifact_correct()
			else:
				result_label.text = "鉴定失败——这不是时间文物。再试试？"
				result_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
		)
		card.add_child(btn)

	# Close button
	var close = Button.new()
	close.text = "离开"
	close.position = Vector2(700, 15)
	close.size = Vector2(80, 35)
	close.pressed.connect(func():
		artifact_puzzle_ui.queue_free()
		GameState.player.set_interacting(false)
	)
	panel.add_child(close)

	get_tree().current_scene.add_child(artifact_puzzle_ui)

func _on_artifact_correct():
	if artifact_puzzle_ui and is_instance_valid(artifact_puzzle_ui):
		artifact_puzzle_ui.queue_free()
	GameState.set_flag("artifact_solved", true)
	GameState.add_item({"id": "jade_disc", "name": "时间玉璧", "desc": "蕴含时空能量的汉代玉璧"})
	GameState.add_item({"id": "fragment_institute", "name": "时间碎片·研究所", "desc": "从玉璧中提取的时间碎片"})
	GameState.collected_fragments += 1
	GameState.advance_quest("explore_lab")
	GameState.puzzle_completed.emit("artifact")

	var lines: Array = [
		"[ARIA]鉴定成功！玉璧内部检测到时间碎片能量特征。",
		"方伯教授激动地拍了拍你的肩膀：'好眼力！这就是真正的时间文物！'",
		"你小心地将玉璧收好，碎片计数+1。",
		"（心想：要是在2035年，这玉璧上拍卖会至少值一个亿……算了，不能有这种想法。）",
		"[ARIA]建议前往地下实验室，核心装置可能提供ARIA升级。",
	]
	DialogueUI.show_dialogue(lines, "旁白", Color(0.7, 0.8, 1.0))
	GameState.player.set_interacting(false)
