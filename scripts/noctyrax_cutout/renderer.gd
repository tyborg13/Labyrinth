extends "res://scripts/dragon_body_fx/renderer.gd"

const ReactionPlayback = preload("res://scripts/cutout_reaction_playback.gd")
const EnemyData = preload("res://scripts/game_data.gd")

## One persistent canvas per Noctyrax, shared by retained board layers and echoes.
const Rig = preload("res://scripts/noctyrax_cutout/rig.gd")
const EnemyFacing = preload("res://scripts/enemy_cutout_facing.gd")
const Motion = preload("res://scripts/noctyrax_cutout/motion.gd")
const REST_PATH: String = "res://assets/units/noctyrax_cutout/front/rest.png"
const SOURCE_SIZE := Vector2(255, 255)
const SOURCE_OFFSET := Vector2(128, 128)
const CANVAS_SIZE := Vector2i(512, 512)
# Preserve the approved ground pace from the 1.86 draw scale. The pose
# still fits whole cycles to each tile at the current draw scale.
const WALK_TIMING_ART_SCALE: float = 1.86
const WALK_CYCLE_SECONDS: float = 0.68
const WALK_FRAME_SECONDS: float = 1.0 / 60.0
const IDLE_CYCLE_SECONDS: float = 2.4
const ATTACK_FRAME_SECONDS: float = 1.0 / 60.0

var viewport: SubViewport
var rigs: Dictionary = {}
var facing: String = "front"
var mirrored: bool = false
var clip: String = "idle"
var phase: float = 0.0
var reduced_motion: bool = false
var active: bool = true
var _idle_seconds: float = 0.0
var _pose_signature: Array = []
var _walk_travel: float = 0.0

func _ready() -> void:
	viewport = SubViewport.new()
	viewport.name = "NoctyraxCanvas"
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
			push_error("Noctyrax cutout could not load: " + str(rig.load_errors))
		rigs[view] = rig
	_apply_pose()
	_mount_body_fx("noctyrax")

static func walk_cycle_distance() -> float:
	var stride: float = (Motion.walk_cycle_info({}, "front")["travel_per_cycle"] as Vector2).length()
	return stride * WALK_TIMING_ART_SCALE / float(EnemyData.enemy_property("noctyrax", "art_scale", WALK_TIMING_ART_SCALE))

static func walk_segment_frames(source_distance: float) -> int:
	return maxi(1, roundi(source_distance / walk_cycle_distance() * WALK_CYCLE_SECONDS / WALK_FRAME_SECONDS))

static func direction_for_delta(delta: Vector2i) -> Dictionary:
	return EnemyFacing.direction_for_delta(delta)

static func clip_for_effect(effect: Dictionary) -> String:
	var result: String = preload("res://scripts/dragon_presentation.gd").clip(effect, {"type":"noctyrax"})
	return "idle" if result.is_empty() else result

static func uses_attack(effect: Dictionary, actor: Dictionary) -> bool:
	return str(actor.get("type", "")) == "noctyrax" and clip_for_effect(effect) != "idle"

static func action_frames(effect: Dictionary, reduce: bool) -> int:
	if reduce:
		return 1
	return int({"claw": 66, "breath": 72, "coil": 72, "eclipse": 96}.get(clip_for_effect(effect), 66))

static func attack_pose_phase(progress: float, contact: float) -> float:
	# Each dragon action releases at authored phase 0.5. The existing result
	# boundary still owns damage, statuses, pull, terrain and eclipse changes.
	var boundary: float = clampf(contact, 0.01, 0.99)
	return 0.5 * progress / boundary if progress <= boundary else 0.5 + 0.5 * (progress - boundary) / (1.0 - boundary)

static func breath_pose_phase(progress: float) -> float:
	# Shadow projectiles leave at 18% and hit at 66%. Aim the maw at launch,
	# hold through travel, and recover only after the existing impact boundary.
	var keys := PackedVector2Array([Vector2(0,0),Vector2(0.12,0.30),Vector2(0.18,0.50),Vector2(0.66,0.63),Vector2(1,1)])
	for index: int in range(1,keys.size()):
		if progress <= keys[index].x:
			return lerpf(keys[index-1].y,keys[index].y,inverse_lerp(keys[index-1].x,keys[index].x,progress))
	return 1.0

