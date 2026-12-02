extends "res://tools/inspection_fixture.gd"
## Drive production scenes in the same exact-size viewport in either mode.

const Front = preload("res://tools/pol79/front.gd")
const Combat = preload("res://tools/pol79/combat.gd")
const Rooms = preload("res://tools/pol79/rooms.gd")
const Audit = preload("res://tools/pol79/frame_audit.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const CelLook = preload("res://scripts/cel_look.gd")
const STAGE := Vector2i(1920, 1080)
const SEED := 919042
const POINTER_REST := Vector2(32, 110)
const WAIT_SECONDS := 25.0
const SETTLE_SECONDS := 0.36
const WINDOW_MARGIN := Vector2i(64, 96)

var viewport: SubViewport
var preview: TextureRect
var scene: Control
var profile: Dictionary
var audit = Audit.new()
var output: String
var dry: bool
var state_id: String
var rows: Array[Dictionary]

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	run_tour.call_deferred()

func run_tour() -> void:
	var args := OS.get_cmdline_user_args()
	var out_index: int = args.find("--out")
	output = args[out_index + 1] if out_index >= 0 and out_index + 1 < args.size() else ""
	dry = args.has("--dry-run")
	if not output.is_absolute_path() or dry != (DisplayServer.get_name() == "headless") or CelLook.mode != "all" or CelLook._files.is_empty() or ParallelRuntime.current_namespace().is_empty():
		_fail("Expected a runner, absolute output, installed Cel Look variants in all mode and a matching renderer.")
		return
	root.set_meta("labyrinth_performance_probe_seed", SEED)
	ProgressionStore.set_storage_path(output.path_join("progression.json"))
	ProgressionStore.set_run_storage_path(output.path_join("run.save"))
	Settings.set_storage_path(output.path_join("settings.json"))
	preload("res://scripts/analytics_store.gd").set_storage_dir(output.path_join("analytics"))
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = 1.0
	Settings.save_settings(settings)
	Settings.apply_settings(settings, root, false)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = STAGE
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_factor = 1.0
	if dry:
		root.size = STAGE
		# Same frame-driven scene flow. No texture readback in the dummy renderer.
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	else:
		var usable: Vector2i = DisplayServer.screen_get_usable_rect().size - WINDOW_MARGIN
		var fit: float = minf(1.0, minf(float(usable.x) / STAGE.x, float(usable.y) / STAGE.y))
		root.size = Vector2i(Vector2(STAGE) * fit)
	profile = Tutorial.dismiss_tutorial(ProgressionStore.default_data())
	for prompt: String in Tutorial.prompt_ids():
		profile = Tutorial.resolve_progression(profile, prompt)
	write_progress()
	await Front.run(self)
	if not _failed: await Combat.run(self)
	if not _failed: await Rooms.run(self)
	print("POL79 END")
	await close_scene()
	write_progress()
	quit(1 if _failed else 0)

func begin(id: String, title: String, route: String) -> void:
	state_id = id
	rows.append({"state_id": id, "title": title, "reach_path": route, "status": "pending", "path": null, "checks": {}})
	print("POL79 BEGIN " + id)
	write_progress()

func frame(condition: bool) -> bool:
	if not require_state(condition, "Production state assertion failed."): return false
	if not require_state(viewport.size == STAGE and is_equal_approx(Typography.ui_scale(scene), 1.0), "Expected a 1920x1080 viewport at 100% UI scale."): return false
	if not dry:
		await RenderingServer.frame_post_draw
	var row: Dictionary = rows.back()
	row["checks"] = audit.inspect(viewport)
	if not dry:
		var image: Image = viewport.get_texture().get_image()
		var path: String = output.path_join(state_id + ".png")
		if not require_state(image != null and image.get_size() == STAGE and image.save_png(path) == OK, "Could not save exact-size PNG."): return false
		row["path"] = path
		print(path)
	row["status"] = "walked" if dry else "captured"
	write_progress()
	return true

func write_progress() -> void:
	var log_path := OS.get_environment("LABYRINTH_GODOT_LOG_PATH") if dry else OS.get_environment("HOME").path_join("godot.log")
	var file := FileAccess.open(output.path_join("tour-progress.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"godot_log": log_path, "size": [STAGE.x, STAGE.y], "ui_scale": 1.0, "cel_look": "all", "states": rows}, "\t") + "\n")

func require_state(condition: bool, why: String) -> bool:
	if not condition:
		_failed = true
		if not rows.is_empty(): rows.back()["failure"] = why
		printerr("POL-79 %s — %s" % [state_id, why])
		write_progress()
	return condition

func close_scene() -> void:
	if is_instance_valid(preview): preview.queue_free()
	if is_instance_valid(viewport):
		viewport.queue_free()
		await process_frame
		await process_frame
	preview = null
	viewport = null
	scene = null

func stage(path: String) -> void:
	await close_scene()
	viewport = SubViewport.new()
	viewport.size = STAGE
	viewport.msaa_2d = root.msaa_2d
	viewport.gui_embed_subwindows = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if dry else SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.notify_mouse_entered()
	if not dry:
		preview = TextureRect.new()
		preview.texture = viewport.get_texture()
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(preview)
	scene = (load(path) as PackedScene).instantiate()
	viewport.add_child(scene)
	pointer(POINTER_REST)
	await process_frame

func menu(data: Dictionary, run: Dictionary = {}) -> void:
	await close_scene()
	ProgressionStore.clear_saved_run()
	ProgressionStore.save_data(data)
	if not run.is_empty(): ProgressionStore.save_run_state(run)
	await stage("res://scenes/main_menu.tscn")
	await settle()

func resume(run: Dictionary) -> bool:
	await close_scene()
	if not require_state(not run.is_empty(), "Fixture setup did not produce a run."): return false
	ProgressionStore.clear_saved_run()
	if not require_state(ProgressionStore.save_data(run["progression"]) and ProgressionStore.save_run_state(run), "Could not persist isolated resume fixture."): return false
	root.set_meta("labyrinth_resume_saved_run", true)
	await stage("res://scenes/run_scene.tscn")
	if not require_state(await wait_for(scene.initial_presentation_is_ready), "RunScene did not finish initial presentation."): return false
	await settle()
	return true

func new_run() -> bool:
	# The title transition owns a root-level current_scene. In the isolated
	# SubViewport, invoke its real prepare callback and let RunScene boot.
	scene._prepare_new_game()
	await stage("res://scenes/run_scene.tscn")
	if not require_state(await wait_for(scene.initial_presentation_is_ready), "New RunScene did not finish booting."): return false
	await settle()
	return true

func run_fixture(scenario: String, options: Dictionary = {}) -> Dictionary:
	_options = {"seed": SEED}
	_options.merge(options, true)
	return _build_run_state(scenario, profile)

func wait_for(condition: Callable, seconds: float = WAIT_SECONDS) -> bool:
	var deadline: int = Time.get_ticks_msec() + roundi(seconds * 1000.0)
	while not condition.call():
		if _failed or Time.get_ticks_msec() >= deadline: return false
		await process_frame
	return true

func settle(seconds: float = SETTLE_SECONDS) -> void:
	await create_timer(seconds, true, false, true).timeout
	await process_frame
	await process_frame

func pointer(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	motion.relative = point - viewport.get_mouse_position()
	viewport.push_input(motion, true)

func press(button: Button) -> bool:
	if not require_state(button != null and button.is_visible_in_tree() and not button.disabled, "Expected a visible, enabled game button."): return false
	button.pressed.emit()
	return true

func shown(node: Variant) -> bool:
	return is_instance_valid(node) and node.is_visible_in_tree()

func mode() -> String:
	return str(scene._run_state.get("mode", ""))

func button_text(parent: Node, words: String) -> Button:
	for child: Node in parent.find_children("*", "Button", true, false):
		var button := child as Button
		if button.text == words and button.is_visible_in_tree(): return button
	return null
