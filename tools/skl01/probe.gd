extends SceneTree

const SkillFixture = preload("res://tools/skl03/fixture.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Scene = preload("res://scenes/run_scene.tscn")
const SIZE := Vector2i(1920, 1080)
const OUTPUT_DIR: String = "user://probes/skl01"
const SETTLE_FRAMES: int = 8

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_capture")

func _capture() -> void:
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	Settings.save_settings(settings)
	var profile: Dictionary = Store.default_data()
	profile["level"] = 7
	profile["skill_ranks"] = {"reavers_edge": 2, "kindling": 1}
	profile["moltshards"] = 1
	if not Store.save_data(profile):
		push_error("SKL01 proof profile could not save.")
		quit(1)
		return
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var scene: Node = Scene.instantiate()
	viewport.add_child(scene)
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	scene.call("_close_dialogue")
	scene.call("_open_character_overlay", "skills")
	var dialog: Control = scene.get("_upgrade_dialog")
	var skills: SkillTreeView = scene.get("_skill_tree_view")
	for socket: Button in skills.sigil.sockets.values():
		socket.grab_focus()
		if skills.plate.rules.get_parsed_text().contains("+0"):
			push_error("SKL01 proof shows a zero-valued skill.")
			quit(1)
			return
	skills.sigil.sockets["reavers_edge"].grab_focus()
	var learn: Button = dialog.find_child("Learn_reavers_edge", true, false) as Button
	var reset: Button = dialog.find_child("ResetSkills", true, false) as Button
	if learn == null or learn.disabled or reset == null or reset.disabled:
		push_error("SKL01 proof controls are not available.")
		quit(1)
		return
	learn.grab_focus()
	if not await _save(viewport, "01_learn_focus"):
		quit(1)
		return
	SkillFixture.accept_button(learn)
	skills.finish_motion()
	if int(Store.load_data()["skill_ranks"]["reavers_edge"]) != 3:
		push_error("SKL01 proof Learn did not persist a rank.")
		quit(1)
		return
	reset.grab_focus()
	if not await _save(viewport, "02_reset_focus"):
		quit(1)
		return
	SkillFixture.accept_button(reset)
	var confirm: Button = skills.plate.confirm
	if not await _save(viewport, "03_reset_confirmation"):
		quit(1)
		return
	SkillFixture.accept_button(confirm)
	skills.finish_motion()
	if not Store.load_data()["skill_ranks"].is_empty() or Store.moltshard_count(Store.load_data()) != 0:
		push_error("SKL01 proof Reset did not clear ranks and spend one Moltshard.")
		quit(1)
		return
	if not await _save(viewport, "04_reset_complete"):
		quit(1)
		return
	print("SKL01 SKILLS PROBE PASS " + ProjectSettings.globalize_path(OUTPUT_DIR))
	quit()

func _save(viewport: SubViewport, filename: String) -> bool:
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	var path: String = OUTPUT_DIR.path_join(filename + ".png")
	var image: Image = viewport.get_texture().get_image()
	return image.get_size() == SIZE and image.save_png(path) == OK
