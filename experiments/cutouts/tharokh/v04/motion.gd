extends RefCounted

## Tharokh: four planted claw contacts, a rock-heavy crawl, a foreclaw rake,
## a four-foot brace and an earth-release stamp. All coordinates are source pixels.
const STANCE: float = 0.76
const STRIDE: float = 60.0
const AUTHORED_FRONT_STRIDE: float = 36.0
const LEGS = ["fore_near", "fore_far", "hind_near", "hind_far"]
const FOOT_PHASES: Dictionary = {"fore_near": 0.0, "hind_far": 0.25, "fore_far": 0.5, "hind_near": 0.75}

# Per-channel joint-budget clamps; absent fields retain the director's values.
const REAR_LEGS = {"fore_near": "fore_far", "fore_far": "fore_near", "hind_near": "hind_far", "hind_far": "hind_near"}
const ROAR_CLAMPS: Dictionary = {"back_px": 1.0, "down_px": 1.0}

static func sample_pose(clip: String, phase: float, layout: Dictionary, facing: String, reduced_motion: bool = false, roar_clamps: Dictionary = ROAR_CLAMPS, walk_travel: float = 0.0) -> Dictionary:
	var pose: Dictionary = {}
	for name: String in layout["joints"]:
		pose[name] = {"position": _point(layout, name) - _point(layout, _parent(layout, name)),
			"rotation": 0.0, "scale": Vector2.ONE, "skew": 0.0}
	var t: float = clampf(phase, 0.0, 1.0)
	var body_ratio: float = _body_ratio(layout, facing)
	var registered_rear: bool = facing == "rear" and layout.has("rear_height_ratio")
	var striking_leg: String = "fore_far" if registered_rear else "fore_near"
	var strike_ratio: float = body_ratio
	if registered_rear:
		# Match the front reach to the shorter far-side projection revealed by the turn.
		strike_ratio *= float(layout["rear_fore_reach_ratio"])
	var direction: Vector2 = walk_cycle_info(layout, facing)["direction"]
	if clip == "idle":
		# One rigid bob only. Every leg and the resting tail keep their bind
		# transforms; rock plates, wings and head never shimmer independently.
		var bob := Vector2(0.0, -1.2 * body_ratio * (0.5 - 0.5 * cos(TAU * t)))
		pose["torso"]["position"] += bob
		for leg: String in LEGS:
			pose["upper_" + leg]["position"] -= bob
		pose["tail_base"]["position"] -= bob
		return pose
	if clip == "rest":
		return pose
	var prep: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.32,1),Vector2(0.42,1),Vector2(0.55,0),Vector2(1,0)]))
	var hit: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.42,0),Vector2(0.55,1),Vector2(0.65,1),Vector2(1,0)]))
	var rake_target: Vector2 = _point(layout, "claw_" + striking_leg)
	var rake_angle: float = 0.0
	if clip == "roar":
		var gather: float = _curve(t, PackedVector2Array([Vector2(0, 0), Vector2(0.21, 1), Vector2(0.27, 0), Vector2(1, 0)]))
		var roar: float = _curve(t, PackedVector2Array([Vector2(0, 0), Vector2(0.21, 0), Vector2(0.27, 1), Vector2(0.79, 1), Vector2(1, 0)]))
		var roar_sign: float = (-1.0 if facing == "rear" else 1.0)
		var torso_move := Vector2(roar_sign * (float(roar_clamps.get("back_px", 1.5)) * float(roar_clamps.get("gather_scale", 1.0)) * gather - float(roar_clamps.get("forward_px", 1.0)) * roar), float(roar_clamps.get("down_px", 2.0)) * float(roar_clamps.get("gather_scale", 1.0)) * gather - float(roar_clamps.get("up_px", 4.0)) * roar)
		pose["torso"]["position"] += torso_move
		pose["neck"]["rotation"] = roar_sign * (-0.10 * gather + 0.30 * roar + _roar_tremble(t, reduced_motion))
		pose["head"]["rotation"] = roar_sign * 0.12 * roar
		# The grounded earth dragon roars with neck and body; his wings stay
		# folded, as in every other Tharokh clip.
		# The tail is attached to the chest; retain its local bind transform.
		for bone: String in roar_clamps:
			if pose.has(bone):
				pose[bone]["rotation"] *= float(roar_clamps[bone])
	elif clip == "walk":
		pose["torso"]["position"] += Vector2(0, -1.7 * (0.5 - 0.5 * cos(TAU * t * 4.0)))
		pose["tail_tip"]["rotation"] = 0.028 * sin(TAU * t)
	elif clip == "claw":
		# Load the three supporting limbs, draw back the near foreclaw, then
		# rake forward and across. The claw is rigid and has no weapon transform.
		pose["torso"]["position"] += direction * (-5.0 * prep + 7.0 * hit) + Vector2(0, 2.5 * hit)
		rake_target += -direction * 7.0 * prep + Vector2(0, -28.0 * prep)
		rake_target += direction * 29.0 * hit + Vector2(0, -10.0 * hit)
		rake_angle = (0.22 * prep - 0.14 * hit) * (-1.0 if facing == "rear" else 1.0)
	elif clip == "brace":
		# Claws stay grounded while the whole chest deliberately loads the floor
		# and rises at the terrain-creation release. No decorative wing flapping.
		pose["torso"]["position"] += Vector2(0, 5.0 * prep - 1.8 * hit)
	elif clip == "faultline":
		pose["torso"]["position"] += -direction * 2.5 * prep + Vector2(0, -2.5 * prep + 5.0 * hit)
		rake_target += Vector2(0, -19.0 * prep)
	elif clip == "breath":
		# Four planted claws load the chest; the rigid head extends along the
		# held lane while earth fragments leave its maw. No walking foot slide.
		pose["torso"]["position"] += -direction*3.0*prep+Vector2(0,3.0*hit)
		pose["neck"]["position"] += -direction*4.0*prep+direction*9.0*hit
		pose["head"]["position"] += -direction*2.0*prep+direction*7.0*hit
		pose["head"]["rotation"] = (0.08 if facing == "front" else -0.08)*prep
	elif clip == "hit":
		# Rock-heavy recoil is restrained; the planted claws absorb the load.
		var impact: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.15,1),Vector2(0.37,0.75),Vector2(1,0)]))
		pose["torso"]["position"] += (-direction * 2.7 + Vector2(0, 1.6)) * impact
		pose["head"]["rotation"] = (0.025 if facing == "front" else -0.025) * impact
	elif clip == "death":
		# The armored trunk loses its support in one heavy, irreversible settle.
		var buckle: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.20,0.12),Vector2(0.68,1),Vector2(1,1)]))
		var settle: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.36,0),Vector2(0.86,1),Vector2(1,1)]))
		pose["torso"]["position"] += Vector2(0, 12.0) * buckle
		pose["neck"]["rotation"] = (-0.06 if facing == "front" else 0.06) * settle
		pose["head"]["rotation"] = (-0.035 if facing == "front" else 0.035) * settle
	if (layout.has("front_height_ratio") and facing == "front") or registered_rear:
		# Retarget projected translation to the painted height. Keep the mace
		# at its registered floor point while the proximal tail skin follows the chest.
		for joint: String in ["torso", "neck", "head"]:
			var bind: Vector2 = _point(layout, joint) - _point(layout, _parent(layout, joint))
			pose[joint]["position"] = bind.lerp(pose[joint]["position"], body_ratio)
		# The rear tail's socket moves with the rump. Only the weighted tail
		# skin spans that movement and the independently planted mace.
		var planted_tail_joint: String = "tail_tip" if registered_rear else "tail_base"
		pose[planted_tail_joint]["position"] -= Vector2(pose["torso"]["position"]) - (_point(layout, "torso") - _point(layout, "root"))
		pose["tail_tip"]["rotation"] = 0.0
		rake_target = _point(layout, "claw_" + striking_leg).lerp(rake_target, strike_ratio)
	for leg: String in LEGS:
		var target: Vector2 = _point(layout, "claw_" + leg)
		var lift: float = 0.0
		var angle: float = 0.0
		if clip == "walk":
			var state: Dictionary = walk_foot_state(t, "claw_" + leg, layout, facing, walk_travel)
			target = state["target"]
			lift = float(state["lift_px"])
		elif leg == striking_leg and clip in ["claw", "faultline"]:
			target = rake_target
			lift = (28.0 if clip == "claw" else 19.0) * prep * strike_ratio
			angle = rake_angle
		_solve_leg(pose, layout, leg, target, lift, angle, direction)
	return pose

