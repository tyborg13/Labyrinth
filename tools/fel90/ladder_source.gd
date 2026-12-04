extends RefCounted
## Install observation points on private in-memory copies of the two ladder
## drivers. Changes to the upstream loop or hooks fail closed.

const RUN_PATH := "res://tools/run_curve.gd"
const FIGHT_PATH := "res://tools/run_curve_combat.gd"
const SECTION_LIMIT := 1 # Section II uses index 1.

static func make_run() -> RefCounted:
	var source: String = FileAccess.get_file_as_string(RUN_PATH).get_slice("func _initialize()", 0)
	source = _replace(source, "extends SceneTree", "extends RefCounted\nvar observe_fight: Callable\nvar completed_section_two: bool")
	source = _replace(source, "while not bool(state.get(\"game_over\", false))", "while not completed_section_two and not bool(state.get(\"game_over\", false))")
	source = _replace(source, 'if engine.is_dragon_reward(state): state = engine.continue_dragon_reward(state)',
		'if engine.is_dragon_reward(state):\n\t\t\t\t\tcompleted_section_two = Graph.active_section(state) == %d\n\t\t\t\t\tstate = engine.continue_dragon_reward(state)' % SECTION_LIMIT)
	source = _replace(source, "Battle.fight(before)", "observe_fight.call(before, state)")
	var script: GDScript = _compile(source)
	return script.new() if script != null else null

static func make_fight() -> GDScript:
	var source: String = FileAccess.get_file_as_string(FIGHT_PATH)
	source = _replace(source, "fight(initial: Dictionary)", "fight(initial: Dictionary, before_turn: Callable, limit: int = Bot.MAX_TURNS)")
	source = _replace(source, "if turns > Bot.MAX_TURNS:", "if turns > limit:")
	source = _replace(source, "\t\tvar decision: int = 0", "\t\tbefore_turn.call(state)\n\t\tvar decision: int = 0")
	return _compile(source)

static func _replace(source: String, needle: String, patch: String) -> String:
	if source.count(needle) == 1: return source.replace(needle, patch)
	push_error("FEL90: ladder observation anchor changed: " + needle)
	return ""

static func _compile(source: String) -> GDScript:
	if source.is_empty(): return null
	var script := GDScript.new()
	script.source_code = source
	return script if script.reload() == OK else null
