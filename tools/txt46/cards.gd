extends RefCounted

const Scene = preload("res://scenes/card_widget.tscn")
const Data = preload("res://scripts/game_data.gd")
const Display = preload("res://scripts/card_display_overrides.gd")
const Hover = preload("res://scripts/card_keyword_hover.gd")
const Rites = preload("res://scripts/rite_rules.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Diagram = preload("res://scripts/aoe_pattern_view.gd")
const Size := Vector2(250, 352)

var out: RefCounted
var host: Node


func _init(collector: RefCounted, parent: Node) -> void:
	out = collector
	host = parent


func collect() -> void:
	for id: String in Data.cards():
		var card: Dictionary = Data.card_def(id)
		var surfaces: Array = ["Card face", "Card keyword pop-up"]
		if Rites.is_rite_card(card):
			surfaces[0] = "Rite card"
			var combat: Dictionary = {}
			Rites.start(combat, id, card)
			var chip: Dictionary = Rites.hud_entries(combat)[0]
			out.tooltip("Active Rite chip", id, chip["tooltip"])
		elif Data.card_is_item(id):
			surfaces[0] = "Item card"
			out.add("Item inspection", id, Display.resolved_rules_text(id, {}))
		face(surfaces[0], id, id, {}, surfaces[1])


func face(surface: String, source: String, id: String, state: Dictionary = {}, popups: String = "", definition: Dictionary = {}) -> void:
	var widget: Control = Scene.instantiate()
	widget.size = Size
	widget.configure(id, false, false, true, false, false, true, definition)
	var card: Dictionary = widget.call("_display_card_def")
	Display.apply_projection(widget, card, Display.for_card(id, state, card))
	host.add_child(widget)
	read_widget(surface, source, widget)
	if not popups.is_empty():
		out.entries(popups, source, Hover.entries_for(widget))
	widget.free()


func read_widget(surface: String, source: String, widget: Control) -> void:
	var watch: Control = widget.get("_time_badge")
	if watch != null and watch.visible:
		out.save(surface, source + "/time", "⟦icon:time⟧ %d" % int(watch.get("value")))
		if surface in ["Card face", "Item card", "Rite card"]:
			out.tooltip("Card keyword pop-up", source + "/time", watch.tooltip_text)
	var plan: Dictionary = widget.sentence_face_plan()
	if not plan.is_empty():
		_read_plan(surface, source, plan)
		var sentence: Control = widget.find_child("SentenceFace", true, false)
		for hit: Control in sentence.get_children():
			if surface in ["Card face", "Item card", "Rite card"]:
				out.tooltip("Card keyword pop-up", source + "/" + str(hit.name), hit.tooltip_text)
		return
	var box: Control = widget.get("_summary_icon_box")
	if box != null and box.visible:
		_read_rows(surface, source, box, widget.call("_display_card_def"))
	else:
		var desc: RichTextLabel = widget.get("desc_label")
		if desc != null and desc.visible:
			out.add(surface, source, Icons.card_rules_text(widget.call("_display_card_def")))


func _read_rows(surface: String, source: String, node: Node, definition: Dictionary) -> void:
	if node is HBoxContainer and node.get_child_count() > 0:
		var tokens := PackedStringArray()
		for child: Node in node.get_children():
			if child.has_meta("summary_rules_text"):
				out.add(surface, source, Icons.rite_face_rules_text(definition))
			elif child is Diagram:
				tokens.append("⟦diagram⟧")
			elif child.has_meta("summary_token"):
				var icon: String = child.get_meta("tooltip_loop_route")["icon"]
				var suffix: String = ""
				for value: Node in child.get_children():
					if value.has_meta("summary_value_suffix"): suffix = value.text
				tokens.append(("⟦icon:%s⟧ %s" % [icon, suffix]).strip_edges())
			elif child.name == &"SurfaceCondition":
				var parts := PackedStringArray()
				for piece: Node in child.get_children():
					if piece is TextureRect and piece.texture != null:
						parts.append("⟦icon:%s⟧" % piece.texture.resource_path.get_file().get_basename())
					elif piece is Label:
						parts.append(piece.text)
				tokens.append(" ".join(parts))
			else:
				var words: String = out.control_text(child)
				if not words.is_empty(): tokens.append(words)
		if not tokens.is_empty():
			out.save(surface, source, " · ".join(tokens))
			return
	for child: Node in node.get_children():
		_read_rows(surface, source, child, definition)


func _read_plan(surface: String, source: String, plan: Dictionary) -> void:
	var chip: Dictionary = plan.get("chip", {})
	var items := PackedStringArray()
	for item: Dictionary in chip.get("items", []):
		items.append("⟦icon:%s⟧" % item["icon"] if item["kind"] == "icon" else str(item["text"]))
	out.save(surface, source + "/target", " ".join(items))
	var body := PackedStringArray()
	var markers := RegEx.create_from_string("\\{(pat:)?([^{}]+)\\}")
	for line: Dictionary in plan["lines"]:
		var original: String = line["text"]
		var text: String = original
		for match_token: RegExMatch in markers.search_all(original):
			var key: String = match_token.get_string(2)
			var token_kind: String = "diagram" if not match_token.get_string(1).is_empty() else "icon"
			text = text.replace(match_token.get_string(), "⟦%s:%s⟧" % [token_kind, key])
		body.append(text.replace("#", "").replace("~", " "))
	for item: Dictionary in plan.get("under", {}).get("items", []):
		body.append("⟦diagram:%s⟧" % item["pattern"] if item["kind"] == "pattern" else str(item.get("text", "")))
	out.save(surface, source, " ".join(body))
