extends RefCounted

const GameData = preload("res://scripts/game_data.gd")
const Events = preload("res://scripts/event_rules.gd")
const ProgressionStore = preload("res://scripts/progression_store.gd")
const RunEngineScript = preload("res://scripts/run_engine.gd")

const SEED: int = 73021
const FIRST_ROOM: Vector2i = Vector2i(1, 0)
const FIRST_BOSS_ROOM: Vector2i = Vector2i(4, 0)
const DEFERRED_EVENT_ID: String = "moth_library"
const DEFERRED_EVENT_CHOICE: String = "search"

static func run(expect: Callable) -> void:
	_test_deferred_choice_replaces_natural_repeat(expect)
	_test_retired_layaway_migration(expect)
	_test_first_boss_moltshard_is_idempotent(expect)
	_test_first_boss_moltshard_survives_torn_save(expect)
	_test_boss_notice_keeps_moltshard_and_missed_equipment(expect)
	_test_progression_revision_reconciliation(expect)
	_test_torn_level_up_reconciliation_spends_embers(expect)

static func _new_run(engine: RunEngine, _legacy_fixture: Array) -> Dictionary:
	return engine.create_new_run(SEED, ProgressionStore.default_data())

static func _valid_profile(skill_id: String, revision: int) -> Dictionary:
	var profile: Dictionary = ProgressionStore.default_data()
	profile["level"] = 2
	profile["skill_ranks"] = {skill_id: 1}
	profile["progression_revision"] = revision
	return profile

static func _test_deferred_choice_replaces_natural_repeat(expect: Callable) -> void:
	var engine := RunEngineScript.new()
	for warband: bool in [false, true]:
		var state: Dictionary = _set_current_room(_new_run(engine, ["deferred_choice"]), FIRST_ROOM, "combat")
		if warband:
			state["rooms"][_room_key(FIRST_ROOM)].merge({"type": "special", "special_type": "warband"}, true)
		state["mode"] = "combat"
		var outcome: Dictionary = _combat_result(FIRST_ROOM, "special" if warband else "combat", true)
		var baseline: Dictionary = engine.finish_combat(state, outcome)
		var natural: Array = baseline["pending_reward"]["cards"]
		var count: int = 4 if warband else 3
		expect.call(natural.size() == count, "The Deferred Choice fixture generates a full offer")
		if natural.size() != count: continue
		var saved: String = natural.back() if warband else natural.front()
		state["skill_state"]["pending_card"] = saved
		var slot: int = count - 1
		if warband: slot = 0 if GameData.card_element(saved) == "fire" else 2
		var rewarded: Dictionary = engine.finish_combat(state, outcome)
		var actual: Array = rewarded["pending_reward"]["cards"]
		expect.call(actual.size() == count and actual[slot] == saved and actual.count(saved) == 1
			and actual != natural and rewarded["skill_state"]["pending_card"] == "",
			"Deferred Choice should replace a natural repeat using the existing %d-card placement" % count)
		if not warband:
			var expected: Array[String] = engine._generate_card_rewards(baseline, FIRST_ROOM, 991, [saved])
			expected[slot] = saved
			expect.call(actual == expected, "Deferred Choice should exclude the saved card before filling the other choices")
	_check_deferred_event_natural_repeat(engine, expect)

static func _deferred_event_state(engine: RefCounted) -> Dictionary:
	var state: Dictionary = _set_current_room(_new_run(engine, ["deferred_choice"]), FIRST_ROOM, "event")
	SectionMapGraph.room(state, FIRST_ROOM)["event_id"] = DEFERRED_EVENT_ID
	return Events.enter_event(state)

