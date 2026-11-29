extends "res://scripts/dragon_body_fx/renderer.gd"

const ReactionPlayback = preload("res://scripts/cutout_reaction_playback.gd")
const EnemyData = preload("res://scripts/game_data.gd")

## One persistent canvas per Tharokh, shared by all retained board layers.
const Rig = preload("res://scripts/tharokh_cutout/rig.gd")
const EnemyFacing = preload("res://scripts/enemy_cutout_facing.gd")
const Motion = preload("res://scripts/tharokh_cutout/motion.gd")
const REST_PATH: String = "res://assets/units/tharokh_cutout/front/rest.png"
const SOURCE_SIZE := Vector2(255, 255)
const SOURCE_OFFSET := Vector2(128, 128)
const CANVAS_SIZE := Vector2i(512, 512)
# Match the back's on-board body to the front's.
const REAR_BOARD_SCALE: float = 1.15
# The 2x2 dragon advances through one deliberate four-foot crawl cycle.
# Source distance drives phase and board traversal together.
const WALK_TIMING_ART_SCALE: float = 1.78
const WALK_CYCLE_SECONDS: float = 0.66
const WALK_FRAME_SECONDS: float = 1.0 / 60.0
const IDLE_CYCLE_SECONDS: float = 2.4
const ATTACK_FRAMES: int = 63
const ATTACK_FRAME_SECONDS: float = 1.0 / 60.0

var viewport: SubViewport
var rigs: Dictionary = {}
var facing: String = "front"
var mirrored: bool = false
var clip: String = "idle"
var phase: float = 0.0
var reduced_motion: bool = false
var active: bool = true
var board_scale: float = 1.0
var _idle_seconds: float = 0.0
var _pose_signature: Array = []
var _front_walk_travel: float = 0.0

func _ready() -> void:
	viewport = SubViewport.new()
	viewport.name = "TharokhCanvas"
	viewport.size = CANVAS_SIZE
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.world_2d = World2D.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	for view: String in ["front", "rear"]:
		var rig := Rig.new()
		rig.name = view.capitalize()
		rig.facing = view
		viewport.add_child(rig)
		if not rig.load_rig():
			push_error("Tharokh cutout could not load: " + str(rig.load_errors))
		rigs[view] = rig
	_apply_pose()
	_mount_body_fx("tharokh")

static func walk_cycle_distance() -> float:
	var stride: float = (Motion.walk_cycle_info({}, "front")["travel_per_cycle"] as Vector2).length()
	return stride * WALK_TIMING_ART_SCALE / float(EnemyData.enemy_property("tharokh", "art_scale", WALK_TIMING_ART_SCALE))

static func walk_segment_frames(source_distance: float) -> int:
	return maxi(1, roundi(source_distance / walk_cycle_distance() * WALK_CYCLE_SECONDS / WALK_FRAME_SECONDS))

static func direction_for_delta(delta: Vector2i) -> Dictionary:
	return EnemyFacing.direction_for_delta(delta)

static func action_clip(effect: Dictionary, actor: Dictionary) -> String:
	if str(actor.get("type", "")) != "tharokh": return ""
	return preload("res://scripts/dragon_presentation.gd").clip(effect, actor)

static func uses_attack(effect: Dictionary, actor: Dictionary) -> bool:
	return action_clip(effect, actor) in ["claw", "faultline", "breath"]

static func attack_frames(effect: Dictionary) -> int:
	return 66 if str(effect.get("action_type", "")) == "terrain_burst" else ATTACK_FRAMES

static func attack_pose_phase(progress: float, contact: float) -> float:
	# The rake/stamp reaches authored contact at 0.55. Remap it to the
	# existing resolved effect boundary; presentation never applies damage.
	var boundary: float = clampf(contact, 0.01, 0.99)
	var keys := PackedVector2Array([Vector2(0, 0), Vector2(boundary * 0.75, 0.32),
		Vector2(boundary * 0.88, 0.42), Vector2(boundary, 0.55),
		Vector2(lerpf(boundary, 1.0, 0.32), 0.65), Vector2(1, 1)])
	for index: int in range(1, keys.size()):
		if progress <= keys[index].x:
			return lerpf(keys[index - 1].y, keys[index].y,
				inverse_lerp(keys[index - 1].x, keys[index].x, clampf(progress, 0.0, 1.0)))
	return 1.0

