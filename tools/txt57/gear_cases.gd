extends RefCounted

const Data = preload("res://scripts/game_data.gd")
const Preview = preload("res://scripts/item_preview_builders.gd")
const Widget = preload("res://scripts/card_widget.gd")
const GEAR := "iron_cleaver"
const MELEE_RELIC := "duelist_whetstone"
const BOARD_TILE := Vector2i(4, 3)


static func run(proof: SceneTree) -> void:
	var builder := Preview.new()
	builder.use_run_display = true
	for id: String in Data.equipment_ids():
		var item: Dictionary = Data.equipment_def(id)
		var state: Dictionary = proof.base.duplicate(true)
		state["equipment_inventory"].append(id)
		state["collected_equipment"].append(id)
		var equipped: Dictionary = proof.run.equip_equipment(state, id)
		builder.state = equipped
		var tooltip: Control = builder.equipment_tooltip(id)
		var cards: Array = []
		for node: Node in tooltip.find_children("*", "Control", true, false):
			if node is Widget:
				cards.append(node.card_id)
		var labels: Array = []
		for node: Node in tooltip.find_children("*", "Label", true, false):
			labels.append(node.text)
		tooltip.free()
		var slot: String = item["slot"]
		var meta := "%s | %s" % [slot.capitalize(), str(item["rarity"]).capitalize()]
		var previous: String = str(state["equipped_equipment"].get(slot, ""))
		var expected_deck: Array = state["deck_cards"].duplicate()
		if previous != id:
			for card: String in Data.equipment_def(previous).get("cards", []):
				expected_deck.erase(card)
			expected_deck.append_array(item["cards"])
		var actual_deck: Array = equipped["deck_cards"].duplicate()
		expected_deck.sort()
		actual_deck.sort()
		proof.observe(id, "tooltip_and_equip", [cards, meta in labels, equipped["equipped_equipment"].get(slot), actual_deck == expected_deck],
			[item["cards"], true, id, true])
	_lock(proof, builder)
	_pickup(proof)
	_snapshot(proof)


static func _lock(proof: SceneTree, builder: RefCounted) -> void:
	var state: Dictionary = proof.base.duplicate(true)
	state["equipment_inventory"].append(GEAR)
	state["collected_equipment"].append(GEAR)
	var outcomes: Array = []
	for mode: String in ["room", "campfire", proof.run.MODE_PRE_BATTLE, "combat", "reward"]:
		state["mode"] = mode
		builder.equipment_locked = not proof.run.can_change_equipment(state)
		var tooltip: Control = builder.equipment_tooltip(GEAR)
		var shown := false
		for node: Node in tooltip.find_children("*", "Label", true, false):
			shown = shown or node.text == "Locked in combat"
		tooltip.free()
		outcomes.append([mode, shown, proof.run.equip_equipment(state, GEAR)["equipped_equipment"]["weapon"]])
	proof.observe("gear_shared", "lock", outcomes, [
		["room", false, GEAR], ["campfire", false, GEAR], [proof.run.MODE_PRE_BATTLE, false, GEAR],
		["combat", true, "training_sword"], ["reward", true, "training_sword"]])


static func _pickup(proof: SceneTree) -> void:
	var layout: Dictionary = proof.room([proof.EAST, proof.FAR],
		[{"kind": "equipment", "equipment_id": GEAR, "pos": BOARD_TILE}])
	var state: Dictionary = proof.combat.create_combat(proof.SEED, layout, proof.snapshot())
	var walked: Dictionary = proof.combat.apply_player_movement(state, BOARD_TILE)
	var blink: Dictionary = proof.combat.apply_player_action(state, {"type": "blink", "range": 2}, BOARD_TILE)
	var victory := state.duplicate(true)
	victory["enemies"] = []
	var missed: Dictionary = proof.combat.resolve_missed_equipment_after_victory(victory)
	proof.observe("gear_shared", "pickup", [
		walked.get("collected_equipment", []), blink.get("collected_equipment", []),
		missed.get("missed_equipment", []), missed["loot"][0].get("resolution", "")],
		[[GEAR], [GEAR], [GEAR], "missed"])


static func _snapshot(proof: SceneTree) -> void:
	var baseline: Dictionary = proof.snapshot()
	var geared := baseline.duplicate(true)
	geared["equipped_equipment"] = {"weapon": GEAR}
	var layout: Dictionary = proof.room()
	var bare: Dictionary = proof.combat.create_combat(proof.SEED, layout, baseline)
	var with_gear: Dictionary = proof.combat.create_combat(proof.SEED, layout, geared)
	with_gear.erase("equipped_equipment")
	bare.erase("equipped_equipment")
	var unchanged := with_gear == bare
	baseline["relics"] = [MELEE_RELIC]
	var with_relic: Dictionary = proof.combat.create_combat(proof.SEED, layout, baseline)
	geared["relics"] = [MELEE_RELIC]
	var stacked: Dictionary = proof.combat.create_combat(proof.SEED, layout, geared)
	stacked.erase("equipped_equipment")
	with_relic.erase("equipped_equipment")
	proof.observe("gear_shared", "metadata_only", [unchanged, stacked == with_relic], [true, true])
