extends SceneTree

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Painter = preload("res://scripts/board_occlusion_silhouettes.gd")

func _initialize() -> void:
	var rear: Dictionary = _source(Rect2(-3.5, -2.25, 9.5, 8.75), "rear", false)
	var front: Dictionary = _source(Rect2(-1.0, -1.75, 9.25, 7.0), "front", true)
	var shell: Dictionary = _source(Rect2(-3.25, -2.5, 10.0, 8.75), "shell", true)
	var floor: Dictionary = shell.merged({"key": "floor", "diamond":
		PackedVector2Array([Vector2(-3.25, 2), Vector2(2, -2.5), Vector2(6.75, 2), Vector2(2, 6.25)])}, true)
	var empty: Dictionary = floor.merged({"key": "empty", "diamond": PackedVector2Array()}, true)
	var guard: Dictionary = _source(Rect2(-0.75, -0.5, 2.5, 3.5), "guard", true)
	var blockers: Array[Dictionary] = [
		{"index": 1, "rect": rear["rect"], "tile": Vector2i.ZERO, "coverage_source": rear},
		{"index": 2, "rect": front["rect"], "tile": Vector2i.ONE, "coverage_source": front},
	]
	var protected: Array[Dictionary] = [guard]
	var subjects: Array[Dictionary] = [
		{"fill_geometry": floor, "blockers": blockers, "protected": protected},
		{"fill_geometry": shell, "blockers": blockers, "protected": protected},
		{"fill_geometry": empty, "blockers": blockers, "protected": protected},
	]
	var screen := {"subjects": subjects}
	var painter := Painter.new()
	painter._sync_hidden_mask(screen)
	var bounds: Rect2i = Rect2i(screen.get("bounds", Rect2()))
	var planes: Array = get_meta("fel43_content_planes") if has_meta("fel43_content_planes") else []
	var different: int
	for layer: int in subjects.size():
		var actual: Image = planes[layer] if layer < planes.size() else null
		if actual == null:
			different += 1
			continue
		var fill: Dictionary = subjects[layer]["fill_geometry"]
		for y: int in bounds.size.y:
			for x: int in bounds.size.x:
				var point := Vector2(bounds.position + Vector2i(x, y)) + Vector2(0.5, 0.5)
				var expected: float = 0.0
				if Alpha.fill_contains(fill, point) and not Alpha.opaque_at(guard, point):
					if Alpha.opaque_at(front, point): expected = 2.0
					elif Alpha.opaque_at(rear, point): expected = 1.0
				different += int(actual.get_pixel(x, y).r != expected)
	painter.free()
	var pixels: int = bounds.get_area() * subjects.size()
	print("FEL43 CONTENT_MASK texels=%d changes=%d %s" %
		[pixels, different, "PASS" if pixels > 0 and different == 0 else "FAIL"])
	quit(int(pixels == 0 or different != 0))

static func _source(rect: Rect2, key: String, flip: bool) -> Dictionary:
	return {"key": key, "kind": "prop", "rect": rect, "mask_flip": flip, "mask": {
		"key": key, "size": Vector2i(4, 3), "bits": PackedByteArray([1, 0, 1, 1, 0, 1, 1, 0, 1, 1, 0, 1]),
	}}