func present(motion: Dictionary, reduce: bool, enabled: bool = true) -> void:
	active = enabled
	reduced_motion = reduce
	_sync_body_fx(reduce, enabled and str(motion.get("clip", "")) != "death")
	if ReactionPlayback.present(self, motion):
		return
	var delta: Vector2i = motion.get("direction", Vector2i.ZERO)
	if delta != Vector2i.ZERO:
		var direction: Dictionary = direction_for_delta(delta)
		facing = direction["facing"]
		mirrored = bool(direction["mirrored"])
	if not active:
		# Hidden actors retain their facing but pause animation; death
		# dissolves the same frozen art without resetting its current pose.
		_apply_pose()
		return
	if str(motion.get("clip", "idle")) == "roar":
		facing = "front"
	# The factor belongs to the painting on screen, so it switches on the same
	# frame as the art; blending it would visibly swell the unturned body.
	board_scale = REAR_BOARD_SCALE if facing == "rear" else 1.0
	var previous_clip: String = clip
	var requested_clip: String = str(motion.get("clip", "idle"))
	clip = str(motion.get("action", "claw")) if requested_clip == "attack" else requested_clip
	phase = float(motion.get("phase", 0.0))
	_front_walk_travel = 0.0
	if clip == "roar":
		clip = "roar"
		phase = clampf(phase, 0.0, 1.0)
	elif clip == "walk":
		if rigs.has(facing) and rigs[facing].layout.has(facing + "_height_ratio"):
			phase = _registered_walk_phase(phase, delta, motion)
		phase = fposmod(phase, 1.0)
	elif clip in ["claw", "faultline", "breath"]:
		if phase >= 1.0:
			clip = "idle"
		else:
			if not bool(motion.get("authored_phase",false)): phase = attack_pose_phase(phase, float(motion.get("contact", 0.42)))
	elif clip == "brace":
		if phase >= 1.0:
			clip = "idle"
	else:
		clip = "idle"
	if clip == "idle" and previous_clip != "idle":
		_idle_seconds = 0.0
	_apply_pose()

func _registered_walk_phase(legacy_phase: float, delta: Vector2i, motion: Dictionary) -> float:
	if motion.has("tile_progress"):
		var source_travel: Vector2 = motion["source_travel"]
		var cycles: int = _fit_walk_travel(source_travel.length() / board_scale)
		return float(motion["tile_progress"]) * cycles
	# Legacy previews submit a distance phase without a resolved tile segment.
	var board: Node = get_parent()
	if delta == Vector2i.ZERO or not is_instance_valid(board) or not board.has_method("source_pixel_scale_for_type"):
		return legacy_phase
	var start: Vector2 = board.call("_tile_center", Vector2i.ZERO)
	var finish: Vector2 = board.call("_tile_center", delta.sign())
	var scale: float = board.call("source_pixel_scale_for_type", "tharokh")
	var tile_distance: float = start.distance_to(finish) / maxf(scale * board_scale, 0.001)
	if tile_distance <= 0.0:
		return legacy_phase
	_fit_walk_travel(tile_distance)
	return legacy_phase * walk_cycle_distance() / (board_scale * _front_walk_travel)

func _fit_walk_travel(tile_distance: float) -> int:
	var cycle: Dictionary = Motion.walk_cycle_info(rigs[facing].get("layout"), facing)
	var cycles_per_tile: int = maxi(1, ceili(tile_distance / (cycle["travel_per_cycle"] as Vector2).length()))
	_front_walk_travel = tile_distance / cycles_per_tile
	return cycles_per_tile

func _process(delta: float) -> void:
	if not active or not is_instance_valid(viewport):
		return
	if get_parent() is CanvasItem and not (get_parent() as CanvasItem).is_visible_in_tree():
		return
	if clip == "idle" and not reduced_motion:
		_idle_seconds = fposmod(_idle_seconds + delta, IDLE_CYCLE_SECONDS)
		_apply_pose()

func _apply_pose() -> void:
	if rigs.is_empty():
		return
	var shown_clip: String = "death" if clip == "death" else "rest" if reduced_motion and clip != "roar" else clip
	var shown_phase: float = 1.0 if clip == "death" and reduced_motion else 0.0 if reduced_motion and clip != "roar" else _idle_seconds / IDLE_CYCLE_SECONDS if clip == "idle" else phase
	var signature: Array = [facing, mirrored, shown_clip, shown_phase, reduced_motion, _front_walk_travel]
	if signature == _pose_signature:
		return
	_pose_signature = signature
	for view: String in rigs:
		var rig: Node2D = rigs[view]
		rig.visible = view == facing
		if rig.visible:
			rig.position = Vector2(383, 128) if mirrored else SOURCE_OFFSET
			rig.scale = Vector2(-1, 1) if mirrored else Vector2.ONE
			if shown_clip == "roar":
				rig.call("_apply_sampled_pose", Motion.sample_pose("roar", shown_phase, rig.get("layout"), facing, reduced_motion), true)
			elif shown_clip == "walk" and _front_walk_travel > 0.0:
				rig.call("_apply_sampled_pose", Motion.sample_pose("walk", shown_phase, rig.get("layout"), facing,
					reduced_motion, Motion.ROAR_CLAMPS, _front_walk_travel))
			else:
				ReactionPlayback.apply_pose(rig, shown_clip, shown_phase, reduced_motion)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func texture() -> Texture2D:
	return viewport.get_texture() if viewport != null else null

func snapshot() -> Dictionary:
	return {"art": "tharokh_cutout_v01", "facing": facing, "mirrored": mirrored,
		"board_scale": board_scale,
		"clip": "death" if clip == "death" else "rest" if reduced_motion and clip != "roar" else clip,
		"phase": 1.0 if clip == "death" and reduced_motion else 0.0 if reduced_motion and clip != "roar" else _idle_seconds / IDLE_CYCLE_SECONDS if clip == "idle" else phase,
		"active": active, "rig_count": rigs.size(),
		"texture_id": texture().get_instance_id() if texture() != null else 0}
