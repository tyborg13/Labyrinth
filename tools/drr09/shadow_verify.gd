extends SceneTree

const CACHE := "res://assets/generated/unit_shadow_cache.res"

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() not in [1, 2]:
		push_error("Supply a shadow receipt path and optional cache path")
		quit(1)
		return
	var cache_path: String = args[1] if args.size() == 2 else CACHE
	var cache: Resource = load(cache_path)
	var entries: Dictionary = {}
	for key: String in cache.entries:
		entries[key] = {"geometry": var_to_bytes(cache.entries[key]).hex_encode(),
			"source": cache.source_sha256.get(key, "")}
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_string(JSON.stringify(entries))
	quit()
