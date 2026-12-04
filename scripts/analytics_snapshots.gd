extends RefCounted
## Shared read-only snapshots for UI and manual headless JSONL emitters.
const Daily = preload("res://scripts/daily_descent.gd")
const Length = preload("res://scripts/descent_length_rules.gd")
const DemoBuild = preload("res://scripts/demo_build.gd")
const ProgressionStore = preload("res://scripts/progression_store.gd")
const RunEngineScript = preload("res://scripts/run_engine.gd")
const SeedCode = preload("res://scripts/seed_code.gd")
const BoardSurfaceRules = preload("res://scripts/board_surface_rules.gd")
const IceRules = preload("res://scripts/ice_contact_rules.gd")
const CombatObjectiveRules = preload("res://scripts/combat_objective_rules.gd")
const RunDeck = preload("res://scripts/run_deck.gd")
const GameData = preload("res://scripts/game_data.gd")
const INVALID_TARGET_TILE := Vector2i(-1, -1)
const INVALID_ROOM_COORD := Vector2i(999, 999)

static func run_ended_receipt(engine: RefCounted, state: Dictionary, outcome: String, context_fields: Dictionary) -> Dictionary:
	var run_id: String = str(context_fields.get("run_id", ""))
	if run_id.is_empty():
		# A pre-analytics checkpoint has no random ID to correlate with JSONL.
		run_id = preload("res://scripts/chronicle_rules.gd").record_id(state)
	return {
		"event_type": "run_ended",
		"idempotency_key": AnalyticsStore.run_ended_key(run_id),
		"context": context_fields,
		"payload": run_ended(engine, state, outcome),
	}

static func stage_run_ended(engine: RefCounted, state: Dictionary, outcome: String, context_fields: Dictionary) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	next["progression"] = stage_receipt(next.get("progression", {}), run_ended_receipt(engine, state, outcome, context_fields))
	return next

static func stage_receipt(progression: Dictionary, receipt: Dictionary) -> Dictionary:
	return ProgressionStore.queue_progression_analytics_event(
		progression, receipt["event_type"], receipt["idempotency_key"], AnalyticsStore._sanitize_variant(receipt["context"]), AnalyticsStore._sanitize_variant(receipt["payload"])
	)

static func stage_combat_end(combat_engine: RefCounted, run_engine: RefCounted, state: Dictionary, combat: Dictionary, reason: String) -> String:
	var combat_context: Dictionary = context(combat_engine, run_engine, {}, state, combat)
	var combat_id: String = combat_context["combat_id"]
	if combat_id.is_empty():
		var run_identity: String = str(combat_context["run_id"])
		if run_identity.is_empty(): run_identity = preload("res://scripts/chronicle_rules.gd").record_id(state)
		combat_id = "%s_c%03d" % [run_identity, int(state.get("analytics", {}).get("combat_counter", 0))]
	var combat_receipt: Dictionary = {
		"event_type": "combat_ended", "idempotency_key": AnalyticsStore.combat_ended_key(combat_id),
		"context": combat_context, "payload": combat_ended(combat_engine, combat, reason, state),
	}
	state["progression"] = stage_receipt(state.get("progression", {}), combat_receipt)
	return combat_id

static func stage_combat_win(combat_engine: RefCounted, run_engine: RefCounted, state: Dictionary,
		combat: Dictionary, reason: String, salvaged_equipment: Array[String]) -> void:
	var reward: Dictionary = state.get("pending_reward", {})
	var board: Dictionary = reward.get("board_state", {})
	var preserves_board: bool = combat.get("objective", {}).get("type") == CombatObjectiveRules.REACH_EXIT
	var live_board: Dictionary
	if board.is_empty() or preserves_board:
		live_board = combat_engine.resolve_missed_equipment_after_victory(combat_engine.post_combat_board_state(combat))
		if not preserves_board:
			for item_id: String in salvaged_equipment:
				live_board["missed_equipment"].erase(item_id)
	else:
		# The live transition removes the Salvager item from missed loot.
		# Only the saved reward board adds that item to collected equipment.
		live_board = board.duplicate(false)
		live_board["collected_equipment"] = combat.get("collected_equipment", [])
	var ending_board: Dictionary = board if reward.get("final_boss", false) else live_board
	var combat_id := stage_combat_end(combat_engine, run_engine, state, ending_board, reason)
	state["progression"] = stage_receipt(state["progression"], {
		"event_type": "reward_offered", "idempotency_key": AnalyticsStore.reward_offered_key(combat_id),
		"context": context(combat_engine, run_engine, {}, state, live_board),
		"payload": reward_offered(run_engine, state, reason),
	})

