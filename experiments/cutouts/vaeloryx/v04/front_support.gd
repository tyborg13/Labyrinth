extends RefCounted

const FEET: Array[String] = ["claw_fore_near", "claw_fore_far", "claw_hind_near", "claw_hind_far"]

static func point(layout: Dictionary, name: String) -> Vector2:
	if name.is_empty():
		return Vector2.ZERO
	var xy: Array = layout["joints"][name]["position"]
	return Vector2(float(xy[0]), float(xy[1]))

static func parent(layout: Dictionary, name: String) -> String:
	var value: Variant = layout["joints"][name]["parent"]
	return "" if value == null else str(value)

static func world(pose: Dictionary, layout: Dictionary, name: String) -> Transform2D:
	if name.is_empty():
		return Transform2D.IDENTITY
	var row: Dictionary = pose[name]
	var local := Transform2D(row["rotation"], row["scale"], row["skew"], row["position"])
	return world(pose, layout, parent(layout, name)) * local

static func solve(pose: Dictionary, layout: Dictionary, foot: String, target: Vector2) -> void:
	var lower: String = parent(layout, foot)
	var upper: String = parent(layout, lower)
	var hip_bind: Vector2 = point(layout, upper)
	var knee_bind: Vector2 = point(layout, lower)
	var ankle_bind: Vector2 = point(layout, foot)
	var trunk: Transform2D = world(pose, layout, parent(layout, upper))
	var hip: Vector2 = trunk * (hip_bind - point(layout, parent(layout, upper)))
	var bind_axis: Vector2 = ankle_bind - hip_bind
	var posed_axis: Vector2 = target - hip
	# Keep each painted knee on its bind side of the support chain. Depth can
	# shorten a segment in projection; its cross-section and terminal paw stay rigid.
	var length_fraction: float = (knee_bind - hip_bind).dot(bind_axis) / bind_axis.length_squared()
	var bend: float = (knee_bind - hip_bind).dot(bind_axis.normalized().orthogonal())
	var knee: Vector2 = hip + posed_axis * length_fraction + posed_axis.normalized().orthogonal() * bend
	var thigh: Transform2D = _segment(knee_bind - hip_bind, knee - hip, hip)
	var shin: Transform2D = _segment(ankle_bind - knee_bind, target - knee, knee)
	_store(pose, upper, trunk.affine_inverse() * thigh)
	_store(pose, lower, thigh.affine_inverse() * shin)
	_store(pose, foot, shin.affine_inverse() * Transform2D(0.0, target))

static func _segment(bind: Vector2, posed: Vector2, origin: Vector2) -> Transform2D:
	var direction: Vector2 = bind.normalized()
	var basis := Transform2D(direction, direction.orthogonal(), Vector2.ZERO)
	var projected := Transform2D(posed / bind.length(), posed.normalized().orthogonal(), Vector2.ZERO)
	var result: Transform2D = projected * basis.affine_inverse()
	result.origin = origin
	return result

static func _store(pose: Dictionary, bone: String, transform: Transform2D) -> void:
	pose[bone] = {"position": transform.origin, "rotation": transform.get_rotation(),
		"scale": transform.get_scale(), "skew": transform.get_skew()}
