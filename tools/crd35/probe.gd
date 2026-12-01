extends SceneTree

const Fixture = preload("res://tools/crd35/fixture.gd")
const Run = preload("res://scripts/run_engine.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const Data = preload("res://scripts/game_data.gd")
const InitialGraph = preload("res://scripts/initial_run_graph.gd")
const Snapshots = preload("res://scripts/analytics_snapshots.gd")
const Guided = preload("res://scripts/guided_combat_scenario.gd")
const Paths = preload("res://scripts/path_utils.gd")

const EXPECTED_DECK: Array[String] = Array([
	"quick_stab", "whirlwind_slash", "bloody_lunge", "brace", "guarded_step",
	"patch_up", "shadow_step", "sidestep_slash", "hamstring_shot",
	"pale_spark", "dull_bolt", "waning_pulse", "buffet",
], TYPE_STRING, "", null)
const EXPECTED: Dictionary = {
	"shadow_step": [3, "Blink 3, then Draw 1."],
	"patch_up": [2, "Exhaust. Heal 3."],
	"bloody_lunge": [6, "Move 2, then Strike for 9. Empower for 1 Health: +4 damage."],
}
const HEAL_MISSING_HEALTH: Array[int] = Array([5, 2], TYPE_INT, "", null)
const DAMAGE_TARGET_HEALTH: int = 40

var _combat := Combat.new()
var _cases: int
var _failures: int

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var engine := Run.new()
	var seed: int = InitialGraph.resolve_seed(root, InitialGraph.sample_automatic_seed())
	var profile: Dictionary = Store.prepare_for_new_run(Store.default_data(), {})
	var run: Dictionary = engine.create_new_run(seed, profile)
	var deck: Array = run["deck_cards"]
	for id: String in EXPECTED:
		var card: Dictionary = Data.card_def_for_progression(id, run)
		var time: int = int(card["time"])
		var description: String = card["description"]
		_check(deck.has(id) and [time, description] == EXPECTED[id],
			"CRD35 CARD id=%s time=%d text=%s" % [id, time, JSON.stringify(description)])
	var snapshot: Dictionary = Snapshots.run_started(run, run["progression"])
	var hash: String = snapshot["starting_deck_hash"]
	var deck_matches: bool = deck == EXPECTED_DECK and snapshot["starting_deck"] == deck
	deck_matches = deck_matches and hash == JSON.stringify(EXPECTED_DECK).sha256_text()
	_check(deck_matches, "CRD35 DECK ids_unchanged=%s hash=%s" % [deck_matches, hash])

	var entered: Dictionary = Fixture.first_fight(engine)
	var battle: Dictionary = entered.get("combat_state", {})
	if not battle.is_empty() and not battle.has(Guided.STATE_KEY) and Fixture.deal_review_hand(battle):
		_shadow_step(battle)
		for missing: int in HEAL_MISSING_HEALTH:
			_patch_up(battle.duplicate(true), missing)
		var strike: Dictionary = _lunge_setup(battle)
		if not strike.is_empty():
			_bloody_lunge(strike, true)
			_bloody_lunge(strike, false)
		else:
			_check(false, "CRD35 Bloody Lunge needs a legal Move and Strike in the seeded combat")
	else:
		_check(false, "CRD35 seeded ordinary fight and starter hand must load")

	print("CRD35 %s cases=%d" % ["PASS" if _failures == 0 else "FAIL", _cases])
	quit(int(_failures > 0))

func _shadow_step(battle: Dictionary) -> void:
	var index: int = Fixture.CARDS.find("shadow_step")
	var prepared: Dictionary = _combat.prepare_player_card(battle, index)
	var actions: Array = _combat.card_play_actions("shadow_step", prepared)
	if actions.size() != 2 or actions[0]["type"] != "blink" or actions[1]["type"] != "draw":
		_check(false, "CRD35 Shadow Step must resolve Blink before Draw")
		return
	var origin: Vector2i = prepared["player"]["pos"]
	var targets: Array[Vector2i] = _combat.valid_targets_for_player_action(prepared, actions[0])
	var tile: Vector2i = Fixture.INVALID_TILE
	for candidate: Vector2i in targets:
		if Paths.manhattan(origin, candidate) == 3:
			tile = candidate
			break
	var draw: Array = prepared["deck"]["draw"]
	if tile == Fixture.INVALID_TILE or draw.is_empty():
		_check(false, "CRD35 Shadow Step needs a legal three-tile Blink and a nonempty draw pile")
		return
	var visible_open: bool = _combat.is_tile_visible_to_player(prepared, tile) and Paths.is_passable(prepared["grid"], tile)
	visible_open = visible_open and not _combat._player_blocking_tiles(prepared).has(tile)
	var all_in_range: bool = targets.all(func(target: Vector2i) -> bool: return Paths.manhattan(origin, target) <= 3)
	var landed: Dictionary = _combat.apply_player_action(prepared, actions[0], tile)
	var moved_first: bool = landed["player"]["pos"] == tile and landed["deck"]["draw"] == draw
	var resolved: Dictionary = _combat.apply_player_action(landed, actions[1])
	var drew: int = draw.size() - resolved["deck"]["draw"].size()
	var received_draw: bool = resolved["deck"]["hand"].back() == draw.back()
	var finished: Dictionary = _combat.finish_player_card(resolved, index)
	_check(visible_open and all_in_range and moved_first and drew == 1 and received_draw and finished["deck"]["discard"].has("shadow_step"),
		"CRD35 PLAY shadow_step blink_from=%s blink_to=%s distance=<=3 drew=%d" % [origin, tile, drew])

func _patch_up(battle: Dictionary, missing: int) -> void:
	var index: int = Fixture.CARDS.find("patch_up")
	var maximum: int = battle["player"]["max_hp"]
	var before: int = maximum - missing
	battle["player"]["hp"] = before
	var prepared: Dictionary = _combat.prepare_player_card(battle, index)
	var actions: Array = _combat.card_play_actions("patch_up", prepared)
	if actions.size() != 1 or actions[0]["type"] != "heal":
		_check(false, "CRD35 Patch Up must resolve exactly one Heal")
		return
	var resolved: Dictionary = _combat.apply_player_action(prepared, actions[0])
	var finished: Dictionary = _combat.finish_player_card(resolved, index)
	var after: int = finished["player"]["hp"]
	var deck: Dictionary = finished["deck"]
	var exhausted: bool = deck["burned"].count("patch_up") == 1
	for pile: String in ["draw", "discard", "hand"]:
		exhausted = exhausted and not deck[pile].has("patch_up")
	_check(after - before == mini(3, maximum - before) and exhausted,
		"CRD35 PLAY patch_up hp_before=%d hp_after=%d healed=%d exhausted=%s" % [before, after, after - before, exhausted])

func _lunge_setup(battle: Dictionary) -> Dictionary:
	var actions: Array = _combat.card_play_actions("bloody_lunge", battle)
	var positions: Array[Vector2i] = _combat.player_movement_targets(battle)
	var origin: Vector2i = battle["player"]["pos"]
	positions.push_front(origin)
	for position: Vector2i in positions:
		var staged: Dictionary = battle.duplicate(true) if position == origin else _combat.apply_player_movement(battle, position)
		for destination: Vector2i in _combat.valid_targets_for_player_action(staged, actions[0]):
			var moved: Dictionary = _combat.apply_player_action(staged, actions[0], destination)
			var targets: Array[Vector2i] = _combat.valid_targets_for_player_action(moved, actions[1])
			for enemy_index: int in range(moved["enemies"].size()):
				var enemy: Dictionary = moved["enemies"][enemy_index]
				if int(enemy["hp"]) <= 0 or not targets.has(enemy["pos"]): continue
				# Leave enough Health to measure the full hit on the actual encounter enemy.
				staged["enemies"][enemy_index]["hp"] = DAMAGE_TARGET_HEALTH
				staged["enemies"][enemy_index]["max_hp"] = DAMAGE_TARGET_HEALTH
				return {"state": staged, "move": destination, "target": enemy["pos"], "enemy": enemy_index}
	return {}

func _bloody_lunge(setup: Dictionary, empowered: bool) -> void:
	var battle: Dictionary = setup["state"]
	var index: int = Fixture.CARDS.find("bloody_lunge")
	var before: int = battle["player"]["hp"]
	var prepared: Dictionary = _combat.prepare_player_card(battle, index, "empower" if empowered else "play")
	var actions: Array = _combat.card_play_actions("bloody_lunge", prepared)
	var moved: Dictionary = _combat.apply_player_action(prepared, actions[0], setup["move"])
	var struck: Dictionary = _combat.apply_player_action(moved, actions[1], setup["target"])
	var finished: Dictionary = _combat.finish_player_card(struck, index)
	var paid: int = before - int(finished["player"]["hp"])
	var damage: int = DAMAGE_TARGET_HEALTH - int(finished["enemies"][setup["enemy"]]["hp"])
	_check(paid == int(empowered) and damage == (13 if empowered else 9)
		and moved["player"]["pos"] == setup["move"] and struck["player"]["hp"] == before,
		"CRD35 PLAY bloody_lunge empowered=%s health_paid=%d damage=%d" % [empowered, paid, damage])

func _check(condition: bool, message: String) -> void:
	_cases += 1
	if not condition: _failures += 1
	print("%s %s" % [message, "PASS" if condition else "FAIL"])
