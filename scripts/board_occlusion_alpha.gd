extends RefCounted

# Stable rest-pose occupancy, separate from the live pose used by the rim shader.
# Only mask creation reads texture pixels. Geometry queries reuse these 25% masks.
const MASK_SCALE: float = 0.25
const OPAQUE_ALPHA: float = 0.5
const SHEET_WORD_TEXELS: int = 8
# Filter alpha before thresholding; nearest reduction aliases thin gear edges.
const RESAMPLE: int = Image.INTERPOLATE_BILINEAR
const Assets = preload("res://scripts/asset_loader.gd")
const ImportedImage = preload("res://scripts/room_import_image.gd")
const AssetsRig = preload("res://scripts/protagonist_cutout/rig.gd")
var masks: Dictionary = {}
var builds: int = 0
var queries: int = 0
var _coverage_cache: Dictionary = {}
var _contact_cache: Dictionary = {}
var _floor_masks: Dictionary = {}
var _sheet_masks: Dictionary = {}
var _fill_sprite_masks: Dictionary = {}
var _rest_geometry: Dictionary = {}
var campfire_adoptions: int
var campfire_fallback_crops: int
var campfire_adopted_file: String
var _campfire_regions: Dictionary
var _campfire_keys: Dictionary

# Each authored sheet row shares one footprint over its animation cycle.
# Palette index zero is transparent in the production GroundFx shader.
func _sheet_mask(part: Dictionary) -> Dictionary:
	var texture: Texture2D = part["mask_texture"]
	var region: Rect2i = part["mask_region"]
	var key: Array = [texture, region]
	if _sheet_masks.has(key): return _sheet_masks[key]
	var image: Image = _actions.source_images.image_for(texture)
	if image == null or image.is_empty(): return {}
	if image.is_compressed() and image.decompress() != OK: return {}
	var size: Vector2i = part["sheet_cells"]
	var bits := _sheet_coverage(image, region, size, part["sheet_frames"])
	var mask: Dictionary = {"size": size, "bits": bits}
	_sheet_masks[key] = mask
	return mask

static func _sheet_coverage(image: Image, region: Rect2i, size: Vector2i, frames: int) -> PackedByteArray:
	var bits := PackedByteArray()
	bits.resize(size.x * size.y)
	var image_bounds := Rect2i(Vector2i.ZERO, image.get_size())
	var sampled := Rect2i(region.position, Vector2i(size.x * frames, size.y))
	if image.get_format() == Image.FORMAT_L8 and image_bounds.encloses(sampled):
		_indexed_sheet_coverage(image, region, size, frames, bits)
	else:
		for y: int in size.y:
			for x: int in size.x:
				for frame: int in frames:
					var point := region.position + Vector2i(frame * size.x + x, y)
					if not image_bounds.has_point(point) or image.get_pixelv(point).r < 0.5 / 255.0: continue
					bits[y * size.x + x] = 1
					break
	return bits

# L8 sheet colours are integer palette indices. Reading the bytes avoids
# constructing a Color per sampled texel while keeping the same nonzero union.
static func _indexed_sheet_coverage(image: Image, region: Rect2i, size: Vector2i, frames: int,
		bits: PackedByteArray) -> void:
	var pixels: PackedByteArray = image.get_data()
	var stride: int = image.get_width()
	var aligned_width: int = size.x - size.x % SHEET_WORD_TEXELS
	for y: int in size.y:
		var start: int = (region.position.y + y) * stride + region.position.x
		var row: int = y * size.x
		for x: int in range(0, aligned_width, SHEET_WORD_TEXELS):
			var combined: int = 0
			var address: int = start + x
			for frame: int in frames:
				combined |= pixels.decode_u64(address)
				address += size.x
			# OR keeps a byte at zero exactly when all frames are transparent.
			for offset: int in SHEET_WORD_TEXELS:
				bits[row + x + offset] = int((combined & 0xff) != 0)
				combined >>= 8
		for x: int in range(aligned_width, size.x):
			var address: int = start + x
			for frame: int in frames:
				if pixels[address] != 0:
					bits[row + x] = 1
					break
				address += size.x

func floor_mask(source: Dictionary) -> Dictionary:
	var rect: Rect2 = source["rect"]
	var diamond: PackedVector2Array = source["diamond"]
	var parts: Array = source["parts"]
	var key: String = source["key"]
	var signature: Array = [rect, diamond, parts]
	var cached: Dictionary = _floor_masks.get(key, {})
	if cached.get("signature") == signature: return cached["mask"]
	var prepared: Array[Dictionary]
	for part: Dictionary in parts:
		var mask: Dictionary = _sheet_mask(part) if part.has("sheet_cells") else mask_for(part)
		if not mask.is_empty(): prepared.append(part.merged({"mask": mask}))
	var size := Vector2i((rect.size * MASK_SCALE).ceil()).max(Vector2i.ONE)
	var bits := PackedByteArray()
	bits.resize(size.x * size.y)
	var points := PackedVector2Array()
	var center: Vector2 = (diamond[0] + diamond[2]) * 0.5
	var half_size: Vector2 = (diamond[2] - diamond[0] + diamond[1] - diamond[3]) * 0.5
	for y: int in size.y:
		for x: int in size.x:
			var uv := (Vector2(x, y) + Vector2(0.5, 0.5)) / Vector2(size)
			var point: Vector2 = rect.position + rect.size * uv
			var from_center: Vector2 = (point - center).abs() / half_size
			var occupied: bool = from_center.x + from_center.y <= 1.0
			if not occupied:
				for part: Dictionary in prepared:
					if opaque_at(part, point):
						occupied = true
						break
			if not occupied: continue
			bits[y * size.x + x] = 1
			points.append(uv)
	var texture: Texture2D = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_L8, _white_bits(bits)))
	var mask: Dictionary = {"size": size, "bits": bits, "points": points, "key": texture.get_instance_id(), "texture": texture, "grid_samples": true}
	_floor_masks[key] = {"signature": signature, "mask": mask}
	return mask

static func _white_bits(bits: PackedByteArray) -> PackedByteArray:
	var pixels := bits.duplicate()
	for index: int in pixels.size(): pixels[index] *= 255
	return pixels

static func occupancy_image(mask: Dictionary) -> Image:
	var size: Vector2i = mask["size"]
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_L8, _white_bits(mask["bits"]))
	image.convert(Image.FORMAT_RGBA8)
	return image

func mask_for(source: Dictionary, campfire: bool = false) -> Dictionary:
	var texture: Texture2D = source.get("mask_texture")
	if texture == null: return {}
	var region: Rect2i = source.get("mask_region", Rect2i())
	var pose: String = str(source.get("mask_pose", "rest"))
	var key: String = "%d:%s:%s" % [texture.get_instance_id(), str(region), pose]
	if masks.has(key): return masks[key]
	var geometry_key: Array = [texture.get_instance_id(), region]
	var geometry: Dictionary = _rest_geometry.get(geometry_key, {})
	if geometry.is_empty():
		if campfire:
			geometry = mask_from_image(campfire_region(texture, region), key)
		else:
			geometry = mask_from_image(_actions.source_images.image_for(texture), key, region)
		if not geometry.is_empty():
			geometry["raster_geometry"] = geometry_key
			_rest_geometry[geometry_key] = geometry
	var mask: Dictionary = geometry if geometry.is_empty() or geometry["key"] == key else geometry.merged({"key": key}, true)
	if not mask.is_empty(): masks[key] = mask
	if not mask.is_empty(): mask["texture"] = texture
	return mask

func campfire_regions() -> Dictionary:
	return _campfire_regions

func retain_campfire_regions(referenced: Dictionary) -> void:
	for key: Array in _campfire_regions.keys():
		if not referenced.has(key): _campfire_regions.erase(key)

func uses_campfire_crop(key: Variant) -> bool:
	return _campfire_keys.has(key)

func campfire_region(texture: Texture2D, region: Rect2i) -> Image:
	var key: Array = [texture, region]
	if _campfire_regions.has(key): return _campfire_regions[key]
	var image: Image
	var atlas := texture as AtlasTexture
	if atlas != null and atlas.atlas != null and atlas.region.has_area() and not region.has_area():
		var source: Assets.BonfirePayload = Assets.bonfire_payload(atlas.atlas)
		if source != null:
			image = source.crop(Rect2i(atlas.region))
			campfire_adoptions += 1
			campfire_adopted_file = source.file
		else:
			campfire_fallback_crops += 1
			image = _actions.source_images.image_for(texture)
		if image != null and not image.is_empty(): image.convert(Image.FORMAT_RGBA8)
	else:
		image = _actions.source_images.image_for(texture)
		if image != null and not image.is_empty():
			if image.is_compressed():
				image = image.duplicate() as Image
				if image.decompress() != OK: image = null
			if image != null:
				image = image.get_region(region) if region.has_area() else image.duplicate() as Image
				image.convert(Image.FORMAT_RGBA8)
	_campfire_regions[key] = image
	return image

func mask_from_image(image: Image, key: String, region: Rect2i = Rect2i()) -> Dictionary:
	if masks.has(key): return masks[key]
	if image == null or image.is_empty(): return {}
	image = image.duplicate() as Image
	if image.is_compressed() and image.decompress() != OK: return {}
	if region.has_area(): image = image.get_region(region)
	var dimensions := Vector2i(maxi(1, ceili(image.get_width() * MASK_SCALE)), maxi(1, ceili(image.get_height() * MASK_SCALE)))
	image.resize(dimensions.x, dimensions.y, RESAMPLE)
	image.convert(Image.FORMAT_RGBA8)
	var rgba: PackedByteArray = image.get_data()
	var bits := PackedByteArray()
	bits.resize(dimensions.x * dimensions.y)
	var mask: Dictionary = _occupancy(bits, dimensions, key, rgba)
	masks[key] = mask
	builds += 1
	return mask

static func _occupancy(bits: PackedByteArray, dimensions: Vector2i, key: Variant, rgba: PackedByteArray = PackedByteArray()) -> Dictionary:
	var points := PackedVector2Array()
	var start: Vector2i = dimensions
	var end := Vector2i.ZERO
	for y: int in dimensions.y:
		for x: int in dimensions.x:
			var index: int = y * dimensions.x + x
			if not rgba.is_empty() and float(rgba[index * 4 + 3]) / 255.0 > OPAQUE_ALPHA: bits[index] = 1
			if bits[index] == 0: continue
			var cell := Vector2i(x, y)
			start = start.min(cell)
			end = end.max(cell + Vector2i.ONE)
			points.append((Vector2(cell) + Vector2.ONE * 0.5) / Vector2(dimensions))
	var bounds := Rect2()
	if not points.is_empty():
		bounds = Rect2(Vector2(start) / Vector2(dimensions), Vector2(end - start) / Vector2(dimensions))
	return {"key": key, "size": dimensions, "bits": bits, "points": points, "bounds": bounds, "grid_samples": true}

static func opaque_bounds(source: Dictionary) -> Rect2:
	var box: Rect2 = source.get("mask", {}).get("bounds", Rect2())
	var rect: Rect2 = source["rect"]
	if source.get("mask_flip", false): box.position.x = 1.0 - box.end.x
	return Rect2(rect.position + box.position * rect.size, box.size * rect.size)

# Use the same occupancy scale as rest. Rasterize the actual displayed rig's
# sprites and skinned mesh triangles, without a synchronous GPU readback.
# Analyze shader source once per layout. Uniform declarations in source also
# cover instance uniforms and samplers with a Shader-owned default texture.
class ShaderCoverage extends RefCounted:
	const CACHE_META := &"_rim_shader_coverage"
	const ALL := 15
	const ALPHA := 8
	static var _comments := RegEx.create_from_string("\"(?:\\\\.|[^\"\\\\])*\"(*SKIP)(*F)|(?s:/\\*.*?\\*/)|//[^\\n]*")
	static var _include := RegEx.create_from_string("(?m)^\\s*#\\s*include\\s+\"([^\"]+)\"[^\\n]*")
	static var _include_marker := RegEx.create_from_string("(?m)^@@[<>][^\\n]*")
	static var _uniform := RegEx.create_from_string("\\b(?:(instance|global)\\s+)?uniform\\s+(?:(?:lowp|mediump|highp)\\s+)?(\\w+)(?:\\s*\\[[^;]+?\\]\\s*|\\s+)(\\w+)([^;]*);")
	static var _statement := RegEx.create_from_string("([^;{}]+)?([;{}])")
	static var _assignment := RegEx.create_from_string("^(?:\\w+\\s+)?(\\w+)(?:\\s*\\.\\s*([xyzwrgbastpq]+))?\\s*([+*/-]?=)\\s*(.+)$")
	static var _identifier := RegEx.create_from_string("\\b([a-zA-Z_]\\w*)(?:\\s*\\.\\s*([xyzwrgbastpq]+))?\\b(\\s*\\[)?")
	static var _entry := RegEx.create_from_string("^void\\s+(vertex|fragment)\\s*\\(\\s*\\)$")
	static var _call := RegEx.create_from_string("\\b\\w+\\s*\\(")
	static var _alpha_constructor := RegEx.create_from_string("^vec4\\s*\\((.*),([^,()]*)\\)$")
	static var _opacity := RegEx.create_from_string("^(COLOR\\s*\\.\\s*[aw]|ALPHA)\\s*(\\*=|=)\\s*(.+)$")
	static var _time := RegEx.create_from_string("\\bTIME\\b")
	var shader_id: int = 0
	var parameters: Dictionary = {}
	var coverage: Dictionary = {}
	var opacity_terms: Array[StringName]
	var reads_time: bool = false
	var revision: int = 0
	var dirty: bool = true

	static func for_shader(shader: Shader) -> ShaderCoverage:
		var cached: ShaderCoverage = shader.get_meta(CACHE_META) if shader.has_meta(CACHE_META) else null
		if cached == null or cached.shader_id != shader.get_instance_id():
			cached = ShaderCoverage.new()
			cached.shader_id = shader.get_instance_id()
			shader.changed.connect(cached.invalidate)
			shader.set_meta(CACHE_META, cached)
		cached.refresh(shader)
		return cached

	func invalidate() -> void:
		dirty = true
		revision += 1

	func refresh(shader: Shader) -> void:
		if not dirty: return
		dirty = false
		parameters.clear()
		opacity_terms.clear()
		reads_time = false
		var code: String = _shader_source(shader).replace("\n", " ").replace("\r", " ")
		for declaration: RegExMatch in _uniform.search_all(code):
			var name := StringName(declaration.get_string(3))
			var type: String = declaration.get_string(2)
			var value: Variant
			var tail: String = declaration.get_string(4).get_slice("=", 1).strip_edges()
			if type.begins_with("sampler"):
				value = shader.get_default_texture_parameter(name)
			elif type == "float" and tail.is_valid_float():
				value = tail.to_float()
			parameters[name] = [declaration.get_string(1), type, value]
		coverage = _coverage_dependencies(code, shader.get_mode() == Shader.MODE_SPATIAL)

	static func _shader_source(shader: Shader) -> String:
		var code: String = _comments.sub(shader.code, " ", true)
		if not code.contains("#"): return code
		# Godot has already expanded includes and macros for a real renderer.
		var native_code: String = RenderingServer.shader_get_code(shader.get_rid())
		if not native_code.is_empty():
			return _comments.sub(_include_marker.sub(native_code, "", true), " ", true)
		# The dummy renderer stores no shader source. Follow ShaderInclude
		# resources here so headless coverage uses the same include paths.
		return _expand_includes(code, shader.resource_path, {})

	static func _expand_includes(code: String, owner_path: String, visited: Dictionary) -> String:
		var expanded: String
		var cursor: int = 0
		for directive: RegExMatch in _include.search_all(code):
			expanded += code.substr(cursor, directive.get_start() - cursor)
			cursor = directive.get_end()
			var path: String = directive.get_string(1)
			if path.is_relative_path():
				var folder: String = owner_path.get_base_dir() if not owner_path.is_empty() else "res://"
				path = folder.path_join(path)
			path = path.simplify_path()
			if visited.has(path) or not ResourceLoader.exists(path, "ShaderInclude"): continue
			var include := ResourceLoader.load(path, "ShaderInclude") as ShaderInclude
			if include == null: continue
			visited[path] = true
			expanded += "\n" + _expand_includes(_comments.sub(include.code, " ", true), path, visited) + "\n"
		return expanded + code.substr(cursor)

	func value(material: ShaderMaterial, item: CanvasItem, name: StringName) -> Variant:
		var declaration: Array = parameters[name]
		var override: Variant
		match declaration[0]:
			"instance": override = item.get_instance_shader_parameter(name)
			"global": return null
			_: override = material.get_shader_parameter(name)
		return declaration[2] if override == null else override

	func opacity(material: ShaderMaterial, item: CanvasItem) -> float:
		var result: float = 1.0
		for name: StringName in opacity_terms:
			var multiplier: Variant = value(material, item, name)
			if multiplier != null: result *= float(multiplier)
		return result

	static func material_for(item: CanvasItem) -> Material:
		var owner: CanvasItem = item
		while owner.use_parent_material:
			if owner.top_level: return owner.material
			owner = owner.get_parent() as CanvasItem
			if owner == null: return null
		return owner.material

	func _coverage_dependencies(code: String, spatial: bool) -> Dictionary:
		var writes: Array[Array]
		var controls: Array[String]
		var fragment_writes: Array[String]
		var previous: String
		var scope: String
		var inputs: Dictionary = {&"COLOR": ALPHA, &"VERTEX": ALL, &"UV": ALL, &"POINT_SIZE": ALL}
		if spatial: inputs[&"ALPHA"] = 1
		for token: RegExMatch in _statement.search_all(code):
			var body: String = token.get_string(1).strip_edges()
			match token.get_string(2):
				"{":
					if body.begins_with("if"):
						controls.append(body)
					elif body.begins_with("else") and not previous.is_empty():
						controls.append(previous + " " + body)
					else:
						var entry: RegExMatch = _entry.search(body)
						if not controls.is_empty() or entry == null: return _all_uniforms(code)
						scope = entry.get_string(1)
						controls.append("")
				"}":
					if not body.is_empty() or controls.is_empty(): return _all_uniforms(code)
					previous = controls.pop_back()
				";":
					if controls.is_empty(): continue
					if body == "discard":
						for condition: String in controls: _read_inputs(inputs, condition, ALL)
						continue
					if scope == "fragment" and controls.size() == 1:
						fragment_writes.append(body)
					var assign: RegExMatch = _assignment.search(body)
					if assign == null: return _all_uniforms(code)
					var target := StringName(assign.get_string(1))
					var lanes: String = assign.get_string(2)
					writes.append([target, lanes, assign.get_string(4), " ".join(controls)])
		if not controls.is_empty(): return _all_uniforms(code)
		# Follow data and branch conditions from alpha/geometry. Merge writes
		# conservatively across branches, tracking component reads separately.
		var changed: bool = true
		while changed:
			var before: Dictionary = inputs.duplicate()
			for write: Array in writes:
				var requested: int = inputs.get(write[0], 0)
				var swizzle: String = write[1]
				if not swizzle.is_empty(): requested = _swizzle_read(swizzle, requested)
				if requested == 0: continue
				_read_inputs(inputs, write[2], requested)
				_read_inputs(inputs, write[3], ALL)
			changed = inputs != before
		reads_time = int(inputs.get(&"TIME", 0)) != 0
		for statement: String in fragment_writes:
			_collect_opacity(statement, inputs.has(&"ALPHA"))
		var relevant: Dictionary = {}
		for name: StringName in parameters:
			if int(inputs.get(name, 0)) != 0: relevant[name] = inputs[name]
		return relevant

	func _collect_opacity(statement: String, reads_alpha: bool) -> void:
		var product: RegExMatch = _opacity.search(statement)
		if product == null: return
		var target: String = product.get_string(1).replace(" ", "").replace("	", "")
		if target == "ALPHA" and not reads_alpha: return
		var terms: Array[StringName]
		var self_read: bool = false
		for factor: String in _unparenthesize(product.get_string(3)).split("*"):
			var term: String = _unparenthesize(factor)
			var normalized: String = term.replace(" ", "").replace("\t", "")
			if normalized == target or (target in ["COLOR.a", "COLOR.w"] and normalized in ["COLOR.a", "COLOR.w"]):
				if self_read: return
				self_read = true
				continue
			var name := StringName(term)
			if not parameters.has(name) or parameters[name][1] != "float": return
			terms.append(name)
		if (product.get_string(2) == "=") == self_read:
			opacity_terms.append_array(terms)

	static func _unparenthesize(expression: String) -> String:
		var result: String = expression.strip_edges()
		while result.begins_with("(") and result.ends_with(")"):
			var depth: int = 0
			var end: int = -1
			for index: int in result.length():
				if result[index] == "(": depth += 1
				elif result[index] == ")": depth -= 1
				if depth == 0:
					end = index
					break
			if end != result.length() - 1: break
			result = result.substr(1, result.length() - 2).strip_edges()
		return result

	func _all_uniforms(code: String) -> Dictionary:
		opacity_terms.clear()
		reads_time = _time.search(code) != null
		var result: Dictionary = {}
		for name: StringName in parameters: result[name] = ALL
		return result

	static func _read_inputs(inputs: Dictionary, expression: String, requested: int) -> void:
		if requested == ALPHA:
			var constructor: RegExMatch = _alpha_constructor.search(expression)
			if constructor != null:
				expression = constructor.get_string(2)
				requested = ALL
		if _call.search(expression) != null: requested = ALL
		for match_: RegExMatch in _identifier.search_all(expression):
			var name := StringName(match_.get_string(1))
			var swizzle: String = match_.get_string(2)
			var lanes: int = requested if swizzle.is_empty() else _swizzle_write(swizzle, requested)
			# A runtime index can select any component or array element.
			if not match_.get_string(3).is_empty(): lanes = ALL
			inputs[name] = int(inputs.get(name, 0)) | lanes

	static func _swizzle_read(swizzle: String, lanes: int) -> int:
		var result: int = 0
		for index: int in swizzle.length():
			if lanes & _lane(swizzle[index]): result |= 1 << index
		return result

	static func _swizzle_write(swizzle: String, lanes: int) -> int:
		var result: int = 0
		for index: int in swizzle.length():
			if swizzle.length() == 1 or lanes & (1 << index): result |= _lane(swizzle[index])
		return result

	static func _lane(component: String) -> int:
		return 1 << maxi("xyzw".find(component), maxi("rgba".find(component), "stpq".find(component)))

