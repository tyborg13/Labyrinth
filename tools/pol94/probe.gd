extends "res://tools/pol79/tour.gd"
## Audit the production scene at census geometry. PNG readback is native only.

const Rewards = preload("res://tools/pol94/rewards.gd")
const Rite = preload("res://tools/pol94/rite.gd")

var expect_visible_hud: bool
var checks: Dictionary = {}

func run_tour() -> void:
	var args := OS.get_cmdline_user_args()
	var out_index: int = args.find("--out")
	var case_index: int = args.find("--case")
	output = args[out_index + 1] if out_index >= 0 and out_index + 1 < args.size() else ""
	var selected: String = args[case_index + 1] if case_index >= 0 and case_index + 1 < args.size() else "rewards"
	dry = DisplayServer.get_name() == "headless"
	expect_visible_hud = args.has("--expect-visible-hud")
	if not output.is_absolute_path() or ParallelRuntime.current_namespace().is_empty() or selected not in ["rewards", "reward_cards", "rite", "all"]:
		_fail("Expected a task runner, absolute --out and valid --case.")
		return
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		_fail("Could not create output directory.")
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
		# The live scene has render-scheduling barriers even with dummy display.
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	else:
		var usable: Vector2i = DisplayServer.screen_get_usable_rect().size - WINDOW_MARGIN
		var fit: float = minf(1.0, minf(float(usable.x) / STAGE.x, float(usable.y) / STAGE.y))
		root.size = Vector2i(Vector2(STAGE) * fit)
	profile = Tutorial.dismiss_tutorial(ProgressionStore.default_data())
	for prompt: String in Tutorial.prompt_ids():
		profile = Tutorial.resolve_progression(profile, prompt)
	if selected != "rite": await Rewards.card(self, selected != "reward_cards" and not expect_visible_hud)
	if selected in ["rewards", "all"] and not _failed: await Rewards.relic(self)
	if selected in ["rewards", "all"] and not _failed: await Rewards.gear(self)
	if selected in ["rite", "all"] and not _failed: await Rite.run(self)
	await close_scene()
	print("POL-94 %s %s" % [selected, "FAIL" if _failed else "PASS"])
	quit(1 if _failed else 0)

func begin(id: String, title: String, route: String) -> void:
	checks = {}
	super.begin(id, title, route)

func frame(condition: bool) -> bool:
	if not require_state(condition and viewport.size == STAGE and is_equal_approx(Typography.ui_scale(scene), 1.0),
			"Expected live state at 1920x1080 and 100% UI scale."):
		return false
	var row: Dictionary = rows.back()
	row["checks"] = checks
	if not dry:
		await RenderingServer.frame_post_draw
		var capture: Image = viewport.get_texture().get_image()
		var path: String = output.path_join(state_id + ".png")
		if not require_state(capture != null and capture.get_size() == STAGE and capture.save_png(path) == OK,
				"Native 1920x1080 PNG readback failed."):
			return false
		row["path"] = path
		print(path)
	row["status"] = "walked" if dry else "captured"
	write_progress()
	print("POL-94 %s PASS %s" % [state_id, JSON.stringify(checks)])
	return true

func write_progress() -> void:
	var file := FileAccess.open(output.path_join("probe.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"size": [STAGE.x, STAGE.y], "ui_scale": 1.0, "states": rows}, "\t") + "\n")
