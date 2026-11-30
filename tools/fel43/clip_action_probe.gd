extends "res://tools/fel36/pose_dump.gd"

# The launcher mounts the committed round-2 source beside the project.
const Round2 = preload("res://fel43_reference_alpha.gd")
var _reference := Round2.ActionRaster.new()
var _candidate := Alpha.ActionRaster.new()
var _compared: int = 0

func _dump_clips(type: String, view: String, renderer: Node, folder: String, only: PackedStringArray) -> void:
	var before: int = _compared
	super(type, view, renderer, folder, only)
	print("FEL43 CLIP_ACTION unit=%s facing=%s compared=%d" % [type, view, _compared - before])

func _write_frame(path: String, texture: Texture2D, renderer: Node) -> bool:
	if not is_instance_valid(renderer) or not texture is ViewportTexture: return true
	var rig: Node2D = renderer.rigs[renderer.facing]
	_reference.collect_cells = true
	_candidate.collect_cells = true
	var expected: PackedByteArray = _reference.capture(renderer.viewport, rig)
	var actual: PackedByteArray = _candidate.capture(renderer.viewport, rig)
	if actual != expected:
		_fail("action mask differs from round 2 at " + path)
		return false
	_compared += 1
	return true
