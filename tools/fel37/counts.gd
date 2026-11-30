extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Gallery = preload("res://tools/fel36/board_case.gd")
const Encounter = preload("res://tools/fel37/encounter.gd")
const COVER := Vector2i(5, 5)
const CRAWLER := Vector2i(4, 4)
const HERO := Vector2i(7, 5)
const WARMUP := 16
const IDLE_FRAMES := 60
const CLIP_FRAMES := 30

var _board: Control
var _state: Dictionary

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2 or args[1] != "0":
		push_error("FEL37 expected a verified fixture directory and zero image-dependent fragment loops")
		quit(1)
		return
	root.size = Gallery.SIZE
	root.content_scale_size = Gallery.SIZE
	_board = Board.new()
	root.add_child(_board)
	_board.size = Gallery.SIZE
	Gallery.submit(_board, "crawler", "front")
	await _warm_up()
	var held: Dictionary = _counts(_board)
	for frame: int in IDLE_FRAMES: await _sample()
	if not _report("held_idle", _board, held, IDLE_FRAMES, true):
		quit(1)
		return
	_state = _board.combat_state
	var isolated: Dictionary = _counts(_board)
	for frame: int in CLIP_FRAMES:
		_submit({"crawler_motion": {"enemy_1": {"clip": "attack", "variant": "attack",
			"phase": float(frame) / CLIP_FRAMES, "direction": Vector2i(0, 1)}}})
		await _sample()
	var isolated_after: Dictionary = _counts(_board)
	if not _report("melee_uncovered", _board, isolated, CLIP_FRAMES) \
			or isolated_after["atlas"] != isolated["atlas"] or isolated_after["actions"] != isolated["actions"]:
		push_error("FEL37 uncovered action scheduled body show-through work")
		quit(1)
		return
	_state = {"grid": _board.combat_state["grid"], "room_coord": Vector2i.ONE, "turn": 1,
		"player": {"pos": HERO, "hp": Gallery.HP, "max_hp": Gallery.HP},
		"enemies": [
			{"id": 1, "type": "vaeloryx", "pos": COVER, "hp": Gallery.HP, "max_hp": Gallery.HP},
			{"id": 2, "type": "crawler", "pos": CRAWLER, "hp": Gallery.HP, "max_hp": Gallery.HP},
		]}
	_submit({})
	await _warm_up()
	var overlay: Node = _board.get_node("OcclusionSilhouettes")
	if not "enemy_1" in overlay.entries.get("enemy_2", {}).get("body_blockers", []):
		push_error("FEL37 fixture did not settle with the Crawler behind Vaeloryx")
		quit(1)
		return
	var idle: Dictionary = _counts(_board)
	for frame: int in IDLE_FRAMES: await _sample()
	if not _report("behind_dragon", _board, idle, IDLE_FRAMES):
		quit(1)
		return
	for variant: String in ["attack", "lunge"]:
		var before: Dictionary = _counts(_board)
		for frame: int in CLIP_FRAMES:
			_submit({"crawler_motion": {"enemy_2": {"clip": "attack", "variant": variant,
				"phase": float(frame) / CLIP_FRAMES, "direction": Vector2i(1, 0)}}})
			await _sample()
		if not _report("melee" if variant == "attack" else "lunge", _board, before, CLIP_FRAMES):
			quit(1)
			return
		_submit({})
		await _warm_up()
	_board.queue_free()
	await process_frame
	var scene: Control = Encounter.load_encounter(root, args[0], false, true)
	if scene == null:
		quit(1)
		return
	var encounter: Control = scene.get("board_view")
	var ready: bool = false
	for frame: int in Encounter.SETTLE_LIMIT:
		await _sample()
		if Encounter.ready(scene, encounter):
			ready = true
			break
	if not ready:
		push_error("FEL37 depth-4 Vaeloryx never settled")
		quit(1)
		return
	await _warm_up()
	var depth: Dictionary = _counts(encounter)
	for frame: int in IDLE_FRAMES: await _sample()
	quit(0 if _report("vaeloryx_depth4", encounter, depth, IDLE_FRAMES) else 1)

func _submit(shown: Dictionary) -> void:
	var none: Array[Vector2i]
	_board.set_combat_state(_state, none, none, Vector2i(-1, -1), "", "", {}, {}, shown)

func _warm_up() -> void:
	for frame: int in WARMUP: await _sample()

func _sample() -> void:
	await process_frame
	# The dummy renderer doesn't emit its scene draw signals. Sample at the
	# end of process so private cutout viewports have submitted their stamps.
	await _after_process()
	RenderingServer.frame_pre_draw.emit()
	RenderingServer.frame_post_draw.emit()

func _after_process() -> Signal:
	var settled := Signal(self, "process_settled")
	settled.emit.call_deferred()
	return settled

signal process_settled

static func _counts(board: Control) -> Dictionary:
	var overlay: Node = board.get_node("OcclusionSilhouettes")
	var attacks: Node = board.get_node("UnitAttackShowThrough")
	var atlas: int = overlay._body_atlas.update_requests if is_instance_valid(overlay._body_atlas) else 0
	atlas += attacks._live_atlas.update_requests if is_instance_valid(attacks._live_atlas) else 0
	return {"atlas": atlas, "holes": overlay.hole_masks.builds if is_instance_valid(overlay.hole_masks) else 0,
		"rims": overlay.rim_syncs, "actions": overlay.alpha_masks.action_builds}

static func _report(label: String, board: Control, before: Dictionary, frames: int, held: bool = false) -> bool:
	var after: Dictionary = _counts(board)
	var atlas: int = after["atlas"] - before["atlas"]
	var holes: int = after["holes"] - before["holes"]
	var rims: int = after["rims"] - before["rims"]
	var actions: int = after["actions"] - before["actions"]
	print("FEL37 COUNTS %s frames=%d atlas_updates=%d hole_mask_builds=%d shader_loop_max=0" %
		[label, frames, atlas, holes])
	print("FEL37 CPU %s rim_syncs=%d action_rasters=%d" % [label, rims, actions])
	if held: return atlas == 0 and holes == 0 and rims == 0 and actions == 0
	return holes > 0
