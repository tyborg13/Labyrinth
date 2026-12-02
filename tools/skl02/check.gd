extends "res://tests/main_menu_resume_test.gd"

const Fixture = preload("res://tools/skl02/fixture.gd")
const Capture = preload("res://tools/skl02/capture.gd")
const Ground = preload("res://scripts/board_surface_rules.gd")
const IllusionRelic = preload("res://scripts/illusion_relic_rules.gd")
const Terrain = preload("res://scripts/combat_terrain_rules.gd")
const Retaliate = preload("res://scripts/retaliate_rules.gd")
const RankedAnalytics = preload("res://scripts/ranked_combat_skill_analytics.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Persistence = preload("res://scripts/run_persistence.gd")
const Typed = preload("res://scripts/typed_arrays.gd")
const C = Fixture.Chain
const T := Fixture.TARGET
const B := Fixture.BLOCKER
const H := Fixture.HERO
const D := Fixture.DISTANT
const BLINK := {"type": "blink", "range": 3}
const TEST_DECK: Array[String] = ["chain_bolt", "quick_stab", "quick_stab"]
const FRAME_WAIT_TEST_MSEC := 50
const PUSH_BASELINE_PATH := "res://tools/skl02/fixtures/push_4fa999c71.json"
const PUSH_BASELINE_REVISION := "4fa999c71ab782d8681774f58a73dfb583fe0dce"
const PUSH_CARD_ID := "kestrel_dive"
const PUSH_POSITION_PRECISION := 0.0001
const PUSH_CLOCK_STEP_USEC := 4000
const PUSH_DROPPED_FRAMES_STEP_USEC := 80000
const AIR_HUD_FIXTURE := "res://tools/skl02/fixtures/air_hud_%04d.webp"
const AIR_HUD_BOTTOM := Rect2i(0, 780, 1920, 300)
const AIR_HUD_RIGHT := Rect2i(1680, 0, 240, 780)
const AIR_HUD_BLANK := Color(0.12, 0.12, 0.12)
const BACKUP_RANKED_KEY := "skill_triggered|combat|skl02_backup_c001|1|slow_burn"
var combat := CombatEngine.new()
var scene: Node
var checks: int = 0

class PlaybackClock extends CombatPacing:
	var step_usec: int = 0
	var start_usec: int = 0
	var start_frame: int = 0

	func start_sampling(step: int) -> void:
		start_usec = super.presentation_usec()
		start_frame = Engine.get_process_frames()
		step_usec = step

	func presentation_usec() -> int:
		if step_usec == 0:
			return super.presentation_usec()
		return start_usec + (Engine.get_process_frames() - start_frame) * step_usec

class PlaybackHost extends "res://scripts/run_scene.gd":
	var beats: Array[Dictionary]
	var positions: Array[Dictionary]

	func install_sample_clock() -> void:
		_combat_pacing.free()
		_combat_pacing = PlaybackClock.new()
		_combat_pacing.install(self)

	func _play_timed_animation_frames(frame_count: int, frame_seconds: float, render_frame: Callable) -> void:
		if _combat_pacing.step_usec == 0:
			await super(frame_count, frame_seconds, render_frame)
			return
		var beat: Dictionary = {"duration": frame_count * frame_seconds, "frame_seconds": frame_seconds,
			"collision_offset": -1.0, "frames": []}
		await super(frame_count, frame_seconds, func(frame: int) -> void:
			render_frame.call(frame)
			beat["frames"].append(frame)
			var sample: Dictionary = {}
			var origin: Vector2 = board_view._tile_center(T)
			var step: Vector2 = board_view._tile_center(B) - origin
			for unit: Dictionary in board_view._visible_units():
				var relative: Vector2 = (board_view._unit_center(unit) - origin) / step
				sample[unit["key"]] = [snappedf(relative.x, PUSH_POSITION_PRECISION), snappedf(relative.y, PUSH_POSITION_PRECISION)]
			positions.append(sample)
			var feedback: Array = board_view.presentation.get("surface_feedback_events", [])
			if beat["collision_offset"] < 0.0 and feedback.any(func(event: Dictionary) -> bool: return event["kind"] == "force_collision"):
				beat["collision_offset"] = (frame - 1) * frame_seconds
		)
		beats.append(beat)

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] in ["--backup-receipt-cut", "--backup-receipt-relaunch"]:
		call_deferred("_run_backup_phase", args[0], args[1])
		return
	if args.has("--record-push-baseline") and not _verify_push_baseline_checkout():
		quit(1)
		return
	ProgressionStore.set_storage_path(PROGRESSION_PATH)
	ProgressionStore.set_run_storage_path(RUN_PATH)
	Settings.set_storage_path(SETTINGS_PATH)
	call_deferred("_run")

func _run() -> void:
	scene = load("res://scenes/run_scene.tscn").instantiate()
	scene.set_script(PlaybackHost)
	scene.install_sample_clock()
	root.add_child(scene)
	await process_frame
	if OS.get_cmdline_user_args().has("--record-push-baseline"):
		await _record_push_baseline()
		scene.queue_free()
		await process_frame
		_finish_check("PUSH BASELINE")
		return
	_check_fire()
	_check_chain()
	_check_air()
	_check_earth()
	_check_light()
	_check_ice()
	_check_pass_boundary()
	_check_special_retaliate()
	_check_force_attribution()
	_check_puppet_wind()
	_check_storm_crown()
	_check_echo_ownership()
	_check_echo_no_skill_parity()
	_check_echo_cascades()
	_check_echo_chain_ownership()
	_check_enemy_trap_owner()
	_check_chain_riders()
	_check_ice_arrivals()
	_check_fire_credit()
	_check_stormwall_trap()
	await _check_stormwall_playback()
	_check_rockfall_provenance()
	_check_analytics()
	_check_opening()
	_check_terminal_ranked_recovery()
	scene.queue_free()
	await process_frame
	await _check_continue()
	await _check_receipt_lifecycle()
	await _check_continue_backup_receipt()
	Analytics.set_storage_dir("user://skl02_round3_backup")
	Analytics.clear_storage()
	_check_backup_receipt_cut()
	await _check_backup_receipt_relaunch()
	Analytics.set_storage_dir("")
	await _check_capture_measurement()
	_cleanup_storage()
	await process_frame
	_finish_check("CHECK")

