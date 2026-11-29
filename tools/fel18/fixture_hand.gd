extends "res://tools/inspection_fixture.gd"
## Stage a copy of fel-01 and use the inspection tool's --hand implementation.

const Checkpoint = preload("res://tools/fel01/checkpoint.gd")
const Plan = preload("res://tools/fel18/plan.gd")
const ACTIVE_ZONES := ["hand", "draw", "discard"]

func stage_fight(fight: String, count: int, destination: String) -> Dictionary:
	var source: String = Plan.FIXTURE_ROOT.path_join(Plan.FIXTURES[fight])
	if not Checkpoint.stage(source, destination): return {}
	var saved: Dictionary = ProgressionStore.load_saved_run()
	var combat: Dictionary = saved.get("combat_state", {})
	if saved.get("mode") != "combat" or combat.is_empty(): return {}
	var deck: Dictionary = combat["deck"]
	var original: Array = deck["hand"].duplicate()
	var cards: Array[String] = Plan.hand_for(fight, count, original)
	if original == cards: return {"original": original, "hand": cards, "source": source, "override": ""}
	# Take a real copy of each card from its old zone. Return displaced hand
	# cards to the bottom of draw, leaving relative pile order intact.
	var remaining: Dictionary = {}
	for zone: String in ACTIVE_ZONES: remaining[zone] = deck[zone].duplicate()
	for card: String in cards:
		var found := false
		for zone: String in ACTIVE_ZONES:
			var pile: Array = remaining[zone]
			if not pile.has(card): continue
			pile.erase(card)
			found = true
			break
		if not found: return {}
	var draw: Array[String]
	draw.assign(remaining["hand"] + remaining["draw"])
	var discard: Array[String]
	discard.assign(remaining["discard"])
	var original_deck: Dictionary = deck.duplicate(true)
	deck["draw"] = draw
	deck["discard"] = discard
	_options = _parse_args()
	_options["hand"] = ",".join(cards)
	var overridden: Dictionary = _apply_combat_overrides(saved)
	if _failed or overridden.is_empty(): return {}
	# Keep the checkpoint and every non-deck field exactly as staged.
	var overridden_deck: Dictionary = overridden["combat_state"]["deck"]
	original_deck["hand"] = overridden_deck["hand"]
	original_deck["draw"] = draw
	original_deck["discard"] = discard
	combat["deck"] = original_deck
	if not ProgressionStore.install_replacement_run(saved): return {}
	return {"original": original, "hand": cards, "source": source, "override": "--hand " + _options["hand"]}
