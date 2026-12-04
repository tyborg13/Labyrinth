extends SceneTree

const Fixtures = preload("res://tools/day01b/fixtures.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Daily = preload("res://scripts/daily_descent.gd")
const Assets = preload("res://scripts/asset_loader.gd")
const CelLook = preload("res://scripts/cel_look.gd")
const FULL_SIZE := Vector2i(1920, 1080)
const COMPACT_SIZE := Vector2i(1280, 800)
const COMPACT_CANVAS := Vector2i(1920, 1200)
const OUTPUT_DIR := "user://day01b-daily-descent-proof"
const SETTLE_FRAMES := 6

var _online: bool = true
var _validate_only: bool
var _failures: Array[String]

func _initialize() -> void:
	Runtime.apply_from_environment()
	_validate_only = OS.get_cmdline_user_args().has("--validate-only")
	_run.call_deferred()

func _run() -> void:
	if not _validate_only and (DisplayServer.get_name() == "headless" or CelLook.mode != "all"):
		push_error("Daily Descent proof requires the native renderer with cel look on")
		quit(1)
		return
	Daily.utc_time_override = Fixtures.timestamp
	Fixtures.use_account_folder(true)
	var boards := Fixtures.board_fixture(self)
	var viewport := SubViewport.new()
	viewport.size = FULL_SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	for status: String in ["notplayed", "progress", "ended", "offline", "compact"]:
		_online = status != "offline"
		Fixtures.set_steam_clock(_online, Fixtures.timestamp())
		boards.include_rank = status in ["ended", "compact"]
		_expect(Fixtures.install_panel_state("ended" if status == "compact" else status), "Fixture save for " + status)
		if status == "compact":
			viewport.size = COMPACT_SIZE
			viewport.size_2d_override = COMPACT_CANVAS
			viewport.size_2d_override_stretch = true
		var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
		viewport.add_child(menu)
		await _settle()
		_expect(menu.daily_descent_button.visible and menu.daily_descent_button.size.y == 66, "Visible 66px Daily Descent slab")
		if status in ["notplayed", "compact"]:
			await _capture(viewport, "menu_1280x800.png" if status == "compact" else "menu_1920x1080.png")
		menu.daily_descent_button.pressed.emit()
		await _settle()
		var panel: Control = menu.get_node_or_null("DailyDescentPanel")
		_expect(panel != null, "Daily panel opens for " + status)
		if panel != null:
			var dialog: Control = panel.get_node("DailyDialog")
			_expect(dialog.size == Vector2(1360, 780) and (dialog.position + dialog.size * 0.5).is_equal_approx(panel.size * 0.5), "Authored centred dialog geometry")
			_expect(panel._primary.has_focus(), "Primary focus for " + status)
			_expect(panel._rows.get_child_count() == (1 if not _online else (12 if boards.include_rank else 10)), "Expected board rows for " + status)
			await _capture(viewport, "ended_1280x800.png" if status == "compact" else "%s_1920x1080.png" % status)
			if status == "ended":
				panel._friends.pressed.emit()
				await _settle()
				_expect(panel._friends.engaged() and panel._rows.get_child_count() == 3, "Friends selected with three rows")
				await _capture(viewport, "friends_1920x1080.png")
		var music := menu.get_node("MusicPlayer") as AudioStreamPlayer
		music.stop()
		music.stream = null
		menu.queue_free()
		await _settle()
	boards.queue_free()
	viewport.queue_free()
	Assets._audio_cache.clear()
	await _settle()
	Daily.utc_time_override = Callable()
	Fixtures.reset_steam()
	for failure: String in _failures: push_error(failure)
	print("DAY01B %s: %d failures" % ["visual probe validation" if _validate_only else "renderer captures", _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func _settle() -> void:
	for frame: int in range(SETTLE_FRAMES): await process_frame

func _capture(viewport: SubViewport, file_name: String) -> void:
	if _validate_only: return
	await RenderingServer.frame_post_draw
	var capture: Image = viewport.get_texture().get_image()
	if capture == null or capture.get_size() != viewport.size:
		_expect(false, "Exact capture size for " + file_name)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	var path: String = OUTPUT_DIR.path_join(file_name)
	_expect(capture.save_png(path) == OK, "Write " + file_name)
	print(ProjectSettings.globalize_path(path))

func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append(message)
