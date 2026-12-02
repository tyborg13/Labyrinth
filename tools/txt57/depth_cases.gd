extends RefCounted

const Rules = preload("res://scripts/depth_rules.gd")
const Data = preload("res://scripts/game_data.gd")
const DepthPicker = preload("res://scripts/new_descent_panel.gd")
const Store = preload("res://scripts/progression_store.gd")
const Generator = preload("res://scripts/room_generator.gd")
const Difficulty = preload("res://scripts/difficulty_tier_rules.gd")
const Grimoire = preload("res://scripts/grimoire_library.gd")
const GrimoirePanel = preload("res://scripts/grimoire_panel.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const PICKER_SIZE := Vector2i(1920, 1080)
const BASE_HP := 41
const BASE_DAMAGE := 5
const BASE_RADIUS := 4
const STANDARD := {"type": "crawler"}
const FOLLOWER := {"type": "crawler", "guardian_helper": true}
const SUMMON := {"type": "crawler", "summoned": true}
const DRAGON := {"type": "noctyrax"}


static func run(proof: SceneTree) -> void:
	var viewport := SubViewport.new()
	viewport.size = PICKER_SIZE
	proof.root.add_child(viewport)
	var panel := DepthPicker.new()
	viewport.add_child(panel)
	var profile: Dictionary = Store.default_data()
	profile[Store.UMBRA_DEPTH_UNLOCKED_KEY] = Rules.MAX_DEPTH
	panel.configure(profile, 0)
	var dialog: Control = panel.get_node("DepthDialog")
	var dense_width: float = 0.0
	for depth: int in range(Rules.MAX_DEPTH + 1):
		if depth > 0: panel.change_depth(1)
		var owner := "depth_%02d" % depth
		if depth == 11: dense_width = dialog.size.x
		proof.observe(owner, "picker_width", dialog.size.x, 860.0 if depth <= 10 else dense_width)
		proof.observe(owner, "picker_fit", picker_fit_errors(panel), [])
	print("TXT57 TWO-COLUMN PANEL WIDTH ", dense_width)
	_numbered_copy(proof, panel)
	var observations: Dictionary = _observe_modifiers(proof, profile)
	for row: Dictionary in Rules.levels(20):
		var level: int = row["depth"]
		var owner := "depth_%02d" % level
		var label: Label = panel.find_child("ModifierText%d" % level, true, false)
		proof.observe(owner, "picker", label.text, row["text"])
		proof.observe(owner, "modifier", observations[level][0], observations[level][1])
	viewport.free()
	_scope_edges(proof)
	_grimoire(proof)
	proof.observe("depth_score", "bonus", [Rules.score_percent(_depth(3)), Rules.score_bonus(_depth(3), 10)], [15, 2])


static func _depth(level: int) -> Dictionary:
	return {Rules.STATE_KEY: level}


static func _observe_modifiers(proof: SceneTree, profile: Dictionary) -> Dictionary:
	var run: Dictionary = proof.run.create_new_run(proof.SEED, profile, true, 10)
	var layout: Dictionary = proof.room()
	var snap: Dictionary = proof.snapshot()
	layout[Rules.STATE_KEY] = 18
	var combat: Dictionary = proof.combat.create_combat(proof.SEED, layout, snap)
	var damage := {"damage": BASE_DAMAGE}
	var plain_rare: Array = []
	var deep_rare: Array = []
	for rarity: String in Data.CARD_RARITY_TIERS:
		plain_rare.append(Data.rarity_offer_weight(rarity))
		deep_rare.append(Rules.rarity_weight(_depth(12), rarity, Data.rarity_offer_weight(rarity)))
	return {
		1: [[Rules.guardian_weight(_depth(0), 10), Rules.guardian_weight(_depth(1), 10)], [10, 16]],
		2: [[Rules.damaging_action(_depth(2), STANDARD, damage.duplicate())["damage"],
			Rules.damage_bonus(_depth(2), SUMMON), Rules.damaging_action(_depth(2), STANDARD, {"damage": 0})["damage"]], [6, 0, 0]],
		3: [[Rules.damage_bonus(_depth(2), FOLLOWER), Rules.damage_bonus(_depth(3), FOLLOWER)], [0, 2]],
		4: [[Rules.damage_bonus(_depth(3), DRAGON), Rules.damage_bonus(_depth(4), DRAGON)], [0, 2]],
		5: [[Rules.hearth_heal(_depth(4), 6), Rules.hearth_heal(_depth(5), 6)], [6, 5]],
		6: [[Rules.start_hp(_depth(5), BASE_HP), Rules.start_hp(_depth(6), BASE_HP)], [41, 35]],
		7: [[Rules.enemy_hp(_depth(7), STANDARD, BASE_HP), Rules.enemy_hp(_depth(7), SUMMON, BASE_HP)], [46, 41]],
		8: [[Rules.enemy_hp(_depth(7), FOLLOWER, BASE_HP), Rules.enemy_hp(_depth(8), FOLLOWER, BASE_HP)], [41, 46]],
		9: [[Rules.enemy_hp(_depth(8), DRAGON, BASE_HP), Rules.enemy_hp(_depth(9), DRAGON, BASE_HP)], [41, 45]],
		10: [[Rules.depth(run), run["omens"]], [10, [{"id": "hunted", "fights_left": 2}]]],
		11: [[Rules.sight_radius(_depth(11), "heart", 0, BASE_RADIUS), Rules.sight_radius(_depth(11), "heart", 1, BASE_RADIUS),
			Rules.sight_radius(_depth(11), "eclipse", 5, BASE_RADIUS), Rules.sight_radius(_depth(11), "clear", 5, BASE_RADIUS)], [4, 3, 4, 4]],
		12: [[plain_rare, deep_rare], [[10, 8, 6, 5], [12, 7, 4, 3]]],
		13: [[Rules.dragon_embers(_depth(13), 10), Rules.dragon_victory_embers(_depth(13), 10, 5)], [8, 3]],
		14: [[Rules.start_max_hp(_depth(13), BASE_HP), Rules.start_max_hp(_depth(14), BASE_HP)], [41, 39]],
		15: [[Rules.event_value(_depth(15), "hp", -5), Rules.event_value(_depth(15), "max_hp", -2),
			Rules.event_value(_depth(15), "embers", -25), Rules.event_value(_depth(15), "embers", 25)], [-6, -3, -35, 25]],
		16: [[Rules.shop_price(_depth(16), 25), proof.run.scavenger_purge_price(_depth(16))], [30, 50]],
		17: [[Rules.enemy_initiative(_depth(17), STANDARD, 6), Rules.enemy_initiative(_depth(17), STANDARD, 3),
			Rules.enemy_initiative(_depth(17), FOLLOWER, 6)], [5, 3, 6]],
		18: [combat["deck"]["fatigue_base"], proof.combat.FATIGUE_BASE_DAMAGE + 1],
		19: [_guardian_helper(proof), ["rime_whelp", 5, 5]],
		20: [[Rules.enemy_hp(_depth(20), DRAGON, BASE_HP), Rules.damage_bonus(_depth(20), DRAGON),
			Rules.enemy_hp(_depth(20), {"type": "iskaldra"}, BASE_HP)], [57, 4, 45]],
	}


static func _guardian_helper(proof: SceneTree) -> Array:
	var layout: Dictionary = proof.room([Vector2i(5, 4), Vector2i(6, 4), Vector2i(7, 4), Vector2i(7, 6), Vector2i(7, 7)])
	layout.merge({"type": "guardian", "depth": 15, "element": "ice", "guardian_id": "rimejaw",
		"objective": {"initial_enemy_count": 5}}, true)
	var generator := Generator.new()
	generator._add_depth_guardian_helpers(layout, _depth(19))
	var extra: String = layout["enemies"].back()["type"]
	Difficulty.finalize(layout)
	return [extra, layout["enemies"].size(), Difficulty.starter_count(layout)]


static func _numbered_copy(proof: SceneTree, panel: Control) -> void:
	var digits := RegEx.create_from_string("[0-9]+")
	for row: Dictionary in Rules.levels(20):
		var level: int = row["depth"]
		var m: Dictionary = row["modifier"]
		var expected: Array = []
		match str(m["type"]):
			"enemy_damage_bonus", "start_hp_percent", "fatigue_base_delta", "guardian_extra_helper":
				expected.append(int(m["amount"]))
			"hearth_heal_delta", "umbra_sight_delta", "max_hp_delta":
				expected.append(absi(int(m["amount"])))
			"enemy_hp_percent", "shop_price_percent":
				expected.append(int(m["amount"]) - 100)
			"dragon_ember_percent":
				expected.append(100 - int(m["amount"]))
			"event_costs":
				expected = [int(m["hp_delta"]), int(m["max_hp_delta"]), int(m["ember_cost_percent"]) - 100]
			"boss_enrage":
				expected = [int(m["hp_percent"]) - 100, int(m["damage_bonus"])]
		var label: Label = panel.find_child("ModifierText%d" % level, true, false)
		var shown: Array = []
		for number: RegExMatch in digits.search_all(label.text):
			shown.append(number.get_string().to_int())
		proof.observe("depth_%02d" % level, "copy_numbers", shown, expected)
		if m["type"] == "umbra_sight_delta":
			var section: String = ["I", "II", "III", "IV", "V", "VI"][int(m["from_section"])]
			proof.observe("depth_%02d" % level, "copy_section", label.text.contains("Section " + section + ","), true)


static func _scope_edges(proof: SceneTree) -> void:
	var totals: Array = []
	for depth: int in [0, 12]:
		var weights: Array = []
		for rarity: String in ["rare", "epic", "legendary"]:
			weights.append(Rules.rarity_weight(_depth(depth), rarity, Data.rarity_offer_weight(rarity)))
		totals.append(weights)
	proof.observe("depth_12", "enhanced_reward_floor", totals, [[8, 6, 5], [7, 4, 3]])
	_rarity_shares(proof, totals)
	_guardian_space(proof)
	var schedule: Array = []
	for depth: int in [0, 17]:
		var state: Dictionary = proof.fight()
		state[Rules.STATE_KEY] = depth
		state["room_depth"] = 13
		var enemy: Dictionary = state["enemies"][0]
		var base: int = proof.combat._enemy_base_initiative(state, enemy)
		var intent_cost: int = proof.combat._enemy_intent_time_cost({"time": 4})
		state["turn_queue"] = []
		proof.combat._schedule_enemy_after_turn(state, enemy, intent_cost)
		var active_delay: int = state["turn_queue"][0]["time"]
		state["turn_queue"] = []
		proof.combat._schedule_enemy_after_turn(state, enemy, 0)
		schedule.append([base, intent_cost, active_delay, state["turn_queue"][0]["time"]])
	proof.observe("depth_17", "turn_floor", schedule, [[4, 4, 8, 4], [3, 4, 7, 4]])
	var costs: Array = []
	for depth: int in [0, 18]:
		var layout: Dictionary = proof.room()
		layout[Rules.STATE_KEY] = depth
		var state: Dictionary = proof.combat.create_combat(proof.SEED, layout, proof.snapshot())
		var row: Array = []
		for _cycle: int in range(3):
			state["deck"]["hand"] = []
			state["deck"]["draw"] = []
			state["deck"]["discard"] = ["quick_stab"]
			var hp: int = state["player"]["hp"]
			state = proof.combat._draw_cards_in_place(state, 1)
			row.append(hp - int(state["player"]["hp"]))
		costs.append(row)
	proof.observe("depth_18", "fatigue_escalation", costs, [[2, 3, 4], [3, 4, 5]])
	var helper := {"type": "wick_shade", "guardian_helper": true, "summoned": true}
	proof.observe("depth_19", "summoned_guardian_bonus", [
		Rules.enemy_class(helper), Rules.enemy_hp(_depth(19), helper, BASE_HP), Rules.damage_bonus(_depth(19), helper)],
		["guardian", 46, 2])


static func _rarity_shares(proof: SceneTree, weights: Array) -> void:
	var shares: Array = []
	for floor_only: bool in [false, true]:
		var denominators := Vector2i.ZERO
		for index: int in range(weights.size()):
			for weight: int in weights[index]: denominators[index] += weight
			if not floor_only:
				var state: Dictionary = _depth(index * 12)
				denominators[index] += Rules.rarity_weight(state, "common", Data.rarity_offer_weight("common"))
		for index: int in [1, 2]:
			var before: int = weights[0][index]
			var after: int = weights[1][index]
			shares.append(["%d/%d" % [before, denominators.x], "%d/%d" % [after, denominators.y],
				after * denominators.x < before * denominators.y])
	proof.observe("depth_12", "epic_legendary_shares", shares,
		[["6/29", "4/26", true], ["5/29", "3/26", true], ["6/19", "4/14", true], ["5/19", "3/14", true]])


static func _guardian_space(proof: SceneTree) -> void:
	var generator := Generator.new()
	var counts: Array = []
	for tiles_available: bool in [true, false]:
		var layout: Dictionary = proof.room()
		layout.merge({"type": "guardian", "depth": 15, "element": "ice", "guardian_id": "rimejaw",
			"objective": {"initial_enemy_count": 2}}, true)
		if not tiles_available:
			for y: int in range(layout["grid"].size()):
				var row: Array = layout["grid"][y]
				for x: int in range(row.size()):
					if Vector2i(x, y) not in [proof.HERO, proof.EAST, proof.FAR]: row[x] = "wall"
		generator._add_depth_guardian_helpers(layout, _depth(19))
		Difficulty.finalize(layout)
		counts.append(layout["enemies"].size())
	proof.observe("depth_19", "follower_space", counts, [3, 2])


static func _grimoire(proof: SceneTree) -> void:
	var page: Dictionary = Grimoire.entry_def("basics:umbra_depth")
	var body: Array = page["body"]
	var icon: Texture2D = GrimoirePanel.entry_icon(page, Icons.icon_texture)
	proof.observe("grimoire_umbra_depth", "summons_and_icon",
		[body[2], body.size(), page["icon"], icon != null and icon == Icons.icon_texture("umbra"),
		Rules.enemy_hp(_depth(19), SUMMON, BASE_HP), Rules.damage_bonus(_depth(19), SUMMON)],
		["Summoned enemies other than a Guardian's followers gain no Depth bonuses.", 5, "umbra", true, BASE_HP, 0])


static func picker_fit_errors(panel: Control) -> Array[String]:
	var errors: Array[String]
	var dialog: Control = panel.get_node("DepthDialog")
	var modifiers: Control = dialog.get_node("DepthModifiers")
	var badge: Control = panel.find_child("DepthNewTag", true, false)
	var centre_x: float = panel.get_global_rect().get_center().x
	var back: Control = panel.find_child("DepthBack", true, false)
	var begin: Control = panel.find_child("DepthBegin", true, false)
	for control: Control in [dialog, modifiers, panel.find_child("DepthTitle", true, false), panel.find_child("DepthSubline", true, false)]:
		if not is_equal_approx(control.get_global_rect().get_center().x, centre_x):
			errors.append("%s lost its horizontal centre" % control.name)
	if not is_equal_approx(back.get_global_rect().merge(begin.get_global_rect()).get_center().x, centre_x):
		errors.append("Footer buttons lost their horizontal centre")
	if dialog.size.x > 1360.0: errors.append("Dialog width %.1f exceeds 1360" % dialog.size.x)
	var first_depth: int = 0 if panel.selected_depth == 0 else 1
	for depth: int in range(first_depth, panel.selected_depth + 1):
		var label_name: String = "DepthZeroRule" if depth == 0 else "ModifierText%d" % depth
		var row: Label = panel.find_child(label_name, true, false)
		var font: Font = row.get_theme_font("font")
		var ink: Vector2 = font.get_string_size(row.text, HORIZONTAL_ALIGNMENT_LEFT, -1, row.get_theme_font_size("font_size"))
		if row.get_line_count() != 1 or ink.x > row.size.x:
			errors.append("Depth %d requires %.2f px, has %.2f px" % [depth, ink.x, row.size.x])
		if panel.selected_depth > 10:
			var number: Label = panel.find_child("ModifierNumber%d" % depth, true, false)
			if not is_equal_approx(row.position.x - number.position.x, 44.0) or not is_equal_approx(row.position.y, float((depth - 1) % 10) * 30.0) or row.size.y > 30.0:
				errors.append("Depth %d lost its gutter or row pitch" % depth)
		if depth > 0 and depth == panel.selected_depth:
			var label_rect: Rect2 = row.get_global_rect()
			var badge_rect: Rect2 = badge.get_global_rect()
			if not is_equal_approx(label_rect.get_center().y, badge_rect.get_center().y) or not is_equal_approx(badge_rect.position.x - label_rect.end.x, 10.0):
				errors.append("Depth %d badge lost its row or inset" % depth)
	if panel.selected_depth > 10:
		var first: Label = panel.find_child("ModifierText1", true, false)
		var second_number: Label = panel.find_child("ModifierNumber11", true, false)
		if not is_equal_approx(second_number.position.x - first.position.x - first.size.x, 40.0):
			errors.append("Dense columns lost their 40 px gap")
	return errors
