extends RefCounted
## Resolve a source texel through the visible sprite or the same UV triangle
## and skin weights used by the painted Polygon2D.
const Source = preload("res://scripts/dragon_body_fx/source.gd")

var paint: Node2D
var part: Source.Part
var material: ShaderMaterial
var rig: Node2D
var mesh_bones: Dictionary

func pose() -> Dictionary:
	var transforms: Dictionary
	if paint is Sprite2D: return {"sprite": paint.global_transform}
	for bone_name: String in mesh_bones:
		var bind: Vector2 = mesh_bones[bone_name]["bind"]
		var bone: Bone2D = mesh_bones[bone_name]["bone"]
		transforms[bone_name] = bone.global_transform * Transform2D(0.0, -bind)
	return transforms

func canvas_point(cell: Vector2i, transforms: Dictionary) -> Vector2:
	var uv := Vector2(cell) + Vector2(0.5, 0.5)
	if transforms.has("sprite"): return transforms["sprite"] * uv
	var face: int = part.faces[cell.y * part.size.x + cell.x]
	if face < 0:
		# Some skin UVs deliberately omit fringe pixels. These stay in the
		# texture coverage report but are excluded from spawn pools.
		return Vector2.INF
	var triangle: PackedInt32Array = part.mesh["triangles"][face]
	var uvs: PackedVector2Array = part.mesh["uvs"]
	var a: Vector2 = uvs[triangle[0]]
	var ab: Vector2 = uvs[triangle[1]] - a
	var ac: Vector2 = uvs[triangle[2]] - a
	var area: float = ab.cross(ac)
	var u: float = (uv - a).cross(ac) / area
	var v: float = ab.cross(uv - a) / area
	return _vertex(triangle[0], transforms) * (1.0 - u - v) + _vertex(triangle[1], transforms) * u + _vertex(triangle[2], transforms) * v

func _vertex(index: int, transforms: Dictionary) -> Vector2:
	var point: Vector2 = part.mesh["vertices"][index]
	var result := Vector2.ZERO
	var weights: Dictionary = part.mesh["weights"]
	for bone_name: String in weights:
		var weight: float = weights[bone_name][index]
		if weight > 0.0:
			result += (transforms[bone_name] * point) * weight
	return result