static func stage_defeat(combat_engine: RefCounted, run_engine: RefCounted, state: Dictionary, combat: Dictionary, reason: String) -> void:
	stage_combat_end(combat_engine, run_engine, state, combat, reason)
	var run_context: Dictionary = context(combat_engine, run_engine, {}, state)
	var receipt: Dictionary = run_ended_receipt(run_engine, state, "defeat", run_context)
	# The original defeat emitter ran after the terminal wallet was settled.
	receipt["payload"]["held_embers"] = 0
	var room: Dictionary = run_engine.room_metadata(state, combat.get("room_coord", state.get("current_room", Vector2i.ZERO)))
	receipt["payload"]["defeat_fight_number"] = int(room.get("fight_number", 0))
	receipt["payload"]["defeat_room_type"] = str(combat.get("room_type", room.get("type", "")))
	state["progression"] = stage_receipt(state["progression"], receipt)

static func context(_combat_engine: RefCounted, _run_engine: RefCounted, _progression: Dictionary, run_state: Dictionary, combat_state: Dictionary = {}, card_id: String = "", card_instance_id: String = "") -> Dictionary:
	var room_meta: Dictionary = {}
	if not run_state.is_empty():
		room_meta = _run_engine.room_metadata(run_state, run_state.get("current_room", Vector2i.ZERO))
	var player: Dictionary = (combat_state.get("player", {}) as Dictionary) if not combat_state.is_empty() else {}
	var combat_analytics: Dictionary = combat_state.get("analytics", {}) as Dictionary
	var run_analytics: Dictionary = run_state.get("analytics", {}) as Dictionary
	var progression: Dictionary = Daily.effective_progression(run_state, run_state.get("progression", _progression))
	var context: Dictionary = {
		"balance_transition": (combat_state.get("balance_transition", {}) as Dictionary).duplicate(true),
		"run_id": str(run_analytics.get("run_id", "")),
		"debug_boss_run": bool(run_state.get("debug_boss_run", false)),
		"depth": int(run_state.get("umbra_depth", 0)),
		"combat_id": str(combat_analytics.get("combat_id", "")),
		"turn": int(combat_state.get("turn", 0)),
		"initiative_clock": int(combat_state.get("initiative_clock", 0)),
		"current_actor_kind": str((combat_state.get("current_actor", {}) as Dictionary).get("kind", "")),
		"current_actor_key": str((combat_state.get("current_actor", {}) as Dictionary).get("actor_key", "")),
		"room_depth": int(combat_state.get("room_depth", room_meta.get("depth", 0))),
		"room_element": str(combat_state.get("room_element", room_meta.get("element", ""))),
		"room_type": str(combat_state.get("room_type", room_meta.get("type", ""))),
		"guardian_id": str(combat_state.get("guardian_id", room_meta.get("guardian_id", ""))),
		"boss_id": str(combat_state.get("boss_id", room_meta.get("boss_id", ""))),
		"player_hp": int(player.get("hp", run_state.get("player_hp", -1))),
		"player_max_hp": int(player.get("max_hp", run_state.get("player_max_hp", -1))),
		"defiance_capacity": int(combat_state.get(
			RunEngineScript.DEFIANCE_CAPACITY_KEY,
			run_state.get(RunEngineScript.DEFIANCE_CAPACITY_KEY, 0)
		)),
		"defiance_remaining": int(combat_state.get(
			RunEngineScript.DEFIANCE_REMAINING_KEY,
			run_state.get(RunEngineScript.DEFIANCE_REMAINING_KEY, 0)
		)),
		"combat_unit_scale": 1,
		"rules_version": BoardSurfaceRules.RULES_VERSION,
		"surface_revision": int(combat_state.get("surface_event_sequence", 0)),
		"progression_level": int(progression.get("level", 1)),
		"progression_skills": preload("res://scripts/skill_tree_library.gd").analytics_ids(progression),
		"progression_skill_ranks": ProgressionStore.skill_ranks(progression),
		"relics": (combat_state.get("relics", run_state.get("relics", [])) as Array).duplicate(true),
		"moltshards": ProgressionStore.moltshard_count(progression),
		"deck_size": int((run_state.get("deck_cards", []) as Array).size()),
		"card_id": card_id,
		"card_instance_id": card_instance_id
	}
	if not combat_state.is_empty():
		var objective: Dictionary = combat_state.get("objective", {}) as Dictionary
		context["umbra_stage"] = _combat_engine.effective_umbra_stage(combat_state)
		context["umbra_radius"] = _combat_engine.effective_umbra_radius(combat_state)
		context["visible_enemy_count"] = _combat_engine.visible_enemy_ids(combat_state).size()
		context["objective_type"] = str(objective.get("type", CombatObjectiveRules.KILL_ALL))
		context["objective_name"] = CombatObjectiveRules.title_for_objective(objective)
	context.merge(preload("res://scripts/encounter_analytics_context.gd").fields(run_state, combat_state, room_meta), true)
	return context


