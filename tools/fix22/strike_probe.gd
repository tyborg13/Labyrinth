extends "res://tools/inspection_fixture.gd"
## Play a saved fight through RunScene's resume and Pass paths.

const Settings = preload("res://scripts/settings_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Biomes = preload("res://scripts/biome_library.gd")
const Points = preload("res://scripts/enemy_strike_points.gd")
const Trail = preload("res://scripts/strike_trail_fx.gd")
const Witness = preload("res://tools/fix22/trail_witness.gd")
const PathUtils = preload("res://scripts/path_utils.gd")
const SIZE := Vector2i(1920, 1080)
const SEED := 83
const PLAYER_TILE := Vector2i(4, 4)
const ENEMY_TILE := Vector2i(4, 3)
const ENEMY_TURN_TIME := 1
const READY_TIMEOUT_MS := 20000
const TURN_TIMEOUT_MS := 12000
const READY_FRAMES := 8
const REPLAY_STALL_MS := 350
const REPLAY_TRIGGER := 0.20
const ACOLYTE := {"enemy": "veilbound_acolyte", "intent": "closing_shade"}
const CONTROL := {"enemy": "warden", "intent": "marching_blow"}

var _scene: Node
var _board: Control
var _headless: bool

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	if ParallelRuntime.current_namespace().is_empty():
		_fail("Run the strike probe in an isolated task namespace.")
		return
	_headless = DisplayServer.get_name() == "headless"
	if _headless:
		# The dummy renderer does not emit the draw boundary awaited by Pass.
		process_frame.connect(_headless_draw_boundary)
	var replay: bool = "--replay" in OS.get_cmdline_user_args()
	var output: String = OS.get_environment("FIX22_OUTPUT")
	if output.is_empty(): output = ProjectSettings.globalize_path("user://probes/fix22")
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		_fail("Could not create the proof directory.")
		return
	var cases: Array[Dictionary] = [ACOLYTE]
	if not replay: cases.append(CONTROL)
	var fights: Dictionary = {}
	var passed: bool = true
	for fixture: Dictionary in cases:
		var enemy: String = fixture["enemy"]
		var intent: String = fixture["intent"]
		if not await _open_fight(enemy, intent):
			_fail("Could not resume the saved %s fight." % enemy)
			return
		var witness := Witness.new()
		var fight_ok: bool = await _observe_turn(intent, replay, witness)
		if not replay: fight_ok = witness.has_all_stages(enemy) and fight_ok
		if not _headless: fight_ok = witness.save_images(output, enemy) and fight_ok
		fights[enemy] = {"intent": intent, "stages": witness.selected, "frames": witness.frames, "completed": fight_ok}
		passed = passed and fight_ok
		_scene.queue_free()
		await process_frame
	var report: FileAccess = FileAccess.open(output.path_join("fight_frames.json"), FileAccess.WRITE)
	if report == null:
		_fail("Could not write the frame report.")
		return
	report.store_string(JSON.stringify({"display_driver": DisplayServer.get_name(), "size": [SIZE.x, SIZE.y], "ui_scale": 1.0,
		"forced_replay": replay, "fights": fights}, "\t"))
	report.close()
	print(output)
	print("FIX22 REAL FIGHT: %s (%d fight(s))" % ["PASS" if passed else "FAIL", cases.size()])
	quit(0 if passed else 1)

func _headless_draw_boundary() -> void:
	RenderingServer.frame_post_draw.emit()

func _open_fight(enemy: String, intent: String) -> bool:
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = 1.0
	settings["reduced_motion"] = false
	if not Settings.save_settings(settings): return false
	Settings.apply_settings(settings, root, false)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = SIZE
	root.size = SIZE
	Biomes.set_inspection_override("noctyrax")
	_options = {"scenario": "combat", "seed": SEED, "enemy_types": enemy, "enemy_positions": _coord(ENEMY_TILE),
		"enemy_intents": intent, "player_position": _coord(PLAYER_TILE), "hand": "brace", "umbra_stage": "clear"}
	var progression: Dictionary = _build_progression()
	for prompt: String in Tutorial.prompt_ids():
		progression = Tutorial.resolve_progression(progression, prompt)
	var run: Dictionary = _build_run_state("combat", progression)
	if _failed: return false
	var tiles: Array[Vector2i] = [PLAYER_TILE, ENEMY_TILE]
	var battle: Dictionary = _clear_fixture_occupant_tiles(run["combat_state"], tiles)
	for tile: Vector2i in tiles:
		if not PathUtils.is_passable(battle["grid"], tile): battle["grid"][tile.y][tile.x] = "stone"
	for entry: Dictionary in battle["turn_queue"]:
		if int(entry.get("enemy_id", -1)) == 1: entry["time"] = ENEMY_TURN_TIME
	run["combat_state"] = battle
	if not ProgressionStore.save_data(progression) or not ProgressionStore.save_run_state(run):
		return false
	root.set_meta("labyrinth_resume_saved_run", true)
	_scene = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	root.add_child(_scene)
	current_scene = _scene
	_board = _scene.get("board_view")
	var deadline: int = Time.get_ticks_msec() + READY_TIMEOUT_MS
	var stable: int = 0
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var state: Dictionary = _scene.get("_combat_state")
		var ready: bool = _scene.call("initial_presentation_is_ready") and _combat_engine.is_player_turn(state)
		ready = ready and not bool(_scene.get("_animation_lock")) and not bool(_scene.get("_dialogue_active"))
		ready = ready and int(_scene.get("_animating_hand_card_index")) < 0
		stable = stable + 1 if ready else 0
		if stable >= READY_FRAMES: return true
	print("FIX22 READY TIMEOUT: installed=%s ready=%s lock=%s mode=%s" % [_scene.has_installed_run(),
		_scene.initial_presentation_is_ready(), _scene.get("_animation_lock"), _scene.get("_run_state").get("mode")])
	return false

func _observe_turn(intent: String, replay: bool, witness: RefCounted) -> bool:
	_scene.call("_on_pass_turn_pressed")
	var deadline: int = Time.get_ticks_msec() + TURN_TIMEOUT_MS
	var previous: float = -1.0
	var crossed: bool = false
	var stalled: bool = false
	var last_effect: Dictionary
	while Time.get_ticks_msec() < deadline:
		await (process_frame if _headless else RenderingServer.frame_post_draw)
		var shown: Dictionary = _board.get("presentation")
		var effect: Dictionary = shown.get("effect", {})
		if not effect.is_empty(): last_effect = effect
		if effect.get("actor_key") == "enemy_1" and effect.get("intent_id") == intent and effect.get("kind") == "melee":
			var progress: float = shown.get("effect_progress", 0.0)
			var contact: float = Points.contact(effect)
			var peak: float = Trail.sampled_contact(contact, shown["effect_frame_count"])
			witness.observe(_board, effect, progress, not _headless)
			if previous < contact and progress >= contact:
				crossed = not replay or (stalled and progress > peak)
				print("FIX22 CONTACT %s: previous=%.6f progress=%.6f contact=%.6f peak=%.6f" % [intent, previous, progress, contact, peak])
			if replay and not stalled and progress >= REPLAY_TRIGGER and progress < contact:
				stalled = true
				print("FIX22 STALL %s: progress=%.6f" % [intent, progress])
				OS.delay_msec(REPLAY_STALL_MS)
			previous = progress
		if not bool(_scene.get("_animation_lock")):
			if not crossed: print("FIX22 MISSING CONTACT %s: last effect=%s" % [intent, last_effect])
			if not replay: return crossed
			for row: Dictionary in witness.frames:
				if row["sample_builds"] > 0 and row.get("sample_on_hand", false) and is_equal_approx(row["visual_progress"], Trail.CONTACT):
					print("FIX22 AUTHORED REPLAY: contact sample built and aligned to strike_hand")
					return crossed
			return false
	return false

static func _coord(tile: Vector2i) -> String:
	return "%d:%d" % [tile.x, tile.y]
