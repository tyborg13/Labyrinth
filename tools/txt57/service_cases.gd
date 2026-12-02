extends RefCounted

const Data = preload("res://scripts/game_data.gd")
const Store = preload("res://scripts/progression_store.gd")
const Skills = preload("res://scripts/skill_tree_library.gd")
const Recap = preload("res://scripts/run_end_recap_overlay.gd")
const Shop = preload("res://scripts/scavenger_shop_view.gd")
const Scene = preload("res://scripts/run_scene.gd")
const Depth = preload("res://scripts/depth_rules.gd")
const Boons = preload("res://scripts/opening_boon_rules.gd")
const Special = preload("res://scripts/special_encounter_library.gd")
const Snare = preload("res://scripts/snare_room_rules.gd")
const Hoarder = preload("res://scripts/hoarder_room_rules.gd")
const Last = preload("res://scripts/last_light_rules.gd")
const STOCK_ITEM := "iron_cleaver"
const SHOP_WALLET := 400


static func run(proof: SceneTree) -> void:
	_shop(proof)
	_hearth(proof)
	_specials(proof)


static func _shop(proof: SceneTree) -> void:
	var state: Dictionary = proof.base.duplicate(true)
	var found: Dictionary = {}
	for room: Dictionary in state["rooms"].values():
		if room.get("type", "") == "scavenger":
			found = room
			break
	state["current_room"] = found["coord"]
	found[proof.run.MERCHANT_STOCK_KEY] = [STOCK_ITEM]
	state = proof.run.set_held_embers(state, SHOP_WALLET)
	var shop := Shop.new()
	shop.set("_run_engine", proof.run)
	for row: Array in [[0, false, 100], [0, true, 150], [16, false, 110], [16, true, 165]]:
		var trial: Dictionary = state.duplicate(true)
		trial[Depth.STATE_KEY] = row[0]
		if row[1]:
			trial["boon_debt"] = {"pending": true}
			Boons.enter_scavenger(trial)
		shop.set("_run_state", trial)
		var price: int = shop.call("_item_price", STOCK_ITEM, false)
		var purchased: Dictionary = proof.run.buy_merchant_item(trial, "scavenger", STOCK_ITEM)
		proof.observe("scavenger_prices", "d%d_debt%s" % [row[0], str(row[1])],
			[price, SHOP_WALLET - proof.run.held_embers(purchased), proof.run.merchant_sell_value("scavenger", STOCK_ITEM)],
			[row[2], row[2], 35])
		print("TXT57 SERVICE scavenger %s" % JSON.stringify(shop.call("_offer_tooltip", STOCK_ITEM, false, true)))
	var cost_by_tier: Dictionary = {}
	var table: Dictionary = Data.scavenger_prices()["buy_cost_by_rarity"]
	for category: String in table:
		for item: String in proof.run._available_merchant_offer_ids({}, category, []):
			var rarity: String = proof.run._merchant_offer_rarity(category, item)
			var expected: int = table[category][rarity]
			var matches: bool = proof.run.merchant_buy_cost("scavenger", item) == expected
			var key := "%s/%s" % [category, rarity]
			cost_by_tier[key] = matches and cost_by_tier.get(key, true)
	proof.observe("scavenger_prices", "price_table", cost_by_tier.values().all(func(ok: bool) -> bool: return ok), true)
	print("TXT57 SERVICE price_tiers %s" % JSON.stringify(cost_by_tier))
	var first: int = proof.run.scavenger_purge_price(state)
	state["priced_magic_purges"] = 1
	var second: int = proof.run.scavenger_purge_price(state)
	state = proof.run.set_held_embers(state, SHOP_WALLET)
	var spell: String = state["attuned_magic_cards"][0]
	var purged: Dictionary = proof.run.purge_magic_card(state, spell, "scavenger")
	proof.observe("scavenger_purge", "prices_and_payment", [
		first, second, SHOP_WALLET - proof.run.held_embers(purged), purged["attuned_magic_cards"].size()],
		[50, 75, 75, state["attuned_magic_cards"].size() - 1])
	shop.free()


