extends SceneTree
## Compare the fallback Lob playback clock after the first contact.

const Combat = preload("res://scripts/combat_engine.gd")
const Mortar = preload("res://tests/suites/en04_enemies_suite.gd")
const Presentation = preload("res://scripts/maquette_cutout_runtime/presentation.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Run = preload("res://scripts/run_engine.gd")
const Seed := 83
const Size := Vector2i(1920, 1080)
const WaitMsec := 18000
const NearStart := 0.30
const NearEnd := 0.95

var _clock_finished: bool
var _native: bool
var _output: String

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_native = DisplayServer.get_name() != "headless"
	_output = OS.get_environment("QA163_OUTPUT")
	if not _native:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	else:
		root.size = Size
		root.content_scale_size = Size
		root.content_scale_factor = 1.0
	Settings.set_storage_path("user://qa163-tail-settings.json")
	Store.set_storage_path("user://qa163-tail-profile.json")
	Store.set_run_storage_path("user://qa163-tail-run.save")
	if _native:
		var settings: Dictionary = Settings.default_settings()
		settings["ui_scale"] = 1.0
		settings["display_mode"] = Settings.DISPLAY_WINDOWED
		Settings.save_settings(settings)
	_run.call_deferred()

func _run() -> void:
	var engine := Combat.new()
	var runner := Run.new()
	var battle: Dictionary = Mortar.fixture(engine, "slag_mortar")
	battle["enemies"][0]["intent"] = Mortar.intent("slag_mortar", "lob_slag")
	battle = engine.resolve_enemy_turn_with_steps(battle, 0)["state"]
	var next: Dictionary = engine.resolve_enemy_turn_with_steps(battle, 0)
	var run: Dictionary = runner.create_new_run(Seed, Store.default_data())
	run["mode"] = "combat"
	run["current_room_layout"] = runner._room_layout_from_combat_state(battle)
	run["combat_state"] = battle
	var scene: Node = load("res://scenes/run_scene.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	scene.call("_load_run_state", run)
	scene.call("_close_dialogue")
	await process_frame
	scene.set("_animation_lock", true)
	var config: Dictionary = Presentation.integration_for("slag_mortar")
	var adapter: Variant = config.get("action_adapter")
	config.erase("action_adapter")
	_play(scene, battle, next)
	var deadline: int = Time.get_ticks_msec() + WaitMsec
	var last: float = -1.0
	var starts: int = 0
	var ends: int = 0
	var restarted: bool = false
	var frames: int = 0
	while not _clock_finished and Time.get_ticks_msec() < deadline:
		await process_frame
		if _native: await RenderingServer.frame_post_draw
		var board: Control = scene.get("board_view")
		var shown: Dictionary = board.get("presentation")
		if shown.get("effect", {}).get("en04_mechanic") != "lob_land": continue
		var phase: float = float(shown.get("effect_progress", -1.0))
		if phase < 0.0: continue
		if phase <= NearStart and (last < 0.0 or last > NearStart):
			starts += 1
			if _native: _capture(starts)
			if last >= NearEnd: restarted = true
		if phase >= NearEnd and last < NearEnd: ends += 1
		if phase < last and restarted:
			print("QA163 LOB TAIL clock reset last=%.4f next=%.4f frame=%d" % [last, phase, frames])
		last = phase
		frames += 1
	if adapter != null: config["action_adapter"] = adapter
	print("QA163 LOB TAIL complete=%s starts=%d ends=%d restarted=%s sampled=%d" % [
		_clock_finished, starts, ends, restarted, frames])
	current_scene = null
	scene.queue_free()
	await process_frame
	quit(0 if _clock_finished and ends > 0 else 1)

func _play(scene: Node, battle: Dictionary, resolved: Dictionary) -> void:
	var pacing: Node = scene.get("_combat_pacing")
	pacing.call("begin_enemies")
	await scene.call("_animate_enemy_phase_steps", battle.duplicate(true), resolved["steps"], resolved["state"])
	pacing.call("end_scope")
	_clock_finished = true

func _capture(arc: int) -> void:
	if _output.is_empty(): return
	var path: String = _output.path_join("fallback-lob-arc-%d.png" % arc)
	var image: Image = root.get_texture().get_image()
	if image == null or image.get_size() != Size or image.save_png(path) != OK:
		push_error("QA163 could not save " + path)
	else:
		print(path)
