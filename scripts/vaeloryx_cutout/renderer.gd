extends "res://scripts/dragon_body_fx/renderer.gd"

const ActorPresentation = preload("res://scripts/actor_presentation.gd")
const Data = preload("res://scripts/game_data.gd")
const ReactionPlayback = preload("res://scripts/cutout_reaction_playback.gd")

## A persistent 512px canvas per Vaeloryx, with independently loaded painted
## front/rear rigs. Logical 2x2 occupancy remains entirely with the board.
const Strike = preload("strike.gd")
const Rig = preload("res://scripts/vaeloryx_cutout/rig.gd")
const Motion = preload("res://scripts/vaeloryx_cutout/motion.gd")
const EnemyFacing = preload("res://scripts/enemy_cutout_facing.gd")
const REST_PATH: String = "res://assets/units/vaeloryx_cutout/front/rest.png"
const SOURCE_SIZE := Vector2(255, 255)
const SOURCE_OFFSET := Vector2(128, 128)
const CANVAS_SIZE := Vector2i(512, 512)
const FRONT_MAX_TRAVEL_PER_CYCLE: float = 40.0
const WALK_CYCLE_SECONDS: float = 0.70
const WALK_CADENCE_ART_SCALE: float = 1.82
const WALK_FRAME_SECONDS: float = 1.0 / 60.0
const IDLE_CYCLE_SECONDS: float = 2.0
const ATTACK_FRAME_SECONDS: float = 1.0 / 60.0
const DIVE_FRAMES: int = 48
const WIND_FRAMES: int = 60
const GUARD_SECONDS: float = 0.48
const UTILITY_SECONDS: float = 0.80
const AREA_PRESENTATION_SECONDS: float = 1.10

var viewport: SubViewport
var rigs: Dictionary = {}
var facing: String = "front"
var mirrored: bool = false
var clip: String = "idle"
var phase: float = 0.0
var reduced_motion: bool = false
var active: bool = true
var _walk_travel: Vector2 = Vector2.ZERO
var _idle_seconds: float = 0.0
var _pose_signature: Array = []

func _ready() -> void:
	viewport = SubViewport.new()
	viewport.name = "VaeloryxCanvas"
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
			push_error("Vaeloryx cutout could not load: " + str(rig.load_errors))
		rigs[view] = rig
	_apply_pose()
	_mount_body_fx("vaeloryx")

static func walk_cycle_distance() -> float:
	# Keep the established tile clock while walk_motion fits the paws to
	# actual travel in the resized canvas.
	var authored_distance: float = (Motion.walk_cycle_info({}, "front")["travel_per_cycle"] as Vector2).length()
	var draw_scale: float = float(Data.enemies()["vaeloryx"]["art_scale"])
	return authored_distance * WALK_CADENCE_ART_SCALE / draw_scale

static func walk_segment_frames(source_distance: float) -> int:
	return maxi(1, roundi(source_distance / walk_cycle_distance() * WALK_CYCLE_SECONDS / WALK_FRAME_SECONDS))

static func walk_motion(delta: Vector2i, _old_phase: float, tile_progress: float, tile_travel: Vector2) -> Dictionary:
	var orientation: Dictionary = direction_for_delta(delta)
	var cycle_limit: float = FRONT_MAX_TRAVEL_PER_CYCLE
	if orientation["facing"] == "rear":
		var data: RefCounted = Rig.RigData.load_source(Rig.DRAGON_BASE.path_join("rear.json"))
		cycle_limit = float(data.layout["rear_travel_limit"])
		# The scheduler carries neutral front units for cadence. Convert only
		# the gait displacement to the active rear canvas's source pixels.
		tile_travel /= ActorPresentation.facing_scale_ratio("vaeloryx", "rear")
	if orientation["mirrored"]:
		tile_travel.x = -tile_travel.x
	var cycles: int = maxi(1, ceili(tile_travel.length() / cycle_limit))
	return {"clip": "walk", "direction": delta, "phase": tile_progress * cycles, "source_travel": tile_travel / cycles}

static func direction_for_delta(delta: Vector2i) -> Dictionary:
	return EnemyFacing.direction_for_delta(delta)

static func action_for_effect(effect: Dictionary, actor: Dictionary) -> String:
	if str(actor.get("type", "")) != "vaeloryx": return ""
	return preload("res://scripts/dragon_presentation.gd").clip(effect, actor)

static func uses_attack(effect: Dictionary, actor: Dictionary) -> bool:
	return action_for_effect(effect, actor) in ["dive", "gale", "pull"]

static func attack_frame_count(effect: Dictionary, actor: Dictionary) -> int:
	return DIVE_FRAMES if action_for_effect(effect, actor) == "dive" else WIND_FRAMES

