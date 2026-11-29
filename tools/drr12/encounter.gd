extends "res://tools/drr01/fight.gd"

const Geometry = preload("res://tools/drr05/geometry.gd")
const Actor = preload("res://scripts/actor_presentation.gd")
const GameData = preload("res://scripts/game_data.gd")
const WALK_PROGRESS := 0.45
const ATTACK_PHASE := 0.5
const HERO_FRONT_OFFSET := Vector2i(0, 3)
const ATTACKS := {"iskaldra": "talon", "vyraketh": "maw", "vaeloryx": "dive"}
const SETTLE_FRAMES := 2
const CLIP_SPECS := {
	"vyraketh": "res://experiments/cutouts/vyraketh/v04/cutout.json",
	"zekarion": "res://experiments/cutouts/zekarion/v03/cutout.json",
	"vaeloryx": "res://experiments/cutouts/vaeloryx/v03/cutout.json",
}

var _dragon: String


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dragon = _arg(args, "--dragon")
	_dry = args.has("--dry-run")
	var fixture: String = _arg(args, "--fixture")
	var geometry_out: String = _arg(args, "--geometry-out")
	if fixture.is_empty() or _dragon.is_empty() or (not _dry and DisplayServer.get_name() == "headless"):
		_fail("Supply a verified encounter and use the visual runner for native frames")
		return
	if _dry:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Progression.set_run_storage_path(fixture.path_join("current_run.save"))
	Progression.set_storage_path(fixture.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr12-capture.save")
	Progression.set_storage_path("user://drr12-capture-profile.json")
	var inspection: Dictionary = _base.get("dragon_inspection", {})
	var depth: int = 24 if _dragon == "noctyrax" else 20
	if inspection.get("id") != _dragon or int(inspection.get("depth", -1)) != depth or inspection.get("case") != "encounter":
		_fail("Expected the verified encounter for " + _dragon)
		return
	var audit_scale: float = float(_arg(args, "--audit-art-scale"))
	if _dry and audit_scale > 0.0:
		GameData.enemies()[_dragon]["art_scale"] = audit_scale
	if not await _mount(_base):
		_fail("Encounter did not mount")
		return
	var board: Control = _scene.get("board_view")
	var unit: Dictionary = Geometry.unit(board, _dragon)
	var renderer: Node = _renderer()
	if unit.is_empty() or renderer == null:
		_fail("Visible dragon and production renderer required")
		return
	if not geometry_out.is_empty() and not _write_geometry(geometry_out, board, unit, renderer):
		_fail("Could not write front geometry")
		return
	if not await _capture_encounter(board, unit):
		return
	quit()


func _renderer() -> Node:
	var board: Control = _scene.get("board_view")
	var unit: Dictionary = Geometry.unit(board, _dragon)
	return null if unit.is_empty() else board.call("unit_cutout_renderer", unit)


func _capture_encounter(board: Control, unit: Dictionary) -> bool:
	var state: Dictionary = _scene.get("_combat_state").duplicate(true)
	var key: String = unit["key"]
	var origin: Vector2i = unit["pos"]
	# Use the normal idle facing rule with the hero on the front side.
	state["player"]["pos"] = origin + HERO_FRONT_OFFSET
	var center: Vector2 = board.call("world_position_for_unit_origin", unit, origin)
	var step: Vector2 = board.call("_tile_step_offset", Vector2i.DOWN)
	var frames: Dictionary = {
		"standing": {"clip": "idle", "direction": Vector2i.DOWN},
		"walk": _walk_motion(board, unit, step),
		"attack": {"clip": "claw" if _dragon == "noctyrax" else "attack",
			"action": ATTACKS.get(_dragon, "claw"),
			"direction": Vector2i.DOWN, "phase": ATTACK_PHASE, "authored_phase": true},
	}
	for label: String in frames:
		var location: Vector2 = center + step * WALK_PROGRESS if label == "walk" else center
		_scene.call("_render_board_state", state, {
			_dragon + "_motion": {key: frames[label]}, "unit_world_positions": {key: location},
		})
		for frame: int in SETTLE_FRAMES:
			await _frame()
		var pose: Dictionary = _snapshot()
		var wanted: String = "idle" if label == "standing" else "walk" if label == "walk" else frames[label]["action"]
		var shown: String = str(pose.get("clip", ""))
		if shown == "attack":
			shown = str(pose.get("action", ""))
		if pose.get("facing") != "front" or shown != wanted:
			_fail("%s expected front %s, got %s" % [label, wanted, str(pose)])
			return false
		var phase: float = float(pose["phase"])
		if label != "standing" and (phase <= 0.0 or phase >= 1.0):
			_fail("%s did not reach a mid-clip phase" % label)
			return false
		if not _dry and not _save_capture(label):
			return false
		print("DRR12 ENCOUNTER %s %s clip=%s phase=%.6f %s" % [
			_dragon, label, wanted, phase, "DRY RUN" if _dry else "NATIVE"])
	return true


func _walk_motion(board: Control, unit: Dictionary, step: Vector2) -> Dictionary:
	var script: Script = _renderer().get_script()
	var rect: Rect2 = board.call("_unit_draw_rect", unit)
	var travel: Vector2 = step * Actor.SOURCE_SIZE / rect.size.x
	if script.has_method("walk_motion"):
		return script.call("walk_motion", Vector2i.DOWN, WALK_PROGRESS * travel.length() / script.call("walk_cycle_distance"), WALK_PROGRESS, travel)
	if _dragon == "iskaldra":
		return {"clip": "walk", "direction": Vector2i.DOWN, "phase": WALK_PROGRESS,
			"travel_per_cycle": travel.length()}
	# Match the production clock, which converts projected travel to gait phase.
	var nominal: float = script.call("walk_cycle_distance")
	return {"clip": "walk", "direction": Vector2i.DOWN, "phase": WALK_PROGRESS * travel.length() / nominal}


func _save_capture(label: String) -> bool:
	const OUT := "user://probes/drr12"
	DirAccess.make_dir_recursive_absolute(OUT)
	var image: Image = _surface.get_texture().get_image()
	if image == null or image.get_size() != SIZE or image.save_png(OUT.path_join(label + ".png")) != OK:
		_fail("Could not save 1920x1080 " + label)
		return false
	return true


func _write_geometry(path: String, board: Control, unit: Dictionary, renderer: Node) -> bool:
	var rig: Node2D = renderer.rigs["front"]
	var specs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CLIP_SPECS[_dragon]))["clips"]
	specs = {"rest": {}}.merged(specs)
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var center: Vector2 = board.call("_unit_center", unit)
	var rect: Rect2 = board.call("_unit_draw_rect", unit)
	var scale: float = rect.size.x / Actor.SOURCE_SIZE
	var poses: Dictionary = {}
	var contacts: Dictionary = {}
	for clip: String in specs:
		var spec: Dictionary = specs[clip]
		var span: int = maxi(int(spec["frames"]), ceili(float(spec["duration"]) * FPS)) if clip != "rest" else 0
		var phases := PackedFloat64Array()
		for index: int in range(span + 1):
			phases.append(float(index) / maxi(span, 1))
		# A released action may land exactly on a phase-curve knot between
		# the authored frame samples. Include those phases in the envelope.
		for knot: Array in spec.get("phase_curve", []):
			var phase: float = float(knot[1])
			if not phases.has(phase):
				phases.append(phase)
		phases.sort()
		var pose_rows: Array[Dictionary]
		var contact_rows: Array[Dictionary]
		for phase: float in phases:
			rig.call("apply_pose", clip, phase)
			pose_rows.append(Geometry.bones(rig, true))
			contact_rows.append({"phase": phase})
		poses[clip] = pose_rows
		contacts[clip] = contact_rows
	var row: Dictionary = {
		"poses": {"front": poses}, "contacts": {"front": contacts},
		"anchor": {"front": Geometry.pair(Actor.floor_anchor(_dragon))},
		"center": Geometry.pair(transform * center),
		"diamond": Geometry.diamond(board, unit, unit["pos"], transform),
		"step": Geometry.pair(transform.basis_xform(board.call("_tile_step_offset", Vector2i.DOWN))),
		"scale": transform.basis_xform(Vector2(scale, 0.0)).x,
		"art_scale": board.call("_unit_art_scale", unit),
	}
	rig.call("apply_pose", "idle", 0.0)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"geometry": row}))
	return true


func _fail(message: String) -> void:
	push_error("DRR12 ENCOUNTER FAIL %s %s" % [_dragon, message])
	quit(1)
