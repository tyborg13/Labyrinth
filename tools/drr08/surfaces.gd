extends SceneTree

const Progression = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Grimoire = preload("res://scripts/grimoire_library.gd")
const LiveActor = preload("res://scripts/live_actor_presentation.gd")
const SIZE := Vector2i(1920, 1080)
const OUTPUT := "user://probes/drr08_surfaces"
const WAIT_FRAMES := 600
const SETTLE_SECONDS := 0.5
const ENTRY := "enemy:vaeloryx"
const PORTRAIT := "res://assets/art/portraits/vaeloryx.png"
const STILL := "res://assets/art/enemies/vaeloryx.png"

var _canvas: SubViewport
var _scene: Control
var _profile: Dictionary
var _dry: bool
var _crop_bounds: Dictionary


func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dry = args.has("--dry-run")
	if (not _dry and DisplayServer.get_name() == "headless") or args.size() != (3 if _dry else 2):
		_fail("pass the verified encounter and pre-battle save directories")
		return
	if _dry:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	elif DirAccess.make_dir_recursive_absolute(OUTPUT) != OK:
		_fail("could not create the screenshot directory")
		return
	var encounter: Dictionary = _fixture(args[0], "combat")
	var pre_battle: Dictionary = _fixture(args[1], "pre_battle")
	if encounter.is_empty() or pre_battle.is_empty():
		_fail("both saves must be verified depth-4 Vaeloryx fixtures")
		return
	for prompt: String in Tutorial.prompt_ids():
		_profile = Tutorial.resolve_progression(_profile, prompt)
	_setup_viewport()
	if not await _mount(pre_battle) or not await _pre_battle():
		_fail("pre-battle dossier or Vaeloryx art is missing")
		return
	if not await _mount(encounter) or not await _fight():
		_fail("the live fight or Vaeloryx rail portrait is missing")
		return
	if not await _grimoire():
		_fail("the Vaeloryx Grimoire page or still is missing")
		return
	if not await _recap(encounter):
		_fail("the Vaeloryx defeat recap or killer portrait is missing")
		return
	if not _dry:
		var bounds := FileAccess.open(OUTPUT.path_join("crop_bounds.json"), FileAccess.WRITE)
		if bounds == null:
			_fail("could not save the surface crop bounds")
			return
		bounds.store_string(JSON.stringify(_crop_bounds))
		bounds.close()
	print("DRR08 SURFACES %s PASS (fight, pre_battle, grimoire, recap; 1920x1080; UI scale 100%%)" % ("DRY RUN" if _dry else "NATIVE"))
	quit()


func _fixture(directory: String, mode: String) -> Dictionary:
	Progression.set_run_storage_path(directory.path_join("current_run.save"))
	Progression.set_storage_path(directory.path_join("progression.json"))
	var saved: Dictionary = Progression.load_saved_run()
	_profile = Progression.load_data()
	var dragon: Dictionary = saved.get("dragon_inspection", {})
	var receipt: Dictionary = saved.get("inspection_fixture", {}).get("state_contract", {})
	if dragon.get("id") != "vaeloryx" or saved.get("mode") != mode or str(receipt.get("run_state_sha256", "")).is_empty():
		return {}
	return saved


func _setup_viewport() -> void:
	Progression.set_run_storage_path("user://drr08-surfaces.save")
	Progression.set_storage_path("user://drr08-surfaces-profile.json")
	var preferences: Dictionary = Settings.default_settings()
	preferences["ui_scale"] = 1.0
	preferences["display_mode"] = Settings.DISPLAY_WINDOWED
	Settings.save_settings(preferences)
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_factor = 1.0
	var container := SubViewportContainer.new()
	container.size = Vector2(SIZE)
	root.add_child(container)
	_canvas = SubViewport.new()
	_canvas.size = SIZE
	_canvas.disable_3d = true
	_canvas.msaa_2d = root.msaa_2d
	_canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED if _dry else SubViewport.UPDATE_ALWAYS
	container.add_child(_canvas)


