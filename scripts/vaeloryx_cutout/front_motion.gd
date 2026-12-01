extends RefCounted

const Support = preload("front_support.gd")
const FORWARD := Vector2(-2.0, 1.0)
const STANCE: float = 0.64
const WING_LAG: float = 0.15
const WING_TIP_TRAVEL: float = 3.0
const TAIL_TIP_TRAVEL: float = 2.0
const SWING_LIFT: float = 6.0
const IDLE_RISE: float = 1.2
const DIVE_CONTACT: float = 0.42
const WIND_CONTACT: float = 0.50

static func sample(clip: String, t: float, layout: Dictionary, pose: Dictionary, reduced: bool,
		roar_clamps: Dictionary, walk_travel: Vector2 = Vector2.ZERO) -> Dictionary:
	var ratio: float = float(layout["front_height_ratio"])
	var rear: bool = layout.get("facing") == "rear"
	var movement := Vector2.ZERO
	var reaches: Dictionary = {}
	match clip:
		"idle":
			var breath: float = _breath(t)
			movement.y = -IDLE_RISE * ratio * breath
			if rear:
				movement.y *= float(layout["rear_body_ratio"])
			pose["head"]["position"] += Vector2(0, movement.y * 0.30)
			_lag_wings(pose, layout, t, movement.y)
			pose["tail_tip"]["position"] += Vector2(TAIL_TIP_TRAVEL * sin(TAU * t), -movement.y)
		"walk":
			movement.y = -IDLE_RISE * ratio * _breath(t)
			_lag_wings(pose, layout, t, movement.y)
			for foot: String in Support.FEET:
				reaches[foot] = foot_state(t, foot, layout, walk_travel)["target"]
		"dive":
			var crouch: float = _pulse(t, 0.0, 0.20, DIVE_CONTACT)
			var lunge: float = _pulse(t, 0.20, DIVE_CONTACT, 0.75)
			movement = Vector2(-18.0 * lunge, 4.0 * crouch - 10.0 * lunge)
			pose["wing_near"]["rotation"] = -0.12 * crouch + 0.05 * lunge
			pose["wing_far"]["rotation"] = -0.10 * crouch + 0.04 * lunge
			var rake: float = _pulse(t, 0.20, DIVE_CONTACT, 0.75)
			reaches["claw_fore_near"] = Support.point(layout, "claw_fore_near") + Vector2(-18.0, -6.0) * rake
			var hind_lift: float = _pulse(t, 0.22, DIVE_CONTACT, 0.62)
			for foot: String in ["claw_hind_near", "claw_hind_far"]:
				reaches[foot] = Support.point(layout, foot) + Vector2(-10.0, -6.0) * hind_lift
		"gale":
			var gather: float = _pulse(t, 0.0, 0.40, WIND_CONTACT)
			var sweep: float = _pulse(t, 0.40, WIND_CONTACT, 1.0)
			movement.x = 3.0 * gather
			pose["head"]["position"] += Vector2(-6.0 * sweep, 0.0)
			pose["wing_near"]["rotation"] = 0.12 * gather - 0.14 * sweep
			pose["wing_far"]["rotation"] = -0.10 * gather + 0.12 * sweep
		"pull":
			var open: float = _pulse(t, 0.0, 0.35, WIND_CONTACT)
			var scoop: float = _pulse(t, 0.35, WIND_CONTACT, 1.0)
			movement.x = -4.0 * scoop
			pose["wing_near"]["rotation"] = -0.14 * open + 0.14 * scoop
			pose["wing_far"]["rotation"] = 0.12 * open + 0.10 * scoop
		"guard":
			var fold: float = smoothstep(0.0, 0.30, t)
			pose["neck"]["position"] += Vector2(2.0, 0.0) * fold
			pose["head"]["position"] += Vector2(0.0, 4.0) * fold
			pose["wing_near"]["rotation"] = 0.11 * fold
			pose["wing_far"]["rotation"] = 0.09 * fold
		"roar":
			var gather: float = _pulse(t, 0.0, 0.21, 0.27)
			var roar: float = smoothstep(0.21, 0.27, t) * (1.0 - smoothstep(0.79, 1.0, t))
			var tremble: float = 0.0
			if not reduced and t >= 0.27 and t <= 0.79:
				tremble = 0.02 * sin(TAU * 14.0 * (t * 1.90 - 0.40)) * (1.0 - inverse_lerp(0.27, 0.79, t))
			var gather_scale: float = float(roar_clamps.get("gather_scale", 1.0))
			movement = Vector2(1.5 * gather_scale * gather - roar, 2.0 * gather_scale * gather - float(roar_clamps.get("up_px", 4.0)) * roar)
			pose["neck"]["rotation"] = -0.10 * gather + 0.18 * roar + tremble
			pose["head"]["rotation"] = 0.12 * roar
			pose["wing_near"]["rotation"] = (0.06 * gather - 0.14 * roar) * float(roar_clamps.get("wing_near", 1.0))
			pose["wing_far"]["rotation"] = 0.05 * gather - 0.12 * roar
		"hit":
			var impact: float = lerpf(0.0, 1.0, smoothstep(0.0, 0.15, t))
			impact -= 0.40 * smoothstep(0.15, 0.36, t) + 0.60 * smoothstep(0.36, 1.0, t)
			movement = -_forward(layout).normalized() * 3.0 * impact
			pose["wing_near"]["rotation"] = 0.065 * impact
			pose["wing_far"]["rotation"] = -0.06 * impact
		_:
			return pose
	if rear:
		if clip not in ["hit", "walk", "idle"]:
			movement.x = -movement.x
		if clip not in ["idle", "walk"]:
			var near_angle: float = pose["wing_near"]["rotation"]
			pose["wing_near"]["rotation"] = -pose["wing_far"]["rotation"]
			pose["wing_far"]["rotation"] = -near_angle
		for joint: String in ["neck", "head", "tail_tip"]:
			var bind: Vector2 = Support.point(layout, joint) - Support.point(layout, Support.parent(layout, joint))
			var change: Vector2 = pose[joint]["position"] - bind
			pose[joint]["position"] = bind + change * Vector2(-1, 1)
			pose[joint]["rotation"] = -pose[joint]["rotation"]
		if clip == "dive":
			for foot: String in reaches:
				var bind: Vector2 = Support.point(layout, foot)
				var change: Vector2 = reaches[foot] - bind
				reaches[foot] = bind + change * Vector2(-1, 1)
	pose["body"]["position"] += movement
	for foot: String in Support.FEET:
		Support.solve(pose, layout, foot, reaches.get(foot, Support.point(layout, foot)))
	return pose

