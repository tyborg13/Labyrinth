extends RefCounted
## Read the live CardWidget's transforms and face children in viewport pixels.

const Sentence = preload("res://scripts/card_face_sentence_view.gd")
const Pattern = preload("res://scripts/aoe_pattern_view.gd")
const Watch = preload("res://scripts/card_widget.gd").TimeCostBadge

class Frame:
	var bounds: Rect2
	var outline: PackedVector2Array
	var transform: Transform2D
	var inverse: Transform2D
	var size: Vector2
	var image: Image
	var margins: Vector4

	func _init(card: CardWidget, frame_image: Image, silhouette: PackedVector2Array) -> void:
		transform = screen_transform(card)
		inverse = transform.affine_inverse()
		size = card.size
		image = frame_image
		var style: StyleBoxTexture = card.get_theme_stylebox("normal")
		margins = Vector4(style.texture_margin_left, style.texture_margin_top, style.texture_margin_right, style.texture_margin_bottom)
		var texture_size: Vector2 = Vector2(image.get_size())
		for point: Vector2 in silhouette:
			var local := Vector2(_map_axis(point.x, texture_size.x, size.x, margins.x, margins.z),
				_map_axis(point.y, texture_size.y, size.y, margins.y, margins.w))
			outline.append(transform * local)
		bounds = _bounds_for(outline)

	static func _bounds_for(polygon: PackedVector2Array) -> Rect2:
		var bounds := Rect2(polygon[0], Vector2.ZERO)
		for point: Vector2 in polygon:
			bounds = bounds.expand(point)
		return bounds

	func paints(point: Vector2) -> bool:
		var local: Vector2 = inverse * point
		if not Rect2(Vector2.ZERO, size).has_point(local):
			return false
		var x: int = floori(_map_axis(local.x, size.x, image.get_width(), margins.x, margins.z))
		var y: int = floori(_map_axis(local.y, size.y, image.get_height(), margins.y, margins.w))
		return image.get_pixel(x, y).a > 0.0

	# StyleBoxTexture's fixed outer slices and stretched middle slice.
	static func _map_axis(value: float, from: float, to: float, near: float, far: float) -> float:
		if value <= near:
			return value
		if value >= from - far:
			return to - (from - value)
		return near + (value - near) * (to - near - far) / (from - near - far)

	func covers(control: Control, rect: Rect2) -> bool:
		var pose: Transform2D = screen_transform(control)
		var overlap: Rect2 = bounds.intersection(pose * rect)
		if not overlap.has_area():
			return false
		var to_local: Transform2D = pose.affine_inverse()
		for y: int in range(floori(overlap.position.y), ceili(overlap.end.y)):
			for x: int in range(floori(overlap.position.x), ceili(overlap.end.x)):
				var pixel := Vector2(x + 0.5, y + 0.5)
				if rect.has_point(to_local * pixel) and paints(pixel):
					return true
		return false

	static func screen_transform(control: Control) -> Transform2D:
		return control.get_viewport().get_stretch_transform() * control.get_global_transform_with_canvas()

var _frame_images: Dictionary
var _frame_silhouettes: Dictionary
var _watch_silhouette: PackedVector2Array

func frame_for(card: CardWidget) -> Frame:
	var style: StyleBoxTexture = card.get_theme_stylebox("normal")
	var key: int = style.texture.get_instance_id()
	if not _frame_images.has(key):
		var image: Image = style.texture.get_image()
		if image.is_compressed():
			image.decompress()
		_frame_images[key] = image
		_frame_silhouettes[key] = _alpha_outline(image)
	return Frame.new(card, _frame_images[key], _frame_silhouettes[key])

# Each occupied pixel sits inside its unit cell. Sample the two edge cells of
# each source row to retain the actual horizontal extremes after rotation.
static func _alpha_outline(image: Image) -> PackedVector2Array:
	var points := PackedVector2Array()
	var used: Rect2i = image.get_used_rect()
	for y: int in range(used.position.y, used.end.y):
		var left: int = used.position.x
		var right: int = used.end.x - 1
		while left <= right and image.get_pixel(left, y).a == 0.0:
			left += 1
		if left > right:
			continue
		while image.get_pixel(right, y).a == 0.0:
			right -= 1
		points.append(Vector2(left, y))
		points.append(Vector2(left, y + 1))
		points.append(Vector2(right + 1, y))
		points.append(Vector2(right + 1, y + 1))
	return Geometry2D.convex_hull(points)

