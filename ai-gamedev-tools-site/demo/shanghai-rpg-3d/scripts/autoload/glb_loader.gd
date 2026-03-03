extends Node
# GLB 运行时加载器 - 通过 HTTP 下载 GLB 并用 GLTFDocument 解析

signal model_loaded(model_id: String, scene: Node3D)
signal model_failed(model_id: String, error: String)
signal loading_progress(model_id: String, status: String)

var _loading := {}  # model_id -> {url, target_node, options}
var _cache := {}    # url -> PackedByteArray (optional caching)

func load_glb(model_id: String, url: String, parent: Node, options: Dictionary = {}) -> void:
	if _loading.has(model_id):
		return
	_loading[model_id] = {"url": url, "parent": parent, "options": options}
	loading_progress.emit(model_id, "downloading")
	var http = HTTPRequest.new()
	http.download_chunk_size = 65536
	http.timeout = 120
	http.use_threads = false
	add_child(http)
	http.request_completed.connect(_on_request_completed.bind(model_id, http))
	var err = http.request(url)
	if err != OK:
		http.queue_free()
		_loading.erase(model_id)
		model_failed.emit(model_id, "HTTP request failed: %d" % err)

func _on_request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, model_id: String, http: HTTPRequest) -> void:
	http.queue_free()
	if not _loading.has(model_id):
		return
	var info = _loading[model_id]
	_loading.erase(model_id)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		model_failed.emit(model_id, "HTTP error: result=%d code=%d" % [result, code])
		return
	if body.size() < 100:
		model_failed.emit(model_id, "Body too small: %d bytes" % body.size())
		return
	loading_progress.emit(model_id, "parsing")
	var gltf = GLTFDocument.new()
	var state = GLTFState.new()
	var err = gltf.append_from_buffer(body, "", state)
	if err != OK:
		model_failed.emit(model_id, "GLTF parse error: %d" % err)
		return
	var scene = gltf.generate_scene(state)
	if scene == null:
		model_failed.emit(model_id, "Failed to generate scene")
		return
	# Auto-fix orientation and scale
	var opts = info["options"]
	_auto_fix_model(scene, opts)
	# Add to parent
	var parent = info["parent"]
	if is_instance_valid(parent):
		parent.add_child(scene)
	loading_progress.emit(model_id, "done")
	model_loaded.emit(model_id, scene)

func _auto_fix_model(scene: Node3D, opts: Dictionary) -> void:
	# Wait one frame for AABB to be computed? No, do it immediately with manual calc
	var aabb = _compute_aabb(scene)
	var size = aabb.size
	var center = aabb.get_center()
	# Check if model is "lying down" (height < width * 0.5)
	var target_height = opts.get("target_height", 15.0)
	var max_dim = maxf(maxf(size.x, size.y), size.z)
	if max_dim < 0.001:
		return
	# Detect lying down: if Y is much smaller than X or Z
	if size.y < maxf(size.x, size.z) * 0.3 and not opts.get("no_rotate", false):
		scene.rotate_x(-PI / 2.0)
		# Recompute after rotation
		aabb = _compute_aabb(scene)
		size = aabb.size
		center = aabb.get_center()
		max_dim = maxf(maxf(size.x, size.y), size.z)
	# Scale to target height
	var scale_factor = target_height / max_dim
	if opts.has("scale"):
		scale_factor = opts["scale"]
	scene.scale = Vector3.ONE * scale_factor
	# Recompute after scale
	aabb = _compute_aabb(scene)
	center = aabb.get_center()
	# Offset so bottom sits at y=0
	var offset_y = -aabb.position.y
	scene.position.y += offset_y

func _compute_aabb(node: Node3D) -> AABB:
	var result = AABB()
	var first = true
	_collect_aabb(node, node.global_transform, result, first)
	return result

func _collect_aabb(node: Node, base_transform: Transform3D, result: AABB, first: bool) -> AABB:
	if node is MeshInstance3D:
		var mi = node as MeshInstance3D
		if mi.mesh:
			var mesh_aabb = mi.mesh.get_aabb()
			var t = base_transform.inverse() * mi.global_transform
			# Transform AABB corners
			for ix in [0, 1]:
				for iy in [0, 1]:
					for iz in [0, 1]:
						var corner = Vector3(
							mesh_aabb.position.x + mesh_aabb.size.x * ix,
							mesh_aabb.position.y + mesh_aabb.size.y * iy,
							mesh_aabb.position.z + mesh_aabb.size.z * iz
						)
						var world_corner = t * corner
						if first:
							result = AABB(world_corner, Vector3.ZERO)
							first = false
						else:
							result = result.expand(world_corner)
	for child in node.get_children():
		result = _collect_aabb(child, base_transform, result, first)
		if result.size.length() > 0:
			first = false
	return result
