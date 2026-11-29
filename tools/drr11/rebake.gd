extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Cache = preload("res://scripts/unit_shadow_cache_resource.gd")
const CachePath := "res://assets/generated/unit_shadow_cache.res"
const ShadowKey := "res://assets/units/iskaldra_cutout/front/rest.png"
const RestRegion := Rect2i(128, 128, 255, 255)
const Output := "user://probes/drr11_rest"

class CandidateRig extends "res://scripts/iskaldra_cutout/rig.gd":
	var candidate_path: String

	func _layout_path(which: String) -> String:
		return candidate_path.path_join(which + ".json")

	func _resolve(path: String) -> String:
		return candidate_path.path_join(path)


func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 3:
		_fail("supply the candidate tree, facing and check/shadow/native mode")
		return
	var candidate: String = args[0]
	var view: String = args[1]
	var unit: String = candidate.path_join("assets/units/iskaldra_cutout")
	var mode: String = args[2]
	if mode == "shadow":
		_shadow(candidate, unit)
		return
	if mode == "native" and DisplayServer.get_name() == "headless":
		_fail("native rest rebake requires the renderer")
		return
	var surface := SubViewport.new()
	surface.size = Vector2i(512, 512)
	surface.transparent_bg = true
	surface.disable_3d = true
	surface.world_2d = World2D.new()
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS if mode == "native" else SubViewport.UPDATE_DISABLED
	root.add_child(surface)
	var rig := CandidateRig.new()
	rig.candidate_path = unit
	rig.facing = view
	rig.position = Vector2(RestRegion.position)
	surface.add_child(rig)
	if not rig.load_rig():
		_fail("cannot load " + view + " candidate: " + str(rig.load_errors))
		return
	rig.apply_pose("rest", 0.0)
	if mode == "native":
		await process_frame
		await RenderingServer.frame_post_draw
		var image: Image = surface.get_texture().get_image()
		if image == null or not RestRegion.encloses(image.get_used_rect()):
			_fail("candidate rest is empty or escapes the logical 255x255 canvas")
			return
		var rest: Image = image.get_region(RestRegion)
		var path: String = "spec/assets/board_pixel_density/sources/assets/units/iskaldra_cutout"
		var source: Image = Image.load_from_file(candidate.path_join(path).path_join(view).path_join("rest.png"))
		if not _same_alpha(rest, source):
			_fail("native rest alpha disagrees with registered ownership")
			return
		DirAccess.make_dir_recursive_absolute(Output)
		if rest.save_png(Output.path_join(view + "_native_rest.png")) != OK:
			_fail("could not save rebaked rest")
			return
	print("DRR11 REST %s %s PASS" % [view, mode])
	quit()


func _same_alpha(a: Image, b: Image) -> bool:
	if b == null or a.get_size() != b.get_size():
		return false
	a.convert(Image.FORMAT_RGBA8)
	b.convert(Image.FORMAT_RGBA8)
	var first: PackedByteArray = a.get_data()
	var second: PackedByteArray = b.get_data()
	for i: int in range(3, first.size(), 4):
		if first[i] != second[i]:
			return false
	return true


func _shadow(candidate: String, unit: String) -> void:
	var cache: Cache = load(CachePath) as Cache
	var rest_path: String = unit.path_join("front/rest.png")
	var image: Image = Image.load_from_file(rest_path)
	if cache == null or image == null or not cache.entries.has(ShadowKey):
		_fail("missing Iskaldra shadow entry or front rest")
		return
	var board := Board.new()
	var entry: Dictionary = board.call("_compute_unit_shadow_data_for_image", image)
	board.free()
	if entry.is_empty():
		_fail("shadow extractor returned an empty entry")
		return
	var fingerprint: String = FileAccess.get_sha256(rest_path)
	var update: bool = entry != cache.entries[ShadowKey] or fingerprint != cache.source_sha256.get(ShadowKey, "")
	if update:
		cache.entries[ShadowKey] = entry
		cache.source_sha256[ShadowKey] = fingerprint
		var path: String = candidate.path_join(CachePath.trim_prefix("res://"))
		if ResourceSaver.save(cache, path, ResourceSaver.FLAG_COMPRESS) != OK:
			_fail("could not save the Iskaldra shadow entry")
			return
	print("DRR11 SHADOW PASS entries=1 cache=%s" % ("updated" if update else "identical"))
	quit()


func _fail(message: String) -> void:
	push_error("DRR11 REBAKE FAIL: " + message)
	quit(1)
