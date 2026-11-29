extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Cases = preload("res://tests/fixtures/intent_chip_cases.gd")
const Badges = preload("res://scripts/intent_badges.gd")
const Solver = preload("res://scripts/intent_chip_placement.gd")
const Cel = preload("res://scripts/cel_look.gd")
const Settings = preload("res://scripts/settings_store.gd")
const SIZE := Vector2i(1920, 1080)
const UI_SCALE: float = 1.0
const SETTLE_FRAMES: int = 8
const DRAGON_KEY: String = "enemy_1"

class ProofBoard extends Board:
	var drawn_dragon_chip := Rect2()

	func _draw_slice_intent_chip(badge: Dictionary) -> void:
		super._draw_slice_intent_chip(badge)
		if badge["key"] != DRAGON_KEY: return
		var owner: Node = _render_instrumentation_owner if is_instance_valid(_render_instrumentation_owner) else self
		owner.drawn_dragon_chip = badge["rect"]

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var check_only: bool = args.has("--check-only")
	if args.size() < 2 or args[0] not in ["before", "after"] or (not check_only and DisplayServer.get_name() == "headless"):
		_fail("Use capture_pair.py to run this probe.")
		return
	var cel_path: String = Cel.variant_candidate_path("res://assets/units/vyraketh_cutout/front/claw_fore_near.png")
	if Cel.mode != "all" or cel_path.is_empty() or not FileAccess.file_exists(cel_path):
		_fail("The approved Vyraketh cel variant is required.")
		return
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = UI_SCALE
	settings["display_mode"] = "windowed"
	settings["board_health_bars"] = Settings.BOARD_HEALTH_ALWAYS
	Settings.apply_settings(settings, root, false)
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_factor = UI_SCALE
	var canvas := SubViewport.new()
	canvas.size = SIZE
	canvas.msaa_2d = root.msaa_2d
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)

	# Same roster, footprint, and HUD input as intent_chip_cases.dragon_crowded.
	var state: Dictionary = Cases.Groups.boss_state()
	state["enemies"][0] = Cases.Groups._foe("vyraketh", 1, Vector2i(2, 2))
	state["enemies"][0]["footprint"] = Vector2i(2, 2)
	Cases.Groups._decorate(state)
	var board := ProofBoard.new()
	board.size = Vector2(SIZE)
	canvas.add_child(board)
	var rest: Dictionary = Badges.build(Cases.Combat.new(), state, state)
	var presentation: Dictionary = {
		"biome_id": "vyraketh", "threats_at_rest": rest, "show_all_enemy_intents": false,
		"reduced_motion": true, "boss_health_frame_global_rect": Cases.Groups.BOSS_HEADER,
	}
	board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, presentation)
	for _frame: int in range(SETTLE_FRAMES): await process_frame
	var unit: Dictionary = board._units_by_key(board._visible_units()).get(DRAGON_KEY, {})
	var renderer: Node = board.unit_cutout_renderer(unit)
	var layouts: Array[Dictionary] = Badges.layouts(board, rest["badges"])
	var matching: Array[Dictionary] = layouts.filter(func(chip: Dictionary) -> bool: return chip["key"] == DRAGON_KEY)
	if unit.get("type") != "vyraketh" or not is_instance_valid(renderer) or renderer.get("rigs").size() != 2 or matching.size() != 1:
		_fail("Vyraketh's production cutout and chip must be available.")
		return
	var rect: Rect2 = matching[0]["rect"]
	var sole: Rect2 = Solver.owner_sole_obstacle(Solver.rest_silhouettes(board, board._visible_units()), DRAGON_KEY)
	var overlap: bool = rect.intersects(sole, false)
	var fallback: bool = matching[0]["above_everything"]
	if not Rect2(Vector2.ZERO, Vector2(SIZE)).encloses(rect) or not sole.has_area() or overlap != (args[0] == "before") or fallback:
		_fail("Unexpected chip geometry for %s. Chip %s, sole %s, fallback %s" % [args[0], rect, sole, fallback])
		return
	print("GFIX58 CAPTURE GEOMETRY %s chip=%s sole=%s overlaps=%s fallback=%s cel=%s" % [args[0], rect, sole, overlap, fallback, Cel.mode])
	if not check_only:
		board.drawn_dragon_chip = Rect2()
		board._queue_dynamic_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		if board.drawn_dragon_chip != rect:
			_fail("Retained HUD did not draw the measured Vyraketh chip.")
			return
		var image: Image = canvas.get_texture().get_image()
		var path: String = args[1]
		if image == null or image.get_size() != SIZE or image.save_png(path) != OK:
			_fail("Could not save native capture to " + path)
			return
		print(path)
	canvas.queue_free()
	await process_frame
	print("GFIX58 CAPTURE PROBE: PASS (%s; check_only=%s)" % [args[0], check_only])
	quit()

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
