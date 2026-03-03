extends Node3D
# 主城场景控制器 - GLB 模型加载 + 仙侠视觉效果

const MODEL_BASE = "http://49.235.78.111/npc-demo/models/"

# 地标配置: id -> {url, position, target_height, name}
var LANDMARKS := {
	"pearl_tower": {"url": MODEL_BASE + "buildings/pearl_tower.glb", "pos": Vector3(-15, 0, -20), "height": 18.0, "name": "通天塔"},
	"shanghai_tower": {"url": MODEL_BASE + "buildings/shanghai_tower.glb", "pos": Vector3(30, 0, -25), "height": 22.0, "name": "凌霄殿"},
	"swfc": {"url": MODEL_BASE + "buildings/swfc.glb", "pos": Vector3(20, 0, -20), "height": 20.0, "name": "天剑阁"},
	"jinmao": {"url": MODEL_BASE + "buildings/jinmao.glb", "pos": Vector3(10, 0, -25), "height": 16.0, "name": "金茂仙宫"},
	"bund_customs": {"url": MODEL_BASE + "buildings/bund_customs.glb", "pos": Vector3(-25, 0, 15), "height": 10.0, "name": "外滩海关"},
	"bund_hsbc": {"url": MODEL_BASE + "buildings/bund_hsbc.glb", "pos": Vector3(-35, 0, 10), "height": 10.0, "name": "外滩汇丰"},
	"peace_hotel": {"url": MODEL_BASE + "buildings/peace_hotel.glb", "pos": Vector3(-30, 0, 20), "height": 10.0, "name": "和平饭店"},
	"yuyuan": {"url": MODEL_BASE + "buildings/yuyuan.glb", "pos": Vector3(15, 0, 20), "height": 8.0, "name": "豫园"},
}

var _placeholder_nodes := {}  # id -> MeshInstance3D
var _loaded_models := {}      # id -> Node3D
var _player_placeholder: MeshInstance3D
var _player_model_loaded := false
var _loading_label: Label3D

func _ready():
	_setup_loading_ui()
	_create_placeholders()
	_create_spirit_particles()
	_create_river()
	_create_landmark_auras()
	# Start loading models
	GLBLoader.model_loaded.connect(_on_model_loaded)
	GLBLoader.model_failed.connect(_on_model_failed)
	GLBLoader.loading_progress.connect(_on_loading_progress)
	# Load player model first
	var player_node = $Player
	GLBLoader.load_glb("player", MODEL_BASE + "player.glb", player_node, {"target_height": 1.4, "no_rotate": false})
	# Load buildings with slight delay to not overwhelm
	_load_buildings_sequenced()

func _setup_loading_ui():
	_loading_label = Label3D.new()
	_loading_label.text = "加载模型中..."
	_loading_label.font_size = 32
	_loading_label.outline_size = 6
	_loading_label.modulate = Color(0.9, 0.85, 0.4, 1)
	_loading_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_loading_label.position = Vector3(0, 5, -5)
	add_child(_loading_label)

func _load_buildings_sequenced():
	var keys = LANDMARKS.keys()
	for i in range(keys.size()):
		var id = keys[i]
		var info = LANDMARKS[id]
		var holder = _placeholder_nodes[id].get_parent()
		# Use call_deferred to space out requests slightly
		await get_tree().create_timer(0.3 * i).timeout
		GLBLoader.load_glb(id, info["url"], holder, {"target_height": info["height"]})

func _create_placeholders():
	var buildings_node = $Buildings
	for id in LANDMARKS:
		var info = LANDMARKS[id]
		# Create holder node at landmark position
		var holder = Node3D.new()
		holder.name = id
		holder.position = info["pos"]
		buildings_node.add_child(holder)
		# Semi-transparent placeholder box
		var mesh_inst = MeshInstance3D.new()
		var box = BoxMesh.new()
		var h = info["height"]
		box.size = Vector3(h * 0.3, h, h * 0.3)
		mesh_inst.mesh = box
		mesh_inst.position.y = h * 0.5
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.4, 0.3, 0.7, 0.25)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(0.3, 0.2, 0.5, 1)
		mat.emission_energy_multiplier = 0.3
		mesh_inst.material_override = mat
		holder.add_child(mesh_inst)
		_placeholder_nodes[id] = mesh_inst
		# Name tag
		var tag = Label3D.new()
		tag.text = info["name"]
		tag.font_size = 24
		tag.outline_size = 5
		tag.modulate = Color(0.95, 0.85, 0.4, 0.8)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position = Vector3(0, h + 2, 0)
		holder.add_child(tag)

func _on_model_loaded(model_id: String, scene: Node3D):
	if model_id == "player":
		_on_player_loaded(scene)
		return
	# Building loaded - remove placeholder
	if _placeholder_nodes.has(model_id):
		var ph = _placeholder_nodes[model_id]
		if is_instance_valid(ph):
			ph.queue_free()
		_placeholder_nodes.erase(model_id)
	_loaded_models[model_id] = scene
	_update_loading_label()

func _on_player_loaded(scene: Node3D):
	_player_model_loaded = true
	# Hide the capsule placeholder
	var player = $Player
	var old_mesh = player.get_node_or_null("PlayerMesh")
	if old_mesh:
		old_mesh.visible = false
	_update_loading_label()

