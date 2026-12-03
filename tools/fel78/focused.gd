extends SceneTree
## Run the extracted production suites without the full Godot test script.
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Badges = preload("res://scripts/intent_badges.gd")
const Cases = preload("res://tools/fel77/cases.gd")
const EngineRules = preload("res://scripts/combat_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const Terrain = preload("res://scripts/combat_terrain_rules.gd")
const SurfaceSuite = preload("res://tests/suites/board_surface_suite.gd")
const CAPTURE_SIZE := Vector2i(1920, 1080)
const BYSTANDER := "enemy_2"
const BYSTANDER_STEP := Vector2(30, 18)
const OUTCROP_TILE := Vector2i(5, 6)
const OUTCROP_HP := 100
const INITIAL_PROGRESS := 0.2
const NEXT_PROGRESS := 0.7
const Suites := {
	"forced_movement": "res://tests/suites/forced_movement_suite.gd",
	"maneuver": "res://tests/suites/maneuver_suite.gd",
	"wind_lock": "res://tests/suites/warband_wind_lock_suite.gd",
	"board_surface": "res://tests/suites/board_surface_suite.gd",
	"actor_presentation": "res://tests/suites/actor_presentation_suite.gd",
	"dragon_area_presentation": "res://tests/suites/dragon_area_presentation_suite.gd",
	"maquette_presentation_surfaces": "res://tests/suites/maquette_presentation_surfaces_suite.gd",
}
var checks: int
var failures: int
var _capture_dir: String

func _initialize() -> void:
	Runtime.apply_from_environment()
	if DisplayServer.get_name() == "headless":
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var capture_arg: int = args.find("--capture-dir")
	if capture_arg >= 0:
		_expect(capture_arg + 1 < args.size() and DisplayServer.get_name() != "headless",
			"Capture mode requires a directory and a windowed renderer")
		if failures == 0:
			_capture_dir = args[capture_arg + 1]
			_expect(DirAccess.make_dir_recursive_absolute(_capture_dir) == OK, "Create the capture directory")
		if failures > 0:
			_finish()
			return
		root.mode = Window.MODE_WINDOWED
		root.size = CAPTURE_SIZE
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.content_scale_size = CAPTURE_SIZE
		root.content_scale_factor = 1.0
		await _slide_staleness()
		_finish()
		return
	for name: String in Suites:
		var first_check: int = checks
		var first_failure: int = failures
		var suite: Script = load(Suites[name])
		suite.run(_expect)
		_report(name, first_check, first_failure)
	var first_check: int = checks
	var first_failure: int = failures
	await load(Suites["forced_movement"]).run_live(self, _expect)
	_report("forced_movement_live", first_check, first_failure)
	await _slide_staleness()
	_finish()

func _finish() -> void:
	print("FEL78 FOCUSED %s: %d checks, %d failures" % ["PASS" if failures == 0 else "FAIL", checks, failures])
	quit(0 if failures == 0 else 1)

func _slide_staleness() -> void:
	var first_check: int = checks
	var first_failure: int = failures
	var board := Board.new()
	board.size = CAPTURE_SIZE
	root.add_child(board)
	var engine := EngineRules.new()
	var state: Dictionary = SurfaceSuite.fixture(engine)
	var intent: Dictionary = Data.enemies()["warden"]["intents"][0]
	var wards: Array[Dictionary]
	for tile: Vector2i in [Cases.NEAR, Cases.LETHAL_WITNESS_STANDBY]:
		var actor: Dictionary = SurfaceSuite.enemy(wards.size() + 1, tile)
		actor.merge({"type": "warden", "intent": intent}, true)
		wards.append(actor)
	state["player"]["pos"] = Cases.HERO
	state["enemies"] = wards
	await _bystander_badges(board, state, intent)
	await _collision_coverage(board, engine, state)
	board.free()
	_report("slide_staleness", first_check, first_failure)

func _bystander_badges(board: Board, state: Dictionary, intent: Dictionary) -> void:
	var badges: Array[Dictionary]
	for id: int in [1, 2]:
		var badge: Dictionary = Badges.descriptor(Badges.primary_action(intent), intent)
		badge.merge({"key": "enemy_%d" % id, "active": true, "alpha": 1.0, "order": str(id)})
		badges.append(badge)
	var shown: Dictionary = {"threats_at_rest": {"badges": badges}}
	_submit(board, state, shown)
	shown = shown.merged(_push_sample(board), true)
	_submit(board, state, shown)
	var start: Dictionary = _badge(board, badges, BYSTANDER)
	var actor: Dictionary = board._units_by_key(board._visible_units())[BYSTANDER]
	var body_start: Vector2 = board._unit_center(actor)
	_expect(not start.is_empty(), "The second Warden starts the Push with a visible intent chip")
	await _capture("push-start")

	var walking: Dictionary = shown.duplicate(true)
	walking["unit_world_positions"][BYSTANDER] = board.world_position_for_unit_origin(actor, actor["pos"]) + BYSTANDER_STEP
	_submit(board, state, walking)
	var walked: Dictionary = _badge(board, badges, BYSTANDER)
	var body_delta: Vector2 = board._unit_center(actor) - body_start
	var delta: Vector2 = walked.get("center", Vector2.ZERO) - start.get("center", Vector2.ZERO)
	_witness(not start.is_empty() and not walked.is_empty() and body_delta.is_equal_approx(BYSTANDER_STEP)
		and delta.is_equal_approx(body_delta),
		"moving bystander chip delta %s, expected %s" % [delta, BYSTANDER_STEP])
	await _capture("push-walk")

	var dead: Dictionary = state.duplicate(true)
	var death: Dictionary = dead["enemies"][1].duplicate(true)
	dead["enemies"][1]["hp"] = 0
	death.merge({"key": BYSTANDER, "death_frame": 0, "death_progress": 0.0}, true)
	walking = walking.merged({"death_animation_units": [death]}, true)
	_submit(board, dead, walking)
	var stayed: bool = not _badge(board, badges, "enemy_1").is_empty()
	var held: bool = board._units_by_key(board._visible_units()).get(BYSTANDER, {}).get("death_animation", false)
	var chip_visible: bool = not _badge(board, badges, BYSTANDER).is_empty()
	_witness(held and stayed and not chip_visible,
		"contact death hold %s, dying chip visible %s, sliding chip visible %s" % [held, chip_visible, stayed])
	await _capture("push-death")

func _collision_coverage(board: Board, engine: EngineRules, initial: Dictionary) -> void:
	var state: Dictionary = initial.duplicate(true)
	_expect(Terrain.raise_outcrop(engine, state, OUTCROP_TILE, OUTCROP_HP, {}), "Use a live Outcrop fixture")
	var terrain: Dictionary = state["terrain"][0]
	var shown: Dictionary = _push_sample(board)
	shown["surface_feedback_events"] = state["surface_events"]
	shown["throw_surface_frames"] = {
		OUTCROP_TILE: _collision_frame(OUTCROP_TILE, INITIAL_PROGRESS),
		Cases.FAR: _collision_frame(Cases.FAR, INITIAL_PROGRESS),
	}
	_submit(board, state, shown)
	var outlines: Node = board._occlusion_silhouettes
	outlines.sync_coverage()
	var initial_height: int = _outcrop_mask_height(outlines, terrain)
	_expect(initial_height > 0 and initial_height == board._outcrop_paint_region(terrain).size.y,
		"The initial Outcrop mask matches its painted height")
	await _capture("outcrop-start")

	var before: int = outlines.coverage_builds
	var overlap: Dictionary = shown.duplicate(true)
	overlap["throw_surface_frames"][OUTCROP_TILE]["progress"] = NEXT_PROGRESS
	_submit(board, state, overlap)
	# As in the next draw, refresh coverage only if the submission invalidated it.
	if outlines.coverage_dirty: outlines.sync_coverage()
	var mask_height: int = _outcrop_mask_height(outlines, terrain)
	var paint_height: int = board._outcrop_paint_region(terrain).size.y
	_witness(outlines.coverage_builds == before + 1 and mask_height == paint_height and paint_height > initial_height,
		"same-tile Collision progress, painted height %d px, mask height %d px" % [paint_height, mask_height])
	await _capture("outcrop-growth")

	before = outlines.coverage_builds
	var pure: Dictionary = overlap.duplicate(true)
	pure["throw_surface_frames"][Cases.FAR]["progress"] = NEXT_PROGRESS
	_submit(board, state, pure)
	if outlines.coverage_dirty: outlines.sync_coverage()
	_witness(outlines.coverage_builds == before,
		"Collision progress without a painter, coverage rebuilds %d" % (outlines.coverage_builds - before))

static func _push_sample(board: Board) -> Dictionary:
	var from: Vector2 = board._tile_center(Cases.NEAR)
	return {"forced_slide_actors": ["enemy_1"], "forced_hud_tiles": {"enemy_1": Cases.FAR},
		"unit_world_positions": {"enemy_1": from.lerp(board._tile_center(Cases.FAR), INITIAL_PROGRESS)}}

static func _collision_frame(tile: Vector2i, progress: float) -> Dictionary:
	return {"events": [{"kind": "force_collision", "tile": tile}], "progress": progress}

static func _submit(board: Board, state: Dictionary, shown: Dictionary) -> void:
	board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, shown)

