extends RefCounted
## Stable case IDs and a streaming reader for the collector's Variant tape.

const Store = preload("res://scripts/analytics_store.gd")

var _file: FileAccess
var run: Dictionary
var meta: Dictionary
var turn: Dictionary
var new_fight: bool
var error: String

func open(path: String) -> bool:
	_file = FileAccess.open(path, FileAccess.READ)
	return _file != null

func next() -> bool:
	new_fight = false
	while _file.get_position() < _file.get_length():
		var entry: Variant = _file.get_var()
		if not entry is Dictionary:
			error = "Invalid Variant record at byte %d" % _file.get_position()
			return false
		if entry.has("run") and entry.has("meta"):
			run = entry["run"]
			meta = entry["meta"]
			new_fight = true
		elif entry.has("combat") and not run.is_empty():
			turn = entry["combat"]
			return true
		else:
			error = "Unrecognized turn or fight record"
			return false
	return false

func id() -> String:
	if meta["sample"] == "ladder":
		return "s%02d-f%02d-t%02d" % [meta["seed"], meta["fight"], turn["turn"]]
	return "fixture-%s-t%02d" % [meta["sample"], turn["turn"]]

static func as_json(value: Variant) -> String:
	return JSON.stringify(Store._sanitize_variant(value))
