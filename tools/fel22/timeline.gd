extends "res://tools/fel09/timeline.gd"

var first_frame: int

func _row(kind: String, source: String, details: Dictionary, at: float) -> Dictionary:
	var result: Dictionary = super._row(kind, source, details, at)
	result["frame"] = Engine.get_process_frames() - first_frame
	return result
