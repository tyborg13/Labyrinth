extends RefCounted

const Data = preload("res://scripts/game_data.gd")
const CardHover = preload("res://scripts/card_keyword_hover.gd")
const Events = preload("res://scripts/event_rules.gd")
const Glossary = preload("res://scripts/glossary.gd")
const AssetLoader = preload("res://scripts/asset_loader.gd")
const Inline = preload("res://scripts/inline_icon_text.gd")
const Known = preload("res://scripts/known_move_text.gd")
const Library = preload("res://scripts/grimoire_library.gd")
const Omens = preload("res://scripts/omen_rules.gd")
const OmenBadges = preload("res://scripts/omen_badges.gd")
const Rites = preload("res://scripts/rite_rules.gd")

const COMPACT_RITE := "thorn_crown_pact"
const UNPREFIXED_RITE := "rite_of_noon"
const DREAD := "dread"
const WIDOW_THREAD := "widow_thread"
const RELICS_ENTRY := "basic:relics"
const WHITEOUT_INTENT := "whiteout_lance"
const WHITEOUT_MARKUP := "Melee 6 @pattern(body_cross:3) · Range 3 · Ice · On Ice: also Stagger 6"
const BOOK_PAGES := {
	"omen:leaden_limbs": ["grimoire_omen", "Your first turn in each combat has 1 less Movement.", "Lasts 3 combats."],
	"combat:board": ["grimoire_board", "Cards target board tiles. Card previews show legal targets, affected tiles and projected results."],
	"combat:turn_clock": ["grimoire_turn_clock", "Spending Time makes a unit's next turn come later."],
	"keyword:time": ["grimoire_time", "Each of your first 2 unused Card Plays adds 5 Time to your next turn."],
}

static func check_singular_omen(probe: SceneTree) -> void:
	var definition: Dictionary = Data.omen_def(DREAD)
	var saved_count: int = definition["fights"]
	# Exercise the singular form through the real preview and entry factories.
	# Restore the in-memory value before returning control to the scene tree.
	definition["fights"] = 1
	var state: Dictionary = Omens.add({}, DREAD)
	var badge := OmenBadges.Badge.new()
	badge.update_entry(Omens.active(state)[0])
	var panel := badge._make_custom_tooltip(badge.tooltip_text) as Control
	probe._viewport.add_child(panel)
	probe._expect(badge.tooltip_text.ends_with("1 combat left") and probe.visible_words(panel).contains("1 combat left"), "Singular badge copy matches in both tooltips.")
	var effect: Dictionary = {"type": "omen", "id": DREAD}
	var preview: String = Events.effect_lines({}, [effect])[0]
	var result: String = Events.outcome_lines({"event_state": {"outcomes": [effect.merged({"fights": 1})]}})[0]
	var entry: Dictionary = Library.omen_entries().filter(func(page: Dictionary) -> bool: return page.get("omen_id") == DREAD)[0]
	definition["fights"] = saved_count
	probe._expect(preview.ends_with("(1 combat)") and result == "Bane: Dread (1 combat)." and entry["body"].back() == "Lasts 1 combat.", "Singular preview, result and Grimoire duration use combat.")
	panel.queue_free()
	badge.free()
	print("TXT47 SINGULAR CHECK: " + result + " " + entry["body"].back())

static func check_rite_bodies(probe: SceneTree) -> void:
	var rule: String = Glossary.definition("rite")
	var compact: Array = Library._card_entry_body(COMPACT_RITE, Data.card_def(COMPACT_RITE))
	probe._expect(compact.size() == 2 and compact.back() == rule, "Compact Rite body uses the glossary definition verbatim.")
	var entry: Dictionary = Library.entry_def(Library.magick_entry_id(probe.RITE_ID))
	var notes: String = (entry["body"] as Array).back()
	probe._expect(notes.begins_with(rule + " ") and not notes.contains(".."), "Full Rite notes fit the glossary definition into the notes' punctuation.")
	var state: Dictionary = {}
	var card: Dictionary = Data.card_def(UNPREFIXED_RITE)
	Rites.start(state, UNPREFIXED_RITE, card)
	var text: String = Rites.hud_entries(state)[0]["tooltip"]
	probe._expect(text.split("\n")[1] == card["description"], "Stored descriptions without the prefix are preserved verbatim.")
	print("TXT47 RITE GLOSSARY CHECK: " + rule)