func _finish_check(label: String) -> void:
	for failure: String in _failures:
		printerr("SKL02 FAILURE ", failure)
	print("SKL02 %s %s checks=%d failures=%d" % [label, "PASS" if _failures.is_empty() else "FAIL", checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func expect(value: bool, description: String) -> void:
	checks += 1
	_assert(value, description)

func _has_event(state: Dictionary, id: String) -> bool:
	return (state.get("skill_events", []) as Array).any(func(event: Dictionary) -> bool: return event["skill_id"] == id)

func _flash(before: Dictionary, after: Dictionary, id: String) -> void:
	var playback: RefCounted = scene.get("_skill_playback")
	var previous: int = int(before.get("skill_event_revision", 0))
	for receipt: Dictionary in after.get("skill_events", []):
		if receipt["skill_id"] == id and int(receipt["revision"]) > previous:
			previous = int(receipt["revision"]) - 1
			break
	playback.reset({"skill_event_revision": previous})
	scene.set("_animation_lock", true)
	scene.call("_render_board_state", after, {})
	scene.set("_animation_lock", false)
	var presentation: Dictionary = scene.get("board_view").get("presentation")
	expect((presentation.get("floating_texts", []) as Array).any(func(entry: Dictionary) -> bool:
		return entry.get("icon") == SkillTree.icon_key(id) and entry.get("unit_anchor_key") == "player"
	), id + " submits its approved icon over the hero")
	expect(playback.revision == int(after.get("skill_event_revision", 0)), id + " advances flash playback")
	playback.reset(after)

func _result(state: Dictionary, action: Dictionary, tile: Vector2i, message: String, preview_ui: bool = true) -> Dictionary:
	var resolved: Dictionary = combat.resolve_player_action_for_presentation(state, action, tile)
	var preview: Dictionary = combat.surface_preview_for_player_action(state, action, tile)
	var after: Dictionary = resolved["state"]
	expect(after == preview["state"], message + " preview and resolution match")
	expect(after == combat.apply_player_action(state, action, tile), message + " traced and normal commit match")
	expect(after["player"]["hp"] == state["player"]["hp"], message + " hero health")
	if preview_ui:
		Fixture.set_scene(scene, state)
		scene.set("_hovered_board_tile", tile)
		var presented: Dictionary = {}
		scene.call("_append_surface_action_preview", presented, {"state": state, "action": action, "target_tiles": [tile], "actions": [action], "action_index": 0})
		resolved["forecast"] = presented
	return resolved

func _check_fire() -> void:
	var before: Dictionary = Fixture.fire(combat, {"kindling": 3, "slow_burn": 1, "firestorm": 1})
	var resolved: Dictionary = _result(before, Fixture.burst(), T, "Slow Burn and Firestorm")
	var after: Dictionary = resolved["state"]
	expect(C.hp(after, 1) == 0 and Ground.has_surface(after, T, "fire"), "Slow Burn hits and retains Fire")
	expect(Ground.has_surface(after, B, "fire") and not Ground.has_surface(after, H, "fire"), "Firestorm spreads Fire")
	var events: Array = resolved["forecast"]["surface_preview_events"]
	expect(events.any(func(e: Dictionary) -> bool: return e["kind"] == "detonate" and e["consumed"].is_empty()), "Slow Burn foresees empty consumption")
	expect(events.any(func(e: Dictionary) -> bool: return e.get("kind") == "surface_created" and e.get("tile") == B and e.get("surface") == "fire"), "Firestorm previews adjacent Fire")
	_flash(before, after, "slow_burn")
	_flash(before, after, "firestorm")
	var no_fire: Dictionary = Fixture.board(combat, before["skill_ranks"])
	var neg: Dictionary = combat.apply_player_action(no_fire, Fixture.ranged(15), T)
	expect(C.hp(neg, 1) == 0 and not _has_event(neg, "firestorm"), "Firestorm ignores a death off Fire")
	expect(not _has_event(neg, "slow_burn"), "Slow Burn ignores a non-Burst action")
	var ordinary: Dictionary = Fixture.fire(combat, {})
	neg = combat.apply_player_action(ordinary, Fixture.burst(), T)
	expect(not Ground.has_surface(neg, T, "fire"), "Unlearned Slow Burn leaves ordinary Burst intact")
	before = Fixture.fire(combat, {"firestorm": 1})
	before["player"]["pos"] = T + Vector2i.UP
	before["damage_context"] = {"actor_kind": "enemy", "source_kind": "surface_fire", "player_card": false}
	after = combat._damage_enemy(before, 0, 4, false)
	expect(_has_event(after, "firestorm") and not Ground.has_surface(after, T + Vector2i.UP, "fire"), "Firestorm accepts a non-card death and skips adjacent hero")
	var leader: Dictionary = Fixture.fire(combat, {"firestorm": 1})
	leader["enemies"][0]["is_leader"] = true
	leader["objective"] = {"type": "kill_leader", "leader_id": 1}
	Fixture.place(leader, B, "fire")
	var cleared: Dictionary = combat.apply_player_action(leader, Fixture.ranged(30), T)
	expect(combat.combat_outcome(cleared) == "victory" and Ground.has_surface(cleared, B + Vector2i.DOWN, "fire"), "Firestorm sees a bound enemy die when its leader falls")

func _check_chain() -> void:
	var before: Dictionary = Fixture.lightning(combat, {"conductor": 1, "live_ground": 1, "thunderhead": 1})
	var action: Dictionary = Fixture.ranged()
	action["chain"] = 1
	var resolved: Dictionary = _result(before, action, T, "Live Ground")
	var after: Dictionary = resolved["state"]
	expect(C.hp(after, 2) == C.hp(before, 2) - 4 and Ground.has_surface(after, B, "fire"), "Chain borrows Fire relay without consuming it %s" % [resolved["chain_hits"].map(func(hit: Dictionary) -> Array: return [hit.get("kind"), hit.get("id"), hit.get("from"), hit.get("to")])])
	expect((resolved["forecast"]["surface_preview_arcs"] as Array).any(func(arc: Dictionary) -> bool:
		return arc["kind"] == "relay" and arc["to"] == B
	), "Chain route draws the new relay")
	_flash(before, after, "live_ground")
	var no_chain: Dictionary = Fixture.ranged()
	no_chain["element"] = "lightning"
	var neg: Dictionary = combat.apply_player_action(before, no_chain, T)
	expect(C.hp(neg, 2) == C.hp(before, 2) and not _has_event(neg, "live_ground"), "Live Ground leaves ordinary conduction unchanged")
	var steps: Array[Dictionary]
	after = combat.prepare_next_player_turn(before, steps)
	expect(C.hp(after, 2) == C.hp(before, 2) - 3 and C.hp(after, 1) == C.hp(before, 1), "Thunderhead hits each Electrified enemy only")
	var lethal: Dictionary = before.duplicate(true)
	lethal["enemies"][2]["hp"] = 3
	lethal = combat.prepare_next_player_turn(lethal)
	expect(C.hp(lethal, 2) == 0 and lethal["death_bonus_card_plays_this_turn"] == 0, "A skill kill has no card-play credit")
	expect(steps.size() == 1 and steps[0]["tiles"] == [D] and after["player"]["hp"] == before["player"]["hp"], "Thunderhead submits visible strike and spares hero")
	_flash(before, after, "thunderhead")
	var hidden: Dictionary = before.duplicate(true)
	hidden["umbra"]["stage"] = "heart"
	steps.clear()
	after = combat.prepare_next_player_turn(hidden, steps)
	expect(steps.size() == 1 and steps[0]["tiles"].is_empty() and C.hp(after, 2) == C.hp(before, 2) - 3, "Thunderhead hits hidden foes without exposing a strike tile")
	neg = combat.prepare_next_player_turn(Fixture.board(combat, before["skill_ranks"]))
	expect(not _has_event(neg, "thunderhead"), "Thunderhead ignores a turn with no Electrified enemies")

func _check_air() -> void:
	var before: Dictionary = Fixture.board(combat, {"battering_wind": 3, "off_balance": 1, "stormwall": 1})
	var resolved: Dictionary = _result(before, Fixture.push(), T, "Off Balance")
	var after: Dictionary = resolved["state"]
	for id: int in [1, 3]:
		expect(C.hp(before, id) - C.hp(after, id) == 5, "Battering Wind adds 3 on each enemy collision party id=%d delta=%d" % [id, C.hp(before, id) - C.hp(after, id)])
		expect(combat.stagger_delays_between(before, after).get(id, 0) == 4, "Off Balance delays each enemy collision party by 4 %s" % combat.stagger_delays_between(before, after))
	var markers: Array = resolved["forecast"].get("collision_markers", [])
	expect(markers.size() == 1 and markers[0].get("stagger_delays", {}).size() == 2, "Collision forecast carries both Stagger amounts")
	scene.set("_selected_card_index", 0)
	scene.set("_hover_resolved_preview_state", after)
	scene.set("_hover_resolved_preview_key", scene.call("_pass_preview_key", T, false))
	expect(scene.call("_turn_order_stagger_preview_delays") == combat.stagger_delays_between(before, after), "Turn-order preview displays resolved Stagger")
	_flash(before, after, "off_balance")
	var open_board: Dictionary = Fixture.ice(combat, before["skill_ranks"])
	expect(not _has_event(combat.apply_player_action(open_board, Fixture.push(), T), "off_balance"), "Off Balance ignores an open Push")
	expect(not _has_event(combat.prepare_next_player_turn(before), "stormwall"), "Stormwall ignores nonadjacent enemies")
	before["player"]["pos"] = T
	before["enemies"][0]["pos"] = T + Vector2i.UP
	before["enemies"][2]["pos"] = T + Vector2i.RIGHT * 2
	before["illusions"] = [{"id": 1, "pos": T + Vector2i.UP * 2, "hp": 4, "max_hp": 4}]
	var steps: Array[Dictionary]
	after = combat.prepare_next_player_turn(before, steps)
	expect(steps.size() == 2 and after["enemies"][0]["pos"] == before["enemies"][0]["pos"], "Stormwall resolves north and then east, including blocked pushes")
	expect(after["illusions"][0]["hp"] == 2 and after["player"]["hp"] == before["player"]["hp"], "Stormwall resolves the same friendly blocker damage as Push 1")
	expect(_has_event(after, "off_balance") and C.hp(before, 3) - C.hp(after, 3) == 5, "Stormwall owns collisions")
	_flash(before, after, "stormwall")
	var anchored: Dictionary = Fixture.board(combat, {"stormwall": 1})
	anchored["player"]["pos"] = T + Vector2i.LEFT
	anchored["enemies"][0]["anchored"] = true
	var settled: Dictionary = combat.prepare_next_player_turn(anchored)
	expect(settled["enemies"][0]["pos"] == T and not _has_event(settled, "stormwall"), "Stormwall skips an Anchored enemy")

func _check_earth() -> void:
	var before: Dictionary = Fixture.board(combat, {"granite": 3, "rockfall": 1, "living_rock": 1})
	var tile: Vector2i = T + Vector2i.UP
	expect(Terrain.raise_outcrop(combat, before, tile, 2, {"actor_kind": "player"}), "Player raises Outcrop")
	var burst: Dictionary = {"type": "burst_terrain", "range": 5, "damage": 0}
	var resolved: Dictionary = _result(before, burst, tile, "Rockfall")
	var after: Dictionary = resolved["state"]
	expect(C.hp(before, 1) - C.hp(after, 1) == 5 and after["terrain"][0]["hp"] == 0, "Rockfall deals 5 to the adjacent enemy")
	expect(resolved["forecast"].get("damage_preview", {}).has("enemy_1"), "Rockfall appears in enemy damage preview")
	_flash(before, after, "rockfall")
	var legacy: Dictionary = before.duplicate(true)
	legacy["terrain"][0].erase("raised_by_player")
	expect(not _has_event(combat.apply_player_action(legacy, burst, tile), "rockfall"), "Old Outcrop ownership does not imply Rockfall")
	var hit: Dictionary = {"type": "melee", "damage": 1}
	before["player"]["pos"] = T + Vector2i.LEFT
	before["player"]["stoneskin"] = 1
	before["enemies"][0]["intent"] = {"id": "skl02_hit", "actions": [hit]}
	Retaliate.gain(before, {"amount": 2})
	after = combat.resolve_enemy_turn_with_steps(before, 0, true, false)["state"]
	expect(after["player"]["stoneskin"] == 0 and C.hp(before, 1) - C.hp(after, 1) == 5, "Living Rock adds to card Retaliate on the hit that uses the last Stoneskin")
	expect(Retaliate.player_badges(before, [])[0]["count"] == 5 and Retaliate.totals(after, [])["amount"] == 2, "Living Rock updates hero chips while Stoneskin applies")
	_flash(before, after, "living_rock")
	before["player"]["stoneskin"] = 0
	expect(not _has_event(combat.resolve_enemy_turn_with_steps(before, 0, true, false)["state"], "living_rock"), "Living Rock ignores hits without Stoneskin")

func _check_light() -> void:
	var before: Dictionary = Fixture.board(combat, {"lamplight": 3, "afterimage": 1, "dawn": 1})
	var after: Dictionary = _result(before, BLINK, H + Vector2i.UP, "Afterimage", false)["state"]
	expect(after["illusions"].size() == 1 and after["illusions"][0]["pos"] == H and after["illusions"][0]["hp"] == 2, "First Blink leaves Illusion 2")
	_flash(before, after, "afterimage")
	var again: Dictionary = combat.apply_player_action(after, BLINK, H + Vector2i.UP * 2)
	expect(again["illusions"].size() == 1 and again["skill_event_revision"] == after["skill_event_revision"], "Afterimage ignores the second Blink this turn")
	again = combat.prepare_next_player_turn(again)
	again = combat.apply_player_action(again, BLINK, H + Vector2i.UP * 2 + Vector2i.RIGHT)
	expect(again["illusions"].size() == 2, "Afterimage re-arms at turn start")
	var no_light: Dictionary = before.duplicate(true)
	expect(not _has_event(combat.apply_player_action(no_light, Fixture.ranged(30), T), "dawn"), "Dawn ignores a death outside Light")
	before["deck"]["draw"] = TEST_DECK.duplicate()
	before = combat.apply_player_action(before, {"type": "illuminate", "range": 5, "radius": 1}, T)
	after = _result(before, Fixture.ranged(30), T, "Dawn", false)["state"]
	expect(after["deck"]["hand"].size() == before["deck"]["hand"].size() + 1, "Dawn draws one on the first lit death")
	_flash(before, after, "dawn")
	again = combat.apply_player_action(after, Fixture.ranged(30), B)
	expect(again["deck"]["hand"].size() == after["deck"]["hand"].size(), "Dawn ignores the second lit death this turn")
	var fatigue: Dictionary = before.duplicate(true)
	fatigue["deck"]["discard"] = TEST_DECK.duplicate()
	fatigue["deck"]["draw"] = []
	fatigue = combat.apply_player_action(fatigue, Fixture.ranged(30), T)
	expect(fatigue["deck"]["cycles"] == 1 and fatigue["player"]["hp"] == before["player"]["hp"] - before["deck"]["fatigue_base"], "Dawn uses ordinary reshuffle Fatigue")
	var full: Dictionary = before.duplicate(true)
	while full["deck"]["hand"].size() < combat.MAX_HAND_SIZE:
		preload("res://scripts/combat_hand_instances.gd").append(full["deck"], "quick_stab")
	full = combat.apply_player_action(full, Fixture.ranged(30), T)
	expect(full["deck"]["hand"].size() == combat.MAX_HAND_SIZE and _has_event(full, "dawn"), "Dawn respects the hand cap")
	var move_state: Dictionary = Fixture.board(combat, before["skill_ranks"])
	move_state = combat.apply_player_action(move_state, {"type": "move", "range": 3}, H + Vector2i.UP)
	expect(not _has_event(move_state, "afterimage"), "Afterimage ignores ordinary movement")

func _check_ice() -> void:
	var before: Dictionary = Fixture.ice(combat, {"bitter_cold": 3, "creeping_frost": 1, "deep_winter": 1})
	before["player"]["pos"] = T + Vector2i.LEFT
	var action: Dictionary = Fixture.ranged()
	action["push"] = 1
	var resolved: Dictionary = _result(before, action, T, "Creeping Frost and Deep Winter")
	var after: Dictionary = resolved["state"]
	expect(Ground.has_surface(after, B, "ice") and not Ground.has_surface(after, T + Vector2i.LEFT, "ice"), "Creeping Frost spreads Ice and skips hero")
	expect(after["enemies"][0]["pos"] == B and after["enemies"][0]["immobilize"] and after["enemies"][0]["expose"] == 5, "Deep Winter Immobilizes and ordinary Ice Exposes")
	expect(resolved["forecast"].get("surface_status_preview", {}).get("enemy_1", {}).get("immobilize", false), "Push preview displays Immobilize")
	expect((resolved["forecast"]["surface_preview_events"] as Array).any(func(e: Dictionary) -> bool:
		return e["kind"] == "surface_created" and e["surface"] == "ice" and e["tile"] == B
	), "Creeping Frost previews the new Ice")
	_flash(before, after, "creeping_frost")
	_flash(before, after, "deep_winter")
	var no_ice: Dictionary = Fixture.ice(combat, before["skill_ranks"])
	Ground.remove(no_ice, T, "ice")
	var neg: Dictionary = combat.apply_player_action(no_ice, action, T)
	expect(not _has_event(neg, "creeping_frost") and not _has_event(neg, "deep_winter"), "No ice means no spread and no Ice-entry status")
	var immobilized: Dictionary = after.duplicate(true)
	immobilized["enemies"][0]["intent"] = {"id": "skl02_move", "actions": [{"type": "move_toward", "range": 2}]}
	immobilized = combat.resolve_enemy_turn_with_steps(immobilized, 0, true, false)["state"]
	expect(immobilized["enemies"][0]["pos"] == B and not immobilized["enemies"][0]["immobilize"], "Ice entry locks enemy movement for the next activation")
	var ground_damage: Dictionary = before.duplicate(true)
	ground_damage["damage_context"] = {"source_kind": "surface_fire", "actor_kind": "player"}
	expect(not _has_event(combat._damage_enemy(ground_damage, 0, 3, false), "creeping_frost"), "Ground damage is not a Creeping Frost hit")
	var started: Dictionary = combat._surface_contact(before.duplicate(true), "enemy", 1, combat.INVALID_TILE, true)
	expect(not _has_event(started, "deep_winter"), "Starting an activation on Ice does not trigger Deep Winter")

func _check_opening() -> void:
	var before: Dictionary = Fixture.lightning(combat, {})
	var layout: Dictionary = {
		"name": before["room_name"], "type": "combat", "grid": before["grid"],
		"player_start": before["player"]["pos"], "enemies": before["enemies"],
		"surfaces": before["surfaces"],
	}
	var profile: Dictionary = {"skill_ranks": {"thunderhead": 1}, "deck_cards": TEST_DECK, "hp": 24, "max_hp": 24}
	var cursor: Dictionary = combat.begin_combat_creation(Fixture.SEED, layout, profile)
	cursor["capture_skill_opening"] = true
	while not combat.advance_combat_creation(cursor): pass
	var state: Dictionary = cursor["state"]
	expect(state["turn"] == 1 and C.hp(state, 2) == C.hp(before, 2) - 3, "Thunderhead runs at the first player activation")
	expect(cursor.get("opening_skill_steps", []).size() == 1 and not state.has("opening_skill_steps"), "First-turn playback receipt stays outside saved combat state")

func _check_continue() -> void:
	var profile: Dictionary = OpeningBoonFixture.unlocked_profile()
	profile["level"] = 12
	profile["skill_ranks"] = {"granite": 1, "rockfall": 1, "lamplight": 3, "afterimage": 1, "dawn": 1, "kindling": 3}
	var before: Dictionary = Fixture.board(combat, profile["skill_ranks"])
	before["deck"]["draw"] = TEST_DECK.duplicate()
	var outcrop: Vector2i = T + Vector2i.UP
	Terrain.raise_outcrop(combat, before, outcrop, 2, {"actor_kind": "player"})
	before = combat.apply_player_action(before, BLINK, H + Vector2i.UP)
	before = combat.apply_player_action(before, {"type": "illuminate", "range": 7, "radius": 1}, T)
	before = combat.apply_player_action(before, Fixture.ranged(30), T)
	var run: Dictionary = _valid_combat_run(profile)
	run = RunEngine.new().set_combat_state(run, before)
	run["player_hp"] = before["player"]["hp"]
	run["player_max_hp"] = before["player"]["max_hp"]
	expect(ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(run), "Write a mid-combat skill checkpoint")
	expect(not ProgressionStore.load_saved_run().is_empty(), "Saved battle is readable through the production loader")
	var menu: Node = await _instantiate_menu()
	current_scene = menu
	expect(not menu.continue_button.disabled, "Title enables Continue for staged combat")
	var continued: Node = await _continue_through_cover()
	if continued == null: return
	var state: Dictionary = continued.get("_combat_state")
	expect(bool(state["terrain"][0].get("raised_by_player", false)), "Continue retains player-raised Outcrop provenance")
	expect(bool(state["turn_flags"].get("skill_afterimage", false)) and bool(state["turn_flags"].get("skill_dawn", false)), "Continue retains both once-per-turn flags")
	expect(not continued.get("_skill_playback").groups.size(), "Continue does not replay an old skill flash")
	var rev: int = state["skill_event_revision"]
	state = combat.apply_player_action(state, BLINK, H + Vector2i.UP * 2)
	state = combat.apply_player_action(state, Fixture.ranged(30), B)
	expect(state["skill_event_revision"] == rev, "Continued turn does not replay Afterimage or Dawn")
	await _free_continued_scene(continued)

func _check_pass_boundary() -> void:
	var state: Dictionary = Fixture.ice(combat, {"thunderhead": 1, "stormwall": 1})
	var hero: Vector2i = T + Vector2i.LEFT
	state["player"]["pos"] = hero
	state["deck"]["draw"] = []
	state["deck"]["discard"] = TEST_DECK.duplicate()
	Fixture.place(state, T, "electrified")
	state["enemies"][0]["hp"] = 3
	state["enemies"][1]["pos"] = hero + Vector2i.UP
	state["turn_queue"] = [combat._player_actor_entry(2, 0)]
	state["current_actor"] = {"kind": "transition"}
	var forecast: Dictionary = combat.preview_revealed_enemy_actions_before_player_turn_with_steps(state, true)
	var live: Dictionary = combat.advance_one_activation_with_steps(state)["state"]
	expect(forecast["state"]["enemies"] == live["enemies"], "Pass and live share Thunderhead damage and Stormwall push")
	expect(live["skill_events"].map(func(event: Dictionary) -> String: return event["skill_id"]) == ["thunderhead", "stormwall"], "Thunderhead resolves before Stormwall")
	expect(forecast["state"]["skill_events"] == live["skill_events"], "Pass predicts both skill triggers in live order")
	for enemy: Dictionary in state["enemies"]:
		if enemy["id"] != 1:
			enemy["hp"] = 0
	forecast = combat.preview_revealed_enemy_actions_before_player_turn_with_steps(state, true)
	live = combat.advance_one_activation_with_steps(state)["state"]
	expect(combat.combat_outcome(forecast["state"]) == "victory" and forecast["state"]["deck"] == live["deck"], "Lethal Thunderhead ends Pass at the live victory boundary")
	expect(forecast["fatigue_loss"] == 0 and forecast["state"]["player"]["hp"] == state["player"]["hp"] and not _has_event(forecast["state"], "stormwall"), "A turn that ends with Thunderhead has no Stormwall, Draw or Fatigue")
	state["skill_ranks"] = {}
	forecast = combat.preview_revealed_enemy_actions_before_player_turn_with_steps(state, true)
	expect(forecast["fatigue_loss"] > 0 and forecast["state"]["skill_events"].is_empty(), "Pass retains real Fatigue when the last enemy survives")

func _check_special_retaliate() -> void:
	for variant: String in ["erupt", "lob_land", "chain_discharge", "refraction"]:
		var before: Dictionary = Fixture.board(combat, {"living_rock": 1})
		before["player"]["pos"] = T + Vector2i.LEFT
		before["player"]["stoneskin"] = 1
		var source: Dictionary = before["enemies"][0]
		var action: Dictionary = {}
		match variant:
			"erupt":
				source["type"] = "burrow_grub"
				source["burrowed"] = true
				source["erupt_tile"] = before["player"]["pos"]
				action = {"type": "erupt", "damage": 2, "push": 0}
			"lob_land":
				source["type"] = "slag_mortar"
				source["lob_center"] = before["player"]["pos"]
				source["lob_tiles"] = [source["lob_center"]]
				action = {"type": "lob_land", "center_damage": 2, "arm_damage": 1, "surface": "fire"}
			"chain_discharge":
				source["type"] = "storm_capacitor"
				action = {"type": "chain_discharge", "damage": 2, "jumps": 0, "first_range": 4}
			"refraction":
				source["type"] = "glacial_mirror"
				action = {"type": "aoe", "pattern_line": 4, "damage": 2}
		Retaliate.gain(before, {"amount": 2})
		var after: Dictionary = combat._resolve_enemy_action(before.duplicate(true), 0, action)
		expect(after["player"]["stoneskin"] == 0 and C.hp(before, 1) - C.hp(after, 1) == 5 and _has_event(after, "living_rock"), variant + " samples the last Stoneskin before damage")
		before["player"]["stoneskin"] = 0
		after = combat._resolve_enemy_action(before.duplicate(true), 0, action)
		expect(C.hp(before, 1) - C.hp(after, 1) == 2 and not _has_event(after, "living_rock"), variant + " retains card Retaliate alone without Stoneskin")

func _check_force_attribution() -> void:
	var before: Dictionary = Fixture.ice(combat, {"off_balance": 1, "creeping_frost": 1})
	var illusion_tile: Vector2i = T + Vector2i.LEFT
	before["relics"] = ["hollow_puppet"]
	before = combat._create_illusion(before, illusion_tile, 3)
	var resolved: Dictionary = _result(before, Fixture.push(), illusion_tile, "Puppet Collision")
	var after: Dictionary = resolved["state"]
	expect(_has_event(after, "off_balance") and _has_event(after, "creeping_frost"), "Puppet shatter is both a player Collision and a player hit")
	var markers: Array = resolved["forecast"].get("collision_markers", [])
	expect(markers.size() == 1 and int(markers[0].get("stagger_delays", {}).get("enemy_1", 0)) == 4, "Puppet collision tooltip data includes the blocker’s delay")
	scene.set("_selected_card_index", 0)
	scene.set("_hover_resolved_preview_state", after)
	scene.set("_hover_resolved_preview_key", scene.call("_pass_preview_key", illusion_tile, false))
	expect(scene.call("_turn_order_stagger_preview_delays").get(1, 0) == 4, "Puppet hover delays the blocker in the turn-order forecast")
	var no_ice: Dictionary = before.duplicate(true)
	Ground.remove(no_ice, T, "ice")
	expect(not _has_event(combat.apply_player_action(no_ice, Fixture.push(), illusion_tile), "creeping_frost"), "Puppet does not spread Ice from ordinary floor")
	var meteor: Dictionary = Fixture.ice(combat, {"creeping_frost": 1})
	meteor["meteor_marks"] = [{"tiles": [T], "damage": 3, "surface": "fire", "element": "fire", "card_id": "meteorfall"}]
	after = combat.prepare_next_player_turn(meteor)
	expect(_has_event(after, "creeping_frost") and Ground.has_surface(after, T + Vector2i.UP, "ice"), "Meteorfall is a player card hit even at turn start")
	Ground.remove(meteor, T, "ice")
	expect(not _has_event(combat.prepare_next_player_turn(meteor), "creeping_frost"), "Off-Ice Meteorfall has no Creeping Frost")
	var trap: Dictionary = Fixture.ice(combat, {"off_balance": 1, "creeping_frost": 1})
	trap["grid"][T.y][T.x + 1] = "wall"
	trap["traps"] = [{"type": "trap", "pos": T + Vector2i.LEFT, "element": "air", "damage": 1, "armed": true}]
	trap["damage_context"] = {"actor_kind": "player", "source_kind": "direct_attack", "player_card": true}
	trap = combat._trigger_trap_at_index(trap, 0)
	var collision: Array = trap["surface_events"].filter(func(event: Dictionary) -> bool: return event["kind"] == "force_collision")
	expect(collision.size() == 1 and collision[0]["source"].get("actor_kind") == "player"
		and collision[0]["source"].get("causal_source_kind") == "trap", "Hero-triggered Air wake Collision keeps player attribution and trap causality")
	expect(not _has_event(trap, "off_balance") and not _has_event(trap, "creeping_frost"), "Trap Collision triggers neither skill")

func _check_puppet_wind() -> void:
	var illusion_tile: Vector2i = T + Vector2i.LEFT
	var action: Dictionary = Fixture.push()
	action["amount"] = 2
	for rank: int in [0, 2]:
		var before: Dictionary = Fixture.board(combat, {"battering_wind": rank} if rank > 0 else {})
		before["relics"] = ["hollow_puppet"]
		before = combat._create_illusion(before, illusion_tile, 3)
		var resolved: Dictionary = _result(before, action, illusion_tile, "Puppet Battering Wind rank %d" % rank)
		var after: Dictionary = resolved["state"]
		var damage: int = 3 + 2 * rank
		var markers: Array = resolved["forecast"].get("collision_markers", [])
		var preview: Dictionary = scene._damage_preview_between_states(before, after)
		expect(C.hp(before, 1) - C.hp(after, 1) == damage, "Two unmoved Puppet tiles add the learned wind bonus to remaining Illusion Health")
		expect(markers.size() == 1 and markers[0]["blocker_damage"] == damage, "Puppet Collision tooltip uses resolved blocker damage")
		expect(preview["enemy_1"]["hp_loss"] == damage, "Puppet damage preview uses resolved blocker damage")

func _check_storm_crown() -> void:
	for on_ice: bool in [true, false]:
		var before: Dictionary = Fixture.board(combat, {"creeping_frost": 1})
		before["relics"] = ["storm_crown"]
		before["enemies"][0]["hp"] = 30
		before["enemies"][1]["pos"] = D
		if on_ice: Fixture.place(before, T, "ice")
		var action: Dictionary = Fixture.ranged()
		action["chain"] = 1
		var resolved: Dictionary = _result(before, action, T, "Storm Crown return on Ice %s" % on_ice)
		var after: Dictionary = resolved["state"]
		var ret: Array = resolved["chain_hits"].filter(func(beat: Dictionary) -> bool: return beat["kind"] == "rebound" and beat.get("enemy_id") == 1)
		var receipts: Array = after.get("skill_events", []).filter(func(event: Dictionary) -> bool: return event["skill_id"] == "creeping_frost")
		expect(ret.size() == 1 and C.hp(after, 1) == 24, "Storm Crown return damages a surviving enemy on either ground")
		expect(receipts.size() == (2 if on_ice else 0), "Both Storm Crown card hits spread Ice only against an enemy on Ice")

func _check_echo_ownership() -> void:
	var before: Dictionary = Fixture.board(combat, {"creeping_frost": 1})
	before["relics"] = ["mirror_triptych"]
	before = combat._create_illusion(before, T + Vector2i.LEFT, 3)
	Fixture.place(before, T, "ice")
	var action: Dictionary = Fixture.ranged()
	var first: Dictionary = combat.apply_player_action(before, action, B)
	var trace: Dictionary = {"echoes": []}
	var forecast: Dictionary = IllusionRelic.finish_echoes(combat, first.duplicate(true), trace)
	var committed: Dictionary = combat.finish_player_card(first, 0)
	expect(trace["echoes"].size() == 1 and C.hp(before, 1) - C.hp(committed, 1) == 2 and C.hp(forecast, 1) == C.hp(committed, 1), "Triptych actually echoes and hits the enemy on Ice in preview and commit")
	expect(not _has_event(committed, "creeping_frost") and not Ground.has_surface(committed, T + Vector2i.UP, "ice"), "The Illusion's hit cannot trigger Creeping Frost")
	var echoes: Array = committed["surface_events"].filter(func(event: Dictionary) -> bool: return event["kind"] == "illusion_echo")
	expect(echoes.size() == 1 and int(echoes[0]["source"]["illusion_id"]) == 1, "The echo's source identifies its acting Illusion")
	expect(_has_event(combat.apply_player_action(before, action, T), "creeping_frost"), "A hero hit on the same enemy triggers Creeping Frost")

func _check_echo_no_skill_parity() -> void:
	const ECHO_CARD_TARGET := Vector2i(4, 1)
	var before: Dictionary = Fixture.board(combat)
	before["relics"] = ["mirror_triptych", "millstone_fob"]
	before["enemies"][1]["pos"] = ECHO_CARD_TARGET
	before["grid"][B.y][B.x] = "wall"
	var origin: Vector2i = T + Vector2i.LEFT
	before = combat._create_illusion(before, origin, 3)
	var action: Dictionary = Fixture.ranged()
	action["push"] = 1
	action["force_direction"] = Vector2i.RIGHT
	var first: Dictionary = combat.apply_player_action(before, action, ECHO_CARD_TARGET)
	var trace: Dictionary = {"echoes": []}
	var forecast: Dictionary = IllusionRelic.finish_echoes(combat, first.duplicate(true), trace)
	var after: Dictionary = combat.finish_player_card(first, 0)
	var events: Array = after["surface_events"].filter(func(event: Dictionary) -> bool: return event["kind"] == "illusion_echo")
	expect(trace["echoes"].size() == 1 and events.size() == 1, "No-skill Triptych actually copies the Push attack")
	if events.size() != 1:
		return
	var event: Dictionary = events[0]
	var expected: Dictionary = {"kind": "illusion_echo", "sequence": 3, "rules_version": 5, "illusion_id": 1, "from": origin, "target": T, "source": {
		"actor_kind": "player", "actor_id": -1, "card_id": "chain_bolt", "action_type": "ranged",
		"player_card": true, "source_kind": "illusion_echo", "illusion_id": 1}}
	expect(event == expected, "No-skill Triptych keeps the skl-01 echo payload: %s" % event)
	expect(Ground.has_surface(after, T, "rubble") and Ground.has_surface(forecast, T, "rubble"),
		"Echoed Push Collision into a wall lays Millstone Fob Rubble in preview and commit")
	expect(after["enemies"][0]["pos"] == T and C.hp(after, 1) == 10 and C.hp(forecast, 1) == C.hp(after, 1)
		and after["illusions"][0]["hp"] == 2, "No-skill Triptych keeps the skl-01 blocked position, damage, and Illusion cost")
	var skilled: Dictionary = before.duplicate(true)
	skilled["skill_ranks"] = {"battering_wind": 3, "off_balance": 1}
	var skilled_first: Dictionary = combat.apply_player_action(skilled, action, ECHO_CARD_TARGET)
	var skilled_after: Dictionary = combat.finish_player_card(skilled_first, 0)
	expect(C.hp(skilled_after, 1) == C.hp(after, 1) and not _has_event(skilled_after, "off_balance")
		and Ground.has_surface(skilled_after, T, "rubble"), "Echo Collision keeps Millstone Fob and skips hero force skills")

func _check_echo_cascades() -> void:
	const HERO_AIM := Vector2i(4, 1)
	const HERO_CAST := Vector2i(3, 2)
	const ECHO_ORIGIN_FIELD := "_echo_skill_origin"
	for mode: String in ["chain_rebound", "powder_keg_burst", "rockfall", "deep_winter", "firestorm", "dawn"]:
		var is_keg: bool = mode == "powder_keg_burst"
		var is_crown: bool = mode == "chain_rebound"
		var is_outcrop: bool = mode == "rockfall"
		var ownership_case: bool = is_keg or is_crown or is_outcrop
		var rank: String = "creeping_frost" if ownership_case else mode
		var before: Dictionary = Fixture.board(combat, {rank: 1})
		before["relics"] = ["mirror_triptych", "millstone_fob"]
		before["player"]["pos"] = HERO_CAST
		before["enemies"][0]["hp"] = 20
		before["enemies"][1]["pos"] = HERO_AIM
		before["enemies"][2]["pos"] = Vector2i(8, 7)
		before["enemies"][3]["pos"] = Vector2i(9, 7)
		before = combat._create_illusion(before, T + Vector2i.LEFT, 3)
		var action: Dictionary = Fixture.ranged(8)
		if is_crown:
			before["relics"].append("storm_crown")
			action = combat.card_play_actions("chain_bolt", before)[0]
		if is_keg:
			action = combat.card_play_actions("razor_gale", before)[0]
			before["terrain"] = [{"id": "echo_keg", "kind": "powder_keg", "pos": B, "hp": 1, "max_hp": 1, "burst_damage": 4, "owner_kind": "player"}]
		if is_outcrop:
			before["skill_ranks"]["rockfall"] = 1
			before["terrain"] = [{"id": "echo_outcrop", "kind": "crag_outcrop", "pos": B, "hp": 1, "max_hp": 1, "raised_by_player": true}]
			action["push"] = 1
		if ownership_case:
			Fixture.place(before, T, "ice")
		if is_keg or is_outcrop or mode == "deep_winter":
			action["force_direction"] = Vector2i.RIGHT
		if mode == "deep_winter":
			action["push"] = 1
			Fixture.place(before, B, "ice")
		if mode in ["firestorm", "dawn"]:
			before["enemies"][0]["hp"] = 3
			if mode == "firestorm":
				Fixture.place(before, T, "fire")
			else:
				before = combat._create_umbra_light_source(before, T, {"radius": 1, "silent": true})
		var first: Dictionary = combat.apply_player_action(before, action, HERO_AIM)
		var trace: Dictionary = {"echoes": []}
		var forecast: Dictionary = IllusionRelic.finish_echoes(combat, first.duplicate(true), trace)
		var after: Dictionary = combat.finish_player_card(first.duplicate(true), 0)
		expect(trace["echoes"].size() == 1 and C.hp(after, 1) < C.hp(first, 1) and C.hp(after, 1) == C.hp(forecast, 1),
			"Triptych hits the primary enemy in preview and commit for " + mode)
		if is_crown and trace["echoes"].size() == 1:
			var rebound: Array = trace["echoes"][0]["chain_hits"].filter(func(hit: Dictionary) -> bool:
				return hit["kind"] == "rebound" and hit.get("enemy_id") == 1)
			expect(rebound.size() == 1 and C.hp(first, 1) - C.hp(after, 1) == 3, "The echoed Chain Bolt and Storm Crown return both damage the enemy on Ice")
		if is_keg:
			var blasts: Array = after["surface_events"].filter(func(event: Dictionary) -> bool: return event["kind"] == "powder_keg_burst")
			expect(blasts.size() == 1 and int(after["terrain"][0]["hp"]) == 0 and C.hp(first, 1) - C.hp(after, 1) == 10,
				"The echoed Push hits the enemy on Ice and breaks the Powder Keg, whose Burst hits the enemy")
		if is_outcrop:
			expect(_has_event(after, "rockfall") and _has_event(forecast, "rockfall") and int(after["terrain"][0]["hp"]) == 0,
				"Echo destruction of a player-raised Outcrop triggers Rockfall")
		if mode == "firestorm":
			var delayed: Dictionary = first.duplicate(true)
			delayed["_surface_damage_batch"] = true
			delayed = IllusionRelic.finish_echoes(combat, delayed)
			var deaths: Array = delayed.get("_surface_pending_deaths", [])
			expect(not delayed.has(ECHO_ORIGIN_FIELD) and deaths.size() == 1 and deaths[0].get(ECHO_ORIGIN_FIELD) == 1,
				"An echo carries its ownership in the queued death until the batch flushes")
			delayed = combat._flush_surface_deaths(delayed)
			expect(_has_event(delayed, "firestorm") and not delayed.has(ECHO_ORIGIN_FIELD),
				"Flushing an echo death preserves Firestorm and restores outer ownership")
		expect(_has_event(after, rank) == not ownership_case and _has_event(forecast, rank) == not ownership_case,
			"Echo cascade preserves the skill ownership rule for " + mode)

func _check_echo_chain_ownership() -> void:
	const CHAIN_FAR_TILE := Vector2i(6, 4)
	const CHAIN_OTHER_TILES := [Vector2i(4, 1), Vector2i(9, 7)]
	for relay: bool in [false, true]:
		var ranks: Dictionary = {"live_ground": 1} if relay else {"conductor": 1}
		var before: Dictionary = Fixture.board(combat, ranks)
		before["relics"] = ["mirror_triptych"]
		before["enemies"][1]["pos"] = CHAIN_OTHER_TILES[0]
		before["enemies"][2]["pos"] = CHAIN_FAR_TILE
		before["enemies"][3]["pos"] = CHAIN_OTHER_TILES[1]
		before = combat._create_illusion(before, T + Vector2i.LEFT, 3)
		if relay: Fixture.place(before, B, "ice")
		var action: Dictionary = Fixture.ranged()
		action["chain"] = 1
		var hero: Dictionary = combat.apply_player_action(before, action, T)
		expect(C.hp(hero, 2) < C.hp(before, 2) and _has_event(hero, "live_ground") == relay,
			"Hero Chain reaches the second enemy using %s" % ("Live Ground" if relay else "Conductor"))
		var first: Dictionary = combat.apply_player_action(before, action, CHAIN_OTHER_TILES[0])
		var trace: Dictionary = {"echoes": []}
		var forecast: Dictionary = IllusionRelic.finish_echoes(combat, first.duplicate(true), trace)
		var after: Dictionary = combat.finish_player_card(first, 0)
		expect(trace["echoes"].size() == 1 and C.hp(after, 1) == C.hp(first, 1) - 2,
			"The Illusion's Chain reaches its primary enemy")
		expect(C.hp(after, 2) == C.hp(first, 2) and C.hp(forecast, 2) == C.hp(first, 2),
			"Echoed Chain skips the additional reach from %s in preview and commit" % ("Live Ground" if relay else "Conductor"))
		expect(not _has_event(after, "live_ground") and not _has_event(forecast, "live_ground"), "Echoed Chain cannot trigger Live Ground")
	var melee_board: Dictionary = Fixture.board(combat, {"reavers_edge": 3})
	var melee_echo: Dictionary = {"type": "melee", "damage": 4, "_illusion_echo": true}
	expect(combat.final_damage_for_player_action(melee_board, melee_echo) == 4, "Echoed melee damage skips the hero's Reaver's Edge bonus")

func _check_enemy_trap_owner() -> void:
	var after: Dictionary = Fixture.enemy_air_trap(combat)
	var collisions: Array = after["surface_events"].filter(func(event: Dictionary) -> bool: return event["kind"] == "force_collision")
	expect(after["traps"].is_empty() and collisions.size() == 1, "An enemy step triggers the Air trap and the wake collides")
	expect(collisions.size() == 1 and collisions[0]["source"]["actor_kind"] == "trap" and collisions[0]["source"]["actor_id"] == after["enemies"][2]["id"], "Trap force keeps the triggering enemy's actor ID")

func _check_chain_riders() -> void:
	for card_id: String in ["storm_relay", "thunderline", "storm_jar"]:
		for ground: String in ["ice", "rubble", "electrified"]:
			var before: Dictionary = Fixture.board(combat, {"live_ground": 1, "conductor": 1})
			before["enemies"][1]["pos"] = Vector2i(1, 1)
			before["enemies"][2]["pos"] = Vector2i(8, 4)
			before["enemies"][3]["pos"] = Vector2i(9, 8)
			Fixture.place(before, Vector2i(6, 4), ground)
			var action: Dictionary = combat.card_play_actions(card_id, before)[0]
			if action["type"] == "aoe":
				action["pattern"] = [[0, 0]]
			var resolved: Dictionary = combat.surface_preview_for_player_action(before, action, T)
			var after: Dictionary = resolved["state"]
			expect(C.hp(after, 2) < C.hp(before, 2) and after == combat.apply_player_action(before, action, T), card_id + " reaches the enemy through " + ground)
			expect(int(after["enemies"][2].get("shock", 0)) == (1 if ground == "electrified" else 0), card_id + " Shock requires an electrical relay on " + ground)

func _paint_arrivals(state: Dictionary, ground: String) -> void:
	for y: int in state["grid"].size():
		for x: int in state["grid"][y].size():
			Fixture.place(state, Vector2i(x, y), ground)

func _check_ice_arrivals() -> void:
	const SnareSuite = preload("res://tests/suites/snare_suite.gd")
	for ground: String in ["ice", "rubble"]:
		var on_ice: bool = ground == "ice"
		var base: Dictionary = Fixture.board(combat, {"deep_winter": 1})
		_paint_arrivals(base, ground)
		var survival: Dictionary = base.duplicate(true)
		survival["objective"] = {"type": "survive", "target_clock": 30, "next_reinforcement_clock": 5, "reinforcement_interval": 5, "reinforcement_pool": ["crawler"]}
		survival["initiative_clock"] = 5
		var steps: Array[Dictionary] = combat._spawn_due_survival_reinforcements(survival)
		expect(steps.size() == 1 and _arrival_status(steps[0]["spawned_enemies"][0], on_ice), "Survival reinforcement enters " + ground)
		var summoned: Dictionary = combat._enemy_summon_minions(base.duplicate(true), 0, {"minion_type": "rime_whelp", "count": 1})
		expect(summoned["enemies"].size() == 5 and _arrival_status(summoned["enemies"].back(), on_ice), "Ordinary summon enters " + ground)
		var snare: Dictionary = SnareSuite.battle("earth")
		snare["skill_ranks"] = {"deep_winter": 1}
		_paint_arrivals(snare, ground)
		snare = combat.finish_player_activation(snare)
		var hunter: Dictionary = snare["enemies"].back()
		expect(hunter.get("snare_hunter", false) and _arrival_status(hunter, on_ice), "Snare hunter enters " + ground)
		base["enemies"][0]["type"] = "burrow_grub"
		base["enemies"][0]["burrowed"] = true
		base["enemies"][0]["erupt_tile"] = T + Vector2i.UP
		var erupted: Dictionary = combat._resolve_enemy_action(base, 0, {"type": "erupt", "damage": 0, "push": 0})
		expect(erupted["enemies"][0]["pos"] == T + Vector2i.UP and _arrival_status(erupted["enemies"][0], on_ice), "Erupt relocation enters " + ground)

func _arrival_status(unit: Dictionary, on_ice: bool) -> bool:
	return int(unit.get("expose", 0)) == (2 if on_ice else 0) and bool(unit.get("immobilize", false)) == on_ice

func _check_fire_credit() -> void:
	var state: Dictionary = Fixture.board(combat, {"firestorm": 1})
	var fire_death: Vector2i = B + Vector2i.UP
	state["enemies"][1]["pos"] = fire_death
	Fixture.place(state, fire_death, "fire")
	state = combat.apply_player_action(state, Fixture.ranged(30), fire_death)
	expect(Ground.surface_at(state, B)["elemental_source"].get("skill_id") == "firestorm", "Comparison starts with live Firestorm Fire")
	state["enemies"][0]["hp"] = 1
	var base: int = int(state["death_bonus_card_plays_this_turn"])
	var ordinary: Dictionary = state.duplicate(true)
	Ground.remove(ordinary, B, "fire")
	var no_fire: Dictionary = ordinary.duplicate(true)
	Fixture.place(ordinary, B, "fire")
	for source_state: Dictionary in [state, ordinary]:
		var after: Dictionary = combat.apply_player_action(source_state, Fixture.push(), T)
		expect(C.hp(after, 1) == 0 and after["death_bonus_card_plays_this_turn"] == base + 1, "A card Push onto either Fire source receives the same kill credit")
	var safe: Dictionary = combat.apply_player_action(no_fire, Fixture.push(), T)
	expect(C.hp(safe, 1) == 1 and safe["death_bonus_card_plays_this_turn"] == base, "A Push without lethal Fire receives no kill credit")

func _check_stormwall_trap() -> void:
	var before: Dictionary = Fixture.ice(combat, {"stormwall": 1, "off_balance": 1})
	before["player"]["pos"] = T + Vector2i.LEFT
	before["enemies"][1]["pos"] = D + Vector2i.UP
	before["traps"] = [{"pos": B, "element": "air", "damage": 1, "armed": true}]
	var decoy_tile: Vector2i = B + Vector2i.DOWN
	before = combat._create_illusion(before, decoy_tile, 4)
	before["grid"][decoy_tile.y + 1][decoy_tile.x] = "wall"
	var live: Dictionary = combat.prepare_next_player_turn(before)
	var card: Dictionary = combat.apply_player_action(before, Fixture.push(), T)
	expect(live["enemies"] == card["enemies"] and live["illusions"] == card["illusions"] and live["traps"] == card["traps"], "Stormwall and Push 1 give the same Air trap, enemy and Illusion outcomes")
	expect(live["traps"].is_empty() and int(live["illusions"][0]["hp"]) == 2 and not _has_event(live, "off_balance"), "Trap wake collision damages the friendly Illusion under ordinary trap rules")
	before["traps"] = []
	live = combat.prepare_next_player_turn(before)
	expect(live["illusions"][0]["hp"] == 4 and live["illusions"][0]["pos"] == decoy_tile, "The same Push without an Air trap leaves the Illusion alone")

func _verify_push_baseline_checkout() -> bool:
	var output: Array
	var git_args := PackedStringArray(["-C", ProjectSettings.globalize_path("res://"), "rev-parse", "--verify", "HEAD"])
	var status: int = OS.execute("git", git_args, output)
	var revision: String = str(output[0]).strip_edges() if not output.is_empty() else ""
	if status == 0 and revision == PUSH_BASELINE_REVISION:
		return true
	printerr("SKL02 PUSH BASELINE REFUSED expected=%s actual=%s" % [PUSH_BASELINE_REVISION, revision])
	return false

func _record_push_baseline() -> void:
	scene._settings["reduced_motion"] = false
	scene._animation_lock = true
	var recorded: Dictionary = {"revision": PUSH_BASELINE_REVISION}
	for blocked: bool in [false, true]:
		recorded["blocked" if blocked else "open"] = await _sample_push_playback(blocked, false)
	var file: FileAccess = FileAccess.open(PUSH_BASELINE_PATH, FileAccess.WRITE)
	expect(file != null, "Open the Push baseline fixture for recording")
	if file != null:
		expect(file.store_string(JSON.stringify(recorded, "\t") + "\n"), "Write the Push baseline fixture")
		file.close()

func _sample_push_playback(blocked: bool, stormwall: bool, step_usec: int = PUSH_CLOCK_STEP_USEC) -> Dictionary:
	var before: Dictionary = Fixture.board(combat, {"stormwall": 1} if stormwall else {})
	before["player"]["pos"] = T + Vector2i.LEFT
	before["enemies"][0]["hp"] = 30
	before["enemies"][1]["hp"] = 30
	if not blocked:
		before["enemies"][1]["pos"] = D + Vector2i.UP
	Fixture.set_scene(scene, before)
	scene.beats.clear()
	scene.positions.clear()
	scene._render_board_state(before, {})
	scene._combat_pacing.start_sampling(step_usec)
	if stormwall:
		var steps: Array[Dictionary]
		combat._resolve_player_turn_start_skills(before.duplicate(true), steps)
		await scene._skill_playback.animate_turn_start(scene, before.duplicate(true), steps[0])
	else:
		var card: Dictionary = combat.card_play_actions(PUSH_CARD_ID, before).back()
		var after: Dictionary = combat.apply_player_action(before, card, T)
		await scene._animate_player_action_step(before, after, PUSH_CARD_ID, card, T)
	scene._combat_pacing.step_usec = 0
	return {"beats": scene.beats.duplicate(), "positions": scene.positions.duplicate()}

func _check_stormwall_playback() -> void:
	var baseline: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PUSH_BASELINE_PATH))
	expect(baseline.get("revision") == PUSH_BASELINE_REVISION, "The Push baseline records its historical checkout")
	var settings: Dictionary = scene._settings.duplicate(true)
	scene._settings["reduced_motion"] = false
	scene._animation_lock = true
	for blocked: bool in [false, true]:
		var fixture: String = "blocked" if blocked else "open"
		var card: Dictionary = await _sample_push_playback(blocked, false)
		var stormwall: Dictionary = await _sample_push_playback(blocked, true)
		var expected: Dictionary = baseline[fixture]
		for beat: Dictionary in expected["beats"]:
			beat["frames"] = beat["frames"].map(func(frame: float) -> int: return int(frame))
		expect(JSON.stringify(card) == JSON.stringify(expected), "Unskilled card Push 1 matches the recorded 4fa999c71 %s frames and Collision clock" % fixture)
		expect(JSON.stringify(stormwall) == JSON.stringify(expected), "Stormwall matches the recorded 4fa999c71 %s frames and Collision clock" % fixture)
		print("SKL02 PUSH PARITY %s samples=%d beats=%s" % [fixture, card["positions"].size(), card["beats"]])
	var dropped: Dictionary = await _sample_push_playback(false, false, PUSH_DROPPED_FRAMES_STEP_USEC)
	expect(dropped["positions"].size() < baseline["open"]["positions"].size(), "The recorder observes frames dropped by the production scheduler")
	print("SKL02 PUSH SCHEDULER normal=%d dropped=%d" % [baseline["open"]["positions"].size(), dropped["positions"].size()])
	var steps: Array[Dictionary]
	combat._resolve_player_turn_start_skills(Fixture.board(combat), steps)
	expect(steps.is_empty(), "An unlearned Stormwall schedules no Push playback")
	scene._settings = settings
	scene._animation_lock = false

