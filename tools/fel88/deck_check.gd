extends "res://tools/fel88/fixture.gd"

const Hud = preload("res://tools/fel83/hud_metrics.gd")
const Framing = preload("res://scripts/compact_board_framing.gd")
const REFRAME_SETTLE_SECONDS := 0.40
const TRANSIENTS := ["card_tooltip", "action_banner", "tutorial_prompt", "log", "action_choices"]

const HandInstances = preload("res://scripts/combat_hand_instances.gd")
const DESKTOP_PAN := Vector2(18, 25)
const RESIZE_SETTLE_SECONDS := 0.2
const RESIZE_LAYOUT_FRAMES := 12
const DESKTOP_RESET_SETTLE_SECONDS := 0.05
const POINTER_STEP := Vector2.RIGHT
const CONTINUE_TIMEOUT_MS := 60000
const EARLY_FRAMED_ZOOM := 1.32444
const EARLY_FRAMED_PAN := Vector2(-72.0, -15.43)
const EARLY_ZOOM_TOLERANCE := 0.0001
const EARLY_PAN_TOLERANCE := 0.01
const MEASUREMENT_CACHE_FIELDS := [
	"_hud_health_rects_source_snapshot", "_hud_layout_cache_order", "_hud_layout_cache_by_signature",
	"_unit_shadow_draw_geometry_cache", "_unit_shadow_draw_mesh_cache", "_hud_layout_entries_cache",
	"_hud_health_rects_cache", "_board_layout_cache_tile_centers", "_board_layout_cache_tile_polygons",
	"_maquette_pixel_centers_cache", "_foreground_obstruction_candidates_cache",
	"_floor_threat_coverage", "_last_pointer_position",
]

class DesktopFramingSpy extends Framing:
	var calls: int = 0

	func update(_scene: Control) -> void: calls += 1
	func viewport_changed(_scene: Control) -> void: calls += 1
	func viewport_activated(_scene: Control) -> void: calls += 1
	func leave_fight(_scene: Control) -> void: calls += 1
	func observe_hand_pointer(_event: InputEventMouse) -> void: calls += 1
	func manual_input(_scene: Control) -> void: calls += 1
	func reset_requested(_scene: Control) -> bool:
		calls += 1
		return false

class TouchRelay extends Node:
	var target: SubViewport
	var emulated_events: int = 0

	func _input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
			emulated_events += 1
			target.push_input(event, true)

func _initialize() -> void:
	Runtime.apply_from_environment()
	_start.bind(self).call_deferred()

static func _start(probe: SceneTree) -> void:
	await probe._run()

