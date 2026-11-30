extends "res://tools/fel36/pose_dump.gd"

const Gear = preload("res://scripts/protagonist_cutout/gear_visuals.gd")
const HeroRenderer = preload("res://scripts/protagonist_cutout/renderer.gd")
const SourceImages = Alpha.SourceImages

var _seen: Dictionary
var _tested: int
var _matched: int
var _alpha_differences: int
var _rgb_differences: int
var _fallbacks: Dictionary

func _run() -> void:
	root.size = Case.SIZE
	root.content_scale_size = Case.SIZE
	_board = Board.new()
	root.add_child(_board)
	_board.size = Case.SIZE
	var requested: PackedStringArray = OS.get_cmdline_user_args()
	var types: Array = Case.Data.enemies().keys() if requested.is_empty() else Array(requested)
	if requested.is_empty(): types.append("player")
	types.sort()
	for type: String in types:
		for facing: String in ["front", "rear"]:
			var unit: Dictionary = Case.submit(_board, type, facing)
			if unit.is_empty(): continue
			var renderer: Node = _board.unit_cutout_renderer(unit)
			var draw: Dictionary = Source.drawing(_board, {"data": unit, "kind": "unit", "tile": unit["pos"]})
			if not draw.is_empty() and not draw["texture"] is ViewportTexture: _check(draw["texture"], type + "/board")
			if renderer == null: continue
			_visit(renderer.viewport, type)
			var rest: Dictionary = Source._unit_mask(_board, unit)
			_check(rest.get("mask_texture"), type + "/" + facing + "/rest")
			_declarations(renderer, type)
			_dump_clips(type, facing, renderer, "/private/tmp/labyrinth_codex/fel43v2r3-proof/identity-no-captures", PackedStringArray())
			if _failed: return
		print("FEL43 IDENTITY_ACTOR mode=%s actor=%s" % [Assets.CelLook.mode, type])
		await process_frame
	if "player" in types: _gear()
	for label: String in _fallbacks:
		print("FEL43 CPU_FALLBACK mode=%s source=%s reason=%s" % [Assets.CelLook.mode, label, _fallbacks[label]])
	print("FEL43 CPU_IDENTITY mode=%s tested=%d exact=%d alpha_diff=%d rgb_diff=%d fallback=%d" %
		[Assets.CelLook.mode, _tested, _matched, _alpha_differences, _rgb_differences, _fallbacks.size()])
	_board.free()
	quit(int(_tested == 0 or _matched != _tested))

func _gear() -> void:
	Case.submit(_board, "player", "front")
	var actor: HeroRenderer = _board.unit_cutout_renderer({"type": "player"})
	var registry: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Gear.PATH))
	for gear: String in registry["items"]:
		var slot: String = registry["items"][gear]["slot"]
		actor.set_gear({slot: gear})
		_visit(actor.viewport, "player/" + gear)
		_check(actor.rest_texture(), "player/" + gear + "/rest")

func _declarations(renderer: Node, type: String) -> void:
	for rig: Node in renderer.rigs.values():
		for path: String in rig.layout.get("glow_textures", {}).values():
			_check(Assets.load_texture_source_first(rig._resolve(path)), type + "/declared")

func _write_frame(path: String, _texture: Texture2D, renderer: Node) -> bool:
	_visit(renderer.rigs[renderer.facing], path.get_base_dir().trim_prefix("/private/tmp/labyrinth_codex/fel43v2r3-proof/identity-no-captures/"))
	return true

func _visit(node: Node, label: String) -> void:
	if node is Sprite2D or node is Polygon2D: _check(node.texture, label + "/" + str(node.name))
	for child: Node in node.get_children(): _visit(child, label)

func _check(texture: Texture2D, label: String) -> void:
	if texture == null or texture is ViewportTexture: return
	var id: int = texture.get_instance_id()
	if _seen.has(id): return
	_seen[id] = true
	var path: String = SourceImages.path_for(texture)
	var cpu: Image = Alpha.cpu_texture_source(texture)
	var gpu: Image = texture.get_image()
	_tested += 1
	var name: String = path if not path.is_empty() else label
	if cpu == null or gpu == null:
		_fallbacks[name] = "missing_cpu" if cpu == null else "missing_dummy_image"
		return
	if cpu == gpu or (cpu.get_format() == gpu.get_format() and cpu.get_size() == gpu.get_size() and cpu.get_data() == gpu.get_data()):
		_matched += 1
		return
	if cpu.get_size() != gpu.get_size():
		_fallbacks[name] = "size"
		_alpha_differences += 1
		return
	var left: Image = cpu.duplicate()
	var right: Image = gpu.duplicate()
	if left.is_compressed(): left.decompress()
	if right.is_compressed(): right.decompress()
	left.convert(Image.FORMAT_RGBA8)
	right.convert(Image.FORMAT_RGBA8)
	var a: PackedByteArray = left.get_data()
	var b: PackedByteArray = right.get_data()
	var alpha_diff: int
	var rgb_diff: int
	for i: int in a.size():
		if a[i] == b[i]: continue
		if i % 4 == 3: alpha_diff += 1
		else: rgb_diff += 1
	_alpha_differences += int(alpha_diff > 0)
	_rgb_differences += int(rgb_diff > 0)
	if alpha_diff + rgb_diff == 0:
		_matched += 1
	else:
		_fallbacks[name] = "alpha=%d rgb=%d" % [alpha_diff, rgb_diff]