# Action captures and rim polling use the same live rig registration.
const HeroRenderer = preload("res://scripts/protagonist_cutout/renderer.gd")
const MaquetteRenderer = preload("res://scripts/maquette_cutout_runtime/renderer.gd")

class ActorInputs:
	static func view(renderer: Node) -> SubViewport:
		if renderer is HeroRenderer: return (renderer as HeroRenderer).viewport
		if renderer is MaquetteRenderer: return (renderer as MaquetteRenderer).viewport
		return renderer.get("viewport")

	static func rig(renderer: Node) -> Node2D:
		if renderer is HeroRenderer:
			var hero: HeroRenderer = renderer
			return hero.rigs.get(hero.facing)
		if renderer is MaquetteRenderer:
			var maquette: MaquetteRenderer = renderer
			return maquette.rigs.get(maquette.facing)
		return renderer.get("rigs").get(renderer.get("facing"))

	static func clip(renderer: Node) -> String:
		if renderer is HeroRenderer: return (renderer as HeroRenderer).clip
		if renderer is MaquetteRenderer: return (renderer as MaquetteRenderer)._shown_clip()
		return renderer._shown_clip() if renderer.has_method("_shown_clip") else str(renderer.get("clip"))

class ActionCoverage extends RefCounted:
	const META := &"_board_action_coverage"
	var revision: int
	var view: SubViewport
	var rig: Node2D
	var _values: Array
	var _next: Array
	var _texture_revision: int
	var _textures: Dictionary = {}

	static func of(renderer: Node) -> ActionCoverage:
		return renderer.get_meta(META) if renderer.has_meta(META) else null

	static func sample(renderer: Node) -> ActionCoverage:
		var state: ActionCoverage = of(renderer)
		if state == null:
			state = ActionCoverage.new()
			renderer.set_meta(META, state)
		state._refresh(renderer)
		return state

	func _refresh(renderer: Node) -> void:
		view = ActorInputs.view(renderer)
		rig = ActorInputs.rig(renderer)
		_next.clear()
		_next.append_array([view, view.size if is_instance_valid(view) else Vector2i.ZERO, rig, _texture_revision])
		if is_instance_valid(rig): _walk(rig)
		if _values == _next: return
		var previous: Array = _values
		_values = _next
		_next = previous
		revision += 1

	func _walk(node: Node) -> void:
		if node is CanvasItem:
			var item := node as CanvasItem
			_next.append_array([item.get_instance_id(), item.visible])
			if not item.visible: return
			_next.append_array([item.modulate.a, item.self_modulate.a])
			if node is Sprite2D: _texture((node as Sprite2D).texture)
			elif node is Polygon2D:
				var mesh := node as Polygon2D
				_next.append(mesh.color.a)
				_texture(mesh.texture)
		for child: Node in node.get_children(): _walk(child)

	func _texture(texture: Texture2D) -> void:
		_next.append(texture)
		if texture == null: return
		var id: int = texture.get_instance_id()
		if not _textures.has(id):
			_textures[id] = true
			texture.changed.connect(_texture_changed)
		if texture is AtlasTexture:
			var atlas := texture as AtlasTexture
			_next.append(atlas.region)
			_texture(atlas.atlas)

	func _texture_changed() -> void:
		_texture_revision += 1

# Shared by the painters in a frame. Reserve headroom for indivisible calls.
class PreparationBudget:
	const CPU_USEC := 1000
	const INDIVISIBLE_USEC := 650
	const OUTPUT_RESERVE_USEC := 150
	const SLICE_USEC := CPU_USEC - INDIVISIBLE_USEC
	static var frame: int = -1
	static var spent: int
	static var output_reserved: bool

	static func begin() -> int:
		var current: int = Engine.get_process_frames()
		if frame != current:
			frame = current
			spent = 0
			output_reserved = false
		if spent >= SLICE_USEC: return 0
		return Time.get_ticks_usec() + SLICE_USEC - spent

	static func reserve_output() -> bool:
		if output_reserved or spent > SLICE_USEC - OUTPUT_RESERVE_USEC: return false
		output_reserved = true
		return true

	static func finish(started: int) -> void:
		spent += Time.get_ticks_usec() - started

# Workers own CPU images until the main thread joins a completed batch.
# A batch can decode several independent assets without a frame boundary.
class SourceImages extends RefCounted:
	const DECODERS := 2
	const BATCH_SIZE := 12
	const BYTE_LIMIT := 32 * 1024 * 1024
	const UNBOUND_IMAGE_BYTES := 256 * 1024
	static var gpu_reads: int
	static var async_reads: int

	class Decode extends RefCounted:
		var path: String
		var imported: bool
		var owners: Dictionary
		var image: Image
		var pixels: PackedByteArray
		var ready: bool
		var bytes: int
		var estimate: int
		var borrowers: int

		func run() -> void:
			image = SourceImages.decode(path, imported, estimate)
			if image != null: pixels = image.get_data()

	class DecodeBatch extends RefCounted:
		var jobs: Array[RefCounted]
		var task: int
		var _lock := Mutex.new()
		var _cancelled: bool

		func run() -> void:
			for job: RefCounted in jobs:
				_lock.lock()
				var cancelled: bool = _cancelled
				_lock.unlock()
				if cancelled: return
				job.run()

		func cancel() -> void:
			_lock.lock()
			_cancelled = true
			_lock.unlock()

	var _active: Array[DecodeBatch]
	var jobs: Dictionary
	var pending: Array[RefCounted]
	var _owner_paths: Dictionary
	var cached_bytes: int
	var reserved_bytes: int
	var other_bytes: int

	static func path_for(texture: Texture2D) -> String:
		if texture is AtlasTexture:
			return path_for(texture.atlas) if texture.atlas != null else ""
		if texture.has_meta("gear_rest_image") or texture.has_meta("_board_changed_source"): return ""
		if texture is ImageTexture and texture.get_script() == null:
			return str(texture.get_meta("asset_source_path", ""))
		if texture is CompressedTexture2D and texture.get_script() == null:
			return str(texture.get_meta("asset_source_path", texture.resource_path))
		return ""

	static func imported_for(texture: Texture2D) -> bool:
		return imported_for(texture.atlas) if texture is AtlasTexture and texture.atlas != null else texture is CompressedTexture2D

	static func crop_atlas(texture: AtlasTexture, image: Image) -> Image:
		if image == null or not texture.region.has_area(): return image
		return image.get_region(Rect2i(texture.region))

	static func decode(path: String, imported: bool = false, limit: int = 0) -> Image:
		if path.is_empty(): return null
		if imported: return _decode_imported(path, limit)
		# Match AssetLoader's source-first route without publishing a texture.
		var cel: String = Assets.CelLook.variant_candidate_path(path)
		if not cel.is_empty() and FileAccess.file_exists(cel):
			var variant: Image = _decode_file(cel, limit, "png")
			if variant != null: return variant
		if FileAccess.file_exists(path): return _decode_file(path, limit)
		return _decode_imported(path, limit)

	static func _decode_file(path: String, limit: int, extension: String = "") -> Image:
		if extension.is_empty(): extension = path.get_extension().to_lower()
		if limit != 0:
			if extension != "png": return null
			var file := FileAccess.open(path, FileAccess.READ)
			if file == null or file.get_length() < 24: return null
			file.big_endian = true
			file.seek(16)
			if int(file.get_32()) * int(file.get_32()) * 4 > limit: return null
		return Assets._decode_image_file(path, extension)

	static func _decode_imported(path: String, limit: int) -> Image:
		if limit != 0:
			var config := ConfigFile.new()
			if config.load(path + ".import") != OK: return null
			var file := FileAccess.open(config.get_value("remap", "path", ""), FileAccess.READ)
			if file == null or file.get_length() < 16: return null
			file.seek(8)
			if int(file.get_32()) * int(file.get_32()) * 4 > limit: return null
		return ImportedImage.decode(path, true)

	func queue(path: String, imported: bool, owner: int, estimate: int = UNBOUND_IMAGE_BYTES) -> void:
		if path.is_empty(): return
		var key: Array = [path, imported]
		var job: Decode = jobs.get(key)
		if job == null:
			job = Decode.new()
			job.path = path
			job.imported = imported
			job.estimate = estimate
			jobs[key] = job
			pending.append(job)
		job.owners[owner] = true
		if not _owner_paths.has(owner): _owner_paths[owner] = {}
		_owner_paths[owner][key] = true

	func owner_paths(owner: int) -> Dictionary:
		return _owner_paths.get(owner, {})

	func release_path(owner: int, key: Array) -> void:
		var paths: Dictionary = _owner_paths.get(owner, {})
		paths.erase(key)
		if paths.is_empty(): _owner_paths.erase(owner)
		var job: Decode = jobs.get(key)
		if job != null and job.owners.erase(owner): _release_unused(job)

	func release_borrower(job: Decode) -> void:
		job.borrowers -= 1
		_release_unused(job)

	func _release_unused(job: Decode) -> void:
		if job.borrowers != 0 or not job.owners.is_empty(): return
		cached_bytes -= job.bytes
		jobs.erase([job.path, job.imported])

	func release_owner(owner: int) -> void:
		for key: Array in owner_paths(owner).keys(): release_path(owner, key)

	func has_work() -> bool:
		return not pending.is_empty() or not _active.is_empty()

	func drive(deadline: int) -> void:
		for index: int in range(_active.size() - 1, -1, -1):
			var batch: DecodeBatch = _active[index]
			if not WorkerThreadPool.is_task_completed(batch.task): continue
			_join(batch)
			_active.remove_at(index)
			if Time.get_ticks_usec() >= deadline: return
		while not pending.is_empty() and _active.size() < DECODERS and Time.get_ticks_usec() < deadline:
			var batch := DecodeBatch.new()
			while batch.jobs.size() < BATCH_SIZE and not pending.is_empty() and Time.get_ticks_usec() < deadline:
				var work: RefCounted = pending.front()
				if work is Decode:
					var job := work as Decode
					if job.owners.is_empty():
						pending.pop_front()
						continue
					var bytes: int = job.estimate * 2
					if not can_reserve(bytes):
						if reserved_bytes > 0: break
						job.ready = true
						pending.pop_front()
						continue
					reserved_bytes += bytes
				batch.jobs.append(pending.pop_front())
			if batch.jobs.is_empty(): return
			batch.task = WorkerThreadPool.add_task(batch.run, false, "Prepare board occlusion sources")
			_active.append(batch)

	func _join(batch: DecodeBatch) -> void:
		WorkerThreadPool.wait_for_task_completion(batch.task)
		for work: RefCounted in batch.jobs:
			if work is Decode:
				var job := work as Decode
				reserved_bytes -= job.estimate * 2
				if job.owners.is_empty():
					job.image = null
					job.pixels = PackedByteArray()
				else:
					job.bytes = job.pixels.size() * 2
					cached_bytes += job.bytes
			work.ready = true

	func cancel_and_drain() -> void:
		for batch: DecodeBatch in _active: batch.cancel()
		for batch: DecodeBatch in _active: _join(batch)
		_active.clear()
		pending.clear()
		jobs.clear()
		_owner_paths.clear()
		cached_bytes = 0

	func can_reserve(bytes: int) -> bool:
		return bytes >= 0 and cached_bytes + reserved_bytes + other_bytes + bytes <= BYTE_LIMIT

	func prepared(path: String, imported: bool) -> Decode:
		var job: Decode = jobs.get([path, imported])
		return job if job != null and job.ready else null

	func ready_image(texture: Texture2D) -> Image:
		if texture == null: return null
		if texture is AtlasTexture:
			var atlas := texture as AtlasTexture
			return crop_atlas(atlas, ready_image(atlas.atlas))
		var tagged: Image = tagged_pixels(texture)
		if tagged != null: return tagged
		var job: Decode = prepared(path_for(texture), imported_for(texture))
		return job.image if job != null else null

	static func tagged_pixels(texture: Texture2D) -> Image:
		if texture.has_meta("gear_rest_image"): return texture.get_meta("gear_rest_image") as Image
		var pixels: Image = texture.get_meta("_board_cpu_image", null) as Image if texture.has_meta("_board_cpu_image") else null
		if pixels != null:
			_watch_snapshot(texture)
		return pixels

	static func register_snapshot(texture: Texture2D, pixels: Image) -> void:
		_watch_snapshot(texture)
		texture.set_meta("_board_cpu_image", pixels)

	static func _watch_snapshot(texture: Texture2D) -> void:
		if texture.has_meta("_board_cpu_snapshot_watched"): return
		texture.set_meta("_board_cpu_snapshot_watched", true)
		texture.changed.connect(_forget_snapshot.bind(weakref(texture)))

	static func watch_authored_source(texture: Texture2D) -> void:
		while texture is AtlasTexture: texture = texture.atlas
		if texture == null or path_for(texture).is_empty(): return
		if texture.has_meta("_board_authored_source_watched"): return
		texture.set_meta("_board_authored_source_watched", true)
		var changed := _source_changed.bind(weakref(texture))
		texture.changed.connect(changed, CONNECT_ONE_SHOT)

	static func _source_changed(reference: WeakRef) -> void:
		var texture: Texture2D = reference.get_ref()
		if texture != null: texture.set_meta("_board_changed_source", true)

	static func _forget_snapshot(reference: WeakRef) -> void:
		var texture: Texture2D = reference.get_ref()
		if texture != null: texture.remove_meta("_board_cpu_image")

	func image_for(texture: Texture2D, allow_cpu_decode: bool = true) -> Image:
		if texture == null: return null
		if texture is AtlasTexture:
			var atlas := texture as AtlasTexture
			return crop_atlas(atlas, image_for(atlas.atlas, allow_cpu_decode))
		var pixels: Image = ready_image(texture)
		if pixels != null and pixels.get_size() == Vector2i(texture.get_size()): return pixels
		if not allow_cpu_decode: return null
		pixels = decode(path_for(texture), imported_for(texture))
		if pixels != null and pixels.get_size() == Vector2i(texture.get_size()):
			watch_authored_source(texture)
			return pixels
		# Dummy textures keep a CPU copy and are used by the standalone probes.
		# Native callers must supply a current CPU snapshot for pathless art.
		if DisplayServer.get_name() != "headless": return null
		gpu_reads += 1
		return texture.get_image()

	static func has_rendering_device() -> bool:
		return DisplayServer.get_name() != "headless" and RenderingServer.get_current_rendering_method() != "gl_compatibility"

