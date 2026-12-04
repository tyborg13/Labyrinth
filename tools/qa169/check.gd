extends SceneTree
## Replays the fel-72 Hooked Sweep fixture through the production board.
const Combat = preload("res://scripts/combat_engine.gd")
const Fixture = preload("res://tests/suites/en02_enemies_suite.gd")
const ForcePlayback = preload("res://scripts/forced_displacement_playback.gd")
const Guardian = preload("res://scripts/guardian_combat_rules.gd")
const Clock = preload("res://tests/helpers/presentation_test_clock.gd")
const Pacing = preload("res://scripts/combat_pacing.gd")
const Ground = preload("res://scripts/board_surface_rules.gd")
const Field = preload("res://scripts/board_pixel_surface_field.gd")
const Text = preload("res://scripts/floating_combat_text.gd")
const Run = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")

const SIZE := Vector2i(1920, 1080)
const RUN_SEED := 83
const REAVER := "ashen_reaver"
const SWEEP := "hooked_sweep"
const HERO_START := Vector2i(5, 5)
const REAVER_START := Vector2i(5, 4)
const HERO_REST := Vector2i(5, 6)
const SWEEP_TILE_COUNT := 6
const PUSH_CARD := "updraft"
const PUSH_MOVER := "enemy_1"
const PUSH_REST := Vector2i(5, 2)
const AIR_TRAP_DAMAGE := 3
const ICE_TRAP_DAMAGE := 3
const WAKE_ACTOR_ID := 2
const WAKE_ACTOR := "enemy_2"
const WAKE_START := PUSH_REST + Vector2i.LEFT
const SETUP_FRAMES := 3

var _engine := Combat.new()
var _scene: Control
var _board: Control
var _run_state: Dictionary
var _failures: int
var _sound_frames: Dictionary
var _capture_dir: String
var _baseline: bool

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_capture_dir = OS.get_environment("QA169_CAPTURE_DIR")
	_baseline = args.has("--baseline")
	var headless: bool = DisplayServer.get_name() == "headless"
	if not _capture_dir.is_empty() and headless:
		push_error("QA169 capture requires a windowed renderer")
		quit(1)
		return
	Settings.set_storage_path("user://qa169-settings.json")
	Store.set_storage_path("user://qa169-profile.json")
	Store.set_run_storage_path("user://qa169-run.save")
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = 1.0
	settings["reduced_motion"] = false
	Settings.save_settings(settings)
	Store.save_data(Store.default_data())
	root.mode = Window.MODE_WINDOWED
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_factor = 1.0
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	if not headless:
		var canvas := TextureRect.new()
		canvas.texture = viewport.get_texture()
		root.add_child(canvas)
	_scene = load("res://scenes/run_scene.tscn").instantiate()
	viewport.add_child(_scene)
	_board = _scene.get("board_view")
	_run_state = Run.new().create_new_run(RUN_SEED, Store.default_data())
	await _next_frame()
	_scene.get("_combat_pacing").free()
	_scene.set("_combat_pacing", Clock.install_pacing(_scene, Pacing))
	_scene.call("_ensure_sfx_bank")
	_scene.get("_sfx_bank").connect("cue_requested", _on_sound)
	await _hooked_sweep("hooked_sweep")
	if _capture_dir.is_empty():
		await _hooked_sweep("hooked_sweep_existing_fire")
		await _hooked_sweep("hooked_sweep_replaces_trap_ice")
		await _hooked_sweep("hooked_sweep_reduced", true)
		await _push(false)
		await _push(true)
		_remove_hit_ground()
	_scene.queue_free()
	await _next_frame()
	print("QA169 CHECK RESULT: %s failures=%d baseline=%s" % ["PASS" if _failures == 0 else "FAIL", _failures, _baseline])
	quit(0 if _failures == 0 else 1)

