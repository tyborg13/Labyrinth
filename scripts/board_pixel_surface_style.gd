extends RefCounted
## The prewarm worker can check ground mode before the board is loaded.

const STYLE_PATH := "res://data/ground_surface_style.json"
const MODE_ENV := "LABYRINTH_GROUND_FX"

static var _data: Dictionary = {}

static func enabled() -> bool:
	var mode: String = OS.get_environment(MODE_ENV)
	if mode == "pixel" or mode == "off":
		return mode == "pixel"
	return data().get("default_mode", "off") == "pixel"

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(STYLE_PATH)) as Dictionary
	return _data
