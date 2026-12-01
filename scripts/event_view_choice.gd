extends Button

signal emphasis_refreshed(emphasized: bool)

const Palette = preload("res://scripts/ui_palette.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const UiSkin = preload("res://scripts/ui_skin.gd")
const Text = preload("res://scripts/event_view_text.gd")
const Gilding = preload("res://scripts/ui_gilded_frame.gd")
const Preview = preload("res://scripts/event_preview.gd")

var available: bool = true
var choice_id: String = ""
var choice_label: String = ""
var plate: PanelContainer
var rows: Array[RichTextLabel]
var hovered: bool = false
var _skin := UiSkin.new()

func configure(index: int, definition: Dictionary, lines: Array[Dictionary], reason: String, effect_size: int) -> void:
	choice_id = str(definition["id"])
	choice_label = str(definition["label"])
	available = reason.is_empty()
	name = "Choice%d" % (index + 1)
	set_meta("event_label", choice_label)
	set_meta("cursor_feedback_context", "action" if available else "invalid")
	tooltip_text = reason
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available else Control.CURSOR_FORBIDDEN
	focus_mode = Control.FOCUS_ALL
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	plate = PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.INK_2
	for side: int in range(4): style.set_content_margin(side, 0)
	plate.add_theme_stylebox_override("panel", style)
	add_child(plate)
	_skin.apply_choice_finish(plate, Palette.GOLD_DIM)
	var content := Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(content)
	var title := Label.new()
	title.text = choice_label
	title.position = Vector2(58, 13)
	title.size.x = 472
	title.add_theme_font_override("font", Typography.ui_font())
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Palette.TEXT if available else Palette.TEXT_2)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(title)
	var y: float = 13 + title.get_minimum_size().y
	for line: Dictionary in Preview.display_rows(lines):
		var row: RichTextLabel = Text.label(str(line["text"]), 472, effect_size, Palette.TEXT_2, false, true)
		row.set_meta("event_preview", line.duplicate(true))
		content.add_child(row)
		if line.has("controller_text"):
			preload("res://scripts/input_wording.gd").bind_label(row, {"pointer_text": line["text"], "controller_text": line["controller_text"]})
		row.position = Vector2(58, y + 4)
		y += 4 + Text.height(row)
		rows.append(row)
	if not available:
		var explanation: RichTextLabel = Text.label(reason, 472, 17, Palette.TEXT_3, true)
		content.add_child(explanation)
		explanation.position = Vector2(58, y + 3)
		y += 3 + Text.height(explanation)
		rows.append(explanation)
	# Boxes keep one minimum height so the list holds its rhythm; a choice with
	# nothing under its title (most "Leave" choices) centres in that height
	# instead of leaving an empty band below it.
	var height: float = maxf(78, y + 13)
	var inset: float = (height - (y + 13)) * 0.5
	for child: Node in content.get_children():
		(child as Control).position.y += inset
	custom_minimum_size = Vector2(548, height)
	size = custom_minimum_size
	plate.modulate.a = 1.0 if available else 0.5
	set_meta("key_number", index + 1)
	mouse_entered.connect(func() -> void: hovered = true; refresh_emphasis())
	mouse_exited.connect(func() -> void: hovered = false; refresh_emphasis())
	focus_entered.connect(refresh_emphasis)
	focus_exited.connect(refresh_emphasis)
	# The key disc sits above the retained choice material, under the content.
	content.draw.connect(func() -> void:
		var center := Vector2(29, 27 + inset)
		content.draw_circle(center, 13, Palette.INK_1)
		content.draw_arc(center, 13, 0, TAU, 40, Palette.GOLD_DIM, 1, true)
		var font: Font = Typography.ui_font()
		var numeral: String = str(index + 1)
		content.draw_string(font, center + Vector2(-font.get_string_size(numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x * 0.5, 5), numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Palette.GOLD)
	)

func refresh_emphasis() -> void:
	var emphasized: bool = hovered or has_focus()
	_skin.apply_choice_finish(plate, Palette.GOLD_DIM, emphasized, true)
	queue_redraw()
	emphasis_refreshed.emit(emphasized)

func preview_row_at(point: Vector2) -> Dictionary:
	for row: RichTextLabel in rows:
		var local: Vector2 = row.get_global_transform_with_canvas().affine_inverse() * point
		if Rect2(Vector2.ZERO, row.size).has_point(local):
			return row.get_meta("event_preview", {})
	return {}

func _draw() -> void:
	if available and (hovered or has_focus()):
		Gilding.draw_glow(self, Rect2(Vector2.ZERO, size), Color(Palette.EMBER, 0.28), 22, 3)

func _get_tooltip(at_position: Vector2) -> String:
	return Text.tooltip_at(self, get_global_transform() * at_position)

func _make_custom_tooltip(for_text: String) -> Object:
	# Godot asks for a custom tooltip even where the text is empty (off an icon).
	if for_text.strip_edges().is_empty(): return null
	return Text.Inline.glossary_panel(for_text)
