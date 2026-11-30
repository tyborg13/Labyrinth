extends SceneTree
## Rebuild the two source-relative entries with the production extraction code.

const Board = preload("res://scripts/combat_board_view.gd")
const Cache = preload("res://scripts/unit_shadow_cache_resource.gd")
const CACHE_PATH := "res://assets/generated/unit_shadow_cache.res"
const RESTS := ["res://assets/units/noctyrax_cutout/front/rest.png", "res://assets/units/noctyrax_cutout/rear/rest.png"]

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var cache: Cache = load(CACHE_PATH) as Cache
	var board := Board.new()
	var changed: bool = false
	for path: String in RESTS:
		var paint := Image.new()
		if paint.load(path) != OK:
			board.free()
			push_error("Missing shadow rest " + path)
			quit(1)
			return
		var entry: Dictionary = board.call("_compute_unit_shadow_data_for_image", paint)
		if entry.is_empty():
			board.free()
			push_error("Missing extracted shadow for " + path)
			quit(1)
			return
		var source_hash: String = FileAccess.get_sha256(path)
		var old_hash: String = str(cache.source_sha256.get(path, ""))
		var old_entry: Dictionary = cache.entries.get(path, {})
		var previous: String = _fingerprint(old_entry)
		var updated: String = _fingerprint(entry)
		changed = changed or old_entry != entry or old_hash != source_hash
		print("DRR23 PINS shadow %s geometry=%s -> %s source=%s -> %s" %
			[path.get_base_dir().get_file(), previous, updated, old_hash, source_hash])
		cache.entries[path] = entry
		cache.source_sha256[path] = source_hash
	board.free()
	if changed:
		if not OS.get_cmdline_user_args().has("--write") or ResourceSaver.save(cache, CACHE_PATH, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("Source shadow cache differs from live extraction.")
			quit(1)
			return
	print("DRR23 SHADOW rebuilt=2 changed=%s PASS" % str(changed))
	quit()


func _fingerprint(entry: Dictionary) -> String:
	# Saved resources can reload Dictionary keys in a different order.
	return JSON.stringify(entry, "", true, true).sha256_text()
