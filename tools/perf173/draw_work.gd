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

static func tag(shader: Shader, source: Shader, site: String) -> void:
	shader.set_meta(&"perf173_shader_origin", "%s (%s)" % [source.resource_path, site])

static func watch(item: CanvasItem, command: String) -> void:
	item.draw.connect(observe.bind(item, command))

static func observe(item: CanvasItem, command: String) -> void:
	if not active: return
	var material: Material = item.material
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
	var viewport: Viewport = item.get_viewport()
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
	else:
		observe(sample, command)

static func image(source: Image, origin: String) -> ImageTexture:
	var texture: ImageTexture = ImageTexture.create_from_image(source)
	if active and source != null:
		_uploads.append({"source": origin, "bytes": source.get_data_size(), "format": source.get_format(),
			"size": [source.get_width(), source.get_height()]})
	return texture

static func layered(texture: Texture2DArray, planes: Array[Image], origin: String) -> Error:
	var result: Error = texture.create_from_images(planes)
	if active and result == OK:
		var bytes: int = 0
		for plane: Image in planes: bytes += plane.get_data_size()
		_uploads.append({"source": origin, "bytes": bytes, "layers": planes.size(),
			"format": planes.front().get_format()})
	return result

static func imported(path: String, resource: Resource, was_cached: bool) -> void:
	if not active or was_cached or not resource is Texture2D: return
	var texture: Texture2D = resource
	# Query image format without reading pixels back from the renderer. The
	# imported texture may have extra mips and driver allocation padding.
	var entry: Dictionary = {"source": path, "bytes": null,
		"size": [texture.get_width(), texture.get_height()]}
	if RenderingServer.get_rendering_device() != null:
		var format: Image.Format = RenderingServer.texture_get_format(texture.get_rid())
		entry["format"] = int(format)
		var bpp: int = {Image.FORMAT_L8: 1, Image.FORMAT_LA8: 2, Image.FORMAT_R8: 1,
			Image.FORMAT_RG8: 2, Image.FORMAT_RGB8: 3, Image.FORMAT_RGBA8: 4,
			Image.FORMAT_RGBAH: 8, Image.FORMAT_RGBAF: 16}.get(format, 0)
		if bpp > 0: entry["base_level_bytes"] = bpp * texture.get_width() * texture.get_height()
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
