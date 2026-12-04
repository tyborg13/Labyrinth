extends SceneTree

const Daily = preload("res://scripts/daily_descent.gd")
const Depths = preload("res://scripts/depth_rules.gd")
const Run = preload("res://scripts/run_engine.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Data = preload("res://scripts/game_data.gd")
const Omens = preload("res://scripts/omen_rules.gd")
const FIXTURE_DATE: String = "2026-12-05"
const ROOM_DEPTH: int = 6
const ROOM_COORD := Vector2i(6, 0)
const TRAVEL_DIR := Vector2i(1, 0)
const GUARDIAN_BOSS: String = "vyraketh"
const TEST_HP: int = 20
const TEST_DAMAGE: int = 5
const TEST_SIGHT_RADIUS: int = 3
const TEST_EMBERS: int = 40
const TEST_EVENT_HP: int = -4
const TEST_EVENT_MAX_HP: int = -2
const TEST_EVENT_EMBERS: int = -40
const TEST_SCAVENGER_CARD: String = "quick_stab"
const REGULAR := {"type": "crawler"}

var _engine := Run.new()
var _combat := Combat.new()
var _failure_count: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Daily.DATA_PATH))
	var recipe: Dictionary = Daily.recipe(FIXTURE_DATE)
	var control: Dictionary = _state(recipe, "")
	var count: int = 0
	for group: String in ["gifts", "pressures"]:
		for row: Dictionary in data[group]:
			var id: String = row["id"]
			var rule: Dictionary = row["modifier"]
			var twisted: Dictionary = _state(recipe, id)
			var values: Array = _witness(control, twisted, rule)
			var pass_check: bool = Depths.depth(twisted) == 0 and values.size() == 3
			if pass_check: pass_check = values[0] != values[1] and values[1] == values[2]
			if not pass_check: _failure_count += 1
			print("TWIST %s %s: %s -> %s %s" % [id, rule["type"], JSON.stringify(values[0]) if values.size() > 0 else "?",
				JSON.stringify(values[1]) if values.size() > 1 else "?", "PASS" if pass_check else "FAIL"])
			count += 1
	print("DAILY TWISTS: %s (%d/%d matched no-twist control and authored amount)" % [
		"PASS" if _failure_count == 0 else "FAIL", count - _failure_count, count])
	quit(0 if _failure_count == 0 else 1)

func _state(recipe: Dictionary, id: String) -> Dictionary:
	var fields: Dictionary = Daily.run_fields(recipe, false)
	var twists: Array[String]
	if not id.is_empty(): twists.append(id)
	fields[Daily.TWISTS_KEY] = twists
	return _engine.create_new_run(recipe["seed"], {}, true, 0, {}, recipe["deck"], true, fields)

func _battle(state: Dictionary, room_type: String = "combat") -> Dictionary:
	var room: Dictionary = {"depth": ROOM_DEPTH, "coord": ROOM_COORD, "type": room_type,
		"boss_id": GUARDIAN_BOSS, "element": "fire", "section_index": 1}
	var layout: Dictionary = _engine._combat_layout_for_room(room, TRAVEL_DIR, state)
	return _combat.create_combat(state["seed"], layout, _engine._player_snapshot(state))

func _rarity(state: Dictionary) -> Dictionary:
	var rarity_weights: Dictionary = {}
	for rarity: String in ["common", "rare", "epic", "legendary"]:
		rarity_weights[rarity] = Depths.rarity_weight(state, rarity, Data.rarity_offer_weight(rarity))
	return rarity_weights

func _sight(state: Dictionary) -> Array:
	var radii: Array = []
	for section: int in range(2):
		radii.append(Depths.sight_radius(state, "fringe", section, TEST_SIGHT_RADIUS))
	return radii

func _event_costs(state: Dictionary) -> Array:
	return [Depths.event_value(state, "hp", TEST_EVENT_HP),
		Depths.event_value(state, "max_hp", TEST_EVENT_MAX_HP),
		Depths.event_value(state, "embers", TEST_EVENT_EMBERS)]

func _witness(control: Dictionary, state: Dictionary, rule: Dictionary) -> Array:
	var amount: int = int(rule.get("amount", 0))
	match rule["type"]:
		"shop_price_percent":
			var base: int = _engine.merchant_buy_cost("scavenger", TEST_SCAVENGER_CARD, control)
			return [base, _engine.merchant_buy_cost("scavenger", TEST_SCAVENGER_CARD, state), Depths.cost_percent(base, amount)]
		"card_reward_rarity_weights":
			var expected: Dictionary = {}
			for rarity: String in rule["weights"]: expected[rarity] = int(rule["weights"][rarity])
			return [_rarity(control), _rarity(state), expected]
		"hearth_heal_delta":
			var base: int = _engine.campfire_linger_heal(control)
			return [base, _engine.campfire_linger_heal(state), base + amount]
		"max_hp_delta":
			return [control["player_max_hp"], state["player_max_hp"], int(control["player_max_hp"]) + amount]
		"umbra_sight_delta":
			var base: Array = _sight(control)
			var expected: Array = base.duplicate()
			for section: int in range(int(rule["from_section"]), expected.size()):
				expected[section] += amount
			return [base, _sight(state), expected]
		"enemy_initiative_delta":
			var base: int = _combat._enemy_base_initiative(_battle(control), REGULAR)
			return [base, _combat._enemy_base_initiative(_battle(state), REGULAR), base + amount]
		"dragon_ember_percent":
			return [Depths.dragon_embers(control, TEST_EMBERS), Depths.dragon_embers(_battle(state), TEST_EMBERS), roundi(TEST_EMBERS * amount / 100.0)]
		"map_guardian_weight":
			var base: int = Graph.generation_inputs(0)["guardian_weight"]
			var candidate: int = Graph.generation_inputs(0, Graph.LAYOUT_REVISION, state)["guardian_weight"]
			return [base, candidate, roundi(base * float(rule["multiplier"]))]
		"enemy_damage_bonus":
			return [Depths.damaging_action(_battle(control), REGULAR, {"damage": TEST_DAMAGE})["damage"],
				Depths.damaging_action(_battle(state), REGULAR, {"damage": TEST_DAMAGE})["damage"], TEST_DAMAGE + amount]
		"enemy_hp_percent":
			return [Depths.enemy_hp(control, REGULAR, TEST_HP), Depths.enemy_hp(_battle(state), REGULAR, TEST_HP), ceili(TEST_HP * amount / 100.0)]
		"start_omen":
			var ids: Array = Omens.active(state).map(func(omen: Dictionary) -> String: return omen["id"])
			return [Omens.active(control), ids, [rule["omen"]]]
		"fatigue_base_delta":
			var base: int = _battle(control)["deck"]["fatigue_base"]
			return [base, _battle(state)["deck"]["fatigue_base"], base + amount]
		"guardian_extra_helper":
			var base: int = _battle(control, "guardian")["enemies"].size() - 1
			return [base, _battle(state, "guardian")["enemies"].size() - 1, base + amount]
		"event_costs":
			return [_event_costs(control), _event_costs(state), [TEST_EVENT_HP - int(rule["hp_delta"]),
				TEST_EVENT_MAX_HP - int(rule["max_hp_delta"]), -Depths.cost_percent(-TEST_EVENT_EMBERS, int(rule["ember_cost_percent"]))]]
	return []
