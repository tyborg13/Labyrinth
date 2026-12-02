extends SceneTree
## Records the submitted pixel-ground field and the existing effect contact
## marker on the production scene. The native capture kit tests framebuffer pixels.
const Combat = preload("res://scripts/combat_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const Fixture = preload("res://tests/suites/en02_enemies_suite.gd")
const Guardian = preload("res://scripts/guardian_combat_rules.gd")
const Clock = preload("res://tests/helpers/presentation_test_clock.gd")
const Pacing = preload("res://scripts/combat_pacing.gd")
const Ground = preload("res://scripts/board_surface_rules.gd")
const Field = preload("res://scripts/board_pixel_surface_field.gd")
const Lob = preload("res://scripts/enemy_mechanics/lob_view.gd")
const Run = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const LandingWitness = preload("landing_witness.gd")
const SIZE := Vector2i(1920, 1080)
const SEED: int = 83
const HERO_TILE := Vector2i(5, 5)
const DISTANT_TILE := Vector2i(5, 2)
const NEAR_TILE := Vector2i(5, 4)
const CARD_ID: String = "kindle"
# Release 8fb0537014, using the fixed 60 Hz presentation clock below.
const HERO_BASELINE_SHA256: String = "77baeb67438466412f3554acb7dd8165f9ff1ff3ad365463d8fd2df5babfe18e"
const BEFORE_ICE := Vector2i(4, 5)
const DEATH_HP: int = 1
const BURST_ARM := HERO_TILE + Vector2i.RIGHT
const MITE_TILE := BURST_ARM + Vector2i.RIGHT
const TICK_ID: int = 2
const MITE_ID: int = 3
const HITCH_STRIKE_SETTLE_FRAMES: int = 60

var _engine := Combat.new()
var _scene: Control
var _run: Dictionary
var _failures: int = 0
var _baseline: bool
var _framebuffer: bool

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run_checks")

func _run_checks() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_baseline = args.has("--baseline")
	_framebuffer = args.has("--hero-pixels")
	Settings.set_storage_path("user://fel72-settings.json")
	Store.set_storage_path("user://fel72-profile.json")
	Store.set_run_storage_path("user://fel72-run.save")
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	Settings.save_settings(settings)
	Store.save_data(Store.default_data())
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_factor = 1.0
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	_scene = load("res://scenes/run_scene.tscn").instantiate()
	if not _framebuffer: _scene.set_script(LandingWitness)
	viewport.add_child(_scene)
	_run = Run.new().create_new_run(SEED, Store.default_data())
	await process_frame
	if not _framebuffer:
		_scene.get("_combat_pacing").free()
		_scene.set("_combat_pacing", Clock.install_pacing(_scene, Pacing))
	if not _framebuffer:
		if not args.has("--regressions-only"):
			await _enemy("slag_mortar", "slag_lands", "lob_land")
			await _enemy("slag_mortar", "slag_lands", "lob_land", true)
			await _enemy("hoarfrost_seer", "icefall_land", "icefall_land")
			await _enemy("hoarfrost_seer", "icefall_land", "icefall_land", true)
		await _enemy("slag_mortar", "slag_lands", "lob_land", false, false, "lethal")
		await _enemy("hoarfrost_seer", "icefall_land", "icefall_land", false, false, "hitch")
		await _enemy("slag_mortar", "slag_lands", "lob_land", false, false, "burst")
		await _enemy("hoarfrost_seer", "icefall_land", "icefall_land", false, false, "burst")
		await _enemy("slag_mortar", "slag_lands", "lob_land", false, false, "burst_centre")
		await _enemy("slag_mortar", "slag_lands", "lob_land", false, false, "burst_mite")
		await _enemy("slag_mortar", "slag_lands", "lob_land", false, false, "fallback")
		if not args.has("--lob-only") and not args.has("--regressions-only"):
			await _catalog()
	await _hero(viewport)
	_scene.queue_free()
	await process_frame
	print("FEL72 CHECK RESULT: %s failures=%d baseline=%s" % ["PASS" if _failures == 0 else "FAIL", _failures, _baseline])
	quit(0 if _failures == 0 else 1)

func _catalog() -> void:
	for type: String in Data.enemies():
		for intent: Dictionary in Data.enemy_def(type).get("intents", []):
			for action: Dictionary in intent.get("actions", []):
				var verb: String = action["type"]
				if verb in ["lob_land", "icefall_land"]: continue
				if action.has("surface") or action.has("terminal_surface") or action.has("trail_surface"):
					await _enemy(type, intent["id"], verb)
	await _enemy("burrow_grub", "erupt", "erupt", false, true)
	for type: String in Data.enemies():
		var definition: Dictionary = Data.enemy_def(type)
		if definition.has("death_burst") or definition.has("death_surface") or definition.has("death_spawn"):
			await _enemy_death(type, definition)

func _battle(type: String, near: bool) -> Dictionary:
	var battle: Dictionary = Fixture.fixture(_engine, type)
	battle["player"]["pos"] = HERO_TILE
	battle["enemies"][0]["pos"] = NEAR_TILE if near else DISTANT_TILE
	battle["room_element"] = "fire"
	return battle

func _show(battle: Dictionary, reduced: bool) -> void:
	var display: Dictionary = _run.duplicate(true)
	display["mode"] = "combat"
	display["combat_state"] = battle.duplicate(true)
	_scene.call("_load_run_state", display)
	_scene.call("_close_dialogue")
	var settings: Dictionary = _scene.get("_settings").duplicate(true)
	settings["reduced_motion"] = reduced
	_scene.set("_settings", settings)
	_scene.call("_render_board_state", battle, {})
	for index: int in 3:
		await _next_frame()
	_scene.set("_animation_lock", true)

func _next_frame() -> void:
	await process_frame
	if DisplayServer.get_name() == "headless": RenderingServer.frame_post_draw.emit()

func _enemy(type: String, intent_id: String, verb: String, reduced: bool = false, dodge_mark: bool = false, witness: String = "") -> void:
	var battle: Dictionary = _battle(type, verb in ["melee", "aoe", "erupt"] and type != "tharokh")
	var enemy: Dictionary = battle["enemies"][0]
	var name: String = "%s/%s%s" % [type, intent_id, "/reduced" if reduced else ""]
	if dodge_mark: name += "/dodged"
	if not witness.is_empty(): name += "/" + witness
	if verb in ["lob_land", "icefall_land", "erupt"]:
		var precursor: String = {"lob_land": "lob_slag", "icefall_land": "icefall", "erupt": "burrow"}[verb]
		enemy["intent"] = Fixture.intent(type, precursor)
		battle = _engine.resolve_enemy_turn_with_steps(battle, 0)["state"]
		if dodge_mark: battle["player"]["pos"] = HERO_TILE + Vector2i.RIGHT * 2
	else:
		var intent: Dictionary = Fixture.intent(type, intent_id)
		enemy["intent"] = Guardian.commit(_engine, battle, 0, intent)
	if verb == "lob_land":
		# Exercise the existing replacement presentation on one arm.
		Ground.place(battle, BEFORE_ICE, "ice")
		if witness == "lethal":
			battle["enemies"].append(Fixture.enemy(2, HERO_TILE + Vector2i.RIGHT, DEATH_HP))
	if witness in ["burst", "burst_centre"]:
		Ground.place(battle, BEFORE_ICE, "ice" if verb == "lob_land" else "fire")
		battle["enemies"].append(Fixture.enemy(TICK_ID, HERO_TILE, DEATH_HP, "ember_tick"))
		battle["player"]["pos"] = HERO_TILE + Vector2i.RIGHT * 2
	elif witness == "burst_mite":
		battle["enemies"].append(Fixture.enemy(TICK_ID, BURST_ARM, DEATH_HP, "ember_tick"))
		battle["enemies"].append(Fixture.enemy(MITE_ID, MITE_TILE, DEATH_HP, "stoneback_mite"))
		battle["player"]["pos"] = HERO_TILE + Vector2i.DOWN * 2
	var resolved: Dictionary = _engine.resolve_enemy_turn_with_steps(battle, 0)
	var step: Dictionary = {}
	for candidate: Dictionary in resolved["steps"]:
		if candidate.get("action_type", candidate.get("kind")) == verb or candidate.get("kind") == verb or (verb.begins_with("move_") and candidate.get("kind") == "move"):
			step = candidate
			break
	var tiles: Dictionary = _new_tiles(battle, resolved["state"])
	if witness == "burst":
		# The dedicated centre witness covers Fire already placed by the Burst.
		# This witness covers the landing's Ice arm replacement and cue order.
		for tile: Vector2i in tiles.keys():
			var ground: Dictionary = Ground.surface_at(resolved["state"], tile)
			if ground.get("elemental_source", {}).get("source_kind") == "death_burst": tiles.erase(tile)
	elif witness in ["burst_centre", "burst_mite"]:
		var watched_tile: Vector2i = HERO_TILE if witness == "burst_centre" else BURST_ARM
		var bursts: Array = resolved["state"].get("death_burst_events", [])
		var is_fixture: bool = bursts.size() == 1 and bursts[0]["tile"] == watched_tile and step.get("tiles", []).has(watched_tile)
		is_fixture = is_fixture and Ground.element_at(battle, watched_tile).is_empty() and Ground.element_at(resolved["state"], watched_tile) == "fire"
		is_fixture = is_fixture and Ground.surface_at(resolved["state"], watched_tile).get("elemental_source", {}).get("source_kind") == "death_burst"
		if witness == "burst_mite":
			is_fixture = is_fixture and not step["tiles"].has(MITE_TILE) and not Ground.has_rubble(battle, MITE_TILE) and Ground.has_rubble(resolved["state"], MITE_TILE)
			is_fixture = is_fixture and int(bursts[0]["before"]["enemies"][2]["hp"]) > 0 and int(bursts[0]["after"]["enemies"][2]["hp"]) <= 0
		if not is_fixture:
			_report(name, false, "fixture must resolve the requested Lob and Burst footprint")
			return
		tiles = {watched_tile: ["fire"]}
	if step.is_empty() or tiles.is_empty():
		_report(name, false, "fixture did not produce a %s placement (steps=%s)" % [verb, resolved["steps"].map(func(row: Dictionary) -> String: return str(row.get("action_type", row.get("kind"))))])
		return
	await _show(battle, reduced)
	if witness in ["lethal", "hitch"]: _scene.observe_landing(witness, tiles, step.get("to", HERO_TILE))
	var pacing: Node = _scene.get("_combat_pacing")
	pacing.call("begin_enemies")
	var completion: Dictionary = {"done": false}
	var integration: Dictionary
	var adapter_path: String
	if witness == "fallback":
		integration = preload("res://scripts/maquette_cutout_runtime/presentation.gd").integration_for(type)
		adapter_path = integration["action_adapter"]
		integration.erase("action_adapter")
	_play_enemy(battle.duplicate(true), resolved["steps"], completion)
	if witness not in ["lethal", "hitch"]:
		await _observe(name, verb, tiles, completion, step.get("to", HERO_TILE), witness)
		if witness == "fallback": integration["action_adapter"] = adapter_path
	else:
		while not completion["done"]: await _next_frame()
		if witness == "hitch":
			for frame: int in HITCH_STRIKE_SETTLE_FRAMES:
				if _scene.hitch_strike_landed() and not _scene.hitch_stamps_left(): break
				await _next_frame()
		_report_landing_witness(name, witness)
		_scene.witness = ""
	pacing.call("end_scope")
	_scene.set("_animation_lock", false)

func _report_landing_witness(name: String, witness: String) -> void:
	if witness == "lethal":
		_report(name, _scene.held_death and _scene.samples > 1 and _scene.full_ground and _scene.installs == 1 and _scene.validations == 1,
			"installs=%d validations=%d splash_samples=%d held_death=%s full_ground=%s" % [
				_scene.installs, _scene.validations, _scene.samples, _scene.held_death, _scene.full_ground])
	else:
		var cleared: bool = _scene.get("_icefall_cutout_strike").is_empty() and not _scene.hitch_stamps_left()
		_report(name, _scene.fall_seen and _scene.falling_stamp_seen and _scene.samples == 1 and _scene.full_ground and _scene.validations == 1
			and _scene.puff_submissions == 1 and _scene.hitch_strike_landed() and _scene.landed_stamp_seen and cleared,
			"fall_seen=%s falling_stamp=%s last_samples=%d validations=%d full_ground=%s puff_submissions=%d cue_landed=%s landed_stamp=%s cleared=%s" % [
				_scene.fall_seen, _scene.falling_stamp_seen, _scene.samples, _scene.validations, _scene.full_ground,
				_scene.puff_submissions, _scene.hitch_strike_landed(), _scene.landed_stamp_seen, cleared])

func _play_enemy(battle: Dictionary, steps: Array, completion: Dictionary) -> void:
	await _scene.call("_animate_enemy_phase_steps", battle, steps)
	completion["done"] = true

func _enemy_death(type: String, definition: Dictionary) -> void:
	var battle: Dictionary = _battle(type, true)
	battle["enemies"][0]["hp"] = DEATH_HP
	var action: Dictionary = _engine.card_play_actions("quick_stab", battle)[0]
	var after: Dictionary = _engine.apply_player_action(battle, action, NEAR_TILE)
	var verb: String = "death_burst" if definition.has("death_burst") else "death_surface"
	var name: String = type + "/" + verb
	var tiles: Dictionary = _new_tiles(battle, after)
	if definition.has("death_spawn"):
		var expected: int = int(definition["death_spawn"]["count"])
		var spawned: int = after["enemies"].filter(func(enemy: Dictionary) -> bool: return bool(enemy.get("summoned", false))).size()
		_report(type + "/split", spawned == expected and tiles.is_empty(), "summoned=%d new_surfaces=%d" % [spawned, tiles.size()])
		return
	if tiles.is_empty():
		_report(name, false, "fixture did not resolve a death surface")
		return
	await _show(battle, false)
	var completion: Dictionary = {"done": false}
	_play_hero(battle, "quick_stab", NEAR_TILE, completion)
	await _observe(name, verb, tiles, completion, NEAR_TILE)
	_scene.set("_animation_lock", false)

func _play_hero(battle: Dictionary, card_id: String, target: Vector2i, completion: Dictionary) -> void:
	await _scene.call("_animate_player_card_resolution", battle, card_id, _engine.card_play_actions(card_id, battle), _engine._vector2i_values([target]))
	completion["done"] = true

func _hero(viewport: SubViewport) -> void:
	var battle: Dictionary = _battle("crawler", false)
	await _show(battle, false)
	# The hall's randomly seeded CPU motes vary between fresh launches.
	# Use the existing atmosphere control on this probe instance only.
	var atmosphere: Control = _scene.get("_combat_atmosphere")
	atmosphere.call("set_motion_enabled", false)
	var motes: CPUParticles2D = atmosphere.get_node("AtmosphereMotes")
	var shade: ColorRect = atmosphere.get_node("AtmosphereShade")
	_report("hero/kindle atmosphere", not motes.visible and not motes.emitting and shade.visible, "ambient_motes=hidden shade=visible")
	var completion: Dictionary = {"done": false}
	var signatures: Dictionary = {}
	var saved: bool = false
	_play_hero(battle, CARD_ID, NEAR_TILE, completion)
	var board: Control = _scene.get("board_view")
	while not completion["done"]:
		if _framebuffer: await RenderingServer.frame_post_draw
		else: await _next_frame()
		var shown: Dictionary = board.get("presentation")
		if not (shown.get("surface_feedback_events", []) as Array).any(func(event: Dictionary) -> bool: return event.get("tile") == NEAR_TILE and event.get("surface") == "fire"): continue
		var progress: float = float(shown["surface_feedback_progress"])
		var signature: String = "%.6f|%.1f|%s" % [progress, _alpha(board, NEAR_TILE, "fire"), shown.get("surface_feedback_events", [])]
		if _framebuffer:
			var frame: Image = viewport.get_texture().get_image()
			if frame.get_size() != SIZE:
				_report("hero/kindle", false, "framebuffer size %s" % frame.get_size())
				break
			if not saved:
				var output: String = OS.get_environment("FEL72_HERO_OUTPUT")
				if not output.is_empty():
					_report("hero/kindle framebuffer", frame.save_png(output) == OK, output)
					print(output)
				saved = true
			var hash := HashingContext.new()
			hash.start(HashingContext.HASH_SHA256)
			hash.update(frame.get_data())
			signature = hash.finish().hex_encode()
		signatures[progress] = signature.sha256_text()
	var digest: String = str(signatures).sha256_text()
	print("FEL72 HERO %s samples=%d sha256=%s" % ["PIXELS" if _framebuffer else "SUBMISSIONS", signatures.size(), digest])
	var expected: String = OS.get_environment("FEL72_HERO_SHA256")
	if expected.is_empty() and not _framebuffer: expected = HERO_BASELINE_SHA256
	_report("hero/kindle", signatures.size() == 18 and (expected.is_empty() or expected == digest), "digest=%s" % digest)
	_scene.set("_animation_lock", false)

func _observe(name: String, verb: String, tiles: Dictionary, completion: Dictionary, center: Vector2i, witness: String = "") -> void:
	var board: Control = _scene.get("board_view")
	var birth: int = -1
	var birth_usec: int = 0
	var first_missing: int = -1
	var misses: int = 0
	var samples: int = 0
	var frames_before_contact: Array[Dictionary]
	var previous_fade: float = 1.0
	var fade_samples: int = 0
	var fade_valid: bool = true
	var burst_frames: int = 0
	var burst_misses: int = 0
	var pre_burst_seen: bool = false
	var burst_cue_seen: bool = false
	var mite_death_started: bool = false
	var early_rubble: int = 0
	var mite_predeath_frames: int = 0
	var first_eruption: String = "none"
	var fire_under_first_eruption: bool = false
	var fallback_seen: bool = false
	var trace: bool = witness.is_empty() and verb == "lob_land" and not name.ends_with("/reduced")
	while not completion["done"]:
		await _next_frame()
		var shown: Dictionary = board.get("presentation")
		var state: Dictionary = board.get("combat_state")
		var progress: float = _lob_progress(shown)
		if birth < 0 and _contact(state, shown, verb, tiles, board):
			birth = Engine.get_process_frames()
			birth_usec = Clock.now_usec
		if birth < 0:
			if trace and progress >= 0.0:
				frames_before_contact.append({"frame": Engine.get_process_frames(), "at": Clock.now_usec, "alpha": _alpha(board, center, "fire"), "eruption": _eruption(board, center)})
			continue
		samples += 1
		var frame: int = Engine.get_process_frames() - birth
		var missing: Array[Vector2i]
		for tile: Vector2i in tiles:
			for kind: String in tiles[tile]:
				if _alpha(board, tile, kind) != 1.0:
					missing.append(tile)
					break
		if not missing.is_empty():
			if first_missing < 0: first_missing = frame
			misses += 1
		if witness.begins_with("burst") and shown.has("burst_playback_count"):
			burst_frames += 1
			if not missing.is_empty(): burst_misses += 1
			var slot: int = int(shown["burst_playback_count"])
			if slot == 0 and not shown.has("en01_burst"): pre_burst_seen = true
			if slot == 1 and pre_burst_seen and shown.get("en01_burst", {}).get("id") == TICK_ID:
				burst_cue_seen = true
		if witness == "burst_mite":
			# The attack tail can hold the death pose at frame zero. The
			# Mite begins dissolving on the Tick's Burst clock.
			if burst_cue_seen and not mite_death_started:
				for unit: Dictionary in shown.get("death_animation_units", []):
					if unit.get("id") == MITE_ID: mite_death_started = true
			if not mite_death_started:
				mite_predeath_frames += 1
				if _alpha(board, MITE_TILE, "rubble") > 0.0: early_rubble += 1
		if witness == "fallback" and first_eruption == "none":
			first_eruption = _eruption(board, center)
			if first_eruption != "none":
				fallback_seen = not bool(shown.get("maquette_explicit_clip", false))
				fire_under_first_eruption = _alpha(board, center, "fire") == 1.0
		if trace:
			for prior: Dictionary in frames_before_contact:
				print("FEL72 FRAME %03d t=%+.4f eruption_progress=%s fire_drawn=%s alpha=%.1f" % [
					int(prior["frame"]) - birth, float(int(prior["at"]) - birth_usec) / 1000000.0,
					prior["eruption"], prior["alpha"] == 1.0, prior["alpha"]])
			frames_before_contact.clear()
			print("FEL72 FRAME %03d t=%+.4f eruption_progress=%s fire_drawn=%s alpha=%.1f missing=%s" % [
				frame, float(Clock.now_usec - birth_usec) / 1000000.0, _eruption(board, center),
				_alpha(board, center, "fire") == 1.0, _alpha(board, center, "fire"), missing])
			var group: CanvasGroup = board.get("_pixel_ground").get_node_or_null("LeavingSurface")
			var fade: float = group.self_modulate.a if is_instance_valid(group) and group.visible else 0.0
			if fade > 0.0:
				fade_samples += 1
				fade_valid = fade_valid and fade <= previous_fade and (frame != 0 or is_equal_approx(fade, 1.0))
			previous_fade = fade
	if witness == "burst_centre":
		_report(name, samples > 0 and burst_frames > 0 and misses == 0,
			"frames=%d missing_fire=%d dissolve_frames=%d dissolve_missing=%d" % [samples, misses, burst_frames, burst_misses])
	elif witness == "burst_mite":
		var final_rubble: bool = _alpha(board, MITE_TILE, "rubble") == 1.0
		_report(name, samples > 0 and burst_frames > 0 and misses == 0 and mite_predeath_frames > 0 and mite_death_started and early_rubble == 0 and final_rubble,
			"frames=%d missing_fire=%d dissolve_frames=%d predeath_frames=%d early_rubble=%d final_rubble=%s" % [
				samples, misses, burst_frames, mite_predeath_frames, early_rubble, final_rubble])
	elif witness == "burst":
		var own_burst_order: bool = pre_burst_seen and burst_cue_seen
		_report(name, tiles.has(BEFORE_ICE) and samples > 0 and misses == 0 and burst_frames > 0 and own_burst_order,
			"tiles=%d frames=%d missing=%d dissolve_frames=%d dissolve_missing=%d burst_order=%s" % [tiles.size(), samples, misses, burst_frames, burst_misses, own_burst_order])
	elif witness == "fallback":
		_report(name, fallback_seen and fire_under_first_eruption and samples > 0 and misses == 0,
			"first_eruption=%s fallback_seen=%s fire_under_eruption=%s missing=%d" % [first_eruption, fallback_seen, fire_under_first_eruption, misses])
	else:
		_report(name, samples > 0 and misses == 0, "tiles=%d frames=%d missing=%d first_missing=%d" % [tiles.size(), samples, misses, first_missing])
	if trace:
		_report(name + "/replacement", fade_valid and fade_samples > 1 and previous_fade == 0.0, "outgoing_ice_frames=%d final_alpha=%.1f" % [fade_samples, previous_fade])

func _contact(state: Dictionary, shown: Dictionary, verb: String, tiles: Dictionary, board: Control) -> bool:
	var effect: Dictionary = shown.get("effect", {})
	match verb:
		"lob_land":
			return _lob_progress(shown) >= Lob.CONTACT_PROGRESS
		"icefall_land":
			return effect.get("icefall_phase") == "puff"
		"death_burst":
			return not (shown.get("burst_effects", []) as Array).is_empty()
		"death_surface":
			return int(state.get("enemies", [{}])[0].get("hp", 0)) <= 0
		"surface":
			for tile: Vector2i in tiles:
				if shown.get("combat_feel_surface_frames", {}).has(tile): return true
			return _resolved_surface(state, tiles)
		"erupt":
			return shown.has("en01_erupt_dust") or shown.has("throw_surface_frames") or _resolved_surface(state, tiles)
	if effect.get("action_type", effect.get("kind")) == verb:
		return not (shown.get("impact_actor_keys", []) as Array).is_empty() or not (shown.get("floating_texts", []) as Array).is_empty() or _resolved_surface(state, tiles)
	return _resolved_surface(state, tiles)

func _resolved_surface(state: Dictionary, tiles: Dictionary) -> bool:
	for tile: Vector2i in tiles:
		for kind: String in tiles[tile]:
			if (Ground.has_rubble(state, tile) if kind == "rubble" else Ground.element_at(state, tile) == kind): return true
	return false

func _lob_progress(shown: Dictionary) -> float:
	return float(shown.get("effect_progress", -1.0)) if shown.get("effect", {}).get("en04_mechanic") == "lob_land" else -1.0

func _eruption(board: Control, center: Vector2i) -> String:
	var player: RefCounted = board.get("_tile_bursts")
	if player != null:
		for stamp: Node2D in player.get("_stamps"):
			if stamp.get("tile") == center and stamp.is_visible_in_tree():
				return "atlas_cell_%d" % (stamp.get("sample") as Vector3i).x
	return "none"

func _new_tiles(before: Dictionary, after: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for tile: Vector2i in Ground.tiles(after):
		var kinds: Array[String]
		var element: String = Ground.element_at(after, tile)
		if not element.is_empty() and element != Ground.element_at(before, tile): kinds.append(element)
		if Ground.has_rubble(after, tile) and not Ground.has_rubble(before, tile): kinds.append("rubble")
		if not kinds.is_empty(): result[tile] = kinds
	return result

func _alpha(board: Control, tile: Vector2i, kind: String) -> float:
	var ground: Node2D = board.get("_pixel_ground")
	if not is_instance_valid(ground) or not ground.is_visible_in_tree(): return 0.0
	if kind == "rubble":
		var painting: Node2D = ground.rubble.paintings.get(tile)
		return painting.modulate.a if is_instance_valid(painting) and painting.is_visible_in_tree() else 0.0
	var floor: ColorRect = ground.get("_floor")
	var flags: int = ground.field.tiles.get(tile, 0)
	return floor.modulate.a if is_instance_valid(floor) and floor.is_visible_in_tree() and Field.tile_kind(flags, Field.ELEMENT_IDS[kind]) else 0.0

func _report(name: String, pass_check: bool, detail: String) -> void:
	if not pass_check: _failures += 1
	print("FEL72 %s %s %s" % ["PASS" if pass_check else "FAIL", name, detail])
