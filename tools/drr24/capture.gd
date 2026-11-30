extends "res://tools/drr01/fight.gd"
## Exact-size gameplay captures in one real encounter per checkout.

const VIEWS := {
	"front_l": Vector2i(0, 2), "front_r": Vector2i(2, 0),
	"rear_l": Vector2i(0, -1), "rear_r": Vector2i(-1, 0),
}
const WALK_LENGTH := 8
const WALK_DELTA := Vector2i.UP
const WALK_HERO := Vector2i(-1, 0)
const MAW_CONTACT := 0.55
# Vyraketh's physical attack is Cinder Maw. The capture uses its actual
# contact until the director supplies a different authored attack.
const TODO_DESIGN_CLAW_CAPTURE := "maw_contact"
const CAPTURE_OUTPUT := "user://probes/drr24_capture"

var _dragon: String
var _finished_walk := false
var _captures: Dictionary

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var fixture: String = _arg(args, "--fixture")
	var result: String = _arg(args, "--take-result")
	_dragon = _arg(args, "--dragon")
	_dry = args.has("--dry-run")
	_take = "idle"
	if fixture.is_empty() or result.is_empty() or _dry != (DisplayServer.get_name() == "headless"):
		_fail("supply a verified fixture and receipt path for the selected renderer")
		return
	if _dry:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Progression.set_run_storage_path(fixture.path_join("current_run.save"))
	Progression.set_storage_path(fixture.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr24-native.save")
	Progression.set_storage_path("user://drr24-profile.json")
	if _base.get("dragon_inspection", {}).get("id") != _dragon or not await _mount(_base.duplicate(true)):
		_fail("could not mount verified " + _dragon + " fixture")
		return
	var board: Control = _scene.get("board_view")
	var initial: Dictionary = _base["combat_state"].duplicate(true)
	var views: Dictionary = VIEWS if _dragon == "vyraketh" else {"front_l": VIEWS["front_l"]}
	for label: String in views:
		var state: Dictionary = _take_state(initial, views[label])
		_install(state)
		if _dragon == "vyraketh":
			var renderer: Node = _renderer()
			renderer.set_process(false)
			renderer.set("_idle_seconds", 0.0)
			renderer.call("_apply_pose")
		await _frame()
		var pose: Dictionary = _snapshot()
		if pose.get("clip") != "idle" or pose["facing"] != label.get_slice("_", 0) or 				bool(pose["mirrored"]) != label.ends_with("_r") or not _shot(label, state):
			_fail("unexpected standing state for " + label + ": " + str(pose))
			return
	if _dragon == "vyraketh":
		if not await _walk(board, _take_state(initial, WALK_HERO)):
			_fail("did not capture eight frames of a rear one-tile walk")
			return
		if not await _attack(_take_state(initial, VIEWS["rear_l"])):
			_fail("did not observe the real melee contact")
			return
	var file := FileAccess.open(result, FileAccess.WRITE)
	if file == null:
		_fail("could not write capture receipt")
		return
	file.store_string(JSON.stringify({
		"fixture": _base["inspection_fixture"]["state_contract"]["run_state_sha256"],
		"ui_scale": 1.0, "size": [SIZE.x, SIZE.y], "reduced_motion": false,
		"captures": _captures,
	}, "\t", true, true))
	file.close()
	print("DRR24 CAPTURE dragon=%s mode=%s frames=%d PASS" %
		[_dragon, "dry-run" if _dry else "native", _captures.size()])
	quit()

func _take_state(initial: Dictionary, hero_offset: Vector2i) -> Dictionary:
	var state: Dictionary = initial.duplicate(true)
	var boss: Dictionary = _boss(state)
	state["player"]["pos"] = (boss["pos"] as Vector2i) + hero_offset
	# Leave the room, boss and helper roster in place. Keep helper turns from
	# passing the boss during the one recorded attack.
	for entry: Dictionary in state["turn_queue"]:
		var enemy_id: int = entry.get("enemy_id", -1)
		if enemy_id >= 0 and enemy_id != int(boss["id"]):
			entry["time"] = HELPERS_NEXT_TIME
	state["umbra"]["stage"] = "clear"
	return state

func _install(state: Dictionary) -> void:
	_scene.set("_combat_state", state)
	_scene.call("_render_board_state", state, {})

func _walk(board: Control, state: Dictionary) -> bool:
	_install(state)
	var renderer: Node = _renderer()
	renderer.set_process(true)
	var boss: Dictionary = _boss(state)
	var origin: Vector2i = boss["pos"]
	var path: Array[Vector2i]
	path.assign([origin, origin + WALK_DELTA])
	var actor: Dictionary = _unit(board)
	var start: Vector2 = board.call("world_position_for_unit_origin", actor, path[0])
	var end: Vector2 = board.call("world_position_for_unit_origin", actor, path[1])
	_play_walk(state, actor["key"], path)
	var frame: int = 0
	for tick: int in WAIT_FRAMES:
		await _frame()
		var pose: Dictionary = _snapshot()
		if pose.get("clip") == "walk":
			var center: Vector2 = board.call("_unit_center", _unit(board))
			var fraction: float = (center - start).dot(end - start) / start.distance_squared_to(end)
			var sample: float = (float(frame) + 0.5) / float(WALK_LENGTH)
			if fraction >= sample and frame < WALK_LENGTH:
				if pose["facing"] != "rear" or not _shot("walk_%02d" % frame, state, fraction):
					return false
				frame += 1
		if _finished_walk:
			break
	return frame == WALK_LENGTH and _finished_walk

func _play_walk(state: Dictionary, key: String, path: Array[Vector2i]) -> void:
	await _scene.call("_animate_actor_along_path", state, key, path, {})
	_finished_walk = true

func _attack(state: Dictionary) -> bool:
	var boss: Dictionary = _boss(state)
	for entry: Dictionary in state["turn_queue"]:
		if int(entry.get("enemy_id", -1)) == int(boss["id"]):
			entry["time"] = ENEMY_NEXT_TIME
	var combat := Combat.new()
	Cases._declare(combat, state, boss, "cinder_maw", int(_base["seed"]))
	if _boss(state).get("intent", {}).get("id") != "cinder_maw":
		return false
	_install(state)
	var binding: int = int(Keys.physical_key(Keys.PASS))
	_key(binding)
	for tick: int in WAIT_FRAMES:
		await _frame()
		var pose: Dictionary = _snapshot()
		if pose.get("clip") == "maw" and float(pose["phase"]) >= MAW_CONTACT:
			return _shot(TODO_DESIGN_CLAW_CAPTURE, state, float(pose["phase"]))
	return false

func _shot(label: String, state: Dictionary, phase: float = 0.0) -> bool:
	var snapshot: Dictionary = _snapshot()
	_captures[label] = {"phase": phase, "facing": snapshot["facing"], "mirrored": snapshot["mirrored"],
		"state": JSON.stringify(state, "", true, true).sha256_text()}
	if _dry:
		return true
	DirAccess.make_dir_recursive_absolute(CAPTURE_OUTPUT)
	var picture: Image = _surface.get_texture().get_image()
	return picture != null and picture.get_size() == SIZE 		and picture.save_png(CAPTURE_OUTPUT.path_join(label + ".png")) == OK

func _boss(state: Dictionary) -> Dictionary:
	for unit: Dictionary in state["enemies"]:
		if unit["type"] == _dragon:
			return unit
	return {}

func _unit(board: Control) -> Dictionary:
	for unit: Dictionary in board.call("_visible_units"):
		if unit["type"] == _dragon:
			return unit
	return {}

func _renderer() -> Node:
	var board: Control = _scene.get("board_view")
	var actor: Dictionary = _unit(board)
	return null if actor.is_empty() else board.call("unit_cutout_renderer", actor)

func _snapshot() -> Dictionary:
	var renderer: Node = _renderer()
	return {} if not is_instance_valid(renderer) else renderer.call("snapshot")

func _fail(message: String) -> void:
	push_error("DRR24 CAPTURE FAIL: " + message)
	quit(1)