class ActionRaster extends RefCounted:
	const REPLAY_META := &"_board_action_mask_replay"
	const HISTORY_LIMIT := 80
	const HISTORY_BYTES := 2 * 1024 * 1024
	const REPLAY_POINT_BYTES := 16 # Two double-precision coordinates.
	const SOURCE_IMAGE_BYTES := 32 * 1024 * 1024
	const UV_PROOF_LIMIT := 4096.0
	const POINT_PROOF_LIMIT := 2048.0
	const MIN_PROJECTED_POINT := Vector2(-POINT_PROOF_LIMIT, -POINT_PROOF_LIMIT)
	const MAX_PROJECTED_POINT := -MIN_PROJECTED_POINT
	const TRIANGLES_PER_BLOCK := 1024
	const TOPOLOGY_CHECK_INTERVAL := 32
	static var _rgba8_alpha := _byte_alpha()

	class SkinBinding extends RefCounted:
		# Weight order and Float32 accumulation match the live skin formula.
		const WEIGHTS_PER_CHECK := 32
		var weights: Array[PackedFloat32Array]
		var vertices: Array[PackedInt32Array]
		var next_bone: int
		var next_vertex: int
		var source: PackedFloat32Array
		var active := PackedInt32Array()
		var totals := PackedFloat32Array()
		var ready: bool

		func advance(mesh: Polygon2D, deadline: int) -> bool:
			if next_bone == 0 and next_vertex == 0: totals.resize(mesh.polygon.size())
			var count: int = mesh.get_bone_count()
			while next_bone < count:
				if next_vertex == 0: source = mesh.get_bone_weights(next_bone)
				while next_vertex < source.size():
					var stop: int = mini(next_vertex + WEIGHTS_PER_CHECK, source.size())
					for vertex: int in range(next_vertex, stop):
						var weight: float = source[vertex]
						if weight <= 0.0: continue
						active.append(vertex)
						if vertex < totals.size(): totals[vertex] += weight
					next_vertex = stop
					if Time.get_ticks_usec() >= deadline: return false
				weights.append(source)
				vertices.append(active)
				active = PackedInt32Array()
				next_vertex = 0
				next_bone += 1
				if Time.get_ticks_usec() >= deadline: return false
			ready = true
			return true

	class Topology extends RefCounted:
		var groups: Array
		var triangles: PackedInt32Array
		var classified: PackedInt32Array
		var classified_uv: PackedVector2Array
		var classified_image: Image
		var checked_capture: int = -1
		var skin: SkinBinding
		var checked_skin: int = -1
		var preparation: UVPreparation
		var worker: UVJob
		var build_groups: Array
		var build_triangles: PackedInt32Array
		var build_group: int
		var build_face: int

	# Preparation and immediate capture classify the same UV triangles.
	class UVPreparation extends RefCounted:
		const UVS_PER_TIME_CHECK := 64
		const PROOF_TILE_SIDE := 32
		var image: Image
		var dimensions: Vector2i
		var uv: PackedVector2Array
		var floors := PackedVector2Array()
		var triangles: PackedInt32Array
		var classified := PackedInt32Array()
		var floor_at: int
		var face_at: int
		var bounds: Rect2i
		var tile: Vector2i
		var checking: bool
		var has_alpha: bool
		var full_alpha: bool
		var valid: bool = true

		func _init(source: Image, coords: PackedVector2Array, faces: PackedInt32Array) -> void:
			image = source
			dimensions = source.get_size()
			uv = coords
			triangles = faces
			floors.resize(uv.size())

		func advance(deadline: int) -> bool:
			while floor_at < uv.size():
				var stop: int = mini(floor_at + UVS_PER_TIME_CHECK, uv.size())
				for index: int in range(floor_at, stop):
					var point: Vector2 = uv[index]
					if not point.is_finite() or maxf(absf(point.x), absf(point.y)) > UV_PROOF_LIMIT:
						valid = false
						return true
					floors[index] = point.floor()
				floor_at = stop
				if deadline != 0 and Time.get_ticks_usec() >= deadline: return false
			while face_at < triangles.size():
				if not checking: _begin_face()
				if checking and not _advance_face(deadline): return false
				if has_alpha:
					classified.append(triangles[face_at])
					classified.append(triangles[face_at + 1])
					classified.append(triangles[face_at + 2])
					classified.append(int(full_alpha))
				checking = false
				face_at += 3
				if deadline != 0 and Time.get_ticks_usec() >= deadline: return false
			return true

		func _begin_face() -> void:
			var ua: Vector2 = floors[triangles[face_at]]
			var ub: Vector2 = floors[triangles[face_at + 1]]
			var uc: Vector2 = floors[triangles[face_at + 2]]
			var lower: Vector2i = Vector2i(ua.min(ub).min(uc)) - Vector2i.ONE
			var upper: Vector2i = Vector2i(ua.max(ub).max(uc)) + Vector2i(2, 2)
			var start: Vector2i = lower.max(Vector2i.ZERO)
			var end: Vector2i = upper.min(dimensions)
			bounds = Rect2i(start, end - start)
			tile = start
			has_alpha = false
			full_alpha = lower == start and upper == end
			checking = start.x < end.x and start.y < end.y

		func _advance_face(deadline: int) -> bool:
			# Tile the same texel rectangle so a large face cannot hold an
			# idle slice open. Finding both coverage and any non-opaque
			# texel is already enough to send this face to the sampler.
			while tile.y < bounds.end.y:
				var stop: Vector2i = (tile + Vector2i(PROOF_TILE_SIDE, PROOF_TILE_SIDE)).min(bounds.end)
				var region: Image = image.get_region(Rect2i(tile, stop - tile))
				has_alpha = has_alpha or region.get_used_rect().has_area()
				full_alpha = full_alpha and _opaque_region(region)
				if has_alpha and not full_alpha: return true
				tile.x = stop.x
				if tile.x == bounds.end.x:
					tile.x = bounds.position.x
					tile.y = stop.y
				if deadline != 0 and Time.get_ticks_usec() >= deadline: return false
			return true

		static func _opaque_region(region: Image) -> bool:
			if region.detect_alpha() != Image.ALPHA_NONE: return false
			# Godot treats 254 as opaque here. A 254 in any channel
			# takes the ordinary exact sampler on this triangle.
			return not region.get_data().has(254)

	class UVJob extends RefCounted:
		var image: Image
		var uv: PackedVector2Array
		var groups: Array
		var triangles: PackedInt32Array
		var proof: UVPreparation
		var ready: bool
		var topology: WeakRef

		func run() -> void:
			for indices: PackedInt32Array in groups:
				if indices.size() == 3:
					triangles.append_array(indices)
				else:
					for index: int in range(1, indices.size() - 1):
						triangles.append(indices[0])
						triangles.append(indices[index])
						triangles.append(indices[index + 1])
			proof = UVPreparation.new(image, uv, triangles)
			proof.advance(0)

		func publish() -> void:
			var target: Topology = topology.get_ref()
			if target == null or target.worker != self: return
			target.groups = groups
			target.triangles = triangles
			if proof.valid:
				target.classified_uv = proof.uv
				target.classified_image = proof.image
				target.classified = proof.classified
			target.worker = null

	class WarmOwner extends RefCounted:
		var view: WeakRef
		var version: Array
		var work: Array[CanvasItem]
		var proofs: Array[UVJob]
		var bindings: Dictionary
		var texture_ids: Dictionary
		var source_paths: Dictionary
		var path_leases: Array
		var texture_leases: Array[int]
		var tracked_textures: Dictionary
		var cleanup_path_at: int
		var cleanup_texture_at: int
		var path_order: Array
		var verify_at: int
		var cleanup_pending: bool
		var scan: Array[Node]
		var children: Array[int]
		var next: int
		var dirty: bool = true
		var queued: bool

	class Replay extends RefCounted:
		var entries: Dictionary = {}
		var bytes: int = 0
		var geometry: Dictionary = {}
		var pending: Array[RasterBlock]

		func clear() -> void:
			entries.clear()
			bytes = 0

		func forget_geometry(id: int) -> void:
			if geometry.erase(id): clear()

		func collect_tasks() -> void:
			for index: int in range(pending.size() - 1, -1, -1):
				var task: int = pending[index].task
				if not WorkerThreadPool.is_task_completed(task): continue
				WorkerThreadPool.wait_for_task_completion(task)
				pending.remove_at(index)

		func dispose() -> void:
			for block: RasterBlock in pending: WorkerThreadPool.wait_for_task_completion(block.task)
			pending.clear()
			geometry.clear()
			clear()

	# Workers receive value snapshots and emit samples in triangle order.
	# The caller runs unclaimed blocks itself before joining any worker.
	class RasterBlock extends RefCounted:
		var points: PackedVector2Array
		var uv: PackedVector2Array
		var triangles: PackedInt32Array
		var rgba: PackedByteArray
		var alpha_values: PackedFloat32Array
		var image_size: Vector2i
		var size: Vector2i
		var first: int
		var end: int
		var face_stride: int = 4
		var scale: float
		var opacity: float
		var task: int = -1
		var ran_inline: bool
		var _claim := Mutex.new()
		var _claimed: bool
		var opaque := PackedInt32Array()
		var partial := PackedInt32Array()
		var values := PackedFloat64Array()

		func claim_and_build() -> bool:
			_claim.lock()
			var available: bool = not _claimed
			_claimed = true
			_claim.unlock()
			if not available: return false
			build()
			return true

		func build() -> void:
			# Local references keep the hot loop off object member lookups.
			var vertices: PackedVector2Array = points
			var texture_uv: PackedVector2Array = uv
			var faces: PackedInt32Array = triangles
			var pixels: PackedByteArray = rgba
			var levels: PackedFloat32Array = alpha_values
			var width: int = size.x
			var stride: int = face_stride
			for index: int in range(first, end, stride):
				var a: int = faces[index]
				var b: int = faces[index + 1]
				var c: int = faces[index + 2]
				var p: Vector2 = vertices[a]
				var origin: Vector2 = p * scale
				var u: Vector2 = (vertices[b] - p) * scale
				var v: Vector2 = (vertices[c] - p) * scale
				var rect := Rect2(origin, Vector2.ZERO)
				rect = rect.expand(origin + u).expand(origin + v)
				var start: Vector2i = Vector2i(rect.position.floor()).max(Vector2i.ZERO)
				var stop: Vector2i = Vector2i(rect.end.ceil()).min(size)
				if start.x >= stop.x or start.y >= stop.y: continue
				var basis := Transform2D(u, v, origin)
				if is_zero_approx(basis.determinant()): continue
				var inverse: Transform2D = basis.affine_inverse()
				var full: bool = stride == 4 and faces[index + 3] != 0
				var texel_at: Vector2
				var tu: Vector2
				var tv: Vector2
				if not full:
					texel_at = texture_uv[a]
					tu = texture_uv[b] - texel_at
					tv = texture_uv[c] - texel_at
				for y: int in range(start.y, stop.y):
					var row: int = y * width
					for x: int in range(start.x, stop.x):
						var bary: Vector2 = inverse * Vector2(x + 0.5, y + 0.5)
						if bary.x < 0.0 or bary.y < 0.0 or bary.x + bary.y > 1.0: continue
						var alpha: float = opacity
						if not full:
							var texel := Vector2i((texel_at + bary.x * tu + bary.y * tv).floor())
							if texel.x < 0 or texel.y < 0 or texel.x >= image_size.x or texel.y >= image_size.y: continue
							alpha *= levels[pixels[(texel.y * image_size.x + texel.x) * 4 + 3]]
						if alpha > OPAQUE_ALPHA:
							opaque.append(row + x)
						elif alpha != 0.0:
							partial.append(row + x)
							values.append(alpha)

	var size: Vector2i
	var _solid := PackedByteArray()
	var _alpha := PackedFloat32Array()
	var _textures: Dictionary = {}
	var _texture_owners: Dictionary = {}
	var _gear_sources: Dictionary
	var _owner_id: int
	var _owner_textures: Dictionary
	var _warm_owners: Dictionary = {}
	var _warm_queue: Array[int]
	var source_images := SourceImages.new()
	var capture_missing: bool
	var _reported_missing: Dictionary
	var wake_preparation: Callable
	var _cached_image_bytes: int
	var _occupied := PackedInt32Array()
	var _capture_entry: Dictionary
	var _topologies: Dictionary = {}
	var _replay: Replay
	var _submit_blocks: bool
	var _cacheable_capture: bool
	var _capture_serial: int = 0
	var _fast_meshes: bool = false
	var _queue_stamps: bool = false
	var _draw_queue: Array = []
	var collect_cells: bool = false
	var _scale: float = MASK_SCALE
	var source_pixels: Callable
	# The compatibility mask uses the draw raster. Coverage polling and the
	# historical pose-dump tools keep their existing occupancy raster.
	var single_quad: bool = false
	var _default_filter: Viewport.DefaultCanvasItemTextureFilter
	var _default_repeat: Viewport.DefaultCanvasItemTextureRepeat
	var shader_inputs: Callable

	func cancel_preparation() -> void:
		_warm_queue.clear()
		_warm_owners.clear()
		for id: int in _textures.keys(): _invalidate_pixels(id)
		source_images.cancel_and_drain()

	func preparation_pending() -> bool:
		return not _warm_queue.is_empty() or source_images.has_work()

	func has_acting_owner() -> bool:
		for id: int in _warm_owners:
			var renderer := instance_from_id(id) as Node
			if is_instance_valid(renderer) and ActorInputs.clip(renderer) not in ["", "rest", "idle"]: return true
		return false

	func capture(view: SubViewport, rig: Node2D, sample_scale: float = MASK_SCALE) -> PackedByteArray:
		_scale = sample_scale
		_default_filter = view.canvas_item_default_texture_filter
		_default_repeat = view.canvas_item_default_texture_repeat
		size = Vector2i((Vector2(view.size) * _scale).ceil())
		_fast_meshes = false
		capture_missing = false
		_replay = null
		_capture_entry = {}
		_select_texture_owner(view)
		var hero := view.get_parent() as HeroRenderer
		if hero != null: _watch_gear(hero)
		if single_quad or not collect_cells or source_pixels.is_valid(): return _rasterize(rig)
		var renderer: Node = view.get_parent()
		if renderer == null or not renderer.is_inside_tree() or not "_pose_signature" in renderer or ActorInputs.view(renderer) != view:
			return _rasterize(rig)
		_replay = renderer.get_meta(REPLAY_META) if renderer.has_meta(REPLAY_META) else null
		if _replay == null:
			var replay := Replay.new()
			_replay = replay
			# The renderer can outlive the board's painter across room changes.
			renderer.set_meta(REPLAY_META, replay)
			renderer.tree_exiting.connect(func() -> void:
				replay.dispose()
				renderer.remove_meta(REPLAY_META), CONNECT_ONE_SHOT)

		_replay.collect_tasks()
		# Keep at most one capture's queued tasks per renderer during saturation.
		_submit_blocks = _replay.pending.is_empty()
		_fast_meshes = _scale == MASK_SCALE
		var gear_revision: int = (renderer as HeroRenderer)._gear_revision if renderer is HeroRenderer else 0
		var pose: Array = (renderer as MaquetteRenderer)._render_signature if renderer is MaquetteRenderer else renderer.get("_pose_signature")
		# The submitted pose is a small lookup key. A hit also compares the
		# actual inputs read by the CPU painter, including late transform edits.
		var key: Array = [rig.get_instance_id(), gear_revision, pose.duplicate(true), view.size, _scale]
		var stamp: Array = []
		_capture_serial += 1
		_cacheable_capture = true
		_capture_inputs(rig, 1.0, stamp)
		var previous: Dictionary = _replay.entries.get(key, {}) if _cacheable_capture else {}
		if not previous.is_empty() and previous["stamp"] == stamp:
			_replay.entries.erase(key)
			_replay.entries[key] = previous
			_capture_entry = previous
			if not previous.has("geometry"): _occupied = previous["occupied"].duplicate()
			return previous["bits"].duplicate()
		var bits: PackedByteArray = _rasterize(rig)
		if _cacheable_capture and not capture_missing: _remember_capture(key, stamp, bits)
		return bits

	func _rasterize(rig: Node2D) -> PackedByteArray:
		_solid.resize(size.x * size.y)
		_solid.fill(0)
		_alpha.resize(_solid.size())
		_alpha.fill(0.0)
		_occupied.clear()
		_queue_stamps = _fast_meshes
		_walk(rig, 1.0)
		_queue_stamps = false
		_finish_raster_queue()
		return _solid.duplicate()

	func _finish_raster_queue() -> void:
		for item: Variant in _draw_queue:
			if item is RasterBlock: item.ran_inline = item.claim_and_build()
		for item: Variant in _draw_queue:
			if item is RasterBlock: _finish_block(item)
			else: item.call()
		_draw_queue.clear()

	func _capture_inputs(node: Node, parent_alpha: float, stamp: Array) -> void:
		var alpha: float = parent_alpha
		var item := node as CanvasItem
		if item != null:
			if not item.visible: return
			alpha *= item.modulate.a
			var opacity: float = alpha * item.self_modulate.a
			if not is_finite(opacity):
				_cacheable_capture = false
				return
			if node is Sprite2D:
				var sprite := node as Sprite2D
				if sprite.texture != null and opacity > 0.0:
					_cacheable_capture = _cacheable_capture and _bounded_alpha(sprite.texture)
					stamp.append_array([sprite.get_instance_id(), sprite.texture, opacity, sprite.global_transform,
						sprite.get_rect(), sprite.region_enabled, sprite.region_rect, sprite.texture.get_size(),
						sprite.hframes, sprite.vframes, sprite.frame_coords, sprite.flip_h, sprite.flip_v])
			elif node is Polygon2D:
				var mesh := node as Polygon2D
				var strength: float = opacity * mesh.color.a
				if not is_finite(strength):
					_cacheable_capture = false
					return
				if mesh.texture != null and strength > 0.0: _mesh_inputs(mesh, strength, stamp)
		if alpha <= 0.0: return
		for child: Node in node.get_children(): _capture_inputs(child, alpha, stamp)

	func _mesh_inputs(mesh: Polygon2D, opacity: float, stamp: Array) -> void:
		_cacheable_capture = _cacheable_capture and _bounded_alpha(mesh.texture)
		var id: int = mesh.get_instance_id()
		var groups: Array = mesh.polygons
		var topology: Topology = _topologies.get(id)
		if not groups.is_empty():
			topology = _topology(mesh, groups)
			topology.checked_capture = _capture_serial
			groups = topology.groups
		var geometry: Array = [mesh.polygon, mesh.uv, groups, mesh.offset,
			mesh.texture_rotation, mesh.texture_offset, mesh.texture_scale]
		stamp.append_array([id, mesh.texture, opacity, mesh.global_transform])
		var skeleton: Skeleton2D = mesh.get_node_or_null(mesh.skeleton) if not mesh.skeleton.is_empty() else null
		stamp.append(skeleton.get_instance_id() if skeleton != null else 0)
		if skeleton != null:
			stamp.append(skeleton.global_transform)
			var count: int = mesh.get_bone_count()
			var binding: SkinBinding = topology.skin if topology != null else null
			# Validate the prepared inputs alongside the existing replay stamp.
			var prepared: bool = binding != null and binding.ready and binding.weights.size() == count
			var complete: bool = prepared and binding.totals.size() == (geometry[0] as PackedVector2Array).size()
			stamp.append(count)
			for index: int in count:
				var bone: Bone2D = skeleton.get_node_or_null(mesh.get_bone_path(index))
				stamp.append(bone.get_instance_id() if bone != null else 0)
				if bone == null:
					complete = false
					continue
				stamp.append(bone.global_transform)
				stamp.append(bone.get_skeleton_rest())
				var weights: PackedFloat32Array = mesh.get_bone_weights(index)
				geometry.append(weights)
				if prepared and binding.weights[index] != weights: prepared = false
			if prepared and complete: topology.checked_skin = _capture_serial
			elif not prepared and binding != null and binding.ready:
				topology.skin = null
				_dirty_bindings(_owner_id)
		var previous: Array = _replay.geometry.get(id, [])
		if previous.is_empty():
			mesh.tree_exiting.connect(_replay.forget_geometry.bind(id), CONNECT_ONE_SHOT)
		if previous == geometry:
			geometry = previous
		else:
			_replay.geometry[id] = geometry
		# Polygon2D returns packed arrays by value. Keep that exact snapshot
		# even when authored deformation submits different vertices next frame.
		stamp.append(geometry)

	func _remember_capture(key: Array, stamp: Array, bits: PackedByteArray) -> void:
		var bytes: int = bits.size() + 4 * _occupied.size()
		if bytes > HISTORY_BYTES: return
		var entries: Dictionary = _replay.entries
		if entries.has(key):
			_replay.bytes -= entries[key]["bytes"]
			entries.erase(key)
		while entries.size() >= HISTORY_LIMIT or _replay.bytes + bytes > HISTORY_BYTES:
			var oldest: Array = entries.keys()[0]
			_replay.bytes -= entries[oldest]["bytes"]
			entries.erase(oldest)
		_capture_entry = {"stamp": stamp, "bits": bits.duplicate(), "occupied": _occupied.duplicate(), "bytes": bytes}
		entries[key] = _capture_entry
		_replay.bytes += bytes

	func occupancy(bits: PackedByteArray, key: Variant) -> Dictionary:
		if _capture_entry.has("geometry"):
			var geometry: Dictionary = _capture_entry["geometry"]
			return geometry.merged({"key": key}, true)
		_occupied.sort()
		var points := PackedVector2Array()
		points.resize(_occupied.size())
		var start: Vector2i = size
		var end := Vector2i.ZERO
		var dimensions := Vector2(size)
		@warning_ignore_start("integer_division")
		for index: int in _occupied.size():
			var cell := Vector2i(_occupied[index] % size.x, _occupied[index] / size.x)
			start = start.min(cell)
			end = end.max(cell + Vector2i.ONE)
			points[index] = (Vector2(cell) + Vector2.ONE * 0.5) / dimensions
		@warning_ignore_restore("integer_division")
		var bounds := Rect2()
		if not points.is_empty(): bounds = Rect2(Vector2(start) / dimensions, Vector2(end - start) / dimensions)
		var geometry := {"key": key, "size": size, "bits": bits, "points": points, "bounds": bounds, "grid_samples": true}
		if not _capture_entry.is_empty():
			# Replays already own the bits. Charge the computed points to the
			# same per-renderer limit even when the current rim uses them too.
			var point_bytes: int = points.size() * REPLAY_POINT_BYTES
			if _replay.bytes + point_bytes <= HISTORY_BYTES:
				_capture_entry["geometry"] = geometry.merged({"bits": _capture_entry["bits"]}, true)
				_capture_entry.erase("occupied")
				point_bytes -= _occupied.size() * 4
				_capture_entry["bytes"] += point_bytes
				_replay.bytes += point_bytes
		return geometry

	func _walk(node: Node, parent_alpha: float) -> void:
		var alpha: float = parent_alpha
		if node is CanvasItem:
			if not node.visible: return
			alpha *= node.modulate.a
			var opacity: float = alpha * node.self_modulate.a
			if single_quad and shader_inputs.is_valid() and (node is Sprite2D or node is Polygon2D):
				var material: ShaderMaterial = ShaderCoverage.material_for(node) as ShaderMaterial
				if material != null and material.shader != null:
					var shader: ShaderCoverage = shader_inputs.call(material.shader)
					opacity *= shader.opacity(material, node)
			if node is Sprite2D and node.texture != null:
				_sprite(node, opacity)
			elif node is Polygon2D and node.texture != null:
				_mesh(node, opacity * node.color.a)
		if alpha <= 0.0: return
		for child: Node in node.get_children(): _walk(child, alpha)

	func queue_preparation(renderer: Node) -> void:
		if not is_instance_valid(renderer) or not renderer.is_inside_tree() or not "_pose_signature" in renderer: return
		var view: SubViewport = ActorInputs.view(renderer)
		if not is_instance_valid(view) or view.get_parent() != renderer: return
		var id: int = renderer.get_instance_id()
		var warm: WarmOwner = _warm_owners.get(id)
		if warm == null:
			warm = WarmOwner.new()
			_warm_owners[id] = warm
			if not renderer.tree_exiting.is_connected(_forget_warm_owner.bind(id)):
				renderer.tree_exiting.connect(_forget_warm_owner.bind(id), CONNECT_ONE_SHOT)
			if renderer is HeroRenderer: _watch_gear(renderer)
		var version: Array = [view.get_instance_id(), (renderer as HeroRenderer)._gear_revision if renderer is HeroRenderer else 0]
		if warm.version != version:
			warm.version = version
			warm.view = weakref(view)
			_dirty_bindings(id)

	func _watch_gear(hero: HeroRenderer) -> void:
		var id: int = hero.get_instance_id()
		if _gear_sources.has(id) or not hero.is_inside_tree(): return
		_gear_sources[id] = _gear_textures(hero)
		if not hero.rest_texture_changed.is_connected(_gear_changed.bind(id)):
			hero.rest_texture_changed.connect(_gear_changed.bind(id))

	static func _gear_textures(hero: HeroRenderer) -> Dictionary:
		var found: Dictionary = {}
		for rig: AssetsRig in hero.rigs.values():
			for base: Dictionary in rig._gear_base_parts.values():
				var texture: Texture2D = base["node"].get("texture")
				if texture != null: found[texture.get_instance_id()] = true
			for item: Sprite2D in rig._gear_attachments:
				if item.texture != null: found[item.texture.get_instance_id()] = true
			if rig._gear_layers != null and rig._gear_layers.grip.texture != null:
				found[rig._gear_layers.grip.texture.get_instance_id()] = true
		return found

	func _gear_changed(id: int) -> void:
		var hero := instance_from_id(id) as HeroRenderer
		if hero == null: return
		var next: Dictionary = _gear_textures(hero)
		var previous: Dictionary = _gear_sources.get(id, {})
		for texture_id: int in previous:
			if not next.has(texture_id): _drop_texture_owner(texture_id, id)
		_gear_sources[id] = next
		if _warm_owners.has(id): queue_preparation(hero)

	func _dirty_bindings(id: int) -> void:
		var warm: WarmOwner = _warm_owners.get(id)
		if warm == null: return
		warm.dirty = true
		if warm.queued: return
		warm.queued = true
		_warm_queue.append(id)
		if wake_preparation.is_valid(): wake_preparation.call()

	func _forget_warm_owner(id: int) -> void:
		var warm: WarmOwner = _warm_owners.get(id)
		if warm != null:
			for job: UVJob in warm.proofs:
				source_images.pending.erase(job)
		_warm_owners.erase(id)
		_warm_queue.erase(id)
		source_images.release_owner(id)

	func _index_bindings(renderer: Node, warm: WarmOwner, deadline: int = 0) -> bool:
		if warm.dirty:
			warm.dirty = false
			warm.next = 0
			warm.verify_at = 0
			warm.path_order.clear()
			warm.cleanup_path_at = 0
			warm.cleanup_texture_at = 0
			warm.cleanup_pending = true
			warm.work.clear()
			warm.proofs.clear()
			warm.bindings.clear()
			warm.texture_ids.clear()
			warm.source_paths.clear()
			warm.scan.clear()
			warm.children.clear()
			warm.scan.append(warm.view.get_ref())
			warm.children.append(-1)
			if renderer is HeroRenderer: _declare_texture((renderer as HeroRenderer).rest_texture(), warm)
		var dirty: Callable = _dirty_bindings.bind(_owner_id)
		# Taking one child at a time avoids copying a wide sibling list.
		while not warm.scan.is_empty():
			var index: int = warm.scan.size() - 1
			var node: Node = warm.scan[index]
			var cursor: int = warm.children[index]
			if cursor < 0:
				_index_binding(node, renderer, warm, dirty)
				warm.children[index] = 0
			elif cursor < node.get_child_count():
				warm.children[index] += 1
				warm.scan.append(node.get_child(cursor))
				warm.children.append(-1)
			else:
				warm.scan.pop_back()
				warm.children.pop_back()
			if deadline != 0 and Time.get_ticks_usec() >= deadline: return false
		while warm.cleanup_texture_at < warm.texture_leases.size():
			if deadline != 0 and Time.get_ticks_usec() >= deadline: return false
			var id: int = warm.texture_leases[warm.cleanup_texture_at]
			if warm.texture_ids.has(id):
				warm.cleanup_texture_at += 1
			else:
				_drop_texture_owner(id, _owner_id)
				warm.tracked_textures.erase(id)
				warm.texture_leases[warm.cleanup_texture_at] = warm.texture_leases[-1]
				warm.texture_leases.pop_back()
		while warm.cleanup_path_at < warm.path_leases.size():
			if deadline != 0 and Time.get_ticks_usec() >= deadline: return false
			var key: Array = warm.path_leases[warm.cleanup_path_at]
			if warm.source_paths.has(key):
				warm.cleanup_path_at += 1
			else:
				source_images.release_path(_owner_id, key)
				warm.path_leases[warm.cleanup_path_at] = warm.path_leases[-1]
				warm.path_leases.pop_back()
		warm.cleanup_pending = false
		return true

	func _index_binding(node: Node, renderer: Node, warm: WarmOwner, dirty: Callable) -> void:
		if not node.child_order_changed.is_connected(dirty): node.child_order_changed.connect(dirty)
		if node is AssetsRig and not node.layout.is_empty():
			var rig := node as AssetsRig
			if rig.has_meta(&"_continuation_recipients"):
				for part: Node2D in (rig.get_meta(&"_continuation_recipients") as Dictionary).values():
					for meta: StringName in part.get_meta_list():
						if meta == &"gait_original_texture" or meta.begins_with("continuation_texture_"):
							_declare_texture(part.get_meta(meta), warm)
			for texture: Texture2D in (rig.get("_glow_textures") as Dictionary).values() if "_glow_textures" in rig else []:
				_declare_texture(texture, warm)
			if not renderer is HeroRenderer:
				var rest: String = actor_rest_path(renderer, rig, rig.facing)
				_declare_path(rest, false, warm)
		if not (node is Polygon2D or node is Sprite2D): return
		var id: int = node.get_instance_id()
		var watch: Callable = _poll_mesh_binding.bind(_owner_id, id)
		if node is Sprite2D and not node.texture_changed.is_connected(watch): node.texture_changed.connect(watch)
		if node is Polygon2D and not node.draw.is_connected(watch): node.draw.connect(watch)
		var texture: Texture2D = node.texture
		warm.bindings[id] = texture.get_instance_id() if texture != null else 0
		if texture == null: return
		_declare_texture(texture, warm)
		warm.work.append(node)

	static func actor_rest_path(renderer: Node, rig: AssetsRig, facing: String) -> String:
		var source: String = str(rig.layout.get("rest_source", ""))
		if not source.is_empty(): return rig._resolve(source)
		var constants: Dictionary = renderer.get_script().get_script_constant_map()
		var rest: String = str(constants.get("REST_PATH", ""))
		if not rest.is_empty(): return rest.replace("/front/", "/rear/") if facing == "rear" else rest
		return rig._layout_path(facing).get_base_dir().path_join(facing + "/rest.png")

	func _declare_path(path: String, imported: bool, warm: WarmOwner) -> void:
		if not path.is_empty(): _lease_path([path, imported], warm, SourceImages.UNBOUND_IMAGE_BYTES)

	func _lease_path(key: Array, warm: WarmOwner, estimate: int) -> void:
		if warm.source_paths.has(key): return
		warm.source_paths[key] = true
		warm.path_order.append(key)
		if not source_images.owner_paths(_owner_id).has(key): warm.path_leases.append(key)
		source_images.queue(key[0], key[1], _owner_id, estimate)

	func _declare_texture(texture: Texture2D, warm: WarmOwner) -> void:
		if texture == null: return
		warm.texture_ids[texture.get_instance_id()] = true
		var path: String = SourceImages.path_for(texture)
		if path.is_empty(): return
		SourceImages.watch_authored_source(texture)
		var underlying: Texture2D = texture
		while underlying is AtlasTexture: underlying = underlying.atlas
		var imported: bool = SourceImages.imported_for(texture)
		_lease_path([path, imported], warm, underlying.get_width() * underlying.get_height() * 4)

	func _poll_mesh_binding(owner: int, mesh_id: int) -> void:
		var warm: WarmOwner = _warm_owners.get(owner)
		if warm == null or warm.dirty or not warm.bindings.has(mesh_id): return
		var item: Object = instance_from_id(mesh_id)
		if item == null: return
		var texture: Texture2D = item.texture
		var id: int = texture.get_instance_id() if texture != null else 0
		if warm.bindings[mesh_id] == id: return
		if texture != null and (warm.texture_ids.has(id) or warm.source_paths.has([SourceImages.path_for(texture), SourceImages.imported_for(texture)])):
			warm.bindings[mesh_id] = id
			warm.texture_ids[id] = true
			return
		_dirty_bindings(owner)

	func prepare_frame(allow_start: bool = true) -> bool:
		if not allow_start or not preparation_pending(): return preparation_pending()
		var started: int = Time.get_ticks_usec()
		var deadline: int = PreparationBudget.begin()
		if deadline == 0: return true
		source_images.drive(deadline)
		var waiting: int = 0
		while waiting < _warm_queue.size() and Time.get_ticks_usec() < deadline:
			var id: int = _warm_queue[0]
			var warm: WarmOwner = _warm_owners[id]
			var view: SubViewport = warm.view.get_ref()
			if not _prepare_owner(id, view): continue
			if (warm.dirty or not warm.scan.is_empty() or warm.cleanup_pending) and not _index_bindings(view.get_parent(), warm, deadline): break
			if not _prepare_item_batch(warm, deadline):
				_warm_queue.push_back(_warm_queue.pop_front())
				waiting += 1
				continue
			warm.queued = false
			warm.work.clear()
			_warm_queue.pop_front()
			waiting = 0
		PreparationBudget.finish(started)
		return preparation_pending()

	func _prepare_owner(id: int, view: SubViewport) -> bool:
		var renderer := instance_from_id(id) as Node
		if view == null or renderer == null or view.get_parent() != renderer or ActorInputs.view(renderer) != view:
			_forget_warm_owner(id)
			return false
		_select_texture_owner(view)
		return true

	func _prepare_item_batch(warm: WarmOwner, deadline: int) -> bool:
		while warm.next < warm.work.size():
			if Time.get_ticks_usec() >= deadline: return false
			var item: CanvasItem = warm.work[warm.next]
			if is_instance_valid(item) and not _prepare_item(item, warm, deadline): return false
			warm.next += 1
		while not warm.proofs.is_empty() and Time.get_ticks_usec() < deadline:
			var proof: UVJob = warm.proofs.back()
			if not proof.ready: return false
			proof.publish()
			warm.proofs.pop_back()
		if not warm.proofs.is_empty(): return false
		while warm.verify_at < warm.path_order.size():
			if Time.get_ticks_usec() >= deadline: return false
			var key: Array = warm.path_order[warm.verify_at]
			if source_images.prepared(key[0], key[1]) == null: return false
			warm.verify_at += 1
		return true

	func _prepare_item(item: CanvasItem, warm: WarmOwner, deadline: int) -> bool:
		var texture: Texture2D = item.texture
		if texture == null or texture is AtlasTexture or texture.has_meta("gear_rest_image"): return true
		var image: Image
		var entry: Dictionary = _textures.get(texture.get_instance_id(), {})
		if entry.is_empty():
			var path: String = SourceImages.path_for(texture)
			if not path.is_empty() and source_images.prepared(path, SourceImages.imported_for(texture)) == null: return false
			image = source_images.image_for(texture, false)
			if image == null: return true
			_remember_pixels(texture, image, true)
		else:
			image = entry["image"]
			entry["prepared"] = true
			_claim_pixels(texture.get_instance_id(), entry)
		if Time.get_ticks_usec() >= deadline: return false
		if not item is Polygon2D or image.get_format() != Image.FORMAT_RGBA8 or not _owned_pixels(texture): return true
		var mesh := item as Polygon2D
		var topology: Topology = _mesh_topology(mesh)
		if not mesh.skeleton.is_empty() and mesh.get_bone_count() > 0:
			if topology.skin == null: topology.skin = SkinBinding.new()
			if not topology.skin.ready and not topology.skin.advance(mesh, deadline): return false
		if Time.get_ticks_usec() >= deadline: return false
		var groups: Array = mesh.polygons
		if groups.is_empty(): return true
		var uv: PackedVector2Array = _action_uv(mesh, mesh.polygon)
		if topology.groups == groups and topology.classified_image == image and topology.classified_uv == uv: return true
		var job: UVJob = topology.worker
		if job == null or job.image != image or job.uv != uv or job.groups != groups:
			job = UVJob.new()
			job.image = image
			job.uv = uv
			# The entries are packed index arrays with copy-on-write storage.
			job.groups = groups.duplicate()
			job.topology = weakref(topology)
			topology.worker = job
			source_images.pending.append(job)
		warm.proofs.append(job)
		return true

	static func _action_uv(mesh: Polygon2D, vertices: PackedVector2Array) -> PackedVector2Array:
		var uv: PackedVector2Array = mesh.uv
		if uv.size() != vertices.size(): uv = vertices
		var rotation: float = mesh.texture_rotation
		var offset: Vector2 = mesh.texture_offset
		var scale: Vector2 = mesh.texture_scale
		if rotation != 0.0 or offset != Vector2.ZERO or scale != Vector2.ONE:
			for index: int in uv.size(): uv[index] = offset + uv[index].rotated(rotation) * scale
		return uv

	func _select_texture_owner(view: SubViewport) -> void:
		var owner: Node = view.get_parent()
		if owner == null: owner = view
		_owner_id = owner.get_instance_id() if owner.is_inside_tree() else 0
		if _owner_id == 0: return
		if not _texture_owners.has(_owner_id):
			_texture_owners[_owner_id] = {}
			owner.tree_exiting.connect(_release_texture_owner.bind(_owner_id), CONNECT_ONE_SHOT)
		_owner_textures = _texture_owners[_owner_id]

	func _release_texture_owner(owner_id: int) -> void:
		_gear_sources.erase(owner_id)
		var ids: Dictionary = _texture_owners[owner_id]
		_texture_owners.erase(owner_id)
		for id: int in ids:
			var entry: Dictionary = _textures[id]
			var owners: Dictionary = entry["owners"]
			owners.erase(owner_id)
			if owners.is_empty(): _invalidate_pixels(id)
		if _owner_id == owner_id:
			_owner_id = 0
			_owner_textures = {}

	func _drop_texture_owner(id: int, owner: int) -> void:
		var entry: Dictionary = _textures.get(id, {})
		if entry.is_empty() or not entry["owners"].has(owner): return
		(_texture_owners[owner] as Dictionary).erase(id)
		var owners: Dictionary = entry["owners"]
		owners.erase(owner)
		if owners.is_empty(): _invalidate_pixels(id)

	func _pixels(texture: Texture2D) -> Image:
		if not source_pixels.is_valid() and texture.has_meta("gear_rest_image"):
			return texture.get_meta("gear_rest_image") as Image
		# An atlas can change through its underlying texture without changing
		# its own resource. Sample the current source and crop on demand.
		if not source_pixels.is_valid() and texture is AtlasTexture:
			var image: Image = source_images.image_for(texture)
			if image == null: _missing_pixels(texture)
			return image
		var id: int = texture.get_instance_id()
		var entry: Dictionary = _textures.get(id, {})
		if entry.is_empty():
			var image: Image = source_pixels.call(texture) if source_pixels.is_valid() else source_images.image_for(texture)
			if image == null:
				_missing_pixels(texture)
				return null
			if _owner_id == 0: return image
			var job: SourceImages.Decode = source_images.prepared(SourceImages.path_for(texture), SourceImages.imported_for(texture))
			_remember_pixels(texture, image, job != null and job.image == image)
			return image
		_claim_pixels(id, entry)
		return entry["image"]

	func _missing_pixels(texture: Texture2D) -> void:
		capture_missing = true
		if not collect_cells or single_quad or not SourceImages.has_rendering_device(): return
		# Keep the full object IDs in the key.
		var source_key: Array = [_owner_id, texture.get_instance_id()]
		if _reported_missing.has(source_key): return
		_reported_missing[source_key] = true
		var owner: Node = instance_from_id(_owner_id) as Node if _owner_id != 0 else null
		push_error("Missing CPU occlusion snapshot for texture %d, owner %s" %
			[texture.get_instance_id(), owner.get_path() if owner != null else "<detached>"])

	func _claim_pixels(id: int, entry: Dictionary) -> void:
		if _owner_id != 0 and not _owner_textures.has(id):
			_owner_textures[id] = true
			entry["owners"][_owner_id] = true
			var warm: WarmOwner = _warm_owners.get(_owner_id)
			if warm != null and not warm.tracked_textures.has(id):
				warm.tracked_textures[id] = true
				warm.texture_leases.append(id)

	func _remember_pixels(texture: Texture2D, image: Image, prepared: bool) -> void:
		var path: String = SourceImages.path_for(texture)
		var job: SourceImages.Decode = source_images.prepared(path, SourceImages.imported_for(texture))
		var shared: bool = job != null and job.image == image
		var rgba: PackedByteArray = job.pixels if shared else image.get_data()
		var bytes: int = rgba.size()
		if bytes > SOURCE_IMAGE_BYTES: return
		var extra: int = 0 if shared else bytes * 2
		if prepared and not source_images.can_reserve(extra): return
		while not source_images.can_reserve(extra):
			var oldest: int = 0
			for id: int in _textures:
				if _textures[id]["extra"] == 0: continue
				oldest = id
				break
			if oldest == 0: return
			_invalidate_pixels(oldest)
		source_images.other_bytes += extra
		var id: int = texture.get_instance_id()
		if shared: job.borrowers += 1
		var entry := {"image": image, "rgba": rgba, "bytes": bytes, "extra": extra, "texture": weakref(texture),
			"decode_lease": job if shared else null,
			"owners": {}, "prepared": prepared}
		_textures[id] = entry
		_cached_image_bytes += bytes
		texture.changed.connect(_texture_pixels_changed.bind(id))
		_claim_pixels(id, entry)

	static func _owned_pixels(texture: Texture2D) -> bool:
		return (texture is ImageTexture or texture is CompressedTexture2D) and texture.get_script() == null \
			and not texture.has_meta("gear_rest_image")

	func _bounded_alpha(texture: Texture2D) -> bool:
		if not _owned_pixels(texture): return false
		if not texture.changed.is_connected(_replay.clear): texture.changed.connect(_replay.clear)
		var image: Image = _pixels(texture)
		return image != null and image.get_format() == Image.FORMAT_RGBA8

	func _texture_pixels_changed(id: int) -> void:
		var owners: Dictionary = _textures[id]["owners"]
		var texture: Texture2D = _textures[id]["texture"].get_ref()
		if texture != null: texture.set_meta("_board_changed_source", true)
		_invalidate_pixels(id)
		for owner: int in owners: _dirty_bindings(owner)

	func _invalidate_pixels(id: int) -> void:
		var entry: Dictionary = _textures.get(id, {})
		if entry.is_empty(): return
		var texture: Texture2D = entry["texture"].get_ref()
		if texture != null: texture.changed.disconnect(_texture_pixels_changed.bind(id))
		for owner_id: int in entry["owners"]:
			(_texture_owners[owner_id] as Dictionary).erase(id)
		var image: Image = entry["image"]
		for topology: Topology in _topologies.values():
			if topology.worker != null and topology.worker.image == image: topology.worker = null
			if topology.preparation != null and topology.preparation.image == image: topology.preparation = null
			if topology.classified_image != image: continue
			topology.classified_image = null
			# Queued blocks still own their packed snapshots.
			topology.classified = PackedInt32Array()
			topology.classified_uv = PackedVector2Array()
		_cached_image_bytes -= entry["bytes"]
		source_images.other_bytes -= entry["extra"]
		_textures.erase(id)
		if entry["decode_lease"] != null: source_images.release_borrower(entry["decode_lease"])

	func _sprite(sprite: Sprite2D, opacity: float) -> void:
		if opacity <= 0.0: return
		var image: Image = _pixels(sprite.texture)
		if image == null: return
		var rect: Rect2 = sprite.get_rect()
		var region: Rect2 = sprite.region_rect if sprite.region_enabled else Rect2(Vector2.ZERO, sprite.texture.get_size())
		region.size /= Vector2(sprite.hframes, sprite.vframes)
		region.position += Vector2(sprite.frame_coords) * region.size
		if sprite.flip_h: region.position.x += region.size.x; region.size.x *= -1.0
		if sprite.flip_v: region.position.y += region.size.y; region.size.y *= -1.0
		var transform: Transform2D = sprite.global_transform
		if single_quad:
			var first: Vector2 = transform * rect.position
			var second: Vector2 = transform * Vector2(rect.end.x, rect.position.y)
			var third: Vector2 = transform * Vector2(rect.position.x, rect.end.y)
			var crop := Rect2i()
			if sprite.region_enabled and sprite.region_filter_clip_enabled:
				var lower: Vector2 = region.position.min(region.end)
				crop = Rect2i(Vector2i(lower.floor()), Vector2i(region.position.max(region.end).ceil() - lower.floor()))
			_paint(image, first, second, third, region.position, Vector2(region.size.x, 0.0),
				Vector2(0.0, region.size.y), opacity, _linear(sprite), _repeat(sprite), true, crop)
			return
		_stamp(image, transform * rect.position, transform * rect.end - transform * rect.position,
			transform.basis_xform(Vector2(rect.size.x, 0.0)), region.position, region.size, Vector2(region.size.x, 0.0), opacity)
		_stamp(image, transform * rect.position, transform.basis_xform(Vector2(0.0, rect.size.y)),
			transform * rect.end - transform * rect.position, region.position, Vector2(0.0, region.size.y), region.size, opacity)

	func _mesh(mesh: Polygon2D, opacity: float) -> void:
		var image: Image = _pixels(mesh.texture)
		if image == null or opacity <= 0.0: return
		var vertices: PackedVector2Array = mesh.polygon
		var uv: PackedVector2Array = mesh.uv
		if uv.size() != vertices.size(): uv = vertices
		var transform: Transform2D = mesh.global_transform
		var topology: Topology = _topologies.get(mesh.get_instance_id()) if not single_quad else null
		var binding: SkinBinding = topology.skin if _fast_meshes and topology != null and topology.checked_skin == _capture_serial else null
		var local: PackedVector2Array = _skin(mesh, vertices, _fast_meshes, binding)
		# Godot scales both the basis and origin of Polygon2D's UV transform.
		var rotation: float = mesh.texture_rotation
		var offset: Vector2 = mesh.offset
		var texture_offset: Vector2 = mesh.texture_offset
		var texture_scale: Vector2 = mesh.texture_scale
		var uv_transform: Transform2D = Transform2D(rotation, texture_offset).scaled(texture_scale)
		if offset == Vector2.ZERO:
			local = transform * local
		else:
			for index: int in local.size(): local[index] = transform * (local[index] + offset)
		if single_quad:
			uv = uv_transform * uv
		elif rotation != 0.0 or texture_offset != Vector2.ZERO or texture_scale != Vector2.ONE:
			for index: int in uv.size(): uv[index] = texture_offset + uv[index].rotated(rotation) * texture_scale
		var linear: bool = single_quad and _linear(mesh)
		var repeat: int = _repeat(mesh) if single_quad else CanvasItem.TEXTURE_REPEAT_DISABLED
		var groups: Array = mesh.polygons
		if groups.is_empty():
			var triangulated: PackedInt32Array = Geometry2D.triangulate_polygon(vertices)
			for index: int in range(0, triangulated.size(), 3):
				_triangle(image, local, uv, triangulated[index], triangulated[index + 1], triangulated[index + 2], opacity, linear, repeat)
			return
		if not single_quad:
			if not _fast_meshes or topology == null or topology.checked_capture != _capture_serial:
				topology = _topology(mesh, groups)
			var triangles: PackedInt32Array = topology.triangles
			if _fast_meshes and _owned_pixels(mesh.texture) and image.get_format() == Image.FORMAT_RGBA8:
				var entry: Dictionary = _textures.get(mesh.texture.get_instance_id(), {})
				if not entry.is_empty() and _stamp_classified(topology, image, local, uv, opacity, entry): return
			for index: int in range(0, triangles.size(), 3):
				var a: int = triangles[index]
				var b: int = triangles[index + 1]
				var c: int = triangles[index + 2]
				var origin: Vector2 = local[a]
				var texel: Vector2 = uv[a]
				_stamp(image, origin, local[b] - origin, local[c] - origin,
					texel, uv[b] - texel, uv[c] - texel, opacity)
			return
		for indices: PackedInt32Array in groups:
			if single_quad and indices.size() > 3:
				var contour := PackedVector2Array()
				for vertex: int in indices: contour.append(vertices[vertex])
				var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(contour)
				for index: int in range(0, triangles.size(), 3):
					_triangle(image, local, uv, indices[triangles[index]], indices[triangles[index + 1]],
						indices[triangles[index + 2]], opacity, linear, repeat)
			else:
				for index: int in range(1, indices.size() - 1):
					_triangle(image, local, uv, indices[0], indices[index], indices[index + 1], opacity, linear, repeat)

	func _topology(mesh: Polygon2D, groups: Array) -> Topology:
		return _prepare_topology(mesh, groups, 0)

	func _mesh_topology(mesh: Polygon2D) -> Topology:
		var id: int = mesh.get_instance_id()
		var cached: Topology = _topologies.get(id)
		if cached == null:
			cached = Topology.new()
			mesh.tree_exiting.connect(_forget_topology.bind(id), CONNECT_ONE_SHOT)
			_topologies[id] = cached
		return cached

	func _prepare_topology(mesh: Polygon2D, groups: Array, deadline: int) -> Topology:
		var cached: Topology = _mesh_topology(mesh)
		if cached.worker != null and cached.worker.ready: cached.worker.publish()
		if cached.groups == groups: return cached
		if cached.build_groups != groups:
			cached.build_groups = groups.duplicate(true)
			cached.build_triangles = PackedInt32Array()
			cached.build_group = 0
			cached.build_face = 1
		while cached.build_group < cached.build_groups.size():
			var indices: PackedInt32Array = cached.build_groups[cached.build_group]
			if indices.size() == 3:
				cached.build_triangles.append_array(indices)
			else:
				while cached.build_face < indices.size() - 1:
					var index: int = cached.build_face
					cached.build_triangles.append(indices[0])
					cached.build_triangles.append(indices[index])
					cached.build_triangles.append(indices[index + 1])
					cached.build_face += 1
					if deadline != 0 and index % TOPOLOGY_CHECK_INTERVAL == 0 and Time.get_ticks_usec() >= deadline: return null
			cached.build_group += 1
			cached.build_face = 1
			if deadline != 0 and cached.build_group % TOPOLOGY_CHECK_INTERVAL == 0 and Time.get_ticks_usec() >= deadline: return null
		cached.groups = cached.build_groups
		cached.triangles = cached.build_triangles
		cached.build_groups = []
		cached.build_triangles = PackedInt32Array()
		cached.classified_image = null
		cached.preparation = null
		if cached.worker != null and cached.worker.groups != groups: cached.worker = null
		return cached

	func _forget_topology(id: int) -> void:
		_topologies.erase(id)

	# Omit only triangles whose complete reachable UV rectangle is transparent.
	# Barycentrics that pass the original test lie in [0, 1] and sum to at
	# most one. With bounded UVs, the rounded differences, products and
	# sums shift their convex combination by less than one texel.
	func _classify_uv(topology: Topology, image: Image, uv: PackedVector2Array) -> bool:
		_prepare_uv(topology, image, uv, 0)
		return topology.classified_image == image and topology.classified_uv == uv

	func _prepare_uv(topology: Topology, image: Image, uv: PackedVector2Array, deadline: int) -> bool:
		var work: UVPreparation = topology.preparation
		if work == null or work.image != image or work.uv != uv:
			work = UVPreparation.new(image, uv, topology.triangles)
			topology.preparation = work
		if not work.advance(deadline): return false
		if work.valid:
			topology.classified_uv = work.uv
			topology.classified_image = work.image
			topology.classified = work.classified
		topology.preparation = null
		return true

	func _stamp_classified(topology: Topology, image: Image, points: PackedVector2Array, uv: PackedVector2Array,
			opacity: float, entry: Dictionary = {}) -> bool:
		# The legacy inverse stays finite at its smallest accepted determinant.
		if not is_finite(opacity): return false
		for point: Vector2 in points:
			# The native clamp preserves in-range components. Non-finite
			# coordinates cannot compare equal to their bounded value.
			if point.clamp(MIN_PROJECTED_POINT, MAX_PROJECTED_POINT) != point: return false
		var classified: bool = topology.classified_image == image and topology.classified_uv == uv
		if not classified and not entry.get("prepared", false):
			if not _classify_uv(topology, image, uv): return false
			classified = true
		if not classified:
			# The exact worker can also sample the full triangle list while
			# a prepared image's optional UV proof is still queued.
			for point: Vector2 in uv:
				if not point.is_finite() or maxf(absf(point.x), absf(point.y)) > UV_PROOF_LIMIT: return false
		var triangles: PackedInt32Array = topology.classified if classified else topology.triangles
		var stride: int = 4 if classified else 3
		var block_size: int = TRIANGLES_PER_BLOCK * stride
		var pixels: PackedByteArray = entry["rgba"] if entry.has("rgba") else image.get_data()
		for first: int in range(0, triangles.size(), block_size):
			var block := RasterBlock.new()
			block.points = points
			block.uv = uv
			block.triangles = triangles
			block.rgba = pixels
			block.image_size = image.get_size()
			block.size = size
			block.first = first
			block.end = mini(first + block_size, triangles.size())
			block.face_stride = stride
			block.opacity = opacity
			block.scale = _scale
			block.alpha_values = _rgba8_alpha
			if _submit_blocks: block.task = WorkerThreadPool.add_task(block.claim_and_build, true)
			_draw_queue.append(block)
		return true

	func _finish_block(block: RasterBlock) -> void:
		if block.task >= 0:
			if block.ran_inline: _replay.pending.append(block)
			else: WorkerThreadPool.wait_for_task_completion(block.task)
		# A sample above 0.5 makes its pixel solid for every incoming
		# partial alpha in [0, 0.5]. The partial stream keeps its original
		# order for all pixels that remain unsolid.
		for pixel: int in block.opaque:
			if _solid[pixel] != 0: continue
			_solid[pixel] = 1
			_occupied.append(pixel)
		for index: int in block.partial.size():
			var pixel: int = block.partial[index]
			if _solid[pixel] != 0: continue
			var alpha: float = block.values[index]
			var merged: float = alpha + _alpha[pixel] * (1.0 - alpha)
			if merged > OPAQUE_ALPHA:
				_solid[pixel] = 1
				_occupied.append(pixel)
			else: _alpha[pixel] = merged

	static func _byte_alpha() -> PackedFloat32Array:
		var levels := PackedFloat32Array()
		levels.resize(256)
		for index: int in 256: levels[index] = float(index) / 255.0
		return levels

	static func _skin(mesh: Polygon2D, vertices: PackedVector2Array, batch_vertices: bool = false,
			binding: SkinBinding = null) -> PackedVector2Array:
		var skeleton: Skeleton2D = mesh.get_node_or_null(mesh.skeleton) if not mesh.skeleton.is_empty() else null
		if skeleton == null: return vertices
		var skinned := PackedVector2Array()
		skinned.resize(vertices.size())
		var totals := PackedFloat32Array()
		if binding != null: totals = binding.totals
		else: totals.resize(vertices.size())
		var to_skeleton: Transform2D = skeleton.global_transform.affine_inverse() * mesh.global_transform
		var from_skeleton: Transform2D = to_skeleton.affine_inverse()
		var to_mesh: Transform2D = from_skeleton * skeleton.global_transform.affine_inverse()
		for index: int in mesh.get_bone_count():
			var bone: Bone2D = skeleton.get_node_or_null(mesh.get_bone_path(index))
			if bone == null: continue
			var pose: Transform2D = to_mesh * bone.global_transform * bone.get_skeleton_rest().affine_inverse() * to_skeleton
			var weights: PackedFloat32Array = binding.weights[index] if binding != null else mesh.get_bone_weights(index)
			if binding != null:
				var posed: PackedVector2Array = pose * vertices
				for vertex: int in binding.vertices[index]:
					if vertex >= vertices.size(): break
					var weight: float = weights[vertex]
					skinned[vertex] += posed[vertex] * weight
				continue
			if batch_vertices:
				var posed: PackedVector2Array = pose * vertices
				for vertex: int in mini(vertices.size(), weights.size()):
					var weight: float = weights[vertex]
					if weight <= 0.0: continue
					skinned[vertex] += posed[vertex] * weight
					totals[vertex] += weight
				continue
			for vertex: int in mini(vertices.size(), weights.size()):
				var weight: float = weights[vertex]
				if weight <= 0.0: continue
				skinned[vertex] += (pose * vertices[vertex]) * weight
				totals[vertex] += weight
		for vertex: int in vertices.size():
			skinned[vertex] = skinned[vertex] / totals[vertex] if totals[vertex] > 0.0 else vertices[vertex]
		return skinned

	func _triangle(image: Image, points: PackedVector2Array, uv: PackedVector2Array, a: int, b: int, c: int, opacity: float, linear: bool, repeat: int) -> void:
		if single_quad:
			_paint(image, points[a], points[b], points[c], uv[a], uv[b] - uv[a], uv[c] - uv[a], opacity, linear, repeat)
			return
		_stamp(image, points[a], points[b] - points[a], points[c] - points[a],
			uv[a], uv[b] - uv[a], uv[c] - uv[a], opacity)

	func _stamp(image: Image, p: Vector2, u: Vector2, v: Vector2, texel_at: Vector2, tu: Vector2, tv: Vector2, opacity: float) -> void:
		if _queue_stamps:
			_draw_queue.append(_stamp.bind(image, p, u, v, texel_at, tu, tv, opacity))
			return
		var basis := Transform2D(u * _scale, v * _scale, p * _scale)
		if is_zero_approx(basis.determinant()): return
		var inverse: Transform2D = basis.affine_inverse()
		var rect := Rect2(basis.origin, Vector2.ZERO)
		rect = rect.expand(basis.origin + basis.x).expand(basis.origin + basis.y)
		var start: Vector2i = Vector2i(rect.position.floor()).max(Vector2i.ZERO)
		var end: Vector2i = Vector2i(rect.end.ceil()).min(size)
		var image_size: Vector2i = image.get_size()
		var width: int = size.x
		for y: int in range(start.y, end.y):
			var row: int = y * width
			for x: int in range(start.x, end.x):
				var index: int = row + x
				if _solid[index] != 0: continue
				var bary: Vector2 = inverse * Vector2(x + 0.5, y + 0.5)
				if bary.x < 0.0 or bary.y < 0.0 or bary.x + bary.y > 1.0: continue
				var texel := Vector2i((texel_at + bary.x * tu + bary.y * tv).floor())
				if texel.x < 0 or texel.y < 0 or texel.x >= image_size.x or texel.y >= image_size.y: continue
				var alpha: float = image.get_pixelv(texel).a * opacity
				var merged: float = alpha + _alpha[index] * (1.0 - alpha)
				if merged > OPAQUE_ALPHA:
					_solid[index] = 1
					if collect_cells: _occupied.append(index)
				else: _alpha[index] = merged

	func _paint(image: Image, a: Vector2, b: Vector2, c: Vector2, uv: Vector2, tu: Vector2, tv: Vector2,
			opacity: float, linear: bool, repeat: int, quad: bool = false, crop: Rect2i = Rect2i()) -> void:
		a *= _scale
		b *= _scale
		c *= _scale
		var basis := Transform2D(b - a, c - a, a)
		var winding: float = signf(basis.determinant())
		if winding == 0.0: return
		var inverse: Transform2D = basis.affine_inverse()
		var rect: Rect2 = Rect2(a, Vector2.ZERO).expand(b).expand(c)
		var other: Vector2 = b + c - a if quad else c
		rect = rect.expand(other)
		var start: Vector2i = Vector2i(rect.position.floor()).max(Vector2i.ZERO)
		var end: Vector2i = Vector2i(rect.end.ceil()).min(size)
		var limits := Rect2i(Vector2i.ZERO, image.get_size())
		if crop.has_area():
			limits = limits.intersection(crop)
			repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		if not limits.has_area(): return
		var lower: Vector2i = limits.position
		var upper: Vector2i = limits.end - Vector2i.ONE
		for y: int in range(start.y, end.y):
			for x: int in range(start.x, end.x):
				var index: int = y * size.x + x
				if _solid[index] != 0: continue
				var point := Vector2(x + 0.5, y + 0.5)
				if not _covers_edge(a, b, point, winding) or not _covers_edge(c, a, point, winding): continue
				if not _covers_edge(b, other, point, winding): continue
				if quad and not _covers_edge(other, c, point, winding): continue
				var bary: Vector2 = inverse * point
				var texel: Vector2 = uv + bary.x * tu + bary.y * tv
				var alpha: float = _sample_alpha(image, texel, lower, upper, linear, repeat)
				_blend(index, alpha * opacity)

	func _blend(index: int, alpha: float) -> void:
		var merged: float = alpha + _alpha[index] * (1.0 - alpha)
		if merged > OPAQUE_ALPHA: _solid[index] = 1
		else: _alpha[index] = merged

	static func _covers_edge(a: Vector2, b: Vector2, point: Vector2, winding: float) -> bool:
		var edge: Vector2 = b - a
		# Evaluate a shared edge from the same endpoint in both primitives.
		# Reversing its orientation then changes only the sign, including ties.
		var side: float = edge.cross(point - a) if _top_left(edge) else -(-edge).cross(point - b)
		return side * winding > 0.0 or (side == 0.0 and _top_left(edge * winding))

	static func _sample_alpha(image: Image, texel: Vector2, lower: Vector2i, upper: Vector2i, linear: bool, repeat: int) -> float:
		if not linear: return image.get_pixelv(_address(Vector2i(texel.floor()), lower, upper, repeat)).a
		var center: Vector2 = texel - Vector2(0.5, 0.5)
		var base := Vector2i(center.floor())
		var fraction: Vector2 = center - Vector2(base)
		var top: float = lerpf(image.get_pixelv(_address(base, lower, upper, repeat)).a,
			image.get_pixelv(_address(base + Vector2i.RIGHT, lower, upper, repeat)).a, fraction.x)
		var bottom: float = lerpf(image.get_pixelv(_address(base + Vector2i.DOWN, lower, upper, repeat)).a,
			image.get_pixelv(_address(base + Vector2i.ONE, lower, upper, repeat)).a, fraction.x)
		return lerpf(top, bottom, fraction.y)

	static func _address(texel: Vector2i, lower: Vector2i, upper: Vector2i, repeat: int) -> Vector2i:
		if repeat == CanvasItem.TEXTURE_REPEAT_DISABLED: return texel.clamp(lower, upper)
		var span: Vector2i = upper - lower + Vector2i.ONE
		var relative: Vector2i = texel - lower
		if repeat == CanvasItem.TEXTURE_REPEAT_ENABLED:
			return lower + Vector2i(posmod(relative.x, span.x), posmod(relative.y, span.y))
		var mirrored := Vector2i(posmod(relative.x, span.x * 2), posmod(relative.y, span.y * 2))
		return lower + mirrored.min(span * 2 - Vector2i.ONE - mirrored)

	func _repeat(item: CanvasItem) -> int:
		var node: Node = item
		while node is CanvasItem:
			if node.texture_repeat != CanvasItem.TEXTURE_REPEAT_PARENT_NODE: return node.texture_repeat
			node = node.get_parent()
		# The viewport enum starts at disabled. The item enum starts at inherit.
		return int(_default_repeat) + 1

	func _linear(item: CanvasItem) -> bool:
		var node: Node = item
		while node is CanvasItem:
			var filter: CanvasItem.TextureFilter = node.texture_filter
			if filter != CanvasItem.TEXTURE_FILTER_PARENT_NODE:
				return filter in [CanvasItem.TEXTURE_FILTER_LINEAR, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
					CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC]
			node = node.get_parent()
		return _default_filter in [Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR,
			Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS]

	static func _top_left(edge: Vector2) -> bool:
		return edge.y < 0.0 or (edge.y == 0.0 and edge.x > 0.0)