func _check_rockfall_provenance() -> void:
	var place := {"type": "outcrop", "range": 4, "health": 2}
	var destroy := {"type": "burst_terrain", "range": 4, "damage": 0}
	var tile: Vector2i = T + Vector2i.UP
	for learned: bool in [false, true]:
		var before: Dictionary = Fixture.board(combat, {"rockfall": 1} if learned else {})
		var raised: Dictionary = combat.apply_player_action(before, place, tile)
		var match_provenance: bool = bool(raised["terrain"][0].get("raised_by_player", false)) == learned
		var after: Dictionary = combat.apply_player_action(raised, destroy, tile)
		expect(match_provenance and bool(_has_event(after, "rockfall")) == learned, "Only a learned raise records Rockfall provenance and triggers on destruction")

func _check_analytics() -> void:
	Analytics.set_storage_dir("user://skl02_round1_analytics")
	Analytics.clear_storage()
	var profile: Dictionary = OpeningBoonFixture.unlocked_profile()
	var before: Dictionary = Fixture.fire(combat, {"slow_burn": 1, "firestorm": 1})
	var run: Dictionary = _valid_combat_run(profile)
	run["debug_boss_run"] = false
	run["analytics"] = {"run_id": "skl02_check"}
	before["analytics"] = {"combat_id": "skl02_check_c001", "combat_skill_event_revision_staged": 0, "combat_defiance_event_revision_staged": 0}
	var after: Dictionary = combat.apply_player_action(before, Fixture.burst(), T)
	run["player_hp"] = before["player"]["hp"]
	run["player_max_hp"] = before["player"]["max_hp"]
	run["combat_state"] = before
	expect(ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(run), "Analytics fixture starts from existing durable state")
	var run_hash: String = FileAccess.get_sha256(RUN_PATH)
	var profile_hash: String = FileAccess.get_sha256(PROGRESSION_PATH)
	var completed: int = ProgressionStore._run_writer.completed
	var card_boundary: Dictionary = scene.call("_run_state_for_combat_checkpoint", run, after, "card_play")
	scene.set("_run_state", card_boundary)
	scene.set("_combat_state", card_boundary["combat_state"])
	scene.call("_reconcile_skill_event_analytics")
	expect(card_boundary.get(RankedAnalytics.RECEIPTS, []).size() == 2 and _ranked_rows().is_empty() and ProgressionStore._run_writer.completed == completed, "Card checkpoint construction owns the ranked records and schedules no extra write")
	expect(run_hash == FileAccess.get_sha256(RUN_PATH) and profile_hash == FileAccess.get_sha256(PROGRESSION_PATH), "Trigger-time outbox reconciliation leaves disk files alone")
	var boundary: Dictionary = scene.call("_run_state_for_combat_checkpoint", card_boundary, after, "enemy_round")
	expect(boundary.get(RankedAnalytics.RECEIPTS, []).size() == 2 and _ranked_rows().is_empty(), "The normal turn checkpoint owns both unappended ranked receipts")
	var persisted: Dictionary = Persistence.persist(scene, boundary, false, "player_activation_finished")
	expect(persisted["saved"] and ProgressionStore.flush_pending_run_saves(), "The existing end-turn checkpoint is durable")
	var saved: Dictionary = ProgressionStore.load_saved_run()
	expect(_ranked_rows().size() == 2 and saved.get(RankedAnalytics.RECEIPTS, []).size() == 2, "Durable end-turn checkpoint delivers both ranked skill rows")
	RankedAnalytics.deliver(scene.get("_analytics_store"), saved)
	expect(_ranked_rows().size() == 2 and ProgressionStore._run_writer.completed == completed + 1 and profile_hash == FileAccess.get_sha256(PROGRESSION_PATH), "Replay deduplicates both rows without extra checkpoint or profile saves")
	var lethal: Dictionary = Fixture.fire(combat, {"slow_burn": 1, "firestorm": 1})
	lethal["analytics"] = before["analytics"].duplicate()
	for index: int in range(1, lethal["enemies"].size()):
		lethal["enemies"][index]["hp"] = 0
	lethal = combat.apply_player_action(lethal, Fixture.burst(), T)
	lethal["analytics"]["combat_id"] = "skl02_check_c002"
	var terminal: Dictionary = scene.call("_run_state_for_combat_checkpoint", run, lethal, "card_play")
	expect(terminal.get(RankedAnalytics.RECEIPTS, []).size() == 2, "A combat-ending card queues ranked receipts for the existing finish checkpoint")
	var finished: Dictionary = Persistence.persist(scene, terminal, false, "skl02_combat_finished")
	expect(finished["saved"] and _ranked_rows().size() == 4, "The existing combat-end checkpoint delivers the two new ranked receipts")
	Analytics.set_storage_dir("")

