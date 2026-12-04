extends "res://tools/fel88/fixture.gd"

const DEFAULT_OUTPUT := "user://fel88_capture"
const HAND_SETTLE_SECONDS := 0.35

var _headless: bool
var _output: String
var _frames: Array[Dictionary]

func _initialize() -> void:
	Runtime.apply_from_environment()
	_start.bind(self).call_deferred()

static func _start(probe: SceneTree) -> void:
	await probe._run()

func _run() -> void:
	_headless = DisplayServer.get_name() == "headless"
	_output = OS.get_environment("FEL88_OUTPUT")
	if _output.is_empty(): _output = DEFAULT_OUTPUT
	var fights := Fixtures.make()
	check(Fixtures.verify(fights), "fel83 fixtures")
	for name: String in FIGHTS:
		var scene := await mount(fights[name], true, "controller")
		check(scene._controller_region == "board" and not scene._controller_hand_focused, name + " starts on board")
		check(not scene._card_focus_tooltip_stack.visible, name + " starts without a card pop-up")
		check_zoom_ratio(scene, name)
		var start: Dictionary = scene.board_view.navigation_snapshot()
		await _record(name + "_start", scene)
		scene._controller_toggle_hand_focus()
		await settle(HAND_SETTLE_SECONDS)
		check(scene._controller_region == "hand" and scene._controller_hand_focused, name + " hand raised")
		check(scene.board_view.navigation_snapshot() == start, name + " raised hand preserves camera")
		await _record(name + "_hand", scene)
		await unmount(scene)
	await _later_turn(fights["crowded"])
	var desktop := await mount(fights["early"], false, "controller")
	check(desktop._controller_region == "hand" and desktop._controller_hand_focused, "desktop retains hand focus")
	await _record("early_desktop", desktop)
	await unmount(desktop)
	var directory := ProjectSettings.globalize_path(_output)
	DirAccess.make_dir_recursive_absolute(directory)
	var file := FileAccess.open(directory.path_join("measurements.json"), FileAccess.WRITE)
	if check(file != null, "write measurements"):
		file.store_string(JSON.stringify({"headless": _headless, "frames": _frames}, "\t") + "\n")
		file.close()
	print(directory)
	print("FEL88 %s %s frames=%d failures=%d" % [
		"DRY RUN" if _headless else "CAPTURE", "PASS" if failures == 0 else "FAIL", _frames.size(), failures])
	quit(0 if failures == 0 else 1)

func _later_turn(state: Dictionary) -> void:
	var scene := await mount(state, true, "controller")
	var before_positions := _positions(scene._combat_state)
	var before: Dictionary = scene.board_view.navigation_snapshot()
	var turn: int = scene._combat_state["turn"]
	# Supply the missing draw signal during a headless dry run. The live Pass
	# path still resolves and presents the same enemy actions and handoff.
	if _headless: process_frame.connect(_headless_draw_boundary)
	await scene._on_pass_turn_pressed()
	if _headless: process_frame.disconnect(_headless_draw_boundary)
	await settle()
	check(int(scene._combat_state["turn"]) > turn, "later player turn")
	check(before_positions != _positions(scene._combat_state), "an enemy moved")
	check(scene._controller_region == "board" and not scene._controller_hand_focused, "later turn starts on board")
	check(scene.board_view.navigation_snapshot() != before, "later turn re-framed")
	await _record("crowded_later", scene)
	await unmount(scene)

static func _headless_draw_boundary() -> void:
	RenderingServer.frame_post_draw.emit()

static func _positions(state: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for enemy: Dictionary in state.get("enemies", []):
		result[enemy["id"]] = enemy["pos"]
	return result

func _record(id: String, scene: Control) -> void:
	var viewport := scene.get_viewport() as SubViewport
	var board: Control = scene.board_view
	var nav: Dictionary = board.navigation_snapshot()
	_frames.append({
		"id": id, "png": id + ".png", "size": [viewport.size.x, viewport.size.y],
		"ui_scale": root.content_scale_factor, "turn": scene._combat_state["turn"],
		"zoom_ratio": float(nav["zoom"]) / board._default_navigation_zoom_for_viewport(),
		"pan": [nav["pan"].x, nav["pan"].y], "hand_focused": scene._controller_hand_focused,
	})
	print("FEL88 FRAME %s turn=%s zoom=%.5f pan=%s" % [id, scene._combat_state["turn"], nav["zoom"], nav["pan"]])
	if _headless: return
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	if check(image != null and image.get_size() == viewport.size, "PNG size for " + id):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_output))
		check(image.save_png(_output.path_join(id + ".png")) == OK, "save " + id)
