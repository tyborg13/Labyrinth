extends SceneTree

const Fixture = preload("focus_fixture.gd")
const Door = preload("res://tools/ptf10/event_checks.gd")
const View = preload("res://scripts/event_view.gd")
const Settings = preload("res://scripts/settings_store.gd")
const UI_SCALE: float = 1.0
const READY_LIMIT_SECONDS: float = 10.0
const ASH_CONFESSIONAL_PAIRS: String = "transform:dawnstep,shattered_reflection|transform:threaded_path,vacuum_line|transform:guiding_flare,stonefist"
const CASES: Array[Dictionary] = [
	{"event": "starving_pilgrim", "choice": "item", "row": 1, "release_focus": "lose_item:thunderstone", "release_hover": "gain:health", "branch": "lose_item:thunderstone|gain:health"},
	{"event": "weeping_statue", "choice": "gem", "row": 0, "release_focus": "omen:deepening_dark", "release_hover": "gain:ember", "branch": "gain:ember|omen:deepening_dark"},
	{"event": "shrine_last_door", "choice": "kneel", "row": 1, "release_focus": "", "release_hover": "", "branch": "cost:health|defiance:defiance"},
	{"event": "hungry_door", "choice": "blood", "row": 1, "release_focus": "gain:ember", "release_hover": "gain:ember", "branch": "cost:health|gain:ember"},
	{"event": "patient_surgeon", "choice": "stitches", "row": 1, "full_health": true, "release_focus": "gain:health", "release_hover": "gain:health", "branch": "cost:ember"},
	{"event": "ash_confessional", "choice": "all", "row": 0, "release_focus": ASH_CONFESSIONAL_PAIRS, "release_hover": "transform:dawnstep,shattered_reflection", "branch": ASH_CONFESSIONAL_PAIRS + "|cost:health"},
	{"event": "abandoned_forge", "choice": "weapon", "row": 0, "release_focus": "reforge:training_sword,windlass_repeater", "release_hover": "reforge:training_sword,windlass_repeater", "branch": "reforge:training_sword,windlass_repeater|cost:health"},
]

var _canvas: SubViewport
var _output_dir: String
var _headless_check: bool
var _revision: String
var _failures: int = 0

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_headless_check = args.has("--check-only")
	_revision = "release" if args.has("--baseline") else "branch"
	if not _headless_check and not _configure_output(args):
		quit(1)
		return
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = UI_SCALE
	settings["reduced_motion"] = false
	Settings.apply_settings(settings, root, false)
	_canvas = SubViewport.new()
	_canvas.size = Fixture.PROOF_SIZE
	_canvas.msaa_2d = Viewport.MSAA_4X
	_canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_canvas)
	for spec: Dictionary in CASES:
		var view := View.new()
		_canvas.add_child(view)
		await _capture_choice(view, spec)
		view.free()
	_canvas.free()
	print("PTF11 CAPTURE %s cases=%d failures=%d check_only=%s" % [_revision, CASES.size(), _failures, _headless_check])
	quit(1 if _failures else 0)

func _configure_output(args: PackedStringArray) -> bool:
	if DisplayServer.get_name() == "headless":
		return _expect(false, "Native capture requires a real renderer")
	if OS.get_environment("LABYRINTH_CEL_LOOK") != "all" or not FileAccess.file_exists("res://cel_look_variants/manifest.json"):
		return _expect(false, "Native capture requires cel look all and its built variants")
	var index: int = args.find("--capture")
	if index < 0 or index + 1 >= args.size():
		return _expect(false, "Supply --capture <output-directory>")
	_output_dir = args[index + 1]
	return _expect(DirAccess.make_dir_recursive_absolute(_output_dir) == OK, "Create " + _output_dir)

func _capture_choice(view: Control, spec: Dictionary) -> void:
	var event_id: String = spec["event"]
	var choice_id: String = spec["choice"]
	var key: String = event_id + "/" + choice_id
	var state: Dictionary = Door.door_state("pack") if event_id == Door.DOOR_ID else Fixture.stocked(event_id)
	if spec.get("full_health", false): state = Fixture.full_health(state)
	view.present(state, false)
	var deadline := create_timer(READY_LIMIT_SECONDS)
	while deadline.time_left > 0.0 and (view._busy or view.hover_preview.preparation_snapshot()["active"]):
		await process_frame
	if not _expect(deadline.time_left > 0.0, key + " settles its event and warm-up"):
		return
	if not _expect(Fixture.select(view, choice_id, true), key + " receives controller focus"):
		return
	var router: Node = root.get_node("InputRouter")
	_expect(router.using_controller(), key + " records controller input")
	_expect(view.fit_report().is_empty(), key + " fits at 1920x1080")
	var choice: Button = view.choices[view.focused_choice_index()]
	var basename: String = "%s_%s" % [event_id, choice_id]
	await _record(view, spec, "focus", basename)
	var row: RichTextLabel = choice.rows[spec["row"]]
	router.set_modality("pointer")
	await Fixture.move_pointer(view, Fixture.point(row, row.size * 0.5))
	_expect(not router.using_controller() and view._preview_input == view.PreviewInput.POINTER, key + " records pointer input")
	await _record(view, spec, "hover", basename)

func _record(view: Control, spec: Dictionary, input: String, basename: String) -> void:
	var actual: String = "|".join(Fixture.plates(view.hover_preview.current_line))
	var expected: String = spec["branch"] if _revision == "branch" else spec["release_" + input]
	if not _expect(actual == expected, "%s %s expected [%s], got [%s]" % [basename, input, expected, actual]):
		return
	print("PTF11 CAPTURE %s %s plates=[%s]" % [input, basename, actual])
	if _headless_check: return
	await create_timer(view.hover_preview.Separation.FADE_IN_SECONDS).timeout
	await RenderingServer.frame_post_draw
	var image: Image = _canvas.get_texture().get_image()
	if not _expect(image != null and image.get_size() == Fixture.PROOF_SIZE, basename + " uses an exact-size SubViewport"):
		return
	var path: String = _output_dir.path_join("%s_%s.png" % [basename, input])
	if _expect(image.save_png(path) == OK, "Write " + path): print(path)

func _expect(condition: bool, message: String) -> bool:
	if not condition:
		_failures += 1
		push_error(message)
	return condition