func _ranked_rows() -> Array[Dictionary]:
	return Typed.dictionaries(Analytics.load_all_events().filter(func(event: Dictionary) -> bool: return event.get("event_type") == "skill_triggered"))

func _seed_ranked_checkpoint(host: Node, id: String) -> Dictionary:
	var profile: Dictionary = OpeningBoonFixture.unlocked_profile()
	var before: Dictionary = Fixture.fire(combat, {"slow_burn": 1})
	before["enemies"][0]["hp"] = 30
	before["analytics"] = {"combat_id": id + "_c001", "combat_skill_event_revision_staged": 0, "combat_defiance_event_revision_staged": 0}
	var run: Dictionary = RunEngine.new().set_combat_state(_valid_combat_run(profile), before)
	run["player_max_hp"] = before["player"]["max_hp"]
	run["analytics"] = {"run_id": id}
	expect(ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(run), "Start with a resumable battle")
	host._progression = profile
	var after: Dictionary = combat.apply_player_action(before, Fixture.burst(), T)
	expect(C.hp(after, 1) > 0 and _has_event(after, "slow_burn"), "A nonlethal card triggers Slow Burn")
	return host._run_state_for_combat_checkpoint(run, after, "card_play")

func _check_receipt_lifecycle() -> void:
	Analytics.set_storage_dir("user://skl02_round2_lifecycle")
	Analytics.clear_storage()
	for resume: bool in [true, false]:
		var id: String = "skl02_continue" if resume else "skl02_new_run"
		var host: Node = load("res://scenes/run_scene.tscn").instantiate()
		root.add_child(host)
		await process_frame
		var boundary: Dictionary = _seed_ranked_checkpoint(host, id)
		var persisted: Dictionary = Persistence.persist(host, boundary, false, "player_card")
		expect(persisted["saved"] and ProgressionStore.flush_pending_run_saves(), "Existing card checkpoint commits")
		var old: Dictionary = ProgressionStore.load_saved_run()
		var key: String = old[RankedAnalytics.RECEIPTS][0]["idempotency_key"]
		expect(_count_event(key) == 0, "The card checkpoint owns a staged ranked receipt with no early append")
		host._run_state = boundary
		host._combat_state = boundary["combat_state"]
		if not resume:
			# A failed analytics append must leave a replayable Save & Quit checkpoint.
			host._analytics_store = TerminalCrash.BlockedAnalytics.new()
		expect(await host._save_for_quit(), "Save & Quit persists the committed card")
		await process_frame
		host.queue_free()
		await process_frame
		expect(_count_event(key) == (1 if resume else 0), "Departure appends once or leaves the receipt staged if the append fails")
		if resume:
			var menu: Node = await _instantiate_menu()
			current_scene = menu
			var continued: Node = await _continue_through_cover()
			if continued != null:
				var active: Dictionary = continued._combat_state
				var after_turn: Dictionary = combat.advance_to_next_player_turn_with_steps(combat.prepare_player_activation_end(active))["state"]
				var turn_end: Dictionary = continued._run_state_for_combat_checkpoint(continued._run_state, after_turn)
				expect(Persistence.persist(continued, turn_end, false, "player_activation_finished")["saved"] and ProgressionStore.flush_pending_run_saves(), "Continued turn finishes through its existing checkpoint")
				await _free_continued_scene(continued)
		else:
			var replacement: Node = _boot_host()
			replacement._defer_initial_run_presentation = true
			replacement._analytics_store = TerminalCrash.BlockedAnalytics.new()
			var prior_hash: String = FileAccess.get_sha256(RUN_PATH)
			expect(replacement._start_run(true).is_empty() and FileAccess.get_sha256(RUN_PATH) == prior_hash, "New Run preserves the old save if staged receipts cannot append")
			replacement._analytics_store = Analytics.new()
			var request: Dictionary = replacement._start_run(true)
			expect(not request.is_empty() and _count_event(key) == 1, "New Run appends the old receipt before replacing the save")
			expect(replacement._commit_new_run(request, {}) and ProgressionStore.load_saved_run().get("analytics", {}).get("run_id") != id, "New Run replaces the old checkpoint after delivery")
			replacement.free()
		expect(_count_event(key) == 1, "The full departure and reload path records one Slow Burn row")
	Analytics.set_storage_dir("")

