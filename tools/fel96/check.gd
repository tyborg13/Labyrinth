extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Depth = preload("res://scripts/depth_rules.gd")
const Events = preload("res://scripts/event_rules.gd")
const Fixture = preload("res://tests/helpers/event_preview_checks.gd")
const Run = preload("res://scripts/run_engine.gd")
const MAX_HEALTH: int = 24
const INJURED_HEALTH: int = 6
const HELD_EMBERS: int = 35
const SURGEON_COST: int = 35
const OMEN_FIGHTS: int = 3
const FULL_REASON: String = "Your Health is full."
const CASES: Array = [
	["whispering_well", "drink", "heal", 8, "dread"],
	["weeping_statue", "pray", "heal_percent", 6, ""],
	["moth_library", "burn", "heal", 6, ""],
	["hoarfrost_spring", "bathe", "heal", 10, "leaden_limbs"],
	["drowned_chapel", "wash", "heal_percent", 7, "deepening_dark"],
	["patient_surgeon", "stitches", "heal_percent", 12, ""],
	["last_hearth", "warm", "heal_percent", 12, "deepening_dark"],
]

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var engine := Run.new()
	var state: Dictionary = engine.set_held_embers(Fixture.fixture(engine), HELD_EMBERS)
	state[Depth.STATE_KEY] = 0
	state["player_max_hp"] = MAX_HEALTH
	_check_catalog()
	for entry: Array in CASES:
		var event_id: String = entry[0]
		var choice_id: String = entry[1]
		var key: String = event_id + "/" + choice_id
		var cost: int = SURGEON_COST if event_id == "patient_surgeon" else 0
		Fixture.set_event(state, event_id)
		state["player_hp"] = MAX_HEALTH
		_expect(not Events.choice_available(state, event_id, choice_id), key + " is unavailable at full Health")
		_expect(Events.choice_block_reason(state, event_id, choice_id) == FULL_REASON, key + " shows the exact block reason")
		_expect(engine.resolve_map_event(state, choice_id) == state, key + " cannot commit, pay, or grant an omen at full Health")
		_expect(not Events.first_available_choice_id(state).is_empty(), key + " has an available alternative")
		for health: int in [MAX_HEALTH - 1, INJURED_HEALTH]:
			state["player_hp"] = health
			var expected_heal: int = mini(MAX_HEALTH - health, int(entry[3]))
			_check_commit(engine, state, event_id, choice_id, entry[2], expected_heal, cost, entry[4])

	state["player_hp"] = MAX_HEALTH
	Fixture.set_event(state, "ash_confessional")
	_expect(Events.choice_available(state, "ash_confessional", "some"), "The Ash Confessional still offers its spell transform at full Health")
	Fixture.set_event(state, "twin_doors")
	_expect(Events.choice_available(state, "twin_doors", "warm"), "The Twin Doors still offers its equipment at full Health")
	Fixture.set_event(state, "patient_surgeon")
	state = engine.set_held_embers(state, SURGEON_COST - 1)
	_expect(Events.choice_block_reason(state, "patient_surgeon", "stitches") == FULL_REASON, "Full Health wins when both Surgeon requirements fail")
	state["player_hp"] = MAX_HEALTH - 1
	_expect(Events.choice_block_reason(state, "patient_surgeon", "stitches") == "Requires 35 Embers.", "Missing Health still leaves the Surgeon payment requirement")
	print("FEL96 event choices: %d checks, %d failures" % [_checks, _failures])
	quit(int(_failures > 0))


func _check_catalog() -> void:
	var expected: Array[String]
	for entry: Array in CASES: expected.append("%s/%s" % [entry[0], entry[1]])
	var actual: Array[String]
	for event_id: String in Data.events():
		for choice: Dictionary in Data.event_def(event_id)["choices"]:
			var requirements: Array = choice.get("requires", [])
			for requirement: Dictionary in requirements:
				if requirement.get("type") != "health_missing": continue
				var key: String = "%s/%s" % [event_id, choice["id"]]
				actual.append(key)
				_expect(requirements[0] == requirement and requirement == {"type": "health_missing"}, key + " lists an amount-free Health requirement first")
	expected.sort()
	actual.sort()
	_expect(actual == expected, "Exactly the seven authored choices require missing Health")


func _check_commit(engine: RefCounted, state: Dictionary, event_id: String, choice_id: String, heal_type: String, heal: int, cost: int, omen: String) -> void:
	var detail: String = "%s/%s at %d Health" % [event_id, choice_id, state["player_hp"]]
	_expect(Events.choice_available(state, event_id, choice_id), detail + " is available")
	var expected_outcomes: Array[Dictionary]
	var expected_omens: Array[Dictionary]
	if cost > 0: expected_outcomes.append({"type": "embers", "amount": -cost})
	expected_outcomes.append({"type": heal_type, "amount": heal})
	if not omen.is_empty():
		expected_outcomes.append({"type": "omen", "id": omen, "fights": OMEN_FIGHTS})
		expected_omens.append({"id": omen, "fights_left": OMEN_FIGHTS})
	var result: Dictionary = engine.resolve_map_event(state, choice_id)
	var page: Dictionary = result["event_state"]
	_expect(page["page"] == "result" and page["choice_id"] == choice_id and page["result_text"] == Events.choice_def(event_id, choice_id)["result"], detail + " commits the authored result")
	_expect(page["outcomes"] == expected_outcomes and Events.preview_choice(state, choice_id) == expected_outcomes, detail + " keeps the release outcome and matching preview")
	_expect(result["player_hp"] == state["player_hp"] + heal and result["player_max_hp"] == MAX_HEALTH, detail + " keeps the release heal")
	_expect(engine.held_embers(result) == HELD_EMBERS - cost and result.get("omens", []) == expected_omens, detail + " keeps the release payment and active omens")


func _expect(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FEL96 FAIL: " + message)
