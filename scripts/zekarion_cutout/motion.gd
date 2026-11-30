extends RefCounted

## Crouched dragon: four supports, aimed neck/maw and broad wing gestures.
## No combat resolution lives here. All positions use registered source pixels.
const STANCE: float = 0.64
const STRIDE: float = 64.0
const FRONT_STRIDE: float = 44.0
const FRONT_SWING_LIFT: float = 7.0
const FRONT_SWING_START: float = (STANCE - 0.5) / 2.0
const FEET: Array = ["claw_near", "claw_far", "foot_near", "foot_far"]

# Per-channel joint-budget clamps; absent fields retain the director's values.
const ROAR_CLAMPS: Dictionary = {"back_px": 1.49, "neck": 0.98, "up_px": 1.45, "wing_near_gather": 0.75}

static func sample_pose(clip: String, phase: float, layout: Dictionary, facing: String, reduced_motion: bool = false, roar_clamps: Dictionary = ROAR_CLAMPS, walk_travel: float = 0.0) -> Dictionary:
	var pose: Dictionary = {}
	for name: String in layout["joints"]:
		pose[name] = {"position": _point(layout, name) - _point(layout, _parent(layout, name)), "rotation": 0.0, "scale": Vector2.ONE, "skew": 0.0}
	var rear: bool = facing == "rear"
	var rear_registered: bool = rear and layout.has("rear_stride_px")
	var strike_bone: String = str(layout["rear_strike_bone"]) if rear_registered else "claw_near"
	var front_ratio: float = _front_ratio(layout, facing)
	var sx: float = -1.0 if rear else 1.0
	var t: float = clampf(phase, 0.0, 1.0)
	if clip == "idle":
		# Lift the complete trunk and its hind-leg roots in one phase, then
		# solve the four grounded supports. Root-bound hips used to split away.
		var body_ratio: float = float(layout["rear_body_ratio"]) if rear_registered else front_ratio
		var bob := Vector2(0, -1.2 * body_ratio * (0.5 - 0.5 * cos(TAU * t)))
		pose["torso"]["position"] += bob
		pose["thigh_near"]["position"] += bob
		pose["thigh_far"]["position"] += bob
		if not rear_registered and not _retargeted_front(layout, facing):
			pose["tail_base"]["position"] += bob
		for foot: String in FEET:
			_solve_leg(pose, layout, foot, _point(layout, foot), 0.0, 0.0, rear, rear_registered or _retargeted_front(layout, facing))
		return pose
	if clip == "rest":
		return pose
	var claw_target: Vector2 = _point(layout, strike_bone)
	var claw_angle: float = 0.0
	if clip == "roar":
		var gather: float = _curve(t, PackedVector2Array([Vector2(0, 0), Vector2(0.21, 1), Vector2(0.27, 0), Vector2(1, 0)]))
		var roar: float = _curve(t, PackedVector2Array([Vector2(0, 0), Vector2(0.21, 0), Vector2(0.27, 1), Vector2(0.79, 1), Vector2(1, 0)]))
		var roar_sign: float = sx
		var torso_move := Vector2(roar_sign * (float(roar_clamps.get("back_px", 1.5)) * float(roar_clamps.get("gather_scale", 1.0)) * gather - float(roar_clamps.get("forward_px", 1.0)) * roar), float(roar_clamps.get("down_px", 2.0)) * float(roar_clamps.get("gather_scale", 1.0)) * gather - float(roar_clamps.get("up_px", 4.0)) * roar)
		pose["torso"]["position"] += torso_move
		pose["neck"]["rotation"] = roar_sign * (-0.10 * gather + 0.30 * roar + _roar_tremble(t, reduced_motion))
		pose["head"]["rotation"] = roar_sign * 0.12 * roar
		pose["jaw"]["rotation"] = -roar_sign * 0.28 * roar
		pose["wing_near"]["rotation"] = 1.0 * (0.06 * float(roar_clamps.get("wing_near_gather", 1.0)) * gather - 0.24 * roar)
		pose["wing_far"]["rotation"] = 1.0 * (-0.05 * gather + 0.23 * roar)
		# Hind roots and the tail are root-bound, as in coordinated idle.
		pose["thigh_near"]["position"] += torso_move
		pose["thigh_far"]["position"] += torso_move
		if not rear_registered and not _retargeted_front(layout, facing):
			pose["tail_base"]["position"] += torso_move
		for bone: String in roar_clamps:
			if pose.has(bone):
				pose[bone]["rotation"] *= float(roar_clamps[bone])
	elif clip == "walk":
		pose["torso"]["position"] += Vector2(0, -2.0 * pow(sin(TAU * t), 2.0))
		pose["neck"]["rotation"] = sx * 0.035 * sin(TAU * t)
		pose["wing_near"]["rotation"] = -0.045 * sin(TAU * t)
		pose["wing_far"]["rotation"] = 0.035 * sin(TAU * t)
		pose["tail_mid"]["rotation"] = sx * 0.035 * sin(TAU * t - 0.4)
	elif clip in ["claw", "breath", "charge", "call"]:
		var prep: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.30,1),Vector2(0.42,1),Vector2(0.55,0),Vector2(1,0)]))
		var release: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.42,0),Vector2(0.55,1),Vector2(0.68,1),Vector2(1,0)]))
		var charge: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.34,1),Vector2(0.55,1),Vector2(1,0)]))
		match clip:
			"claw":
				pose["torso"]["position"] += Vector2(sx*(3.0*prep-4.0*release), -2.0*prep+release)
				claw_target += Vector2(sx*(10.0*prep-26.0*release), -23.0*prep+3.0*release) * float(layout.get("rear_strike_reach_ratio", 1.0))
				claw_angle = sx*(-0.25*prep+0.18*release)
				pose["neck"]["rotation"] = sx*(0.06*prep-0.06*release)
				pose["wing_near"]["rotation"] = -0.10*prep+0.07*release
				pose["wing_far"]["rotation"] = 0.05*prep-0.03*release
			"breath":
				# Coil, then drive the intact maw toward the resolved ranged target.
				pose["torso"]["position"] += Vector2(sx*(2.0*prep-3.0*release), charge)
				pose["neck"]["rotation"] = sx*(0.13*prep-0.18*release)
				pose["jaw"]["rotation"] = sx*(-0.08*prep-0.24*release)
				pose["wing_near"]["rotation"] = -0.08*charge
				pose["wing_far"]["rotation"] = 0.06*charge
			"charge":
				# Skybreak charges overhead while the four supports stay grounded.
				pose["torso"]["position"] += Vector2(0, -4.0*charge)
				pose["neck"]["rotation"] = sx*0.30*charge
				pose["jaw"]["rotation"] = -sx*0.20*release
				pose["wing_near"]["rotation"] = -0.18*charge
				pose["wing_far"]["rotation"] = 0.16*charge
			"call":
				# A distinct wide-wing call, without a strike or body lunge.
				pose["torso"]["position"] += Vector2(0, -2.5*charge)
				pose["neck"]["rotation"] = sx*0.10*charge
				pose["jaw"]["rotation"] = -sx*0.25*release
				pose["wing_near"]["rotation"] = -0.24*charge
				pose["wing_far"]["rotation"] = 0.23*charge
	elif clip == "hit":
		# A fast shoulder recoil transfers into the planted foreclaws, then releases.
		var impact: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.15,1),Vector2(0.34,0.72),Vector2(1,0)]))
		pose["torso"]["position"] += Vector2(sx * 3.8, 1.5) * impact
		pose["neck"]["rotation"] = sx * 0.07 * impact
		pose["wing_near"]["rotation"] = 0.055 * impact
		pose["wing_far"]["rotation"] = -0.045 * impact
	elif clip == "death":
		# The forequarters buckle while all four claws keep their ground contacts.
		# The final bowed neck is held for the existing shadow dissolve.
		var buckle: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.18,0.12),Vector2(0.64,1),Vector2(1,1)]))
		var settle: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.30,0),Vector2(0.86,1),Vector2(1,1)]))
		pose["torso"]["position"] += Vector2(-sx * 3.0, 15.0) * buckle * float(layout.get("rear_collapse_reach_ratio", 1.0))
		pose["neck"]["rotation"] = -sx * (0.13 * buckle + 0.09 * settle)
		pose["head"]["rotation"] = -sx * 0.045 * settle
		pose["wing_near"]["rotation"] = 0.15 * settle
		pose["wing_far"]["rotation"] = -0.11 * settle
	if rear_registered:
		# The body's right and left sides trade near/far labels at the turn.
		var near_rotation: float = pose["wing_near"]["rotation"]
		pose["wing_near"]["rotation"] = -float(pose["wing_far"]["rotation"])
		pose["wing_far"]["rotation"] = -near_rotation
		if layout.get("rear_jaw") == "rides_head":
			pose["jaw"]["rotation"] = 0.0
	for foot: String in FEET:
		var target: Vector2 = claw_target if foot == strike_bone else _point(layout, foot)
		var lift: float = 0.0
		if clip == "walk":
			var state: Dictionary = walk_foot_state(t, foot, layout, facing, walk_travel)
			target = state["target"]
			lift = state["lift_px"]
		_solve_leg(pose, layout, foot, target, lift, claw_angle if foot == strike_bone else 0.0,
			rear, rear_registered or _retargeted_front(layout, facing))
	if _retargeted_front(layout, facing):
		var tail_parent: Transform2D = _world(pose, layout, "tail_mid")
		_store(pose, "tail_tip", tail_parent.affine_inverse() * Transform2D(0.0, _point(layout, "tail_tip")))
	return pose

