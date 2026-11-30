extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Cache = preload("res://scripts/unit_shadow_cache_resource.gd")
const CACHE_PATH: String = "res://assets/generated/unit_shadow_cache.res"
const REAR: String = "res://assets/units/vyraketh_cutout/rear/rest.png"

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var cache: Cache = load(CACHE_PATH) as Cache
	var image: Image = Image.load_from_file(REAR)
	if cache == null or image == null:
		_fail("Missing unit shadow cache or Vyraketh rear rest")
		return
	var board := Board.new()
	var entry: Dictionary = board.call("_compute_unit_shadow_data_for_image", image)
	board.free()
	if entry.is_empty():
		_fail("Production shadow extraction returned an empty entry")
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var dry: bool = args.has("--dry-run")
	if dry:
		if cache.entries.get(REAR) != entry or cache.source_sha256.get(REAR) != FileAccess.get_sha256(REAR):
			_fail("Staged rear cache does not match extraction from its registered rest")
			return
	else:
		cache.entries[REAR] = entry
		cache.source_sha256[REAR] = FileAccess.get_sha256(REAR)
		if ResourceSaver.save(cache, CACHE_PATH, ResourceSaver.FLAG_COMPRESS) != OK:
			_fail("Could not save the Vyraketh shadow entry")
			return
	var baseline_index: int = args.find("--baseline")
	if baseline_index >= 0:
		var baseline: Cache = load(args[baseline_index + 1]) as Cache
		if baseline == null:
			_fail("Could not load the base shadow inventory")
			return
		var protected_count: int = baseline.entries.size() - int(baseline.entries.has(REAR))
		if protected_count != cache.entries.size() - int(cache.entries.has(REAR)):
			_fail("Changed the number of unowned cache rows")
			return
		for path: String in baseline.entries:
			if path == REAR:
				continue
			if baseline.entries[path] != cache.entries.get(path) or baseline.source_sha256.get(path) != cache.source_sha256.get(path):
				_fail("Changed unowned cache row: " + path)
				return
		print("DRR19 SHADOW SCOPE PASS unchanged_entries=%d" % protected_count)
	print("DRR19 SHADOW %s PASS entries=1" % ("DRY RUN" if dry else "STAGED REST" if args.has("--staged") else "NATIVE REST"))
	quit()

func _fail(message: String) -> void:
	push_error("DRR19 SHADOW FAIL: " + message)
	quit(1)