static func recovery_marker_amount(combat_state: Dictionary) -> int:
	for loot_var: Variant in combat_state.get("loot", []):
		if typeof(loot_var) != TYPE_DICTIONARY:
			continue
		var loot: Dictionary = loot_var
		if bool(loot.get("claimed", false)):
			continue
		if str(loot.get("kind", "")) == "dropped_embers":
			return maxi(0, int(loot.get("amount", 0)))
	return 0

static func equipment_loot_ids(combat_state: Dictionary) -> Array:
	var ids: Array = []
	for loot_var: Variant in combat_state.get("loot", []):
		if typeof(loot_var) != TYPE_DICTIONARY:
			continue
		var loot: Dictionary = loot_var
		if bool(loot.get("claimed", false)) or str(loot.get("kind", "")) != "equipment":
			continue
		var equipment_id: String = str(loot.get("equipment_id", ""))
		if not equipment_id.is_empty():
			ids.append(equipment_id)
	return ids


static func run_started(_run_state: Dictionary, _progression: Dictionary) -> Dictionary:
	var recovery_marker: Dictionary = ProgressionStore.recovery_marker_for_run(_progression, _run_state)
	var starting_deck: Array = (_run_state.get("deck_cards", []) as Array).duplicate(true)
	return {
		"seed": int(_run_state.get("seed", 0)),
		"seeded": bool(_run_state.get("seeded", false)),
		Daily.DATE_KEY: str(_run_state.get(Daily.DATE_KEY, "")),
		Daily.PRACTICE_KEY: bool(_run_state.get(Daily.PRACTICE_KEY, false)),
		"seed_code": SeedCode.from_state(_run_state),
		"build_kind": "demo" if DemoBuild.is_demo() else "full",
		"depth": int(_run_state.get("umbra_depth", 0)),
		"run_index": int(_run_state.get("run_index", 0)),
		"player_start_hp": int(_run_state.get("player_hp", 0)),
		"player_max_hp": int(_run_state.get("player_max_hp", 0)),
		"starter_deck": preload("res://scripts/starter_deck_rules.gd").run_deck(_run_state),
		"starting_deck": starting_deck,
		"starting_deck_hash": JSON.stringify(starting_deck).sha256_text(),
		"reward_cards": (_run_state.get("reward_cards", []) as Array).duplicate(true),
		"attuned_magic_cards": (_run_state.get("attuned_magic_cards", []) as Array).duplicate(true),
		"magic_inventory": (_run_state.get("magic_inventory", []) as Array).duplicate(true),
		"equipped_items": (_run_state.get("equipped_items", []) as Array).duplicate(true),
		"item_inventory": (_run_state.get("item_inventory", []) as Array).duplicate(true),
		"equipped_equipment": (_run_state.get("equipped_equipment", {}) as Dictionary).duplicate(true),
		"equipment_inventory": (_run_state.get("equipment_inventory", []) as Array).duplicate(true),
		"equipment_grafts": (_run_state.get("equipment_grafts", {}) as Dictionary).duplicate(true),
		"collected_equipment": (_run_state.get("collected_equipment", []) as Array).duplicate(true),
		"recovery_marker_active": not recovery_marker.is_empty(),
		"recovery_marker_amount": int(recovery_marker.get("amount", 0)),
		"recovery_marker_coord": ProgressionStore.recovery_coord(_progression) if not recovery_marker.is_empty() else Vector2i(-999, -999)
	}

