extends RefCounted

## Vyraketh's own crouched dragon anatomy: four planted claws, a flexible neck,
## two broad wing membranes and a resting tail. No humanoid weapon poses.
const LIMBS = ["fore_far", "fore_near", "hind_far", "hind_near"]
const STANCE: float = 0.72
const STRIDE: float = 64.0
const FRONT_STRIDE: float = 48.0
const FOOT_LIFT: float = 5.5
const FRONT_SWING_START: Dictionary = {"claw_fore_near": 0.0, "claw_hind_near": 0.24,
	"claw_fore_far": 0.48, "claw_hind_far": 0.72}
const CONTACT_PHASE: float = 0.55

# Per-channel joint-budget clamps; absent fields retain the director's values.
const ROAR_CLAMPS: Dictionary = {"back_px": 1.49}

static func sample_pose(clip: String, phase: float, layout: Dictionary, facing: String, reduced_motion: bool = false, roar_clamps: Dictionary = ROAR_CLAMPS, walk_travel: float = 0.0) -> Dictionary:
	var pose: Dictionary = {}
	for name: String in layout["joints"]:
		pose[name] = {"position": _point(layout, name) - _point(layout, _parent(layout, name)),
			"rotation": 0.0, "scale": Vector2.ONE, "skew": 0.0}
	var t: float = clampf(phase, 0.0, 1.0)
	var rear: bool = facing == "rear"
	var front_ratio: float = _front_ratio(layout, facing)
	var new_rear: bool = _new_rear(layout, facing)
	var lift_ratio: float = float(layout["rear_height_ratio"]) if new_rear else front_ratio
	var lane: Vector2 = (Vector2(1, -0.5) if rear else Vector2(-1, 0.5)).normalized()
	var sign: float = -1.0 if rear else 1.0
	if clip == "idle":
		# One coordinated upper-body bob, with unchanged bases and fixed limbs.
		# The coiled tail stays on its support surface instead of shimmering.
		var bob := Vector2(0, -1.35 * lift_ratio * (0.5 - 0.5 * cos(TAU * t)))
		pose["body"]["position"] += bob
		for limb: String in LIMBS:
			pose[limb]["position"] -= bob
		return pose
	if clip == "rest":
		return pose
	if clip == "roar":
		var gather: float = _curve(t, PackedVector2Array([Vector2(0, 0), Vector2(0.21, 1), Vector2(0.27, 0), Vector2(1, 0)]))
		var roar: float = _curve(t, PackedVector2Array([Vector2(0, 0), Vector2(0.21, 0), Vector2(0.27, 1), Vector2(0.79, 1), Vector2(1, 0)]))
		var roar_sign: float = sign
		var torso_move := Vector2(roar_sign * (float(roar_clamps.get("back_px", 1.5)) * float(roar_clamps.get("gather_scale", 1.0)) * gather - float(roar_clamps.get("forward_px", 1.0)) * roar), float(roar_clamps.get("down_px", 2.0)) * float(roar_clamps.get("gather_scale", 1.0)) * gather - float(roar_clamps.get("up_px", 4.0)) * roar)
		pose["body"]["position"] += torso_move
		# Root-bound tail paint follows the trunk at its attachment.
		if not new_rear:
			pose["tail"]["position"] += torso_move
		pose["neck"]["rotation"] = roar_sign * (-0.10 * gather + 0.30 * roar + _roar_tremble(t, reduced_motion))
		pose["head"]["rotation"] = roar_sign * 0.12 * roar
		pose["jaw"]["rotation"] = -roar_sign * 0.28 * roar
		pose["wing_near"]["rotation"] = roar_sign * (0.06 * gather - 0.24 * roar)
		pose["wing_far"]["rotation"] = roar_sign * (-0.05 * gather + 0.23 * roar)
		for bone: String in roar_clamps:
			if pose.has(bone):
				pose[bone]["rotation"] *= float(roar_clamps[bone])
	elif clip == "walk":
		pose["body"]["position"] += Vector2(0, -1.8 * pow(sin(TAU * t), 2.0))
		var tail_lift: float = 1.0 if not (_new_front(layout, facing) or new_rear) else pow(sin(PI * t), 2.0)
		if not new_rear:
			pose["tail"]["position"] += Vector2(0, -3.0 * tail_lift)
		pose["neck"]["position"] += Vector2(0, -0.8 * pow(sin(TAU * t), 2.0))
	elif clip in ["maw", "kindle", "crownfire", "cinderfall"]:
		var gather: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.32,1),Vector2(0.43,1),Vector2(0.55,0),Vector2(1,0)]))
		var release: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.43,0),Vector2(0.55,1),Vector2(0.65,0.85),Vector2(1,0)]))
		var neck_move := Vector2.ZERO
		match clip:
			"maw":
				# Pull back with open jaws, thrust the long neck forward, close at
				# contact, then withdraw. The claws support the weight throughout.
				neck_move = lane * (-7.0 * gather + 24.0 * release)
				pose["body"]["position"] += lane * (2.0 * release) + Vector2(0, gather)
				pose["jaw"]["rotation"] = -sign * (0.36 * gather - 0.035 * release)
				pose["wing_near"]["rotation"] = sign * 0.045 * gather
				pose["wing_far"]["rotation"] = -sign * 0.045 * gather
			"kindle":
				# Meteorfall: lift the crown and open the wings to call falling fire.
				# This upward command is distinct from the forward mouth exhale.
				neck_move = Vector2(0,-10.0*gather-5.0*release)
				pose["body"]["position"] += Vector2(0,2.0*gather-2.0*release)
				pose["jaw"]["rotation"] = -sign * (0.08*gather+0.30*release)
				pose["wing_near"]["rotation"] = -sign * (0.12*gather+0.045*release)
				pose["wing_far"]["rotation"] = sign * (0.12*gather+0.045*release)
			"crownfire":
				# Lift the crown, spread both wings, then settle as marked tiles
				# detonate. This is a radial command, not a forward bite.
				neck_move = Vector2(0, -8.0 * gather - 3.0 * release)
				pose["body"]["position"] += Vector2(0, -2.0 * gather + 1.8 * release)
				pose["wing_near"]["rotation"] = -sign * (0.15 * gather + 0.035 * release)
				pose["wing_far"]["rotation"] = sign * (0.15 * gather + 0.035 * release)
				pose["jaw"]["rotation"] = -sign * 0.22 * release
			"cinderfall":
				# Brace, draw the throat back, then extend open jaws into the fixed
				# lane. Wings brace the torso; the mouth owns the spell release.
				neck_move = -lane*8.0*gather + lane*18.0*release + Vector2(0,-5.0*gather+2.0*release)
				pose["body"]["position"] += -lane*2.0*gather + Vector2(0,2.0*release)
				pose["wing_near"]["rotation"] = sign*(0.055*gather+0.04*release)
				pose["wing_far"]["rotation"] = -sign*(0.055*gather+0.04*release)
				pose["jaw"]["rotation"] = -sign*(0.18*gather+0.43*release)
		pose["neck"]["position"] += neck_move * 0.40
		pose["head"]["position"] += neck_move * 0.60
	elif clip == "hit":
		var impact: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.15,1),Vector2(0.35,0.65),Vector2(1,0)]))
		pose["body"]["position"] += (-lane * 4.0 + Vector2(0, 1.5)) * impact
		pose["neck"]["position"] += -lane * 1.4 * impact
		pose["wing_near"]["rotation"] = sign * 0.045 * impact
		pose["wing_far"]["rotation"] = -sign * 0.045 * impact
	elif clip == "death":
		# A low four-legged collapse: chest sinks before the long neck gives way.
		var buckle: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.18,0.14),Vector2(0.65,1),Vector2(1,1)]))
		var settle: float = _curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.28,0),Vector2(0.86,1),Vector2(1,1)]))
		pose["body"]["position"] += Vector2(0, 12.0) * buckle
		pose["neck"]["position"] += (lane * 2.0 + Vector2(0, 4.0)) * settle
		pose["head"]["position"] += Vector2(0, 4.0) * settle
		pose["wing_near"]["rotation"] = sign * 0.10 * settle
		pose["wing_far"]["rotation"] = -sign * 0.10 * settle
	else:
		return pose
	if _new_front(layout, facing):
		for bone: String in ["body", "neck", "head", "tail"]:
			var bind: Vector2 = _point(layout, bone) - _point(layout, _parent(layout, bone))
			pose[bone]["position"] = bind.lerp(pose[bone]["position"], front_ratio)
	if new_rear:
		var budgets: Dictionary = layout.get("rear_clip_budgets", {}).get(clip, {})
		for bone: String in budgets:
			var limits: Dictionary = budgets[bone]
			if limits.has("rotation"):
				var angle: float = float(limits["rotation"])
				pose[bone]["rotation"] = clampf(pose[bone]["rotation"], -angle, angle)
			if limits.has("travel"):
				var bind: Vector2 = _point(layout, bone) - _point(layout, _parent(layout, bone))
				var displacement: Vector2 = pose[bone]["position"] - bind
				pose[bone]["position"] = bind + displacement.limit_length(float(limits["travel"]))
	for limb: String in LIMBS:
		var target: Vector2 = _point(layout, "claw_" + limb)
		var lift: float = 0.0
		if clip == "walk":
			var step: Dictionary = walk_foot_state(t, "claw_" + limb, layout, facing, walk_travel)
			target = step["target"]
			lift = float(step["lift_px"])
		_solve_limb(pose, layout, limb, target, lift, _new_front(layout, facing) or new_rear)
	return pose

