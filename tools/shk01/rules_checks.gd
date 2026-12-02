extends RefCounted

const Combat = preload("res://scripts/combat_engine.gd")
const Fixtures = preload("res://tests/suites/en03_enemies_suite.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Badges = preload("res://scripts/intent_badges.gd")
const BossMarks = preload("res://scripts/boss_area_marks.gd")
const TileTooltip = preload("res://scripts/board_tile_tooltip.gd")
const Icefall = preload("res://scripts/enemy_mechanics/icefall_view.gd")
const RuleView = preload("res://scripts/battlefield_rule_view.gd")
const RuleRows = preload("res://scripts/battlefield_rules/intent_rows.gd")
const En04 = preload("res://tests/suites/en04_enemies_suite.gd")
const Stamps = preload("res://scripts/intent_threat_stamps.gd")
const HERO := Vector2i(4, 4)
const ADJACENT := Vector2i(5, 4)
const ILLUSION := Vector2i(4, 5)
const SOURCE := Vector2i(6, 4)
const CANTOR := Vector2i(7, 5)
const TOOLTIP_RECT := Rect2(0, 0, 32, 32)

class ActivationCounter extends Combat:
	var preparations: int = 0

	func _resolve_enemy_start_of_turn(state: Dictionary, index: int) -> Dictionary:
		preparations += 1
		return super._resolve_enemy_start_of_turn(state, index)

static func run(expect: Callable) -> void:
	var engine := Combat.new()
	_support_card_payloads(engine, expect)
	_support_intent_order(engine, expect)
	_delayed_attacks(engine, expect)
	_bound_rule(engine, expect)
	_held_boss_attack(engine, expect)
	_pending_wall_warning(engine, expect)
	_bound_rule_warnings(engine, expect)
	_skipped_attack_numbers(engine, expect)
	_reset_charge(engine, expect)
	_icefall_warning(expect)
	_landing_tooltip(engine, expect)
	_bound_beat_hud_memo(engine, expect)

static func _support_card_payloads(engine: Combat, expect: Callable) -> void:
	var state: Dictionary = Fixtures.state([Fixtures.enemy("crawler", 1, ADJACENT)], HERO)
	state["player_turn_restrictions"]["shocked"] = true
	state = engine._create_illusion(state, ILLUSION, 3)
	var swap: Dictionary = engine.card_play_actions("changing_winds", state)[0]
	expect.call(engine.valid_targets_for_player_action(state, swap) == engine._vector2i_values([ILLUSION]), "Changing Winds offers own Illusion and suppresses enemy Swap")
	expect.call(engine._apply_player_action(state, swap, ADJACENT, false) == state, "A prevalidated enemy Swap still skips while Shocked")
	expect.call(engine.apply_player_action(state, swap, ILLUSION)["player"]["pos"] == ILLUSION, "Illusion Swap remains playable")
	var shatter: Dictionary = engine.card_play_actions("shattered_reflection", state)[0]
	expect.call(not engine.player_action_can_resolve(state, shatter) and engine.blast_tiles_for_player_action(state, shatter, ILLUSION).is_empty(), "Shattered Reflection is blocked as a whole card")
	var conversion: Dictionary = engine.card_play_actions("frost_circuit", state)[0]
	expect.call(not engine.player_action_can_resolve(state, conversion), "Frost Circuit is blocked as a whole card")
	var statuses: Dictionary = {"type": "all_enemies", "selector": "visible", "expose": 3}
	var exposed: Dictionary = engine.apply_player_action(state, statuses)
	expect.call(int(exposed["enemies"][0].get("expose", 0)) == 3, "A status-only global action still resolves")
	var force: Dictionary = {"type": "push", "range": 1, "push": 1}
	expect.call(engine.forced_movement_tiles_for_player_action(state, force, ADJACENT).is_empty(), "The force preview rejects a Shocked Push")

static func _support_intent_order(engine: Combat, expect: Callable) -> void:
	var state: Dictionary = Fixtures.state([Fixtures.enemy("crawler", 1, SOURCE)], HERO)
	var enemy: Dictionary = state["enemies"][0]
	enemy["shock"] = 1
	enemy["hp"] -= 2
	enemy["intent"] = {"id": "test_support", "time": 4, "actions": [
		{"type": "move_toward", "range": 1},
		{"type": "melee", "range": 1, "damage": 6, "shock": 1},
		{"type": "block", "amount": 3},
		{"type": "heal_self", "amount": 2},
		{"type": "surface", "surface": "fire"},
		{"type": "summon_minions", "minion_type": "crawler", "count": 1},
	]}
	var threat: Dictionary = engine.enemy_threat_tiles(state, 0)
	expect.call(threat["attack"].is_empty() and threat["projected_attack"].is_empty() and not threat["summon"].is_empty(), "Threat planning removes reach and attack tiles while retaining summon tiles")
	var turn: Dictionary = engine.resolve_enemy_turn_with_steps(state, 0, true, false)
	var after: Dictionary = turn["state"]
	var unit: Dictionary = after["enemies"][0]
	expect.call(after["player"]["hp"] == state["player"]["hp"] and int(after["player"].get("shock", 0)) == 0, "Enemy hit and hit riders are skipped")
	expect.call(unit["pos"] != SOURCE and unit["block"] == 3 and unit["hp"] == unit["max_hp"] and engine.BoardSurfaceRules.element_at(after, unit["pos"]) == "fire" and after["enemies"].size() == 2, "Movement, Block, heal, surface and summon resolve in order")
	expect.call(turn["time_cost"] == 4, "The Shocked activation pays printed Time")
	var direct: Dictionary = engine._resolve_enemy_intent(state.duplicate(true), 0, enemy["intent"])
	expect.call(direct["player"]["hp"] == state["player"]["hp"] and direct["enemies"][0]["block"] == 3, "Standalone enemy intent skips the attack and keeps Block")
	expect.call(turn["steps"].any(func(step: Dictionary) -> bool: return step.get("no_action_reason", "") == "shocked"), "Mixed intent produces the Shocked reason")
	var scheduled: Dictionary = state.duplicate(true)
	scheduled["turn_queue"] = [engine._enemy_actor_entry(scheduled, enemy, 1, 0), engine._player_actor_entry(2, 1)]
	scheduled["current_actor"] = {}
	var forecast: Dictionary = engine.preview_revealed_enemy_actions_before_player_turn_with_steps(scheduled, true)
	var projected: Dictionary = forecast["state"]
	expect.call(projected["enemies"][0]["block"] == 3 and projected["enemies"][0]["hp"] == unit["max_hp"] and projected["enemies"][0]["pos"] == unit["pos"] and projected["enemies"].size() == 2 and engine.BoardSurfaceRules.element_at(projected, unit["pos"]) == "fire" and projected["player"]["hp"] == state["player"]["hp"], "Pass projects the complete surviving enemy activation")
	enemy["intent"]["actions"].remove_at(1)
	turn = engine.resolve_enemy_turn_with_steps(state, 0, true, false)
	expect.call(not turn["steps"].any(func(step: Dictionary) -> bool: return step.get("no_action_reason", "") == "shocked"), "Support-only intent produces no Shocked reason")

static func _delayed_attacks(engine: Combat, expect: Callable) -> void:
	var state: Dictionary = Fixtures.state([Fixtures.enemy("crawler", 1, ADJACENT)], HERO)
	var meteor: Dictionary = engine.card_play_actions("meteorfall", state)[0]
	var marked: Dictionary = engine.apply_player_action(state, meteor, ADJACENT)
	expect.call(marked.has(engine.SurfaceCardRules.METEOR_STATE_KEY), "The authored Meteorfall places marks before Shock")
	marked["player"]["shock"] = 1
	marked["turn_queue"] = [engine._player_actor_entry(1, 0)]
	marked["current_actor"] = {}
	var forecast: Dictionary = engine.preview_revealed_enemy_actions_before_player_turn_with_steps(marked, true)["state"]
	var live: Dictionary = engine.advance_to_next_player_turn_with_steps(marked)["state"]
	expect.call(live.has(engine.SurfaceCardRules.METEOR_STATE_KEY) and forecast.has(engine.SurfaceCardRules.METEOR_STATE_KEY) and live["enemies"][0]["hp"] == state["enemies"][0]["hp"] and forecast["enemies"][0]["hp"] == live["enemies"][0]["hp"], "An already marked Meteorfall loses the landing in live and Pass")
	expect.call(forecast["player_turn_restrictions"]["shocked"] and engine.player_action_can_resolve(forecast, {"type": "block", "amount": 3}) and not engine.player_action_can_resolve(forecast, meteor), "Pass prepares the next hero turn with attack-only Shock")
	var enemy: Dictionary = state["enemies"][0]
	enemy["shock"] = 1
	enemy["intent"] = {"id": "held_strikes", "actions": [
		{"type": "lightning_strikes", "damage": 5, "area_fixed_tiles": [HERO]},
		{"type": "surface", "surface": "fire", "area_fixed_tiles": [ADJACENT]},
	]}
	var row: Dictionary = {"plan": {}, "key": "enemy_1"}
	var release: Array[Dictionary]
	var floor: Array[Dictionary]
	Stamps.append_visible(engine, state, enemy, enemy["intent"], row, true, false, true, release, floor)
	expect.call(floor.size() == 1 and floor[0]["tiles"] == engine._vector2i_values([ADJACENT]), "A Shocked held stamp suppresses the lightning strike and keeps the surface stamp")

static func _bound_rule(engine: Combat, expect: Callable) -> void:
	var state: Dictionary = Fixtures.state([Fixtures.enemy("storm_cantor", 1, CANTOR, "peal")], HERO)
	engine.BoardSurfaceRules.place(state, HERO, "electrified", {})
	engine.BattlefieldRules.install(engine, state, engine.BattlefieldRules.instance_for("storm_cantor", 1))
	var enemy: Dictionary = state["enemies"][0]
	var ordinary: Dictionary = engine.resolve_enemy_turn_with_steps(state, 0)
	expect.call(ordinary["state"]["player"]["hp"] < state["player"]["hp"], "Unrestricted Peal triggers the authored Lightning Storm")
	enemy["shock"] = 1
	var after: Dictionary = engine.resolve_enemy_turn_with_steps(state, 0)
	var availability: Dictionary = engine.EnemyActivationRules.forecast(engine, state, 0)
	expect.call(not availability["available"] and after["state"]["player"]["hp"] == state["player"]["hp"] and after["state"]["enemies"][0]["pos"] != CANTOR, "Shocked Peal moves, suppresses the triggered Lightning Storm and removes its turn-order beat")

static func _held_boss_attack(engine: Combat, expect: Callable) -> void:
	var state: Dictionary = Fixtures.state([Fixtures.enemy("noctyrax", 1, SOURCE, "last_eclipse")], HERO)
	var enemy: Dictionary = state["enemies"][0]
	var intent: Dictionary = engine.BossAreaRules.freeze(engine, state, enemy, enemy["intent"])
	var marks: Array = intent["actions"][0].get("area_fixed_tiles", [])
	var orders: Dictionary = {"enemy_1": PackedStringArray(["1"])}
	var ordinary: Dictionary = Badges.build(engine, state, state, "", state, orders)["badges"][0]
	enemy["shock"] = 1
	var skipped: Dictionary = Badges.build(engine, state, state, "", state, orders)["badges"][0]
	expect.call(ordinary["number"] == "8" and skipped["number"] == "" and skipped["cancelled"] and ordinary["icon"] == skipped["icon"], "Shock hides Last Eclipse's held-strike compact number and keeps its crossed-out icon")
	var waiting: Dictionary = engine.resolve_enemy_turn_with_steps(state, 0)["state"]
	var actions: Array = waiting["enemies"][0]["intent"]["actions"]
	expect.call(not marks.is_empty() and actions.size() == 1 and actions[0].get("area_fixed_tiles") == marks and waiting["enemies"].size() == 2, "Held boss area waits with the same marks after its separate summon")
	var landed: Dictionary = engine.resolve_enemy_turn_with_steps(waiting, 0)["state"]
	expect.call(landed["enemies"].size() == waiting["enemies"].size() and landed["player"]["hp"] < waiting["player"]["hp"], "Held boss attack lands next activation without repeating its summon")

static func _pending_wall_warning(engine: Combat, expect: Callable) -> void:
	var state: Dictionary = En04.fixture(engine)
	var weaver: Dictionary = state["enemies"][0]
	weaver["intent"] = engine._surface_prepare_enemy_intent(state, weaver, En04.intent("briar_weaver", "thornwall"))
	state = engine.resolve_enemy_turn_with_steps(state, 0, true, false)["state"]
	weaver = state["enemies"][0]
	var marks: Array = weaver["upheaval_pending"]["marks"]
	weaver["intent"] = engine._surface_prepare_enemy_intent(state, weaver, En04.intent("briar_weaver", "thornwall"))
	var declared: Array = engine.BossAreaRules.shown(weaver["intent"]["actions"][0])
	var board: Control = Board.new()
	board.set("combat_state", state)
	expect.call(not marks.is_empty() and declared == marks, "Same-turn Thornwall declares the same tiles as the fresh pending wall")
	expect.call(_wall_warning(engine, board, state).is_empty(), "Repeated Thornwall shows no red, floor stamp, badge or tile tooltip before the stored rise is due")
	state["turn"] += 1
	var due: Dictionary = _wall_warning(engine, board, state)
	expect.call(due.get("red") == marks and due.get("floor") == marks and due.get("badges") == marks and due.get("tips") == marks, "Due Thornwall shows its stored red, floor stamp, badges and tile tooltips")
	for status: String in ["shock", "freeze", "petrify"]:
		weaver[status] = 1
		expect.call(_wall_warning(engine, board, state).is_empty(), "Due Thornwall warnings stay hidden through " + status)
		weaver.erase(status)
	board.free()

static func _wall_warning(engine: Combat, board: Control, state: Dictionary) -> Dictionary:
	var weaver: Dictionary = state["enemies"][0]
	var orders: Dictionary = {"enemy_1": PackedStringArray(["1"])}
	var presentation: Dictionary = Badges.build(engine, state, state, "", state, orders)
	var red: Array = presentation["threats"]
	var floor: Array = presentation.get(Badges.FLOOR_KEY, red)
	var badges: Array[Vector2i] = BossMarks.tiles(state, weaver)
	var tips: Dictionary = TileTooltip.mark_entries(board)
	if red.is_empty() and floor.is_empty() and badges.is_empty() and tips.is_empty(): return {}
	return {"red": [] if red.is_empty() else red[0]["tiles"], "floor": [] if floor.is_empty() else floor[0]["tiles"], "badges": badges, "tips": tips.keys()}

static func _bound_rule_warnings(engine: Combat, expect: Callable) -> void:
	var state: Dictionary = Fixtures.state([Fixtures.enemy("storm_cantor", 1, CANTOR, "peal")], HERO)
	engine.BoardSurfaceRules.place(state, HERO, "electrified", {})
	engine.BattlefieldRules.install(engine, state, engine.BattlefieldRules.instance_for("storm_cantor", 1))
	var enemy: Dictionary = state["enemies"][0]
	var peal: Dictionary = enemy["intent"]
	expect.call(RuleView._due_tiles(state).has(HERO) and not RuleRows.tokens(state, enemy, peal).is_empty(), "Peal's resolving move advertises Lightning Storm")
	enemy["intent"] = Fixtures.enemy("storm_cantor", 1, CANTOR, "lay_the_choir")["intent"]
	expect.call(RuleView._due_tiles(state).is_empty() and RuleRows.tokens(state, enemy, peal).is_empty(), "Lay the Choir has no Peal outline or expanded damage row")
	state = Fixtures.state([Fixtures.enemy("vyraketh", 1, SOURCE, "cinderfall")], HERO)
	engine.BoardSurfaceRules.place(state, ADJACENT, "fire", {})
	engine.BattlefieldRules.install(engine, state, engine.BattlefieldRules.instance_for("vyraketh", 1))
	enemy = state["enemies"][0]
	expect.call(not RuleView._due_tiles(state).is_empty() and not RuleRows.instance_for(state, enemy, enemy["intent"]).is_empty(), "Cinder Breath advertises its bound Wildfire")
	enemy["shock"] = 1
	expect.call(RuleView._due_tiles(state).is_empty() and RuleRows.instance_for(state, enemy, enemy["intent"]).is_empty(), "Skipped Cinder Breath cannot advertise Wildfire")
	var cases: Array[Dictionary] = [
		{"enemy": "storm_capacitor", "rule": "dynamo", "intent": "discharge", "surface": "electrified"},
		{"enemy": "zekarion", "rule": "zekarion", "intent": "tempest_breath", "surface": "electrified"},
		{"enemy": "iskaldra", "rule": "iskaldra", "intent": "rime_talon", "surface": "ice"},
	]
	for fixture: Dictionary in cases:
		state = Fixtures.state([Fixtures.enemy(fixture["enemy"], 1, SOURCE, fixture["intent"])], HERO)
		enemy = state["enemies"][0]
		engine.BoardSurfaceRules.place(state, HERO, fixture["surface"], {})
		engine.BattlefieldRules.install(engine, state, engine.BattlefieldRules.instance_for(fixture["rule"], 1))
		expect.call(RuleView._due_tiles(state).has(HERO) and not RuleRows.instance_for(state, enemy, enemy["intent"]).is_empty(), fixture["rule"] + " shows its due bound beat")
		# Zekarion is immune to Shock, but its Overload can be skipped by Freeze.
		var status: String = "freeze" if fixture["rule"] == "zekarion" else "shock"
		enemy[status] = 1
		expect.call(RuleView._due_tiles(state).is_empty() and RuleRows.instance_for(state, enemy, enemy["intent"]).is_empty(), fixture["rule"] + " hides its skipped bound beat")

static func _skipped_attack_numbers(engine: Combat, expect: Callable) -> void:
	var state: Dictionary = Fixtures.state([Fixtures.enemy("crawler", 1, ADJACENT, "skitter_strike")], HERO)
	var enemy: Dictionary = state["enemies"][0]
	var board: Control = Board.new()
	board.set("combat_state", state)
	var orders: Dictionary = {"enemy_1": PackedStringArray(["1"])}
	var ordinary: Dictionary = Badges.build(engine, state, state, "", state, orders)["badges"][0]
	var ordinary_rows: Array = board.call("_own_move_rows_for_unit", enemy, enemy["intent"])
	expect.call(ordinary["number"] == "5" and not ordinary["cancelled"] and ordinary_rows.size() == 2, "Unrestricted Skitter Strike preserves compact and expanded damage")
	for status: String in ["shock", "freeze", "petrify"]:
		enemy[status] = 1
		var skipped: Dictionary = Badges.build(engine, state, state, "", state, orders)["badges"][0]
		var rows: Array = board.call("_own_move_rows_for_unit", enemy, enemy["intent"])
		var remaining: int = 1 if status == "shock" else 0
		expect.call(skipped["number"].is_empty() and skipped["cancelled"] and skipped["icon"] == ordinary["icon"] and rows.size() == remaining, "Skipped Skitter Strike crosses out the same icon and hides damage through " + status)
		enemy.erase(status)
	board.free()

static func _reset_charge(engine: Combat, expect: Callable) -> void:
	var state: Dictionary = Fixtures.state([Fixtures.enemy("storm_capacitor", 1, ADJACENT, "discharge")], HERO)
	var capacitor: Dictionary = state["enemies"][0]
	capacitor["charge"] = 3
	var board: Control = Board.new()
	board.set("combat_state", state)
	expect.call(board.call("_own_move_rows_for_unit", capacitor, capacitor["intent"]).size() == 1, "Arc Lash shows its damage row while its discharge is allowed")
	var ordinary: Dictionary = engine.resolve_enemy_turn_with_steps(state, 0)["state"]
	expect.call(ordinary["player"]["hp"] < state["player"]["hp"] and ordinary["enemies"][0]["charge"] == 0, "Unrestricted Arc Lash hits and resets Charge")
	capacitor["shock"] = 1
	var shocked: Dictionary = engine.resolve_enemy_turn_with_steps(state, 0)["state"]
	expect.call(shocked["player"]["hp"] == state["player"]["hp"] and shocked["enemies"][0]["charge"] == 0, "Shocked Arc Lash skips its hit and resets Charge")
	var shocked_rows: Array = board.call("_own_move_rows_for_unit", capacitor, capacitor["intent"])
	expect.call(shocked_rows.is_empty(), "Arc Lash's separate Charge reset has no damage row")
	capacitor["freeze"] = 1
	var frozen: Dictionary = engine.resolve_enemy_turn_with_steps(state, 0)["state"]
	expect.call(frozen["enemies"][0]["charge"] == 3, "Frozen Arc Lash still skips the whole activation")
	board.free()

static func _icefall_warning(expect: Callable) -> void:
	var state: Dictionary = Fixtures.state([Fixtures.enemy("hoarfrost_seer", 1, SOURCE, "icefall_land"), Fixtures.enemy("crawler", 2, ADJACENT)], HERO)
	var board: Control = Board.new()
	board.set("combat_state", state)
	expect.call(Icefall.marks(board).is_empty(), "Icefall overlay has no warnings when no enemy has stored tiles")
	var seer: Dictionary = state["enemies"][0]
	seer["icefall_tiles"] = [HERO]
	expect.call(Icefall.marks(board).get(HERO) == seer, "Status-free Icefall retains its stored warning")
	seer["shock"] = 1
	expect.call(Icefall.marks(board).is_empty(), "Icefall rejects a marked source whose attack is skipped")
	board.free()

static func _landing_tooltip(engine: Combat, expect: Callable) -> void:
	var state: Dictionary = En04.fixture(engine, "slag_mortar")
	state["enemies"][0]["intent"] = En04.intent("slag_mortar", "lob_slag")
	state = engine.resolve_enemy_turn_with_steps(state, 0)["state"]
	var mortar: Dictionary = state["enemies"][0]
	var board: Control = Board.new()
	board.combat_state = state
	expect.call(mortar["intent"]["id"] == "slag_lands" and board.enemy_intent_tooltip("enemy_1") == "@pattern(cross) Deal 5 damage on the central tile and 3 damage on each adjacent tile, then leave Fire.", "Due Slag Lands keeps its exact intent tooltip and damage numbers")
	mortar["shock"] = 1
	expect.call(board.enemy_intent_tooltip("enemy_1") == "Shocked units can't attack on their next turn.", "Shocked Slag Lands shows only the Shock definition")
	mortar.erase("shock")
	mortar["freeze"] = 1
	expect.call(board.enemy_intent_tooltip("enemy_1") == "Frozen: skips its next turn.", "Frozen Slag Lands shows the Frozen skip line, no damage")
	mortar.erase("freeze")
	mortar["petrify"] = 1
	expect.call(board.enemy_intent_tooltip("enemy_1") == engine.ManeuverRules.petrified_tooltip(true), "Petrified Slag Lands shows only the existing turn-skip tooltip")
	board.free()

static func _bound_beat_hud_memo(engine: Combat, expect: Callable) -> void:
	var state: Dictionary = Fixtures.state([Fixtures.enemy("storm_capacitor", 1, SOURCE, "discharge")], HERO)
	var enemy: Dictionary = state["enemies"][0]
	engine.BoardSurfaceRules.place(state, HERO, "electrified", {})
	engine.BattlefieldRules.install(engine, state, engine.BattlefieldRules.instance_for("dynamo", 1))
	var previous_engine: RefCounted = RuleView._engine_instance
	var counter := ActivationCounter.new()
	RuleView._engine_instance = counter
	var board: Control = Board.new()
	board.combat_state = state
	board.set("_summon_forecast_engine", counter)
	var focus: RefCounted = board.get("_aim_focus")
	var badge: Dictionary = {"key": "enemy_1", "icon": "chain", "center": TOOLTIP_RECT.get_center(), "rect": TOOLTIP_RECT}
	var first: Array = focus._paint_inputs(board, "_draw_slice_intent_chip", [badge], enemy)
	var second: Array = focus._paint_inputs(board, "_draw_slice_intent_chip", [badge], enemy)
	expect.call(first == second and not (first[1][1] as Array).is_empty() and counter.preparations == 1, "Two unchanged Arc Lash HUD paint inputs prepare the source activation once")
	expect.call(RuleView._due_tiles(state).has(HERO) and counter.preparations == 1, "The battlefield outline reuses the HUD's bound beat forecast")
	enemy["shock"] = 1
	expect.call(RuleView._due_tiles(state).is_empty() and counter.preparations == 2, "A changed board invalidates the shared bound beat forecast")
	var after_change: Array = focus._paint_inputs(board, "_draw_slice_intent_chip", [badge], enemy)
	expect.call(after_change != first and counter.preparations == 2, "HUD paint reuses the outline's refreshed bound beat forecast")
	RuleView._engine_instance = previous_engine
	board.free()
