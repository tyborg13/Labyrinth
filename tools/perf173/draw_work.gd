extends RefCounted
## Overlay-only witnesses for submitted draws and texture input payloads.
## Renderer counters measure compilations and net allocation separately.

static var active: bool
static var _draws: Dictionary
static var _seen_draws: Dictionary
static var _shader_info: Dictionary
static var _uploads: Array[Dictionary]
static var _recipes: Array[Dictionary]
static var _allocations: Array[Dictionary]
static var _threaded_allocations := Mutex.new()
static var first_session: bool
static var _prewarm_workers: Dictionary
static var _prewarm_events: Array[Dictionary]
static var _first_uploads: Dictionary
static var prewarm_submission_counts: Dictionary
static var uncovered_submissions: Array[Dictionary]
static var added_samples: Dictionary
static var loading_prewarm_us := {"billed_draws": 0, "setup": 0, "waits": 0, "work_overhead": 0}
static var first_loading_begin_us: int
static var first_loading_reveal_us: int
static var first_run_extra_us: int

static func loading_begin() -> void:
	if first_loading_begin_us == 0: first_loading_begin_us = Time.get_ticks_usec()

static func loading_reveal() -> void:
	if first_loading_reveal_us == 0 and first_loading_begin_us > 0:
		first_loading_reveal_us = Time.get_ticks_usec()

static func room_surfaces_covered(owner: Node) -> bool:
	# Same witness on shipping release and candidate. The helper used by
	# shipping prewarm scheduling was introduced after the release.
	var entry: RefCounted = owner.get("_room_entry")
	var board: CanvasItem = owner.get("board_view")
	return is_instance_valid(board) and board.is_visible_in_tree() and entry._base_alpha.has(board) \
		and board.modulate.a == 0.0 and entry.alpha == 0.0 \
		and owner._controller_focus_scope() == owner.ui_root

static func prewarm_started(worker: Node, phase: String) -> void:
	_prewarm_workers[worker.get_instance_id()] = {"phase": phase.to_lower(), "recipes": [], "worker": weakref(worker)}

static func prewarm_submitted(worker: Node, recipe_name: String) -> void:
	var entry: Dictionary = _prewarm_workers[worker.get_instance_id()]
	entry["recipes"].append(recipe_name)
	var phase: String = entry["phase"]
	prewarm_submission_counts[phase] = int(prewarm_submission_counts.get(phase, 0)) + 1
	var owner: Node = worker.get_parent()
	var allowed: bool = false
	match phase:
		"room_entry":
			allowed = room_surfaces_covered(owner)
		"loading_cover", "first_run_cover":
			var surface: Control = owner.get("_surface")
			allowed = is_instance_valid(surface) and surface.is_visible_in_tree() and surface.self_modulate.a == 1.0
		"title_idle":
			allowed = owner.get_tree().current_scene == owner and owner._controller_repeat_scope() == owner \
				and owner.menu_column.visible and not owner.settings_panel.visible
		"cover_intro":
			var black: ColorRect = owner.get_node_or_null("Black")
			allowed = (black != null and black.is_visible_in_tree() and black.color.a == 1.0) \
				or owner.has_method("_controller_repeat_scope")
	if not allowed:
		uncovered_submissions.append({"phase": phase, "recipe": recipe_name, "frame": Engine.get_process_frames()})

static func prewarm_rendered(worker: Node) -> void:
	var entry: Dictionary = _prewarm_workers[worker.get_instance_id()]
	_prewarm_events.append({"phase": entry["phase"], "recipes": entry["recipes"].duplicate(), "cancelled": false})
	entry["recipes"].clear()

static func prewarm_completed(worker: Node, recipe: Dictionary) -> void:
	var phase: String = _prewarm_workers[worker.get_instance_id()]["phase"]
	if phase != "first_run_cover" and not recipe.get("paid_cover", false): return
	if phase not in ["title_idle", "loading_cover", "first_run_cover"]: return
	var names: Dictionary = added_samples.get_or_add(phase, {})
	names[recipe["name"]] = true

