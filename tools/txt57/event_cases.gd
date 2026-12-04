extends RefCounted

const Data = preload("res://scripts/game_data.gd")
const Events = preload("res://scripts/event_rules.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Length = preload("res://scripts/descent_length_rules.gd")
const Choice = preload("res://scripts/event_view_choice.gd")
const Depth = preload("res://scripts/depth_rules.gd")
const Store = preload("res://scripts/progression_store.gd")
const ROOM_HEALTH := 40
const CURRENT_HEALTH := 17
const HELD_EMBERS := 240
const PACK_FIXTURE := ["bone_ward_charm", "flash_powder"]
const PROOF_TEXT_SIZE := 18
const CHECKPOINT := "user://txt57_event.save"
const MAGIC_FIXTURE := ["pale_spark", "dull_bolt", "waning_pulse"]


static func run(proof: SceneTree) -> void:
	for id: String in Data.events():
		var event: Dictionary = Data.event_def(id)
		var state: Dictionary = _fixture(proof, id, event)
		for choice: Dictionary in event["choices"]:
			var key := "%s/%s" % [id, choice["id"]]
			_choice(proof, key, state, choice)
			var deep: Dictionary = state.duplicate(true)
			deep[Depth.STATE_KEY] = 20
			_choice(proof, key, deep, choice)
			_requirements(proof, key, state, choice)
	_edges(proof)


static func _fixture(proof: SceneTree, id: String, definition: Dictionary) -> Dictionary:
	var state: Dictionary = proof.base.duplicate(true)
	var bounds: Vector2i = Events.section_bounds(definition, Length.revision(state))
	var chosen: Dictionary = {}
	var score := -1
	for room: Dictionary in state["rooms"].values():
		if room.get("type", "") != "event": continue
		var section: int = room.get("section_index", 0)
		if section < bounds.x or section > bounds.y: continue
		state["current_room"] = room["coord"]
		var value: int = Events.reveal_targets(state, 4).size()
		if definition["pool"] == "any" or definition["pool"] == Events.section_element(state): value += 100
		if value <= score: continue
		chosen = room
		score = value
	if chosen.is_empty():
		for room: Dictionary in state["rooms"].values():
			if room.get("section_index", -1) != bounds.x: continue
			chosen = room
			break
	state["current_room"] = chosen["coord"]
	chosen["type"] = "event"
	chosen["cleared"] = false
	chosen["event_id"] = id
	state["player_hp"] = CURRENT_HEALTH
	state["player_max_hp"] = ROOM_HEALTH
	state = proof.run.set_held_embers(state, HELD_EMBERS)
	state["equipped_equipment"]["trinket"] = "bone_dice"
	state["item_inventory"] = PACK_FIXTURE.duplicate()
	state["attuned_magic_cards"] = MAGIC_FIXTURE.duplicate()
	return Events.enter_event(proof.run._rebuild_deck_cards(state))


static func _choice(proof: SceneTree, key: String, state: Dictionary, choice: Dictionary) -> void:
	var id: String = Events.current_id(state)
	var pick: String = choice["id"]
	var depth: int = Depth.depth(state)
	var label: String = Events.choice_label(state, choice)
	var reason: String = Events.choice_block_reason(state, id, pick)
	var preview: Array = []
	var button := Choice.new()
	var displayed_choice := {"id": pick, "label": label}
	button.configure(0, displayed_choice, Events.preview_lines(state, id, pick), reason, PROOF_TEXT_SIZE)
	for row: RichTextLabel in button.rows:
		if row.has_meta("event_preview"):
			preview.append(row.get_meta("event_preview"))
	label = button.choice_label
	button.free()
	var result: Dictionary = proof.run.resolve_map_event(state, pick)
	var data: Dictionary = result["event_state"]
	var expected_outcomes: Array = Events.preview_choice(state, pick)
	var applied: Array = data["outcomes"].duplicate(true)
	if data["page"] == "result":
		var continued: Dictionary = proof.run.resolve_map_event(result, "continue")
		for outcome: Dictionary in applied:
			if outcome["type"] == "card_choice": outcome["cards"] = continued["pending_reward"]["cards"]
	var verified: bool = expected_outcomes == applied and data["page"] == ("result" if reason.is_empty() else "choices")
	if reason.is_empty():
		verified = verified and _outcome_ids(preview) == _committed_ids(applied)
		var preview_amounts: Array = []
		var outcome_amounts: Array = []
		for line: Dictionary in preview:
			if line.has("amount"): preview_amounts.append(int(line["amount"]))
		for outcome: Dictionary in applied:
			if outcome["type"] in ["hp", "heal", "heal_percent", "max_hp", "embers"] and (not outcome.has("substitution_for") or outcome["substitution_for"] == "reforge"):
				outcome_amounts.append(int(outcome["amount"]))
		verified = verified and preview_amounts == outcome_amounts
	proof.observe(key, "depth%d" % depth, verified, true)
	print("TXT57 EVENT %s %d %s" % [key, depth, JSON.stringify({
		"coord": str(state["current_room"]), "section": Events.section_index(state), "element": Events.section_element(state),
		"label": label, "reason": reason, "preview": preview, "outcomes": applied,
		"narrative": data["result_text"], "receipt": Events.outcome_lines(result)
	})])


static func _outcome_ids(preview: Array) -> Array:
	var result: Array = []
	for line: Dictionary in preview:
		if line["kind"] != "defiance": result.append_array(line["ids"])
	return result


static func _committed_ids(outcomes: Array) -> Array:
	var result: Array = []
	for outcome: Dictionary in outcomes:
		if outcome.has("id"): result.append(outcome["id"])
		elif outcome.has("cards"): result.append_array(outcome["cards"])
		elif outcome.has("to"): result.append_array([outcome["from"], outcome["to"]])
	return result


static func _requirements(proof: SceneTree, key: String, state: Dictionary, choice: Dictionary) -> void:
	for req: Dictionary in choice.get("requires", []):
		var blocked: Dictionary = state.duplicate(true)
		var kind: String = req["type"]
		var expected := ""
		var amount: int = int(req.get("amount", 0))
		match kind:
			"health_missing":
				blocked["player_hp"] = blocked["player_max_hp"]
				expected = "Your Health is full."
			"hp_above":
				blocked["player_hp"] = amount
				expected = "Requires more than %d Health." % amount
			"max_hp_above":
				blocked["player_max_hp"] = amount
				expected = "Requires more than %d max Health." % amount
			"embers_at_least":
				blocked = proof.run.set_held_embers(blocked, amount - 1)
				expected = "Requires %d Embers." % amount
			"has_item":
				blocked["item_inventory"] = []
				blocked["equipped_items"] = []
				expected = "Requires an item."
			"has_equipment":
				blocked["equipped_equipment"].erase(req["slot"])
				expected = "Requires an equipped %s." % Events.slot_name(req["slot"])
			"has_attuned_magic":
				blocked["attuned_magic_cards"] = []
				expected = Events.MAGIC_REQUIREMENT_COPY
		var reason: String = Events.choice_block_reason(blocked, Events.current_id(state), choice["id"])
		proof.observe(key, kind, reason, expected)


static func _edges(proof: SceneTree) -> void:
	for scenario: Array in [
		["whispering_well", "drink"], ["drowned_chapel", "wash"],
		["hoarfrost_spring", "bathe"], ["last_hearth", "warm"],
	]:
		var event: String = scenario[0]
		var choice: String = scenario[1]
		var full: Dictionary = _fixture(proof, event, Data.event_def(event))
		full["player_hp"] = full["player_max_hp"]
		proof.observe(event + "/" + choice, "full_health", [
			Events.choice_block_reason(full, event, choice), Events.preview_choice(full, choice).is_empty(),
			proof.run.resolve_map_event(full, choice) == full], ["Your Health is full.", true, true])
	_forge(proof)
	var id := "shrine_last_door"
	var pick := "kneel"
	var state: Dictionary = _fixture(proof, id, Data.event_def(id))
	var capacity: int = proof.run.defiance_capacity(state)
	var remaining: int = proof.run.defiance_remaining(state)
	var result: Dictionary = proof.run.resolve_map_event(state, pick)
	Store.set_run_storage_path(CHECKPOINT)
	var saved: bool = Store.save_run_state(result)
	var loaded: Dictionary = Store.load_checkpoint_for_resume()
	Store.set_run_storage_path(Store.DEFAULT_RUN_STORAGE_PATH)
	var restored: Dictionary = proof.run.repair_loaded_run_state(loaded)
	var continued: Dictionary = proof.run.resolve_map_event(restored, "continue")
	proof.observe(id + "/" + pick, "defiance_continue", [
		saved, not loaded.is_empty(), proof.run.defiance_capacity(continued) - capacity, proof.run.defiance_remaining(continued) - remaining,
		continued.get("event_defiance_bonus", 0)], [true, true, 1, 1, 1])


static func _forge(proof: SceneTree) -> void:
	var id := "abandoned_forge"
	var pick := "weapon"
	var state: Dictionary = _fixture(proof, id, Data.event_def(id))
	for gear: String in Data.equipment_ids():
		if Data.equipment_slot(gear) == "weapon":
			state["equipment_inventory"].append(gear)
	var choice: Dictionary = Events.choice_def(id, pick)
	for depth: int in [0, 20]:
		state[Depth.STATE_KEY] = depth
		var health_cost: int = 3 if depth == 0 else 4
		var result: Dictionary = proof.run.resolve_map_event(state, pick)
		var rows: Array[Dictionary] = Events.preview_lines(state, id, pick)
		proof.observe(id + "/" + pick, "empty_reforge_pool_d%d" % depth, [
			rows[0]["text"], rows[0].get("resource"), rows[0].get("amount"), rows[1]["text"],
			result["equipped_equipment"]["weapon"], proof.run.held_embers(result) - proof.run.held_embers(state),
			int(state["player_hp"]) - int(result["player_hp"]), result["event_state"]["result_text"]],
			["Gain 40 Embers.", "ember", 40, "Lose %d @icon(health)." % health_cost,
				"training_sword", 40, health_cost, choice["reforge_fallback_result"]])
	state[Depth.STATE_KEY] = 0
	state["equipment_inventory"].erase("iron_cleaver")
	var replacement: Dictionary = proof.run.resolve_map_event(state, pick)
	proof.observe(id + "/" + pick, "same_rarity", [
		replacement["equipped_equipment"]["weapon"], Data.equipment_rarity(replacement["equipped_equipment"]["weapon"]),
		replacement["event_state"]["result_text"]], ["iron_cleaver", "common", choice["result"]])
