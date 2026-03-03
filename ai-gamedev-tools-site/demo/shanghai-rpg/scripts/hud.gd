extends CanvasLayer

@onready var chapter_label: Label = $ChapterLabel
@onready var battery_bar: ProgressBar = $BatteryBar
@onready var battery_label: Label = $BatteryBar/Label
@onready var item_container: HBoxContainer = $ItemContainer
@onready var quest_label: Label = $QuestLabel
@onready var scan_hint: Label = $ScanHint
@onready var hp_bar: ProgressBar = $HPBar
@onready var hp_label: Label = $HPBar/Label

func _ready():
	layer = 80
	update_chapter(GameState.current_chapter)
	update_battery(GameState.aria_battery)
	update_quest()
	update_hp()
	GameState.quest_updated.connect(_on_quest_updated)
	hp_bar.hide()

func _process(_delta):
	update_battery(GameState.aria_battery)

func update_chapter(chapter: String):
	var names = {
		"prologue": "序章 · 穿越",
		"chapter1": "第一章 · 外滩迷踪",
		"chapter2": "第二章 · 时间裂隙",
		"chapter3": "第三章 · 真相",
		"finale": "终章 · 抉择"
	}
	chapter_label.text = names.get(chapter, chapter)

func update_battery(value: int):
	battery_bar.value = value
	battery_label.text = "ARIA " + str(value) + "%"
	if value < 20:
		battery_bar.modulate = Color(1.0, 0.3, 0.3)
	elif value < 50:
		battery_bar.modulate = Color(1.0, 0.8, 0.3)
	else:
		battery_bar.modulate = Color(0.3, 0.6, 1.0)

func update_quest():
	quest_label.text = "► " + GameState.get_quest_text()

func update_hp():
	hp_bar.value = GameState.player_hp
	hp_label.text = "HP " + str(GameState.player_hp) + "/" + str(GameState.player_max_hp)

func show_hp():
	hp_bar.show()
	update_hp()

func hide_hp():
	hp_bar.hide()

func _on_quest_updated(_quest_id: String):
	update_quest()
	# Flash effect
	var tw = create_tween()
	tw.tween_property(quest_label, "modulate", Color(0.3, 1.0, 0.5), 0.2)
	tw.tween_property(quest_label, "modulate", Color.WHITE, 0.5)

func update_items():
	for child in item_container.get_children():
		child.queue_free()
	for item in GameState.inventory:
		var icon_path = item.get("icon", "")
		if icon_path == "":
			# Create a colored square for items without icons
			var rect = ColorRect.new()
			rect.custom_minimum_size = Vector2(32, 32)
			rect.color = Color(0.3, 0.5, 1.0, 0.7)
			rect.tooltip_text = item.get("name", "")
			item_container.add_child(rect)
			continue
		var tex = load(icon_path)
		if tex:
			var rect = TextureRect.new()
			rect.texture = tex
			rect.custom_minimum_size = Vector2(36, 36)
			rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			rect.tooltip_text = item.get("name", "")
			item_container.add_child(rect)