static func _retargeted_front(layout: Dictionary, facing: String) -> bool:
	return facing == "front" and layout.has("front_height_ratio")

static func _front_ratio(layout: Dictionary, facing: String) -> float:
	return float(layout["front_height_ratio"]) if _retargeted_front(layout, facing) else 1.0

static func walk_cycle_info(layout: Dictionary, facing: String) -> Dictionary:
	var direction: Vector2 = (Vector2(1,-0.5) if facing == "rear" else Vector2(-1,0.5)).normalized()
	var ratio: float = _front_ratio(layout, facing)
	var stride: float = FRONT_STRIDE * ratio if _retargeted_front(layout, facing) else STRIDE
	if facing == "rear" and layout.has("rear_stride_px"):
		stride = float(layout["rear_stride_px"])
		ratio = float(layout["rear_body_ratio"])
	return {"direction": direction, "stride_px": stride, "stance_fraction": STANCE,
		"travel_per_cycle": direction * stride / STANCE, "foot_lift_px": FRONT_SWING_LIFT * ratio}

static func walk_foot_state(phase: float, foot: String, layout: Dictionary, facing: String, walk_travel: float = 0.0) -> Dictionary:
	var info: Dictionary = walk_cycle_info(layout, facing)
	var diagonal: bool = foot in ["claw_far", "foot_near"]
	if _retargeted_front(layout, facing) or (facing == "rear" and layout.has("rear_stride_px")):
		# Opposite corners swing together. Both pairs return to the painted
		# stance at the cycle boundary, with slide-free planted intervals.
		var cycle: float = fposmod(phase, 1.0)
		var start: float = FRONT_SWING_START + (0.5 if diagonal else 0.0)
		var swing: float = clampf((cycle - start) / (1.0 - STANCE), 0.0, 1.0)
		var planted: bool = swing <= 0.0 or swing >= 1.0
		var travel: float = walk_travel if walk_travel > 0.0 else (info["travel_per_cycle"] as Vector2).length()
		var ground: Vector2 = _point(layout, foot) + Vector2(info["direction"]) * (travel * (smoothstep(0.0, 1.0, swing) - cycle))
		var swing_lift: float = 0.0 if planted else float(info["foot_lift_px"]) * pow(sin(PI * swing), 1.5)
		return {"target": ground - Vector2(0, swing_lift), "ground_contact": ground,
			"contact": planted, "cycle_phase": fposmod(cycle - start + STANCE, 1.0), "lift_px": swing_lift, "angle": 0.0}
	var t: float = fposmod(phase+STANCE*0.5+(0.5 if diagonal else 0.0),1.0)
	var contact: bool = t <= STANCE
	var distance: float = STRIDE*(0.5-t/STANCE)
	var lift: float = 0.0
	if not contact:
		var u: float = (t-STANCE)/(1.0-STANCE)
		var tangent: float = -STRIDE*(1.0-STANCE)/STANCE
		distance = lerpf(-STRIDE*0.5,STRIDE*0.5,u*u*(3.0-2.0*u))+tangent*(2.0*u*u*u-3.0*u*u+u)
		lift = 7.0*pow(sin(PI*u),1.5)
	var contact_point: Vector2 = _point(layout,foot)+Vector2(info["direction"])*distance
	return {"target":contact_point-Vector2(0,lift),"ground_contact":contact_point,"contact":contact,"cycle_phase":t,"lift_px":lift,"angle":0.0}

