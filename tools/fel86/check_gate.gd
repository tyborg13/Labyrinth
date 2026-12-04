extends SceneTree

const Combat = preload("res://scripts/combat_engine.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Rules = preload("res://scripts/battlefield_rules/dispatcher.gd")
const HalfHealth = preload("res://scripts/battlefield_rules/half_health.gd")
const PassRed = preload("res://scripts/pass_forecast_red_tiles.gd")
const Discs = preload("res://scripts/pass_forecast_discs.gd")
const Threats = preload("res://scripts/threat_tiles.gd")
const SnareView = preload("res://scripts/snare_pressure_view.gd")
const Surfaces = preload("res://scripts/board_surface_rules.gd")
const SnareFixtures = preload("res://tests/suites/snare_pressure_suite.gd")
const Fixtures = preload("res://tests/suites/en02_enemies_suite.gd")

const EARLY_TURN := 1
const LATE_TURN := 100
const REVIEW_SOURCE_TURN := 20
const RAIL_LIMIT := 12
const WILDFIRE_SOURCE_TILE := Vector2i(1, 4)
const WILDFIRE_FUEL := Vector2i(3, 4)
const PUSH_LANDING := Vector2i(5, 4)
const PUSH_TURN := 10
const WILDFIRE_DUE_TURN := 18
const Rites = preload("res://scripts/rite_rules.gd")
const REVIEW_HAND_CARD := "daybreak"
const REVISION := 1
const FUEL_TILE := Vector2i(4, 4)
const WAR_BAND_SOURCES := {"stormcaller": "gale_herald", "slagmaster": "slag_mortar",
	"oracle": "hoarfrost_seer", "thornmother": "briar_weaver", "prior": "hollow_mimic", "dynamo": "storm_capacitor"}

var _engine := Combat.new()
var _board: Control
var _failures: int
var _cadence_cases: int
var _cadence_differences: Array[String]

func _initialize() -> void:
	_board = Board.new()
	for id: String in Rules.data()["instances"]:
		var authored: Dictionary = Rules.instance_for(id, 1)
		var source_type: String = id if authored["source"]["kind"] == "enemy" else "crawler"
		var state: Dictionary = _fixture(WAR_BAND_SOURCES.get(source_type, source_type), authored, id.trim_prefix("snare_") if id.begins_with("snare_") else "")
		if authored["cadence"]["anchor"] != "on_intent": _cadence_pair(id, state)
		if not authored.get("at_half_health", {}).has("cadence"): continue
		_half_health(state)
		_cadence_pair(id + "/half", state)
	_review_cases()
	_wildfire_contacts()
	_bound_sources()
	_no_damage_receipt()
	_snare_pressure()
	_board.free()
	print("FEL86 CADENCE: %d cases; differences=%s" % [_cadence_cases, _cadence_differences])
	print("FEL86 TIMING: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(int(_failures != 0))

func _fixture(type: String, authored: Dictionary, snare: String = "") -> Dictionary:
	var state: Dictionary = Fixtures.fixture(_engine, type) if snare.is_empty() else SnareFixtures.battle(snare)
	state["battlefield_rule"] = authored.duplicate(true)
	state["initiative_clock"] = 0
	state["current_actor"] = {"kind": "player", "time": 0, "seq": 0}
	state["turn_queue"] = [_enemy_turn(1, EARLY_TURN)]
	var rule: String = authored["rule"]
	var fuel: String = "ice" if rule == "frostbite" else ("electrified" if rule == "lightning_storm" else "fire")
	Surfaces.place(state, FUEL_TILE, fuel)
	Rules.prepare(_engine, state)
	return state

func _enemy_turn(id: int, time: int) -> Dictionary:
	return {"kind": "enemy", "enemy_id": id, "time": time, "seq": id}

func _half_health(state: Dictionary) -> void:
	var source: Dictionary = state["enemies"][0]
	source["hp"] = int(source["max_hp"]) / 2
	_expect(HalfHealth.check(state), "Fixture crosses the authored half-health threshold")

func _cadence_pair(id: String, initial: Dictionary) -> void:
	_cadence_cases += 1
	var results: Array[bool]
	for due: bool in [true, false]:
		var state: Dictionary = initial.duplicate(true)
		var instance: Dictionary = state["battlefield_rule"]
		var cadence: Dictionary = instance["cadence"]
		instance["counter"] = int(cadence["every"]) - 1
		if cadence["anchor"] == "after_player_turn" and not due:
			if int(cadence["every"]) == 1:
				state["current_actor"] = _enemy_turn(1, 0)
				state["turn_queue"] = [{"kind": "player", "time": EARLY_TURN, "seq": 1}]
			else:
				instance["counter"] = 0
		elif not due:
			state["turn_queue"] = [_enemy_turn(1, LATE_TURN)]
		var rail: bool = _rail_due(state)
		_expect(rail == due, "%s reproduces its old rail expectation" % id)
		var receipt: Array = _forecast(state)[PassRed.BATTLEFIELD_BEAT_FIRED]
		var actual: bool = not receipt.is_empty()
		results.append(actual)
		if actual != rail: _cadence_differences.append("%s rail=%s simulation=%s" % [id, rail, actual])
	print("FEL86 CADENCE %s rail=[true, false] receipt=%s" % [id, results])

func _rail_due(state: Dictionary) -> bool:
	for item: Dictionary in _engine.current_turn_order(state, RAIL_LIMIT):
		if item.get("active", false): continue
		if item["kind"] == "beat": return true
		if item["kind"] == "player": return false
	return false

func _forecast(state: Dictionary) -> Dictionary:
	var scheduled: Dictionary = PassRed.schedule(_engine, state)
	return _engine.preview_revealed_enemy_actions_before_player_turn_with_steps(scheduled, true)

func _half_iskaldra() -> Dictionary:
	var state: Dictionary = _fixture("iskaldra", Rules.instance_for("iskaldra", 1))
	_half_health(state)
	state["battlefield_rule"]["counter"] = 1
	Surfaces.place(state, state["player"]["pos"], "ice")
	return state

func _review_cases() -> void:
	var state: Dictionary = _half_iskaldra()
	state["turn_queue"][0]["time"] = REVIEW_SOURCE_TURN
	state["player_turn_time_spent"] = 7
	for id: int in range(2, 7):
		state["enemies"].append(Fixtures.enemy(id, Vector2i(id, 3)))
		state["turn_queue"].append(_enemy_turn(id, id - 1))
	_witness("1 rail cap", state, false, true, true)

	state = _half_iskaldra()
	Surfaces.place(state, state["enemies"][0]["pos"], "fire")
	state["enemies"][0]["hp"] = 1
	state["enemies"].append(Fixtures.enemy(2, Vector2i(2, 3)))
	state["turn_queue"].append(_enemy_turn(2, LATE_TURN))
	_witness("2 source dies", state, true, false, false)

	state = _half_iskaldra()
	state["battlefield_rule"]["counter"] = 0
	state["enemies"][0]["freeze"] = 1
	_witness("2 freeze reschedules source", state, false, true, true)

	state = _fixture("iskaldra", Rules.instance_for("iskaldra", 1))
	state["enemies"][0]["intent"] = Fixtures.intent("iskaldra", "rime_talon")
	Surfaces.place(state, state["player"]["pos"], "ice")
	state["turn_queue"][0]["time"] = LATE_TURN
	_witness("3 Rime Talon later", state, false, false, false)
	state["turn_queue"][0]["time"] = EARLY_TURN
	_witness("3 Rime Talon due", state, true, true, true)

	state = _fixture("vyraketh", Rules.instance_for("vyraketh", 1))
	_half_health(state)
	state["battlefield_rule"]["counter"] = 1
	state["turn_queue"][0]["time"] = LATE_TURN
	Surfaces.place(state, state["player"]["pos"], "fire",
		{"source_kind": PassRed.RULE_KEY, "actor_kind": "enemy", "actor_id": 1})
	_witness("4 earlier Wildfire burns", state, false, false, true)

	state = _half_iskaldra()
	state["turn_queue"][0]["time"] = REVIEW_SOURCE_TURN
	_check_hover(state)
	_witness("5 committed plain hover", state, false, false, false)
	var paid: Dictionary = state.duplicate(true)
	paid["player_turn_time_spent"] = 7
	paid["cards_played_this_turn"] = 1
	_witness("5 paid aim", paid, true, true, true)

	state = _half_iskaldra()
	var shown: Dictionary = _presentation(state, _forecast(state))
	var terminal: Dictionary = state.duplicate(true)
	terminal["player"]["hp"] = 0
	_terminal(terminal, shown, "defeat")
	terminal = state.duplicate(true)
	terminal["enemies"][0]["hp"] = 0
	_terminal(terminal, shown, "victory")
	_terminal({}, shown, "inactive")

func _wildfire_contacts() -> void:
	var state: Dictionary = _fixture("vyraketh", Rules.instance_for("vyraketh", 1))
	_half_health(state)
	state["battlefield_rule"]["counter"] = 1
	state["player"]["pos"] = FUEL_TILE
	state["enemies"][0]["pos"] = WILDFIRE_SOURCE_TILE
	state["enemies"][0]["intent"] = {"id": "wait", "actions": [{"type": "wait"}]}
	state["turn_queue"][0]["time"] = WILDFIRE_DUE_TURN
	Surfaces.remove(state, FUEL_TILE)
	Surfaces.place(state, WILDFIRE_FUEL, "fire")
	var immune: Dictionary = state.duplicate(true)
	Rites.start(immune, "salamander_heart", Fixtures.Data.card_def("salamander_heart"))
	for label: String in ["Salamander Heart", "without Salamander Heart"]:
		var source: Dictionary = immune if label == "Salamander Heart" else state
		var phase: Dictionary = _forecast(source)
		var expected: Dictionary = {} if label == "Salamander Heart" else {FUEL_TILE: true}
		var painted: Dictionary = _contact_case(label, source, phase, expected)
		_expect(painted.has(FUEL_TILE) == expected.has(FUEL_TILE) and painted.has(Vector2i(3, 3)),
			label + " changes only the hero tile of the Wildfire region")
		_expect((phase[PassRed.BATTLEFIELD_BEAT_FIRED][0]["tiles"] as Array).has(FUEL_TILE),
			label + " uses the same beat geometry covering the hero")

	state["enemies"][0]["pos"] = Vector2i(1, 1)
	state["turn_queue"][0]["time"] = LATE_TURN
	var pusher: Dictionary = Fixtures.enemy(2, WILDFIRE_FUEL)
	pusher["intent"] = {"id": "shove", "actions": [{"type": "push", "range": 1, "amount": 1, "damage": 0}]}
	state["enemies"].append(pusher)
	state["turn_queue"].append(_enemy_turn(2, PUSH_TURN))
	Surfaces.remove(state, WILDFIRE_FUEL)
	Surfaces.place(state, PUSH_LANDING, "fire", {"source_kind": PassRed.RULE_KEY, "actor_kind": "enemy", "actor_id": 1})
	var pushed: Dictionary = _forecast(state)
	var painted: Dictionary = _contact_case("pushed onto earlier Wildfire", state, pushed, {PUSH_LANDING: true})
	_expect(painted == {PUSH_LANDING: true} and pushed["state"]["player"]["pos"] == PUSH_LANDING
		and pushed[PassRed.BATTLEFIELD_BEAT_FIRED].is_empty(), "Only the actual landing contact paints without a due beat")

func _contact_case(label: String, state: Dictionary, phase: Dictionary, expected: Dictionary) -> Dictionary:
	var raw: Dictionary = _presentation(state, phase)
	var shown: Dictionary = _board._battlefield_rule_presentation_for(state, raw)
	Threats.include_decorations(shown, PassRed.FLOOR_KEY, [Threats.RULE_KEY])
	_board._compile_threat_coverage(state, shown)
	var painted: Dictionary = _board._floor_threat_coverage["rule_region"]
	var contacts: Dictionary = PassRed.rule_contacts(PassRed.hero_fields(_engine, state, phase)["hero_red_contacts"])
	_expect(contacts == expected, label + " has expected Pass contacts")
	var candidate_tiles: Dictionary = {state["player"]["pos"]: true, phase["state"]["player"]["pos"]: true}
	var actual: Dictionary = {}
	for tile: Vector2i in candidate_tiles:
		if painted.has(tile): actual[tile] = true
	_expect(actual == contacts, label + " paints exactly the hero's Pass contacts")
	print("FEL86 WILDFIRE %s Pass=%s hero_paint=%s region=%s" % [label, contacts.keys(), actual.keys(), painted.keys()])
	return painted

func _bound_sources() -> void:
	for id: String in ["dynamo", "storm_cantor", "vyraketh", "zekarion", "iskaldra"]:
		var instance: Dictionary = Rules.instance_for(id, 1)
		var type: String = WAR_BAND_SOURCES.get(id, id)
		var state: Dictionary = _fixture(type, instance)
		state["enemies"][0]["intent"] = Fixtures.intent(type, instance["cadence"]["intent"])
		state["turn_queue"][0]["time"] = LATE_TURN
		var phase: Dictionary = _forecast(state)
		var shown: Dictionary = _board._battlefield_rule_presentation_for(state, _presentation(state, phase))
		_board._compile_threat_coverage(state, shown)
		var absent: bool = phase[PassRed.BATTLEFIELD_BEAT_FIRED].is_empty() and _board._floor_threat_coverage["rule_region"].is_empty()
		_expect(absent, id + " has no late bound receipt or paint")
		print("FEL86 BOUND LATER %s clear=%s" % [id, absent])

func _no_damage_receipt() -> void:
	var state: Dictionary = _fixture("hoarfrost_seer", Rules.instance_for("oracle", 1))
	state["battlefield_rule"]["counter"] = 1
	var phase: Dictionary = _forecast(state)
	var beats: Array = phase[PassRed.BATTLEFIELD_BEAT_FIRED]
	var recorded: bool = not beats.is_empty() and beats[0]["tiles"].has(FUEL_TILE) and phase["red_beat_tiles"].is_empty()
	_expect(recorded, "A Frostbite beat with no hero contact still records its geometry")
	print("FEL86 BEAT WITHOUT HERO CONTACT geometry_recorded=%s" % recorded)

func _snare_pressure() -> void:
	var state: Dictionary = SnareFixtures.battle("ice")
	state["current_actor"] = {"kind": "player", "time": 0, "seq": 0}
	Surfaces.place(state, FUEL_TILE, "ice")
	var shown: Dictionary = SnareView.presentation_for(state, _presentation(state, _forecast(state)), true)
	shown = _board._battlefield_rule_presentation_for(state, shown)
	Threats.include_decorations(shown, PassRed.FLOOR_KEY, [Threats.RULE_KEY, SnareView.THREAT_KEY])
	_board._compile_threat_coverage(state, shown)
	var coverage: Dictionary = _board._floor_threat_coverage
	var unchanged: bool = coverage["owners"].get(FUEL_TILE, []).has(SnareView.THREAT_KEY) and coverage["layered_keys"].has(SnareView.THREAT_KEY)
	_expect(unchanged, "Ice Snare retains its independent rule pressure source")
	print("FEL86 ICE SNARE independent_pressure=%s" % unchanged)

func _check_hover(state: Dictionary) -> void:
	var scene: Node = Fixtures.SceneScript.new()
	scene._combat_state = state.duplicate(true)
	scene._combat_state["deck"]["hand"] = [REVIEW_HAND_CARD]
	scene._run_state = {"mode": "combat"}
	var before: Dictionary = scene._build_pass_preview_source_state_for_tile(Vector2i(-1, -1), false)
	scene._hovered_card_index = 0
	var rail_state: Dictionary = scene._turn_order_display_state({})
	var after: Dictionary = scene._build_pass_preview_source_state_for_tile(Vector2i(-1, -1), false)
	_expect(rail_state.get("turn_order_preview_time_delta") == 7 and _rail_due(rail_state), "Playable seven-Time hand hover moves the rail")
	_expect(before == after and not _rail_due(after), "Plain hand hover keeps the committed Pass source")
	print("FEL86 HOVER rail_delta=%s committed_pass_source=%s" % [rail_state.get("turn_order_preview_time_delta"), before == after])
	scene.free()

func _presentation(state: Dictionary, phase: Dictionary) -> Dictionary:
	var summary: Dictionary = PassRed.summary_fields(phase)
	summary.merge(PassRed.hero_fields(_engine, state, phase))
	var rest: Dictionary = {"hero_tile": state["player"]["pos"], "threats": [], "badges": []}
	var marks: Dictionary = Discs.record(summary, REVISION)
	var shown: Dictionary = {Threats.REST_KEY: Discs.apply(rest, marks, REVISION, true)}
	var floor: Variant = PassRed.floor_override(rest, rest, marks)
	if floor != null: shown[PassRed.FLOOR_KEY] = floor
	return shown

func _witness(label: String, state: Dictionary, old_rail: bool, expected_beat: bool, expected_contact: bool) -> void:
	var phase: Dictionary = _forecast(state)
	var shown: Dictionary = _board._battlefield_rule_presentation_for(state, _presentation(state, phase))
	Threats.include_decorations(shown, PassRed.FLOOR_KEY, [Threats.RULE_KEY])
	_board._compile_threat_coverage(state, shown)
	var tiles: Dictionary = _board._floor_threat_coverage["rule_region"]
	var hero: Vector2i = state["player"]["pos"]
	var contact: bool = PassRed.hero_fields(_engine, state, phase)["hero_red_contacts"].get(hero, {}).has(Threats.RULE_KEY)
	var beat: bool = not (phase[PassRed.BATTLEFIELD_BEAT_FIRED] as Array).is_empty()
	var rail: bool = _rail_due(state)
	_expect(rail == old_rail, label + " reproduces the review's rail")
	_expect(beat == expected_beat, label + " resolves the expected beat")
	_expect(contact == expected_contact and tiles.has(hero) == contact, label + " paints the forecast's hero contact")
	if label == "4 earlier Wildfire burns":
		_expect(tiles.size() == 1, label + " paints the earlier contact alone")
	print("FEL86 REVIEW %s rail=%s receipt=%s tiles=%d hero_paint=%s Pass_contact=%s" % [label, rail, beat, tiles.size(), tiles.has(hero), contact])

func _terminal(state: Dictionary, shown: Dictionary, label: String) -> void:
	var next: Dictionary = _board._battlefield_rule_presentation_for(state, shown)
	_board._compile_threat_coverage(state, next)
	var clear: bool = _board._floor_threat_coverage["rules"].is_empty()
	_expect(clear, "Terminal " + label + " clears rule coverage")
	print("FEL86 TERMINAL %s clear=%s" % [label, clear])

func _expect(ok: bool, description: String) -> void:
	if ok: return
	_failures += 1
	push_error(description)
