extends SceneTree
## Self-contained comparison probe. Copy this script and its UID into release.
## Both arms submit the approved Shatterstorm census through set_combat_state.

const Board = preload("res://scripts/combat_board_view.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/battlefield_rules/dispatcher.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Frames = preload("res://tests/runtime_frame_performance_benchmark.gd")
const REFERENCE := "/private/tmp/labyrinth_codex/fel-86/ref/01_isk_shatter.json"
const WINDOW := Vector2i(1920, 1080)
const SEED := 86
const BOARD_SIZE := 9
const HERO_HP := 24
const HAND_SIZE := 1
const SETTLE_FRAMES := 8
const SAMPLER_WARMUP_FRAMES := 2
const SAMPLE_FRAMES := 180
const HOVER_BLOCK_FRAMES := 30
const DEFAULT_OUTPUT := "user://probes/fel86"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		_fail("FEL86 real-time proof requires the native renderer")
		return
	Runtime.apply_from_environment()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(REFERENCE))
	if not data is Dictionary:
		_fail("FEL86 cannot read the approved Shatterstorm census")
		return
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	Settings.apply_settings(settings, root, false)
	root.size = WINDOW
	root.content_scale_size = WINDOW
	root.content_scale_factor = 1.0
	var board: Control = Board.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(board)
	var state: Dictionary = _state(data)
	var shown: Dictionary = _presentation(data, state)
	board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, shown)
	for frame: int in SETTLE_FRAMES: await RenderingServer.frame_post_draw
	var sampler := Frames.FrameSampler.new()
	root.add_child(sampler)
	sampler.measured_viewport_rid = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(sampler.measured_viewport_rid, true)
	for frame: int in SAMPLER_WARMUP_FRAMES: await RenderingServer.frame_post_draw
	while sampler.last_draw_tick_usec <= 0: await RenderingServer.frame_post_draw
	sampler.begin()
	for frame: int in SAMPLE_FRAMES:
		if frame % HOVER_BLOCK_FRAMES == 0:
			var next: Dictionary = shown.duplicate(false)
			next["isolated_enemy_actor_keys"] = ["enemy_1"] if (frame / HOVER_BLOCK_FRAMES) % 2 == 0 else []
			board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, next, true)
		await RenderingServer.frame_post_draw
	var result: Dictionary = sampler.finish()
	var times: Array = result["frame_interval_ms"].duplicate()
	if times.size() != SAMPLE_FRAMES:
		_fail("FEL86 expected %d sampled frames, got %d" % [SAMPLE_FRAMES, times.size()])
		return
	times.sort()
	var middle: int = times.size() / 2
	var median: float = (times[middle - 1] + times[middle]) * 0.5
	var p99: float = times[ceili(times.size() * 0.99) - 1]
	var maximum: float = times.back()
	var out: String = OS.get_environment("FEL86_OUTPUT")
	if out.is_empty(): out = DEFAULT_OUTPUT
	out = ProjectSettings.globalize_path(out)
	DirAccess.make_dir_recursive_absolute(out)
	var file := FileAccess.open(out.path_join("realtime.json"), FileAccess.WRITE)
	if file == null:
		_fail("FEL86 could not write the frame measurements")
		return
	file.store_string(JSON.stringify(result))
	file.close()
	var image: Image = root.get_texture().get_image()
	var capture: String = out.path_join("realtime_crowded.png")
	if image.get_size() != WINDOW or image.save_png(capture) != OK:
		_fail("FEL86 could not save the 1920x1080 real-time capture")
		return
	print("FEL86 REALTIME frames=%d median_ms=%.3f p99_ms=%.3f max_ms=%.3f" % [times.size(), median, p99, maximum])
	print(capture)
	quit()

func _state(data: Dictionary) -> Dictionary:
	var grid: Array
	for y: int in BOARD_SIZE:
		var row: Array[String]
		row.resize(BOARD_SIZE)
		row.fill("stone")
		grid.append(row)
	var enemies: Array[Dictionary]
	for unit: Dictionary in data["units"]:
		var definition: Dictionary = Data.enemy_def(unit["type"])
		var hp: int = definition["max_hp"]
		var intent: Dictionary = {}
		for option: Dictionary in definition["intents"]:
			if option["id"] == unit["intent"]: intent = option.duplicate(true)
		enemies.append({"id": int(unit["id"]), "type": unit["type"], "pos": _tile(unit["pos"]),
			"hp": hp, "max_hp": hp, "intent": intent})
	var room: Dictionary = {"name": "fel-86 proof", "coord": Vector2i.ZERO, "depth": 2, "type": "combat",
		"grid": grid, "player_start": _tile(data["player"]), "enemies": enemies, "terrain": [], "traps": [], "loot": []}
	var state: Dictionary = Combat.new().create_combat(SEED, room, {"hp": HERO_HP, "max_hp": HERO_HP,
		"deck_cards": ["quick_stab", "brace"], "skill_ids": [], "relics": [], "hand_size": HAND_SIZE})
	state.erase("umbra")
	var rule: Dictionary = Rules.instance_for(data["units"][0]["type"], 1)
	Rules.HalfHealth.replace_values(rule, rule["at_half_health"])
	state["battlefield_rule"] = rule
	return state

func _presentation(data: Dictionary, state: Dictionary) -> Dictionary:
	var hero: Vector2i = _tile(data["player"])
	var rows: Array[Dictionary]
	var beats: Array[Dictionary]
	var confirmed: Array[Dictionary]
	for reference: Dictionary in data["threats"]:
		var tiles: Array[Vector2i]
		for pair: Array in reference["tiles"]: tiles.append(_tile(pair))
		rows.append({"key": reference["key"], "alpha": reference["alpha"], "tiles": tiles,
			"rule_outline": reference["rule"], "area_announced": reference["announced"]})
		if reference["rule"]:
			beats.append({"rule": data["rule"], "source": state["battlefield_rule"]["source"], "tiles": tiles})
			if tiles.has(hero):
				confirmed.append({"key": "battlefield_rule", "tiles": [hero], "hero_hit": true, "rule_outline": true})
	# The release painter reads the reference rows directly. The candidate
	# painter consumes the equivalent receipt supplied in the same payload.
	var floor: Array = rows.duplicate()
	floor.append_array(confirmed)
	return {"reduced_motion": false, "isolated_enemy_actor_keys": [], "floor_threats": floor,
		"threats_at_rest": {"hero_tile": hero, "threats": rows, "battlefield_beat_fired": beats}}

func _tile(pair: Array) -> Vector2i:
	return Vector2i(int(pair[0]), int(pair[1]))

func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