static func run_ended(_run_engine: RefCounted, _run_state: Dictionary, outcome: String) -> Dictionary:
	var run_stats: Dictionary = RunEngineScript.normalized_run_stats(_run_state.get("run_stats", {}))
	return {
		"outcome": outcome,
		"run_seconds": Length.run_seconds(_run_state),
		"sections_total": Length.sections_total(_run_state),
		"seeded": bool(_run_state.get("seeded", false)),
		Daily.DATE_KEY: str(_run_state.get(Daily.DATE_KEY, "")),
		Daily.PRACTICE_KEY: bool(_run_state.get(Daily.PRACTICE_KEY, false)),
		"seed_code": SeedCode.from_state(_run_state),
		"build_kind": "demo" if DemoBuild.is_demo() else "full",
		"depth": int(_run_state.get("umbra_depth", 0)),
		"turns_spent": int(_run_state.get("turns_spent", 0)),
		"held_embers": _run_engine.held_embers(_run_state),
		"mode": str(_run_state.get("mode", "room")),
		"enemies_killed": int(run_stats.get("enemies_killed", 0)),
		"damage_dealt": int(run_stats.get("damage_dealt", 0)),
		"damage_received": int(run_stats.get("damage_received", 0))
	}

static func combat_started(_combat_engine: RefCounted, _run_engine: RefCounted, _run_state: Dictionary, _combat_state: Dictionary, reason: String) -> Dictionary:
	var encounter_room: Dictionary = _run_engine.room_metadata(_run_state, _combat_state.get("room_coord", Vector2i.ZERO))
	var objective: Dictionary = _combat_state.get("objective", {}) as Dictionary
	return {
		"reason": reason,
		"surface_rules_version": BoardSurfaceRules.RULES_VERSION,
		"surfaces": (_combat_state.get("surfaces", {}) as Dictionary).duplicate(true),
		"encounter_id": str(encounter_room.get("encounter_id", "")),
		"difficulty_tier": str(_combat_state.get("difficulty_tier", "")),
		"fight_number": int(encounter_room.get("fight_number", 0)),
		"encounter_tier": int(encounter_room.get("encounter_tier", 0)),
		"biome": str(encounter_room.get("biome", "")),
		"room_name": str(_combat_state.get("room_name", "")),
		"room_type": str(_combat_state.get("room_type", "")),
		"room_coord": _combat_state.get("room_coord", Vector2i.ZERO),
		"recovery_marker_present": recovery_marker_amount(_combat_state) > 0,
		"recovery_marker_amount": recovery_marker_amount(_combat_state),
		"umbra_stage": _combat_engine.effective_umbra_stage(_combat_state),
		"umbra_radius": _combat_engine.effective_umbra_radius(_combat_state),
		"visible_enemy_count": _combat_engine.visible_enemy_ids(_combat_state).size(),
		"objective_type": str(objective.get("type", CombatObjectiveRules.KILL_ALL)),
		"objective_target_clock": int(objective.get("target_clock", 0)),
		"objective_leader_type": str(objective.get("leader_type", "")),
		"objective_exit_count": (objective.get("exits", []) as Array).size(),
		"objective_initial_enemy_count": int(objective.get("initial_enemy_count", (_combat_state.get("enemies", []) as Array).size())),
		"deck_cards": (_run_state.get("deck_cards", []) as Array).duplicate(true),
		"reward_cards": (_run_state.get("reward_cards", []) as Array).duplicate(true),
			"attuned_magic_cards": (_run_state.get("attuned_magic_cards", []) as Array).duplicate(true),
			"magic_inventory": (_run_state.get("magic_inventory", []) as Array).duplicate(true),
			"equipped_items": (_run_state.get("equipped_items", []) as Array).duplicate(true),
			"item_inventory": (_run_state.get("item_inventory", []) as Array).duplicate(true),
			"equipped_equipment": (_run_state.get("equipped_equipment", {}) as Dictionary).duplicate(true),
		"equipment_inventory": (_run_state.get("equipment_inventory", []) as Array).duplicate(true),
		"equipment_grafts": (_run_state.get("equipment_grafts", {}) as Dictionary).duplicate(true),
		"equipment_drops": equipment_loot_ids(_combat_state),
		"opening_hand": ((_combat_state.get("deck", {}) as Dictionary).get("hand", []) as Array).duplicate(true)
	}

