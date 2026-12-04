extends SceneTree
## Preserve Variant types so recorded turns can be installed verbatim.

const Source = preload("res://tools/fel90/ladder_source.gd")
const Sweep = preload("res://tools/encounter_sweep.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Fixtures = preload("res://tools/hitch_census/fixtures.gd")
const Dragons = preload("res://scripts/dragon_boss_library.gd")
const Guardians = preload("res://scripts/guardian_library.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Objectives = preload("res://scripts/combat_objective_rules.gd")
const FIXTURE_SEED := 83
const FIXTURE_TURNS := 6
const FIXTURE_HEALTH := Fixtures.CombatStops.FIXTURE_HEALTH
const FIXTURE_DRAGON_DEPTH := 12

var _fight_script: GDScript
var _driver: RefCounted
var _writer: FileAccess
var _fight_index: int
var _states: int
var _fixture_counts: Dictionary
var _meta: Dictionary
var _failed: bool

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var target: String = Sweep.option(args, "--output", "")
	var seed_value: int = int(Sweep.option(args, "--seed", "0"))
	_fight_script = Source.make_fight()
	_writer = FileAccess.open(target, FileAccess.WRITE)
	if _fight_script == null or _writer == null:
		_fail("could not compile driver or open " + target)
	elif seed_value > 0:
		_ladder(seed_value, Sweep.option(args, "--scores", ""))
	else:
		_fixtures()
	if _writer != null: _writer.close()
	print("FEL90 COLLECT seed=%d fights=%d states=%d fixtures=%s" % [seed_value, _fight_index, _states, JSON.stringify(_fixture_counts)])
	quit(int(_failed))

func _ladder(seed_value: int, score_path: String) -> void:
	_driver = Source.make_run()
	var scores: Variant = JSON.parse_string(FileAccess.get_file_as_string(score_path))
	if _driver == null or not scores is Dictionary or scores.is_empty():
		_fail("invalid ladder driver or card scores")
		return
	_driver.set("observe_fight", _observe_ladder_fight)
	var result: Dictionary = _driver.call("whole_run", seed_value, "best", scores, true)
	if not bool(_driver.get("completed_section_two")) or int(result.get("health_resets", -1)) != _fight_index:
		_fail("ladder did not leave Section II with a Health reset for every fight")
	if (result.get("fights", []) as Array).size() != _fight_index:
		_fail("ladder observer and finished fight counts disagree")

func _observe_ladder_fight(initial: Dictionary, run: Dictionary) -> Dictionary:
	var room: Dictionary = Graph.room(run, run["current_room"])
	var kind: String = "normal"
	if initial.get("room_type") == "boss": kind = "dragon"
	elif initial.get("room_type") == "guardian": kind = "Guardian"
	elif room.get("type") == "special" or initial.get("objective", {}).get("type", Objectives.KILL_ALL) != Objectives.KILL_ALL: kind = "objective"
	_begin_fight(run, kind, "ladder")
	return _fight_script.call("fight", initial, _turn)

func _fixtures() -> void:
	var factory := Fixtures.new()
	for boss: String in Dragons.BOSS_ELEMENTS:
		var guardian: String = Guardians.DEFINITIONS[boss]["id"]
		_fixture(factory, "guardian", guardian, {
			"guardian_id": guardian, "guardian_case": "encounter",
		})
		var depth: int = Dragons.DEPTHS_PER_SEQUENCE * (Dragons.FINAL_BOSS_SEQUENCE_INDEX + 1) if boss == Dragons.SHADOW_BOSS_ID else FIXTURE_DRAGON_DEPTH
		_fixture(factory, "dragon", boss, {
			"dragon_id": boss, "dragon_depth": depth, "dragon_case": "encounter", "dragon_build": "balanced",
		})
	factory.free()

func _fixture(factory: SceneTree, scenario: String, boss: String, options: Dictionary) -> void:
	seed(FIXTURE_SEED)
	options.merge({"player_hp": FIXTURE_HEALTH, "player_max_hp": FIXTURE_HEALTH})
	var run: Dictionary = factory.call("make", scenario, FIXTURE_SEED, options)
	if run.is_empty() or run.get("combat_state", {}).is_empty():
		_fail("empty encounter fixture: " + boss)
		return
	var initial: Dictionary = run["combat_state"]
	if not (initial["enemies"] as Array).any(func(enemy: Dictionary) -> bool: return enemy["type"] == boss):
		_fail("fixture missing " + boss)
		return
	_begin_fight(run, "Guardian" if scenario == "guardian" else "dragon", boss)
	var before: int = _states
	_fight_script.call("fight", initial, _turn, FIXTURE_TURNS)
	_fixture_counts[boss] = _states - before
	if _states - before != FIXTURE_TURNS: _fail("fixture ended before six player turns: " + boss)

func _begin_fight(run: Dictionary, kind: String, sample: String) -> void:
	_fight_index += 1
	var initial: Dictionary = run["combat_state"]
	_meta = {"seed": run["seed"], "fight": _fight_index, "kind": kind, "sample": sample,
		"section": Graph.active_section(run) + 1, "room": initial["room_name"], "coord": initial["room_coord"],
		"depth": initial["room_depth"]}
	if not _writer.store_var({"run": run, "meta": _meta}): _fail("write fight")

func _turn(combat: Dictionary) -> void:
	if not Combat.new().is_player_turn(combat):
		_fail("bot is outside a player turn")
		return
	_states += 1
	if not _writer.store_var({"combat": combat}): _fail("write turn")

func _fail(message: String) -> void:
	_failed = true
	push_error("FEL90: " + message)