static func _new_front(layout: Dictionary, facing: String) -> bool:
	return facing == "front" and layout.has("front_height_ratio")

static func _new_rear(layout: Dictionary, facing: String) -> bool:
	return facing == "rear" and layout.has("rear_stride")

static func _front_ratio(layout: Dictionary, facing: String) -> float:
	return float(layout["front_height_ratio"]) if _new_front(layout, facing) else 1.0

static func walk_cycle_info(layout: Dictionary, facing: String) -> Dictionary:
	var lane: Vector2 = (Vector2(1, -0.5) if facing == "rear" else Vector2(-1, 0.5)).normalized()
	var stride: float = FRONT_STRIDE * _front_ratio(layout, facing) if _new_front(layout, facing) else STRIDE
	var lift_ratio: float = _front_ratio(layout, facing)
	if _new_rear(layout, facing):
		stride = float(layout["rear_stride"])
		lift_ratio = float(layout["rear_height_ratio"])
	return {"direction": lane, "stride_px": stride, "stance_fraction": STANCE,
		"travel_per_cycle": lane * stride / STANCE, "foot_lift_px": FOOT_LIFT * lift_ratio}

static func walk_foot_state(phase: float, foot: String, layout: Dictionary, facing: String, walk_travel: float = 0.0) -> Dictionary:
	if _new_front(layout, facing):
		return _front_walk_foot(phase, foot, layout, walk_travel)
	if _new_rear(layout, facing):
		return _rear_walk_foot(phase, foot, layout, walk_travel)
	# A four-beat crawl with long overlapping support. The front and hind feet
	# retain their original lanes instead of collapsing to a humanoid centerline.
	var offsets: Dictionary = {"claw_hind_far":0.0, "claw_fore_far":0.25,
		"claw_hind_near":0.5, "claw_fore_near":0.75}
	var t: float = fposmod(phase + float(offsets[foot]), 1.0)
	var contact: bool = t <= STANCE
	var distance: float = STRIDE * (0.5 - t / STANCE)
	var lift: float = 0.0
	if not contact:
		var u: float = (t - STANCE) / (1.0 - STANCE)
		var tangent: float = -STRIDE * (1.0 - STANCE) / STANCE
		distance = lerpf(-STRIDE * 0.5, STRIDE * 0.5, u*u*(3.0-2.0*u)) + tangent*(2.0*u*u*u-3.0*u*u+u)
		lift = 5.5 * pow(sin(PI * u), 1.5)
	var lane: Vector2 = walk_cycle_info(layout, facing)["direction"]
	var target: Vector2 = _point(layout, foot) + lane * distance - Vector2(0, lift)
	return {"target":target, "ground_contact":target+Vector2(0,lift), "contact":contact,
		"cycle_phase":t, "lift_px":lift, "angle":0.0}