static func _solve_leg(pose: Dictionary, layout: Dictionary, foot: String, target: Vector2, lift: float, angle: float, rear: bool, preserve_bend: bool) -> void:
	var lower: String = _parent(layout,foot)
	var upper: String = _parent(layout,lower)
	var bind_hip: Vector2 = _point(layout,upper)
	var bind_knee: Vector2 = _point(layout,lower)
	var bind_foot: Vector2 = _point(layout,foot)
	var parent: Transform2D = _world(pose,layout,_parent(layout,upper))
	var hip: Vector2 = _world(pose,layout,upper).origin
	var knee: Vector2 = bind_knee+(hip-bind_hip)*0.5+(target-bind_foot)*0.5
	knee += Vector2((-0.20 if rear else 0.20)*lift,-0.18*lift)
	if preserve_bend:
		var normal: Vector2 = (target - hip).normalized().orthogonal()
		var bind_normal: Vector2 = (bind_foot - bind_hip).normalized().orthogonal()
		var bind_bend: float = (bind_knee - bind_hip).dot(bind_normal)
		var projected_bend: float = (knee - hip).dot(normal)
		if projected_bend * bind_bend < bind_bend * bind_bend:
			knee += normal * (bind_bend - projected_bend)
	var upper_world: Transform2D = _segment(bind_knee-bind_hip,knee-hip,hip)
	var lower_world: Transform2D = _segment(bind_foot-bind_knee,target-knee,knee)
	_store(pose,upper,parent.affine_inverse()*upper_world)
	_store(pose,lower,upper_world.affine_inverse()*lower_world)
	_store(pose,foot,lower_world.affine_inverse()*Transform2D(angle,target))

