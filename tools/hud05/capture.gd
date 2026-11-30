extends SceneTree
## Capture a verified dragon fight or compare both clearances headlessly in it.

const Placement = preload("placements.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const FixedPacing = preload("res://tools/fx15/native_capture.gd").FixedPacing
const Dragons = preload("res://scripts/dragon_boss_library.gd")
const Inspection = preload("res://tools/dragon_boss_inspection.gd")
const Run = preload("res://scripts/run_engine.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const INSPECTION_SEED: int = 7262026
const ELEMENTAL_DEPTH: int = 4
const SHADOW_DEPTH: int = 24
const READY_FRAMES: int = 600
const SETTLE_FRAMES: int = 12

var _dry: bool
var _overlap_failed: bool = false
var _surface: SubViewport
var _scene: Control

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	_dry = DisplayServer.get_name() == "headless"
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var measure: bool = args.has("--measure")
	var dragon: String = _arg("--dragon")
	if measure:
		if not _dry or (not dragon.is_empty() and not Dragons.is_dragon_boss_id(dragon)):
			_fail("Use headless for --measure and supply a dragon ID or omit --dragon.")
			return
		var types := PackedStringArray(Dragons.BOSS_ELEMENTS.keys()) if dragon.is_empty() else PackedStringArray([dragon])
		for type: String in types:
			if not await _measure(type):
				quit(1)
				return
		quit(1 if _overlap_failed else 0)
		return
	var label: String = _arg("--label")
	if label not in ["release", "branch"] or not Dragons.is_dragon_boss_id(dragon) or (_dry and not args.has("--verify-state")):
		_fail("Provide --manifest, --dragon and --label. Headless supports --verify-state.")
		return
	if not _dry and OS.get_environment("LABYRINTH_CEL_LOOK") != "all":
		_fail("Run windowed capture with LABYRINTH_CEL_LOOK=all.")
		return
	var fixture: Dictionary = _read_fixture(_arg("--manifest"), dragon)
	if fixture.is_empty():
		_fail("Expected a verified dragon encounter manifest and its save.")
		return
	var board: CombatBoardView = await _mount(fixture["run"], fixture["profile"])
	if board == null or not await _show_front(board, dragon, true):
		_fail("Expected reflected front rest with visible expanded intent for " + dragon)
		return
	var unit: Dictionary = Placement.unit_for(board, dragon)
	var lines: Array = _displayed_lines(board, unit)
	print("HUD05 CAPTURE type=%s revision=%s view=front reflection=r pose=rest intent_lines=%d size=%s ui_scale=1.0 %s" % [
		dragon, label, lines.size(), str(_surface.size), "HEADLESS" if _dry else "WINDOWED"])
	if not _dry:
		var output: String = _arg("--out")
		if output.is_empty() or (not DirAccess.dir_exists_absolute(output) and DirAccess.make_dir_recursive_absolute(output) != OK):
			_fail("Supply a writable --out directory.")
			return
		await RenderingServer.frame_post_draw
		var image: Image = _surface.get_texture().get_image()
		var path: String = output.path_join("%s-%s-front-reflected.png" % [dragon, label])
		if image == null or image.get_size() != Placement.SIZE or image.save_png(path) != OK:
			_fail("Could not save " + path)
			return
		print(path)
	quit()

func _measure(type: String) -> bool:
	var fixture: Dictionary = _measure_fixture(type)
	var board: CombatBoardView = await _mount(fixture["run"], fixture["profile"], true)
	if board == null:
		_fail("Could not mount " + type)
		return false
	var same_front: int = -1
	var pass_all: bool = true
	for mirrored: bool in [false, true]:
		if not await _show_front(board, type, mirrored):
			_fail("Could not show %s front reflected=%s" % [type, mirrored])
			return false
		var unit: Dictionary = Placement.unit_for(board, type)
		var key: String = unit["key"]
		var branch_lines: Array = Placement.read(board).get(key, [Rect2(), []])[1]
		var displayed: Array = _displayed_lines(board, unit)
		board.set("release_clearance", true)
		var release_lines: Array = Placement.read(board).get(key, [Rect2(), []])[1]
		board.set("release_clearance", false)
		var texture: Texture2D = board._unit_hud_anchor_texture(unit)
		var image: Image = AssetLoader.texture_source_image(texture)
		if image == null or image.is_empty():
			_fail("Missing front rest pixels for " + type)
			return false
		var center: Vector2 = board._unit_center(unit)
		var draw: Rect2 = board._unit_draw_rect_for_center(unit, center)
		var release_count: int = _paint_under_lines(image, draw, mirrored, release_lines)
		var branch_count: int = _paint_under_lines(image, draw, mirrored, branch_lines)
		if not mirrored:
			same_front = branch_count
		var passed: bool = not release_lines.is_empty() and not branch_lines.is_empty() and displayed == branch_lines
		passed = passed and (branch_count <= same_front if mirrored else release_count == branch_count and release_lines == branch_lines)
		pass_all = pass_all and passed
		print("HUD05 OVERLAP type=%s view=front reflection=%s painted_texel_centres_under_intent release=%d branch=%d %s" % [
			type, "r" if mirrored else "l", release_count, branch_count, "PASS" if passed else "FAIL"])
		if not passed:
			var actor: Rect2 = board._enemy_hud_actor_clear_rect(unit, center)
			print("HUD05 OVERLAP DETAIL type=%s displayed_matches=%s branch_clear=%s branch_lines=%s" % [
				type, str(displayed == branch_lines), str(actor), str(branch_lines)])
	_surface.get_parent().queue_free()
	await process_frame
	# Continue collecting every dragon even when a comparison misses the bound.
	if not pass_all:
		_overlap_failed = true
	return true

func _paint_under_lines(image: Image, draw: Rect2, mirrored: bool, lines: Array) -> int:
	var count: int = 0
	var scale_px: Vector2 = draw.size / Vector2(image.get_size())
	var used: Rect2i = image.get_used_rect()
	for y: int in range(used.position.y, used.end.y):
		for x: int in range(used.position.x, used.end.x):
			if image.get_pixel(x, y).a <= 0.0:
				continue
			var u: float = float(image.get_width() - 1 - x if mirrored else x) + 0.5
			var center: Vector2 = draw.position + Vector2(u, float(y) + 0.5) * scale_px
			for line: Rect2 in lines:
				if line.has_point(center):
					count += 1
					break
	return count

func _read_fixture(path: String, dragon: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not parsed.get("verified", false) or parsed.get("scenario") != "dragon":
		return {}
	var run_id: String = parsed["run_id"]
	var source: String = str(parsed["verification"]["godot_home_root"]).path_join(run_id)
	source = source.path_join("Library/Application Support/Escape the Umbra Parallel " + run_id)
	Store.set_run_storage_path(source.path_join("current_run.save"))
	Store.set_storage_path(source.path_join("progression.json"))
	var run: Dictionary = Store.load_saved_run()
	var profile: Dictionary = Store.load_data()
	var inspection: Dictionary = run.get("dragon_inspection", {})
	if inspection.get("id") != dragon or inspection.get("case") != "encounter":
		return {}
	return {"run": run, "profile": profile}

func _measure_fixture(type: String) -> Dictionary:
	var options: Dictionary = {"seed": INSPECTION_SEED, "dragon_id": type, "dragon_case": "encounter",
		"dragon_depth": SHADOW_DEPTH if type == "noctyrax" else ELEMENTAL_DEPTH}
	var depth: int = options["dragon_depth"]
	var profile: Dictionary = Tutorial.dismiss_tutorial(Store.default_data())
	profile["level"] = Inspection.default_level(depth)
	profile["skill_ids"] = Inspection.default_skills(depth)
	var run_engine := Run.new()
	var source: Dictionary = run_engine.create_new_run(Inspection.seed_for_options(options), profile)
	var run: Dictionary = Inspection.build(run_engine, Combat.new(), source, options)
	return {"run": run, "profile": run["progression"]}

func _mount(run: Dictionary, profile: Dictionary, compare: bool = false) -> CombatBoardView:
	Store.set_run_storage_path("user://hud05-run.save")
	Store.set_storage_path("user://hud05-profile.json")
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = 1.0
	settings["reduced_motion"] = true
	for prompt: String in Tutorial.prompt_ids():
		profile = Tutorial.resolve_progression(profile, prompt)
	run["progression"] = profile
	if not Settings.save_settings(settings) or not Store.save_data(profile) or not Store.save_run_state(run):
		return null
	root.size = Placement.SIZE
	root.content_scale_size = Placement.SIZE
	root.content_scale_factor = 1.0
	root.set_meta("labyrinth_resume_saved_run", true)
	var container := SubViewportContainer.new()
	container.size = Vector2(Placement.SIZE)
	root.add_child(container)
	_surface = SubViewport.new()
	_surface.size = Placement.SIZE
	_surface.disable_3d = true
	_surface.msaa_2d = root.msaa_2d
	_surface.render_target_update_mode = SubViewport.UPDATE_DISABLED if _dry else SubViewport.UPDATE_ALWAYS
	container.add_child(_surface)
	_scene = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	var board: CombatBoardView = _scene.get_node("BoardUnderlay/CombatBoard")
	if compare:
		board.set_script(load("res://tools/hud05/comparison_board.gd"))
	if _dry:
		_scene.get("_combat_pacing").free()
		var pacing := FixedPacing.new()
		_scene.set("_combat_pacing", pacing)
		pacing.install(_scene)
	_surface.add_child(_scene)
	_scene.call("_close_dialogue")
	for frame: int in READY_FRAMES:
		await _frame()
		if _scene.call("initial_presentation_is_ready") and not _scene.get("_animation_lock"):
			for settle: int in SETTLE_FRAMES:
				await _frame()
			return board
	return null

func _show_front(board: CombatBoardView, type: String, mirrored: bool) -> bool:
	var state: Dictionary = Placement.front_state(_scene.get("_combat_state"), type, mirrored)
	if state.is_empty():
		return false
	if not _scene.get("_show_all_enemy_intents"):
		_scene.call("_set_show_all_enemy_intents", true)
	_scene.call("_refresh_stage_view_with_state", state)
	for frame: int in SETTLE_FRAMES:
		await _frame()
	var unit: Dictionary = Placement.unit_for(board, type)
	var renderer: Node = board.unit_cutout_renderer(unit)
	if not is_instance_valid(renderer):
		return false
	var pose: Dictionary = renderer.call("snapshot")
	var lines: Array = _displayed_lines(board, unit)
	var correct: bool = pose["facing"] == "front" and pose["mirrored"] == mirrored and pose["clip"] in ["rest", "idle"] and float(pose["phase"]) == 0.0 and not lines.is_empty()
	if not correct:
		print("HUD05 POSE type=%s hero=%s dragon=%s pose=%s lines=%d" % [
			type, state["player"]["pos"], unit["pos"], str(pose), lines.size()])
	return correct

func _displayed_lines(board: CombatBoardView, unit: Dictionary) -> Array:
	for entry: Dictionary in board.get("_hud_layout_entries_cache"):
		if entry["actor_key"] == unit["key"]:
			return entry["layout"].get("line_rects", [])
	return []

func _frame() -> void:
	await process_frame
	if not _dry:
		await RenderingServer.frame_post_draw

func _arg(name: String) -> String:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var index: int = args.find(name)
	return args[index + 1] if index >= 0 and index + 1 < args.size() else ""

func _fail(message: String) -> void:
	push_error("HUD05 CAPTURE FAIL: " + message)
	quit(1)
