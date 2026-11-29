extends RefCounted

const Data = preload("res://scripts/game_data.gd")
const Store = preload("res://scripts/progression_store.gd")
const Run = preload("res://scripts/run_engine.gd")
const Queue = preload("res://scripts/equip_prompt_queue.gd")
const TRINKET := Data.UMBRA_REWARD_EQUIPMENT_ID
const RULES_SEED: int = 31

static func verify() -> bool:
	var engine := Run.new()
	var start: Dictionary = engine.create_new_run(RULES_SEED, Store.default_data())
	if start["equipped_equipment"]["trinket"] != "":
		return false
	var combat := {"collected_equipment": [TRINKET], "deck": {"draw": ["quick_stab"]}}
	start["mode"] = "combat"
	var picked: Dictionary = engine.set_combat_state(start, combat)
	var queue := Queue.new()
	queue.record_fight(start, picked)
	var late: Dictionary = engine._apply_collected_equipment_to_owned_state(picked.duplicate(true),
		{"collected_equipment": ["ember_pendant"]})
	return (
		picked["equipped_equipment"]["trinket"] == TRINKET
		and picked["combat_state"]["deck"] == combat["deck"]
		and picked["deck_cards"].has("lantern_shot")
		and not picked["equipment_inventory"].has(TRINKET)
		and picked["notice"] == "Found Cracked Lantern."
		and engine.loadout_asset_is_new(picked, "equipment", TRINKET)
		and not queue.has_pending()
		and late["equipped_equipment"]["trinket"] == TRINKET
		and late["equipment_inventory"].has("ember_pendant")
		and not late["deck_cards"].has("ember_tithe")
	)
