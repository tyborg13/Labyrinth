extends SceneTree
## Extract the exact native Variant state for the ranked cases.

const Records = preload("res://tools/fel90/records.gd")
const Sweep = preload("res://tools/encounter_sweep.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var selection: Variant = JSON.parse_string(FileAccess.get_file_as_string(Sweep.option(args, "--selection", "")))
	var scratch: String = Sweep.option(args, "--scratch", "")
	var dest: String = Sweep.option(args, "--output", "")
	if not selection is Array or selection.size() != 12 or scratch.is_empty() or dest.is_empty():
		_fail("expected 12 ranked case records")
		return
	var inputs: Dictionary
	for row: Dictionary in selection:
		(inputs.get_or_add(row["input"], {}) as Dictionary)[row["id"]] = true
	var extracted: Dictionary
	for input: String in inputs:
		var reader := Records.new()
		if not reader.open(scratch.path_join(input)):
			_fail("missing input " + input)
			return
		while reader.next():
			if inputs[input].has(reader.id()):
				extracted[reader.id()] = {"run": reader.run, "turn": reader.turn}
		if not reader.error.is_empty():
			_fail(reader.error)
			return
	var bundle: Array[Dictionary]
	for row: Dictionary in selection:
		if not extracted.has(row["id"]):
			_fail("missing case " + row["id"])
			return
		var entry: Dictionary = extracted[row["id"]]
		entry["id"] = row["id"]
		bundle.append(entry)
	var file := FileAccess.open_compressed(dest, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null or not file.store_var(bundle):
		_fail("could not write " + dest)
		return
	file.close()
	print("FEL90 BUNDLE PASS cases=%d" % bundle.size())
	quit()

func _fail(message: String) -> void:
	push_error("FEL90 BUNDLE: " + message)
	quit(1)
