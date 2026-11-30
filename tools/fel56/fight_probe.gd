extends "res://spec/peer_benchmark/director_tools/real_fight_clip_probe.gd"
## Use the director's seeded combat fixture and Pass inputs with a read-only RunScene observer.

const ObserveScene = preload("observe_scene.gd")
const ROUND_COUNT: int = 3
const ROUND_TIMEOUT_MS: int = 25000
const PROOF_ARGS: PackedStringArray = [
	"--seed", "83", "--biome", "vyraketh",
	"--enemy-types", "ember_tick,cinder_ooze,slag_mortar,ash_hound,ashen_reaver",
	"--enemy-positions", "3:2,2:3,5:3,4:4,6:2", "--player-position", "3:6",
]
const EXPECTED_TITLE: String = "Slag Mortar: Lob Slag"
const LOB_PHASES: PackedStringArray = ["lob_slag", "slag_lands"]
const PROOF_OUTPUT: String = "user://probes/fel56"

var _scene: ObserveScene
var _captures: Dictionary = {}

func _capture_run() -> void:
	_options = _parse_capture_args(PROOF_ARGS)
	if _failed: return
	_validate_only = DisplayServer.get_name() == "headless"
	if _validate_only:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	var progression: Dictionary = _build_progression()
	for prompt: String in CaptureTutorial.prompt_ids():
		progression = CaptureTutorial.resolve_progression(progression, prompt)
	var run: Dictionary = _build_run_state("combat", progression)
	if _failed: return
	_check_positions(run.get("combat_state", {}))
	var settings: Dictionary = CaptureSettings.default_settings()
	settings["display_mode"] = CaptureSettings.DISPLAY_WINDOWED
	settings["ui_scale"] = 1.0
	_check(ProgressionStore.save_data(progression), "Save isolated progression")
	_check(ProgressionStore.save_run_state(run), "Save isolated combat fixture")
	_check(CaptureSettings.save_settings(settings), "Save isolated 100% UI settings")
	CaptureSettings.apply_settings(settings, root, false)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = FRAME_SIZE
	root.content_scale_factor = 1.0
	root.size = FRAME_SIZE
	_check(root.size == FRAME_SIZE and is_equal_approx(root.content_scale_factor, 1.0), "Proof uses a 1920×1080 viewport at 100%")
	_capture_output = PROOF_OUTPUT
	if not _prepare_output() or not _capture_errors.is_empty():
		await _capture_finish()
		return
	root.set_meta("labyrinth_resume_saved_run", true)
	var instance: Control = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	instance.set_script(ObserveScene)
	_scene = instance as ObserveScene
	if not _validate_only: _scene.capture_intent = _capture_title
	_capture_scene = _scene
	root.add_child(_scene)
	current_scene = _scene
	_capture_board = _scene.get("board_view")
	await _settle_capture()
	var completed_rounds: int = 0
	for round_index: int in range(1, ROUND_COUNT + 1):
		if not _capture_errors.is_empty(): break
		_scene.round_index = round_index
		_scene.call("_on_pass_turn_pressed")
		_check(bool(_scene.get("_animation_lock")), "Production Pass starts round %d" % round_index)
		var deadline: int = Time.get_ticks_msec() + ROUND_TIMEOUT_MS
		while bool(_scene.get("_animation_lock")) and Time.get_ticks_msec() < deadline:
			await process_frame
		_check(not bool(_scene.get("_animation_lock")), "Round %d returns input within the deadline" % round_index)
		if _capture_errors.is_empty(): completed_rounds += 1
	_check(_scene.intent_count == _scene.titles.size(), "Log one live ActionBanner title per enemy intent step")
	_check(_scene.titles.all(func(row: Dictionary) -> bool: return not str(row["intent"]).is_empty() and not str(row["actor"]).is_empty()), "Resolve actor type and intent ID for every title")
	var mismatches: int = 0
	for intent: String in LOB_PHASES:
		var rows: Array[Dictionary] = _scene.titles.filter(func(row: Dictionary) -> bool: return row["actor"] == ObserveScene.MORTAR and row["intent"] == intent)
		_check(rows.any(func(row: Dictionary) -> bool: return not row["geometry"].is_empty()), "Live %s intent carries committed lob geometry" % intent)
		for row: Dictionary in rows:
			if row["title"] != EXPECTED_TITLE: mismatches += 1
		if not _validate_only: _check(_captures.has(intent), "Saved native frame for " + intent)
	var path: String = _capture_output.path_join("fight.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "Open the fight report")
	if file != null:
		file.store_string(JSON.stringify({
			"rounds": completed_rounds, "titles": _scene.titles, "mortar_steps": _scene.mortar_steps,
			"mismatches": mismatches, "errors": _capture_errors, "captures": _captures,
		}, "\t"))
		file.close()
		print("FEL56 REPORT " + ProjectSettings.globalize_path(path))
	print("FEL56 REGRESSION %s rounds=%d intents=%d mismatches=%d" % [
		"PASS" if mismatches == 0 and _capture_errors.is_empty() else "FAIL",
		completed_rounds, _scene.titles.size(), mismatches,
	])
	if mismatches > 0: _check(false, "Live lob titles must use the shared move title")
	await _capture_finish()

func _capture_title(intent: String, title: String) -> void:
	if intent not in LOB_PHASES or _captures.has(intent): return
	await RenderingServer.frame_post_draw
	if _captures.has(intent) or not _scene.action_banner.is_visible_in_tree() or _scene.action_banner.text != title:
		return
	var image: Image = root.get_texture().get_image()
	var path: String = _capture_output.path_join(intent + "_1920x1080.png")
	_check(image.get_size() == FRAME_SIZE and image.save_png(path) == OK, "Save exact-size native frame for " + intent)
	_captures[intent] = ProjectSettings.globalize_path(path)
	print(_captures[intent])
