extends CanvasLayer

@onready var dialogue_box: Panel = $DialogueBox
@onready var speaker_label: Label = $DialogueBox/SpeakerLabel
@onready var text_label: RichTextLabel = $DialogueBox/TextLabel
@onready var continue_indicator: Label = $DialogueBox/ContinueIndicator
@onready var choices_container: VBoxContainer = $ChoicesContainer
@onready var aria_panel: Panel = $ARIAPanel
@onready var aria_text: Label = $ARIAPanel/Text
@onready var portrait_rect: TextureRect = $DialogueBox/PortraitRect

var is_active: bool = false
var current_dialogue: Array = []
var current_index: int = 0
var is_typing: bool = false
var type_speed: float = 0.03
var current_portrait_path: String = ""

# Callback when dialogue ends
var on_dialogue_end: Callable
# Callback for choices: receives choice index
var on_choice_callback: Callable

func _ready():
	hide_dialogue()
	aria_panel.hide()

func _input(event):
	if not is_active:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("skip_dialog"):
		if is_typing:
			text_label.visible_ratio = 1.0
			is_typing = false
			continue_indicator.show()
		else:
			advance_dialogue()

func show_dialogue(dialogue_data: Array, speaker_name: String = "", speaker_color: Color = Color.WHITE, portrait: String = "", end_callback: Callable = Callable()):
	if dialogue_data.is_empty():
		return
	is_active = true
	current_dialogue = dialogue_data
	current_index = 0
	current_portrait_path = portrait
	on_dialogue_end = end_callback
	if GameState.player:
		GameState.player.set_interacting(true)
	GameState.dialogue_started.emit()
	dialogue_box.show()
	# Portrait
	if portrait != "" and portrait_rect:
		var tex = load(portrait)
		if tex:
			portrait_rect.texture = tex
			portrait_rect.show()
		else:
			portrait_rect.hide()
	elif portrait_rect:
		portrait_rect.hide()
	# Speaker
	if speaker_name:
		speaker_label.text = speaker_name
		speaker_label.add_theme_color_override("font_color", speaker_color)
		speaker_label.show()
	else:
		speaker_label.hide()
	show_current_line()

func show_dialogue_with_choices(dialogue_data: Array, speaker_name: String, speaker_color: Color, portrait: String, choice_callback: Callable):
	on_choice_callback = choice_callback
	show_dialogue(dialogue_data, speaker_name, speaker_color, portrait)

func show_current_line():
	if current_index >= current_dialogue.size():
		hide_dialogue()
		return
	var line = current_dialogue[current_index]
	# ARIA system messages
	if line.begins_with("[ARIA]"):
		show_aria_message(line.replace("[ARIA]", "").strip_edges())
		return
	# Choice lines
	if line.begins_with("[CHOICE]"):
		show_choices(line.replace("[CHOICE]", "").strip_edges())
		return
	continue_indicator.hide()
	text_label.text = line
	text_label.visible_ratio = 0.0
	is_typing = true
	var tween = create_tween()
	tween.tween_property(text_label, "visible_ratio", 1.0, line.length() * type_speed)
	tween.finished.connect(func():
		is_typing = false
		continue_indicator.show()
	)

func show_aria_message(message: String):
	aria_text.text = "ARIA: " + message
	aria_panel.show()
	await get_tree().create_timer(2.5).timeout
	aria_panel.hide()
	current_index += 1
	show_current_line()

func show_choices(choice_text: String):
	# Format: "choice1|choice2|choice3"
	var options = choice_text.split("|")
	choices_container.show()
	# Clear old buttons
	for child in choices_container.get_children():
		child.queue_free()
	await get_tree().process_frame
	for i in range(options.size()):
		var btn = Button.new()
		btn.text = options[i].strip_edges()
		btn.custom_minimum_size = Vector2(300, 40)
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.1, 0.15, 0.3, 0.85)
		style.border_color = Color(0.3, 0.5, 0.9, 0.8)
		style.set_border_width_all(1)
		style.set_corner_radius_all(6)
		style.set_content_margin_all(8)
		btn.add_theme_stylebox_override("normal", style)
		var hover_style = style.duplicate()
		hover_style.bg_color = Color(0.15, 0.25, 0.5, 0.95)
		hover_style.border_color = Color(0.4, 0.6, 1.0, 1.0)
		btn.add_theme_stylebox_override("hover", hover_style)
		var idx = i
		btn.pressed.connect(func(): _on_choice_selected(idx))
		choices_container.add_child(btn)

func _on_choice_selected(index: int):
	choices_container.hide()
	GameState.choice_made.emit(index)
	if on_choice_callback.is_valid():
		on_choice_callback.call(index)
		on_choice_callback = Callable()
	current_index += 1
	show_current_line()

func advance_dialogue():
	current_index += 1
	show_current_line()

func hide_dialogue():
	is_active = false
	dialogue_box.hide()
	choices_container.hide()
	if portrait_rect:
		portrait_rect.hide()
	if GameState.player:
		GameState.player.set_interacting(false)
	GameState.dialogue_ended.emit()
	if on_dialogue_end.is_valid():
		on_dialogue_end.call()
		on_dialogue_end = Callable()

func show_notification(text: String):
	var notif = Label.new()
	notif.text = text
	notif.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notif.add_theme_font_size_override("font_size", 20)
	notif.add_theme_color_override("font_color", Color(0.5, 0.8, 1.0))
	notif.position = Vector2(440, 100)
	add_child(notif)
	var tween = create_tween()
	tween.tween_property(notif, "position:y", 50, 0.5)
	tween.tween_interval(1.5)
	tween.tween_property(notif, "modulate:a", 0, 0.5)
	tween.finished.connect(func(): notif.queue_free())