# The reduced rest masks still drive hysteresis and rims. Colour fill uses
# the actual sprite texels and includes the exact half-opacity boundary.
var _actions := ActionRaster.new()
var _action_masks: Dictionary = {}
var action_builds: int = 0

func retain_action_masks(active: Dictionary) -> void:
	for key: String in _action_masks.keys():
		if not active.has(key): _action_masks.erase(key)

func action_source(source: Dictionary, draw: Dictionary, stamp: Array) -> Dictionary:
	var key: String = source["key"]
	var saved: Dictionary = _action_masks.get(key, {})
	if saved.get("stamp", []) != stamp:
		var renderer: Node = source["renderer"]
		var coverage: ActionCoverage = ActionCoverage.of(renderer)
		var view: SubViewport = coverage.view if coverage != null else ActorInputs.view(renderer)
		var rig: Node2D = coverage.rig if coverage != null else ActorInputs.rig(renderer)
		if not is_instance_valid(view) or not is_instance_valid(rig): return source
		_actions.collect_cells = true
		var bits: PackedByteArray = _actions.capture(view, rig)
		if _actions.capture_missing:
			# Keep the last complete coverage while waiting for a valid snapshot.
			return source if saved.is_empty() else source.merged(saved["coverage"], true)
		action_builds += 1
		var previous: Dictionary = saved.get("mask", {})
		var mask: Dictionary = previous if previous.get("size") == _actions.size and previous.get("bits") == bits else _actions.occupancy(bits, stamp)
		saved = {"stamp": stamp, "mask": mask, "coverage": {"mask": mask, "rect": draw["rect"], "mask_flip": false}}
		_action_masks[key] = saved
	return source.merged({"mask": saved["mask"], "rect": draw["rect"], "mask_flip": false}, true)

