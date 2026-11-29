extends Node
## A single static front part presented through the production FX layer.
const Layer = preload("res://scripts/dragon_body_fx/layer.gd")
const ApprovedFx = preload("res://tools/dfx02/approved_fx.gd")
const Surface = preload("res://scripts/dragon_body_fx/surface.gd")
const Pools = preload("res://scripts/dragon_body_fx/pools.gd")
const PADDING_ART_PIXELS: int = 64
const FRONT: String = "front"
# The approved Vaeloryx front has its head left of the body. This pivot only
# supplies the sign for streak births; the painting is attached to the root.
const FRONT_HEAD_SIDE := Vector2.LEFT

class StaticRig extends Node2D:
	var layout: Dictionary
	var bones: Dictionary
	var _source_data: RefCounted

class ArtSurface extends Surface:
	var pixels_per_texel: Vector2

	func pose() -> Dictionary:
		var transform: Transform2D = paint.global_transform
		return {"sprite": transform.scaled_local(pixels_per_texel)}

var rigs: Dictionary
var fx: Layer
var step: Vector2
var _viewport: SubViewport
var _padding: int

func setup(dragon: String, path: String, spec: Dictionary, cell: int, scale: int) -> bool:
	var image: Image = Image.load_from_file(path)
	if image == null or image.get_size() != Vector2i.ONE * cell: return false
	_padding = PADDING_ART_PIXELS * scale
	step = Vector2.ONE * scale
	_viewport = SubViewport.new()
	_viewport.size = Vector2i.ONE * (cell + 2 * _padding)
	_viewport.world_2d = World2D.new()
	_viewport.transparent_bg = true
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_viewport)

	var rig := StaticRig.new()
	var skeleton := Skeleton2D.new()
	var root_bone := Bone2D.new()
	var head := Bone2D.new()
	root_bone.name = "Root"
	root_bone.rest = Transform2D.IDENTITY
	head.name = "Head"
	head.position = FRONT_HEAD_SIDE
	head.rest = head.transform
	head.set_autocalculate_length_and_angle(false)
	root_bone.add_child(head)
	skeleton.add_child(root_bone)
	rig.add_child(skeleton)
	rig.bones = {"root": root_bone, "head": head}
	rig.layout = {"parts": [{"name": "Painting", "bone": "root", "offset": [0, 0]}]}
	var paint := Sprite2D.new()
	paint.name = "Painting"
	paint.centered = false
	paint.position = Vector2.ONE * _padding
	paint.texture = ImageTexture.create_from_image(image)
	paint.texture.set_meta("asset_source_path", path.get_basename() + "-art.png")
	paint.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root_bone.add_child(paint)
	_viewport.add_child(rig)
	rigs[FRONT] = rig

	var entry: Dictionary = ApprovedFx.definition(dragon).duplicate(true)
	var override: Variant = spec["key_override"]
	if override != null:
		for field: String in ["hue", "sat_min", "val_min"]:
			entry["glow"][field] = override[field]
	fx = Layer.new()
	_viewport.add_child(fx)
	fx.setup(self, "showcase/" + dragon, entry)
	return true

func bind(at: Vector2i, seed_value: int) -> bool:
	var surfaces: Array[Surface] = fx.frames[FRONT]["surfaces"]
	if surfaces.size() != 1: return false
	var source: Surface = surfaces[0]
	if Vector2(source.part.size) * step != source.paint.texture.get_size(): return false
	var surface := ArtSurface.new()
	surface.part = source.part
	surface.paint = source.paint
	surface.material = source.material
	surface.pixels_per_texel = step
	surfaces[0] = surface
	var pools: Array[Pools] = fx.frames[FRONT]["pools"]
	for pool: Pools in pools:
		for choices: Array in [pool.key, pool.edge, pool.lower_edge, pool.inside]:
			for choice: Pools.Pool in choices: choice.surface = surface
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.position = Vector2(at) - Vector2.ONE * _padding
	sprite.texture = fx._display.get_texture()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ink := CanvasItemMaterial.new()
	ink.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	sprite.material = ink
	add_child(sprite)
	fx.rng.seed = seed_value
	fx.set_state(false, true)
	return true

func advance(delta: float) -> void:
	fx.advance(delta, FRONT, Transform2D.IDENTITY, step)
