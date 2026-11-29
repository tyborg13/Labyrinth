extends RefCounted

## Crouched crystal dragon: rigid wings/claws, supporting hind legs, curled tail.
const STANCE: float = 0.66
const STRIDE: float = 48.0
const FOOT_LIFT: float = 6.0

# Per-channel joint-budget clamps; absent fields retain the director's values.
const ROAR_CLAMPS: Dictionary = {}

static func sample_pose(clip: String, phase: float, layout: Dictionary, facing: String, travel_per_cycle: float = 0.0, reduced_motion: bool = false, roar_clamps: Dictionary = ROAR_CLAMPS) -> Dictionary:
	var pose: Dictionary = {}
	for name: String in layout["joints"]:
		pose[name] = {"position": point(layout, name) - point(layout, parent(layout, name)),
			"rotation": 0.0, "scale": Vector2.ONE, "skew": 0.0}
	var t: float = clampf(phase, 0.0, 1.0)
	var rear: bool = facing == "rear"
	var direction: Vector2 = (Vector2(1, -0.5) if rear else Vector2(-1, 0.5)).normalized()
	var sign: float = -1.0 if rear else 1.0
	if clip == "idle":
		# The hips follow the breathing trunk; support IK keeps both claws
		# planted. Counter-translating entire legs exposed the cut at the hip.
		var bob := Vector2(0, -1.7 * float(layout.get("idle_height_ratio", 1.0)) * (0.5 - 0.5 * cos(TAU * t)))
		pose["pelvis"]["position"] += bob
		for side: String in ["near", "far"]:
			_solve_hind_leg(pose, layout, side, point(layout, "foot_" + side), 0.0, rear)
	elif clip == "roar":
		var gather: float = curve(t, PackedVector2Array([Vector2(0, 0), Vector2(0.21, 1), Vector2(0.27, 0), Vector2(1, 0)]))
		var roar: float = curve(t, PackedVector2Array([Vector2(0, 0), Vector2(0.21, 0), Vector2(0.27, 1), Vector2(0.79, 1), Vector2(1, 0)]))
		var torso_move := Vector2(sign * (float(roar_clamps.get("back_px", 1.5)) * float(roar_clamps.get("gather_scale", 1.0)) * gather - float(roar_clamps.get("forward_px", 1.0)) * roar), float(roar_clamps.get("down_px", 2.0)) * float(roar_clamps.get("gather_scale", 1.0)) * gather - float(roar_clamps.get("up_px", 4.0)) * roar)
		# Move the shared trunk root, keeping hips, tail and suspended arms
		# attached to the chest; support IK alone holds the grounded hind feet.
		pose["pelvis"]["position"] += torso_move
		# The head is this rig's single neck/head joint; death bows it with -sign.
		pose["head"]["rotation"] = sign * (-0.10 * gather + 0.30 * roar + _roar_tremble(t, reduced_motion))
		pose["wing_near"]["rotation"] = sign * (0.06 * gather - 0.24 * roar)
		pose["wing_far"]["rotation"] = sign * (-0.05 * gather + 0.23 * roar)
		for side: String in ["near", "far"]:
			_solve_hind_leg(pose, layout, side, point(layout, "foot_" + side), 0.0, rear)
		for bone: String in roar_clamps:
			if pose.has(bone):
				pose[bone]["rotation"] *= float(roar_clamps[bone])
	elif clip == "walk":
		pose["pelvis"]["position"] += Vector2(0, -2.8 * (0.5 - 0.5 * cos(TAU * t * 2.0)))
		pose["arm_near"]["rotation"] = sign * 0.085 * sin(TAU * t)
		pose["arm_far"]["rotation"] = -sign * 0.065 * sin(TAU * t)
		# Wings and tail retain their rigid panels; no mesh flutter is added.
		for side: String in ["near", "far"]:
			var support: Dictionary = walk_foot_state(t, "foot_" + side, layout, facing, travel_per_cycle)
			_solve_hind_leg(pose, layout, side, support["target"], float(support["lift_px"]), rear)
	elif clip == "talon":
		var prep: float = curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.30,1),Vector2(0.35,1),Vector2(0.50,0),Vector2(1,0)]))
		var rake: float = curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.35,0),Vector2(0.50,1),Vector2(0.62,0.85),Vector2(1,0)]))
		# Corresponding visible foreclaw changes screen-side in the reverse view.
		var arm: String = "arm_far" if rear else "arm_near"
		var claw: String = "talon_far" if rear else "talon_near"
		pose["torso"]["position"] += direction * (-2.5 * prep + 5.0 * rake)
		pose[arm]["rotation"] = sign * (-0.28 * prep + 0.68 * rake)
		pose[claw]["rotation"] = sign * (0.12 * prep + 0.16 * rake)
		pose["head"]["rotation"] = sign * 0.035 * rake
	elif clip == "lance":
		var gather: float = curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.32,1),Vector2(0.35,1),Vector2(0.45,0),Vector2(1,0)]))
		var release: float = curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.35,0),Vector2(0.45,1),Vector2(0.65,0.85),Vector2(1,0)]))
		pose["head"]["position"] += -direction * 2.0 * gather + direction * 5.0 * release
		pose["head"]["rotation"] = sign * (0.055 * gather - 0.06 * release)
		pose["torso"]["position"] += direction * (-1.5 * gather + 2.0 * release)
		_wings(pose, facing, 0.045 * gather - 0.035 * release)
	elif clip == "storm":
		var gather: float = curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.30,1),Vector2(0.35,1),Vector2(0.50,0),Vector2(1,0)]))
		var release: float = curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.35,0),Vector2(0.50,1),Vector2(0.62,0.8),Vector2(1,0)]))
		pose["torso"]["position"] += Vector2(0, 2.0 * gather - 3.0 * release)
		_wings(pose, facing, 0.10 * gather - 0.14 * release)
		pose["arm_near"]["rotation"] = sign * (-0.07 * gather + 0.13 * release)
		pose["arm_far"]["rotation"] = -sign * (-0.07 * gather + 0.13 * release)
	elif clip == "mantle":
		var guard: float = curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.30,1),Vector2(0.62,1),Vector2(1,0)]))
		_wings(pose, facing, 0.055 * guard)
		pose["torso"]["position"] += Vector2(0, 1.0 * guard)
	elif clip == "hit":
		var impact: float = curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.15,1),Vector2(0.34,0.66),Vector2(1,0)]))
		pose["pelvis"]["position"] += (-direction * 3.5 + Vector2(0, 1.5)) * impact
		pose["head"]["rotation"] = sign * 0.055 * impact
		_wings(pose, facing, 0.04 * impact)
		for side: String in ["near", "far"]:
			_solve_hind_leg(pose, layout, side, point(layout, "foot_" + side), 0.0, rear)
	elif clip == "death":
		# The hind legs fold under the crystal body; the rigid wing panels lower.
		var buckle: float = curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.18,0.12),Vector2(0.65,1),Vector2(1,1)]))
		var settle: float = curve(t, PackedVector2Array([Vector2(0,0),Vector2(0.30,0),Vector2(0.86,1),Vector2(1,1)]))
		pose["pelvis"]["position"] += Vector2(0, 10.0) * buckle
		pose["torso"]["position"] += Vector2(0, 3.0) * settle
		pose["head"]["rotation"] = -sign * 0.11 * settle
		_wings(pose, facing, 0.12 * settle)
		pose["arm_near"]["rotation"] = -sign * 0.08 * settle
		pose["arm_far"]["rotation"] = sign * 0.06 * settle
		for side: String in ["near", "far"]:
			_solve_hind_leg(pose, layout, side, point(layout, "foot_" + side), 0.0, rear)
	return pose

