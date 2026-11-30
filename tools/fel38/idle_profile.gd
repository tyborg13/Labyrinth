extends SceneTree

# This probe runs only in the temporary projects prepared by idle_profile.py.
const Board = preload("res://scripts/combat_board_view.gd")
const Gallery = preload("res://tools/fel36/board_case.gd")
const Encounter = preload("res://tools/fel37/encounter.gd")
const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Profile = Sources.IdleProfile
const WARMUP := 120
const MODEL_WARMUP := 12
const SAMPLES := 240
const SETUP_PAUSE_MSEC := 10
signal after_process

class ModelPass extends Alpha.RimHolePass:
	func _prepare() -> bool:
		return true

	func _source_rd_texture(source: RID) -> RID:
		return source

	func _build_from_texture(_job: Dictionary, _input: RID) -> bool:
		return true

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 3:
		quit(1)
		return
	root.size = Gallery.SIZE
	root.content_scale_size = Gallery.SIZE
	var board: Control
	if args[0] == "dragon":
		var scene: Control = Encounter.load_encounter(root, args[1], false, true)
		if scene == null:
			quit(1)
			return
		board = scene.get("board_view")
		for frame: int in Encounter.SETTLE_LIMIT:
			await _frame()
			if Encounter.ready(scene, board): break
		if not Encounter.ready(scene, board):
			quit(1)
			return
	else:
		board = Board.new()
		root.add_child(board)
		board.size = Gallery.SIZE
		if args[0] == "iskaldra":
			var unit: Dictionary = Gallery.submit(board, "iskaldra", "front")
			# The gallery defaults to reduced motion. Activate the shipped FX clock.
			var state: Dictionary = board.combat_state
			var none: Array[Vector2i]
			board.set_combat_state(state, none, none, Vector2i(-1, -1), "", "", {}, {}, {"reduced_motion": false})
			var renderer: Node = board.unit_cutout_renderer(unit)
			var layer: Node = renderer.body_fx
			for frame: int in WARMUP:
				await _frame()
				if layer.bind_when_ready(): break
				OS.delay_msec(SETUP_PAUSE_MSEC)
			if layer._materials.is_empty():
				quit(1)
				return
			layer.set_state(false, true)
		else:
			_make_crowd(board)
	for frame: int in WARMUP: await _frame()
	var overlay: Node = board.get_node("OcclusionSilhouettes")
	var masks: Node = overlay.hole_masks
	if not is_instance_valid(masks):
		quit(1)
		return
	_mount_model(masks)
	for frame: int in MODEL_WARMUP: await _frame()
	var builds: int = masks.builds
	var recalculations: int = overlay.coverage_builds
	var draw_times := PackedInt64Array()
	Profile.active = true
	Alpha.ShaderCoverage.idle_active = true
	for frame: int in SAMPLES: draw_times.append(await _frame())
	Profile.active = false
	Alpha.ShaderCoverage.idle_active = false
	draw_times.sort()
	print(("FEL38 IDLE side=%s fight=%s actors=%d samples=%d builds=%d coverage_rebuilds=%d " +
		"refresh_per_frame=%.3f display_lookups_per_frame=%.3f shader_reads_per_frame=%.3f " +
		"time_visits_per_frame=%.3f live_requests_per_frame=%.3f size_reads_per_frame=%.3f " +
		"refresh_us_per_frame=%.3f size_select_us_per_frame=%.3f collect_us_per_frame=%.3f pre_draw_p50_us=%d") %
		[args[2], args[0], board._visible_units().size(), SAMPLES,
			masks.builds - builds, overlay.coverage_builds - recalculations,
			_mean(Profile.refreshes), _mean(Profile.display_lookups),
			_mean(Profile.code_reads + Alpha.ShaderCoverage.idle_code_reads),
			_mean(Profile.time_visits), _mean(Profile.live_requests), _mean(Profile.size_reads),
			_mean(Profile.refresh_usec), _mean(Profile.draw_usec), _mean(Profile.collect_usec), draw_times[SAMPLES / 2]])
	masks._gpu = false
	node_added.disconnect(masks._track_viewport)
	node_removed.disconnect(masks._untrack_viewport)
	quit()

static func _mean(total: int) -> float:
	return float(total) / SAMPLES

func _frame() -> int:
	await process_frame
	after_process.emit.call_deferred()
	await after_process
	var started: int = Time.get_ticks_usec()
	RenderingServer.frame_pre_draw.emit()
	var elapsed: int = Time.get_ticks_usec() - started
	RenderingServer.frame_post_draw.emit()
	return elapsed

func _mount_model(masks: Node) -> void:
	Profile.model_draws = true
	masks._masks.clear()
	masks._static_count = 0
	for region: RefCounted in masks._regions.values(): region.phases.clear()
	var pass_model := ModelPass.new()
	pass_model._scratch_texels = Alpha.RimHolePass.MAX_SIDE * Alpha.RimHolePass.MAX_SIDE
	masks._pass = pass_model
	masks._gpu = true
	masks._track_viewport(root)
	for view: Node in root.find_children("*", "Viewport", true, false): masks._track_viewport(view)
	node_added.connect(masks._track_viewport)
	node_removed.connect(masks._untrack_viewport)

static func _make_crowd(board: Control) -> void:
	Gallery.submit(board, "player", "front")
	var types: Array[String] = [
		"crawler", "chainbound_gaoler", "frostglass_lancer", "gale_herald", "ashbound_guard", "storm_cantor",
		"cinder_hexer", "gloam_stalker", "gust_shrike", "briar_weaver", "hollow_mimic", "glacial_mirror",
	]
	var enemies: Array[Dictionary]
	for index: int in types.size():
		var tile := Vector2i(3 + index % 3, 2 + index / 3)
		enemies.append({"id": index + 1, "type": types[index], "pos": tile, "hp": Gallery.HP, "max_hp": Gallery.HP})
	var state: Dictionary = {
		"grid": board.combat_state["grid"], "room_coord": Vector2i.ZERO, "turn": 1,
		"player": {"pos": Vector2i(4, 6), "hp": Gallery.HP, "max_hp": Gallery.HP}, "enemies": enemies,
	}
	var none: Array[Vector2i]
	board.set_combat_state(state, none, none, Vector2i(-1, -1), "", "", {}, {}, {})
