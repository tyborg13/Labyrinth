extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Cache = preload("res://scripts/unit_shadow_cache_resource.gd")
const CACHE_PATH: String = "res://assets/generated/unit_shadow_cache.res"
const FRONT: String = "res://assets/units/vaeloryx_cutout/front/rest.png"

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var cache: Cache = load(CACHE_PATH) as Cache
	var image: Image = Image.load_from_file(FRONT)
	if cache == null or image == null or not cache.entries.has(FRONT):
		_fail("Missing Vaeloryx cache key or front rest")
		return
	var board := Board.new()
	var entry: Dictionary = board.call("_compute_unit_shadow_data_for_image", image)
	board.free()
	if entry.is_empty():
		_fail("Production shadow extraction returned an empty entry")
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var dry: bool = args.has("--dry-run")
	if args.size() == 2 and args[0] == "--compare":
		var previous: Cache = ResourceLoader.load(args[1], "", ResourceLoader.CACHE_MODE_IGNORE) as Cache
		if previous == null or previous.entries.size() != cache.entries.size():
			_fail("Baseline shadow inventory differs")
			return
		for key: String in previous.entries:
			if key != FRONT and (previous.entries[key] != cache.entries.get(key)
					or previous.source_sha256.get(key) != cache.source_sha256.get(key)):
				_fail("Unrelated shadow entry changed: " + key)
				return
		if entry != cache.entries[FRONT] or cache.source_sha256[FRONT] != FileAccess.get_sha256(FRONT):
			_fail("Vaeloryx cache differs from its working rest")
			return
		print("DRR08 SHADOW SCOPE PASS unchanged_entries=%d" % (cache.entries.size() - 1))
		quit()
		return
	if not dry:
		cache.entries[FRONT] = entry
		cache.source_sha256[FRONT] = FileAccess.get_sha256(FRONT)
		if ResourceSaver.save(cache, CACHE_PATH, ResourceSaver.FLAG_COMPRESS) != OK:
			_fail("Could not save the Vaeloryx shadow entry")
			return
	print("DRR08 SHADOW %s PASS entries=1" % ("DRY RUN" if dry else "STAGED REST" if args.has("--staged") else "NATIVE REST"))
	quit()

func _fail(message: String) -> void:
	push_error("DRR08 SHADOW FAIL: " + message)
	quit(1)