static func combat_ended(_combat_engine: RefCounted, combat_state: Dictionary, reason: String, run_state: Dictionary = {}) -> Dictionary:
	var objective: Dictionary = combat_state.get("objective", {}) as Dictionary
	var objective_completion_tile: Vector2i = (
		(combat_state.get("player", {}) as Dictionary).get("pos", INVALID_TARGET_TILE)
		if str(objective.get("type", "")) == CombatObjectiveRules.REACH_EXIT
		else INVALID_TARGET_TILE
	)
	var objective_completion_exit: Dictionary = CombatObjectiveRules.exit_spec_for_target(objective, objective_completion_tile)
	var award_key: String = RunEngineScript.AWARDED_EQUIPMENT_KEY
	var awarded: Array = _combat_reward_equipment(run_state)
	if awarded.is_empty(): awarded = (combat_state.get(award_key, []) as Array).duplicate()
	var collected: Array = (combat_state.get("collected_equipment", []) as Array).duplicate()
	for item: String in awarded:
		if not collected.has(item): collected.append(item)
	return {
		"reason": reason,
		"outcome": _combat_engine.combat_outcome(combat_state),
		"turn": int(combat_state.get("turn", 0)),
		"initiative_clock": int(combat_state.get("initiative_clock", 0)),
		"objective_type": str(objective.get("type", CombatObjectiveRules.KILL_ALL)),
		"objective_target_clock": int(objective.get("target_clock", 0)),
		"doors_open_at_escape": int(_combat_engine.snare_escape_context(combat_state).get("doors_open_at_escape", 0)),
		"sealbinders_killed": int(_combat_engine.snare_escape_context(combat_state).get("sealbinders_killed", 0)),
		"snare_pressure": _combat_engine.SnareRules.Pressure.id(combat_state),
		"braziers_lit_at_dawn": int(_combat_engine.last_light_context(combat_state).get("braziers_lit_at_dawn", 0)),
		"brazier_snuffs": int(_combat_engine.last_light_context(combat_state).get("brazier_snuffs", 0)),
		"objective_reinforcement_waves": int(objective.get("reinforcement_waves_spawned", 0)),
		"objective_followers_cleared": int(objective.get("followers_cleared", 0)),
		"objective_completed_by_leader": bool(objective.get("completed_by_leader", false)),
		"hoarder_result": str(preload("res://scripts/hoarder_room_rules.gd").analytics(combat_state)["hoarder_result"]),
		"hoarder_caught_turn": int(preload("res://scripts/hoarder_room_rules.gd").analytics(combat_state)["hoarder_caught_turn"]),
		"objective_completion_tile": objective_completion_tile,
		"objective_completion_door": objective_completion_exit.get("door_tile", INVALID_TARGET_TILE),
		"objective_completion_destination": objective_completion_exit.get("coord", INVALID_ROOM_COORD),
		"room_embers": int(combat_state.get("room_embers", 0)),
		"recovered_embers": int(combat_state.get("recovered_embers_total", 0)),
		"collected_equipment": collected,
		award_key: awarded,
		"missed_equipment": (combat_state.get("missed_equipment", []) as Array).duplicate(true),
		"remaining_player_hp": int((combat_state.get("player", {}) as Dictionary).get("hp", 0)),
		"light_expose_applications": int(combat_state.get("umbra", {}).get("light_expose_applications", 0)),
		"vision_enemies_revealed": int(combat_state.get("umbra", {}).get("vision_enemies_revealed_total", 0)),
		"umbra_tiles_illuminated": int((combat_state.get("umbra", {}) as Dictionary).get("tiles_illuminated_total", 0)),
		"umbra_enemies_revealed": int((combat_state.get("umbra", {}) as Dictionary).get("enemies_revealed_total", 0)),
		"umbra_movement_interruptions": int((combat_state.get("umbra", {}) as Dictionary).get("movement_interrupted_total", 0)),
		"umbra_hidden_attack_damage_received": int((combat_state.get("umbra", {}) as Dictionary).get("hidden_attack_damage_received_total", 0))
	}

static func _combat_reward_equipment(run_state: Dictionary) -> Array:
	var mode: String = str(run_state.get("mode", ""))
	if mode not in ["reward", "treasure"]: return []
	var reward_key: String = "guardian_reward" if mode == "treasure" else "pending_reward"
	return (run_state.get(reward_key, {}).get(RunEngineScript.AWARDED_EQUIPMENT_KEY, []) as Array).duplicate()