static func _check_deferred_event_natural_repeat(engine: RefCounted, expect: Callable) -> void:
	var state: Dictionary = _deferred_event_state(engine)
	var baseline: Dictionary = engine.resolve_map_event(state, DEFERRED_EVENT_CHOICE)
	var natural: Array = baseline["event_state"]["outcomes"][0]["cards"]
	var saved: String = natural.front()
	state["skill_state"]["pending_card"] = saved
	var before_preview: PackedByteArray = var_to_bytes(state)
	var preview: Array = Events.preview_choice(state, DEFERRED_EVENT_CHOICE)[0]["cards"]
	var preview_lines: Array[Dictionary] = Events.preview_lines(state, DEFERRED_EVENT_ID, DEFERRED_EVENT_CHOICE)
	expect.call(preview_lines[0]["ids"] == preview and var_to_bytes(state) == before_preview,
		"Deferred event choice rows and hover show the same offer without consuming the card")
	var resolved: Dictionary = engine.resolve_map_event(state, DEFERRED_EVENT_CHOICE)
	var outcomes: Array = resolved["event_state"]["outcomes"]
	var generated: Array = outcomes[0]["cards"]
	expect.call(generated.size() == natural.size() and not generated.has(saved)
		and resolved["map_events"].back()["payload"]["outcomes"] == outcomes,
		"The event's committed roll and receipt exclude the saved card before insertion")
	expect.call(resolved["skill_state"]["pending_card"] == saved,
		"Deferred Choice stays pending while the event result page is open")
	var loaded: Dictionary = engine.repair_loaded_run_state(bytes_to_var(var_to_bytes(resolved)))
	var reward: Dictionary = engine.resolve_map_event(loaded, "continue")
	var actual: Array = reward["pending_reward"]["cards"]
	var expected: Array = generated.duplicate()
	expected[expected.size() - 1] = saved
	expect.call(reward["pending_reward"]["kind"] == "event" and actual == preview and actual == expected
		and actual != natural and actual.count(saved) == 1 and reward["skill_state"]["pending_card"] == "",
		"Continuing the saved event result replaces one choice in the previewed offer and clears Deferred Choice")

static func _test_retired_layaway_migration(expect: Callable) -> void:
	var engine = RunEngineScript.new()
	var legacy_skill_ids: Array[String] = [
		"measured_breath",
		"discerning_eye",
		"deferred_choice",
		"layaway",
	]
	var legacy_profile: Dictionary = ProgressionStore.default_data()
	legacy_profile.erase("skill_ranks")
	legacy_profile["progression_schema"] = 6
	legacy_profile["level"] = 5
	legacy_profile["skill_ids"] = legacy_skill_ids.duplicate()
	legacy_profile["progression_revision"] = 7
	var migrated_profile: Dictionary = ProgressionStore.normalized_data(legacy_profile)
	expect.call(int(migrated_profile.get("progression_schema", 0)) == ProgressionStore.PROGRESSION_SCHEMA, "Retiring Layaway should advance legacy profiles to the current progression schema")
	expect.call(not ProgressionStore.selected_skill_ids(migrated_profile).has("layaway"), "Retiring Layaway should strip its learned id from the migrated profile")
	expect.call(ProgressionStore.unspent_skill_points(migrated_profile) == 4, "Migrating legacy ranks should refund all points instead of silently spending it elsewhere")
	expect.call(int(migrated_profile.get("progression_revision", 0)) == 8, "A retired-skill refund should advance progression revision exactly once")
	expect.call(ProgressionStore.normalized_data(migrated_profile) == migrated_profile, "Retired-skill profile migration should be idempotent")

	var state: Dictionary = engine.create_new_run(SEED, ProgressionStore.default_data())
	var origin := Vector2i(3, 0)
	var destination := Vector2i(3, 1)
	state = _with_room(state, origin, "scavenger", true, [
		"rime_shard", "static_lash", "gust_step",
		"stitcher_apron", "rimeplate_harness", "sunken_anchor",
		"crimson_draught", "nail_bomb", "jaw_trap",
	])
	state = _with_room(state, destination, "scavenger", false, [
		"frostbolt", "spark_dart", "dawnstep",
		"witchglass_aegis", "sunken_anchor", "rimeplate_harness",
		"smoke_bomb", "storm_jar", "mossglass_elixir",
	])
	state["current_room"] = origin
	state["mode"] = "combat"
	state["progression"] = legacy_profile.duplicate(true)
	state[RunEngineScript.RUN_CONTENT_SCHEMA_KEY] = 2
	state["combat_state"] = {"skill_ids": legacy_skill_ids.duplicate()}
	state[RunEngineScript.COMBAT_CONTINUATION_KEY] = [{
		"state": {"skill_ids": legacy_skill_ids.duplicate()},
	}]
	state["skill_state"] = {
		"used_by_sequence": {"0:layaway": true},
		"reserved_merchant": {
			"kind": "scavenger",
			"item_id": "stitcher_apron",
			"origin_coord": origin,
		},
	}
	var repaired: Dictionary = engine.repair_loaded_run_state(state)
	expect.call(int(repaired.get(RunEngineScript.RUN_CONTENT_SCHEMA_KEY, 0)) == RunEngineScript.RUN_CONTENT_SCHEMA, "Retired-skill run repair should stamp the current run-content schema")
	expect.call(ProgressionStore.unspent_skill_points(repaired.get("progression", {}) as Dictionary) == 4, "A repaired run should retain all refunded points")
	var repaired_combat: Dictionary = repaired.get("combat_state", {}) as Dictionary
	expect.call(not (repaired_combat.get("skill_ids", []) as Array).has("layaway"), "Retired Layaway should be stripped from resumed combat skill ids")
	var repaired_checkpoints: Array = repaired.get(RunEngineScript.COMBAT_CONTINUATION_KEY, []) as Array
	var checkpoint_state: Dictionary = ((repaired_checkpoints[0] as Dictionary).get("state", {}) as Dictionary) if not repaired_checkpoints.is_empty() else {}
	expect.call(not (checkpoint_state.get("skill_ids", []) as Array).has("layaway"), "Retired Layaway should be stripped from pending combat checkpoints")
	var repaired_reservation: Dictionary = ((repaired.get("skill_state", {}) as Dictionary).get("reserved_merchant", {}) as Dictionary)
	expect.call(str(repaired_reservation.get("item_id", "")) == "stitcher_apron", "Run repair should preserve stock already held before Layaway was retired")

	repaired["mode"] = "room"
	repaired["combat_state"] = {}
	var arrived: Dictionary = engine.move_to_room(repaired, destination)
	var destination_stock: Array = engine.merchant_offer_ids(arrived, "scavenger")
	expect.call(arrived.get("current_room", Vector2i.ZERO) == destination, "The deterministic merchant fixture should permit travel to the next visit")
	expect.call(destination_stock.has("stitcher_apron"), "Stock held before Layaway retirement should return at the next Scavenger visit")
	expect.call((arrived.get("skill_state", {}) as Dictionary).get("reserved_merchant", {}) == {}, "The legacy reservation should clear after returning once")