static func _segment(original: Vector2, projected: Vector2, origin: Vector2) -> Transform2D:
	# Axis length can project differently; the perpendicular paint width stays unit.
	var a: Vector2 = original.normalized()
	var b: Vector2 = projected.normalized()
	var transform: Transform2D = Transform2D(projected/original.length(),b.orthogonal(),Vector2.ZERO)*Transform2D(a,a.orthogonal(),Vector2.ZERO).affine_inverse()
	transform.origin = origin
	return transform

static func _store(pose: Dictionary, name: String, transform: Transform2D) -> void:
	pose[name] = {"position":transform.origin,"rotation":transform.get_rotation(),"scale":transform.get_scale(),"skew":transform.get_skew()}

static func _point(layout: Dictionary, name: String) -> Vector2:
	if name.is_empty(): return Vector2.ZERO
	var p: Array = layout["joints"][name]["position"]
	return Vector2(float(p[0]),float(p[1]))

static func _parent(layout: Dictionary, name: String) -> String:
	var parent: Variant = layout["joints"][name]["parent"]
	return "" if parent == null else str(parent)

static func _world(pose: Dictionary, layout: Dictionary, name: String) -> Transform2D:
	if name.is_empty(): return Transform2D.IDENTITY
	var p: Dictionary = pose[name]
	return _world(pose,layout,_parent(layout,name))*Transform2D(float(p["rotation"]),Vector2(p["scale"]),float(p["skew"]),Vector2(p["position"]))

static func _curve(t: float, keys: PackedVector2Array) -> float:
	for i: int in range(1,keys.size()):
		if t <= keys[i].x:
			var u: float = inverse_lerp(keys[i-1].x,keys[i].x,t)
			return lerpf(keys[i-1].y,keys[i].y,u*u*(3.0-2.0*u))
	return keys[-1].y

# The hold tremble is measured from the unchanged 0.40 s audio cue, not frames.
static func _roar_tremble(t: float, reduced_motion: bool) -> float:
	if reduced_motion or t < 0.27 or t > 0.79:
		return 0.0
	var seconds_since_cue: float = t * 1.90 - 0.40
	var fade: float = 1.0 - inverse_lerp(0.27, 0.79, t)
	return 0.02 * sin(TAU * 14.0 * seconds_since_cue) * fade