func _on_model_failed(model_id: String, error: String):
	print("[MainCity] Failed to load %s: %s" % [model_id, error])
	_update_loading_label()

func _on_loading_progress(model_id: String, status: String):
	if _loading_label and is_instance_valid(_loading_label):
		var remaining = _placeholder_nodes.size()
		if not _player_model_loaded:
			remaining += 1
		if remaining > 0:
			_loading_label.text = "加载中... (%d)" % remaining
		else:
			_loading_label.text = ""

func _update_loading_label():
	if not _loading_label or not is_instance_valid(_loading_label):
		return
	var remaining = _placeholder_nodes.size()
	if not _player_model_loaded:
		remaining += 1
	if remaining <= 0:
		_loading_label.queue_free()
		_loading_label = null

func _create_spirit_particles():
	# 灵气粒子 - 青色/金色小光点漂浮
	var particles = GPUParticles3D.new()
	particles.name = "SpiritParticles"
	particles.amount = 80
	particles.lifetime = 6.0
	particles.visibility_aabb = AABB(Vector3(-60, 0, -60), Vector3(120, 30, 120))
	var mat = ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(50, 15, 50)
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 30.0
	mat.initial_velocity_min = 0.3
	mat.initial_velocity_max = 0.8
	mat.gravity = Vector3(0, 0.1, 0)
	mat.scale_min = 0.08
	mat.scale_max = 0.2
	mat.color = Color(0.3, 0.9, 0.7, 0.7)
	var color_ramp = GradientTexture1D.new()
	var grad = Gradient.new()
	grad.set_color(0, Color(0.2, 0.9, 0.6, 0.0))
	grad.add_point(0.2, Color(0.3, 1.0, 0.8, 0.8))
	grad.add_point(0.5, Color(0.9, 0.85, 0.3, 0.9))
	grad.add_point(0.8, Color(0.3, 0.8, 1.0, 0.6))
	grad.set_color(1, Color(0.2, 0.6, 0.9, 0.0))
	color_ramp.gradient = grad
	mat.color_ramp = color_ramp
	particles.process_material = mat
	# Use simple sphere mesh for particles
	var draw_mesh = SphereMesh.new()
	draw_mesh.radius = 0.1
	draw_mesh.height = 0.2
	var draw_mat = StandardMaterial3D.new()
	draw_mat.emission_enabled = true
	draw_mat.emission = Color(0.5, 0.9, 0.7)
	draw_mat.emission_energy_multiplier = 2.0
	draw_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	draw_mat.albedo_color = Color(1, 1, 1, 0.8)
	draw_mesh.material = draw_mat
	particles.draw_pass_1 = draw_mesh
	particles.position = Vector3(0, 5, 0)
	add_child(particles)

func _create_river():
	# 黄浦灵河 - 蓝色半透明平面
	var river = MeshInstance3D.new()
	river.name = "HuangpuRiver"
	var plane = PlaneMesh.new()
	plane.size = Vector2(12, 120)
	river.mesh = plane
	var mat = ShaderMaterial.new()
	mat.shader = _create_water_shader()
	river.material_override = mat
	river.position = Vector3(-20, 0.05, 0)
	river.rotation.y = 0.15  # slight angle
	add_child(river)

func _create_water_shader() -> Shader:
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;
uniform vec4 water_color : source_color = vec4(0.1, 0.3, 0.7, 0.55);
uniform vec4 foam_color : source_color = vec4(0.4, 0.7, 1.0, 0.3);
uniform float wave_speed = 0.8;
uniform float wave_scale = 3.0;
void fragment() {
	vec2 uv = UV * wave_scale;
	float t = TIME * wave_speed;
	float wave1 = sin(uv.x * 4.0 + t) * 0.5 + 0.5;
	float wave2 = sin(uv.y * 3.0 + t * 0.7 + 1.5) * 0.5 + 0.5;
	float wave3 = sin((uv.x + uv.y) * 2.5 + t * 1.2) * 0.5 + 0.5;
	float combined = (wave1 + wave2 + wave3) / 3.0;
	vec4 col = mix(water_color, foam_color, combined * 0.4);
	ALBEDO = col.rgb;
	ALPHA = col.a + combined * 0.15;
}
"""
	return shader

func _create_landmark_auras():
	# 地标建筑底部发光光环
	for id in LANDMARKS:
		var info = LANDMARKS[id]
		# OmniLight at base
		var light = OmniLight3D.new()
		light.light_color = Color(0.4, 0.3, 0.8, 1)
		light.light_energy = 1.5
		light.omni_range = 8.0
		light.omni_attenuation = 1.5
		light.position = info["pos"] + Vector3(0, 1, 0)
		add_child(light)
		# Glowing ring at base
		var ring = MeshInstance3D.new()
		var torus = CylinderMesh.new()
		torus.top_radius = info["height"] * 0.2
		torus.bottom_radius = info["height"] * 0.2 + 0.3
		torus.height = 0.1
		ring.mesh = torus
		var ring_mat = StandardMaterial3D.new()
		ring_mat.albedo_color = Color(0.3, 0.5, 0.9, 0.3)
		ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_mat.emission_enabled = true
		ring_mat.emission = Color(0.3, 0.4, 0.9)
		ring_mat.emission_energy_multiplier = 1.5
		ring.material_override = ring_mat
		ring.position = info["pos"] + Vector3(0, 0.1, 0)
		add_child(ring)