func _hooked_sweep(name: String, reduced: bool = false) -> void:
	var existing_fire: bool = name == "hooked_sweep_existing_fire"
	var ice_trap: bool = name == "hooked_sweep_replaces_trap_ice"
	var before: Dictionary = Fixture.fixture(_engine, REAVER)
	before["player"]["pos"] = HERO_START
	before["enemies"][0]["pos"] = REAVER_START
	before["room_element"] = "fire"
	before["enemies"][0]["intent"] = Guardian.commit(_engine, before, 0, Fixture.intent(REAVER, SWEEP))
	if existing_fire: Ground.place(before, HERO_REST, "fire")
	if ice_trap: before["traps"].append({"pos": HERO_REST, "element": "ice", "damage": ICE_TRAP_DAMAGE})
	var resolved: Dictionary = _engine.resolve_enemy_turn_with_steps(before, 0)
	var after: Dictionary = resolved["state"]
	var tiles: Array[Vector2i]
	for tile: Vector2i in Ground.tiles(after):
		if Ground.element_at(after, tile) == "fire": tiles.append(tile)
	if tiles.size() != SWEEP_TILE_COUNT or not tiles.has(HERO_REST) or after["player"]["pos"] != HERO_REST:
		_report(name, false, "wrong fixture footprint: %s landing=%s" % [tiles, after["player"]["pos"]])
		return
	await _show(before, reduced)
	var pacing: Node = _scene.get("_combat_pacing")
	pacing.call("begin_enemies")
	var completion: Dictionary = {"done": false}
	_play(func() -> void: await _scene.call("_animate_enemy_phase_steps", before.duplicate(true), resolved["steps"]), completion)
	var samples: Array[Dictionary] = await _sample(completion, "player", tiles, HERO_REST)
	pacing.call("end_scope")
	_scene.set("_animation_lock", false)
	if not _has_timeline(name, samples): return
	var first: Dictionary = samples[0]
	var rest_frame: int = _first_frame(samples, "rest")
	var fire_frame: int = _first_frame(samples, "fire_float")
	var first_missing: int = -1
	for row: Dictionary in samples:
		for tile: Vector2i in tiles:
			var expected: float = 0.0 if _baseline and not existing_fire and tile == HERO_REST and row["frame"] < rest_frame else 1.0
			if row["alpha"][tile] != expected and first_missing < 0: first_missing = row["frame"]
	var trap_frame: int = _first_frame(samples, "trap_event")
	var fire_sounds: Array = _sound_frames.get("surface.fire", [])
	var passed: bool = first_missing < 0 and fire_frame == (rest_frame if existing_fire else -1)
	passed = passed and trap_frame == (rest_frame if ice_trap else -1)
	passed = passed and fire_sounds == [rest_frame]
	if reduced: passed = passed and rest_frame == 1
	_report(name, passed, "contact=%d alpha=%s rest=%d first_fire_float=%d trap_event=%d fire_sounds=%s first_mismatch=%d" % [
		first["frame"], first["alpha"], rest_frame, fire_frame, trap_frame, fire_sounds, first_missing])

func _push(air_wake: bool) -> void:
	var before: Dictionary = Fixture.fixture(_engine, "warden")
	before["enemies"][0]["pos"] = REAVER_START
	if air_wake:
		before["traps"].append({"pos": PUSH_REST, "element": "air", "damage": AIR_TRAP_DAMAGE})
		before["enemies"].append(Fixture.enemy(WAKE_ACTOR_ID, WAKE_START, Fixture.FIXTURE_HELPER_HP, "warden"))
	else:
		Ground.place(before, PUSH_REST, "fire")
	await _show(before)
	var completion: Dictionary = {"done": false}
	var action: Array = _engine.card_play_actions(PUSH_CARD, before)
	var targets: Array[Vector2i] = [REAVER_START]
	_play(func() -> void: await _scene.call("_animate_player_card_resolution", before, PUSH_CARD, action, targets), completion)
	var tiles: Array[Vector2i] = [PUSH_REST]
	var samples: Array[Dictionary] = await _sample(completion, PUSH_MOVER, tiles, PUSH_REST)
	_scene.set("_animation_lock", false)
	var name: String = "slider_enters_air_wake" if air_wake else "push_existing_fire"
	if not _has_timeline(name, samples): return
	var rest_frame: int = _first_frame(samples, "rest")
	var fire_frame: int = _first_frame(samples, "fire_float")
	var trap_frame: int = _first_frame(samples, "trap_event")
	var trap_float: int = _first_frame(samples, "forced_float")
	var wake_start: int = _first_frame(samples, "wake_start")
	var ground_ok: bool = true
	for row: Dictionary in samples:
		var at_rest: bool = row["frame"] >= rest_frame
		ground_ok = ground_ok and row["alpha"][PUSH_REST] == (0.0 if air_wake else 1.0)
		ground_ok = ground_ok and row["trap_present"] == (air_wake and not at_rest)
	var timing_ok: bool = trap_frame == rest_frame and trap_float == rest_frame and wake_start == rest_frame if air_wake else fire_frame == rest_frame
	var sounds: Array = _sound_frames.get("trap.trigger" if air_wake else "surface.fire", [])
	_report(name, ground_ok and timing_ok and sounds == [rest_frame] and samples.back()["pos"] == PUSH_REST,
		"ground_ok=%s rest=%d first_fire_float=%d trap_event=%d trap_float=%d wake_start=%d sounds=%s pos=%s" % [
			ground_ok, rest_frame, fire_frame, trap_frame, trap_float, wake_start, sounds, samples.back()["pos"]])

func _remove_hit_ground() -> void:
	# Model the existing journal format for a direct hit that clears its landing tile.
	var before: Dictionary = Fixture.fixture(_engine, "warden")
	before["enemies"][0]["pos"] = REAVER_START
	Ground.place(before, PUSH_REST, "ice")
	var after: Dictionary = before.duplicate(true)
	after["enemies"][0]["pos"] = PUSH_REST
	Ground.remove(after, PUSH_REST, "ice", "clear", {"source_kind": "direct_attack"})
	var events: Array = _scene.call("_surface_events_between", before, after)
	var slide: RefCounted = ForcePlayback.build(_scene, before, after, {"kind": "push"}, events)
	var cleared: bool = slide != null and Ground.element_at(slide.source_state, PUSH_REST).is_empty()
	_report("direct_hit_removes_ice", cleared, "cleared_at_contact=%s" % cleared)