static func effect_direction(effect: Dictionary, actor: Dictionary, player_tile: Vector2i) -> Vector2i:
	return preload("res://scripts/dragon_presentation.gd").direction(effect, actor, player_tile)

static func attack_pose_phase(progress: float, contact: float, authored_contact: float = Motion.CONTACT) -> float:
	var t: float = clampf(progress, 0.0, 1.0)
	var boundary: float = clampf(contact, 0.01, 0.99)
	if t <= boundary:
		return authored_contact * t / boundary
	return lerpf(authored_contact, 1.0, (t - boundary) / (1.0 - boundary))

func strike_samples(_actor: Dictionary, _effect: Dictionary, delta: Vector2i,
		settings: Dictionary, contact: float) -> Array[Dictionary]:
	var orientation: Dictionary = direction_for_delta(delta)
	var rig: Node2D = rigs.get(orientation["facing"])
	if rig == null:
		var empty: Array[Dictionary]
		return empty
	return Strike.samples(rig.get("layout"), orientation, settings, contact, attack_pose_phase)

func present(motion: Dictionary, reduce: bool, enabled: bool = true) -> void:
	active = enabled
	reduced_motion = reduce
	_sync_body_fx(reduce, enabled and str(motion.get("clip", "")) != "death")
	var current_rig: Node2D = rigs.get(facing)
	if str(motion.get("clip", "")) == "death" and current_rig != null and Motion.is_grounded(current_rig.get("layout")):
		# The board dissolve uses the last submitted grounded pose.
		clip = "death"
		phase = float(motion.get("phase", 0.0))
		return
	if ReactionPlayback.present(self, motion):
		return
	# Death receives no idle direction and freezes its current facing and pose.
	var delta: Vector2i = motion.get("direction", Vector2i.ZERO)
	if delta != Vector2i.ZERO:
		var direction: Dictionary = direction_for_delta(delta)
		facing = str(direction["facing"])
		mirrored = bool(direction["mirrored"])
	if not active:
		_apply_pose()
		return
	if str(motion.get("clip", "idle")) == "roar":
		facing = "front"
	var previous_clip: String = clip
	clip = str(motion.get("clip", "idle"))
	_walk_travel = motion.get("source_travel", Vector2.ZERO)
	phase = float(motion.get("phase", 0.0))
	if clip == "roar":
		clip = "roar"
		phase = clampf(phase, 0.0, 1.0)
	elif clip == "walk":
		phase = fposmod(phase, 1.0)
	elif clip == "attack" and (phase < 1.0 or motion.get("action") == "guard"):
		clip = str(motion.get("action", "dive"))
		if clip not in ["dive", "gale", "pull", "guard"]:
			clip = "idle"
		elif not bool(motion.get("authored_phase", false)):
			phase = _action_phase(clip, phase, float(motion.get("contact", 0.42)))
	else:
		clip = "idle"
	if clip == "idle" and previous_clip != "idle":
		_idle_seconds = 0.0
	_apply_pose()

func _action_phase(action: String, progress: float, contact: float) -> float:
	if action == "guard":
		return minf(progress * UTILITY_SECONDS / GUARD_SECONDS, 1.0)
	if action in ["gale", "pull"]:
		# The shared area clock owns the wind ribbon and result. The pose
		# reaches its own rest at one second, then holds through that clock.
		var pose_end: float = float(WIND_FRAMES) * ATTACK_FRAME_SECONDS / AREA_PRESENTATION_SECONDS
		var phase_contact: float = contact / pose_end
		return attack_pose_phase(progress / pose_end, phase_contact, Motion.Grounded.WIND_CONTACT)
	return attack_pose_phase(progress, contact)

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
			elif shown_clip == "walk" and Motion.is_grounded(rig.get("layout")):
				rig.call("_apply_sampled_pose", Motion.sample_pose("walk", shown_phase, rig.get("layout"),
					facing, false, Motion.ROAR_CLAMPS, _walk_travel), true)
			else:
				ReactionPlayback.apply_pose(rig, shown_clip, shown_phase, reduced_motion)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func texture() -> Texture2D:
	return viewport.get_texture() if viewport != null else null

func snapshot() -> Dictionary:
	return {"art": "vaeloryx_cutout_v01", "facing": facing, "mirrored": mirrored,
		"clip": "death" if clip == "death" else "rest" if reduced_motion and clip != "roar" else clip,
		"phase": 1.0 if clip == "death" and reduced_motion else 0.0 if reduced_motion and clip != "roar" else _idle_seconds / IDLE_CYCLE_SECONDS if clip == "idle" else phase,
		"travel_per_cycle": _walk_travel.length(),
		"active": active, "rig_count": rigs.size(), "texture_id": texture().get_instance_id() if texture() != null else 0}
