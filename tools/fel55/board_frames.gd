extends SceneTree
## Matched rest and aim samples for the retired HUD callout operation.

const Board = preload("res://scripts/combat_board_view.gd")
const Arena = preload("res://tests/suites/warband_suite.gd")
const Badges = preload("res://scripts/intent_badges.gd")
const Settings = preload("res://scripts/settings_store.gd")
const FRAME_SIZE := Vector2i(1920, 1080)
const SETTLE_SECONDS: float = 0.25
const PROOF_SECONDS: float = 0.3
const NO_TILE := Vector2i(-1, -1)

var _viewport: SubViewport
var _board: Control
var _output: String
var _scheduled: int
var _routed: int
var _retired_methods: Array[String]

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	_output = OS.get_environment("FEL55_BOARD_OUTPUT")
	if _output.is_empty() or DirAccess.make_dir_recursive_absolute(_output) != OK:
		push_error("Set FEL55_BOARD_OUTPUT to a fresh directory")
		quit(1)
		return
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["board_health_bars"] = Settings.BOARD_HEALTH_ALWAYS
	Settings.apply_settings(settings, root, false)
	root.size = FRAME_SIZE
	root.content_scale_size = FRAME_SIZE
	root.content_scale_factor = 1.0
	_viewport = SubViewport.new()
	_viewport.size = FRAME_SIZE
	_viewport.msaa_2d = root.msaa_2d
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_board = Board.new()
	_board.size = FRAME_SIZE
	_viewport.add_child(_board)
	_board.set_process(false)
	var state: Dictionary = Arena.arena()
	state.erase("umbra")
	var rest: bool = await _sample("rest", state, false)
	var aim: bool = await _sample("aim", state, true)
	_viewport.queue_free()
	await process_frame
	quit(0 if rest and aim else 1)

func _sample(id: String, state: Dictionary, aiming: bool) -> bool:
	var aim_focus: RefCounted = _board.get("_aim_focus")
	var target: Vector2i = state["enemies"][0]["pos"]
	aim_focus.active = aiming
	aim_focus.choosing = aiming
	aim_focus.affected_tiles = {target: true} if aiming else {}
	aim_focus.set_focus(target if aiming else NO_TILE)
	var attack_tiles: Array[Vector2i]
	if aiming: attack_tiles.append(target)
	var shown: Dictionary = {
		"reduced_motion": true,
		"board_targeting": aiming,
		"threats_proof_seconds": PROOF_SECONDS,
		"torch_mote_proof_seconds": PROOF_SECONDS,
		"threats_at_rest": Badges.build(Arena.Combat.new(), state, state),
	}
	_board.set_combat_state(state, [], attack_tiles, target if aiming else NO_TILE, "", "", {}, {}, shown)
	await create_timer(SETTLE_SECONDS).timeout
	await process_frame
	await process_frame
	var hud: Control = _board.get("_hud_render_layer")
	var plans: Array[Dictionary]
	_scheduled = 0
	_routed = 0
	_retired_methods.clear()
	# The round-0 reference still has a dedicated canvas for the unused
	# operation. Read its method from the reference instead of hard-coding it.
	for record: Dictionary in aim_focus.canvases.values():
		var canvas: Control = record["canvas"]
		if not is_instance_valid(canvas) or not canvas.has_meta("rd03_top_canvas"): continue
		for operation: Array in canvas.get("_render_slice_ops"):
			_retired_methods.append(str(operation[0]))
	_record(hud, plans)
	var data: Dictionary = {"plans": plans, "scheduled": _scheduled, "routed": _routed, "aiming": aim_focus.active}
	var log := FileAccess.open(_output.path_join(id + ".json"), FileAccess.WRITE)
	if log == null: return false
	log.store_string(JSON.stringify(data, "\t"))
	log.close()
	print("FEL55 BOARD mode=%s plans=%d scheduled=%d routed=%d" % [id, plans.size(), _scheduled, _routed])
	if plans.is_empty() or aim_focus.active != aiming: return false
	if DisplayServer.get_name() == "headless": return true
	await RenderingServer.frame_post_draw
	var image: Image = _viewport.get_texture().get_image()
	var path: String = _output.path_join(id + ".png")
	if image == null or image.get_size() != FRAME_SIZE or image.save_png(path) != OK: return false
	print(path)
	return true

func _record(canvas: Control, plans: Array[Dictionary]) -> void:
	if not canvas.is_visible_in_tree(): return
	if canvas.has_meta("rd03_top_canvas"):
		_routed += 1
		return
	var operations: Array = _paint_ops(canvas.get("_render_slice_ops"))
	var direct: Variant = canvas.get("_hud_direct_ops")
	var direct_operations: Array = _paint_ops(direct) if direct is Array else []
	if not operations.is_empty() or not direct_operations.is_empty():
		plans.append({"z": canvas.z_index, "modulate": canvas.modulate, "self_modulate": canvas.self_modulate,
			"geometry": canvas.get_global_rect(), "operations": operations, "direct": direct_operations})
	for child: Node in canvas.get_children():
		if child is Board: _record(child, plans)

func _paint_ops(commands: Array) -> Array:
	var result: Array = []
	for command: Array in commands:
		if _retired_methods.has(str(command[0])): _scheduled += 1
		else: result.append(_stable_value(command))
	return result

func _stable_value(value: Variant) -> Variant:
	if value is Array:
		return value.map(_stable_value)
	if value is Dictionary:
		var result: Dictionary = {}
		for key: Variant in value: result[key] = _stable_value(value[key])
		return result
	if value is Resource:
		return [value.get_class(), value.resource_path]
	return value