func _show(before: Dictionary, reduced: bool = false) -> void:
	var display: Dictionary = _run_state.duplicate(true)
	display["mode"] = "combat"
	display["combat_state"] = before.duplicate(true)
	_scene.call("_load_run_state", display)
	_scene.call("_close_dialogue")
	var settings: Dictionary = _scene.get("_settings").duplicate(true)
	settings["reduced_motion"] = reduced
	_scene.set("_settings", settings)
	_scene.call("_render_board_state", before, {})
	for index: int in SETUP_FRAMES: await _next_frame()
	_sound_frames.clear()
	_scene.set("_animation_lock", true)

func _on_sound(cue_id: String, _result: String) -> void:
	if cue_id not in ["surface.fire", "trap.trigger"]: return
	var slide: RefCounted = _scene.get("_forced_slide")
	_sound_frames.get_or_add(cue_id, []).append(slide.frame if slide != null and slide.started else -1)

func _play(play: Callable, completion: Dictionary) -> void:
	await play.call()
	completion["done"] = true

func _next_frame() -> void:
	if DisplayServer.get_name() == "headless":
		await process_frame
		RenderingServer.frame_post_draw.emit()
	else:
		await RenderingServer.frame_post_draw

func _sample(completion: Dictionary, mover: String, tiles: Array[Vector2i], center: Vector2i) -> Array[Dictionary]:
	var samples: Array[Dictionary]
	var captured_rest: bool
	while not completion["done"]:
		await _next_frame()
		var shown: Dictionary = _board.get("presentation")
		if not shown.get("forced_slide_actors", []).has(mover): continue
		var sample: Vector3i = _scene.get("_forced_slide_submission_sample")
		var resting: bool = shown.get("forced_resting_actors", []).has(mover)
		var state: Dictionary = _board.get("combat_state")
		var forced_float: bool = false
		var fire_float: bool = false
		for entry: Dictionary in shown.get("floating_texts", []):
			if entry.get("unit_anchor_key") != mover or not entry.get("forced_feedback", false) or not Text.is_damage_entry(entry): continue
			if float(entry.get("alpha", 1.0)) <= 0.0: continue
			forced_float = true
			if entry.get("icon") == "surface_fire": fire_float = true
		var alpha: Dictionary
		for tile: Vector2i in tiles: alpha[tile] = _fire_alpha(tile)
		var unit: Dictionary = state["player"] if mover == "player" else state["enemies"][0]
		samples.append({"frame": sample.x, "rest": resting, "alpha": alpha, "pos": unit["pos"],
			"fire_float": fire_float, "forced_float": forced_float,
			"trap_present": state.get("traps", []).any(func(trap: Dictionary) -> bool: return trap.get("pos") == center),
			"trap_event": shown.get("forced_feedback_events", []).any(func(event: Dictionary) -> bool: return event.get("kind") == "trap_triggered" and event.get("tile") == center),
			"wake_start": shown.get("displacement_starts", []).has(WAKE_ACTOR)})
		if not _capture_dir.is_empty():
			if samples.size() == 1: _capture("contact.png")
			if resting and not captured_rest:
				_capture("rest.png")
				captured_rest = true
	return samples

func _fire_alpha(tile: Vector2i) -> float:
	var ground: Node2D = _board.get("_pixel_ground")
	if not is_instance_valid(ground) or not ground.is_visible_in_tree(): return 0.0
	var floor: ColorRect = ground.get("_floor")
	var flags: int = ground.field.tiles.get(tile, 0)
	return floor.modulate.a if is_instance_valid(floor) and floor.is_visible_in_tree() and Field.tile_kind(flags, Field.ELEMENT_IDS["fire"]) else 0.0

func _capture(name: String) -> void:
	var path: String = _capture_dir.path_join(name)
	var image: Image = root.get_texture().get_image()
	if image == null or image.get_size() != SIZE or image.save_png(path) != OK:
		_report(name, false, "could not save " + path)
	else:
		print(path)

func _has_timeline(name: String, samples: Array[Dictionary]) -> bool:
	if not samples.is_empty() and samples[0]["frame"] == 0 and _first_frame(samples, "rest") > 0: return true
	_report(name, false, "missing first contact or rest submission: %s" % [samples])
	return false

func _first_frame(samples: Array[Dictionary], flag: String) -> int:
	for row: Dictionary in samples:
		if row[flag]: return row["frame"]
	return -1

func _report(name: String, passed: bool, detail: String) -> void:
	if not passed: _failures += 1
	print("QA169 %s %s %s" % ["PASS" if passed else "FAIL", name, detail])