func fill_geometry(source: Dictionary) -> Dictionary:
	if source.has("diamond"):
		var polygon: PackedVector2Array = source["diamond"]
		var bounds := Rect2(polygon[0], Vector2.ZERO)
		for point: Vector2 in polygon: bounds = bounds.expand(point)
		return source.merged({"rect": bounds}, true)
	if source["kind"] not in ["loot", "trap"]: return source
	var texture: Texture2D = source["mask_texture"]
	if not _fill_sprite_masks.has(texture):
		var image: Image = _actions.source_images.image_for(texture)
		if image == null or image.is_empty(): return source
		image = image.duplicate()
		if image.is_compressed() and image.decompress() != OK: return source
		image.convert(Image.FORMAT_RGBA8)
		var rgba: PackedByteArray = image.get_data()
		var bits := PackedByteArray()
		bits.resize(image.get_width() * image.get_height())
		for index: int in bits.size(): bits[index] = int(rgba[index * 4 + 3] >= 128)
		_fill_sprite_masks[texture] = {"key": texture.get_instance_id(), "size": image.get_size(), "bits": bits}
	return source.merged({"mask": _fill_sprite_masks[texture]}, true)

static func fill_contains(source: Dictionary, point: Vector2) -> bool:
	if source.has("diamond"): return Geometry2D.is_point_in_polygon(point, source["diamond"])
	return opaque_at(source, point)