static func _test_first_boss_moltshard_is_idempotent(expect: Callable) -> void:
	var engine = RunEngineScript.new()
	var state: Dictionary = _new_run(engine, [])
	state = _set_current_room(state, FIRST_BOSS_ROOM, "boss")
	state["mode"] = "combat"
	var boss_result: Dictionary = _combat_result(FIRST_BOSS_ROOM, "boss", true)
	var rewarded: Dictionary = engine.finish_combat(state, boss_result)
	var first_progression: Dictionary = rewarded.get("progression", {}) as Dictionary
	expect.call(ProgressionStore.moltshard_count(first_progression) == 1, "The first boss victory should award one Moltshard")
	expect.call((rewarded.get("item_inventory", []) as Array).is_empty(), "A Moltshard should remain progression currency rather than entering run inventory")
	expect.call(int((rewarded.get("pending_reward", {}) as Dictionary).get("moltshards", 0)) == 1, "The boss reward should tell the player that a Moltshard was acquired")
	var first_revision: int = int(first_progression.get("progression_revision", 0))
	var repeated: Dictionary = engine.finish_combat(rewarded, boss_result)
	var repeated_progression: Dictionary = repeated.get("progression", {}) as Dictionary
	expect.call(ProgressionStore.moltshard_count(repeated_progression) == 1, "Repeating boss resolution should not award another Moltshard")
	expect.call(int(repeated_progression.get("progression_revision", 0)) == first_revision, "Idempotent boss resolution should not advance progression twice")