func _mount(state: Dictionary) -> bool:
	if is_instance_valid(_scene):
		_scene.queue_free()
		await process_frame
	var run: Dictionary = state.duplicate(true)
	run["progression"] = _profile.duplicate(true)
	if not Progression.save_data(_profile) or not Progression.save_run_state(run):
		return false
	root.set_meta("labyrinth_resume_saved_run", true)
	_scene = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	_canvas.add_child(_scene)
	_scene.call("_close_dialogue")
	for frame: int in WAIT_FRAMES:
		await process_frame
		if bool(_scene.call("initial_presentation_is_ready")) and not bool(_scene.get("_animation_lock")):
			return true
	return false


func _pre_battle() -> bool:
	var panel: Control = _scene.get("_pre_battle_scrim")
	await _settle()
	var foes: Control = panel.find_child("PreBattleEnemyFlow", true, false)
	if not panel.is_visible_in_tree() or foes == null:
		return false
	for card: Node in foes.get_children():
		var live := card.get_node_or_null("PreBattleEnemyLiveActor") as LiveActor
		if live != null and live.actor_type == "vaeloryx":
			return live.is_visible_in_tree() and is_instance_valid(live.renderer) and await _capture("pre_battle", panel)
	return false


func _fight() -> bool:
	var rail: Control = _scene.get("_turn_order_panel")
	await _settle()
	var actor_type: bool = _scene.get("_combat_state").get("enemies", []).any(
		func(enemy: Dictionary) -> bool: return enemy.get("type") == "vaeloryx")
	return rail.is_visible_in_tree() and actor_type and _has_texture(rail, PORTRAIT) and await _capture("fight", rail)


func _grimoire() -> bool:
	_scene.call("_unlock_grimoire_entries", [ENTRY])
	_scene.call("_open_grimoire_overlay")
	_scene.call("_on_grimoire_entry_pressed", ENTRY)
	await _settle()
	var title: Label = _scene.get("_grimoire_detail_title")
	var panel: Control = _scene.get("_grimoire_scrim")
	return title.is_visible_in_tree() and title.text == Grimoire.entry_def(ENTRY)["title"] and _has_texture(panel, STILL) and await _capture("grimoire", panel)


func _recap(encounter: Dictionary) -> bool:
	_scene.call("_close_grimoire_overlay")
	var terminal: Dictionary = encounter.duplicate(true)
	# Stage a loss to the active boss to exercise the production killer portrait.
	var combat: Dictionary = terminal["combat_state"]
	var stats: Dictionary = combat.get("run_stats", {}).duplicate(true)
	stats["killer"] = {"enemy_type": "vaeloryx", "damage": combat["player"]["hp"]}
	terminal["run_stats"] = stats
	terminal["mode"] = "defeat"
	terminal["game_over"] = true
	terminal["player_hp"] = 0
	terminal["combat_state"] = {}
	_scene.call("_load_run_state", terminal)
	await _settle()
	var panel: Control = _scene.get("_run_end_recap")
	panel.call("skip_presentation")
	var model: Dictionary = panel.call("recap_model")
	var killer: Dictionary = model.get("killer", {})
	var portrait: Control = panel.find_child("KillerPortrait", true, false)
	return (panel.is_visible_in_tree() and killer.get("enemy_type") == "vaeloryx"
		and portrait != null and _has_texture(portrait, PORTRAIT)
		and await _capture("recap"))


func _has_texture(node: Node, path: String) -> bool:
	if node is TextureRect and node.is_visible_in_tree() and node.texture != null:
		if str(node.texture.get_meta("asset_source_path", node.texture.resource_path)) == path:
			return true
	for child: Node in node.get_children():
		if _has_texture(child, path):
			return true
	return false


func _settle() -> void:
	await create_timer(SETTLE_SECONDS).timeout


func _capture(name: String, target: Control = null) -> bool:
	if target != null:
		var bounds: Rect2 = target.get_global_rect()
		_crop_bounds[name] = [bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y]
	if _dry:
		print("DRR08 SURFACE %s PASS" % name)
		return true
	await RenderingServer.frame_post_draw
	var image: Image = _canvas.get_texture().get_image()
	var path: String = OUTPUT.path_join(name + ".png")
	if image == null or image.get_size() != SIZE or image.save_png(path) != OK:
		return false
	print(ProjectSettings.globalize_path(path))
	return true


func _fail(message: String) -> void:
	push_error("DRR08 SURFACES FAIL: " + message)
	quit(1)
