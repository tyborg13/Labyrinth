extends RefCounted

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Checkpoint = preload("res://tools/fel01/checkpoint.gd")
const Settings = preload("res://scripts/settings_store.gd")
const RunScene = preload("res://scenes/run_scene.tscn")
const FIXTURE_ROOT := "res://tools/fel01/fixtures"
const FIXTURES := [
	"02-s0-seed12-0-1_3-t7",
	"05-s2-seed1-2-9_-7-t2",
	"07-s4-seed1-4-19_-19-t4",
	"11-s4-seed12-4-19_-14-t4",
	"12-s1-seed1-1-7_-3-t3",
]
const READY_TIMEOUT_MS := 15000

var error: String
var viewport: SubViewport
var scene: Control
var _canvas: TextureRect


static func configure() -> bool:
	Runtime.apply_from_environment()
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	Settings.set_storage_path("user://fel19_settings.json")
	return Settings.save_settings(settings) and not Settings.reduced_motion_enabled(settings) and Settings.combat_speed_scale(settings) == 1.0


func resume(tree: SceneTree, id: String, probe: Script = null) -> bool:
	error = ""
	var source: String = FIXTURE_ROOT.path_join(id)
	var working: String = ProjectSettings.globalize_path("user://fel19").path_join(id)
	if not Checkpoint.stage(source, working):
		error = "cannot stage " + id
		return false
	viewport = SubViewport.new()
	viewport.size = Checkpoint.VIEWPORT_SIZE
	viewport.msaa_2d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.gui_embed_subwindows = true
	_canvas = TextureRect.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tree.root.add_child(_canvas)
	_canvas.add_child(viewport)
	_canvas.texture = viewport.get_texture()
	viewport.notify_mouse_entered()
	tree.root.set_meta("labyrinth_resume_saved_run", true)
	scene = RunScene.instantiate()
	if probe != null:
		scene.get("_combat_pacing").free()
		scene.set_script(probe)
	viewport.add_child(scene)
	var deadline: int = Time.get_ticks_msec() + READY_TIMEOUT_MS
	while Time.get_ticks_msec() < deadline:
		await RenderingServer.frame_post_draw
		var pass_button := scene.find_child("PassPreviewChip", true, false) as Button
		if scene.has_installed_run() and pass_button != null and pass_button.is_visible_in_tree() and not pass_button.disabled:
			var differences: Dictionary = Checkpoint.compare(scene, source)
			if differences.is_empty(): return true
			error = id + " Continue witness differs in " + ", ".join(differences.keys())
			return false
	error = id + " production Continue never offered Pass"
	return false


func release() -> void:
	if is_instance_valid(_canvas): _canvas.queue_free()
	await RenderingServer.frame_post_draw
