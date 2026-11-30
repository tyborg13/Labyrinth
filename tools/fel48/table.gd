extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Book = preload("res://scripts/grimoire_panel.gd")
const CreaturePage = preload("res://scripts/grimoire_creature_page.gd")
const Inspection = preload("res://scripts/pre_battle_inspection_view.gd")
const KnownMove = preload("res://scripts/known_move_text.gd")
const Loop = preload("res://scripts/tooltip_loop_context.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Settings = preload("res://scripts/settings_store.gd")
const RunScene = preload("res://scripts/run_scene.gd")
const PROOF_SIZE := Vector2i(1920, 1080)
const PROOF_CENTER := Vector2(800, 460)
const PROOF_TILE := Vector2i(4, 4)
const PROOF_ACTOR: String = "enemy_1"
const GRID_EDGE: int = 9
const PROOF_HERO_HP: int = 30

var _board := Board.new()
var _book := Book.new()
var _host := RunScene.new()
var _surface: SubViewport
var _font: Font

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var config: Dictionary = Settings.default_settings()
	config["ui_scale"] = 1.0
	Settings.apply_settings(config, null, false)
	_surface = SubViewport.new()
	_surface.size = PROOF_SIZE
	root.add_child(_surface)
	_board.size = Vector2(PROOF_SIZE)
	_font = _board.get_theme_default_font()
	if _board.has_method("_rows_below_intent_title") and not _check_match_rules():
		push_error("FEL48 title comparison edge cases failed.")
		quit(1)
		return
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/enemies.json"))
	var grid: Array = []
	for index: int in range(GRID_EDGE):
		var tiles: Array = []
		tiles.resize(GRID_EDGE)
		tiles.fill("stone")
		grid.append(tiles)
	var receipts: Dictionary = {}
	var move_count: int = 0
	for enemy_id: String in catalog:
		var definition: Dictionary = catalog[enemy_id]
		var intents: Array = definition.get("intents", [])
		if intents.is_empty(): continue
		var pages := VBoxContainer.new()
		pages.size.x = Book.GRIMOIRE_DETAIL_PAGE_WIDTH
		_surface.add_child(pages)
		CreaturePage._add_moves(_book, pages, enemy_id)
		var moves: Control = pages.find_child("GrimoireMoves", true, false)
		var popups := VBoxContainer.new()
		_surface.add_child(popups)
		var unit: Dictionary = {"type": enemy_id, "id": 1, "key": PROOF_ACTOR, "role": "enemy",
			"pos": PROOF_TILE, "hp": definition["max_hp"], "max_hp": definition["max_hp"],
			"boss_bar": bool(definition.get("boss_bar", definition.get("boss", false)))}
		for intent: Dictionary in intents:
			var known: Dictionary = KnownMove.base_intent(intent, intents)
			var popup: Control = Inspection.build_move(_host, known, Loop.enemy_unit(unit), unit)
			popups.add_child(popup)
		await process_frame
		await process_frame
		for index: int in range(intents.size()):
			var intent: Dictionary = intents[index]
			unit["intent"] = intent
			_board.combat_state = {"grid": grid, "enemies": [unit], "player": {"pos": PROOF_TILE + Vector2i.RIGHT, "hp": PROOF_HERO_HP}}
			var key: String = "%s/%s/" % [enemy_id, intent["id"]]
			_board._hover_tile = PROOF_TILE
			_board.presentation = {}
			receipts[key + "board"] = _board_receipt(unit)
			_board._hover_tile = Vector2i(-1, -1)
			_board.presentation = {"expanded_enemy_actor_keys": [PROOF_ACTOR]}
			receipts[key + "portrait"] = _board_receipt(unit)
			receipts[key + "board_popup_measurement"] = _popup_receipt(unit)
			var known: Dictionary = KnownMove.base_intent(intent, intents)
			var source_rows: Array = KnownMove.rows(known, unit, {}, true)
			var grimoire: Control = moves.get_child(1 + index * 2)
			var popup: Control = popups.get_child(index)
			receipts[key + "grimoire"] = _control_receipt(grimoire, grimoire.get_child(1), known, source_rows)
			receipts[key + "intent_popup"] = _control_receipt(popup, popup.get_child(0).get_child(1), known, source_rows)
			move_count += 1
		pages.free()
		popups.free()
	_book.free()
	_host.free()
	_board.free()
	_surface.free()
	var output := FileAccess.open(OS.get_environment("FEL48_TABLE"), FileAccess.WRITE)
	if output == null:
		push_error("FEL48_TABLE must identify a writable output file.")
		quit(1)
		return
	output.store_string(JSON.stringify(receipts, "\t"))
	print("FEL48 TABLE moves=%d surfaces=%d" % [move_count, receipts.size()])
	quit(0)

func _check_match_rules() -> bool:
	var exact: Dictionary = Icons.icon_text_token("burrow", "  bUrRoW  ", "Burrow\nTooltip")
	exact["modifiers"] = [{"label": "Proof modifier", "value": 1}]
	var numeric: Dictionary = Icons.token_for("burrow", 2)
	var longer: Dictionary = Icons.icon_text_token("burrow", "After Burrow")
	var no_icon: Dictionary = Icons.text_token("Burrow")
	var raw: Array = [[exact, numeric, longer, no_icon]]
	var shown: Array = _board.call("_rows_below_intent_title", raw, " BURROW ")
	var numeric_title: Array = _board.call("_rows_below_intent_title", [[numeric]], "2")
	var hidden: Dictionary = shown[0][0]
	var ok: bool = (
		_board.call("_intent_token_visible_text", hidden) == ""
		and not exact.has("hide_intent_title_word")
		and shown[0].slice(1) == raw[0].slice(1)
		and numeric_title == [[numeric]]
		and hidden["icon"] == exact["icon"]
		and hidden["tone"] == exact["tone"]
		and hidden["modifiers"] == exact["modifiers"]
		and Icons.token_tooltip(hidden) == Icons.token_tooltip(exact)
		and Icons.plain_text_for_rows(shown) == Icons.plain_text_for_rows(raw)
	)
	print("FEL48 MATCH RULES %s (trimmed case-insensitive whole word, numeric and longer captions, iconless word, tooltip, modifiers, plain text)" % ("PASS" if ok else "FAIL"))
	return ok

func _board_receipt(unit: Dictionary) -> Dictionary:
	var context: Dictionary = {}
	var layout: Dictionary
	if unit["boss_bar"]:
		layout = _board._boss_intent_layout(unit, PROOF_CENTER, [], _font, context)
	else:
		layout = _board._enemy_hud_layout(unit, PROOF_CENTER, [], _font, context)
	return _token_receipt(layout["intent_name"], layout["rows"],
		[layout["intent_rect"], layout["line_rects"], layout["occupied_rects"], context["lines"].keys(), layout["side"]])

func _popup_receipt(unit: Dictionary) -> Dictionary:
	var intent: Dictionary = unit["intent"]
	var title: String = _board._intent_display_name(intent)
	var rows: Array = _board._intent_rows_for_unit(unit, intent)
	var width: float = _board._enemy_intent_popup_width(intent, rows, _font)
	if _board.has_method("_rows_below_intent_title"):
		rows = _board.call("_rows_below_intent_title", rows, title)
	var bounds: Rect2 = _board._enemy_intent_rect_for_line_count(PROOF_CENTER,
		_board._unit_health_bar_rect(unit, PROOF_CENTER), rows.size() + int(not title.is_empty()), width)
	var widths: Array = []
	for row: Array in rows:
		widths.append(_board._token_row_width(row, Board.INTENT_POPUP_ICON_SIZE, Board.INTENT_POPUP_ROW_FONT_SIZE, _font))
	return _token_receipt(title, rows, [bounds, widths])

func _token_receipt(title: String, rows: Array, rects: Array) -> Dictionary:
	var visible: Array = []
	var raw: Array = []
	var widths: Array = []
	var no_icon := PackedStringArray()
	for row: Array in rows:
		var values := PackedStringArray()
		var tokens: Array = []
		for token: Dictionary in row:
			var word: String = Icons.token_value_text(token)
			var icon: String = str(token.get("icon", ""))
			if not word.is_empty() and word.strip_edges().nocasecmp_to(title.strip_edges()) == 0 and Icons.icon_path(icon).is_empty():
				no_icon.append(word)
			values.append(_board.call("_intent_token_visible_text", token) if _board.has_method("_intent_token_visible_text") else word)
			var original: Dictionary = token.duplicate()
			original.erase("hide_intent_title_word")
			tokens.append(original)
		visible.append(values)
		raw.append(tokens)
		widths.append(_board._token_row_width(row, Board.INTENT_POPUP_ICON_SIZE, Board.INTENT_POPUP_ROW_FONT_SIZE, _font))
	return {"title": title, "visible": visible, "rects": var_to_str(rects), "tokens": var_to_str(raw),
		"widths": widths, "no_icon": no_icon, "plain": Icons.plain_text_for_rows(rows, true)}

func _control_receipt(row: Control, column: Control, intent: Dictionary, source_rows: Array) -> Dictionary:
	var title: Label = column.get_child(0)
	var visible: Array = []
	var rects: Array = [row.get_rect(), column.get_rect(), title.get_rect()]
	for index: int in range(1, column.get_child_count()):
		var detail: Control = column.get_child(index)
		if not detail.visible: continue
		# Known Moves can show extra beats and guardian prose after its effect.
		var lines: Array = []
		_read_text(detail, lines)
		visible.append(lines)
		rects.append(detail.get_rect())
	return {"title": title.text, "visible": visible, "rects": var_to_str(rects),
		"tokens": var_to_str(source_rows), "tooltip": row.tooltip_text,
		"plain": KnownMove.summary(intent, source_rows)}

func _read_text(node: Control, lines: Array) -> void:
	if not node.visible: return
	if node is Label: lines.append(node.text)
	if node is RichTextLabel: lines.append(node.get_parsed_text())
	for child: Node in node.get_children():
		if child is Control: _read_text(child, lines)
