extends "res://scripts/dragon_body_fx/renderer.gd"

const ReactionPlayback = preload("res://scripts/cutout_reaction_playback.gd")

## One persistent canvas per Vyraketh, shared by all retained board layers.
const Rig = preload("res://scripts/vyraketh_cutout/rig.gd")
const EnemyFacing = preload("res://scripts/enemy_cutout_facing.gd")
const Motion = preload("res://scripts/vyraketh_cutout/motion.gd")
const REST_PATH: String = "res://assets/units/vyraketh_cutout/front/rest.png"
const SOURCE_SIZE := Vector2(255, 255)
const SOURCE_OFFSET := Vector2(128, 128)
const CANVAS_SIZE := Vector2i(512, 512)
# Four overlapping support beats carry the crouched 2x2 dragon at its existing
# art scale. Distance, not frame count, drives the source-space stride.
const WALK_CYCLE_SECONDS: float = 0.72
const WALK_FRAME_SECONDS: float = 1.0 / 60.0
const IDLE_CYCLE_SECONDS: float = 2.0
const ATTACK_FRAME_SECONDS: float = 1.0 / 60.0
const ACTION_SECONDS: Dictionary = {"maw":0.85, "kindle":0.68, "crownfire":0.95, "cinderfall":1.0}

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
	viewport.name = "VyrakethCanvas"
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
			push_error("Vyraketh cutout could not load: " + str(rig.load_errors))
		rigs[view] = rig
	_apply_pose()
	_mount_body_fx("vyraketh")

static func walk_cycle_distance() -> float:
	return (Motion.walk_cycle_info({}, "front")["travel_per_cycle"] as Vector2).length()

static func walk_segment_frames(source_distance: float) -> int:
	return maxi(1, roundi(source_distance / walk_cycle_distance() * WALK_CYCLE_SECONDS / WALK_FRAME_SECONDS))

static func direction_for_delta(delta: Vector2i) -> Dictionary:
	return EnemyFacing.direction_for_delta(delta)

static func action_for_effect(effect: Dictionary, actor: Dictionary) -> String:
	if str(actor.get("type", "")) != "vyraketh": return ""
	return preload("res://scripts/dragon_presentation.gd").clip(effect, actor)

static func attack_frame_count(effect: Dictionary, actor: Dictionary) -> int:
	return maxi(1, roundi(float(ACTION_SECONDS.get(action_for_effect(effect, actor), 0.85)) / ATTACK_FRAME_SECONDS))

static func attack_pose_phase(progress: float, contact: float) -> float:
	# Contact is the unchanged RunScene feedback boundary; every dragon action
	# reaches its own authored release pose there, then recovers without results.
	var boundary: float = clampf(contact, 0.01, 0.99)
	return Motion.CONTACT_PHASE * progress / boundary if progress <= boundary else Motion.CONTACT_PHASE + (1.0-Motion.CONTACT_PHASE)*(progress-boundary)/(1.0-boundary)

static func bite_trail_phase(progress: float) -> float:
	if progress < 0.36 or progress >= 0.65:
		return -1.0
	return remap(progress, 0.36, 0.65, 0.0, 1.0)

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
	if str(motion.get("clip", "idle")) == "roar" and delta == Vector2i.ZERO and not motion.has("direction"):
		# Arrival without a direction retains the original front presentation.
		facing = "front"
	var previous_clip: String = clip
	clip = str(motion.get("clip", "idle"))
	phase = float(motion.get("phase", 0.0))
	_walk_travel = 0.0
	if clip == "roar":
		clip = "roar"
		phase = clampf(phase, 0.0, 1.0)
	elif clip == "walk":
		if facing == "front" or (rigs.has("rear") and rigs["rear"].get("layout").has("rear_stride")):
			phase = _registered_walk_phase(phase, delta)
		phase = fposmod(phase, 1.0)
	elif clip == "attack":
		if phase >= 1.0:
			clip = "idle"
		else:
			clip = str(motion.get("action", "maw"))
			if not ACTION_SECONDS.has(clip):
				clip = "idle"
			elif not bool(motion.get("authored_phase", false)):
				phase = attack_pose_phase(phase, float(motion.get("contact", 0.42)))
	else:
		clip = "idle"
	if clip == "idle" and previous_clip != "idle":
		_idle_seconds = 0.0
	_apply_pose()

func _registered_walk_phase(legacy_phase: float, delta: Vector2i) -> float:
	# RunScene's existing clock expresses travel in legacy source-distance
	# cycles. Use the board's projected tile length to fit complete new-front
	# cycles to each tile without changing the combat clock.
	var board: Node = get_parent()
	if delta == Vector2i.ZERO or not is_instance_valid(board) or not board.has_method("source_pixel_scale_for_type"):
		return legacy_phase
	var start: Vector2 = board.call("_tile_center", Vector2i.ZERO)
	var finish: Vector2 = board.call("_tile_center", delta.sign())
	var scale: float = board.call("source_pixel_scale_for_type", "vyraketh")
	var tile_distance: float = start.distance_to(finish) / maxf(scale, 0.001)
	if tile_distance <= 0.0 or not rigs.has(facing):
		return legacy_phase
	var cycle: Dictionary = Motion.walk_cycle_info(rigs[facing].get("layout"), facing)
	var cycles_per_tile: int = maxi(1, ceili(tile_distance / (cycle["travel_per_cycle"] as Vector2).length()))
	_walk_travel = tile_distance / cycles_per_tile
	return legacy_phase * walk_cycle_distance() / _walk_travel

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
					reduced_motion, Motion.ROAR_CLAMPS, _walk_travel), true)
			else:
				ReactionPlayback.apply_pose(rig, shown_clip, shown_phase, reduced_motion)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func texture() -> Texture2D:
	return viewport.get_texture() if viewport != null else null

func snapshot() -> Dictionary:
	return {"art": "vyraketh_cutout_v01", "facing": facing, "mirrored": mirrored,
		"clip": "death" if clip == "death" else "rest" if reduced_motion and clip != "roar" else clip,
		"phase": 1.0 if clip == "death" and reduced_motion else 0.0 if reduced_motion and clip != "roar" else _idle_seconds / IDLE_CYCLE_SECONDS if clip == "idle" else phase,
		"active": active, "travel_per_cycle": _walk_travel, "rig_count": rigs.size(),
		"texture_id": texture().get_instance_id() if texture() != null else 0}
