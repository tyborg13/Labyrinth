extends SceneTree

const Sweep = preload("res://tools/encounter_sweep.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Host = preload("res://tools/fel90/scene.gd")
const ReadBoard = preload("res://tools/fel90/read_board.gd")
const Records = preload("res://tools/fel90/records.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var records := Records.new()
	var output_path: String = Sweep.option(args, "--output", "")
	var output := FileAccess.open(output_path, FileAccess.WRITE)
	if output == null or not records.open(Sweep.option(args, "--input", "")) or not records.next():
		_fail("missing input or output")
		return
	var host := Host.new()
	if not await host.mount(self, records.run):
		_fail("could not mount RunScene")
		return
	var reader := ReadBoard.new()
	var engine := Combat.new()
	var turns: int = 0
	var fights: int = 0
	while true:
		if not await host.install(records.run, records.turn, records.new_fight):
			_fail("state or viewport differs: " + records.id())
			await host.clear()
			return
		var row: Dictionary = reader.measure(host.board, engine, records.turn)
		row.merge(records.meta)
		row["id"] = records.id()
		row["turn"] = records.turn["turn"]
		row["input"] = Sweep.option(args, "--input", "").get_file()
		if not output.store_line(Records.as_json(row)):
			_fail("could not write " + output_path)
			await host.clear()
			return
		output.flush()
		turns += 1
		if records.new_fight: fights += 1
		if not records.next(): break
	output.close()
	await host.clear()
	if not records.error.is_empty():
		_fail(records.error)
		return
	print("FEL90 MEASURE PASS fights=%d states=%d view=1920x1080 ui_scale=1.0" % [fights, turns])
	quit()

func _fail(message: String) -> void:
	push_error("FEL90 MEASURE: " + message)
	quit(1)