static func _wings(pose: Dictionary, facing: String, fold: float) -> void:
	# Positive fold closes the two rigid panels toward the dorsal ridge.
	pose["wing_near"]["rotation"] = -fold if facing == "rear" else fold
	pose["wing_far"]["rotation"] = fold if facing == "rear" else -fold

static func walk_cycle_info(_layout: Dictionary, facing: String) -> Dictionary:
	var direction: Vector2 = (Vector2(1, -0.5) if facing == "rear" else Vector2(-1, 0.5)).normalized()
	return {"direction":direction, "stride_px":STRIDE, "stance_fraction":STANCE,
		"travel_per_cycle":direction * STRIDE / STANCE, "foot_lift_px":FOOT_LIFT}

static func walk_foot_state(phase: float, foot: String, layout: Dictionary, facing: String, travel_per_cycle: float = 0.0) -> Dictionary:
	var info: Dictionary = walk_cycle_info(layout, facing)
	var stride: float = travel_per_cycle * STANCE if travel_per_cycle > 0.0 else STRIDE
	var t: float = fposmod(phase + (0.5 if foot == "foot_far" else 0.0), 1.0)
	var contact: bool = t <= STANCE
	var distance: float = stride * (0.5 - t / STANCE)
	var lift: float = 0.0
	if not contact:
		var u: float = (t - STANCE) / (1.0 - STANCE)
		var tangent: float = -stride * (1.0 - STANCE) / STANCE
		distance = lerpf(-stride * 0.5, stride * 0.5, u*u*(3.0-2.0*u)) + tangent * (2.0*u*u*u-3.0*u*u+u)
		lift = FOOT_LIFT * pow(sin(PI * u), 1.5)
	var sole: Vector2 = _sole(layout, foot)
	# Keep each authored sole's complete rest registration, including its
	# fore/aft offset. Both soles are grounded at phase zero and at whole cycles.
	# A finite segment adjusts stride distance, never the painted paw basis.
	var initial_distance: float = stride * (0.5 - (0.5 if foot == "foot_far" else 0.0) / STANCE)
	var ground_contact: Vector2 = sole + Vector2(info["direction"]) * (distance - initial_distance)
	var target: Vector2 = ground_contact - (sole - point(layout, foot)) - Vector2(0,lift)
	return {"target":target,"ground_contact":ground_contact,"contact":contact,"cycle_phase":t,"lift_px":lift,"angle":0.0}