static func _hearth(proof: SceneTree) -> void:
	var scene := Scene.new()
	scene.set("_run_engine", proof.run)
	var state: Dictionary = proof.base.duplicate(true)
	state["mode"] = "campfire"
	state["player_hp"] = 15
	for depth: int in [0, 5]:
		state[Depth.STATE_KEY] = depth
		scene.set("_run_state", state)
		var chip: Array = scene.call("_campfire_choice_chips", "linger", true)
		var healed: Dictionary = proof.run.leave_campfire(state, proof.run.CAMPFIRE_LINGER_HEAL)
		var gain := 6 if depth == 0 else 5
		proof.observe("hearth_linger", "depth%d" % depth, [
			chip[0]["text"], healed["player_hp"] - state["player_hp"], healed["mode"]],
			["+%d Health" % gain, gain, "room"])
	var spell: String = state["attuned_magic_cards"][0]
	var purged: Dictionary = proof.run.purge_magic_card(state, spell, "campfire")
	scene.set("_run_state", state)
	var chips: Array = scene.call("_campfire_choice_chips", "purge", true)
	proof.observe("hearth_purge", "free_remove", [chips[0]["text"], purged["attuned_magic_cards"].size(), proof.run.held_embers(purged)],
		["−1 SPELL", state["attuned_magic_cards"].size() - 1, proof.run.held_embers(state)])
	state = proof.run.set_held_embers(state, 80)
	scene.set("_run_state", state)
	var embrace: Array = scene.call("_campfire_choice_chips", "embrace", true)
	var settled: Dictionary = Store.set_embers(state["progression"], proof.run.held_embers(state))
	var withdrawn: Dictionary = Recap.embrace_state(state, settled)
	proof.observe("hearth_embrace", "wallet_quote", [
		embrace[0]["text"], withdrawn["run_result"]["outcome"], withdrawn["progression"]["embers"]],
		["80 EMBERS", "embrace", 80])
	var profile: Dictionary = state["progression"].duplicate(true)
	profile["embers"] = 80
	scene.set("_progression", profile)
	state["progression"] = profile
	scene.set("_run_state", state)
	var strength: Array = scene.call("_campfire_choice_chips", "strength", true)
	var cost: int = Store.next_level_cost(profile)
	var advanced: Dictionary = Store.purchase_level(profile)
	proof.observe("hearth_strength", "level_quote", [
		strength[0]["text"], strength[1]["text"], Store.can_level_up(profile),
		Skills.points_earned(advanced["level"]) - Skills.points_earned(profile["level"]), 80 - advanced["embers"]],
		["%d EMBERS" % cost, "+1 SKILL POINT", true, 1, cost])
	scene.free()


static func _specials(proof: SceneTree) -> void:
	var room := {"type": "special", "special_type": "warband", "special_starting_reward_embers": 7}
	proof.observe("warband", "reward_profile", [
		Special.uses_enhanced_rewards(room), Special.goal_met(room, {}), Special.reward_embers(room, {})], [true, true, 11])
	room["special_type"] = "umbral_snare"
	var snare := {"player": {"pos": proof.HERO, "hp": 9},
		"objective": {"special_type": "umbral_snare", "exits": [{"target_tile": proof.HERO}, {"target_tile": proof.EAST}, {"target_tile": proof.FAR, "sealed": true}]}}
	proof.observe("umbral_snare", "exit_bonus", [
		Special.uses_enhanced_rewards(room), Special.snare_reward_line(), Snare.escape_bonus(snare)],
		[false, "Normal combat reward, plus 6 Embers per open door.", 12])
	room["special_type"] = "ember_hoarder"
	proof.observe("ember_hoarder", "hoard", [Hoarder.hoard_embers(room, {}), Hoarder.reward_line(7)],
		[7, "The Hoarder's hoard: +7 Embers"])
	room["special_type"] = "last_light"
	var brazier_layout: Dictionary = {"guardian_braziers": [{"lit": true}, {"lit": true}, {"lit": true}]}
	var low := {"player_hp": 38, "player_max_hp": 40}
	room["special_goal_met"] = true
	var restored: int = proof.run._apply_last_light_dawn_heal(low, room, brazier_layout)
	proof.observe("last_light", "dawn_bonus", [Last.reward_line(), Last.dawn_heal(room, brazier_layout), restored],
		["+2 Health per brazier still lit at dawn", 6, 2])
