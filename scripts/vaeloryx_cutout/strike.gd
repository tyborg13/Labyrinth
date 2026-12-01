extends RefCounted

const Motion = preload("motion.gd")
const Support = preload("front_support.gd")
const Trail = preload("res://scripts/strike_trail_fx.gd")

static func samples(layout: Dictionary, orientation: Dictionary, settings: Dictionary,
		contact: float, phase_for: Callable) -> Array[Dictionary]:
	var view: String = orientation["facing"]
	var registration: Dictionary = settings["front"] if view == "front" else {
		"bone": "claw_fore_near", "inner_bone": "lower_fore_near", "landmark": "rake",
	}
	var claw: String = registration["bone"]
	var lower: String = registration["inner_bone"]
	var rake: Array = layout["landmarks"][registration["landmark"]]
	var offset := Vector2(float(rake[0]), float(rake[1])) - Support.point(layout, claw)
	var window: Vector2 = settings["window"]
	var times: Array[float]
	for index: int in range(ceili((window.y - window.x) / Trail.SAMPLE_STEP) + 1):
		times.append(minf(window.x + float(index) * Trail.SAMPLE_STEP, window.y))
	if not times.has(contact) and contact >= window.x and contact <= window.y:
		times.append(contact)
		times.sort()
	var result: Array[Dictionary]
	for progress: float in times:
		var pose: Dictionary = Motion.sample_pose("dive", phase_for.call(progress, contact), layout, view)
		var tip: Vector2 = Support.world(pose, layout, claw) * offset
		var grip: Vector2 = Support.world(pose, layout, lower).origin
		var inner: Vector2 = tip.lerp(grip, float(settings.get("reach", 0.55)))
		if orientation["mirrored"]:
			tip.x = 255.0 - tip.x
			inner.x = 255.0 - inner.x
		result.append({"progress": progress, "tip": tip, "inner": inner})
	return result