func maw_canvas_position() -> Vector2:
	var rig: Node2D = rigs.get(facing) as Node2D
	if rig == null: return SOURCE_OFFSET+Vector2(127,100)
	var head: Node2D = rig.get("bones")["head"]
	var muzzle: Vector2 = Vector2(11,17) if facing == "rear" else Vector2(-23,20)
	var layout: Dictionary = rig.get("layout")
	var landmarks: Dictionary = layout.get("landmarks", {})
	if landmarks.has("muzzle"):
		var point: Array = landmarks["muzzle"]
		var bind: Array = layout["joints"]["head"]["position"]
		muzzle = Vector2(float(point[0]) - float(bind[0]), float(point[1]) - float(bind[1]))
	return head.global_transform * muzzle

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
	var previous_clip: String = clip
	clip = str(motion.get("clip", "idle"))
	phase = float(motion.get("phase", 0.0))
	_walk_travel = 0.0
	if clip == "roar":
		clip = "roar"
		phase = clampf(phase, 0.0, 1.0)
	elif clip == "walk":
		phase = _grounded_walk_phase(phase, delta)
		phase = fposmod(phase, 1.0)
	elif clip in ["claw", "breath", "coil", "eclipse"]:
		if phase >= 1.0:
			clip = "idle"
		else:
			if not bool(motion.get("authored_phase",false)): phase = breath_pose_phase(phase) if clip == "breath" else attack_pose_phase(phase, float(motion.get("contact", 0.42)))
	else:
		clip = "idle"
	if clip == "idle" and previous_clip != "idle":
		_idle_seconds = 0.0
	_apply_pose()

func _grounded_walk_phase(legacy_phase: float, delta: Vector2i) -> float:
	# RunScene uses legacy source-distance cycles. Fit complete cycles
	# per tile using the visible rig's own source-pixel scale and reach.
	var board: Node = get_parent()
	if delta == Vector2i.ZERO or not is_instance_valid(board) or not board.has_method("source_pixel_scale_for_type"):
		return legacy_phase
	var start: Vector2 = board.call("_tile_center", Vector2i.ZERO)
	var finish: Vector2 = board.call("_tile_center", delta.sign())
	var scale: float = board.call("source_pixel_scale_for_type", "noctyrax")
	var distance: float = start.distance_to(finish) / maxf(scale, 0.001)
	if distance <= 0.0 or not rigs.has(facing):
		return legacy_phase
	var layout: Dictionary = rigs[facing].get("layout")
	var tile_distance: float = distance / float(layout.get("rear_scale_ratio", 1.0))
	var cycle: Dictionary = Motion.walk_cycle_info(layout, facing)
	var cycles_per_tile: int = maxi(1, ceili(tile_distance / (cycle["travel_per_cycle"] as Vector2).length()))
	_walk_travel = tile_distance / cycles_per_tile
	return legacy_phase * walk_cycle_distance() / (float(layout.get("rear_scale_ratio", 1.0)) * _walk_travel)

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
	var signature: Array = [facing, mirrored, shown_clip, shown_phase, reduced_motion, _walk_travel]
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
			elif shown_clip == "walk" and _walk_travel > 0.0:
				rig.call("_apply_sampled_pose", Motion.sample_pose("walk", shown_phase, rig.get("layout"), facing,
					reduced_motion, Motion.ROAR_CLAMPS, _walk_travel))
			else:
				ReactionPlayback.apply_pose(rig, shown_clip, shown_phase, reduced_motion)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func texture() -> Texture2D:
	return viewport.get_texture() if viewport != null else null

func snapshot() -> Dictionary:
	return {"art": "noctyrax_cutout_v01", "facing": facing, "mirrored": mirrored,
		"clip": "death" if clip == "death" else "rest" if reduced_motion and clip != "roar" else clip,
		"phase": 1.0 if clip == "death" and reduced_motion else 0.0 if reduced_motion and clip != "roar" else _idle_seconds / IDLE_CYCLE_SECONDS if clip == "idle" else phase,
		"active": active, "travel_per_cycle": _walk_travel, "rig_count": rigs.size(),
		"texture_id": texture().get_instance_id() if texture() != null else 0}
