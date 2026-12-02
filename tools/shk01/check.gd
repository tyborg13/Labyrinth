extends SceneTree

const Combat = preload("res://scripts/combat_engine.gd")
const Fixtures = preload("res://tests/suites/en03_enemies_suite.gd")
const Mortar = preload("res://tests/suites/en04_enemies_suite.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const TileTooltip = preload("res://scripts/board_tile_tooltip.gd")
const LobView = preload("res://scripts/enemy_mechanics/lob_view.gd")
const RuleView = preload("res://scripts/battlefield_rule_view.gd")
const RuleRows = preload("res://scripts/battlefield_rules/intent_rows.gd")
const RunScene = preload("res://scripts/run_scene.gd")
const HERO_TILE := Vector2i(4, 4)
const THRALL_TILE := Vector2i(5, 4)
const CRAWLER_TILE := Vector2i(6, 4)
const CAPACITOR_TILE := Vector2i(2, 4)
const ENEMY_READY_TIME: int = 0
const HERO_READY_TIME: int = 10
const NO_TARGET := Vector2i(-1, -1)

var _engine := Combat.new()
var _failures: int = 0

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var scene: Node = RunScene.new()
	scene.set("_combat_engine", _engine)
	var state: Dictionary = Fixtures.state([Fixtures.enemy("arc_thrall", 1, THRALL_TILE, "arc_jab")], HERO_TILE)
	var hit: Dictionary = _engine.resolve_enemy_turn_with_steps(state, 0)["state"]
	_expect(int(hit["player"]["shock"]) > 0, "Arc Thrall applies Shock through Arc Jab")
	var hero: Dictionary = _engine._resolve_player_start_of_turn(hit)
	var heal: Dictionary = _play(scene, hero, "patch_up")
	var guard: Dictionary = _play(scene, heal["state"], "guarded_step", HERO_TILE + Vector2i.DOWN)
	_expect(heal["playable"] and heal["state"]["player"]["hp"] > hero["player"]["hp"] and guard["playable"] and guard["state"]["player"]["block"] > 0, "(a) Shocked hero plays Patch Up and gains Block from Guarded Step")
	var attack: Dictionary = _play(scene, hero, "quick_stab", THRALL_TILE)
	_expect(not attack["playable"] and attack["state"]["enemies"][0]["hp"] == hero["enemies"][0]["hp"], "(b) pure attack is unplayable")
	var mixed: Dictionary = _play(scene, hero, "chain_lock", THRALL_TILE)
	_expect(not mixed["playable"] and mixed["state"]["player"]["block"] == hero["player"]["block"] and mixed["preview"].get("target_tiles", []).is_empty(), "(c) Chain Lock is blocked as a whole card")
	var enemies: Array[Dictionary]
	enemies.append(Fixtures.enemy("storm_capacitor", 1, CAPACITOR_TILE, "charge"))
	enemies.append(Fixtures.enemy("crawler", 2, CRAWLER_TILE, ""))
	state = Fixtures.state(enemies, HERO_TILE)
	state["enemies"][0]["charge"] = 0
	state["enemies"][0]["shock"] = 1
	state["enemies"][1]["shock"] = 1
	var crawler: Dictionary = state["enemies"][1]
	for intent: Dictionary in preload("res://scripts/game_data.gd").enemy_def("crawler")["intents"]:
		if intent["actions"].any(func(action: Dictionary) -> bool: return action["type"] == "melee"):
			crawler["intent"] = intent.duplicate(true)
			break
	var charged: Dictionary = _engine.resolve_enemy_turn_with_steps(state, 0)["state"]
	var moved: Dictionary = _engine.resolve_enemy_turn_with_steps(charged, 1)["state"]
	_expect(charged["enemies"][0]["charge"] == 1 and moved["enemies"][1]["pos"] != CRAWLER_TILE and moved["player"]["hp"] == state["player"]["hp"], "(d) Capacitor Charges and Crawler moves without hitting")
	for entry: Dictionary in state["turn_queue"]:
		entry["time"] = ENEMY_READY_TIME
	state["turn_queue"].append(_engine._player_actor_entry(HERO_READY_TIME, 0))
	state["current_actor"] = {}
	var forecast: Dictionary = _engine.preview_revealed_enemy_actions_before_player_turn_with_steps(state, true)
	var steps: Array = forecast["steps"]
	_expect(steps.any(func(step: Dictionary) -> bool: return step.get("action_type") == "gain_charge") and forecast["state"]["enemies"][0]["charge"] == 1 and forecast["state"]["enemies"][1]["pos"] != CRAWLER_TILE and forecast["state"]["player"]["hp"] == state["player"]["hp"], "(e) Pass forecast shows Charge and no hit")
	var salts: Dictionary = _play(scene, hero, "smelling_salts", HERO_TILE + Vector2i.DOWN)
	_expect(salts["playable"] and not bool(salts["state"]["player_turn_restrictions"]["shocked"]), "(f) Smelling Salts removes Shock")
	_hero_cards(scene, hero)
	_dragons()
	_mortar()
	_thornwall()
	_cantor()
	_meteorfall()
	scene.free()
	print("SHK-01 WITNESS: %d failures" % _failures)
	quit(0 if _failures == 0 else 1)

func _hero_cards(scene: Node, hero: Dictionary) -> void:
	var caltrops: Dictionary = _play(scene, hero, "caltrops", THRALL_TILE)
	_expect(caltrops["playable"] and _engine.BoardSurfaceRules.has_surface(caltrops["state"], THRALL_TILE, "rubble"), "Caltrops plays and places Rubble while Shocked")
	for card_id: String in ["throwing_net", "frost_circuit", "thunderclap", "shattered_reflection", "ember_rain", "cinder_bloom", "molten_reach", "rime_shard", "glacier_pin", "volt_surge", "grave_mortar", "cinderweave_guard", "pitch_firebomb", "grave_dust_satchel", "flame_jet"]:
		var trial: Dictionary = hero.duplicate(true)
		trial["deck"]["hand"] = [card_id]
		var hand: Dictionary = scene.call("_card_playability_for_state", trial, 0)
		_expect(not bool(hand["printed_playable"]), "%s is greyed while Shocked" % card_id)
	var ally_tile: Vector2i = HERO_TILE + Vector2i.DOWN
	var state: Dictionary = Fixtures.state([Fixtures.enemy("burrow_grub", 1, ally_tile, "erupt"), Fixtures.enemy("crawler", 2, THRALL_TILE)], HERO_TILE)
	state["enemies"][0]["burrowed"] = true
	state["player_turn_restrictions"]["shocked"] = true
	state = _engine._create_illusion(state, ally_tile, 3)
	var action: Dictionary = _engine.card_play_actions("changing_winds", state)[0]
	var targets: Array[Vector2i] = _engine.valid_targets_for_player_action(state, action)
	var swapped: Dictionary = _engine.apply_player_action(state, action, ally_tile)
	_expect(targets.has(ally_tile) and swapped["player"]["pos"] == ally_tile and swapped["enemies"][0]["pos"] == ally_tile, "Changing Winds targets the Illusion over a burrowed Grub")
	_expect(not targets.has(THRALL_TILE) and _engine._apply_player_action(state, action, THRALL_TILE, false)["player"]["pos"] == HERO_TILE, "Changing Winds refuses an enemy target at aim and resolve")

func _dragons() -> void:
	var state: Dictionary = Fixtures.state([Fixtures.enemy("noctyrax", 1, CRAWLER_TILE, "night_coil")], HERO_TILE)
	state["guardian_braziers"] = [{"id": 1, "pos": HERO_TILE + Vector2i.DOWN, "lit": true}]
	state["enemies"][0]["intent"]["actions"][-1]["brazier_id"] = 1
	var unrestricted: Dictionary = _engine.resolve_enemy_turn_with_steps(state, 0, true, false)["state"]
	state["enemies"][0]["shock"] = 1
	var after: Dictionary = _engine.resolve_enemy_turn_with_steps(state, 0, true, false)["state"]
	_expect(not unrestricted["guardian_braziers"][0]["lit"] and after["guardian_braziers"][0]["lit"] and after["player"]["hp"] == state["player"]["hp"], "Night Coil skips its whole record and brazier snuff")
	state = Fixtures.state([Fixtures.enemy("noctyrax", 1, CRAWLER_TILE, "last_eclipse")], HERO_TILE)
	state["enemies"][0]["shock"] = 1
	var phase: Dictionary = _engine.resolve_enemy_turn_with_steps(state, 0, true, false)
	after = phase["state"]
	_expect(after["enemies"].size() == 2 and int(after.get("umbra", {}).get("boss_eclipse_activations", 0)) == 0 and not (phase["steps"] as Array).any(func(step: Dictionary) -> bool: return step.get("kind") == "aoe"), "Last Eclipse skips the attack and AoE step and resolves its separate summon")

func _mortar() -> void:
	var state: Dictionary = Mortar.fixture(_engine, "slag_mortar")
	state["enemies"][0]["intent"] = Mortar.intent("slag_mortar", "lob_slag")
	state = _engine.resolve_enemy_turn_with_steps(state, 0)["state"]
	for status: String in ["shock", "freeze", "petrify"]:
		var trial: Dictionary = state.duplicate(true)
		trial["enemies"][0][status] = 1
		var board: Control = Board.new()
		board.set("combat_state", trial)
		var marks: Dictionary = LobView.marks(board)
		var rows: Array = LobView.rows(board, trial["enemies"][0], trial["enemies"][0]["intent"])
		var tips: Dictionary = TileTooltip.mark_entries(board)
		board.free()
		var skipped: Dictionary = _engine.resolve_enemy_turn_with_steps(trial, 0)["state"]
		var resumed: Dictionary = _engine.resolve_enemy_turn_with_steps(skipped, 0)["state"]
		_expect(marks.is_empty() and rows.is_empty() and tips.is_empty() and skipped["enemies"][0].get("lob_tiles") == state["enemies"][0]["lob_tiles"] and resumed["player"]["hp"] < skipped["player"]["hp"], "Slag Lands waits through %s with no marks, damage rows or tooltip and lands next activation" % status)

func _thornwall() -> void:
	var state: Dictionary = Mortar.fixture(_engine)
	state["enemies"][0]["intent"] = Mortar.intent("briar_weaver", "thornwall")
	state = _engine.resolve_enemy_turn_with_steps(state, 0, true, false)["state"]
	var pending: Dictionary = state["enemies"][0].get("upheaval_pending", {})
	state["enemies"][0]["intent"] = {"id": "witness_wait", "name": "Wait", "time": 4, "actions": []}
	state["enemies"][0]["shock"] = 1
	var early: Dictionary = _engine.resolve_enemy_turn_with_steps(state, 0, true, false)
	_expect(not pending.is_empty() and early["state"]["enemies"][0].get("upheaval_pending") == pending and not _reason(early["steps"], "witness_wait"), "Thornwall retains an ineligible mark without a skip receipt")
	state["turn"] += 1
	var due: Dictionary = _engine.resolve_enemy_turn_with_steps(state, 0, true, false)
	_expect(due["state"]["enemies"][0].get("upheaval_pending") == pending and _reason(due["steps"], "witness_wait"), "Due Thornwall retains its marks and records Shock during a support-only intent")
	var landed: Dictionary = _engine.resolve_enemy_turn_with_steps(due["state"], 0, true, false)["state"]
	_expect(not landed["enemies"][0].has("upheaval_pending"), "Thornwall lands at the next unshocked activation")
	state = Mortar.fixture(_engine)
	state["enemies"][0]["intent"] = Mortar.intent("briar_weaver", "root_mend")
	state["enemies"][0]["shock"] = 1
	var mend: Dictionary = _engine.resolve_enemy_turn_with_steps(state, 0, true, false)
	_expect(_reason(mend["steps"], "lash_of_thorns"), "Briar Weaver Shock receipt names the resolved Lash of Thorns")

func _reason(steps: Array, intent_id: String) -> bool:
	return steps.any(func(step: Dictionary) -> bool: return step.get("no_action_reason") == "shocked" and step.get("intent_id") == intent_id)

func _cantor() -> void:
	var start := Vector2i(7, 5)
	var state: Dictionary = Fixtures.state([Fixtures.enemy("storm_cantor", 1, start, "peal")], HERO_TILE)
	_engine.BoardSurfaceRules.place(state, HERO_TILE, "electrified", {})
	_engine.BattlefieldRules.install(_engine, state, _engine.BattlefieldRules.instance_for("storm_cantor", 1))
	state["enemies"][0]["shock"] = 1
	var enemy: Dictionary = state["enemies"][0]
	var after: Dictionary = _engine.resolve_enemy_turn_with_steps(state, 0, true, false)["state"]
	_expect(after["enemies"][0]["pos"] != start and after["player"]["hp"] == state["player"]["hp"] and RuleView._due_tiles(state).is_empty() and RuleRows.tokens(state, enemy, enemy["intent"]).is_empty(), "Shocked Peal moves with no Lightning Storm hit, floor outline or damage row")
	enemy.erase("shock")
	enemy["freeze"] = 1
	_expect(RuleView._due_tiles(state).is_empty() and RuleRows.tokens(state, enemy, enemy["intent"]).is_empty(), "Frozen Peal hides its outline and damage row")

func _meteorfall() -> void:
	var state: Dictionary = Fixtures.state([Fixtures.enemy("crawler", 1, THRALL_TILE)], HERO_TILE)
	var action: Dictionary = _engine.card_play_actions("meteorfall", state)[0]
	state = _engine.apply_player_action(state, action, THRALL_TILE)
	var marks: Array = state.get("meteor_marks", [])
	state["player"]["shock"] = 1
	state["turn_queue"] = [_engine._player_actor_entry(1, 0)]
	state["current_actor"] = {}
	var forecast: Dictionary = _engine.preview_revealed_enemy_actions_before_player_turn_with_steps(state, true)["state"]
	var live: Dictionary = _engine.advance_to_next_player_turn_with_steps(state)["state"]
	_expect(not marks.is_empty() and TileTooltip.meteorfall_areas(state)["tiles"].is_empty() and live.get("meteor_marks") == marks and forecast.get("meteor_marks") == marks and forecast["enemies"][0]["hp"] == state["enemies"][0]["hp"], "Meteorfall waits through the Shocked turn start in live and Pass")
	live["turn_queue"] = [_engine._player_actor_entry(2, 0)]
	live["current_actor"] = {}
	var next: Dictionary = _engine.advance_to_next_player_turn_with_steps(live)["state"]
	_expect(not next.has("meteor_marks") and next["enemies"][0]["hp"] < live["enemies"][0]["hp"], "Meteorfall lands on the following unshocked turn start")

func _play(scene: Node, state: Dictionary, card: String, target: Vector2i = NO_TARGET) -> Dictionary:
	var trial: Dictionary = state.duplicate(true)
	trial["deck"]["hand"] = [card]
	trial["deck"].erase(_engine.HandInstances.UIDS)
	var prepared: Dictionary = _engine.prepare_player_card(trial, 0)
	var actions: Array = _engine.card_play_actions(card, prepared)
	var preview: Dictionary = scene.call("_card_preview_from_state", card, prepared, actions, 0)
	for action: Dictionary in actions:
		if _engine.player_action_can_resolve(prepared, action):
			prepared = _engine.apply_player_action(prepared, action, target if _engine.player_action_needs_target(action) else NO_TARGET)
	var playable: bool = bool(preview.get("playable", false))
	if playable: prepared = _engine.finish_player_card(prepared, 0)
	return {"state": prepared, "playable": playable, "preview": preview}

func _expect(condition: bool, detail: String) -> void:
	if not condition: _failures += 1
	print("%s %s" % ["PASS" if condition else "FAIL", detail])
