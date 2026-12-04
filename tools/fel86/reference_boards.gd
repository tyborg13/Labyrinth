extends RefCounted

const DIRECTORY := "/private/tmp/labyrinth_codex/fel-86/ref"
const FILES := ["01_isk_shatter.json", "02_isk_lance.json", "03_isk_talon.json",
	"04_ashen_telegraph.json", "05_cantor_telegraph.json", "06_craghide_telegraph.json"]

static func read(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DIRECTORY.path_join(file)))

static func tile(pair: Array) -> Vector2i:
	return Vector2i(int(pair[0]), int(pair[1]))

static func rows(data: Dictionary) -> Array:
	var result: Array
	for reference: Dictionary in data["threats"]:
		var tiles: Array[Vector2i]
		for pair: Array in reference["tiles"]: tiles.append(tile(pair))
		var row: Dictionary = {"key": reference["key"], "alpha": reference["alpha"], "tiles": tiles,
			"rule_outline": reference["rule"], "area_announced": reference["announced"]}
		if reference["rule"]: row["rule_icon"] = data["rule"]
		result.append(row)
	return result