static func _sole(layout: Dictionary, foot: String) -> Vector2:
	var p: Array = layout["landmarks"]["sole_" + foot.trim_prefix("foot_")]
	return Vector2(float(p[0]),float(p[1]))

static func _solve_hind_leg(pose: Dictionary, layout: Dictionary, side: String, target: Vector2, lift: float, _rear: bool) -> void:
	var hip_name: String = "hip_" + side
	var knee_name: String = "knee_" + side
	var foot_name: String = "foot_" + side
	var bind_hip: Vector2 = point(layout,hip_name)
	var bind_knee: Vector2 = point(layout,knee_name)
	var bind_foot: Vector2 = point(layout,foot_name)
	var parent_world: Transform2D = world(pose,layout,parent(layout,hip_name))
	var hip: Vector2 = world(pose,layout,hip_name).origin
	# Register the authored knee's longitudinal fraction and signed bend
	# against the current hip-to-ankle chord. Translation can shorten that
	# chord without changing which side of it the knee projects onto.
	var bind_axis: Vector2 = bind_foot - bind_hip
	var axis: Vector2 = target - hip
	var knee_fraction: float = (bind_knee - bind_hip).dot(bind_axis) / bind_axis.length_squared()
	var bend: float = (bind_knee - bind_hip).dot(bind_axis.normalized().orthogonal())
	var knee: Vector2 = hip + axis * knee_fraction
	knee += axis.normalized().orthogonal() * (bend + signf(bend) * 0.35 * lift)

	var hip_world: Transform2D = _segment(bind_knee-bind_hip,knee-hip,hip)
	var knee_world: Transform2D = _segment(bind_foot-bind_knee,target-knee,knee)
	_store(pose,hip_name,parent_world.affine_inverse()*hip_world)
	_store(pose,knee_name,hip_world.affine_inverse()*knee_world)
	_store(pose,foot_name,knee_world.affine_inverse()*Transform2D(0.0,target))

static func _segment(original: Vector2, projected: Vector2, origin: Vector2) -> Transform2D:
	var a: Vector2 = original.normalized()
	var b: Vector2 = projected.normalized()
	var result: Transform2D = Transform2D(projected/original.length(),b.orthogonal(),Vector2.ZERO) * Transform2D(a,a.orthogonal(),Vector2.ZERO).affine_inverse()
	result.origin = origin
	return result

static func _store(pose: Dictionary, name: String, value: Transform2D) -> void:
	pose[name] = {"position":value.origin,"rotation":value.get_rotation(),"scale":value.get_scale(),"skew":value.get_skew()}

static func point(layout: Dictionary, name: String) -> Vector2:
	if name.is_empty():
		return Vector2.ZERO
	var p: Array = layout["joints"][name]["position"]
	return Vector2(float(p[0]),float(p[1]))

static func parent(layout: Dictionary, name: String) -> String:
	var p: Variant = layout["joints"][name]["parent"]
	return "" if p == null else str(p)

static func world(pose: Dictionary, layout: Dictionary, name: String) -> Transform2D:
	if name.is_empty():
		return Transform2D.IDENTITY
	var p: Dictionary = pose[name]
	return world(pose,layout,parent(layout,name)) * Transform2D(float(p["rotation"]),Vector2(p["scale"]),float(p["skew"]),Vector2(p["position"]))

static func curve(t: float, keys: PackedVector2Array) -> float:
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