static func pages(probe: SceneTree, scene: Node) -> void:
	var rite_entry: String = Library.magick_entry_id(probe.RITE_ID)
	var creature_entry: String = "enemy:" + str(probe.DRAGON_OPTIONS["dragon_id"])
	scene._unlock_grimoire_entries(BOOK_PAGES.keys() + [rite_entry, creature_entry])
	scene._open_grimoire_overlay()
	var book: Control = scene._grimoire_scrim
	for id: String in BOOK_PAGES:
		scene._on_grimoire_entry_pressed(id)
		await probe._settle()
		var body: RichTextLabel = book._grimoire_detail_body
		var text: String = body.get_parsed_text()
		var expected: Array = BOOK_PAGES[id]
		await probe.capture_state(expected[0], book, expected.slice(1).all(func(copy: String) -> bool: return text.contains(copy)), text)
	await _widow_thread(probe, scene, book)

	scene._on_grimoire_entry_pressed(rite_entry)
	await probe._settle()
	var card: CardWidget
	for child: Node in book._grimoire_detail_content.find_children("*", "Control", true, false):
		if child is CardWidget and child.card_id == probe.RITE_ID:
			card = child
			break
	if card == null:
		probe._fail("The Rite Grimoire entry did not render its card.")
	else:
		var rule: String = Glossary.definition("rite")
		var entries: Array[Dictionary] = CardHover.entries_for(card)
		var rite_index: int = entries.find_custom(func(entry: Dictionary) -> bool: return entry.get("glossary_key") == "rite")
		if rite_index < 0:
			probe._fail("The rendered Grimoire card did not expose its Rite keyword.")
		else:
			var panel := card._make_custom_tooltip(entries[rite_index]["tooltip"]) as Control
			await probe.place_tooltip(panel, card)
			await probe.capture_state("grimoire_rite", panel, probe.visible_words(panel).contains(rule), rule)
			panel.queue_free()

	scene._on_grimoire_entry_pressed(creature_entry)
	await probe._settle()
	var moves: Node = book.find_child("GrimoireMoves", true, false)
	if moves == null:
		probe._fail("Iskaldra's Grimoire page did not render its Moves section.")
	else:
		var scroll: ScrollContainer = book._grimoire_detail_scroll
		scroll.scroll_vertical = ceili(scroll.get_v_scroll_bar().max_value)
		await probe._settle()
		var shatterstorm: RichTextLabel
		var whiteout: RichTextLabel
		for summary: Node in moves.find_children("*", "RichTextLabel", true, false):
			var plain: String = summary.get_parsed_text().replace("\ufffc", "").replace("\u00a0", " ")
			var text: String = " ".join(plain.split(" ", false))
			if text == probe.MOVE_TEXT: shatterstorm = summary
			if text == probe.WHITEOUT_TEXT: whiteout = summary
		var within_scroll: Rect2 = scroll.get_global_rect().grow(1)
		var valid: bool = shatterstorm != null and whiteout != null and within_scroll.encloses(shatterstorm.get_global_rect())
		valid = valid and within_scroll.encloses(whiteout.get_global_rect()) and _whiteout_markup() == WHITEOUT_MARKUP
		await probe.capture_state("grimoire_iskaldra", shatterstorm, valid, probe.MOVE_TEXT + "\n" + _whiteout_markup())
	scene._close_grimoire_overlay()

static func _widow_thread(probe: SceneTree, scene: Node, book: Control) -> void:
	# The shipped book has a general Relics page. Reuse that parchment page
	# with the live relic's exact copy for this capture.
	var entries: Dictionary = Library._entry_map_ref()
	var page: Dictionary = entries[RELICS_ENTRY]
	var relic: Dictionary = Data.relic_def(WIDOW_THREAD)
	entries[RELICS_ENTRY] = page.merged({"title": relic["name"], "body": [relic["description"]]}, true)
	scene._on_grimoire_entry_pressed(RELICS_ENTRY)
	book._grimoire_detail_icon.texture = AssetLoader.load_texture(relic["icon_path"])
	book.refresh_input_wording()
	await probe._settle()
	var body: RichTextLabel = book._grimoire_detail_body
	var words: String = body.get_parsed_text().replace("\ufffc", "").replace("\u00a0", " ")
	var copy: String = " ".join(words.split(" ", false))
	var valid: bool = book._grimoire_detail_title.text == relic["name"] and body.is_visible_in_tree() \
		and copy == Inline.plain_text(relic["description"]) and body.get_script() == Inline.GlossaryRichLabel \
		and body.get_meta("inline_concept_keys", []).has("illusion") and body.get_meta("inline_concept_keys", []).has("expose")
	await probe.capture_state("grimoire_relic_widow_thread", book, valid, copy)
	entries[RELICS_ENTRY] = page

static func _whiteout_markup() -> String:
	var unit: Dictionary = {"type": "iskaldra"}
	for intent: Dictionary in Data.enemy_def(unit["type"])["intents"]:
		if intent["id"] != WHITEOUT_INTENT: continue
		var rows: Array = Known.rows(intent, unit, {}, true)
		return Known.summary(intent, rows, Known.display_icon(intent, rows))
	return ""
