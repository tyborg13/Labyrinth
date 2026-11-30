extends SceneTree

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Gallery = preload("res://tools/fel36/board_case.gd")
const Outline = preload("res://scripts/board_occlusion_silhouettes.gdshader")

class RigOwner extends Node:
	var viewport: SubViewport
	var rigs: Dictionary
	var facing: String = "front"
	var mirrored: bool = false
	var reduced_motion: bool = false

class FixtureMasks extends Sources.HoleMasks:
	var image: Image
	var mesh: Polygon2D

	func expected(view: SubViewport, rig: Node2D) -> Image:
		var raster := Alpha.ActionRaster.new()
		raster.single_quad = true
		raster.source_pixels = func(_texture: Texture2D) -> Image: return image
		# Analytically apply the fixture shader's one alpha multiplication.
		# The dummy renderer has no shader output to read.
		var original: Color = mesh.self_modulate
		if mesh.material is ShaderMaterial:
			var opacity: float = mesh.material.get_shader_parameter("opacity")
			mesh.self_modulate.a *= opacity
		var bits: PackedByteArray = raster.capture(view, rig, 1.0)
		mesh.self_modulate = original
		return Alpha.hole_image(bits, view.size)

	func _software_mask(_source: Sources.HoleMasks.Region, view: SubViewport, renderer: Variant) -> Texture2D:
		return ImageTexture.create_from_image(expected(view, renderer.rigs["front"]))

class OrderedPass extends Alpha.RimHolePass:
	var events: PackedStringArray

	func _prepare() -> bool:
		return true

	func _build(_job: Dictionary) -> bool:
		events.append("build")
		return true

	func _retire_output(_texture: Texture2DRD) -> void:
		events.append("retire")

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var compatibility: bool = _compat()
	var stamps: bool = await _stamps()
	var queued: bool = _queued_job()
	var bound: bool = await _bound_rim()
	quit(0 if compatibility and stamps and queued and bound else 1)

static func _ring() -> Image:
	var image := Image.create_empty(9, 9, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(1, 2, 7, 6), Color.WHITE)
	image.fill_rect(Rect2i(2, 3, 5, 4), Color.TRANSPARENT)
	image.set_pixel(2, 2, Color(1.0, 1.0, 1.0, 0.4))
	return image

static func _mesh(texture: Texture2D) -> Polygon2D:
	var mesh := Polygon2D.new()
	mesh.texture = texture
	mesh.polygon = PackedVector2Array([Vector2.ZERO, Vector2(9, 0), Vector2(9, 9), Vector2(0, 9)])
	mesh.uv = mesh.polygon
	var triangles: Array[PackedInt32Array]
	triangles.append(PackedInt32Array([0, 1, 2]))
	triangles.append(PackedInt32Array([0, 2, 3]))
	mesh.polygons = triangles
	return mesh

func _compat() -> bool:
	var view := SubViewport.new()
	view.size = Vector2i(9, 9)
	root.add_child(view)
	var rig := Node2D.new()
	view.add_child(rig)
	var image: Image = _ring()
	var texture := ImageTexture.create_from_image(image)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	var mesh: Polygon2D = _mesh(texture)
	var raster := Alpha.ActionRaster.new()
	raster.single_quad = true
	raster.source_pixels = func(_texture: Texture2D) -> Image: return image
	rig.add_child(sprite)
	var sprite_gap: bool = _gap_open(raster, view, rig)
	sprite.hide()
	rig.add_child(mesh)
	var mesh_gap: bool = _gap_open(raster, view, rig)
	print("FEL37 COMPAT_RASTER sprite_gap_open=%s mesh_gap_open=%s %s" %
		[sprite_gap, mesh_gap, "PASS" if sprite_gap and mesh_gap else "FAIL"])

	var mismatches: int = 0
	var items: Array[Node2D]
	items.append(sprite)
	items.append(mesh)
	for item: Node2D in items:
		sprite.visible = item == sprite
		mesh.visible = item == mesh
		item.position.x = 0.4
		for rising: bool in [true, false]:
			image.set_pixel(1, 2, Color.WHITE if rising else Color.TRANSPARENT)
			image.set_pixel(2, 2, Color(1.0, 1.0, 1.0, 0.2 if rising else 0.65))
			# Each fixture is sampled through all three filter sources.
			view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
			rig.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
			item.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
			mismatches += int(_sample(raster, view, rig) != rising)
			rig.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			mismatches += int(_sample(raster, view, rig) == rising)
			item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			mismatches += int(_sample(raster, view, rig) != rising)
	print("FEL37 COMPAT_FILTER fractional mismatches=%d %s" %
		[mismatches, "PASS" if mismatches == 0 else "FAIL"])
	view.free()
	return sprite_gap and mesh_gap and mismatches == 0

static func _sample(raster: Alpha.ActionRaster, view: SubViewport, rig: Node2D) -> bool:
	var bits: PackedByteArray = raster.capture(view, rig, 1.0)
	return bits[2 * view.size.x + 2] != 0

static func _gap_open(raster: Alpha.ActionRaster, view: SubViewport, rig: Node2D) -> bool:
	var bits: PackedByteArray = raster.capture(view, rig, 1.0)
	return bits[2 * view.size.x + 2] == 0 and Alpha.hole_image(bits, view.size).get_pixel(3, 4).r == 0.0