func prepare(sources: Array[Dictionary]) -> void:
	for source: Dictionary in sources:
		source["mask"] = floor_mask(source) if source.has("diamond") else mask_for(source)

func prepare_campfire(sources: Array[Dictionary]) -> void:
	# Prune before a new occupancy crop, including a revisit with cached geometry.
	_campfire_keys.clear()
	for source: Dictionary in sources:
		if source.get("prop_kind") == "campfire_bonfire":
			_campfire_keys[[source.get("mask_texture"), source.get("mask_region", Rect2i())]] = true
	retain_campfire_regions(_campfire_keys)
	for source: Dictionary in sources:
		source["mask"] = floor_mask(source) if source.has("diamond") else mask_for(source, source.get("prop_kind") == "campfire_bonfire")


func prepare_actor(renderer: Node) -> void:
	_actions.queue_preparation(renderer)

static func blocks(target: Dictionary, blocker: Dictionary) -> bool:
	if str(blocker["kind"]) in ["prop", "terrain"]: return true
	return str(blocker["kind"]) == "unit" and str(target["kind"]) in ["unit", "loot", "trap"]

func coverage_for(sources: Array[Dictionary], index: int, prop_kind: String = "", unit_type: String = "") -> float:
	var target: Dictionary = sources[index]
	var blockers: Array[Dictionary]
	for later: int in range(index + 1, sources.size()):
		var blocker: Dictionary = sources[later]
		if not blocks(target, blocker): continue
		if not prop_kind.is_empty() and str(blocker.get("prop_kind", "")) != prop_kind: continue
		if not unit_type.is_empty() and (str(blocker["kind"]) != "unit" or str((blocker.get("data", {}) as Dictionary).get("type", "")) != unit_type): continue
		if (target["rect"] as Rect2).intersects(blocker["rect"]): blockers.append(blocker)
	return coverage_cached(target, blockers, str(target.get("key", index)) + ":" + prop_kind + ":" + unit_type)

func coverage_cached(target: Dictionary, blockers: Array[Dictionary], key: String) -> float:
	if blockers.is_empty(): return 0.0
	var signature: Array = [_geometry(target)]
	for blocker: Dictionary in blockers: signature.append(_geometry(blocker))
	var cached: Dictionary = _coverage_cache.get(key, {})
	if cached.get("signature", []) == signature: return float(cached["amount"])
	var amount: float = coverage(target, blockers)
	_coverage_cache[key] = {"signature": signature, "amount": amount}
	queries += 1
	return amount

static func _geometry(source: Dictionary) -> Array:
	var mask: Dictionary = source.get("mask", {})
	return [source["rect"], mask.get("raster_geometry", mask.get("key", "")), source.get("mask_flip", false),
		str(source["kind"]), (source.get("data", {}) as Dictionary).get("footprint", Vector2i.ONE)]

static func coverage(target: Dictionary, blockers: Array[Dictionary]) -> float:
	var mask: Dictionary = target.get("mask", {})
	var points: PackedVector2Array = mask.get("points", PackedVector2Array())
	if points.is_empty(): return 0.0
	var rect: Rect2 = target["rect"]
	if rect.get_area() <= 0.0: return 0.0
	var flip: bool = target.get("mask_flip", false)
	if mask.get("grid_samples", false) and rect.size.x > 0.0:
		return float(_covered_grid(mask, rect, flip, blockers)) / float(points.size())
	var rects: Array[Rect2]
	var flips: Array[bool]
	var sizes: Array[Vector2i]
	var bits: Array[PackedByteArray]
	for blocker: Dictionary in blockers:
		var front: Rect2 = blocker["rect"]
		var front_mask: Dictionary = blocker.get("mask", {})
		if front_mask.is_empty(): continue
		rects.append(front)
		flips.append(blocker.get("mask_flip", false))
		sizes.append(front_mask["size"])
		bits.append(front_mask["bits"])
	var count: int = rects.size()
	if count == 0: return 0.0
	var covered: int = 0
	for point: Vector2 in points:
		if flip: point.x = 1.0 - point.x
		var world: Vector2 = rect.position + point * rect.size
		for index: int in count:
			var front: Rect2 = rects[index]
			if not front.has_point(world): continue
			var uv: Vector2 = (world - front.position) / front.size
			if flips[index]: uv.x = 1.0 - uv.x
			var dimensions: Vector2i = sizes[index]
			var x: int = clampi(int(uv.x * dimensions.x), 0, dimensions.x - 1)
			var y: int = clampi(int(uv.y * dimensions.y), 0, dimensions.y - 1)
			if bits[index][y * dimensions.x + x] != 0:
				covered += 1
				break # Union: each opaque target sample counts once.
	return float(covered) / float(points.size())

const COVERAGE_WORD_BITS := 64

# A target row is a set of opaque sample columns. Project blocker rows onto
# that same grid and OR them before counting, so overlaps still count once.
static func _covered_grid(mask: Dictionary, rect: Rect2, flip: bool, blockers: Array[Dictionary]) -> int:
	var size: Vector2i = mask["size"]
	var grid_size := Vector2(size)
	var bounds: Rect2 = mask.get("bounds", Rect2(Vector2.ZERO, Vector2.ONE))
	var cells := Rect2i(Vector2i((bounds.position * grid_size).round()), Vector2i((bounds.size * grid_size).round()))
	var axes: Dictionary = _coverage_axes(mask, rect, size, flip)
	var x_axis: PackedFloat64Array = axes["x"]
	var y_axis: PackedFloat64Array = axes["y"]
	var first_x: int = size.x - cells.end.x if flip else cells.position.x
	var last_x: int = size.x - cells.position.x - 1 if flip else cells.end.x - 1
	var lower := Vector2(x_axis[first_x], y_axis[cells.position.y])
	var upper := Vector2(x_axis[last_x], y_axis[cells.end.y - 1])
	var target_rows: PackedInt64Array = _coverage_words(mask)
	var covered: int = 0
	@warning_ignore("integer_division")
	var first_word: int = cells.position.x / COVERAGE_WORD_BITS
	for left: int in range(first_word * COVERAGE_WORD_BITS, cells.end.x, COVERAGE_WORD_BITS):
		var rows := PackedInt64Array()
		rows.resize(size.y)
		for blocker: Dictionary in blockers:
			var front: Rect2 = blocker["rect"]
			if upper.x < front.position.x or upper.y < front.position.y or lower.x >= front.end.x or lower.y >= front.end.y: continue
			var front_mask: Dictionary = blocker.get("mask", {})
			if front_mask.is_empty() or front.size.x <= 0.0 or front.size.y <= 0.0: continue
			var front_flip: bool = blocker.get("mask_flip", false)
			if not _opaque_cells_reachable(front, front_mask, front_flip, lower, upper): continue
			_project_coverage_rows(rows, x_axis, y_axis, cells, left, flip, front, front_mask, front_flip)
		@warning_ignore("integer_division")
		var word_offset: int = left / COVERAGE_WORD_BITS * size.y
		for y: int in range(cells.position.y, cells.end.y):
			var row: int = rows[y]
			if row == 0: continue
			var painted: int = row & target_rows[word_offset + y]
			if painted != 0: covered += _bit_count(painted)
	return covered

static func _opaque_cells_reachable(front: Rect2, mask: Dictionary, flip: bool, lower: Vector2, upper: Vector2) -> bool:
	if not mask.get("grid_samples", false) or not mask.has("bounds"): return true
	var size := Vector2(mask["size"])
	var bounds: Rect2 = mask["bounds"]
	var first: Vector2 = (bounds.position * size).round()
	var end: Vector2 = first + (bounds.size * size).round()
	var low: Vector2 = (lower - front.position) / front.size
	var high: Vector2 = (upper - front.position) / front.size
	# Compare the same discrete indices as the sampler, including at the
	# mirrored edge, where 1 - u rounds independently of u.
	if flip:
		var low_sample: float = low.x
		low.x = 1.0 - high.x
		high.x = 1.0 - low_sample
	# Clamp before converting: an endpoint far outside a very thin blocker can
	# exceed the int64 range, and x86-64 turns that into INT64_MIN.
	return int(clampf(high.x * size.x, 0.0, size.x - 1.0)) >= int(first.x) \
		and int(clampf(high.y * size.y, 0.0, size.y - 1.0)) >= int(first.y) \
		and int(clampf(low.x * size.x, 0.0, size.x - 1.0)) < int(end.x) \
		and int(clampf(low.y * size.y, 0.0, size.y - 1.0)) < int(end.y)