func _check_terminal_ranked_recovery() -> void:
	Analytics.set_storage_dir("user://skl02_round2_crash")
	Analytics.clear_storage()
	var old: Dictionary = _seed_ranked_checkpoint(scene, "skl02_crash")
	var win_key: String = "combat_ended|skl02_crash_previous_win"
	old["progression"] = ProgressionStore.queue_progression_analytics_event(old["progression"], "combat_ended", win_key,
		{"run_id": "skl02_crash"}, {"outcome": "victory"})
	expect(ProgressionStore.save_run_state(old), "Write the older card save with ranked and combat-win receipts")
	var after: Dictionary = combat.apply_player_action(old["combat_state"], Fixture.burst(), T)
	after["player"]["hp"] = 0
	var terminal: Dictionary = scene._run_state_for_combat_checkpoint(old, after)
	var settlement: Dictionary = scene._prepare_terminal_settlement(terminal)
	var old_bytes: String = FileAccess.get_sha256(RUN_PATH)
	var receipts: Array = terminal[RankedAnalytics.RECEIPTS]
	expect(receipts.size() == 2 and _ranked_rows().is_empty(), "The terminal-only trigger is absent from the previous checkpoint and log")
	# Stop at the same cut as an interrupted profile-first terminal settlement.
	expect(ProgressionStore.save_data(settlement["state"]["progression"]) and FileAccess.get_sha256(RUN_PATH) == old_bytes,
		"Simulate a crash after profile completion and before the terminal run write")
	var stale: Dictionary = ProgressionStore.read_resumable_checkpoint()
	expect(stale["status"] == ProgressionStore.RunFile.STALE and stale.get("state", {}).is_empty(), "The stale card save stays hidden from Continue")
	expect(stale.get(ProgressionStore.HIDDEN_RANKED_RECEIPTS_KEY, []).size() == 1, "Recovery exposes the stale card's ranked receipt separately from gameplay")
	for attempt: int in range(2):
		Persistence.replay_run_closing_receipts(ProgressionStore.load_data(), {},
			stale.get(ProgressionStore.HIDDEN_WIN_RECEIPTS_KEY, []), stale.get(ProgressionStore.HIDDEN_RANKED_RECEIPTS_KEY, []))
	expect(_count_event(win_key) == 1 and _ranked_rows().size() == 2, "Replay appends the original win and both ranked triggers exactly once")
	for receipt: Dictionary in receipts:
		expect(_count_event(receipt["idempotency_key"]) == 1, "Recovery deduplicates each ranked receipt by its key")
	expect(FileAccess.get_sha256(RUN_PATH) == old_bytes, "Recovery keeps the original stale run file bytes")
	Analytics.set_storage_dir("")

