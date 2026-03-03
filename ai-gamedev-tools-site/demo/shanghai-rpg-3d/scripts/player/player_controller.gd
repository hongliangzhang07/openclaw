extends CharacterBody3D

const SPEED = 7.0
const ROTATION_SPEED = 0.003
const JUMP_VELOCITY = 4.5

var camera_rotation_x := 0.0
var camera_rotation_y := 0.0
var mouse_captured := false

@onready var camera_pivot = $CameraPivot
@onready var camera = $CameraPivot/Camera3D
@onready var interact_ray = $InteractRay
@onready var interact_label = $InteractLabel

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	mouse_captured = true

func _unhandled_input(event):
	if event is InputEventMouseMotion and mouse_captured:
		camera_rotation_y -= event.relative.x * ROTATION_SPEED
		camera_rotation_x -= event.relative.y * ROTATION_SPEED
		camera_rotation_x = clampf(camera_rotation_x, -1.2, 0.5)
		camera_pivot.rotation = Vector3(camera_rotation_x, camera_rotation_y, 0)
	if event is InputEventMouseButton and event.pressed:
		if not mouse_captured:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			mouse_captured = true
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		mouse_captured = false

func _physics_process(delta):
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_dir = Vector2.ZERO
	if Input.is_action_pressed("move_forward"):
		input_dir.y -= 1
	if Input.is_action_pressed("move_back"):
		input_dir.y += 1
	if Input.is_action_pressed("move_left"):
		input_dir.x -= 1
	if Input.is_action_pressed("move_right"):
		input_dir.x += 1
	input_dir = input_dir.normalized()

	var forward = -camera_pivot.global_transform.basis.z
	forward.y = 0
	forward = forward.normalized()
	var right = camera_pivot.global_transform.basis.x
	right.y = 0
	right = right.normalized()

	var direction = (forward * -input_dir.y + right * input_dir.x)
	if direction.length() > 0:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		# Rotate player mesh to face movement direction
		var target_angle = atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, 0.15)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED * 0.2)
		velocity.z = move_toward(velocity.z, 0, SPEED * 0.2)

	move_and_slide()
	_check_interact()

func _check_interact():
	if interact_ray and interact_ray.is_colliding():
		var collider = interact_ray.get_collider()
		if collider and collider.has_method("get_npc_name"):
			interact_label.visible = true
			interact_label.text = "[E] 与 " + collider.get_npc_name() + " 交谈"
			if Input.is_action_just_pressed("interact"):
				collider.interact()
			return
	interact_label.visible = false