static func opaque_samples_may_meet(target: Dictionary, blocker: Dictionary) -> bool:
	var mask: Dictionary = target["mask"]
	if not mask.get("grid_samples", false) or not mask.has("bounds"): return true
	var size := Vector2(mask["size"])
	var bounds: Rect2 = mask["bounds"]
	var first: Vector2 = ((bounds.position * size).round() + Vector2.ONE * 0.5) / size
	var last: Vector2 = ((bounds.end * size).round() - Vector2.ONE * 0.5) / size
	if target.get("mask_flip", false):
		var first_x: float = first.x
		first.x = 1.0 - last.x
		last.x = 1.0 - first_x
	var rect: Rect2 = target["rect"]
	var lower: Vector2 = rect.position + first * rect.size
	var upper: Vector2 = rect.position + last * rect.size
	var front: Rect2 = blocker["rect"]
	if front.size.x <= 0.0 or front.size.y <= 0.0: return false
	if upper.x < front.position.x or upper.y < front.position.y or lower.x >= front.end.x or lower.y >= front.end.y:
		return false
	return _opaque_cells_reachable(front, blocker["mask"], blocker.get("mask_flip", false), lower, upper)

static func _coverage_words(mask: Dictionary) -> PackedInt64Array:
	if mask.has("coverage_words"): return mask["coverage_words"]
	var rows := PackedInt64Array()
	var size: Vector2i = mask["size"]
	rows.resize(ceili(float(size.x) / COVERAGE_WORD_BITS) * size.y)
	for point: Vector2 in mask["points"]:
		var x: int = int(point.x * size.x)
		var y: int = int(point.y * size.y)
		@warning_ignore("integer_division")
		var row: int = x / COVERAGE_WORD_BITS * size.y + y
		rows[row] |= 1 << (x % COVERAGE_WORD_BITS)
	mask["coverage_words"] = rows
	return rows

static func _coverage_axes(mask: Dictionary, rect: Rect2, size: Vector2i, flip: bool) -> Dictionary:
	var stamp: Array = [rect, flip]
	if mask.get("coverage_axes_stamp", []) == stamp: return mask["coverage_axes"]
	# The X and Y lanes independently store the world positions of the sample
	# centres. A stationary target reuses them as blockers move across it.
	var grid_size := Vector2(size)
	var x_axis := PackedFloat64Array()
	var y_axis := PackedFloat64Array()
	x_axis.resize(size.x)
	y_axis.resize(size.y)
	for index: int in maxi(size.x, size.y):
		var uv := Vector2.ONE * (index + 0.5) / grid_size
		if flip: uv.x = 1.0 - uv.x
		var world: Vector2 = rect.position + uv * rect.size
		if index < size.x: x_axis[size.x - 1 - index if flip else index] = world.x
		if index < size.y: y_axis[index] = world.y
	var axes := {"x": x_axis, "y": y_axis}
	mask["coverage_axes_stamp"] = stamp
	mask["coverage_axes"] = axes
	return axes

static func _project_coverage_rows(rows: PackedInt64Array, x_axis: PackedFloat64Array, y_axis: PackedFloat64Array,
		cells: Rect2i, left: int, target_flip: bool, front: Rect2, front_mask: Dictionary, front_flip: bool) -> void:
	var front_size: Vector2i = front_mask["size"]
	var front_width: int = front_size.x
	var front_height: int = front_size.y
	var columns := PackedInt64Array()
	columns.resize(front_width)
	var first: int = -1
	var last: int = -1
	var front_pos: Vector2 = front.position
	var front_extent: Vector2 = front.size
	# Keep the original Vector2 arithmetic and half-open rect edges. The
	# two axes are independent, including at rounded pixel boundaries.
	var x_start: int = x_axis.bsearch(front_pos.x)
	var x_stop: int = x_axis.bsearch(front.end.x)
	var x_size: int = x_axis.size()
	if target_flip:
		var old_start: int = x_start
		x_start = x_size - x_stop
		x_stop = x_size - old_start
	x_start = maxi(x_start, maxi(left, cells.position.x))
	x_stop = mini(x_stop, mini(left + COVERAGE_WORD_BITS, cells.end.x))
	if x_start >= x_stop: return
	var target_width: int = x_stop - x_start
	var target_columns: int = -1 if target_width == COVERAGE_WORD_BITS else ((1 << target_width) - 1) << (x_start - left)
	for x: int in range(x_start, x_stop):
		var world := Vector2(x_axis[x_size - 1 - x if target_flip else x], 0.0)
		var sample: Vector2 = (world - front_pos) / front_extent
		if front_flip: sample.x = 1.0 - sample.x
		var column: int = clampi(int(sample.x * front_width), 0, front_width - 1)
		columns[column] |= 1 << (x - left)
		if first < 0: first = column
		last = column
	if last < first:
		var swap: int = first
		first = last
		last = swap
	var front_bits: PackedByteArray = front_mask["bits"]
	var front_rows: PackedInt64Array
	var front_columns: int = 0
	if front_width <= COVERAGE_WORD_BITS and front_mask.get("grid_samples", false):
		front_rows = _coverage_words(front_mask)
		var width: int = last - first + 1
		front_columns = -1 if width == COVERAGE_WORD_BITS else ((1 << width) - 1) << first
	var packed: bool = not front_rows.is_empty()
	var previous_row: int = -1
	var projected: int = 0
	var y_start: int = maxi(cells.position.y, y_axis.bsearch(front_pos.y))
	var y_stop: int = mini(cells.end.y, y_axis.bsearch(front.end.y))
	for y: int in range(y_start, y_stop):
		var world := Vector2(0.0, y_axis[y])
		var sample: Vector2 = (world - front_pos) / front_extent
		var row: int = clampi(int(sample.y * front_height), 0, front_height - 1)
		if row != previous_row:
			previous_row = row
			var hits: int = front_rows[row] & front_columns if packed else -1
			if hits == front_columns:
				projected = target_columns
			else:
				projected = 0
				if hits != 0:
					var offset: int = row * front_width
					for column: int in range(first, last + 1):
						if front_bits[offset + column] != 0: projected |= columns[column]
		rows[y] |= projected

static func _bit_count(word: int) -> int:
	word -= (word >> 1) & 0x5555555555555555
	word = (word & 0x3333333333333333) + ((word >> 2) & 0x3333333333333333)
	word = (word + (word >> 4)) & 0x0F0F0F0F0F0F0F0F
	return ((word * 0x0101010101010101) >> 56) & 0x7F

# Conservative within the occupancy grid: test cells with area, rather
# than just their center. Include the rim kernel around the rear outline.
func can_meet(target: Dictionary, blocker: Dictionary, radius: float) -> bool:
	var key: Array = [target["key"], blocker["key"]]
	var stamp: Array = [_geometry(target), _geometry(blocker), radius]
	var saved: Dictionary = _contact_cache.get(key, {})
	if saved.get("stamp", []) == stamp: return saved["meets"]
	var meets: bool = _cells_meet(target, blocker, radius)
	_contact_cache[key] = {"stamp": stamp, "meets": meets}
	return meets

static func _cells_meet(target: Dictionary, blocker: Dictionary, radius: float) -> bool:
	var target_rect: Rect2 = target["rect"]
	var front_rect: Rect2 = blocker["rect"]
	var front_mask: Dictionary = blocker["mask"]
	var front_size: Vector2i = front_mask["size"]
	var front_bits: PackedByteArray = front_mask["bits"]
	var half: Vector2 = target_rect.size * 0.5 / Vector2(target["mask"]["size"])
	var reach: Vector2 = half + Vector2.ONE * radius
	var front_step: Vector2 = Vector2(front_size) / front_rect.size
	var front_flip: bool = blocker.get("mask_flip", false)
	var target_flip: bool = target.get("mask_flip", false)
	for uv: Vector2 in target["mask"]["points"]:
		if target_flip: uv.x = 1.0 - uv.x
		var center: Vector2 = target_rect.position + uv * target_rect.size - front_rect.position
		var start := Vector2i(((center - reach) * front_step).floor())
		var end := Vector2i(((center + reach) * front_step).ceil())
		start = start.max(Vector2i.ZERO)
		end = end.min(front_size)
		for y: int in range(start.y, end.y):
			for x: int in range(start.x, end.x):
				var column: int = front_size.x - 1 - x if front_flip else x
				if front_bits[y * front_size.x + column] != 0: return true
	return false

static func opaque_at(source: Dictionary, point: Vector2) -> bool:
	var rect: Rect2 = source["rect"]
	var mask: Dictionary = source.get("mask", {})
	if mask.is_empty() or not rect.has_point(point): return false
	var uv: Vector2 = (point - rect.position) / rect.size
	if bool(source.get("mask_flip", false)): uv.x = 1.0 - uv.x
	var dimensions: Vector2i = mask["size"]
	var x: int = clampi(int(uv.x * dimensions.x), 0, dimensions.x - 1)
	var y: int = clampi(int(uv.y * dimensions.y), 0, dimensions.y - 1)
	return (mask["bits"] as PackedByteArray)[y * dimensions.x + x] != 0

# The edge is baked in the source sprite's texel grid. Transparent padding
# gives pixels at a trimmed texture boundary the same eight neighbours.
const EDGE_INK_RGB8 := Vector3i(15, 11, 10) # #0F0B0A
const EDGE_TEXELS := Vector2i.ONE

static func occluder_edge_image(image: Image) -> Image:
	var padded: Vector2i = image.get_size() + EDGE_TEXELS * 2
	# The source is solid at byte alpha 128. Empty rows above and below
	# let each word read the three rows of the 8-neighbour dilation.
	var stride: int = ceili(float(padded.x) / 8.0) * 8
	var mask_source := Image.create_empty(stride, padded.y + 2, false, Image.FORMAT_RGBA8)
	mask_source.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), EDGE_TEXELS + Vector2i.DOWN)
	var bitmap := BitMap.new()
	bitmap.create_from_image_alpha(mask_source, 0.5)
	var solid: PackedByteArray = bitmap.convert_to_image().get_data()
	var result := PackedByteArray()
	result.resize(padded.x * padded.y * 4)
	var ink: int = EDGE_INK_RGB8.x | (EDGE_INK_RGB8.y << 8) | (EDGE_INK_RGB8.z << 16) | (255 << 24)
	for y: int in padded.y:
		var row: int = (y + 1) * stride
		for x: int in range(0, padded.x, 8):
			var address: int = row + x
			var body: int = solid.decode_u64(address)
			var column: int = body | solid.decode_u64(address - stride) | solid.decode_u64(address + stride)
			# A neighbour shifts by one byte. Carry the two lanes across
			# the word boundaries, leaving the outside of the image clear.
			var left: int = column << 8
			var right: int = (column >> 8) & 0x00ffffffffffffff
			if x > 0:
				left |= solid[address - stride - 1] | solid[address - 1] | solid[address + stride - 1]
			if x + 8 < padded.x:
				var next: int = address + 8
				right |= (solid[next - stride] | solid[next] | solid[next + stride]) << 56
			var edge: int = (column | left | right) & ~body
			if edge == 0: continue
			var pixel: int = (y * padded.x + x) * 4
			for lane: int in mini(8, padded.x - x):
				if edge & 0xff: result.encode_u32(pixel + lane * 4, ink)
				edge >>= 8
	return Image.create_from_data(padded.x, padded.y, false, Image.FORMAT_RGBA8, result)

static func occluder_edge_rect(rect: Rect2, padded_size: Vector2i) -> Rect2:
	var padding: Vector2 = rect.size / Vector2(padded_size - EDGE_TEXELS * 2)
	return Rect2(rect.position - padding, rect.size + 2.0 * padding)

# Compatibility fallback reads only the source bytes or the retained gear image.
static func cpu_texture_source(texture: Texture2D) -> Image:
	if texture == null: return null
	if texture is AtlasTexture:
		var atlas := texture as AtlasTexture
		return SourceImages.crop_atlas(atlas, cpu_texture_source(atlas.atlas)) if atlas.atlas != null else null
	var tagged: Image = SourceImages.tagged_pixels(texture)
	if tagged != null: return tagged
	var image: Image = SourceImages.decode(SourceImages.path_for(texture), SourceImages.imported_for(texture))
	return image if image != null and image.get_size() == Vector2i(texture.get_size()) else null

# Software counterpart for the compatibility renderer and headless proof.
static func solid_pixels(source: Image, region: Rect2i) -> PackedByteArray:
	var image: Image = source.duplicate()
	if image.is_compressed() and image.decompress() != OK: return PackedByteArray()
	if Rect2i(Vector2i.ZERO, image.get_size()) != region: image = image.get_region(region)
	image.convert(Image.FORMAT_RGBA8)
	var bytes: PackedByteArray = image.get_data()
	var bitmap := PackedByteArray()
	bitmap.resize(region.get_area())
	for i: int in bitmap.size():
		bitmap[i] = int(bytes[i * 4 + 3] > 255.0 * OPAQUE_ALPHA)
	return bitmap

const REFERENCE_WALK_BUDGET := 4096

static func hole_image(bits: PackedByteArray, size: Vector2i) -> Image:
	var holes := PackedByteArray()
	holes.resize(size.x * size.y)
	if holes.size() != bits.size():
		return Image.create_from_data(size.x, size.y, false, Image.FORMAT_L8, holes)
	# Represent each open run by its endpoints, and union the adjacent rows.
	# Root 0 represents every open run that touches the canvas border.
	var roots := PackedInt32Array([0])
	var rows: Array[PackedInt32Array]
	for y: int in size.y:
		var row := PackedInt32Array()
		var offset: int = y * size.x
		var x: int = 0
		while x < size.x:
			if bits[offset + x] != 0:
				x += 1
				continue
			var left: int = x
			while x < size.x and bits[offset + x] == 0: x += 1
			var label: int = roots.size()
			var border: bool = left == 0 or x == size.x or y == 0 or y == size.y - 1
			roots.append(0 if border else label)
			row.append_array(PackedInt32Array([left, x, label]))
		if y > 0:
			var previous: PackedInt32Array = rows[y - 1]
			var a: int = 0
			var b: int = 0
			while a < previous.size() and b < row.size():
				if row[b] < previous[a + 1] and previous[a] < row[b + 1]:
					var first: int = _hole_root(roots, previous[a + 2])
					var second: int = _hole_root(roots, row[b + 2])
					roots[maxi(first, second)] = mini(first, second)
				if previous[a + 1] <= row[b + 1]: a += 3
				else: b += 3
		rows.append(row)
	for label: int in range(1, roots.size()): roots[label] = roots[roots[label]]
	var perimeter := PackedInt32Array()
	perimeter.resize(roots.size())
	for y: int in size.y:
		var row: PackedInt32Array = rows[y]
		var offset: int = y * size.x
		for run: int in range(0, row.size(), 3):
			var label: int = roots[row[run + 2]]
			if label == 0: continue
			# An enclosed run has two horizontal edges. Account for the
			# vertical edges of the same component, including solid islands.
			var edges: int = 2
			for x: int in range(row[run], row[run + 1]):
				var pixel: int = offset + x
				edges += bits[pixel - size.x] + bits[pixel + size.x]
			perimeter[label] += edges
	var max_ray: int = maxi(size.x, size.y) + 1
	for y: int in size.y:
		var row: PackedInt32Array = rows[y]
		var offset: int = y * size.x
		for run: int in range(0, row.size(), 3):
			var label: int = roots[row[run + 2]]
			if label == 0: continue
			var needs_walk: bool = perimeter[label] + max_ray > REFERENCE_WALK_BUDGET
			for x: int in range(row[run], row[run + 1]):
				if not needs_walk or _bounded_hole(bits, size, Vector2i(x, y)):
					holes[offset + x] = 255
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_L8, holes)

# An enclosed component has no straight exit. Reuse the reference's charged
# wall steps only where the component perimeter cannot certify its budget.
static func _bounded_hole(bits: PackedByteArray, size: Vector2i, pixel: Vector2i) -> bool:
	var high: Vector2i = size - pixel - Vector2i.ONE
	var nearest: Vector2i = pixel.min(high)
	var toward := Vector2i(0, -1 if pixel.y <= high.y else 1)
	if nearest.x <= nearest.y: toward = Vector2i(-1 if pixel.x <= high.x else 1, 0)
	var tangent := Vector2i(-toward.y, toward.x)
	var open: Vector2i = pixel
	var wall: Vector2i
	var start: Vector2i
	var exit_at: Vector2i
	var direction: Vector2i
	var turns: int = 0
	var tracing: bool = false
	for step: int in REFERENCE_WALK_BUDGET:
		if not tracing:
			wall = open + toward
			if not _solid_at(bits, size, wall):
				open = wall
				continue
			start = open
			exit_at = open
			direction = tangent
			turns = 0
			tracing = true
			continue
		var next_open: Vector2i = open + direction
		var next_wall: Vector2i = wall + direction
		if _solid_at(bits, size, next_open):
			wall = next_open
			direction = Vector2i(-direction.y, direction.x)
			turns += 1
		elif not _solid_at(bits, size, next_wall):
			open = next_wall
			direction = Vector2i(direction.y, -direction.x)
			turns -= 1
		else:
			open = next_open
			wall = next_wall
		var offset: Vector2i = open - exit_at
		if offset.x * tangent.x + offset.y * tangent.y == 0 and offset.x * toward.x + offset.y * toward.y > 0:
			exit_at = open
		if open == start and direction == tangent:
			if turns > 0: return true
			open = exit_at
			tracing = false
	return false