static func _body_ratio(layout: Dictionary, facing: String) -> float:
	return float(layout.get(facing + "_height_ratio", 1.0))

static func walk_cycle_info(layout: Dictionary, facing: String) -> Dictionary:
	var direction: Vector2 = (Vector2(1, -0.5) if facing == "rear" else Vector2(-1, 0.5)).normalized()
	var stride: float = AUTHORED_FRONT_STRIDE * _body_ratio(layout, facing) if layout.has(facing + "_height_ratio") else STRIDE
	return {"direction": direction, "stride_px": stride, "stance_fraction": STANCE,
		"travel_per_cycle": direction * stride / STANCE, "foot_lift_px": 6.0 * _body_ratio(layout, facing)}

static func walk_foot_state(phase: float, foot: String, layout: Dictionary, facing: String, walk_travel: float = 0.0) -> Dictionary:
	var leg: String = foot.trim_prefix("claw_")
	var cycle: Dictionary = walk_cycle_info(layout, facing)
	if layout.has(facing + "_height_ratio"):
		var phased_leg: String = REAR_LEGS[leg] if facing == "rear" else leg
		return _registered_walk_foot(phase, phased_leg, foot, layout, cycle, walk_travel)
	var stride: float = cycle["stride_px"]
	var t: float = fposmod(phase + float(FOOT_PHASES[leg]), 1.0)
	var contact: bool = t <= STANCE
	var distance: float = stride * (0.5 - t / STANCE)
	var lift: float = 0.0
	if not contact:
		var u: float = (t - STANCE) / (1.0 - STANCE)
		var tangent: float = -stride * (1.0 - STANCE) / STANCE
		distance = lerpf(-stride * 0.5, stride * 0.5, u*u*(3.0-2.0*u)) + tangent*(2.0*u*u*u-3.0*u*u+u)
		lift = float(cycle["foot_lift_px"]) * pow(sin(PI * u), 1.5)
	var direction: Vector2 = cycle["direction"]
	var ground: Vector2 = _sole(layout, foot) + direction * distance
	return {"target": _point(layout, foot) + direction * distance - Vector2(0, lift),
		"ground_contact": ground, "contact": contact, "cycle_phase": t, "lift_px": lift, "angle": 0.0}

