extends "../drr16/focused.gd"
## Keep the existing focused checks and verify rebuilt source-space cache data.

const FRONT := "res://assets/units/vaeloryx_cutout/front/rest.png"
const CACHE_PATH := "res://assets/generated/unit_shadow_cache.res"

func _check_rear() -> void:
	super._check_rear()
	var cache: Cache = load(CACHE_PATH) as Cache
	var board := Board.new()
	for path: String in [FRONT, REAR]:
		var image := Image.load_from_file(path)
		var rebuilt: Dictionary = board.call("_compute_unit_shadow_data_for_image", image)
		var unchanged: bool = rebuilt == cache.entries.get(path) and FileAccess.get_sha256(path) == cache.source_sha256.get(path)
		_expect(unchanged, "Rebuilt shadow source matches shipped cache for " + path)
		var facing: String = path.get_base_dir().get_file()
		print("DRR22 PINS shadow_cache/%s %s -> %s %s" % [facing,
			JSON.stringify(cache.entries.get(path)).sha256_text(), JSON.stringify(rebuilt).sha256_text(), "PASS" if unchanged else "FAIL"])
	board.free()