static func _test_first_boss_moltshard_survives_torn_save(expect: Callable) -> void:
	var engine = RunEngineScript.new()
	var stale_run: Dictionary = _new_run(engine, [])
	stale_run = _set_current_room(stale_run, FIRST_BOSS_ROOM, "boss")
	stale_run["mode"] = "combat"
	var boss_result: Dictionary = _combat_result(FIRST_BOSS_ROOM, "boss", true)
	var first_resolution: Dictionary = engine.finish_combat(stale_run, boss_result)
	var saved_profile: Dictionary = first_resolution.get("progression", {}) as Dictionary
	var resumed_stale_run: Dictionary = engine.reconcile_progression_revision(stale_run, saved_profile)
	var replayed_resolution: Dictionary = engine.finish_combat(resumed_stale_run, boss_result)
	var replayed_profile: Dictionary = replayed_resolution.get("progression", {}) as Dictionary
	expect.call(ProgressionStore.moltshard_count(replayed_profile) == 1, "A profile-first torn save must not duplicate the first-boss Moltshard on replay")
	expect.call((replayed_profile.get(ProgressionStore.MOLTSHARD_AWARD_IDS_KEY, []) as Array).size() == 1, "The Moltshard award ledger should retain exactly one source id after replay")
	expect.call(bool((replayed_resolution.get("skill_state", {}) as Dictionary).get("moltshard_awarded", false)), "Replaying a torn boss snapshot should repair its run-local award marker")

static func _test_boss_notice_keeps_moltshard_and_missed_equipment(expect: Callable) -> void:
	var engine = RunEngineScript.new()
	var state: Dictionary = _new_run(engine, [])
	state = _set_current_room(state, FIRST_BOSS_ROOM, "boss")
	state["mode"] = "combat"
	var boss_result: Dictionary = _combat_result(FIRST_BOSS_ROOM, "boss", true, [_equipment_loot("stitcher_apron", Vector2i(4, 4))])
	var rewarded: Dictionary = engine.finish_combat(state, boss_result)
	var notice: String = str(rewarded.get("notice", ""))
	expect.call(int((rewarded.get("pending_reward", {}) as Dictionary).get("moltshards", 0)) == 1, "A boss notice should retain Moltshard acquisition feedback when equipment was missed")
	expect.call(notice.contains(RunEngineScript.MISSED_EQUIPMENT_NOTICE), "A boss notice should also retain the missed-equipment warning")

static func _test_progression_revision_reconciliation(expect: Callable) -> void:
	var engine = RunEngineScript.new()
	var embedded: Dictionary = _valid_profile("reavers_edge", 2)
	embedded["embers"] = 12
	var state: Dictionary = engine.create_new_run(SEED, embedded)
	state = engine.set_held_embers(state, 77)
	var newer: Dictionary = _valid_profile("granite", 3)
	newer["embers"] = 999
	var reconciled: Dictionary = engine.reconcile_progression_revision(state, newer)
	expect.call(ProgressionStore.has_skill(reconciled["progression"], "granite") and not ProgressionStore.has_skill(reconciled["progression"], "reavers_edge"), "A newer profile revision should replace the embedded skill build")
	expect.call(int((reconciled.get("progression", {}) as Dictionary).get("progression_revision", 0)) == 3, "Revision reconciliation should retain the newer revision")
	expect.call(engine.held_embers(reconciled) == 77, "Revision reconciliation should preserve the run's held embers")
	var older: Dictionary = _valid_profile("reavers_edge", 1)
	var unchanged: Dictionary = engine.reconcile_progression_revision(reconciled, older)
	expect.call(ProgressionStore.has_skill(unchanged["progression"], "granite"), "An older profile revision should not replace the embedded build")