static func _registered_walk_foot(phase: float, leg: String, foot: String, layout: Dictionary, cycle: Dictionary, walk_travel: float) -> Dictionary:
	# Keep the inherited quarter-cycle order and 76% support. In each swing,
	# the claw moves between two fixed world contacts one cycle apart. At the
	# seam all four claws coincide with their bind pose, including at a stop.
	phase = fposmod(phase, 1.0)
	var offset: float = float(FOOT_PHASES[leg])
	var swing_start: float = STANCE - offset
	var swing_end: float = 1.0 - offset
	var u: float = clampf(inverse_lerp(swing_start, swing_end, phase), 0.0, 1.0)
	var travel: float = walk_travel if walk_travel > 0.0 else (cycle["travel_per_cycle"] as Vector2).length()
	var direction: Vector2 = cycle["direction"]
	var shift: Vector2 = direction * (travel * (smoothstep(0.0, 1.0, u) - phase))
	var contact: bool = u <= 0.0 or u >= 1.0
	var lift: float = 0.0 if contact else float(cycle["foot_lift_px"]) * pow(sin(PI * u), 1.5)
	return {"target": _point(layout, foot) + shift - Vector2(0, lift),
		"ground_contact": _sole(layout, foot) + shift, "contact": contact,
		"cycle_phase": fposmod(phase + offset, 1.0), "lift_px": lift, "angle": 0.0}

