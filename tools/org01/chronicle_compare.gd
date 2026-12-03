extends SceneTree
## Identical title-to-Chronicle probe on b7b807b74 and the org-01 worktree.

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Store = preload("res://scripts/progression_store.gd")
const Menu = preload("res://scenes/main_menu.tscn")
const Settings = preload("res://scripts/settings_store.gd")
const SIZE := Vector2i(1920, 1080)
const EARLY_FRAMES := 4
const SETTLE_SECONDS := 0.35
const OUTPUT := "user://probes/org01-chronicle"

var _viewport := SubViewport.new()
var _label: String
var _dry_run: bool
var _failed: bool

func _initialize() -> void:
	Runtime.apply_from_environment()
	var args := OS.get_cmdline_user_args()
	_label = "release" if args.has("--release") else "candidate"
	_dry_run = args.has("--validate-only")
	_run.call_deferred()

func _run() -> void:
	Store.set_storage_path("user://org01-chronicle-comparison.json")
	Settings.set_storage_path("user://org01-chronicle-settings.json")
	var settings := Settings.default_settings()
	settings["reduced_motion"] = true
	settings["ui_scale"] = 1.0
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	Settings.save_settings(settings)
	Settings.apply_settings(settings, root, false)
	root.mode = Window.MODE_WINDOWED
	root.size = SIZE
	_viewport.size = SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	var profile := Store.record_chronicle(Store.default_data(), {
		"run_id": "org01-chronicle-comparison", "outcome": "defeat", "section_name": "Worldspine Roots",
		"room_index": 1, "room_total": 10, "path": [["combat"]], "section_names": ["Worldspine Roots"],
	})
	if not Store.save_data(profile):
		quit(1)
		return
	var menu := Menu.instantiate()
	_viewport.add_child(menu)
	await _frames()
	if not _dry_run: await RenderingServer.frame_post_draw
	menu._on_chronicle_button_pressed()
	var chronicle: Control = menu.get_node("ChroniclePanel")
	await _frames()
	var early_fade: bool = chronicle.has_node("ScreenCrossfade")
	await _capture("early")
	await create_timer(SETTLE_SECONDS).timeout
	await _frames()
	var settled_fade: bool = chronicle.has_node("ScreenCrossfade")
	var chrome: bool = menu.get_node("Title").is_visible_in_tree() or menu.get_node("MenuColumn").is_visible_in_tree()
	_failed = _failed or not chronicle.is_visible_in_tree() or settled_fade or chrome
	print("ORG-01 8 %s | early_frames=%d early_crossfade=%s settled_seconds=%.2f settled_crossfade=%s title_or_buttons=%s" %
		[_label, EARLY_FRAMES, early_fade, SETTLE_SECONDS, settled_fade, chrome])
	await _capture("settled")
	menu.queue_free()
	await process_frame
	quit(1 if _failed else 0)

func _frames() -> void:
	for _frame: int in range(EARLY_FRAMES): await process_frame

func _capture(phase: String) -> void:
	if _dry_run: return
	await RenderingServer.frame_post_draw
	var path := OUTPUT.path_join("%s_%s.png" % [_label, phase])
	var image := _viewport.get_texture().get_image()
	if image == null or image.get_size() != SIZE:
		_failed = true
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	_failed = image.save_png(path) != OK or _failed
	print(ProjectSettings.globalize_path(path))
