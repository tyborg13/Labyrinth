extends RefCounted

const Patterns = preload("res://scripts/pattern_text.gd")
const STRIP_TOKEN: String = "@pattern(cross)"
const MEASURE_WIDTH: float = 1.0

static func visible_text(row: Node) -> String:
	if row is Label: return row.text
	if not row is RichTextLabel: return ""
	var text: String = row.get_parsed_text()
	var offsets: PackedInt32Array = _image_offsets(row, text)
	# Strip only cares about the token's position. The pattern shape is immaterial.
	for index: int in range(offsets.size() - 1, -1, -1):
		var offset: int = offsets[index]
		text = text.left(offset) + STRIP_TOKEN + text.substr(offset + 1)
	return Patterns.strip(text)

static func inline_image_count(row: Node) -> int:
	return _image_offsets(row, row.get_parsed_text()).size() if row is RichTextLabel else 0

static func _image_offsets(row: RichTextLabel, text: String) -> PackedInt32Array:
	var detached: bool = not row.is_inside_tree()
	var parent: Node = row.get_parent()
	var child_index: int = row.get_index() if parent != null else -1
	var size: Vector2 = row.size
	var fit_content: bool = row.fit_content
	row.fit_content = false
	if detached:
		if parent != null: parent.remove_child(row)
		(Engine.get_main_loop() as SceneTree).root.add_child(row)

	# Parsed text gives diagrams and spaces the same character. With one glyph
	# per line, a diagram has its own range and is wider than a literal space.
	var minimum: Vector2 = row.custom_minimum_size
	var wrap: TextServer.AutowrapMode = row.autowrap_mode
	var trim: int = row.autowrap_trim_flags
	row.custom_minimum_size.x = 0.0
	row.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	row.autowrap_trim_flags = 0
	row.size.x = MEASURE_WIDTH
	var font: Font = row.get_theme_font("normal_font")
	var font_size: int = row.get_theme_font_size("normal_font_size")
	var space_width: int = ceili(font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var offsets := PackedInt32Array()
	for line: int in range(row.get_line_count()):
		var chars: Vector2i = row.get_line_range(line)
		if chars.x >= 0 and chars.x < text.length() and chars.y == chars.x + 1 \
			and text[chars.x] == " " and row.get_line_width(line) > space_width:
			offsets.append(chars.x)

	row.autowrap_trim_flags = trim
	row.autowrap_mode = wrap
	row.custom_minimum_size = minimum
	row.size = size
	if detached:
		row.get_parent().remove_child(row)
		if parent != null:
			parent.add_child(row)
			parent.move_child(row, child_index)
	row.fit_content = fit_content
	return offsets
