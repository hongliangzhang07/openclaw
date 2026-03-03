extends CharacterBody2D

@export var speed: float = 150.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var interaction_area: Area2D = $InteractionArea

var facing_direction: Vector2 = Vector2.DOWN
var is_interacting: bool = false
var scan_cooldown: float = 0.0

func _ready():
	add_to_group("player")
	GameState.player = self

func _physics_process(delta):
	if scan_cooldown > 0:
		scan_cooldown -= delta

	if is_interacting:
		return

	var input_dir = Vector2.ZERO
	input_dir.x = Input.get_axis("move_left", "move_right")
	input_dir.y = Input.get_axis("move_up", "move_down")

	if input_dir != Vector2.ZERO:
		input_dir = input_dir.normalized()
		facing_direction = input_dir

	velocity = input_dir * speed
	move_and_slide()

	if Input.is_action_just_pressed("interact"):
		try_interact()

	if Input.is_action_just_pressed("aria_scan"):
		try_scan()

func try_interact():
	var bodies = interaction_area.get_overlapping_bodies()
	for body in bodies:
		if body.has_method("interact"):
			body.interact(self)
			return
	var areas = interaction_area.get_overlapping_areas()
	for area in areas:
		if area.get_parent().has_method("interact"):
			area.get_parent().interact(self)
			return

func try_scan():
	if scan_cooldown > 0:
		return
	if is_interacting:
		return
	scan_cooldown = 1.0
	var result = GameState.aria_scan()
	if result["success"]:
		_show_scan_effect()
	var lines: Array = ["[ARIA]" + result["message"]]
	DialogueUI.show_dialogue(lines, "ARIA", Color(0.3, 0.6, 1.0))

func _show_scan_effect():
	# Visual scan pulse
	var pulse = ColorRect.new()
	pulse.size = Vector2(120, 120)
	pulse.position = Vector2(-60, -60)
	pulse.color = Color(0.2, 0.5, 1.0, 0.3)
	pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pulse)
	var tw = create_tween()
	tw.tween_property(pulse, "scale", Vector2(3, 3), 0.5)
	tw.parallel().tween_property(pulse, "modulate:a", 0.0, 0.5)
	tw.finished.connect(func(): pulse.queue_free())

func set_interacting(state: bool):
	is_interacting = state
	velocity = Vector2.ZERO

func save_position() -> Vector2:
	return global_position

func load_position(pos: Vector2):
	global_position = pos