static func reward_offered(_run_engine: RefCounted, _run_state: Dictionary, reason: String) -> Dictionary:
	var reward_state: Dictionary = _run_state.get("pending_reward", {})
	var offered_cards: Array = reward_state.get("cards", []).duplicate()
	var deck_element: String = RunDeck.element(_run_state)
	var deck_match: Array[bool]
	for card_id: String in offered_cards:
		deck_match.append(not deck_element.is_empty() and GameData.card_element(card_id) == deck_element)
	return {
		"reason": reason,
		"reward_kind": "dragon_milestone" if _run_engine.is_dragon_reward(_run_state) else ("guardian_trophy" if not (_run_state.get("guardian_reward", {}) as Dictionary).is_empty() else "combat"),
		"boss_id": reward_state.get("boss_id", ""),
		"milestone_id": reward_state.get("milestone_id", ""),
		"awarded_relic": reward_state.get("relic_id", ""),
		RunEngineScript.AWARDED_EQUIPMENT_KEY: _combat_reward_equipment(_run_state),
		"next_descent": bool(reward_state.get("next_descent", false)),
		"moltshards": int(reward_state.get("moltshards", 0)),
		"healed_amount": int(reward_state.get("healed_amount", 0)),
		"offered_relics": (_run_state.get("pending_relics", []) as Array).duplicate(),
		"offered_cards": offered_cards,
		"deck_element": deck_element if not deck_element.is_empty() else null,
		"deck_match": deck_match,
		"heal_amount": int(reward_state.get("heal_amount", 0)),
		"ember_amount": int(reward_state.get("ember_amount", 0))
	}

static func reward_choice(choice_kind: String, reward_state: Dictionary, selected_card_id: String, player_hp_before: int, player_hp_after: int) -> Dictionary:
	return {
		"reward_kind": str(reward_state.get("kind", "combat")),
		"event_id": str(reward_state.get("event_id", "")),
		"choice_kind": choice_kind,
		"selected_card_id": selected_card_id,
		"destination": "deck" if choice_kind == "card" else "",
		"offered_cards": (reward_state.get("cards", []) as Array).duplicate(true),
		"heal_amount": int(reward_state.get("heal_amount", 0)),
		"ember_amount": int(reward_state.get("ember_amount", 0)),
		"player_hp_before": player_hp_before,
		"player_hp_after": player_hp_after
	}


## Ice receipts survive a hit spending Expose before the card finishes. Compare
## against the net increase per actor so unspent Ice stacks aren't counted twice.
static func card_play_expose(before: Dictionary, after: Dictionary, events: Array[Dictionary]) -> Dictionary:
	var ice_by_actor: Dictionary = after.get(IceRules.CARD_EXPOSE_KEY, {})
	var recorded_by_actor: Dictionary = {}
	for event: Dictionary in events:
		if event.get("surface") != "ice" or event.get("kind") != "status_applied" or event.get("status") != "expose" or event.get("trigger") != "entry":
			continue
		var actor_key: String = str(event.get("actor_key", ""))
		recorded_by_actor[actor_key] = int(recorded_by_actor.get(actor_key, 0)) + maxi(0, int(event["amount"]) - int(event.get("expose_before", 0)))
	var player_delta: int = int(after.get("player", {}).get("expose", 0)) - int(before.get("player", {}).get("expose", 0))
	var before_by_id: Dictionary = {}
	for enemy: Dictionary in before.get("enemies", []):
		before_by_id[int(enemy["id"])] = int(enemy.get("expose", 0))
	var enemy_total: int = 0
	for key: String in recorded_by_actor:
		if key.begins_with("enemy_"): enemy_total += int(recorded_by_actor[key])
	for enemy: Dictionary in after.get("enemies", []):
		var id: int = int(enemy["id"])
		var net: int = int(enemy.get("expose", 0)) - int(before_by_id.get(id, enemy.get("expose", 0)))
		var actor_key: String = "enemy_%d" % id
		enemy_total += _net_expose_without_ice(net, int(recorded_by_actor.get(actor_key, 0)), ice_by_actor.get(actor_key, {}))
	var player_ice: int = int(recorded_by_actor.get("player", 0))
	return {"player": player_ice + _net_expose_without_ice(player_delta, player_ice, ice_by_actor.get("player", {})), "enemy": enemy_total}

static func _net_expose_without_ice(net: int, applied: int, tracked: Dictionary) -> int:
	# Checkpoints made before the per-card tracking still have the surface
	# receipts. If all we know is the total applied, assume it can all remain.
	var unspent: int = int(tracked["unspent"]) if applied > 0 and int(tracked.get("applied", 0)) == applied else applied
	return maxi(0, net - unspent)

static func card_play_light_and_vision(printed_card: Dictionary, before_umbra: Dictionary, after_umbra: Dictionary) -> Dictionary:
	return {
		"radiance_card": bool(printed_card.get("light_vision_family", false)),
		"vision_enemies_revealed": maxi(0, int(after_umbra.get("vision_enemies_revealed_total", 0)) - int(before_umbra.get("vision_enemies_revealed_total", 0))),
	}
