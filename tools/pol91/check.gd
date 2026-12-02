extends SceneTree

const Book = preload("res://scripts/grimoire_panel.gd")
const CreaturePage = preload("res://scripts/grimoire_creature_page.gd")
const GameData = preload("res://scripts/game_data.gd")
const Inspection = preload("res://scripts/pre_battle_inspection_view.gd")
const KnownMove = preload("res://scripts/known_move_text.gd")
const Patterns = preload("res://scripts/pattern_text.gd")
const RunScene = preload("res://scripts/run_scene.gd")

const BASE_DEPTH: int = 1
const EFFECT_WIDTH: float = 410.0
const IMAGE_PLACEHOLDER: String = " "
const TEST_IMAGE_SIZE := Vector2i(12, 20)
const TEST_IMAGE_WIDTH_DELTA: int = 100
const STRIP_TOKEN: String = "@pattern(cross)"
const STRIP_CASES := {
	"middle": ["Melee 7 · @pattern(cross) · Range 1", "Melee 7 · Range 1"],
	"first": ["@pattern(cross) · Range 1", "Range 1"],
	"last": ["Melee 7 · @pattern(cross)", "Melee 7"],
	"alone": [STRIP_TOKEN, ""],
	"consecutive": ["Melee 7 · @pattern(cross) · @pattern(cross) · Range 1", "Melee 7 · Range 1"],
	"prose prefix": ["@pattern(cross) Melee 7", "Melee 7"],
	"attached punctuation": ["Range 5 · @pattern(cross), then Melee 4", "Range 5, then Melee 4"],
	"plain": ["  Melee 7 · Range 1  ", "  Melee 7 · Range 1  "],
}

var _failures: int
var _move_count: int
var _pattern_moves: int
var _token_count: int
var _empty_rows: int

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var host := RunScene.new()
	var book := Book.new()
	host.set("_pre_battle_preview_run_state", {"combat_state": {"room_depth": BASE_DEPTH, "enemies": []}})
	for id: String in GameData.enemies():
		_check_creature(host, book, id)
	book.free()
	host.free()

	for name: String in STRIP_CASES:
		var test: Array = STRIP_CASES[name]
		var actual: String = Patterns.strip(test[0])
		_expect(actual == test[1], "strip %s yielded %s (expected %s)" % [name, JSON.stringify(actual), JSON.stringify(test[1])])
	_expect(_pattern_moves > 0, "Catalog must exercise pattern move rows")
	print("POL91 CATALOG: %d creatures, %d moves, %d pattern rows, %d pattern tokens, %d empty-part rows" % [
		GameData.enemies().size(), _move_count, _pattern_moves, _token_count, _empty_rows])
	print("POL91 CHECK: %s" % ("PASS" if _failures == 0 else "FAIL (%d failures)" % _failures))
	quit(0 if _failures == 0 else 1)

func _check_creature(host: Control, book: Control, id: String) -> void:
	var definition: Dictionary = GameData.enemy_def(id)
	var intents: Array = definition.get("intents", [])
	if intents.is_empty(): return
	var catalog := VBoxContainer.new()
	CreaturePage._add_moves(book, catalog, id)
	var catalog_rows: Array[Node] = catalog.find_children("*", "RichTextLabel", true, false)
	var panel: Control = Inspection.build(host, {"type": id, "hp": definition["max_hp"]}, true)
	var rows: Node = panel.find_child("PreBattleKnownMoves", true, false)
	var live_intents: Array = host.call("_pre_battle_known_enemy_intents", id)
	_expect(catalog_rows.size() == intents.size() and rows.get_child_count() == live_intents.size(), id + " move counts")
	for catalog_index: int in range(mini(catalog_rows.size(), intents.size())):
		var base: Dictionary = KnownMove.base_intent(intents[catalog_index], intents)
		var base_rows: Array = KnownMove.rows(base, {"type": id}, {}, true)
		var summary: String = KnownMove.summary(base, base_rows, KnownMove.display_icon(base, base_rows))
		var context: String = "%s/%s (%s)" % [id, base["id"], base["name"]]
		var index: int = live_intents.find_custom(func(entry: Dictionary) -> bool: return entry["id"] == base["id"])
		if index < 0:
			_expect(Patterns.matches(summary).is_empty(), context + " pattern move is missing from the base preview")
			continue
		if not _expect(index < rows.get_child_count(), context + " preview row"):
			continue
		var effect: Control = rows.get_child(index).find_child("PreBattleMoveEffect", true, false)
		_check_row(effect, catalog_rows[catalog_index], summary, context)
	panel.free()
	catalog.free()

