extends RefCounted

# Presentation consumes the ev-01 strings verbatim; only tone and inline-icon
# markup are added here. The rules remain the source of every outcome value.
const Palette = preload("res://scripts/ui_palette.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Inline = preload("res://scripts/inline_icon_text.gd")

static func tone(text: String) -> Color:
	if text.begins_with("Bane:"): return Palette.EVENT_BANE
	if text.begins_with("Blessing:"): return Palette.EVENT_BLESSING
	if text.begins_with("Lose") or text.begins_with("Lost") or text.begins_with("Pay") or text.begins_with("Paid") or text.begins_with("−"): return Palette.EVENT_COST
	if text.begins_with("Gain") or text.begins_with("Heal") or text.begins_with("Choose") or text.begins_with("Next:") or text.begins_with("+"): return Palette.EVENT_GAIN
	return Palette.TEXT_2

static func markup(text: String, toned: bool = false) -> String:
	var output: String = text.replace("[", "[lb]")
	if not toned: return output
	# Random lines keep the percentage prefix neutral and colour each concrete
	# nested effect independently, without changing EventRules' words or order.
	var markers := RegEx.new()
	markers.compile("(?:(?:^|(?<=: )|(?<=\\. ))(?:Bane:|Blessing:|Lose |Lost |Pay |Paid |Gain |Gained |Heal |Healed |Choose |Next:|Nothing|Transform |Reforge |Reveal |Revealed |[+−][0-9]))")
	var matches: Array[RegExMatch] = markers.search_all(output)
	if matches.is_empty(): return "[color=#%s]%s[/color]" % [tone(text).to_html(false), output]
	var result: String = ""
	var cursor: int = 0
	for index: int in range(matches.size()):
		var start: int = matches[index].get_start()
		var end: int = matches[index + 1].get_start() if index + 1 < matches.size() else output.length()
		if start > cursor: result += "[color=#%s]%s[/color]" % [Palette.TEXT_2.to_html(false), output.substr(cursor, start - cursor)]
		var part: String = output.substr(start, end - start)
		result += "[color=#%s]%s[/color]" % [tone(part).to_html(false), part]
		cursor = end
	return result

static func label(text: String, width: float, font_size: int, color: Color = Palette.TEXT, italic: bool = false, toned: bool = false, line_height: float = 1.35) -> RichTextLabel:
	var label := Inline.GlossaryRichLabel.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.bbcode_enabled = true
	label.scroll_active = false
	label.fit_content = true
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("normal_font", Typography.text_font())
	var italics := FontVariation.new()
	italics.base_font = Typography.text_font()
	italics.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
	label.add_theme_font_override("italics_font", italics)
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.add_theme_font_size_override("italics_font_size", font_size)
	label.add_theme_color_override("default_color", color)
	var native_height: float = Typography.text_font().get_height(font_size)
	label.add_theme_constant_override("line_separation", maxi(0, int(round(font_size * line_height - native_height))))
	label.custom_minimum_size.x = width
	label.size.x = width
	_fill_label(label, text, italic, toned)
	label.set_meta("event_source_text", text)
	return label

static func rebalance_choice_detail(label: RichTextLabel, italic: bool = false, toned: bool = false) -> void:
	var line_count: int = label.get_line_count()
	if line_count < 2 or _last_line_word_count(label, line_count) != 1: return
	var text: String = label.get_meta("event_source_text")
	var separator: int = text.strip_edges(false).rfind(" ")
	if separator < 0: return
	# Keep the final pair together in the same shaped rich text, with its
	# existing inline icons, term hints and tone spans.
	var joined: String = text.substr(0, separator) + "\u00a0" + text.substr(separator + 1)
	_fill_label(label, joined, italic, toned)
	if label.get_line_count() != line_count or _last_line_word_count(label, line_count) < 2:
		_fill_label(label, text, italic, toned)

static func _last_line_word_count(label: RichTextLabel, line_count: int) -> int:
	var span: Vector2i = label.get_line_range(line_count - 1)
	var line: String = label.get_parsed_text().substr(span.x, span.y - span.x)
	return line.strip_edges().replace("\u00a0", " ").split(" ", false).size()

static func _fill_label(label: RichTextLabel, text: String, italic: bool, toned: bool) -> void:
	label.clear()
	if italic: label.push_font(label.get_theme_font("italics_font"), label.get_theme_font_size("italics_font_size"))
	if toned:
		var colors := RegEx.new()
		colors.compile("\\[color=(#[0-9a-f]+)\\](.*?)\\[/color\\]")
		for part: RegExMatch in colors.search_all(markup(text, true)):
			label.push_color(Color(part.get_string(1)))
			_append_icons(label, part.get_string(2))
			label.pop()
	else:
		_append_icons(label, text)
	if italic: label.pop()

static func height(label: RichTextLabel) -> float:
	var result: float = maxf(label.get_content_height(), label.get_theme_font("normal_font").get_height(label.get_theme_font_size("normal_font_size")))
	label.size.y = ceilf(result)
	return label.size.y

static func _append_icons(label: RichTextLabel, text: String) -> void:
	Inline.append_to(label, text, 20.0, false)

# Hit-test through the existing event input owners: text must remain transparent
# to choice activation, hover emphasis and controller preview routing.
class OutcomeWell extends PanelContainer:
	func _get_tooltip(at_position: Vector2) -> String:
		return load("res://scripts/event_view_text.gd").tooltip_at(self, get_global_transform() * at_position)
	func _make_custom_tooltip(for_text: String) -> Object:
		if for_text.strip_edges().is_empty(): return null
		return Inline.glossary_panel(for_text)

static func tooltip_at(node: Node, global_point: Vector2) -> String:
	for child: Node in node.get_children():
		if child is RichTextLabel and child.has_meta("event_source_text"):
			var label: RichTextLabel = child
			if label.is_visible_in_tree() and label.get_global_rect().has_point(global_point):
				return label.get_tooltip(label.get_global_transform().affine_inverse() * global_point)
		var found: String = tooltip_at(child, global_point)
		if not found.is_empty(): return found
	return ""
