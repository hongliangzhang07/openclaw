extends Node

@onready var transition_rect: ColorRect = $CanvasLayer/TransitionRect

var is_transitioning: bool = false

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	transition_rect.modulate.a = 0.0
	transition_rect.show()

func transition_to(scene_path: String, player_pos: Vector2 = Vector2.ZERO, _type: String = "fade"):
	if is_transitioning:
		return
	is_transitioning = true
	await fade_transition(scene_path, player_pos)
	is_transitioning = false

func fade_transition(scene_path: String, player_pos: Vector2):
	var tween = create_tween()
	tween.tween_property(transition_rect, "modulate:a", 1.0, 0.5)
	await tween.finished
	var err = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("Failed to load scene: " + scene_path)
		is_transitioning = false
		return
	await get_tree().process_frame
	if player_pos != Vector2.ZERO and GameState.player:
		GameState.player.global_position = player_pos
	if not GameState.visited_scenes.has(scene_path):
		GameState.visited_scenes.append(scene_path)
	tween = create_tween()
	tween.tween_property(transition_rect, "modulate:a", 0.0, 0.5)
	await tween.finished