static func _test_torn_level_up_reconciliation_spends_embers(expect: Callable) -> void:
	var engine = RunEngineScript.new()
	var embedded: Dictionary = _valid_profile("reavers_edge", 2)
	embedded["embers"] = 0
	var stale_run: Dictionary = engine.create_new_run(SEED, embedded)
	var level_cost: int = ProgressionStore.next_level_cost(embedded)
	stale_run = engine.set_held_embers(stale_run, level_cost + 17)
	stale_run["mode"] = "campfire"
	stale_run["player_hp"] = int(stale_run.get("player_max_hp", 1)) - GameData.fixed_point_amount(3)
	var health_before_reconciliation: int = int(stale_run.get("player_hp", 0))
	var purchase_source: Dictionary = ProgressionStore.set_embers(embedded, engine.held_embers(stale_run))
	var purchased: Dictionary = ProgressionStore.purchase_level(purchase_source)
	expect.call(int(purchased.get("level", 0)) == int(embedded.get("level", 0)) + 1, "Torn-save fixture should contain a completed profile-first level purchase")
	var reconciled: Dictionary = engine.reconcile_progression_revision(stale_run, purchased)
	expect.call(engine.held_embers(reconciled) == int(purchased.get("embers", -1)), "Resuming after a profile-first level-up must retain the post-purchase ember total")
	expect.call(engine.held_embers(reconciled) == 17, "A torn level-up must not restore the embers already spent on that level")
	expect.call(not ProgressionStore.has_skill(reconciled["progression"], "granite"), "A torn level-up should not invent a skill choice")
	expect.call(ProgressionStore.unspent_skill_points(reconciled.get("progression", {}) as Dictionary) == 1, "A torn level-up should retain its newly earned unspent point")
	expect.call(str(reconciled.get("mode", "")) == "room", "A torn level-up must consume the stale campfire choice on resume")
	expect.call(int(reconciled.get("player_hp", 0)) == health_before_reconciliation, "Torn level-up recovery must not also grant the campfire heal")

static func _set_current_room(state: Dictionary, coord: Vector2i, room_type: String) -> Dictionary:
	var next_state: Dictionary = _with_room(state, coord, room_type, false)
	next_state["current_room"] = coord
	return next_state

static func _with_room(state: Dictionary, coord: Vector2i, room_type: String, cleared: bool, stock: Array = []) -> Dictionary:
	var next_state: Dictionary = state.duplicate(true)
	var room: Dictionary = {
		"coord": coord,
		"depth": maxi(absi(coord.x), absi(coord.y)),
		"type": room_type,
		"merchant_kind": room_type if room_type in ["blacksmith", "arcanist", "scavenger"] else "",
		"element": "fire" if room_type == "combat" else "none",
		"npcs": [{"id": room_type, "pos": Vector2i(3, 4)}] if room_type in ["blacksmith", "arcanist", "scavenger"] else [],
		"revealed": true,
		"visited": true,
		"cleared": cleared,
		"sealed": false
	}
	if not stock.is_empty():
		room["merchant_stock"] = stock.duplicate()
		room["merchant_sold_items"] = []
		room["merchant_purchased_items"] = []
		room["merchant_refill_count"] = 0
	var rooms: Dictionary = (next_state.get("rooms", {}) as Dictionary).duplicate(true)
	rooms[_room_key(coord)] = room
	next_state["rooms"] = rooms
	return next_state

static func _combat_result(coord: Vector2i, room_type: String, victory: bool, loot: Array = []) -> Dictionary:
	var hp: int = GameData.fixed_point_amount(20) if victory else 0
	return {
		"player": {"hp": hp, "max_hp": GameData.fixed_point_amount(36), "pos": Vector2i(2, 4)},
		"enemies": [],
		"room_name": "Run Skill Test",
		"room_coord": coord,
		"room_depth": maxi(absi(coord.x), absi(coord.y)),
		"room_type": room_type,
		"room_element": "fire" if room_type == "combat" else "none",
		"room_embers": 8,
		"grid": _grid(),
		"moss": {},
		"loot": loot.duplicate(true),
		"traps": [],
		"terrain": [],
		"collected_equipment": [],
		"missed_equipment": [],
		"run_stats": RunEngineScript.normalized_run_stats({})
	}

static func _equipment_loot(equipment_id: String, pos: Vector2i) -> Dictionary:
	return {
		"kind": "equipment",
		"equipment_id": equipment_id,
		"pos": pos,
		"claimed": false,
		"resolution": ""
	}

static func _grid() -> Array:
	var grid: Array = []
	for y: int in range(9):
		var row: Array[String]
		for x: int in range(9):
			row.append("wall" if x == 0 or y == 0 or x == 8 or y == 8 else "stone")
		grid.append(row)
	return grid

static func _room_key(coord: Vector2i) -> String:
	return "%d,%d" % [coord.x, coord.y]