func watch_outline(card: CardWidget) -> PackedVector2Array:
	var badge: Control = card.get_node_or_null("TimeCostBadge")
	if badge == null or not badge.is_visible_in_tree():
		return PackedVector2Array()
	var radius: float = minf(badge.size.x, badge.size.y) * 0.5
	var face: Rect2 = Watch._watch_face_rect(badge.size * 0.5, radius)
	badge.contains_painted_point(face.get_center())
	var image: Image = Watch._watch_pick_image
	if image == null:
		return PackedVector2Array()
	if _watch_silhouette.is_empty():
		_watch_silhouette = _alpha_outline(image)
	var pose: Transform2D = Frame.screen_transform(badge)
	var proportion: Vector2 = face.size / Vector2(image.get_size())
	var outline := PackedVector2Array()
	for point: Vector2 in _watch_silhouette:
		outline.append(pose * (face.position + point * proportion))
	return outline

func outer_bounds(card: CardWidget, frame: Frame) -> Rect2:
	var watch: PackedVector2Array = watch_outline(card)
	if watch.is_empty():
		return frame.bounds
	# The watch also paints a shadow down and to the right.
	var badge: Control = card.get_node("TimeCostBadge")
	var shadow_offset: Vector2 = Frame.screen_transform(badge).basis_xform(Vector2(0.06, 0.10) * minf(badge.size.x, badge.size.y) * 0.5)
	var watch_bounds: Rect2 = Frame._bounds_for(watch)
	return frame.bounds.merge(watch_bounds).merge(Rect2(watch_bounds.position + shadow_offset, watch_bounds.size))

static func covered_title(card: CardWidget, next: Frame) -> bool:
	var label: Label = card.title_label
	var title := Rect2()
	for character: int in range(label.text.length()):
		var rect: Rect2 = label.get_character_bounds(character)
		if rect.has_area():
			title = title.merge(rect) if title.has_area() else rect
	return next.covers(label, title)

static func covered_rules(card: CardWidget, next: Frame) -> bool:
	var summary: Control = card.get("_summary_icon_box")
	return _covered_rule_children(summary, next)

static func _covered_rule_children(node: Control, next: Frame) -> bool:
	if not node.is_visible_in_tree():
		return false
	if node is TextureRect or node is Pattern or node.has_meta("summary_value_suffix"):
		return next.covers(node, Rect2(Vector2.ZERO, node.size))
	if node is Sentence and _covered_drawn_rules(node, next):
		return true
	for child: Node in node.get_children():
		if child is Control and _covered_rule_children(child, next):
			return true
	return false

# Sentence faces paint the icon and number themselves. Read their live draw
# plan from that child, while its pattern children take the ordinary path.
static func _covered_drawn_rules(view: Control, next: Frame) -> bool:
	var plan: Dictionary = view.plan()
	for line: Dictionary in plan.get("lines", []):
		for piece: Dictionary in line["pieces"]:
			var kind: String = piece["kind"]
			var rect := Rect2()
			var x: float = view.size.x * 0.5 + float(piece["x"])
			match kind:
				"icon":
					rect = Rect2(x, float(piece["y"]), float(piece["w"]), float(piece["h"]))
				"number":
					var font: Font = view.get("_style")["text_font"]
					var font_size: int = plan["text_size"]
					rect = Rect2(x, float(piece["baseline"]) - font.get_ascent(font_size), float(piece["w"]), font.get_height(font_size))
			if rect.has_area() and next.covers(view, rect):
				return true
	return false

static func midline_overlap(first: Frame, second: Frame) -> int:
	var shared: Rect2 = first.bounds.intersection(second.bounds)
	var overlap: int = 0
	for x: int in range(floori(shared.position.x), ceili(shared.end.x)):
		var point := Vector2(x + 0.5, shared.get_center().y)
		if first.paints(point) and second.paints(point):
			overlap += 1
	return overlap
