extends Control

@onready var new_game_btn: Button = $VBoxContainer/NewGameButton
@onready var continue_btn: Button = $VBoxContainer/ContinueButton
@onready var exit_btn: Button = $VBoxContainer/ExitButton
@onready var title_label: Label = $Title
@onready var bg_texture: TextureRect = $BgTexture
@onready var particles_node: Node2D = $Particles

var glow_tween: Tween
var particle_timer: float = 0.0

func _ready():
	new_game_btn.pressed.connect(_on_new_game)
	continue_btn.pressed.connect(_on_continue)
	exit_btn.pressed.connect(_on_exit)
	continue_btn.disabled = true
	# Load background
	var bg = load("res://assets/ui/title_bg.png")
	if bg:
		bg_texture.texture = bg
	# Start title glow animation
	_start_glow()
	# Fade in
	modulate.a = 0.0
	var fade = create_tween()
	fade.tween_property(self, "modulate:a", 1.0, 1.0)

func _process(delta):
	# Spawn floating blue particles
	particle_timer += delta
	if particle_timer >= 0.15:
		particle_timer = 0.0
		_spawn_particle()

func _start_glow():
	glow_tween = create_tween().set_loops()
	glow_tween.tween_property(title_label, "modulate:a", 0.7, 1.5).set_trans(Tween.TRANS_SINE)
	glow_tween.tween_property(title_label, "modulate:a", 1.0, 1.5).set_trans(Tween.TRANS_SINE)

func _spawn_particle():
	if not particles_node:
		return
	var p = ColorRect.new()
	var s = randf_range(2, 5)
	p.size = Vector2(s, s)
	p.color = Color(0.3, 0.5, 1.0, randf_range(0.3, 0.7))
	p.position = Vector2(randf_range(0, 1280), randf_range(500, 720))
	particles_node.add_child(p)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(p, "position:y", randf_range(-50, 200), randf_range(3.0, 6.0))
	tw.tween_property(p, "modulate:a", 0.0, randf_range(3.0, 6.0))
	tw.chain().tween_callback(p.queue_free)

func _on_new_game():
	GameState.current_chapter = "prologue"
	GameState.inventory.clear()
	GameState.flags.clear()
	GameState.aria_battery = 87
	GameState.collected_fragments = 0
	SceneManager.transition_to("res://scenes/bund_street.tscn", Vector2(640, 400))

func _on_continue():
	pass

func _on_exit():
	get_tree().quit()
