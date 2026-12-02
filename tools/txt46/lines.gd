extends RefCounted
## Text from production labels/builders. A bracketed icon or diagram is a
## transcription of a graphic, with its production identity where available.

const Inline = preload("res://scripts/inline_icon_text.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Patterns = preload("res://scripts/pattern_text.gd")
const Glossary = preload("res://scripts/glossary.gd")
const Syntax = preload("res://scripts/inline_token_syntax.gd")

var _spaces := RegEx.create_from_string("[ \\t]+")

var records: Array[Dictionary]
var _seen: Dictionary = {}


func add(surface: String, id: String, markup: String) -> void:
	var displayed: String = Patterns.display_rules(markup)
	var tokens: Array[RegExMatch] = Syntax.tokens(displayed)
	tokens.append_array(Patterns.matches(displayed))
	tokens.sort_custom(func(a: RegExMatch, b: RegExMatch) -> bool: return a.get_start() < b.get_start())
	var cursor: int = 0
	var annotated: String = ""
	for token: RegExMatch in tokens:
		annotated += displayed.substr(cursor, token.get_start() - cursor)
		var kind: String = token.get_string(1)
		var key: String = token.get_string(2)
		if token.get_string().begins_with("@pattern("):
			annotated += "⟦diagram:%s⟧" % token.get_string().trim_prefix("@pattern(").trim_suffix(")")
		elif kind == "icon" and not Glossary.lookup(key).is_empty():
			annotated += "⟦icon:%s⟧" % key
		elif kind == "term" and Glossary.lookup(key).get("icon") != null:
			annotated += "⟦icon:%s⟧@kw(%s)" % [key, token.get_string().trim_prefix("@term(").trim_suffix(")")]
		else:
			annotated += token.get_string()
		cursor = token.get_end()
	annotated += displayed.substr(cursor)
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	Inline.apply_to(label, annotated)
	var visible: String = label.get_parsed_text()
	label.free()
	save(surface, id, visible, displayed)


func save(surface: String, id: String, visible: String, markup: String = "") -> void:
	var cleaned: String = visible.replace("\uFFFC", "").replace("\u00a0", " ").replace("\u200b", "").strip_edges()
	if cleaned.is_empty(): return
	var visible_lines: PackedStringArray = cleaned.split("\n")
	var source_lines: PackedStringArray = markup.split("\n")
	for index: int in range(visible_lines.size()):
		var line: String = _spaces.sub(visible_lines[index], " ", true).strip_edges()
		if line.is_empty(): continue
		var source: String = source_lines[index] if visible_lines.size() == source_lines.size() else markup
		var key: Array = [surface, id, line, Inline.concept_keys(source), Inline.icon_keys(source)]
		if _seen.has(key): continue
		_seen[key] = true
		records.append({"surface": surface, "id": id, "text": line, "markup": source})


func control_text(node: Node) -> String:
	if node is RichTextLabel: return node.get_parsed_text()
	if node is Label or node is Button: return node.text
	return ""


func controls(surface: String, id: String, node: Node, skip: Array = []) -> void:
	if node is Control and not node.visible: return
	var words: String = control_text(node)
	if not words.is_empty() and not words in skip:
		var markup: String = str(node.get_meta("event_source_text", ""))
		if markup.is_empty():
			save(surface, id, words)
		else:
			add(surface, id, markup)
	for child: Node in node.get_children():
		controls(surface, id, child, skip)


func tooltip(surface: String, id: String, text: String) -> void:
	if text.is_empty(): return
	# Native tooltips put the title above the description.
	var parts: PackedStringArray = text.split("\n", true, 1)
	add(surface, id, parts[-1])


func entries(surface: String, id: String, panels: Array) -> void:
	for panel: Dictionary in panels:
		var words: String = str(panel.get("display_description", panel.get("description", "")))
		add(surface, id + "/" + str(panel.get("glossary_key", panel.get("icon", ""))), words)


func intent_rows(surface: String, id: String, rows: Array) -> void:
	for row: Array in rows:
		add(surface, id, Icons.plain_text_for_tokens(row, true))
