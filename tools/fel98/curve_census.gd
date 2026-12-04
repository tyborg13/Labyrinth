extends "res://tools/fel98/census.gd"
## Matched data fingerprints plus the production legacy painter's submissions.

const CurveDrawCapture = preload("res://tools/fel98/curve_draw_capture.gd")
const Board = preload("res://scripts/combat_board_view.gd")
var _curves := CurveDrawCapture.new()
var _curve_output: FileAccess
var _curve_draws: int
var _before_curve_removal: bool

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_before_curve_removal = args.has("--before-curve-removal")
	_curve_output = FileAccess.open(Sweep.option(args, "--curves", ""), FileAccess.WRITE)
	var script: GDScript = Board
	if _curve_output == null or not script.get_script_constant_map().has("FEL98_CURVE_INSTRUMENTED"):
		push_error("FEL98 curve census requires --curves and a scratch instrumented board")
		quit(1)
		return
	await super._run()
	_curve_output.close()
	print("FEL98 CURVE TAPE input=%s enemy_curve_draws=%d" %
		[Sweep.option(args, "--input", "").get_file(), _curve_draws])

func _record(context: String, reduced: bool) -> void:
	super._record(context, reduced)
	var board: Control = _host.board
	var commands: Dictionary = _curves.sample(board)
	var arc_core: Dictionary = board._threat_connectors.air._sources[board._threat_connectors.CORE]
	var without_arc: Array[String]
	for key: String in commands:
		var count: int = commands[key]
		_expect(count % 3 == 0, "legacy curve branch must submit exactly three polylines per draw")
		_curve_draws += count / 3
		var batch: Node2D = arc_core.get(key)
		if not is_instance_valid(batch) or batch.triangles.is_empty() or is_zero_approx(batch.modulate.a):
			without_arc.append(key)
	if not _before_curve_removal:
		_expect(commands.is_empty(), "legacy enemy curve submitted in " + context)
	_curve_output.store_line(JSON.stringify({"id": _id, "context": context,
		"reduced": reduced, "polylines": commands, "without_arc": without_arc}))