static func prewarm_stopped(worker: Node, pending: int, in_flight: int) -> void:
	var id: int = worker.get_instance_id()
	var entry: Dictionary = _prewarm_workers[id]
	_prewarm_events.append({"phase": entry["phase"], "recipes": entry["recipes"].duplicate(),
		"cancelled": pending > 0 or in_flight > 0, "pending_recipes": pending, "unacknowledged_recipes": in_flight})
	_prewarm_workers.erase(id)

static func cover_cost(worker: Node, draw_usec: int, setup_usec: int, wait_usec: int) -> void:
	var entry: Dictionary = _prewarm_workers.get(worker.get_instance_id(), {})
	if entry.get("phase") != "loading_cover": return
	loading_prewarm_us["billed_draws"] += draw_usec
	loading_prewarm_us["setup"] += setup_usec
	loading_prewarm_us["waits"] += wait_usec

static func cover_wait(usec: int) -> void:
	loading_prewarm_us["waits"] += usec

static func take_prewarm() -> Dictionary:
	var phases: Array[String]
	for id: int in _prewarm_workers.keys():
		var entry: Dictionary = _prewarm_workers[id]
		var worker: Node = entry["worker"].get_ref()
		if not is_instance_valid(worker) or worker.is_queued_for_deletion() or not worker.is_inside_tree():
			_prewarm_workers.erase(id)
			continue
		if not phases.has(entry["phase"]): phases.append(entry["phase"])
	var events: Array[Dictionary] = _prewarm_events.duplicate()
	_prewarm_events.clear()
	return {"active_phases": phases, "events": events}

static func observe_item(item: CanvasItem) -> void:
	# Built-in CanvasItems do not expose their command buffers. Use the typed
	# witnesses below when available and retain shader identity elsewhere.
	var source: CanvasItem = item
	while source.use_parent_material and source.get_parent() is CanvasItem:
		source = source.get_parent()
	if not source.material is ShaderMaterial: return
	var command: String = "unknown"
	if item is Sprite2D or item is TextureRect: command = "texture_rect"
	elif item is ColorRect: command = "rect"
	elif item is Label: command = "glyph_quads"
	elif item is Polygon2D and item.texture != null:
		command = "polygon_uv_solid" if item.vertex_colors.is_empty() else "polygon_uv"
	observe(item, command, source.material)

static func tag(shader: Shader, source: Shader, site: String) -> void:
	var origin: String = source.resource_path
	if first_session and origin.is_empty(): origin = "inline:" + source.code.sha256_text()
	shader.set_meta(&"perf173_shader_origin", "%s (%s)" % [origin, site])

static func watch(item: CanvasItem, command: String) -> void:
	item.draw.connect(observe.bind(item, command))

static func observe(item: CanvasItem, command: String, observed_material: Material = null, observed_target: Viewport = null) -> void:
	if not active: return
	var material: Material = observed_material if observed_material != null else item.material
	var shader: Shader = (material as ShaderMaterial).shader if material is ShaderMaterial else null
	var origin: String = "canvas default"
	var blend: String = "blend_mix"
	if shader != null:
		var instance: int = shader.get_instance_id()
		if not _shader_info.has(instance):
			var code: String = shader.code
			origin = str(shader.get_meta(&"perf173_shader_origin", shader.resource_path))
			for mode: String in ["blend_mul", "blend_add", "blend_sub", "blend_premul_alpha", "blend_disabled"]:
				if code.contains(mode):
					blend = mode
					break
			if origin.is_empty(): origin = "inline:" + code.sha256_text()
			_shader_info[instance] = [origin, blend]
		var info: Array = _shader_info[instance]
		origin = info[0]
		blend = info[1]
	elif material is CanvasItemMaterial:
		blend = str((material as CanvasItemMaterial).blend_mode)
	var viewport: Viewport = observed_target if observed_target != null else item.get_viewport()
	var target: Dictionary = {"hdr_2d": viewport.use_hdr_2d, "transparent_bg": viewport.transparent_bg,
		"msaa_2d": int(viewport.msaa_2d), "canvas_filter": int(viewport.canvas_item_default_texture_filter)}
	var key: Array = [origin, command, blend, target]
	if _draws.has(key): return
	_draws[key] = {"shader_source": origin, "command": command, "blend": blend, "target": target,
		"canvas_item": str(item.name), "first_observed": not _seen_draws.has(key)}
	_seen_draws[key] = true

