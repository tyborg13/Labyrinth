extends RefCounted

const Rules = preload("res://scripts/opening_boon_rules.gd")
const Data = preload("res://scripts/game_data.gd")
const Store = preload("res://scripts/progression_store.gd")
const Dialogue = preload("res://scripts/dialogue_engine.gd")
const Inline = preload("res://scripts/inline_icon_text.gd")
const HEIRLOOM_ITEM := "iron_cleaver"
const ODD_MAX_HEALTH := 41
const WOUNDED_START_HP := 21
const SHOP_A := Vector2i(2, 1)
const SHOP_B := Vector2i(4, 1)
const PRICE_FIXTURE := 11


static func run(proof: SceneTree) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = proof.SEED
	for id: String in Rules.definitions()["boons"]:
		var state: Dictionary = proof.base.duplicate(true)
		if id == "pawned_light":
			state["player_max_hp"] = ODD_MAX_HEALTH
			state["player_hp"] = ODD_MAX_HEALTH
		var offer: Dictionary = Rules.roll(id, state, rng)
		if id == "heirloom":
			state["progression"] = Store.leave_heirloom(state["progression"], HEIRLOOM_ITEM)
			offer["item"] = HEIRLOOM_ITEM
		state["opening_boon"] = {"offers": [offer], "offered": true, "resolved": false}
		var label := RichTextLabel.new()
		Inline.apply_to(label, Rules.text(offer), Inline.DEFAULT_ICON_SCALE, true)
		print("TXT57 BOON %s %s" % [id, JSON.stringify(label.get_parsed_text().strip_edges())])
		label.free()
		var selected: Array = []
		if id in ["elemental_gift", "blood_price"]: selected = [offer["spells"][0]]
		if id == "purge": selected = Rules.starter_spells(state).slice(0, 2)
		var commit: Dictionary = Rules.choose(proof.run, state, id, selected)
		proof.observe(id, "chosen", commit["opening_boon"].get("chosen", ""), id)
		_check(proof, id, state, offer, selected, commit)
	_dialogue(proof)


static func _check(proof: SceneTree, id: String, state: Dictionary, offer: Dictionary, selected: Array, next: Dictionary) -> void:
	var delta: int = int(next["player_max_hp"]) - int(state["player_max_hp"])
	var magic: Array = state["attuned_magic_cards"]
	match id:
		"elemental_gift", "blood_price", "focus":
			var spells: Array = offer["spells"]
			var rare := id != "focus"
			var wanted: String = "rare" if rare else "common"
			var element: String = offer.get("element", "")
			var in_pool: bool = spells.all(func(card: String) -> bool: return card in Rules.spell_pool(wanted, element))
			var unique: Dictionary = {}
			for card: String in spells: unique[card] = true
			var expected_count: int = 4 if id == "focus" else 3 if id == "elemental_gift" else 5
			var expected: Array = spells if id == "focus" else magic + selected
			var invalid: Dictionary = Rules.choose(proof.run, state, id, [] if rare else [spells[0]])
			proof.observe(id, "spells", [spells.size(), unique.size(), in_pool, next["attuned_magic_cards"], delta,
				invalid["opening_boon"]["resolved"]], [expected_count, expected_count, true, expected, -5 if id == "blood_price" else 0, false])
		"armory", "heirloom":
			var item: String = offer["item"]
			var slot: String = Data.equipment_slot(item)
			var old: String = state["equipped_equipment"][slot]
			proof.observe(id, "gear", [
				next["equipped_equipment"][slot], next["collected_equipment"].has(old), next["equipment_inventory"].has(old),
				Data.equipment_rarity(item), Store.heirloom(next["progression"])],
				[item, false, false, "rare" if id == "armory" else "common", ""])
		"purge":
			var expected: Array = magic.duplicate()
			for card: String in selected: expected.erase(card)
			var invalid: Dictionary = Rules.choose(proof.run, state, id, [selected[0], selected[0]])
			proof.observe(id, "removal", [selected.size(), next["attuned_magic_cards"], invalid["opening_boon"]["resolved"]],
				[2, expected, false])
		"vitality":
			proof.observe(id, "health", [delta, int(next["player_hp"]) - int(state["player_hp"])], [6, 6])
		"trinket", "pawned_light":
			var relic: String = offer["relic"]
			var rare := id == "pawned_light"
			if rare:
				var wounded: Dictionary = state.duplicate(true)
				wounded["player_max_hp"] = 24
				wounded["player_hp"] = WOUNDED_START_HP
				var committed: Dictionary = Rules.choose(proof.run, wounded, id)
				proof.observe(id, "wounded_start", [committed["player_hp"], committed["player_max_hp"]], [12, 24])
			proof.observe(id, "relic_health", [next["relics"].has(relic), Data.relic_def(relic)["rarity"],
				next["player_hp"] if rare else 0], [true, "rare" if rare else "common", 21 if rare else 0])
		"debt":
			var gain: int = proof.run.held_embers(next) - proof.run.held_embers(state)
			var restored: Dictionary = bytes_to_var(var_to_bytes(next))
			restored = proof.run.repair_loaded_run_state(restored)
			var before: int = Rules.price(restored, PRICE_FIXTURE)
			restored["current_room"] = SHOP_A
			Rules.enter_scavenger(restored)
			var first: int = Rules.price(restored, PRICE_FIXTURE)
			restored["current_room"] = SHOP_B
			Rules.enter_scavenger(restored)
			proof.observe(id, "surcharge", [gain, before, first, Rules.price(restored, PRICE_FIXTURE)], [120, 11, 17, 11])


static func _dialogue(proof: SceneTree) -> void:
	var state: Dictionary = proof.base.duplicate(true)
	state["opening_boon"] = {"offers": [{"boon": "vitality"}], "resolved": false}
	var declined: Dictionary = Rules.choose(proof.run, state, "")
	proof.observe("boon_decline", "choice", [
		declined["opening_boon"]["resolved"], declined["opening_boon"]["chosen"], declined["deck_cards"] == state["deck_cards"],
		declined["player_max_hp"] == state["player_max_hp"]], [true, "", true, true])
	var dialogue := Dialogue.new()
	for kind: String in ["offer", "taken", "declined", "heirloom_prompt", "heirloom_confirmation"]:
		print("TXT57 DIALOGUE %s %s" % [kind, JSON.stringify(dialogue.boon_dialogue(kind)["lines"][0]["text"])])