func _count_event(key: String) -> int:
	return Analytics.load_all_events().filter(func(event: Dictionary) -> bool:
		return event.get("idempotency_key") == key
	).size()

func _seed_backup_receipt() -> String:
	var host: Node = _boot_host()
	host._defer_initial_run_presentation = true
	var terminal: Dictionary = _seed_ranked_checkpoint(host, "skl02_backup")
	var playable: Dictionary = terminal.duplicate(true)
	playable["run_index"] = 1
	playable["analytics"] = {"run_id": OTHER_RUN_ID}
	playable.erase(RankedAnalytics.RECEIPTS)
	playable["combat_state"]["analytics"]["combat_id"] = OTHER_RUN_ID + "_c001"
	playable["combat_state"].erase("skill_events")
	playable["combat_state"]["skill_event_revision"] = 0
	playable["combat_state"]["analytics"].erase(RankedAnalytics.CURSOR)
	terminal["mode"] = "defeat"
	terminal["combat_state"] = {}
	var profile: Dictionary = ProgressionStore.record_run_completion(host._progression, terminal)
	expect(ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(terminal), "Finalized live save owns the only ranked receipt")
	var path: String = ProgressionStore._run_storage_path
	var backup: FileAccess = FileAccess.open(path + ".backup", FileAccess.WRITE)
	backup.store_var(playable)
	backup.close()
	host.free()
	return path

