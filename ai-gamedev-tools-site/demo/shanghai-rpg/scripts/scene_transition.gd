extends Area2D

@export var target_scene: String = ""
@export var target_position: Vector2 = Vector2.ZERO
@export var requires_interaction: bool = false
@export var gate_quest: String = ""
@export var gate_flag: String = ""
@export var gate_message: String = "这里还不能通过，先完成当前任务。"

var player_in_area: bool = false

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _input(event):
	if requires_interaction and player_in_area:
		if event.is_action_pressed("interact"):
			try_transition()

func _on_body_entered(body: Node2D):
	if body.is_in_group("player"):
		player_in_area = true
		if not requires_interaction:
			try_transition()

func _on_body_exited(body: Node2D):
	if body.is_in_group("player"):
		player_in_area = false

func _check_gate() -> bool:
	if gate_flag != "" and not GameState.get_flag(gate_flag):
		return false
	if gate_quest != "":
		# Check if the player has progressed past this quest
		var quest_order = [
			"talk_shenyue", "explore_ballroom", "solve_password",
			"visit_institute", "solve_artifact", "explore_lab",
			"solve_circuit", "find_alley", "survive_chase",
			"confront_k", "goto_wukang", "final_choice"
		]
		var current_idx = quest_order.find(GameState.current_quest)
		var gate_idx = quest_order.find(gate_quest)
		if current_idx < gate_idx:
			return false
	return true

func try_transition():
	if not target_scene.is_empty():
		if not _check_gate():
			DialogueUI.show_notification(gate_message)
			return
		SceneManager.transition_to(target_scene, target_position)