static func recipe(sample: CanvasItem, definition: Dictionary) -> void:
	if not active: return
	_recipes.append(definition)
	var command: String = definition.get("draw", "texture_rect")
	if command == "content_floor":
		for shape: String in ["polygon_uv_solid", "polygon_solid", "polygon_color", "line", "polyline"]:
			observe(sample, shape)
	elif command == "attack_outline":
		observe(sample, "polyline")
	elif command == "attack_marker" or command == "masked_exit":
		observe(sample, "polygon_solid")
		observe(sample, "polyline")
	elif command == "banner":
		observe(sample, "glyph_quads")
	else:
		observe(sample, command)

static func image(source: Image, origin: String, creating_site: String = "") -> ImageTexture:
	var texture: ImageTexture = ImageTexture.create_from_image(source)
	if active and source != null:
		var entry: Dictionary = {"source": origin, "bytes": source.get_data_size(), "format": source.get_format(),
			"size": [source.get_width(), source.get_height()]}
		if not creating_site.is_empty(): entry["creating_site"] = creating_site
		_record_upload(entry, origin)
	return texture

static func layered(texture: Texture2DArray, planes: Array[Image], origin: String) -> Error:
	var result: Error = texture.create_from_images(planes)
	if active and result == OK:
		var bytes: int = 0
		for plane: Image in planes: bytes += plane.get_data_size()
		_record_upload({"source": origin, "bytes": bytes, "layers": planes.size(),
			"format": planes.front().get_format()}, origin)
	return result

static func imported(path: String, resource: Resource, was_cached: bool, creating_site: String = "") -> void:
	if not active or was_cached or not resource is Texture2D: return
	var texture: Texture2D = resource
	# Query image format without reading pixels back from the renderer. The
	# imported texture may have extra mips and driver allocation padding.
	var entry: Dictionary = {"source": path, "bytes": null,
		"size": [texture.get_width(), texture.get_height()]}
	if not creating_site.is_empty(): entry["creating_site"] = creating_site
	if RenderingServer.get_rendering_device() != null:
		var format: Image.Format = RenderingServer.texture_get_format(texture.get_rid())
		entry["format"] = int(format)
		var bpp: int = {Image.FORMAT_L8: 1, Image.FORMAT_LA8: 2, Image.FORMAT_R8: 1,
			Image.FORMAT_RG8: 2, Image.FORMAT_RGB8: 3, Image.FORMAT_RGBA8: 4,
			Image.FORMAT_RGBAH: 8, Image.FORMAT_RGBAF: 16}.get(format, 0)
		if bpp > 0: entry["base_level_bytes"] = bpp * texture.get_width() * texture.get_height()
	_record_upload(entry, path)

static func _record_upload(entry: Dictionary, origin: String) -> void:
	if first_session:
		entry["first_observed"] = not _first_uploads.has(origin)
		_first_uploads[origin] = true
	_uploads.append(entry)

# Some rim-mask allocations execute on the rendering thread. They carry no
# CPU pixels, but their intrinsic size can still be named independently of VRAM.
static func r8_allocation(format: RDTextureFormat, origin: String) -> void:
	_threaded_allocations.lock()
	_allocations.append({"source": origin, "bytes": format.width * format.height,
		"size": [format.width, format.height], "kind": "R8 storage allocation"})
	_threaded_allocations.unlock()

static func take() -> Dictionary:
	_threaded_allocations.lock()
	var allocations: Array[Dictionary] = _allocations
	var empty: Array[Dictionary]
	_allocations = empty
	_threaded_allocations.unlock()
	var result: Dictionary = {"draw_candidates": _draws.values(), "texture_submissions": _uploads,
		"prewarm_submissions": _recipes, "texture_allocations": allocations}
	_draws = {}
	var uploads: Array[Dictionary]
	_uploads = uploads
	var recipes: Array[Dictionary]
	_recipes = recipes
	return result