func _check_continue_backup_receipt() -> void:
	const LEDGER := "user://skl04_continue_backup"
	const BLOCKED_LEDGER := LEDGER + "/blocked"
	Analytics.set_storage_dir(LEDGER)
	Analytics.clear_storage()
	var path: String = _seed_backup_receipt()
	var terminal_hash: String = FileAccess.get_sha256(path)
	DirAccess.make_dir_recursive_absolute(LEDGER)
	var blocker: FileAccess = FileAccess.open(BLOCKED_LEDGER, FileAccess.WRITE)
	expect(blocker != null, "Create a file where the title analytics directory would have to be")
	if blocker == null:
		Analytics.set_storage_dir("")
		return
	blocker.close()
	Analytics.set_storage_dir(BLOCKED_LEDGER)
	var failed_title: Node = await _instantiate_menu()
	current_scene = failed_title
	expect(_count_event(BACKUP_RANKED_KEY) == 0 and not Analytics.has_durable_rows([BACKUP_RANKED_KEY]),
		"The first title replay cannot append the finalized run's ranked receipt")
	Analytics.set_storage_dir(LEDGER)
	var continued: Node = await _continue_through_cover()
	if continued != null:
		var installed_id: String = continued._run_state["analytics"]["run_id"]
		var saved_id: String = ProgressionStore.load_saved_run().get("analytics", {}).get("run_id", "")
		expect(installed_id == OTHER_RUN_ID and saved_id == OTHER_RUN_ID and FileAccess.get_sha256(path) != terminal_hash,
			"Continue promotes and installs the playable backup (installed %s, saved %s)" % [installed_id, saved_id])
		var carried: Array[Dictionary] = RankedAnalytics.records({"progression": ProgressionStore.load_data()})
		expect(carried.size() == 1 and carried[0]["idempotency_key"] == BACKUP_RANKED_KEY,
			"The carried ranked receipt survives promotion in the profile")
		await _free_continued_scene(continued)
	var after_continue: int = _count_event(BACKUP_RANKED_KEY)
	expect(after_continue == 0, "Continue leaves the carried receipt pending a title replay")
	var title: Node = await _instantiate_menu()
	var after_replay: int = _count_event(BACKUP_RANKED_KEY)
	expect(after_replay == 1, "The next title replay delivers the carried receipt exactly once")
	title._reload_progression(true)
	var after_repeat: int = _count_event(BACKUP_RANKED_KEY)
	expect(after_repeat == 1, "Repeating title replay adds no duplicate row")
	print("SKL04 CONTINUE BACKUP rows after_continue=%d after_replay=%d after_repeat=%d" % [after_continue, after_replay, after_repeat])
	title.queue_free()
	await process_frame
	Analytics.set_storage_dir("")