static func _front_walk_foot(phase: float, foot: String, layout: Dictionary, walk_travel: float) -> Dictionary:
	# The four support beats start and finish at the painted bind placement.
	# Each paw shifts over one swing; the two stance portions total 72%.
	var t: float = fposmod(phase, 1.0)
	var start: float = FRONT_SWING_START[foot]
	var swing: float = clampf((t - start) / (1.0 - STANCE), 0.0, 1.0)
	var contact: bool = swing <= 0.0 or swing >= 1.0
	var travel: float = walk_travel if walk_travel > 0.0 else FRONT_STRIDE * _front_ratio(layout, "front") / STANCE
	var lane: Vector2 = walk_cycle_info(layout, "front")["direction"]
	var ground: Vector2 = _point(layout, foot) + lane * (travel * (smoothstep(0.0, 1.0, swing) - t))
	var lift: float = 0.0 if contact else FOOT_LIFT * _front_ratio(layout, "front") * pow(sin(PI * swing), 1.5)
	return {"target": ground - Vector2(0, lift), "ground_contact": ground, "contact": contact,
		"cycle_phase": fposmod(t - start + STANCE, 1.0), "lift_px": lift}

static func _rear_walk_foot(phase: float, foot: String, layout: Dictionary, walk_travel: float) -> Dictionary:
	# Across a true turn the painted near and far support chains exchange roles.
	var other_side: String = foot.trim_suffix("_near") + "_far" if foot.ends_with("_near") else foot.trim_suffix("_far") + "_near"
	var start: float = FRONT_SWING_START[other_side]
	var t: float = fposmod(phase, 1.0)
	var swing: float = clampf((t - start) / (1.0 - STANCE), 0.0, 1.0)
	var contact: bool = swing <= 0.0 or swing >= 1.0
	var cycle: Dictionary = walk_cycle_info(layout, "rear")
	var travel: float = walk_travel if walk_travel > 0.0 else (cycle["travel_per_cycle"] as Vector2).length()
	var lane: Vector2 = cycle["direction"]
	var ground: Vector2 = _point(layout, foot) + lane * (travel * (smoothstep(0.0, 1.0, swing) - t))
	var lift: float = 0.0 if contact else float(cycle["foot_lift_px"]) * pow(sin(PI * swing), 1.5)
	return {"target": ground - Vector2(0, lift), "ground_contact": ground, "contact": contact,
		"cycle_phase": fposmod(t - start + STANCE, 1.0), "lift_px": lift}