static func _solve_leg(pose: Dictionary, layout: Dictionary, leg: String, target: Vector2, lift: float, angle: float, direction: Vector2) -> void:
	var upper: String = "upper_" + leg
	var lower: String = "lower_" + leg
	var claw: String = "claw_" + leg
	var hip_bind: Vector2 = _point(layout, upper)
	var knee_bind: Vector2 = _point(layout, lower)
	var foot_bind: Vector2 = _point(layout, claw)
	var parent: Transform2D = _world(pose, layout, _parent(layout, upper))
	var hip: Vector2 = _world(pose, layout, upper).origin
	var knee: Vector2 = knee_bind + (hip - hip_bind) * 0.55 + (target - foot_bind) * 0.45
	# Elbows fold back beneath the chest; hocks fold forward under the haunch.
	knee += direction * lift * (-0.14 if leg.begins_with("fore") else 0.12)
	if layout.has("front_height_ratio") or layout.has("rear_height_ratio"):
		# Preserve the projected bend side as shortened limbs reach or load.
		var bind_axis: Vector2 = (foot_bind - hip_bind).normalized()
		var axis: Vector2 = (target - hip).normalized()
		var bind_bend: float = (knee_bind - hip_bind).dot(bind_axis.orthogonal())
		var bend: float = (knee - hip).dot(axis.orthogonal())
		if bend * bind_bend < bind_bend * bind_bend:
			knee += axis.orthogonal() * (bind_bend - bend)
	var first: Transform2D = _segment(knee_bind - hip_bind, knee - hip, hip)
	var second: Transform2D = _segment(foot_bind - knee_bind, target - knee, knee)
	_store(pose, upper, parent.affine_inverse() * first)
	_store(pose, lower, first.affine_inverse() * second)
	_store(pose, claw, second.affine_inverse() * Transform2D(angle, target))

static func _segment(original: Vector2, projected: Vector2, origin: Vector2) -> Transform2D:
	var a: Vector2 = original.normalized()
	var b: Vector2 = projected.normalized()
	# Preserve perpendicular paint width while accounting for projected length.
	var value: Transform2D = Transform2D(projected / original.length(), b.orthogonal(), Vector2.ZERO) * Transform2D(a, a.orthogonal(), Vector2.ZERO).affine_inverse()
	value.origin = origin
	return value

static func _store(pose: Dictionary, name: String, value: Transform2D) -> void:
	pose[name] = {"position": value.origin, "rotation": value.get_rotation(), "scale": value.get_scale(), "skew": value.get_skew()}

static func _point(layout: Dictionary, name: String) -> Vector2:
	if name.is_empty():
		return Vector2.ZERO
	var point: Array = layout["joints"][name]["position"]
	return Vector2(float(point[0]), float(point[1]))

static func _sole(layout: Dictionary, foot: String) -> Vector2:
	var point: Array = layout["landmarks"]["sole_" + foot.trim_prefix("claw_")]
	return Vector2(float(point[0]), float(point[1]))

static func _parent(layout: Dictionary, name: String) -> String:
	var parent: Variant = layout["joints"][name]["parent"]
	return "" if parent == null else str(parent)

static func _world(pose: Dictionary, layout: Dictionary, name: String) -> Transform2D:
	if name.is_empty():
		return Transform2D.IDENTITY
	var p: Dictionary = pose[name]
	return _world(pose, layout, _parent(layout, name)) * Transform2D(float(p["rotation"]), Vector2(p["scale"]), float(p["skew"]), Vector2(p["position"]))

static func _curve(t: float, keys: PackedVector2Array) -> float:
	for index: int in range(1, keys.size()):
		if t <= keys[index].x:
			var u: float = inverse_lerp(keys[index - 1].x, keys[index].x, t)
			return lerpf(keys[index - 1].y, keys[index].y, u*u*(3.0-2.0*u))
	return keys[-1].y

# The hold tremble is measured from the unchanged 0.40 s audio cue, not frames.
static func _roar_tremble(t: float, reduced_motion: bool) -> float:
	if reduced_motion or t < 0.27 or t > 0.79:
		return 0.0
	var seconds_since_cue: float = t * 1.90 - 0.40
	var fade: float = 1.0 - inverse_lerp(0.27, 0.79, t)
	return 0.02 * sin(TAU * 14.0 * seconds_since_cue) * fade
