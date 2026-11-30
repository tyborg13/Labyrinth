extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Case = preload("res://tools/fel36/board_case.gd")
const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Encounter = preload("res://tools/fel37/encounter.gd")
const PoseDump = preload("res://tools/fel36/pose_dump.gd")

var _out: String
var _seen: Dictionary = {}
var _failed: bool = false

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() not in [1, 4]:
		quit(1)
		return
	_out = args[0]
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	if args.size() == 1: _run.call_deferred()
	else: _dragon.call_deferred(args[1], args[2], int(args[3]))

func _run() -> void:
	if DirAccess.make_dir_recursive_absolute(_out) != OK:
		quit(1)
		return
	var board: Control = Board.new()
	root.add_child(board)
	var types: Array = Case.Data.enemies().keys()
	types.append("player")
	types.sort()
	for type: String in types: board._ensure_unit_assets_for_type(type)
	for field: String in ["_unit_textures", "_unit_rear_textures"]:
		for texture: Texture2D in (board.get(field) as Dictionary).values(): _record(texture)
	for field: String in ["_idle_frames_by_type", "_death_frames_by_type"]:
		for frames: Array in (board.get(field) as Dictionary).values():
			for texture: Texture2D in frames: _record(texture)
	var manifest := FileAccess.open(_out.path_join("regions.json"), FileAccess.WRITE)
	if manifest == null:
		quit(1)
		return
	manifest.store_string(JSON.stringify(_seen, "\t"))
	manifest.close()
	print("FEL37 BUDGET_SOURCE runtime_regions=%d" % _seen.size())
	quit(1 if _failed or _seen.is_empty() else 0)

func _record(texture: Texture2D) -> void:
	if texture == null: return
	var source: Texture2D = texture
	var rect := Rect2i(Vector2i.ZERO, Vector2i(texture.get_size()))
	if texture is AtlasTexture:
		source = texture.atlas
		rect = Rect2i(texture.region)
	var identity: String = str(source.get_meta("asset_source_path", source.resource_path)) + " " + str(rect)
	if _seen.has(identity): return
	var image: Image = Alpha.cpu_texture_source(source)
	if image == null or not Rect2i(Vector2i.ZERO, image.get_size()).encloses(rect):
		push_error("FEL37 unavailable rim texture region " + identity)
		_failed = true
		return
	var bits: PackedByteArray = Alpha.solid_pixels(image, rect)
	for index: int in bits.size(): bits[index] *= 255
	var label: String = "%05d" % _seen.size()
	var raster: Image = Image.create_from_data(rect.size.x, rect.size.y, false, Image.FORMAT_L8, bits)
	if raster.save_png(_out.path_join(label + ".png")) != OK:
		_failed = true
		return
	_seen[identity] = label

func _dragon(fixture: String, boss_id: String, depth: int) -> void:
	root.size = Case.SIZE
	root.content_scale_size = Case.SIZE
	var scene: Control = Encounter.load_encounter(root, fixture, true, true, boss_id, depth)
	if scene != null and DirAccess.make_dir_recursive_absolute(_out) == OK:
		var board: Control = scene.get("board_view")
		for index: int in Encounter.SETTLE_LIMIT:
			await process_frame
			RenderingServer.frame_pre_draw.emit()
			RenderingServer.frame_post_draw.emit()
			if not Encounter.ready(scene, board, boss_id): continue
			var actor: Dictionary = Encounter._dragon(board, boss_id)
			var renderer: Node = board.unit_cutout_renderer(actor)
			var raster := PoseDump.FullRaster.new()
			for facing: String in ["front", "rear"]:
				renderer.facing = facing
				renderer.mirrored = false
				renderer._apply_pose()
				var image: Image = raster.paint(renderer.viewport, renderer.rigs[facing])
				var name: String = "%s-depth%d-%s.png" % [boss_id, depth, facing]
				if image.save_png(_out.path_join(name)) != OK:
					quit(1)
					return
			print("FEL37 BUDGET_SOURCE boss=%s depth=%d views=2" % [boss_id, depth])
			quit()
			return
	push_error("FEL37 missing verified boss viewport " + boss_id)
	quit(1)
