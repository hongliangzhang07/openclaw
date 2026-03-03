extends CharacterBody2D
class_name NPC

@export var npc_id: String = ""
@export var npc_name: String = "NPC"
@export var npc_color: Color = Color.WHITE
@export var dialogue_lines: Array[String] = []
@export var portrait_path: String = ""

@onready var sprite: Sprite2D = $Sprite2D

var current_dialogue_index: int = 0
# Multi-stage dialogue: array of {condition: Callable, lines: Array}
var dialogue_stages: Array = []
var interact_callback: Callable

func _ready():
	add_to_group("npc")

func set_dialogue_stages(stages: Array):
	dialogue_stages = stages

func get_current_lines() -> Array:
	# Check stages in reverse order (later stages = higher priority)
	for i in range(dialogue_stages.size() - 1, -1, -1):
		var stage = dialogue_stages[i]
		if stage.has("condition") and stage["condition"].call():
			return stage["lines"]
	# Fallback to export dialogue_lines
	if not dialogue_lines.is_empty():
		var arr: Array = []
		for line in dialogue_lines:
			arr.append(line)
		return arr
	return ["……"]

func interact(_player: CharacterBody2D):
	if interact_callback.is_valid():
		interact_callback.call(_player)
		return
	var lines = get_current_lines()
	DialogueUI.show_dialogue(lines, npc_name, npc_color, portrait_path)