static func _badge(board: Board, badges: Array[Dictionary], key: String) -> Dictionary:
	for badge: Dictionary in Badges.layouts(board, badges):
		if badge["key"] == key: return badge
	return {}

static func _outcrop_mask_height(outlines: Node, terrain: Dictionary) -> int:
	for mask: Dictionary in outlines._unit_attack_prop_masks:
		var source: Dictionary = mask["coverage_source"]
		if source.get("data", {}).get("id") == terrain["id"]:
			return (source["mask_region"] as Rect2i).size.y
	return 0

func _capture(name: String) -> void:
	if _capture_dir.is_empty(): return
	await RenderingServer.frame_post_draw
	var path: String = _capture_dir.path_join(name + ".png")
	var image: Image = root.get_texture().get_image()
	var ok: bool = image != null and image.get_size() == CAPTURE_SIZE and image.save_png(path) == OK
	_expect(ok, "Capture " + path)
	if ok: print(path)

func _witness(ok: bool, message: String) -> void:
	var line: String = "FEL78C %s: %s" % ["PASS" if ok else "FAIL", message]
	_expect(ok, line)
	if ok: print(line)

func _report(name: String, first_check: int, first_failure: int) -> void:
	print("FEL78 %s: %d checks, %d failures" % [name, checks - first_check, failures - first_failure])

func _expect(ok: bool, message: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	printerr(message)
