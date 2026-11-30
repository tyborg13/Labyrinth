extends SceneTree

const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Encounter = preload("res://tools/fel37/encounter.gd")

const WARMUP_FRAMES := 30
const SAMPLE_FRAMES := 60

class Sample extends RefCounted:
	var renderer: Node
	var view: SubViewport
	var tracker := Sources.RasterInputs.new()

var _actors: Array[Sample]

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2:
		quit(1)
		return
	root.size = Encounter.SIZE
	root.content_scale_size = Encounter.SIZE
	var scene: Control = Encounter.load_encounter(root, args[0], false, true)
	if scene == null:
		quit(1)
		return
	var board: Control = scene.get("board_view")
	for frame: int in Encounter.SETTLE_LIMIT:
		await _settled()
		RenderingServer.frame_pre_draw.emit()
		RenderingServer.frame_post_draw.emit()
		if Encounter.ready(scene, board): break
	if not Encounter.ready(scene, board):
		quit(1)
		return
	var masks: Node = board.get_node("OcclusionSilhouettes").hole_masks
	var seen: Dictionary = {}
	for binding: Dictionary in masks._rims.values():
		var rim: Sprite2D = binding["sprite"].get_ref()
		if not is_instance_valid(rim) or not rim.is_visible_in_tree() or rim.self_modulate.a <= 0.0: continue
		var color: Color = rim.material.get_shader_parameter("rim_color")
		if color.a <= 0.0: continue
		var source: RefCounted = binding["source"]
		if source.view == null or seen.has(source): continue
		var actor := Sample.new()
		actor.renderer = source.renderer.get_ref()
		actor.view = source.view.get_ref()
		if actor.renderer == null or actor.view == null: continue
		seen[source] = true
		_actors.append(actor)
	if _actors.is_empty():
		quit(1)
		return
	for frame: int in WARMUP_FRAMES:
		await _settled()
		_refresh()
	var frame_us := PackedInt64Array()
	var total: int = 0
	for frame: int in SAMPLE_FRAMES:
		await _settled()
		var start: int = Time.get_ticks_usec()
		_refresh()
		var duration: int = Time.get_ticks_usec() - start
		frame_us.append(duration)
		total += duration
	frame_us.sort()
	print("FEL37 STAMP_COST side=%s case=vaeloryx_depth4 frames=%d actors=%d avg_usec=%.2f p50_usec=%d p95_usec=%d" %
		[args[1], SAMPLE_FRAMES, _actors.size(), float(total) / SAMPLE_FRAMES,
			frame_us[ceili(SAMPLE_FRAMES * 0.50) - 1], frame_us[ceili(SAMPLE_FRAMES * 0.95) - 1]])
	quit()

func _refresh() -> void:
	for actor: Sample in _actors: actor.tracker.refresh(actor.view, actor.renderer)

func _settled() -> void:
	await process_frame
	var complete := Signal(self, "process_settled")
	complete.emit.call_deferred()
	await complete

signal process_settled
