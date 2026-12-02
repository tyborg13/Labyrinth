extends SceneTree

const Combat = preload("res://scripts/combat_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const Fixtures = preload("res://tests/suites/en03_enemies_suite.gd")
const Float = preload("res://scripts/floating_combat_text.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Progression = preload("res://scripts/progression_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const SurfaceCards = preload("res://scripts/surface_card_rules.gd")
const Reflect = preload("res://scripts/enemy_mechanics/reflect.gd")
const Typed = preload("res://scripts/typed_arrays.gd")
const HERO_TILE := Vector2i(4, 4)
const EAST_TILE := Vector2i(5, 4)
const WEST_TILE := Vector2i(3, 4)
const SURVIVOR_TILE := Vector2i(6, 6)
const ILLUSION_START := Vector2i(3, 3)
const AIR_TRAP_TILE := Vector2i(4, 3)
const AIR_TRAP_VICTIM := Vector2i(5, 3)
const ECLIPSE_VICTIM := Vector2i(6, 4)
const REFLECT_MIRROR := Vector2i(4, 2)
const REFLECT_ILLUSION := Vector2i(5, 5)
const REFLECT_VICTIM := Vector2i(5, 6)
const VISIBILITY_SAMPLE_FRAMES: int = 3
const TEST_ENEMY_HEALTH: int = 1
const TEST_FREEZE_TURNS: int = 3
const TEST_RUN_SEED: int = 94301
const CASE_TIMEOUT_MSEC: int = 12000
const SAMPLE_TOLERANCE_SECONDS: float = 0.06
const UI_SIZE := Vector2i(1920, 1080)

class ObservedScene extends "res://scripts/run_scene.gd":
	var pulses: Array[Dictionary]
	var first_entries: Dictionary = {}
	var reduced: bool = false
	var watch_next_submission: bool = false
	var next_submitted_chip: Dictionary
	var meteor_contact_frame: int = -1
	var visibility_tile := Vector2i(-1, -1)
	var visibility_samples: Array[Dictionary]

	func _reduced_motion_enabled() -> bool:
		return reduced

	func _animate_card_play_reward(displayed: int, gained: int = -1) -> void:
		pulses.append({"frame": Engine.get_process_frames(), "gain": gained})
		await super._animate_card_play_reward(displayed, gained)

	func _process(delta: float) -> void:
		super._process(delta)
		if visibility_tile.x < 0 or not is_instance_valid(board_view): return
		visibility_samples.append({"visible": board_view._board_tile_is_visible_to_player(visibility_tile), "chip": reward_on_board(visibility_tile)})

	func _render_board_state(state: Dictionary, shown: Dictionary, stable: bool = false) -> void:
		super._render_board_state(state, shown, stable)
		if meteor_contact_frame < 0 and shown.get("effect", {}).get("action_type") == "cinder_marks":
			var victim: Dictionary = _combat_engine._surface_actor(state, "enemy", 1)
			if not victim.is_empty() and int(victim["hp"]) == 0:
				meteor_contact_frame = Engine.get_process_frames()
		_observe_board()

	func _refresh_stage_view_with_state(state: Dictionary = {}, handoff: Dictionary = {}, focus_refresh: bool = false) -> void:
		super._refresh_stage_view_with_state(state, handoff, focus_refresh)
		if is_instance_valid(board_view): _observe_board()

	func _observe_board() -> void:
		if watch_next_submission:
			watch_next_submission = false
			next_submitted_chip = reward_on_board()
		for entry: Dictionary in reward_entries():
			first_entries.get_or_add(entry["screen_layout_key"], {"frame": Engine.get_process_frames(), "entry": entry})

	func reward_entries() -> Array[Dictionary]:
		var entries: Array[Dictionary]
		# Sample the inputs to the retained floating-text painter on both revisions.
		for popup: Dictionary in board_view._floating_text_screen_layout(board_view.get_theme_default_font()):
			var entry: Dictionary = popup["entry"]
			if entry.get("resource_kind") == "card_play": entries.append(entry)
		return entries

	func reward_on_board(tile: Vector2i = Vector2i(-1, -1)) -> Dictionary:
		for entry: Dictionary in reward_entries():
			if tile.x < 0 or entry["tile"] == tile: return entry
		return {}

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	if OS.get_cmdline_user_args().has("--focused-suites"):
		call_deferred("_run_focused_suites")
		return
	if OS.get_cmdline_user_args().has("--floating-text"):
		call_deferred("_run_floating_text_suite")
		return
	if OS.get_cmdline_user_args().has("--reward-rules"):
		call_deferred("_run_reward_rules")
		return
	root.size = UI_SIZE
	root.content_scale_size = UI_SIZE
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	call_deferred("_run")

var _failures: Array[String]

func _run() -> void:
	print("FEL74 MODE: %s" % ("7c2bce92f baseline" if OS.get_cmdline_user_args().has("--baseline") else "working tree"))
	var instance: Node = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	instance.set_script(ObservedScene)
	var scene := instance as ObservedScene
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	scene.set("_settings", settings)
	await _check_defeat(scene, "a single defeat", "quick_stab", [EAST_TILE], false)
	await _check_defeat(scene, "b two defeats in one impact", "whirlwind_slash", [EAST_TILE, WEST_TILE], false)
	await _check_defeat(scene, "c summoned enemy grants zero", "quick_stab", [EAST_TILE], true)
	await _check_existing_gains(scene)
	await _check_concealed_defeat(scene)
	await _check_companion_lifetime(scene, false)
	await _check_companion_lifetime(scene, true)
	await _check_load_clears_reward(scene)
	await _check_meteorfall_defeat(scene, false)
	await _check_illusion_trap_defeat(scene)
	await _check_refraction_defeat(scene)
	await _check_meteorfall_defeat(scene, true)
	await _check_eclipse_landing(scene)
	await _check_eclipse_concealment(scene)
	scene.reduced = true
	await _check_defeat(scene, "reduced motion", "quick_stab", [EAST_TILE], false)
	scene.queue_free()
	for frame: int in range(2): await process_frame
	_finish()

func _check_defeat(scene: ObservedScene, label: String, card_id: String, tiles: Array, summoned: bool) -> void:
	var failures_before: int = _failures.size()
	var foes: Array[Dictionary]
	for tile: Vector2i in tiles:
		foes.append(Fixtures.enemy("crawler", foes.size() + 1, tile))
	foes.append(Fixtures.enemy("crawler", foes.size() + 1, SURVIVOR_TILE))
	var before: Dictionary = Fixtures.state(foes, HERO_TILE)
	for index: int in tiles.size():
		before["enemies"][index]["hp"] = TEST_ENEMY_HEALTH
		before["enemies"][index]["summoned"] = summoned
	var action: Dictionary = Data.card_def(card_id)["actions"][0]
	var target: Vector2i = EAST_TILE if action["type"] == "melee" else HERO_TILE
	var after: Dictionary = Combat.new().apply_player_action(before, action, target)
	var rewards: Array = after.get("death_rewards", [])
	var expected: Dictionary = {}
	for reward: Dictionary in rewards:
		_expect(tiles.has(reward["tile"]) and reward["card_plays"] == (0 if summoned else 1), label + " forms the expected engine reward")
		if not summoned: expected[reward["tile"]] = reward["card_plays"]
	_expect(rewards.size() == tiles.size(), label + " actually defeats the specified enemies")
	await _load_fight(scene, before)
	scene._settled_playback_combat_state = after
	scene._begin_player_popup_timeline()
	# The action-step dispatcher opens both the real meter pulse and the real
	# defeat presentation. Record their frames at the board submission boundary.
	await scene._animate_player_action_step(before, after, card_id, action, target)
	await scene._finish_player_popup_timeline(after)
	_expect(scene.pulses.size() == (0 if summoned else 1), label + " preserves the aggregate meter pulse")
	if not scene.pulses.is_empty():
		_expect(scene.pulses[0]["gain"] == expected.size(), label + " pulses with the sum of the rewards")
	_check_entries(scene, expected, label)
	_report(label, failures_before)

func _check_existing_gains(scene: ObservedScene) -> void:
	var failures_before: int = _failures.size()
	var before: Dictionary = Fixtures.state([Fixtures.enemy("crawler", 1, SURVIVOR_TILE)], HERO_TILE)
	var action: Dictionary = Data.card_def("crank_reload")["actions"][1]
	var after: Dictionary = Combat.new().apply_player_action(before, action)
	await _load_fight(scene, before)
	scene._begin_player_popup_timeline()
	await scene._animate_player_action_step(before, after, "crank_reload", action, Vector2i(-1, -1))
	await scene._finish_player_popup_timeline(after)
	_expect(scene.pulses.size() == 1, "card action still starts the meter pulse")
	_check_entries(scene, {HERO_TILE: 1}, "card action")
	scene.pulses.clear()
	scene.first_entries.clear()
	var suite = preload("res://tests/suites/summon_card_play_suite.gd")
	before = suite.fixture()
	after = suite.resolved(before)
	var step: Dictionary = Combat.new()._enemy_action_step(before, after, 0, suite.action(before))
	await preload("res://scripts/summon_card_play_rules.gd").present(scene, after, step)
	_check_entries(scene, {after["player"]["pos"]: 1}, "summon action")
	_expect(scene.pulses.is_empty(), "summon action still banks the gain for next turn")
	_report("d existing card and summon gains", failures_before)

func _load_fight(scene: ObservedScene, battle: Dictionary, resume: bool = false) -> void:
	var progression: Dictionary = Progression.default_data()
	for prompt: String in Tutorial.prompt_ids():
		progression = Tutorial.resolve_progression(progression, prompt)
	var run: Dictionary = scene._run_engine.create_new_run(TEST_RUN_SEED, progression)
	run["mode"] = "combat"
	run["current_room"] = battle["room_coord"]
	var layout: Dictionary = Fixtures.layout(battle["enemies"], HERO_TILE)
	layout["grid"] = battle["grid"]
	layout["traps"] = battle["traps"]
	run["current_room_layout"] = layout
	run["combat_state"] = battle
	if resume: run["pending_combat_checkpoints"] = [scene._enemy_phase_continuation_checkpoint()]
	scene._load_run_state(run)
	scene._close_dialogue()
	scene.pulses.clear()
	scene.first_entries.clear()
	await process_frame

func _fight(enemy_tile: Vector2i = EAST_TILE) -> Dictionary:
	var state: Dictionary = Fixtures.state([Fixtures.enemy("crawler", 1, enemy_tile), Fixtures.enemy("crawler", 2, SURVIVOR_TILE)], HERO_TILE)
	state["enemies"][0]["hp"] = TEST_ENEMY_HEALTH
	for enemy: Dictionary in state["enemies"]: enemy["freeze"] = TEST_FREEZE_TURNS
	state["deck"]["hand"] = preload("res://scripts/typed_arrays.gd").strings(["quick_stab"])
	return state

func _check_companion_lifetime(scene: ObservedScene, pass_mid_chip: bool) -> void:
	var failures_before: int = _failures.size()
	var label: String = "Pass during chip" if pass_mid_chip else "idle chip lifetime"
	var battle: Dictionary = _fight()
	await _load_fight(scene, battle)
	await scene._on_card_pressed(0)
	scene._on_board_tile_clicked(EAST_TILE)
	var deadline: int = Time.get_ticks_msec() + CASE_TIMEOUT_MSEC
	while (scene._animation_lock or scene.reward_on_board().is_empty()) and Time.get_ticks_msec() < deadline:
		await process_frame
	var initial: Dictionary = scene.reward_on_board()
	_expect(not initial.is_empty() and not scene._animation_lock, label + " releases input while the chip is visible")
	if initial.is_empty():
		_report(label, failures_before)
		return
	var id: String = initial["screen_layout_key"]
	var started: float = scene._combat_pacing.presentation_usec() / 1000000.0 - initial["animation_progress"] * Float.ANIMATION_DURATION_SECONDS
	if pass_mid_chip:
		_expect(float(initial["animation_progress"]) < Float.ARC_APEX_PROGRESS, "Pass starts while the chip is rising")
		scene.watch_next_submission = true
		scene._on_pass_turn_pressed()
	else:
		# Settle only the trailing hero presentation so it cannot submit fresh
		# boards during the idle sample. No further player action is issued.
		scene._finish_hero_trailing_beats()
	var moved: bool = false
	var faded: bool = false
	var expired_at: float = -1.0
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var shown: Dictionary = scene.reward_on_board()
		var age: float = scene._combat_pacing.presentation_usec() / 1000000.0 - started
		if shown.is_empty():
			expired_at = age
			break
		moved = moved or shown["motion_offset"] != initial["motion_offset"]
		faded = faded or float(shown["alpha"]) < float(initial["alpha"])
		if age > Float.ANIMATION_DURATION_SECONDS + SAMPLE_TOLERANCE_SECONDS: break
	_expect(moved and faded, "%s advances position and fade across later frames (moved=%s faded=%s)" % [label, moved, faded])
	_expect(absf(expired_at - Float.ANIMATION_DURATION_SECONDS) <= SAMPLE_TOLERANCE_SECONDS, "%s expires only after its full duration (observed %.3fs)" % [label, expired_at])
	if pass_mid_chip:
		_expect(scene.next_submitted_chip.get("screen_layout_key") == id, "The first board submitted by Pass retains the same chip")
		while scene._animation_lock and Time.get_ticks_msec() < deadline: await process_frame
	_report(label, failures_before)

func _check_load_clears_reward(scene: ObservedScene) -> void:
	var failures_before: int = _failures.size()
	var battle: Dictionary = _fight()
	await _load_fight(scene, battle)
	var after: Dictionary = Combat.new().apply_player_action(battle, Data.card_def("quick_stab")["actions"][0], EAST_TILE)
	scene._settled_playback_combat_state = after
	scene._begin_player_popup_timeline()
	scene._animate_death_rewards(battle, after)
	scene._render_board_state(after, {})
	_expect(not scene.reward_on_board().is_empty(), "Same-room load fixture starts with an active chip")
	await _load_fight(scene, after)
	scene._render_board_state(after, {})
	_expect(scene.reward_on_board().is_empty() and scene.first_entries.is_empty(), "Same-room Continue/load clears the active chip and never replays the saved receipt")
	_report("same-room load clears reward", failures_before)

func _check_concealed_defeat(scene: ObservedScene) -> void:
	var failures_before: int = _failures.size()
	var hidden: Vector2i = EAST_TILE + Vector2i.RIGHT
	var battle: Dictionary = _fight(hidden)
	battle["umbra"] = {"stage": "eclipse", "stage_reduction": 0, "light_sources": []}
	var engine := Combat.new()
	var action: Dictionary = {"type": "aoe", "damage": 8, "range": 2, "pattern": [[0, 0], [1, 0]], "rotate": false}
	var after: Dictionary = engine.apply_player_action(battle, action, EAST_TILE)
	_expect(engine.is_tile_visible_to_player(battle, EAST_TILE) and not engine.is_tile_visible_to_player(battle, hidden), "Area attack has a visible center and concealed victim")
	_expect(int(after.get("death_bonus_card_plays_this_turn", 0)) == 1, "Concealed defeat still grants the engine reward")
	await _load_fight(scene, battle)
	scene._settled_playback_combat_state = after
	scene._begin_player_popup_timeline()
	await scene._animate_player_action_step(battle, after, "whirlwind_slash", action, EAST_TILE)
	await scene._finish_player_popup_timeline(after)
	_expect(scene.first_entries.is_empty() and scene.reward_on_board().is_empty(), "Concealed defeat emits no chip anywhere")
	_expect(scene.pulses.size() == 1 and scene.pulses[0]["gain"] == 1, "Concealed defeat still pulses the HUD")
	_report("concealed area defeat", failures_before)

func _check_meteorfall_defeat(scene: ObservedScene, resume: bool) -> void:
	var failures_before: int = _failures.size()
	var battle: Dictionary = _fight()
	var action: Dictionary = Data.card_def("meteorfall")["actions"][0].duplicate(true)
	action["orientation"] = Vector2i.RIGHT
	action["_card_id"] = "meteorfall"
	var engine := Combat.new()
	var marked: Dictionary = engine.apply_player_action(battle, action, EAST_TILE + Vector2i.RIGHT)
	_expect(SurfaceCards.meteor_mark_tiles(engine, marked).has(EAST_TILE), "Meteorfall actually marks the waiting enemy")
	scene.meteor_contact_frame = -1
	if resume:
		await _load_fight(scene, engine.finish_player_activation(marked), true)
		var deadline: int = Time.get_ticks_msec() + CASE_TIMEOUT_MSEC
		while (scene._animation_lock or scene._has_pending_combat_checkpoints()) and Time.get_ticks_msec() < deadline: await process_frame
		_expect(not scene._has_pending_combat_checkpoints() and not scene._animation_lock, "Continue consumed the saved pending enemy phase")
	else:
		await _load_fight(scene, marked)
		await scene._on_pass_turn_pressed()
	_expect(int(scene._combat_state.get("death_bonus_card_plays_this_turn", 0)) == 1, "Meteorfall grants the next turn's engine reward")
	_check_entries(scene, {EAST_TILE: 1}, "Meteorfall")
	if not resume and scene.first_entries.size() == 1:
		_expect(scene.first_entries.values()[0]["frame"] == scene.meteor_contact_frame, "Meteorfall's chip starts on the landing frame")
	_report("Continue pending Meteorfall defeat" if resume else "Meteorfall enemy-phase defeat", failures_before)

func _check_illusion_trap_defeat(scene: ObservedScene) -> void:
	var failures_before: int = _failures.size()
	var battle: Dictionary = _fight(AIR_TRAP_VICTIM)
	battle["relics"].append("procession_lantern")
	battle["grid"][AIR_TRAP_VICTIM.y][AIR_TRAP_VICTIM.x + 1] = "wall"
	battle["traps"].append({"id": "fel74_air", "element": "air", "pos": AIR_TRAP_TILE, "damage": 0})
	var engine := Combat.new()
	battle = engine._create_illusion(battle, ILLUSION_START, TEST_ENEMY_HEALTH)
	var illusion_id: int = battle["illusions"][0]["id"]
	await _load_fight(scene, battle)
	scene._begin_guardian_utility_selection("move", illusion_id)
	await scene._on_board_tile_clicked(AIR_TRAP_TILE)
	_expect(int(scene._combat_state.get("death_bonus_card_plays_this_turn", 0)) == 1, "Illusion movement into the Air trap grants the engine reward for the collision")
	_check_entries(scene, {AIR_TRAP_VICTIM: 1}, "Illusion Air trap collision")
	_report("Illusion movement Air trap defeat", failures_before)

func _check_refraction_defeat(scene: ObservedScene) -> void:
	var failures_before: int = _failures.size()
	var battle: Dictionary = Fixtures.state([Fixtures.enemy("glacial_mirror", 1, REFLECT_MIRROR), Fixtures.enemy("crawler", 2, REFLECT_VICTIM)], HERO_TILE)
	battle["enemies"][1]["hp"] = TEST_ENEMY_HEALTH
	battle["deck"]["hand"] = Typed.strings(["refraction"])
	battle = Combat.new()._create_illusion(battle, REFLECT_ILLUSION, TEST_ENEMY_HEALTH)
	await _load_fight(scene, battle)
	await scene._on_card_pressed(0)
	await scene._on_board_tile_clicked(REFLECT_MIRROR)
	var after: Dictionary = scene._combat_state
	_expect(Reflect.bounces_between(battle, after).size() == 1 and after["enemies"][0]["hp"] == battle["enemies"][0]["hp"], "Refraction's primary shot actually reflected")
	_expect(int(after.get("death_bonus_card_plays_this_turn", 0)) == 1, "Refraction's secondary hit grants one Card Play")
	_check_entries(scene, {REFLECT_VICTIM: 1}, "Refraction")
	_report("Refraction reflected primary and secondary defeat", failures_before)

func _eclipse(battle: Dictionary) -> void:
	battle["umbra"] = {"stage": "eclipse", "stage_reduction": 0, "light_sources": []}

func _check_eclipse_landing(scene: ObservedScene) -> void:
	var failures_before: int = _failures.size()
	var before: Dictionary = _fight(ECLIPSE_VICTIM)
	_eclipse(before)
	before["grid"][ECLIPSE_VICTIM.y][ECLIPSE_VICTIM.x + 1] = "wall"
	before["traps"].append({"id": "fel74_eclipse_air", "element": "air", "pos": EAST_TILE, "damage": 0})
	before["deck"]["hand"] = Typed.strings(["guarded_step"])
	var engine := Combat.new()
	var action: Dictionary = Data.card_def("guarded_step")["actions"][0]
	var after: Dictionary = engine.apply_player_action(before, action, EAST_TILE)
	_expect(not engine.is_tile_visible_to_player(before, ECLIPSE_VICTIM) and engine.is_tile_visible_to_player(after, ECLIPSE_VICTIM), "Move makes the Air trap victim's tile visible")
	_expect(int(after.get("death_bonus_card_plays_this_turn", 0)) == 1, "The Move card credits the lethal Air trap collision")
	await _load_fight(scene, before)
	scene._selected_card_index = 0
	scene._preview_combat_state = after
	scene._settled_playback_combat_state = after
	scene._begin_player_popup_timeline()
	scene._render_board_state(before, {})
	scene._animate_death_rewards(before, after)
	scene._render_board_state(after, {})
	var at_contact: Dictionary = scene.reward_on_board(ECLIPSE_VICTIM)
	_expect(not at_contact.is_empty(), "The Move landing publishes the newly visible chip")
	scene.visibility_samples.clear()
	scene.visibility_tile = ECLIPSE_VICTIM
	scene.set_process(true)
	for frame: int in range(VISIBILITY_SAMPLE_FRAMES + 1): await process_frame
	var advanced: bool = false
	for sample: Dictionary in scene.visibility_samples:
		var chip: Dictionary = sample["chip"]
		_expect(sample["visible"] and not chip.is_empty(), "The newly visible chip stays visible between submissions with a stale selected preview")
		advanced = advanced or float(chip.get("animation_progress", 0.0)) > float(at_contact.get("animation_progress", 0.0))
	scene.visibility_tile = Vector2i(-1, -1)
	_expect(scene.visibility_samples.size() >= VISIBILITY_SAMPLE_FRAMES and advanced, "The revealed chip advances on process frames without another board submission")
	_check_entries(scene, {ECLIPSE_VICTIM: 1}, "Eclipse landing")
	_report("Eclipse Air trap reveals reward", failures_before)

func _check_eclipse_concealment(scene: ObservedScene) -> void:
	var failures_before: int = _failures.size()
	var battle: Dictionary = _fight()
	_eclipse(battle)
	await _load_fight(scene, battle)
	var after: Dictionary = Combat.new().apply_player_action(battle, Data.card_def("quick_stab")["actions"][0], EAST_TILE)
	scene._settled_playback_combat_state = after
	scene._begin_player_popup_timeline()
	scene._animate_death_rewards(battle, after)
	scene._render_board_state(after, {})
	_expect(not scene.reward_on_board(EAST_TILE).is_empty(), "Eclipse concealment fixture starts with a visible active chip")
	scene._selected_card_index = 0
	scene._preview_combat_state = after
	var concealed: Dictionary = after.duplicate(true)
	concealed["player"]["pos"] = WEST_TILE
	scene.visibility_samples.clear()
	scene.visibility_tile = EAST_TILE
	scene._render_board_state(concealed, {})
	scene.set_process(true)
	_expect(scene.reward_on_board(EAST_TILE).is_empty(), "The concealment submission immediately hides the chip")
	for frame: int in range(VISIBILITY_SAMPLE_FRAMES): await process_frame
	scene.visibility_tile = Vector2i(-1, -1)
	_expect(not scene.visibility_samples.is_empty(), "Sampled the concealment on process frames")
	for sample: Dictionary in scene.visibility_samples:
		_expect(not sample["visible"] and sample["chip"].is_empty(), "The active chip stays hidden on the concealed tile between submissions")
	_report("Eclipse conceals active reward", failures_before)

func _check_entries(scene: ObservedScene, expected: Dictionary, label: String) -> void:
	_expect(scene.first_entries.size() == expected.size(), "%s chip count: expected %d, observed %d" % [label, expected.size(), scene.first_entries.size()])
	var seen_tiles: Dictionary = {}
	for sample: Dictionary in scene.first_entries.values():
		var entry: Dictionary = sample["entry"]
		var tile: Vector2i = entry["tile"]
		_expect(expected.has(tile) and not seen_tiles.has(tile), label + " chip uses its own reward tile")
		seen_tiles[tile] = true
		if not expected.has(tile): continue
		var base: Dictionary = Float.resource_entry("card_play", tile, expected[tile], {"offset": -6.0})
		var normal: Dictionary = Float.animate_entry(base, float(entry["animation_progress"]), scene.reduced)
		for field: String in ["kind", "icon", "text", "color", "font_size", "font_scale", "motion_offset", "alpha", "offset"]:
			_expect(entry.get(field) == normal.get(field), label + " uses the shared chip's " + field)
		if not scene.pulses.is_empty():
			_expect(sample["frame"] == scene.pulses[0]["frame"], label + " chip and pulse start on the same frame")

func _run_focused_suites() -> void:
	await preload("res://tests/suites/combat_action_pacing_suite.gd").run(self, _expect)
	_finish()

func _run_floating_text_suite() -> void:
	preload("res://tests/suites/floating_combat_text_suite.gd").run(_expect)
	_report("floating combat text suite", 0)
	_finish()

func _run_reward_rules() -> void:
	preload("res://tests/suites/forced_movement_suite.gd").run(_expect)
	preload("res://tests/suites/card_mechanics_surfaces_suite.gd").run(_expect)
	preload("res://tests/suites/summon_card_play_suite.gd").run(_expect)
	_report("Card Play reward rules", 0)
	_finish()

func _report(label: String, previous: int) -> void:
	print("FEL74 %s: %s" % [label, "PASS" if _failures.size() == previous else "FAIL"])

func _finish() -> void:
	for failure: String in _failures: print("FEL74 FAIL: " + failure)
	print("FEL74 RESULT: %s (%d failures)" % ["PASS" if _failures.is_empty() else "FAIL", _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func _expect(condition: bool, message: String) -> void:
	if not condition: _failures.append(message)
