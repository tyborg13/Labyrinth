extends "capture.gd"
## Real-renderer witnesses at the upper legal origin measured headless.

const Playback = preload("caption_playback.gd")
const Fit = preload("fit.gd")
const TOP_TILE := Vector2i(2, 1)
const PHASE_EPSILON := 0.00001
const WITNESS_RECT_TOLERANCE := 1.0

var _recorded := false

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var fixture: String = _arg(args, "--fixture")
	var result: String = _arg(args, "--take-result")
	var trace: String = _arg(args, "--caption-trace")
	var pick_path: String = _arg(args, "--caption-pick")
	var pick: Dictionary = {} if pick_path.is_empty() else JSON.parse_string(FileAccess.get_file_as_string(pick_path))
	_dragon = "vyraketh"
	_dry = args.has("--dry-run")
	_take = "idle"
	if (fixture.is_empty() or result.is_empty() or _dry != (DisplayServer.get_name() == "headless")
			or (trace.is_empty() and pick.is_empty())):
		_fail("expected verified fixture, result, and caption trace or selection")
		return
	if _dry:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Progression.set_run_storage_path(fixture.path_join("current_run.save"))
	Progression.set_storage_path(fixture.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr24-top.save")
	Progression.set_storage_path("user://drr24-top-profile.json")
	if _base.get("dragon_inspection", {}).get("id") != _dragon or not await _mount(_base.duplicate(true)):
		_fail("could not mount the depth-4 caption fixture")
		return
	if not _dry:
		_scene.get("_combat_pacing").free()
		var pacing := FixedPacing.new()
		_scene.set("_combat_pacing", pacing)
		pacing.install(_scene)
	var initial: Dictionary = _base["combat_state"].duplicate(true)
	if args.has("--sweep"):
		var passed: bool = await _sweep(initial, trace, int(_arg(args, "--sweep-depth")))
		if not passed:
			_fail("caption sweep was incomplete")
			return
		quit()
		return
	var standing: Dictionary = Playback.state_at(initial, TOP_TILE)
	if standing.is_empty():
		_fail("no legal hero position for the upper fixture")
		return
	_install(standing)
	await _frame()
	var overlay: Control = _scene.get("_boss_health_overlay")
	if not overlay.is_visible_in_tree() or not _shot("top_rest", standing):
		_fail("upper rest needs the boss overlay")
		return
	var rows: Array[Dictionary]
	var intents: Array = Playback.PRIMARY.keys() if pick.is_empty() else [pick["intent_id"]]
	for intent_id: String in intents:
		var callback: Callable = Callable() if pick.is_empty() else _capture_witness.bind(pick)
		var row: Dictionary = await Playback.new().run(self, _scene, initial, TOP_TILE, int(_base["seed"]), intent_id, callback)
		if row.is_empty():
			_fail("no live primary caption frames for " + intent_id)
			return
		row.merge({"encounter": "vyraketh_depth4", "tile": [TOP_TILE.x, TOP_TILE.y]})
		rows.append(row)
	if not pick.is_empty() and not _recorded:
		_fail("selected caption frame did not replay")
		return
	if not trace.is_empty() and not _write(trace, rows):
		_fail("could not write the upper caption trace")
		return
	var receipt := {"fixture": _base["inspection_fixture"]["state_contract"]["run_state_sha256"],
		"ui_scale": 1.0, "size": [SIZE.x, SIZE.y], "reduced_motion": false, "captures": _captures}
	if not _write(result, receipt):
		_fail("could not write the upper capture receipt")
		return
	print("DRR24 TOP mode=%s origin=(%d,%d) pictures=%d intents=%d" %
		["headless" if _dry else "native", TOP_TILE.x, TOP_TILE.y, _captures.size(), rows.size()])
	quit()

func _sweep(initial: Dictionary, trace: String, only_depth: int) -> bool:
	var file := FileAccess.open(trace, FileAccess.WRITE)
	if file == null:
		return false
	var board: Control = _scene.get("board_view")
	var cases: Dictionary = {}
	var fit: Dictionary = Fit.run(board, _scene, initial, int(_base["seed"]), cases, only_depth)
	if fit.is_empty():
		file.close()
		return false
	for label: String in cases:
		var rows: Dictionary = cases[label]
		for sample: Dictionary in rows.values():
			for intent_id: String in Playback.PRIMARY:
				var tile: Vector2i = sample["tile"]
				var row: Dictionary = await Playback.new().run(
					self, _scene, sample["state"], tile, int(_base["seed"]), intent_id)
				if row.is_empty():
					print("DRR24 CAPTION TRACE incomplete encounter=%s tile=%s intent=%s variant=%s" %
						[label, tile, intent_id, sample["variant"]])
					file.close()
					return false
				row.merge({"encounter": label, "tile": [tile.x, tile.y], "variant": sample["variant"]})
				file.store_line(JSON.stringify(row, "", true, true))
		print("DRR24 CAPTION TRACE encounter=%s projections=%d intents=%d" %
			[label, rows.size(), Playback.PRIMARY.size()])
	file.close()
	return true

func _capture_witness(index: int, frame: Dictionary, state: Dictionary, pick: Dictionary) -> bool:
	if (_recorded or frame["facing"] != pick["facing"] or frame["mirrored"] != pick["mirrored"]
			or frame["text"] != pick["text"] or absf(float(frame["phase"]) - float(pick["phase"])) > PHASE_EPSILON):
		return false
	for key: String in ["draw", "caption"]:
		for axis: int in 4:
			if absf(float(frame[key][axis]) - float(pick[key][axis])) > WITNESS_RECT_TOLERANCE:
				return false
	_recorded = _shot("top_caption", state, float(frame["phase"]))
	if _recorded:
		_captures["top_caption"]["caption"] = frame["text"]
		print("DRR24 TOP WITNESS intent=%s clip=%s frame=%d phase=%.6f max_drawn_overlap=%d" %
			[pick["intent_id"], pick["clip"], index, frame["phase"], pick["overlap"]])
	return _recorded

func _write(path: String, data: Variant) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "", true, true))
	file.close()
	return true
