extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Cache = preload("res://scripts/unit_shadow_cache_resource.gd")
const CACHE_PATH: String = "res://assets/generated/unit_shadow_cache.res"
const FRONT: String = "res://assets/units/iskaldra_cutout/front/rest.png"

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var cache: Cache = load(CACHE_PATH) as Cache
	var image: Image = Image.load_from_file(FRONT)
	if cache == null or image == null or not cache.entries.has(FRONT):
		_fail("Missing Iskaldra cache key or front rest")
		return
	var board := Board.new()
	var entry: Dictionary = board.call("_compute_unit_shadow_data_for_image", image)
	board.free()
	if entry.is_empty():
		_fail("Production shadow extraction returned an empty entry")
		return
	var dry: bool = OS.get_cmdline_user_args().has("--dry-run")
	var fingerprint: String = FileAccess.get_sha256(FRONT)
	var unchanged: bool = entry == cache.entries[FRONT] and fingerprint == cache.source_sha256.get(FRONT, "")
	if not dry and not unchanged:
		cache.entries[FRONT] = entry
		cache.source_sha256[FRONT] = fingerprint
		if ResourceSaver.save(cache, CACHE_PATH, ResourceSaver.FLAG_COMPRESS) != OK:
			_fail("Could not save the Iskaldra shadow entry")
			return
	print("DRR01 SHADOW %s PASS entries=1 cache=%s" % [
		"DRY RUN" if dry else "REST", "identical" if unchanged else ("would_update" if dry else "updated")])
	quit()

func _fail(message: String) -> void:
	push_error("DRR01 SHADOW FAIL: " + message)
	quit(1)