static func travel_info(layout: Dictionary) -> Dictionary:
	var travel: float = float(layout["walk_travel_per_cycle"])
	var direction: Vector2 = _forward(layout).normalized()
	return {"direction": direction, "travel_per_cycle": direction * travel,
		"contact_model": "planted", "stride_px": travel * STANCE, "stance_fraction": STANCE,
		"foot_lift_px": SWING_LIFT * float(layout["front_height_ratio"])}

static func foot_state(phase: float, foot: String, layout: Dictionary, live_travel: Vector2 = Vector2.ZERO) -> Dictionary:
	var info: Dictionary = travel_info(layout)
	var travel: Vector2 = live_travel if live_travel != Vector2.ZERO else info["travel_per_cycle"]
	# Phase zero lies in the overlap of the two diagonal stance intervals.
	# Subtract each pair's starting displacement so the live pose joins rest.
	var offset: float = (STANCE - 0.5) * 0.5
	if (foot in ["claw_fore_far", "claw_hind_near"]) != (layout.get("facing") == "rear"):
		offset += 0.5
	var cycle: float = fposmod(phase + offset, 1.0)
	var offset_fraction: float = offset - cycle
	var lift: float = 0.0
	var planted: bool = cycle <= STANCE
	if not planted:
		var u: float = inverse_lerp(STANCE, 1.0, cycle)
		# Cubic Hermite with equal stance tangents at both ground contacts.
		offset_fraction += smoothstep(0.0, 1.0, u)
		lift = float(info["foot_lift_px"]) * pow(sin(PI * u), 2.0)
	var ground: Vector2 = Support.point(layout, foot) + travel * offset_fraction
	return {"target": ground - Vector2(0.0, lift), "ground_contact": ground,
		"contact": planted, "cycle_phase": cycle, "lift_px": lift}

static func _forward(layout: Dictionary) -> Vector2:
	return -FORWARD if layout.get("facing") == "rear" else FORWARD

static func _breath(t: float) -> float:
	return 0.5 - 0.5 * cos(TAU * t)

static func _lag_wings(pose: Dictionary, layout: Dictionary, t: float, body_y: float) -> void:
	var lagged: float = (_breath(t - WING_LAG) - _breath(-WING_LAG)) * WING_TIP_TRAVEL * 0.5
	for wing: String in ["wing_far", "wing_near"]:
		# A single rigid transform keeps every finger and hole together.
		var tip_arm: Vector2 = Support.point(layout, wing + "_tip") - Support.point(layout, wing)
		pose[wing]["rotation"] = (lagged - body_y) / tip_arm.x

static func _pulse(t: float, start: float, peak: float, end: float) -> float:
	return smoothstep(start, peak, t) * (1.0 - smoothstep(peak, end, t))