func _stamps() -> bool:
	var owner := RigOwner.new()
	root.add_child(owner)
	var view := SubViewport.new()
	view.size = Vector2i(16, 16)
	owner.add_child(view)
	owner.viewport = view
	var rig := Node2D.new()
	view.add_child(rig)
	owner.rigs = {"front": rig}
	var skeleton := Skeleton2D.new()
	skeleton.name = "Skeleton"
	rig.add_child(skeleton)
	var bone := Bone2D.new()
	bone.name = "Bone"
	bone.position = Vector2.RIGHT
	bone.rest = bone.transform
	bone.set_autocalculate_length_and_angle(false)
	skeleton.add_child(bone)
	bone.hide()
	var image := Image.create_empty(9, 9, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(1, 1, 7, 7), Color.WHITE)
	image.fill_rect(Rect2i(3, 3, 3, 3), Color.TRANSPARENT)
	var mesh: Polygon2D = _mesh(ImageTexture.create_from_image(image))
	rig.add_child(mesh)
	mesh.skeleton = mesh.get_path_to(skeleton)
	mesh.add_bone(NodePath("Bone"), PackedFloat32Array([1.0, 1.0, 1.0, 1.0]))
	var masks := FixtureMasks.new()
	masks.software_proof = true
	masks.image = image
	masks.mesh = mesh
	root.add_child(masks)
	var rim := Sprite2D.new()
	var ink := ShaderMaterial.new()
	ink.shader = Outline
	ink.set_shader_parameter("rim_color", Color.WHITE)
	rim.material = ink
	root.add_child(rim)
	masks.bind(rim, {"texture": view.get_texture(), "renderer": owner})
	await process_frame
	await process_frame
	masks.sample()
	var since: int = masks.builds
	var stale: int = 0
	for position: Vector2 in [Vector2(4, 0), Vector2.RIGHT]:
		bone.position = position
		stale += _changed_mask(masks, view, rig, ink)
	var bone_changes: int = masks.builds - since
	var bone_ok: bool = stale == 0 and bone_changes == 2
	print("FEL37 STAMP hidden_bone rebuilds=%d stale=%d %s" % [bone_changes, stale, "PASS" if bone_ok else "FAIL"])

	var shader := Shader.new()
	shader.code = "shader_type canvas_item; uniform float opacity = 1.0; void fragment() { COLOR.a *= opacity; }"
	var part_ink := ShaderMaterial.new()
	part_ink.shader = shader
	part_ink.set_shader_parameter("opacity", 1.0)
	mesh.material = part_ink
	masks.sample()
	since = masks.builds
	stale = 0
	for alpha: float in [0.25, 1.0]:
		part_ink.set_shader_parameter("opacity", alpha)
		stale += _changed_mask(masks, view, rig, ink)
	var shade_changes: int = masks.builds - since
	var shade_ok: bool = stale == 0 and shade_changes == 2
	print("FEL37 STAMP shader_param rebuilds=%d stale=%d %s" % [shade_changes, stale, "PASS" if shade_ok else "FAIL"])
	rim.free()
	masks.free()
	owner.free()
	return bone_ok and shade_ok

static func _changed_mask(masks: FixtureMasks, view: SubViewport, rig: Node2D, ink: ShaderMaterial) -> int:
	var prior: Texture2D = ink.get_shader_parameter("body_holes")
	var old: PackedByteArray = prior.get_image().get_data()
	var since: int = masks.builds
	masks.sample()
	var fresh: PackedByteArray = masks.expected(view, rig).get_data()
	var actual: Texture2D = ink.get_shader_parameter("body_holes")
	var stale: int = int(masks.builds != since + 1 or actual == null or fresh == old)
	if actual != null: stale += int(actual.get_image().get_data() != fresh)
	masks.sample()
	return stale + int(masks.builds != since + 1)

func _queued_job() -> bool:
	var effect := OrderedPass.new()
	var mask := Texture2DRD.new()
	var earlier: Alpha.RimHolePass.Batch = effect.acquire_batch()
	var region := Rect2i(0, 0, 9, 9)
	effect._scratch_texels = region.get_area()
	earlier.add_job({"mask": mask, "region": region})
	var later: Alpha.RimHolePass.Batch = effect.acquire_batch()
	later.retire(mask)
	var stale: int = int(later.retire_count != 1 or earlier.job_count != 1 or not effect.events.is_empty())
	RenderingServer.call_on_render_thread(earlier.dispatch)
	RenderingServer.call_on_render_thread(later.dispatch)
	stale += int(effect.events != PackedStringArray(["build", "retire"]))
	stale += int(earlier.job_count != 0 or later.retire_count != 0)
	print("FEL37 RETIRE queued_job stale_free=%d %s" % [stale, "PASS" if stale == 0 else "FAIL"])
	return stale == 0

func _bound_rim() -> bool:
	root.size = Gallery.SIZE
	root.content_scale_size = Gallery.SIZE
	var board: Control = Board.new()
	root.add_child(board)
	board.size = Gallery.SIZE
	var hero: Dictionary = Gallery.submit(board, "player", "front")
	await process_frame
	await process_frame
	var overlay: Node = board.get_node("OcclusionSilhouettes")
	var masks: Node = overlay.hole_masks
	masks.software_proof = true
	var renderer: Node = board.unit_cutout_renderer(hero)
	renderer.set_process(false)
	var rim: Sprite2D = overlay.team.entries[hero["key"]]["sprite"]
	var ink: ShaderMaterial = rim.material
	masks.sample()
	var hole: Texture2D = ink.get_shader_parameter("body_holes")
	var stale: int = int(hole == null or not ink.get_shader_parameter("body_rim"))
	renderer.viewport.free()
	masks.sample()
	stale += int(ink.get_shader_parameter("body_holes") != null or ink.get_shader_parameter("body_rim"))
	stale += int(masks._bound_masks.has(hole))
	stale += int(masks._masks.values().any(func(entry: RefCounted) -> bool: return entry.texture == hole))
	print("FEL37 RETIRE bound_rim stale_free=%d %s" % [stale, "PASS" if stale == 0 else "FAIL"])
	board.free()
	return stale == 0