static func _solve_limb(pose: Dictionary, layout: Dictionary, limb: String, target: Vector2, lift: float, preserve_bend: bool) -> void:
	var bend: String = "bend_" + limb
	var claw: String = "claw_" + limb
	var hip_bind: Vector2 = _point(layout, limb)
	var knee_bind: Vector2 = _point(layout, bend)
	var claw_bind: Vector2 = _point(layout, claw)
	var parent: Transform2D = _world(pose, layout, _parent(layout, limb))
	var hip: Vector2 = _world(pose, layout, limb).origin
	# Each segment changes only projected length; its perpendicular paint width
	# remains one. The claws are returned to their exact rigid world basis.
	var knee: Vector2 = knee_bind + (hip-hip_bind)*0.5 + (target-claw_bind)*0.5
	knee.y -= lift * 0.25
	if preserve_bend:
		var normal: Vector2 = (target - hip).normalized().orthogonal()
		var bind_normal: Vector2 = (claw_bind - hip_bind).normalized().orthogonal()
		var bind_bend: float = (knee_bind - hip_bind).dot(bind_normal)
		var projected_bend: float = (knee - hip).dot(normal)
		if projected_bend * bind_bend < bind_bend * bind_bend:
			knee += normal * (bind_bend - projected_bend)
	var upper: Transform2D = _segment(knee_bind-hip_bind, knee-hip, hip)
	var lower: Transform2D = _segment(claw_bind-knee_bind, target-knee, knee)
	_store(pose, limb, parent.affine_inverse()*upper)
	_store(pose, bend, upper.affine_inverse()*lower)
	_store(pose, claw, lower.affine_inverse()*Transform2D(0.0,target))

static func _segment(original: Vector2, projected: Vector2, origin: Vector2) -> Transform2D:
	var a: Vector2 = original.normalized()
	var b: Vector2 = projected.normalized()
	var result: Transform2D = Transform2D(projected/original.length(), b.orthogonal(), Vector2.ZERO) * Transform2D(a, a.orthogonal(), Vector2.ZERO).affine_inverse()
	result.origin = origin
	return result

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