static func _solid_at(bits: PackedByteArray, size: Vector2i, pixel: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(pixel) and bits[pixel.y * size.x + pixel.x] != 0

static func _hole_root(roots: PackedInt32Array, label: int) -> int:
	while roots[label] != label: label = roots[label]
	return label

# Labels are horizontal transparent runs. Each merge level joins adjacent bands
# of rows; bands in a dispatch are disjoint, so their trees need no atomics.
# Union by rank bounds every root lookup, including for narrow winding paths.
class RimHolePass extends RefCounted:
	const MAX_SIDE := 1024
	const LANES := 128
	const PIXELS_PER_LANE := 8
	const LOCAL_BAND_ROWS := LANES * 2
	const PUSH_CONSTANT_BYTES := 32
	const SHADER := """
#version 450
layout(local_size_x = 128) in;
layout(set = 0, binding = 0) uniform sampler2D silhouette;
layout(set = 0, binding = 1, std430) restrict buffer Runs { uint runs[]; };
layout(set = 0, binding = 2, std430) coherent restrict buffer Trees { uint trees[]; };
layout(set = 0, binding = 3, std430) restrict buffer Starts { uint starts[]; };
layout(r8, set = 0, binding = 4) uniform restrict writeonly image2D holes;
layout(set = 0, binding = 5, std430) restrict buffer Perimeters { uint perimeters[]; };
layout(push_constant, std430) uniform Pass {
	ivec2 origin;
	ivec2 size;
	int band;
	int opaque_alpha_bits;
	int walk_budget;
	layout(offset = 28) int padding;
} job;
const int LANES = 128;
const int PIXELS_PER_LANE = 8;
const uint SOLID = 0xffffffffu;
const uint OUTSIDE = 0x80000000u;
const uint ID_MASK = 0xfffffu;
const uint RANK_MASK = 0x1f00000u;
shared int last_solid[LANES];

void label_row() {
	int y = int(gl_WorkGroupID.x);
	int lane = int(gl_LocalInvocationID.x);
	int start = lane * PIXELS_PER_LANE;
	int prefixes[PIXELS_PER_LANE];
	int last = -1;
	for (int i = 0; i < PIXELS_PER_LANE; ++i) {
		int x = start + i;
		if (x < job.size.x && texelFetch(silhouette, job.origin + ivec2(x, y), 0).a
				> intBitsToFloat(job.opaque_alpha_bits)) last = x;
		prefixes[i] = last;
	}
	last_solid[lane] = last;
	barrier();
	for (int jump = 1; jump < LANES; jump *= 2) {
		int preceding = lane >= jump ? last_solid[lane - jump] : -1;
		barrier();
		last_solid[lane] = max(last_solid[lane], preceding);
		barrier();
	}
	int carry = lane > 0 ? last_solid[lane - 1] : -1;
	int right_run = last_solid[LANES - 1] + 1;
	uint row = uint(y * job.size.x);
	uint starts_here = 0u;
	for (int i = 0; i < PIXELS_PER_LANE; ++i) {
		int x = start + i;
		if (x >= job.size.x) continue;
		int run_start = max(carry, prefixes[i]) + 1;
		uint pixel = row + uint(x);
		uint label = row + uint(run_start);
		runs[pixel] = run_start > x ? SOLID : label;
		if (label != pixel) continue;
		starts_here |= 1u << i;
		bool outside = y == 0 || y == job.size.y - 1 || x == 0 || x == right_run;
		trees[label] = label | (outside ? OUTSIDE : 0u);
		perimeters[label] = 0u;
	}
	int stride = (job.size.x + PIXELS_PER_LANE - 1) / PIXELS_PER_LANE;
	if (lane < stride) starts[y * stride + lane] = starts_here;
}

uint root_entry(uint id) {
	uint entry = trees[id];
	// At most 2^20 labels, so even a maximally deep rank tree fits.
	for (int level = 0; level < 20; ++level) {
		uint parent = entry & ID_MASK;
		if (parent == id) break;
		id = parent;
		entry = trees[id];
	}
	return entry;
}

void join_runs(uint a, uint b) {
	if (a == SOLID || b == SOLID) return;
	uint first = root_entry(a);
	uint second = root_entry(b);
	if (first == second || ((first & second) & OUTSIDE) != 0u) return;
	if ((first & RANK_MASK) < (second & RANK_MASK)) {
		uint swap = first;
		first = second;
		second = swap;
	}
	uint rank = first & RANK_MASK;
	if (rank == (second & RANK_MASK)) rank += 1u << 20;
	uint root = first & ID_MASK;
	trees[root] = root | rank | ((first | second) & OUTSIDE);
	trees[second & ID_MASK] = root;
}

void merge_at(int y) {
	if (y >= job.size.y) return;
	uint upper = uint((y - 1) * job.size.x);
	uint lower = uint(y * job.size.x);
	int stride = (job.size.x + PIXELS_PER_LANE - 1) / PIXELS_PER_LANE;
	// Only the first texel of each overlap can join two runs. Skip
	// whole blocks with no starts before touching the full-size buffers.
	for (int lane = 0; lane < LANES; ++lane) {
		if (lane >= stride) continue;
		uint pending = starts[(y - 1) * stride + lane] | starts[y * stride + lane];
		if (pending == 0u) continue;
		for (int i = 0; i < PIXELS_PER_LANE; ++i) {
			if ((pending & (1u << i)) == 0u) continue;
			uint x = uint(lane * PIXELS_PER_LANE + i);
			join_runs(runs[upper + x], runs[lower + x]);
		}
	}
}

void merge_local_bands() {
	// Consecutive levels within this band have no dependencies on another
	// workgroup. Only seams between bands need separate compute dispatches.
	int base = int(gl_WorkGroupID.x) * (2 * LANES);
	int lane = int(gl_LocalInvocationID.x);
	for (int band = 1; band < 2 * LANES; band *= 2) {
		int seam = (2 * lane + 1) * band;
		if (seam < 2 * LANES) merge_at(base + seam);
		memoryBarrierBuffer();
		barrier();
	}
}

uint rim_component(uint pixel) {
	uint run = runs[pixel];
	if (run == SOLID) return OUTSIDE;
	uint entry = trees[run];
	return (entry & ID_MASK) == run ? entry : root_entry(run);
}

void count_edges(uint pixel) {
	uint width = uint(job.size.x);
	uint run = runs[pixel];
	if (run == SOLID) return;
	// Border texels always belong to the exterior.
	if (pixel < width || pixel >= uint(job.size.x * (job.size.y - 1))
			|| pixel % width == 0u || (pixel + 1u) % width == 0u) return;
	uint edges = uint(runs[pixel - 1u] == SOLID) + uint(runs[pixel + 1u] == SOLID)
		+ uint(runs[pixel - width] == SOLID) + uint(runs[pixel + width] == SOLID);
	if (edges == 0u) return;
	uint entry = rim_component(pixel);
	if ((entry & OUTSIDE) == 0u) atomicAdd(perimeters[entry & ID_MASK], edges);
}

bool solid_at(ivec2 at) {
	return all(greaterThanEqual(at, ivec2(0))) && all(lessThan(at, job.size))
		&& runs[at.y * job.size.x + at.x] == SOLID;
}

bool bounded_hole(ivec2 pixel) {
	ivec2 high = job.size - pixel - ivec2(1);
	ivec2 nearest = min(pixel, high);
	ivec2 toward = nearest.x <= nearest.y
		? ivec2(pixel.x <= high.x ? -1 : 1, 0)
		: ivec2(0, pixel.y <= high.y ? -1 : 1);
	ivec2 tangent = ivec2(-toward.y, toward.x);
	ivec2 open_pixel = pixel;
	ivec2 wall, start, exit_at, direction;
	int turns = 0;
	bool tracing = false;
	// The mask build has a fixed allowance and touches this path only for
	// enclosed components whose perimeter cannot certify the old bound.
	for (int step = 0; step < job.walk_budget; ++step) {
		if (!tracing) {
			wall = open_pixel + toward;
			if (!solid_at(wall)) {
				open_pixel = wall;
				continue;
			}
			start = open_pixel;
			exit_at = open_pixel;
			direction = tangent;
			turns = 0;
			tracing = true;
			continue;
		}
		ivec2 next_open = open_pixel + direction;
		ivec2 next_wall = wall + direction;
		if (solid_at(next_open)) {
			wall = next_open;
			direction = ivec2(-direction.y, direction.x);
			turns++;
		} else if (!solid_at(next_wall)) {
			open_pixel = next_wall;
			direction = ivec2(direction.y, -direction.x);
			turns--;
		} else {
			open_pixel = next_open;
			wall = next_wall;
		}
		ivec2 offset = open_pixel - exit_at;
		if (offset.x * tangent.x + offset.y * tangent.y == 0
				&& offset.x * toward.x + offset.y * toward.y > 0) exit_at = open_pixel;
		if (all(equal(open_pixel, start)) && all(equal(direction, tangent))) {
			if (turns > 0) return true;
			open_pixel = exit_at;
			tracing = false;
		}
	}
	return false;
}

void write_mask(uint pixel) {
	uint entry = rim_component(pixel);
	bool hole = (entry & OUTSIDE) == 0u;
	ivec2 at = ivec2(int(pixel) % job.size.x, int(pixel) / job.size.x);
	if (hole && perimeters[entry & ID_MASK] + uint(max(job.size.x, job.size.y) + 1) > uint(job.walk_budget))
		hole = bounded_hole(at);
	imageStore(holes, at, vec4(hole ? 1.0 : 0.0));
}

void main() {
	if (job.band == 0) label_row();
	else if (job.band == 1) merge_local_bands();
	else if (job.band > 1) merge_at((2 * int(gl_GlobalInvocationID.x) + 1) * job.band);
	else if (gl_GlobalInvocationID.x < uint(job.size.x * job.size.y)) {
		if (job.band == -2) count_edges(gl_GlobalInvocationID.x);
		else write_mask(gl_GlobalInvocationID.x);
	}
}
"""

	# A batch remains owned by the render thread until the callback consumes
	# it. Reuse the job slots and prebound callable across frames.
	class Batch extends RefCounted:
		var owner: WeakRef
		var dispatch: Callable
		var jobs: Array[Dictionary]
		var retired: Array[Texture2DRD]
		var job_count: int = 0
		var retire_count: int = 0

		func _init(pass_owner: RefCounted) -> void:
			owner = weakref(pass_owner)
			dispatch = _submit

		func add_job(job: Dictionary) -> void:
			if job_count == jobs.size(): jobs.append(job)
			else: jobs[job_count] = job
			job_count += 1

		func retire(texture: Texture2DRD) -> void:
			if retire_count == retired.size(): retired.append(texture)
			else: retired[retire_count] = texture
			retire_count += 1

		func _submit() -> void:
			var receiver: RefCounted = owner.get_ref()
			if receiver != null: receiver._render_batch(self)

	var _empty_job: Dictionary = {}
	# A method Callable does not retain its receiver while queued.
	var _owned_batches: Array[Batch]
	var _pool: Array[Batch]
	var _pool_count: int = 0
	var _pool_lock := Mutex.new()
	var _rd: RenderingDevice
	var _shader: RID
	var _pipeline: RID
	var _sampler: RID
	var _scratch: Array[RID]
	var _scratch_texels: int = 0
	var _outputs: Dictionary = {}
	var _prepared: bool = false
	var _failed: bool = false
	var _push := PackedByteArray()

	func _init() -> void:
		_push.resize(PUSH_CONSTANT_BYTES)
		_push.encode_float(20, OPAQUE_ALPHA)
		_push.encode_s32(24, REFERENCE_WALK_BUDGET)

	func acquire_batch() -> Batch:
		_pool_lock.lock()
		var batch: Batch
		if _pool_count > 0:
			_pool_count -= 1
			batch = _pool[_pool_count]
			_pool[_pool_count] = null
		else:
			batch = Batch.new(self)
			_owned_batches.append(batch)
		_pool_lock.unlock()
		return batch

	func _retire_output(texture: Texture2DRD) -> void:
		var id: int = texture.get_instance_id()
		if not _outputs.has(id): return
		# RenderingDevice retains the physical resource through GPU
		# completion. No later command can use this logical output.
		_rd.free_rid(_outputs[id]["rid"])
		_outputs.erase(id)

	func _recycle(batch: Batch) -> void:
		for index: int in batch.job_count: batch.jobs[index] = _empty_job
		batch.job_count = 0
		_pool_lock.lock()
		if _pool_count == _pool.size(): _pool.append(batch)
		else: _pool[_pool_count] = batch
		_pool_count += 1
		_pool_lock.unlock()

	# The render-server queue orders source draws, mask writes and retirement.
	func _render_batch(batch: Batch) -> void:
		if batch.job_count > 0:
			prepare()
			if not _failed:
				var largest: int = _scratch_texels
				for index: int in batch.job_count:
					var region: Rect2i = batch.jobs[index]["region"]
					largest = maxi(largest, region.get_area())
				_ensure_scratch(largest)
				for index: int in batch.job_count:
					var job: Dictionary = batch.jobs[index]
					if _build(job): job["completed_revision"] = job.get("queued_revision", -1)
					job["queued_revision"] = -1
		for index: int in batch.retire_count:
			_retire_output(batch.retired[index])
			batch.retired[index] = null
		batch.retire_count = 0
		_recycle(batch)

	# Called on the render thread. The safe thread model completes this call
	# before the cache selects its backend for the first job.
	func prepare() -> void:
		if _prepared: return
		_failed = not _prepare()
		_prepared = true

	func _prepare() -> bool:
		_rd = RenderingServer.get_rendering_device()
		if _rd == null: return false
		var source := RDShaderSource.new()
		source.source_compute = SHADER
		var spirv: RDShaderSPIRV = _rd.shader_compile_spirv_from_source(source)
		if not spirv.compile_error_compute.is_empty():
			push_error("Board rim hole compute shader: " + spirv.compile_error_compute)
			return false
		_shader = _rd.shader_create_from_spirv(spirv)
		if not _shader.is_valid(): return false
		_pipeline = _rd.compute_pipeline_create(_shader)
		if not _pipeline.is_valid(): return false
		_sampler = _rd.sampler_create(RDSamplerState.new())
		return _sampler.is_valid()

	func _build(job: Dictionary) -> bool:
		var view: WeakRef = job["view"]
		if view != null and view.get_ref() == null: return false
		var input: RID = _source_rd_texture(job["source"])
		return input.is_valid() and _build_from_texture(job, input)

	func _source_rd_texture(source: RID) -> RID:
		return RenderingServer.texture_get_rd_texture(source)

	func _ensure_scratch(largest: int) -> void:
		if _scratch_texels >= largest: return
		for buffer: RID in _scratch: _rd.free_rid(buffer)
		_scratch.clear()
		for index: int in 2: _scratch.append(_rd.storage_buffer_create(largest * 4))
		var max_starts: int = ceili(float(largest) / PIXELS_PER_LANE) + MAX_SIDE
		_scratch.append(_rd.storage_buffer_create(max_starts * 4))
		_scratch.append(_rd.storage_buffer_create(largest * 4))
		_scratch_texels = largest

	func prepare_job(job: Dictionary) -> void:
		if _rd == null or _failed:
			job["prepared"] = true
			return
		var view: WeakRef = job["view"]
		if view == null or view.get_ref() == null: return
		var input: RID = _source_rd_texture(job["source"])
		if not input.is_valid(): return
		var region: Rect2i = job["region"]
		_ensure_scratch(region.get_area())
		if _job_bindings(job, input).is_valid():
			(job["mask"] as Texture2DRD).get_rid()
			job["prepared"] = true

	func _build_from_texture(job: Dictionary, input: RID) -> bool:
		var bindings: RID = _job_bindings(job, input)
		return bindings.is_valid() and _dispatch(bindings, job["region"])

	func _job_bindings(job: Dictionary, input: RID) -> RID:
		var texture: Texture2DRD = job["mask"]
		var id: int = texture.get_instance_id()
		var region: Rect2i = job["region"]
		var saved: Dictionary = _outputs.get(id, _empty_job)
		if saved.is_empty():
			var format := RDTextureFormat.new()
			format.width = region.size.x
			format.height = region.size.y
			format.format = RenderingDevice.DATA_FORMAT_R8_UNORM
			format.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
			var output: RID = _rd.texture_create(format, RDTextureView.new())
			if not output.is_valid(): return RID()
			texture.texture_rd_rid = output
			saved = {"rid": output, "texture": texture, "input": RID(), "bindings": RID()}
			_outputs[id] = saved
		var bindings: RID = saved["bindings"]
		if input != saved["input"] or not _rd.uniform_set_is_valid(bindings):
			var uniforms: Array[RDUniform]
			uniforms.append(_uniform(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 0, [_sampler, input]))
			uniforms.append(_uniform(RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER, 1, [_scratch[0]]))
			uniforms.append(_uniform(RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER, 2, [_scratch[1]]))
			uniforms.append(_uniform(RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER, 3, [_scratch[2]]))
			uniforms.append(_uniform(RenderingDevice.UNIFORM_TYPE_IMAGE, 4, [saved["rid"]]))
			uniforms.append(_uniform(RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER, 5, [_scratch[3]]))
			bindings = UniformSetCacheRD.get_cache(_shader, 0, uniforms)
			saved["input"] = input
			saved["bindings"] = bindings
		return bindings if _rd.uniform_set_is_valid(bindings) else RID()

	func _dispatch(bindings: RID, region: Rect2i) -> bool:
		var work: int = _rd.compute_list_begin()
		if work == RenderingDevice.INVALID_ID: return false
		_rd.compute_list_bind_compute_pipeline(work, _pipeline)
		_rd.compute_list_bind_uniform_set(work, bindings, 0)
		_push.encode_s32(0, region.position.x)
		_push.encode_s32(4, region.position.y)
		_push.encode_s32(8, region.size.x)
		_push.encode_s32(12, region.size.y)
		_submit(work, 0, region.size.y)
		_rd.compute_list_add_barrier(work)
		_submit(work, 1, ceili(float(region.size.y) / LOCAL_BAND_ROWS))
		var band: int = LOCAL_BAND_ROWS
		while band < region.size.y:
			_rd.compute_list_add_barrier(work)
			_submit(work, band, ceili(float(region.size.y) / (2 * band * LANES)))
			band *= 2
		var groups: int = ceili(float(region.get_area()) / LANES)
		_rd.compute_list_add_barrier(work)
		_submit(work, -2, groups)
		_rd.compute_list_add_barrier(work)
		_submit(work, -1, groups)
		_rd.compute_list_end()
		return true

	func _submit(work: int, stage: int, groups: int) -> void:
		# The shader declares eight 32-bit scalars in two 16-byte blocks.
		if _push.size() != PUSH_CONSTANT_BYTES or _push.size() % 16 != 0:
			push_error("Board rim hole compute push constants do not match the shader layout")
			return
		_push.encode_s32(16, stage)
		_rd.compute_list_set_push_constant(work, _push, PUSH_CONSTANT_BYTES)
		_rd.compute_list_dispatch(work, groups, 1, 1)

	static func _uniform(type: int, binding: int, ids: Array) -> RDUniform:
		var uniform := RDUniform.new()
		uniform.uniform_type = type
		uniform.binding = binding
		for id: RID in ids: uniform.add_id(id)
		return uniform

	func release() -> void:
		# Queued batches have already written or retired their outputs.
		if _rd == null: return
		for output: Dictionary in _outputs.values(): _rd.free_rid(output["rid"])
		for buffer: RID in _scratch: _rd.free_rid(buffer)
		if _shader.is_valid(): _rd.free_rid(_shader)
		if _sampler.is_valid(): _rd.free_rid(_sampler)
		_outputs.clear()
		_scratch.clear()