func _check_backup_receipt_cut() -> void:
	var path: String = _seed_backup_receipt()
	var host: Node = _boot_host()
	host._defer_initial_run_presentation = true
	var backup_hash: String = FileAccess.get_sha256(path + ".backup")
	expect(RankedAnalytics.records({"progression": ProgressionStore.load_data()}).is_empty(), "Profile starts without the live-only receipt")
	host._analytics_store = TerminalCrash.BlockedAnalytics.new()
	expect(host._start_run(true).is_empty() and _count_event(BACKUP_RANKED_KEY) == 0, "New Run stops after promotion when the ranked append fails")
	expect(FileAccess.get_sha256(path) == backup_hash, "The playable backup was promoted before the failed append")
	var carried: Array[Dictionary] = RankedAnalytics.records({"progression": ProgressionStore.load_data()})
	expect(carried.size() == 1 and carried[0]["idempotency_key"] == BACKUP_RANKED_KEY, "Promotion durably carries the finalized save's only ranked receipt")
	host.free()

func _check_backup_receipt_relaunch() -> void:
	expect(_count_event(BACKUP_RANKED_KEY) == 0, "The previous launch left the ledger without the ranked row")
	var menu: Node = await _instantiate_menu()
	expect(_count_event(BACKUP_RANKED_KEY) == 1, "Next title launch replays the promoted save's carried receipt")
	menu._reload_progression(true)
	expect(_count_event(BACKUP_RANKED_KEY) == 1, "Reopening the recovery path appends no duplicate")
	menu.queue_free()
	await process_frame

func _run_backup_phase(phase: String, directory: String) -> void:
	if not directory.is_absolute_path() or DirAccess.make_dir_recursive_absolute(directory) != OK:
		push_error("SKL02 backup receipt proof requires an absolute output directory.")
		quit(1)
		return
	ProgressionStore.set_storage_path(directory.path_join("progression.json"))
	ProgressionStore.set_run_storage_path(directory.path_join("current_run.save"))
	Analytics.set_storage_dir(directory.path_join("analytics"))
	Settings.set_storage_path("user://skl02_backup_settings.json")
	if phase == "--backup-receipt-cut":
		Analytics.clear_storage()
		_check_backup_receipt_cut()
	else:
		await _check_backup_receipt_relaunch()
	_finish_check("BACKUP " + phase.trim_prefix("--backup-receipt-").to_upper())

func _check_capture_measurement() -> void:
	var empty := PackedFloat32Array()
	empty.resize(64 * 36)
	for i: int in empty.size(): empty[i] = 0.12 if i % 2 == 0 else 0.06
	# This dark board has exactly the empty reference's mean and spread.
	var drawn: PackedFloat32Array = empty.duplicate()
	for i: int in range(0, empty.size() / 2, 2):
		drawn[i] = empty[i + 1]
		drawn[i + 1] = empty[i]
	var fraction: float = Capture.changed_sample_fraction(empty, drawn)
	expect(is_equal_approx(fraction, 0.5) and fraction >= Capture.MIN_BOARD_FRACTION, "Pixel comparison accepts a dark board with an unchanged overall luma histogram")
	await _check_hud_only_capture()
	var hidden: PackedFloat32Array = empty.duplicate()
	for i: int in range(0, empty.size() / 8): hidden[i] = drawn[i]
	expect(Capture.changed_sample_fraction(empty, hidden) < Capture.trigger_minimum(fraction), "A missing board layer with only a fraction of the change fails the trigger test")
	var past: int = Time.get_ticks_msec()
	var deadline: int = past + FRAME_WAIT_TEST_MSEC
	var rendered: bool = await Capture.wait_for_presented_frame(self, deadline, 1, func() -> int: return 1)
	expect(not rendered and Time.get_ticks_msec() >= deadline, "A silent renderer exits the playback wait at the wall-clock deadline")
	var frames: Dictionary = {"count": 1}
	_bump_frame.call_deferred(frames)
	rendered = await Capture.wait_for_presented_frame(self, Time.get_ticks_msec() + FRAME_WAIT_TEST_MSEC, 1, func() -> int: return frames["count"])
	expect(rendered, "The playback wait exits when a new frame is presented")

func _air_hud_composite(frame: int) -> Image:
	var atlas: Image = Image.load_from_file(AIR_HUD_FIXTURE % frame)
	var image := Image.create_empty(Capture.SIZE.x, Capture.SIZE.y, false, Image.FORMAT_RGB8)
	image.fill(AIR_HUD_BLANK)
	image.blit_rect(atlas, Rect2i(Vector2i.ZERO, AIR_HUD_BOTTOM.size), AIR_HUD_BOTTOM.position)
	image.blit_rect(atlas, Rect2i(AIR_HUD_BOTTOM.size.x, 0, AIR_HUD_RIGHT.size.x, AIR_HUD_RIGHT.size.y), AIR_HUD_RIGHT.position)
	return image

func _check_hud_only_capture() -> void:
	var viewport := SubViewport.new()
	viewport.size = Capture.SIZE
	root.add_child(viewport)
	var host: Node = load("res://scenes/run_scene.tscn").instantiate()
	viewport.add_child(host)
	await process_frame
	var air: Dictionary = Fixture.board(combat)
	Fixture.set_scene(host, air)
	host._refresh_ui()
	await process_frame
	var fit: Rect2 = host._legacy_board_fit_rect()
	var exclusions: Array[Rect2]
	host.board_view.set_room_framing(fit, exclusions, fit)
	host._close_dialogue()
	var polygon: PackedVector2Array = host._contextual_combat_board_tile_polygon()
	var points: Array[Vector2i] = Capture.board_sample_points(polygon, Capture.SIZE)
	var first: Image = _air_hud_composite(0)
	var last: Image = _air_hud_composite(22)
	var full := Rect2i(Vector2i.ZERO, Capture.SIZE)
	var full_fraction: float = Capture.changed_sample_fraction(Capture.sample_luma(first, full), Capture.sample_luma(last, full))
	expect(full_fraction >= 0.04, "The native HUD swap would pass the original viewport threshold")
	expect(not points.is_empty() and points.all(func(point: Vector2i) -> bool:
		return not AIR_HUD_RIGHT.has_point(point) and not AIR_HUD_BOTTOM.has_point(point)),
		"The projected Air board samples exclude both native HUD bands")
	if not points.is_empty():
		var board_fraction: float = Capture.changed_sample_fraction(Capture.sample_board_luma(first, points), Capture.sample_board_luma(last, points))
		expect(board_fraction < Capture.MIN_BOARD_FRACTION, "The native HUD swap fails the board threshold")
		print("SKL02 HUD ONLY viewport=%.4f board=%.4f minimum=%.2f samples=%d" % [full_fraction, board_fraction, Capture.MIN_BOARD_FRACTION, points.size()])
		var bounds: Rect2 = host._contextual_combat_board_tile_bounds()
		var rect := Rect2i(Vector2i(bounds.position.floor()), Vector2i(bounds.end.ceil()) - Vector2i(bounds.position.floor()))
		_check_outside_board_polygon(polygon, rect, points)
	var blocker: String = Capture.capture_blocker(host)
	expect(blocker.is_empty(), "Ordinary combat HUD remains eligible for capture (visible overlay: %s)" % blocker)
	host._menu_scrim.show()
	expect(Capture.capture_blocker(host) == "MenuScrim", "Capture detects the pause scrim over the board")
	host._menu_scrim.hide()
	host._pile_scrim.show()
	expect(Capture.capture_blocker(host) == "PileScrim", "Capture detects another combat overlay")
	host._pile_scrim.hide()
	viewport.queue_free()
	await process_frame

func _check_outside_board_polygon(polygon: PackedVector2Array, rect: Rect2i, points: Array[Vector2i]) -> void:
	var blank := Image.create_empty(Capture.SIZE.x, Capture.SIZE.y, false, Image.FORMAT_RGB8)
	blank.fill(AIR_HUD_BLANK)
	var outside: Image = blank.duplicate()
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if not Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), polygon):
				outside.set_pixel(x, y, Color.WHITE)
	var rectangle_fraction: float = Capture.changed_sample_fraction(Capture.sample_luma(blank, rect), Capture.sample_luma(outside, rect))
	var polygon_fraction: float = Capture.changed_sample_fraction(Capture.sample_board_luma(blank, points), Capture.sample_board_luma(outside, points))
	expect(rectangle_fraction >= Capture.MIN_BOARD_FRACTION, "The rectangle alone admits changes outside the board polygon")
	expect(polygon_fraction < Capture.MIN_BOARD_FRACTION, "Changes outside the board polygon fail the board threshold")
	print("SKL02 POLYGON ONLY rectangle=%.4f board=%.4f minimum=%.2f" % [rectangle_fraction, polygon_fraction, Capture.MIN_BOARD_FRACTION])

func _bump_frame(counter: Dictionary) -> void:
	counter["count"] += 1
