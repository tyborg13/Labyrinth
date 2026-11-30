extends RefCounted

static func bones(rig: Node2D, unpadded: bool = false) -> Dictionary:
	var rows: Dictionary = {}
	for joint: String in rig.get("bones"):
		var node: Bone2D = rig.bones[joint]
		var t: Transform2D = node.global_transform
		if unpadded:
			t = rig.global_transform.affine_inverse() * t
		rows[joint] = [t.x.x, t.x.y, t.y.x, t.y.y, t.origin.x, t.origin.y]
	return rows

static func pair(point: Vector2) -> Array[float]:
	var values: Array[float]
	values.assign([point.x, point.y])
	return values
