extends SceneTree
## Refresh only Vyraketh's two silhouettes through the production extractor.

const Board = preload("res://scripts/combat_board_view.gd")
const Cache = preload("res://scripts/unit_shadow_cache_resource.gd")
const CACHE := "res://assets/generated/unit_shadow_cache.res"
const RESTS := ["res://assets/units/vyraketh_cutout/front/rest.png", "res://assets/units/vyraketh_cutout/rear/rest.png"]

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var resource: Cache = load(CACHE) as Cache
	if resource == null:
		_fail("could not read texture-shadow cache")
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var check: bool = args.has("--check")
	var board := Board.new()
	var entries: Dictionary = resource.entries.duplicate(true)
	var hashes: Dictionary = resource.source_sha256.duplicate()
	for path: String in RESTS:
		var image := Image.load_from_file(path)
		var entry: Dictionary = board.call("_compute_unit_shadow_data_for_image", image)
		if image == null or entry.is_empty():
			board.free()
			_fail("could not extract silhouette " + path)
			return
		var fingerprint: String = FileAccess.get_sha256(path)
		print("DRR24 PINS shadow/%s %s -> %s" % [path, hashes.get(path, ""), fingerprint])
		print("DRR24 PINS shadow_geometry/%s %s -> %s" %
			[path, var_to_str(entries.get(path)).sha256_text(), var_to_str(entry).sha256_text()])
		entries[path] = entry
		hashes[path] = fingerprint
	board.free()
	if check and (entries != resource.entries or hashes != resource.source_sha256):
		_fail("Vyraketh shadow cache is stale")
		return
	# The scale is applied at draw time. The source-space front cache stays byte-identical.
	if not check:
		resource.entries = entries
		resource.source_sha256 = hashes
		if ResourceSaver.save(resource, CACHE, ResourceSaver.FLAG_COMPRESS) != OK:
			_fail("could not write texture-shadow cache")
			return
	print("DRR24 SHADOW entries=%d %s PASS" % [RESTS.size(), "check" if check else "refresh"])
	quit()

func _fail(message: String) -> void:
	push_error("DRR24 SHADOW FAIL: " + message)
	quit(1)