func _check_row(effect: Control, catalog: RichTextLabel, summary: String, context: String) -> void:
	_move_count += 1
	if not _expect(effect is Label or effect is RichTextLabel, context + " effect node"):
		return
	var shown: String = effect.get_parsed_text() if effect is RichTextLabel else effect.text
	var tokens: Array[RegExMatch] = Patterns.matches(summary)
	# A real inline image contributes one space to Godot's parsed text.
	# Count that image slot as a part before checking the separator boundaries.
	var parts_text: String = shown
	var with_slots: String = summary
	var without_slots: String = summary
	for index: int in range(tokens.size() - 1, -1, -1):
		var token: RegExMatch = tokens[index]
		var start: int = token.get_start()
		var end: int = token.get_end()
		with_slots = with_slots.left(start) + IMAGE_PLACEHOLDER + with_slots.substr(end)
		without_slots = without_slots.left(start) + without_slots.substr(end)
	var inline_images: bool = effect is RichTextLabel and shown == with_slots \
		and effect.get_total_character_count() == without_slots.length() + tokens.size()
	if inline_images:
		parts_text = summary
	if not _expect(not _has_empty_part(parts_text), "EMPTY PART %s: %s" % [context, shown]):
		_empty_rows += 1
	if tokens.is_empty():
		_expect(effect is Label, context + " retains the plain Label")
		return
	_pattern_moves += 1
	_token_count += tokens.size()
	_expect(inline_images, context + " shows one inline diagram at each token")
	_expect(catalog.get_parsed_text() == with_slots, context + " Grimoire diagram positions match the source markup")
	_expect(_words(shown) == _words(catalog.get_parsed_text()), context + " uses the same Grimoire wording")
	if effect is RichTextLabel:
		_expect(shown == catalog.get_parsed_text(), context + " matches the Grimoire including separators")
		_check_style(effect, context)
		_check_images(effect, tokens, context)

func _has_empty_part(text: String) -> bool:
	if not text.contains("·"): return false
	for part: String in text.split("·"):
		if part.strip_edges().is_empty(): return true
	return false

func _words(text: String) -> PackedStringArray:
	return text.replace("·", " ").split(" ", false)

func _check_style(effect: RichTextLabel, context: String) -> void:
	var plain: Label = Inspection.rules_label("", "Reference", EFFECT_WIDTH)
	_expect(effect.get_theme_font("normal_font") == plain.get_theme_font("font")
		and effect.get_theme_font_size("normal_font_size") == plain.get_theme_font_size("font_size")
		and effect.get_theme_color("default_color") == plain.get_theme_color("font_color")
		and effect.custom_minimum_size == plain.custom_minimum_size
		and effect.size_flags_horizontal == plain.size_flags_horizontal
		and effect.autowrap_mode == plain.autowrap_mode, context + " matches the plain rules label style and width")
	_expect(effect.fit_content and not effect.scroll_active and effect.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and effect.focus_mode == Control.FOCUS_NONE, context + " fits content and leaves input with the row")
	plain.free()

func _check_images(effect: RichTextLabel, tokens: Array[RegExMatch], context: String) -> void:
	# Parsed text uses spaces for images. Resize the actual image items to count
	# them independently of literal spaces and check their summed original width.
	var parent: Node = effect.get_parent()
	parent.remove_child(effect)
	root.add_child(effect)
	effect.autowrap_mode = TextServer.AUTOWRAP_OFF
	var original_width: int = effect.get_content_width()
	var font_size: float = effect.get_theme_font_size("normal_font_size")
	var expected_image_width: int = 0
	for token: RegExMatch in tokens:
		var texture: Texture2D = Patterns.texture(token, font_size)
		if _expect(texture != null, context + " has a texture for " + token.get_string()):
			expected_image_width += texture.get_width()
	var placeholder := PlaceholderTexture2D.new()
	placeholder.size = TEST_IMAGE_SIZE
	effect.update_image(null, RichTextLabel.UPDATE_SIZE, placeholder, TEST_IMAGE_SIZE.x, TEST_IMAGE_SIZE.y)
	var with_uniform_images: int = effect.get_content_width()
	effect.update_image(null, RichTextLabel.UPDATE_SIZE, placeholder,
		TEST_IMAGE_SIZE.x + TEST_IMAGE_WIDTH_DELTA, TEST_IMAGE_SIZE.y)
	_expect(effect.get_content_width() - with_uniform_images == tokens.size() * TEST_IMAGE_WIDTH_DELTA,
		context + " contains exactly one image item per token")
	_expect(with_uniform_images - original_width == tokens.size() * TEST_IMAGE_SIZE.x - expected_image_width,
		context + " uses the Grimoire's image sizing at the rules font size")
	effect.free()

func _expect(condition: bool, message: String) -> bool:
	if not condition:
		_failures += 1
		print("POL91 FAILURE: " + message)
	return condition