func _run() -> void:
	var fights := Fixtures.make()
	check(Fixtures.verify(fights), "fel83 fixtures")
	for name: String in FIGHTS:
		await _deck_controller(name, fights[name])
		await _deck_pointer(name, fights[name])
	await _reduced_motion(fights["crowded"])
	await _resize_to_desktop(fights)
	await _reset_during_lock(fights["early"])
	await _continue_during_lock(fights["early"])
	await _return_to_compact(fights["early"], false)
	await _return_to_compact(fights["early"], true)
	await _return_while_aiming(fights["early"])
	await _clear_docked_camera(fights["early"], false)
	await _clear_docked_camera(fights["early"], true)
	await _tucked_pointer_inputs(fights["early"])
	# Full-precision snapshots from codex/release (06eee49c2).
	var baseline: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RELEASE_SNAPSHOT))
	await _same_room_guided_load(fights["early"], baseline["tutorial_after_same_room_load"])
	await _same_room_guided_load(fights["early"], baseline["tutorial_after_same_room_load"], true)
	for modality: String in ["controller", "pointer"]:
		for name: String in FIGHTS:
			await _compare_release(baseline, name, fights[name], false, modality)
		await _compare_release(baseline, "tutorial", tutorial_fight(fights["early"]), true, modality)
	print("FEL88 DECK CHECK %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(0 if failures == 0 else 1)

func _deck_controller(name: String, state: Dictionary) -> void:
	var scene := await mount(state, true, "controller")
	var board: Control = scene.board_view
	var initial: Dictionary = board.navigation_snapshot()
	var ratio: float = float(initial["zoom"]) / board._default_navigation_zoom_for_viewport()
	check_zoom_ratio(scene, name)
	_check_start(scene, name)
	_check_obstacles(scene, name)
	var measurements: int = scene._compact_board_framing._measurements
	print("FEL88 measurements %s turn-start=%d" % [name, measurements])
	scene._refresh_ui_finish()
	check(scene._compact_board_framing._measurements == measurements, name + " ordinary refresh makes no measurement")
	if name == "crowded": _check_measurement_cache(board)
	print("FEL88 controller %s ratio=%.5f pan=%s open=%s content=%s" % [
		name, ratio, initial["pan"], Framing.open_rect(scene.get_viewport_rect(), scene._board_hud_budget.framing_obstacles(scene)), Framing.content_rect(board)])
	# Use the existing downward hand transition from the board's navigation map.
	for step: int in range(scene._controller_navigation_candidates().size()):
		if scene._controller_region == "hand": break
		scene._controller_move(Vector2.DOWN)
	await settle(REFRAME_SETTLE_SECONDS)
	check(scene._controller_region == "hand" and scene._controller_hand_focused, name + " controller raises hand")
	check(board.navigation_snapshot() == initial, name + " raising the hand keeps the camera")
	camera_button(board, MOUSE_BUTTON_WHEEL_DOWN)
	var manual: Dictionary = board.navigation_snapshot()
	check(manual["zoom"] < initial["zoom"], name + " wheel changes zoom")
	check(advance_turn(scene), name + " later player turn reached")
	await settle(REFRAME_SETTLE_SECONDS)
	_check_start(scene, name + " later turn")
	check(board.navigation_snapshot() == manual, name + " manual zoom survives later turn")
	camera_button(board, MOUSE_BUTTON_MIDDLE, true)
	var reset: Dictionary = board.navigation_snapshot()
	check(not scene._compact_board_framing._manual and reset != manual, name + " middle double-click restores framing immediately")
	await unmount(scene)

func _reduced_motion(state: Dictionary) -> void:
	var scene := await mount(state, true, "controller", true)
	var board: Control = scene.board_view
	var initial: Dictionary = board.navigation_snapshot()
	check(scene._compact_board_framing._motion == null, "first turn cuts directly")
	check(advance_turn(scene), "reduced-motion later turn reached")
	await settle(REFRAME_SETTLE_SECONDS)
	check(board.navigation_snapshot() != initial and scene._compact_board_framing._motion == null,
		"reduced-motion later turn cuts directly")
	var framed: Dictionary = board.navigation_snapshot()
	scene._begin_player_movement_selection()
	check(scene._player_movement_selected, "movement targeting active")
	camera_button(board, MOUSE_BUTTON_MIDDLE, true)
	check(board.navigation_snapshot() == framed, "reset leaves an active aim in place")
	scene._cancel_player_movement_selection()
	scene._animation_lock = true
	camera_button(board, MOUSE_BUTTON_MIDDLE, true)
	check(board.navigation_snapshot() == framed, "reset leaves an animation lock in place")
	scene._animation_lock = false
	await unmount(scene)

func _deck_pointer(name: String, state: Dictionary) -> void:
	var scene := await mount(state, true, "pointer")
	var board: Control = scene.board_view
	var initial: Dictionary = board.navigation_snapshot()
	check(scene._pointer_hand_tucked and scene.hand_row.custom_minimum_size.y == scene.CONTROLLER_UNFOCUSED_HAND_ROW_HEIGHT, name + " pointer starts tucked")
	check(not scene._card_focus_tooltip_stack.visible, name + " pointer starts without pop-ups")
	_check_obstacles(scene, name + " pointer")
	var card: Control = scene._hand_card_control(0)
	var strip := Hud.screen_rect(card).intersection(scene.get_viewport_rect())
	var event := InputEventMouseMotion.new()
	event.position = strip.get_center()
	event.relative = event.position
	scene._observe_hand_pointer(event)
	await settle(REFRAME_SETTLE_SECONDS)
	check(not scene._pointer_hand_tucked and scene.hand_row.custom_minimum_size.y == scene.DESKTOP_HAND_ROW_HEIGHT, name + " reaching pointer strip raises hand")
	check(board.navigation_snapshot() == initial, name + " pointer hand keeps the camera")
	print("FEL88 pointer %s zoom=%.5f" % [name, initial["zoom"]])
	await unmount(scene)

func _resize_to_desktop(fights: Dictionary) -> void:
	var dragon := await mount(fights["dragon"], true, "controller")
	var board: Control = dragon.board_view
	camera_button(board, MOUSE_BUTTON_WHEEL_DOWN)
	check(board._navigation_zoom < 1.0 and not board._navigation_compact_framing, "wheel takes ownership before resize")
	await _desktop_viewport(dragon, "controller")
	var zoom: float = board.navigation_snapshot()["zoom"]
	check(is_equal_approx(zoom, 1.3688231532666921) and board._navigation_pan == Vector2.ZERO,
		"Tharokh resize restores desktop zoom and zero pan")
	print("FEL88 resize Tharokh zoom=%.5f pan=%s" % [zoom, board._navigation_pan])
	await unmount(dragon)

	var early := await mount(fights["early"], true, "pointer")
	var position := _visible_card_point(early, 0)
	early._hand_pointer_position_valid = true
	early._hand_pointer_position = position
	check(advance_turn(early), "pointer resize later turn")
	await settle(RESIZE_SETTLE_SECONDS)
	check(early._compact_board_framing.pointer_parked, "pointer is parked before moving off strip")
	_move_pointer(early, early.get_viewport_rect().get_center(), Vector2.UP)
	check(not early._compact_board_framing.pointer_parked and early._pointer_hand_tucked, "moving off strip clears the parked flag only")
	await _desktop_viewport(early, "pointer")
	check(not early._pointer_hand_tucked and early.hand_row.custom_minimum_size.y == 324.0, "pointer resize restores release hand height")
	print("FEL88 resize pointer hand=%.0f" % early.hand_row.custom_minimum_size.y)
	await unmount(early)

func _desktop_viewport(scene: Control, modality: String) -> void:
	root.get_node("InputRouter").set_forced_state_for_test(modality, "xbox")
	var viewport := scene.get_viewport() as SubViewport
	root.content_scale_factor = 1.0
	viewport.size = DESKTOP_OUTPUT
	viewport.size_2d_override = DESKTOP_OUTPUT
	for frame: int in range(RESIZE_LAYOUT_FRAMES):
		await process_frame
		if scene._combat_objective_board_is_framed() and not scene.board_view.compact_navigation_active:
			break
	check(scene._combat_objective_board_is_framed(), "desktop HUD budget published after resize")
	check(not scene.board_view.compact_navigation_active, "resize updates cached compact flag")

func _reset_during_lock(state: Dictionary) -> void:
	var scene := await mount(state, true, "controller")
	await _check_locked_reset(scene, "direct")
	# Simulate the same mounted layout before its first camera measurement.
	var framing: RefCounted = scene._compact_board_framing
	var board: Control = scene.board_view
	framing._clear_fight()
	board._restore_default_navigation()
	scene._animation_lock = true
	camera_button(board, MOUSE_BUTTON_WHEEL_DOWN)
	var manual: Dictionary = board.navigation_snapshot()
	var measurements: int = framing._measurements
	camera_button(board, MOUSE_BUTTON_MIDDLE, true)
	check(board.navigation_snapshot() == manual and framing._pending and not framing._manual,
		"locked reset with no target keeps the current camera and queues framing")
	scene._animation_lock = false
	await _wait_for_compact_camera(scene)
	var framed: Dictionary = board.navigation_snapshot()
	_check_early_camera(framed, "reset with no target cuts to framing on unlock")
	check(framing._measurements == measurements + 1 and framing._motion == null, "first reset cuts with one measurement")
	print("FEL88 first reset after unlock zoom=%.5f pan=%s measurements=%d" % [framed["zoom"], framed["pan"], framing._measurements - measurements])
	await unmount(scene)

func _continue_during_lock(state: Dictionary) -> void:
	Settings.set_storage_path("user://fel88_continue_settings.json")
	var settings := Settings.default_settings()
	settings["ui_scale"] = DECK_UI_SCALE
	settings["edge_smoothing"] = Settings.STEAM_DECK_EDGE_SMOOTHING_DEFAULT
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["reduced_motion"] = true
	Settings.save_settings(settings)
	var previous_mode: Window.Mode = root.mode
	var previous_size: Vector2i = root.size
	var previous_scale: float = root.content_scale_factor
	root.mode = Window.MODE_WINDOWED
	root.size = DECK_OUTPUT
	Settings.apply_settings(settings, root, false)
	Progression.set_storage_path("user://fel88_continue_profile.json")
	Progression.set_run_storage_path("user://fel88_continue_run.save")
	check(Progression.save_run_state(state), "Continue checkpoint saved")
	root.get_node("InputRouter").set_forced_state_for_test("controller", "steam_deck")
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	var button: Button = menu.get_node("MenuColumn/ContinueButton")
	check(not button.disabled, "menu enables Continue for the early checkpoint")
	button.pressed.emit()
	var transition: Node = root.get_node_or_null("MenuRunTransition")
	var scene: Control
	if check(transition != null, "Continue enters the actual menu loading flow"):
		var handoff: Dictionary = {}
		transition.finished.connect(_wheel_at_handoff.bind(handoff), CONNECT_ONE_SHOT)
		var deadline: int = Time.get_ticks_msec() + CONTINUE_TIMEOUT_MS
		while is_instance_valid(transition) and current_scene == transition and Time.get_ticks_msec() < deadline:
			await process_frame
		scene = current_scene as Control
		if check(is_instance_valid(scene) and scene != menu and scene.has_method("initial_presentation_is_ready"),
			"menu Continue hands off to the staged run scene"):
			check(root.size == DECK_OUTPUT and is_equal_approx(root.content_scale_factor, DECK_UI_SCALE),
				"Continue uses the native Deck viewport")
			check(scene._initial_ui_staging_requested and handoff.get("input_enabled", false),
				"Continue reveals a playable staged fight")
			check(scene._run_state.get("mode") == "combat" and scene._run_state.get("current_room") == state["current_room"],
				"Continue loaded the saved early fight")
			check(scene.board_view.compact_navigation_active, "Continue activates the compact gate")
			check(scene.board_view.manual_navigation.get_connections().size() == 1, "Continue wires one manual-navigation listener")
			check(scene.board_view.compact_navigation_reset.is_valid(), "Continue wires the compact reset callback")
			_check_start(scene, "Continue")
			var measurements: int = handoff.get("measurements", 0)
			check(measurements == 1 and handoff.get("cut", false), "Continue cuts before the first input")
			print("FEL88 Continue at handoff before wheel measurements=%d" % measurements)
			await _check_locked_reset(scene, "Continue", handoff.get("target", {}))
	current_scene = null
	if is_instance_valid(transition):
		if is_instance_valid(transition.destination): transition.destination.queue_free()
		transition.queue_free()
	if is_instance_valid(scene): scene.queue_free()
	if is_instance_valid(menu): menu.queue_free()
	await process_frame
	await process_frame
	root.size = previous_size
	root.mode = previous_mode
	root.content_scale_factor = previous_scale

static func _wheel_at_handoff(scene: Control, handoff: Dictionary) -> void:
	handoff["input_enabled"] = not scene.get_viewport().gui_disable_input
	handoff["measurements"] = scene._compact_board_framing._measurements
	handoff["cut"] = scene._compact_board_framing._motion == null
	handoff["target"] = scene.board_view.navigation_snapshot()
	camera_button(scene.board_view, MOUSE_BUTTON_WHEEL_DOWN)

func _check_locked_reset(scene: Control, context: String, handoff_target: Dictionary = {}) -> void:
	var board: Control = scene.board_view
	var target: Dictionary = handoff_target
	if target.is_empty():
		target = board.navigation_snapshot()
		camera_button(board, MOUSE_BUTTON_WHEEL_DOWN)
	check(board.navigation_snapshot() != target and scene._compact_board_framing._manual, context + " wheel takes camera ownership")
	scene._animation_lock = true
	camera_button(board, MOUSE_BUTTON_MIDDLE, true)
	check(board.navigation_snapshot() == target and not scene._compact_board_framing._manual,
		context + " locked reset cuts immediately and clears manual override")
	var measurements: int = scene._compact_board_framing._measurements
	scene._animation_lock = false
	scene._refresh_ui_finish()
	await settle(RESIZE_SETTLE_SECONDS)
	check(board.navigation_snapshot() == target and scene._compact_board_framing._measurements == measurements,
		context + " unlock keeps the restored target without measuring")
	check_zoom_ratio(scene, "early")
	print("FEL88 %s locked reset zoom=%.5f pan=%s" % [context, target["zoom"], target["pan"]])

func _return_to_compact(state: Dictionary, manual: bool) -> void:
	var scene := await mount(state, true, "controller")
	var board: Control = scene.board_view
	var turn: int = scene._combat_state["turn"]
	var measurements: int = scene._compact_board_framing._measurements
	if manual: camera_button(board, MOUSE_BUTTON_WHEEL_DOWN)
	var before: Dictionary = board.navigation_snapshot()
	check(scene._compact_board_framing._manual == manual, "round-trip fixture has the expected camera ownership")
	await _desktop_viewport(scene, "controller")
	check(is_equal_approx(board._navigation_zoom, board._default_navigation_zoom_for_viewport())
		and board._navigation_pan == Vector2.ZERO, "round-trip desktop still gets its default camera")
	_deck_viewport(scene)
	await _wait_for_compact_camera(scene)
	check(not scene._compact_board_framing._viewport_pending, "returning to compact applies the camera once the HUD settles")
	check(scene._combat_state["turn"] == turn and board.compact_navigation_active, "round trip returns to compact in the same turn")
	var delta: int = scene._compact_board_framing._measurements - measurements
	var after: Dictionary = board.navigation_snapshot()
	check(scene._compact_board_framing._motion == null, "returning to compact never starts a tween")
	if manual:
		check(delta == 0 and after["zoom"] == before["zoom"] and (after["pan"] as Vector2).is_equal_approx(before["pan"]),
			"returning to compact restores the earlier manual camera without measuring")
	else:
		check(delta == 1, "returning to compact measures once in the early fight")
		_check_early_camera(after, "returning to compact cuts to framing")
	print("FEL88 compact return manual=%s zoom=%.5f pan=%s measurements=%d" % [manual, after["zoom"], after["pan"], delta])
	await unmount(scene)

func _deck_viewport(scene: Control) -> void:
	root.get_node("InputRouter").set_forced_state_for_test("controller", "steam_deck")
	var viewport := scene.get_viewport() as SubViewport
	root.content_scale_factor = DECK_UI_SCALE
	viewport.size = DECK_OUTPUT
	viewport.size_2d_override = DECK_CANVAS

func _wait_for_compact_camera(scene: Control) -> void:
	var framing: RefCounted = scene._compact_board_framing
	for frame: int in range(RESIZE_LAYOUT_FRAMES):
		await process_frame
		if not framing._pending and not framing._viewport_pending: break

func _return_while_aiming(state: Dictionary) -> void:
	var scene := await mount(state, true, "controller")
	var framing: RefCounted = scene._compact_board_framing
	for manual: bool in [false, true]:
		var measurements: int = framing._measurements
		await _desktop_viewport(scene, "controller")
		scene._begin_player_movement_selection()
		check(scene._player_movement_selected, "movement aim starts on desktop")
		_deck_viewport(scene)
		for frame: int in range(RESIZE_LAYOUT_FRAMES): await process_frame
		check(scene._combat_objective_board_is_framed() and framing._viewport_pending and framing._measurements == measurements,
			"settled Deck layout leaves framing due while aiming")
		if manual: camera_button(scene.board_view, MOUSE_BUTTON_WHEEL_DOWN)
		var before_cancel: Dictionary = scene.board_view.navigation_snapshot()
		await scene._on_board_cancel_requested()
		await _wait_for_compact_camera(scene)
		var camera: Dictionary = scene.board_view.navigation_snapshot()
		var delta: int = framing._measurements - measurements
		check(not scene._player_movement_selected and framing._motion == null, "aim cancels with no camera tween")
		if manual:
			check(camera == before_cancel and delta == 0, "manual input clears the pending reframe during aim")
		else:
			_check_early_camera(camera, "aim cancellation releases the pending reframe")
			check(delta == 1, "aim cancellation measures once")
		print("FEL88 compact return after aim manual=%s zoom=%.5f pan=%s measurements=%d" % [manual, camera["zoom"], camera["pan"], delta])
	await unmount(scene)

func _clear_docked_camera(state: Dictionary, exit_fight: bool) -> void:
	var scene := await mount(state, true, "controller")
	var board: Control = scene.board_view
	var framing: RefCounted = scene._compact_board_framing
	camera_button(board, MOUSE_BUTTON_WHEEL_DOWN)
	await _desktop_viewport(scene, "controller")
	check(framing._docked_manual_zoom > 0.0, "docking retains the wheel-adjusted camera")
	if exit_fight:
		scene._run_state["mode"] = "reward"
		scene._sync_combat_state_from_run()
	else:
		camera_button(board, MOUSE_BUTTON_MIDDLE, true)
	check(framing._docked_manual_zoom == 0.0 and framing._docked_manual_pan == Vector2.ZERO,
		"docked reset or fight exit clears the saved camera")
	_deck_viewport(scene)
	for frame: int in range(RESIZE_LAYOUT_FRAMES): await process_frame
	var camera: Dictionary = board.navigation_snapshot()
	check(is_equal_approx(camera["zoom"], board._default_navigation_zoom_for_viewport()) and camera["pan"] == Vector2.ZERO,
		"undocking after reset or fight exit keeps the default camera")
	print("FEL88 docked camera cleared exit=%s zoom=%.5f pan=%s saved=%.5f" % [exit_fight, camera["zoom"], camera["pan"], framing._docked_manual_zoom])
	await unmount(scene)

func _check_early_camera(camera: Dictionary, message: String) -> void:
	check(absf(float(camera["zoom"]) - EARLY_FRAMED_ZOOM) <= EARLY_ZOOM_TOLERANCE
		and (camera["pan"] as Vector2).distance_to(EARLY_FRAMED_PAN) <= EARLY_PAN_TOLERANCE, message)

func _same_room_guided_load(early: Dictionary, release_snapshot: String, manual: bool = false) -> void:
	var scene := await mount(early, true, "pointer")
	var key: String = scene._board_encounter_key
	var measurements: int = scene._compact_board_framing._measurements
	check(scene.board_view.compact_navigation_active and scene._pointer_hand_tucked, "same-room fixture begins compact")
	if manual:
		camera_button(scene.board_view, MOUSE_BUTTON_WHEEL_DOWN)
		check(scene._compact_board_framing._manual, "wheel takes camera ownership before authored tutorial load")
	scene._load_run_state(tutorial_fight(early))
	scene._close_dialogue()
	await settle()
	check(scene._board_encounter_key == key and Guided.is_authored(scene._combat_state), "authored tutorial replaced the same room")
	check(not scene.board_view.compact_navigation_active and not scene._pointer_hand_tucked, "same-room tutorial clears the gate and tuck")
	check(scene._compact_board_framing._measurements == measurements, "same-room tutorial measures nothing")
	var actual: String = snapshot(scene)
	check(actual == release_snapshot, "same-room tutorial release snapshot differs:
%s
%s" % [actual, release_snapshot])
	var camera: Dictionary = scene.board_view.navigation_snapshot()
	print("FEL88 same-room tutorial manual=%s release=%s zoom=%.5f pan=%s hand=%.0f" % [
		manual, "identical" if actual == release_snapshot else "different", camera["zoom"], camera["pan"], scene.hand_row.custom_minimum_size.y])
	await unmount(scene)

func _check_measurement_cache(board: Control) -> void:
	var nav: Dictionary = board.navigation_snapshot()
	var before := _cache_snapshot(board)
	var probe: Rect2 = board.measure_compact_framing_content(float(nav["zoom"]) * 1.09)
	check(probe.has_area() and before == _cache_snapshot(board) and nav == board.navigation_snapshot(), "measurement preserves caches and camera")
	var coverage: Dictionary = board._floor_threat_coverage
	# The review injected a malformed alpha payload to exercise restoration on failure.
	board._floor_threat_coverage = {"alphas": 7}
	var failed_probe: Rect2 = board.measure_compact_framing_content(float(nav["zoom"]) * 1.09)
	board._floor_threat_coverage = coverage
	var restored: bool = not failed_probe.has_area() and before == _cache_snapshot(board) and nav == board.navigation_snapshot()
	check(restored, "failed measurement preserves caches, zoom and pan")
	print("FEL88 malformed measurement restored=%s" % restored)

static func _cache_snapshot(board: Control) -> Dictionary:
	var result := {}
	for field: String in MEASUREMENT_CACHE_FIELDS:
		var value: Variant = board.get(field)
		result[field] = value.duplicate(true) if value is Dictionary or value is Array else value
	result["status_groups"] = board._status_plate_layout.snapshot_groups()
	result["ground_contact_meshes"] = board._unit_ground_contact.meshes.duplicate()
	return result

func _tucked_pointer_inputs(early: Dictionary) -> void:
	# Use a targetless card so the test can observe the raised hand after selection.
	var state: Dictionary = early.duplicate(true)
	HandInstances.replace_all(state["combat_state"]["deck"], ["brace"])
	state["combat_state"]["deck"]["draw"] = []
	state["combat_state"]["deck"]["discard"] = []
	for kind: String in ["mouse", "touch", "motion"]:
		var scene := await mount(state, true, "pointer", true)
		var position := _visible_card_point(scene, 0)
		_move_pointer(scene, position, Vector2.UP)
		check(advance_turn(scene), kind + " parked-pointer later turn")
		await settle(RESIZE_SETTLE_SECONDS)
		check(scene._compact_board_framing.pointer_parked and scene._pointer_hand_tucked, kind + " stays tucked under a parked pointer")
		_move_pointer(scene, position, Vector2.ZERO)
		check(scene._pointer_hand_tucked, kind + " stationary hover stays tucked")
		var index: int = scene._hand_index_under_pointer(true)
		check(index >= 0, kind + " position hits the visible strip")
		match kind:
			"mouse":
				_mouse_button(scene.get_viewport(), position, true)
				check(not scene._pointer_hand_tucked, "mouse down raises the hand before release")
				_mouse_button(scene.get_viewport(), position, false)
			"touch":
				var relay := TouchRelay.new()
				relay.target = scene.get_viewport()
				root.add_child(relay)
				_touch(position, true)
				await process_frame
				check(not scene._pointer_hand_tucked, "touch down raises the hand before release")
				_touch(position, false)
				await process_frame
				check(relay.emulated_events == 2, "touch proof uses Godot's emulated mouse press and release")
				relay.queue_free()
			"motion":
				check(scene.hand_box.card_index_at_point(position + POINTER_STEP) == index, "1 px movement stays over the same card")
				_move_pointer(scene, position + POINTER_STEP, POINTER_STEP)
		await settle(RESIZE_SETTLE_SECONDS)
		check(not scene._pointer_hand_tucked and scene.hand_row.custom_minimum_size.y == scene.DESKTOP_HAND_ROW_HEIGHT,
			kind + " raises the pointer hand")
		if kind != "motion": check(scene._selected_card_index == index, kind + " selects the original card on release")
		print("FEL88 tucked strip %s selected=%d raised=%s" % [kind, scene._selected_card_index, not scene._pointer_hand_tucked])
		await unmount(scene)

static func _visible_card_point(scene: Control, index: int) -> Vector2:
	return Hud.screen_rect(scene._hand_card_control(index)).intersection(scene.get_viewport_rect()).get_center()

static func _move_pointer(scene: Control, position: Vector2, relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	event.relative = relative
	scene.get_viewport().push_input(event, true)

static func _mouse_button(viewport: Viewport, position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = position
	event.pressed = pressed
	viewport.push_input(event, true)

func _touch(position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = root.get_final_transform() * position
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _check_start(scene: Control, name: String) -> void:
	check(scene._controller_region == "board" and not scene._controller_hand_focused, name + " controller starts on board")
	check(scene._controller_board_tile == scene._combat_state["player"]["pos"], name + " cursor starts on hero")
	check(scene.hand_row.custom_minimum_size.y == scene.CONTROLLER_UNFOCUSED_HAND_ROW_HEIGHT, name + " controller starts tucked")
	check(scene._hovered_card_index < 0 and scene.hand_box.emphasized_index() < 0 and not scene._card_focus_tooltip_stack.visible,
		name + " no raised card or pop-up at start")

func _check_obstacles(scene: Control, name: String) -> void:
	var board: Control = scene.board_view
	var transform := board.get_global_transform_with_canvas()
	var parts := Framing.content_parts(board)
	var groups := Hud.groups(scene, scene.get_viewport_rect())
	for key: Variant in parts:
		var rect: Rect2 = transform * (parts[key] as Rect2)
		for group: String in groups:
			if group in TRANSIENTS: continue
			for obstacle: Rect2 in groups[group]["parts"].values():
				check(not rect.intersects(obstacle), "%s %s overlaps live %s (%s / %s)" % [name, key, group, rect, obstacle])
		for obstacle: Rect2 in scene._board_hud_budget.framing_obstacles(scene):
			check(not rect.intersects(obstacle), "%s %s overlaps framing obstacle (%s / %s)" % [name, key, rect, obstacle])

func _compare_release(baseline: Dictionary, name: String, state: Dictionary, deck: bool, modality: String) -> void:
	var spy: DesktopFramingSpy = null if deck else DesktopFramingSpy.new()
	var scene := await mount(state, deck, modality, false, spy)
	var key := name + "_" + modality
	if deck: check(Guided.is_authored(scene._combat_state) and scene._guided_tutorial_is_active(), key + " authored tutorial")
	var actual := snapshot(scene)
	var same: bool = actual == baseline[key]
	check(same, "%s release snapshot differs:\n%s\n%s" % [key, actual, baseline[key]])
	if not deck:
		await _compare_desktop_navigation(scene, baseline, key, spy)
	print("FEL88 release %s %s" % [key, "identical" if same else "different"])
	await unmount(scene)

func _compare_desktop_navigation(scene: Control, baseline: Dictionary, key: String, spy: DesktopFramingSpy) -> void:
	var board: Control = scene.board_view
	check(spy.calls == 0, key + " opening makes no compact framing calls")
	check(not board.compact_navigation_active, key + " cached compact flag is false")
	camera_button(board, MOUSE_BUTTON_WHEEL_DOWN)
	board.set_navigation_pan(DESKTOP_PAN, false)
	check(snapshot(scene) == baseline.get(key + "_manual"), key + " manual snapshot matches release")
	camera_button(board, MOUSE_BUTTON_MIDDLE, true)
	await settle(DESKTOP_RESET_SETTLE_SECONDS)
	check(snapshot(scene) == baseline.get(key + "_reset"), key + " reset snapshot matches release")
	scene._refresh_ui_finish()
	scene._finish_controller_modal_refresh(-1)
	scene._refresh_compact_navigation_viewport()
	_move_pointer(scene, scene.get_viewport_rect().get_center(), POINTER_STEP)
	board.set_navigation_pan(board._navigation_pan, false)
	board.set_navigation_zoom(board._navigation_zoom)
	check(spy.calls == 0, key + " makes no compact framing calls")
	print("FEL88 desktop %s start/manual/reset compact_calls=%d" % [key, spy.calls])
