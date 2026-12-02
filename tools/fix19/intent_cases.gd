extends RefCounted

const Combat = preload("res://scripts/combat_engine.gd")
const Mortar = preload("res://tests/suites/en04_enemies_suite.gd")
const Fixture = preload("res://tests/suites/en03_enemies_suite.gd")
const ENEMY_TILE := Vector2i(6, 4)
const STATUS_DURATION := 1
const CASES := ["shock-waiting-details", "capacitor-shocked-details", "petrified-mover-details", "mortar-unshocked-details"]

static func build(label: String, apply_status: bool = true) -> Dictionary:
	if label == "capacitor-shocked-details":
		var capacitor: Dictionary = Fixture.state([Fixture.enemy("storm_capacitor", 1, ENEMY_TILE, "discharge")])
		var charge: Dictionary = Fixture.Data.enemy_def("storm_capacitor")["charge"]
		capacitor["enemies"][0]["charge"] = int(charge["max"]) - int(charge["lose_on_shock"])
		capacitor["enemies"][0]["shock"] = STATUS_DURATION
		return capacitor
	if label == "petrified-mover-details":
		var mover: Dictionary = Fixture.state([Fixture.enemy("crawler", 1, ENEMY_TILE, "skitter_strike")])
		if apply_status: petrify(mover)
		return mover
	var engine := Combat.new()
	var battle: Dictionary = Mortar.fixture(engine, "slag_mortar")
	battle["enemies"][0]["intent"] = Mortar.intent("slag_mortar", "lob_slag")
	battle = engine.resolve_enemy_turn_with_steps(battle, 0)["state"]
	if label == "shock-waiting-details": battle["enemies"][0]["shock"] = STATUS_DURATION
	return battle

static func petrify(battle: Dictionary) -> void:
	var engine := Combat.new()
	engine.ManeuverRules.apply_petrify(engine, battle, {}, ENEMY_TILE)
