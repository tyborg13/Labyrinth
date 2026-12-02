extends RefCounted

const Glossary = preload("res://scripts/glossary.gd")
const ShopSuite = preload("res://tests/suites/scavenger_shop_suite.gd")
const RITE_ID := "rite_of_tailwinds"
const Library = preload("res://scripts/grimoire_library.gd")
const RULE := "Rite: gain 1 Movement each turn. Your Push and Pull move targets 1 tile farther."
const FACE := "Gain 1 Movement each turn. Your Push and Pull move targets 1 tile farther."
const TERMS := ["rite", "movement", "push", "pull"]
const OLD_RULE := "Rite: gain 1 extra independent Movement each turn. Your Push and Pull Move targets 1 tile farther."
const SCAVENGER_STOCK_SLOT := 0

static func run(t) -> void:
	var state: Dictionary = t.run_fixture("combat", {"hand": RITE_ID})
	if not await t.resume(state): return
	var scene: Control = t.scene
	var index: int = scene._combat_state["deck"]["hand"].find(RITE_ID)
	if not t.require_state(index >= 0 and await t.wait_for(func() -> bool: return not scene._animation_lock), "Expected playable Rite in hand."): return
	var widget: CardWidget = scene._hand_card_control(index)
	t.begin("rite_face", "Rite in hand", "Resume combat with the Rite in hand.")
	if not await face(t, widget): return

	t.begin("rite_hover", "Rite hand hover", "Hover the Rite through the hand's card hover handler.")
	t.pointer(widget.get_global_rect().get_center())
	await t.process_frame
	if scene._hovered_card_index != index: scene._on_card_hover_started(index)
	if not await hover(t): return
	t.pointer(t.POINTER_REST)
	scene._on_card_hover_ended(index)

	t.begin("rite_grimoire", "Rite Grimoire entry", "Open the run Grimoire and select the known Rite entry.")
	var entry_id: String = Library.magick_entry_id(RITE_ID)
	scene._unlock_grimoire_entries([entry_id])
	scene._on_grimoire_button_pressed()
	scene._on_grimoire_entry_pressed(entry_id)
	await t.settle()
	if not await face(t, find_card(scene._grimoire_scrim)): return
	scene._close_grimoire_overlay()
	await t.settle()

	t.begin("rite_active", "Active Rite tooltip", "Play the Rite and hover its active combat badge.")
	await scene._on_card_pressed(index)
	if scene._pending_card_requires_confirmation(): await scene._on_confirm_card_play_pressed()
	if not t.require_state(await t.wait_for(func() -> bool: return t.shown(scene.find_child("ActiveRite_0", true, false)) and not scene._animation_lock), "Expected active Rite badge after play."): return
	if not await active(t): return

	t.begin("rite_active_resumed", "Active Rite tooltip after Continue", "Resume a checkpoint with the Rite active.")
	var legacy: Dictionary = ProgressionStore.load_saved_run()
	if not t.require_state(not RiteRules.active_rites(legacy.get("combat_state", {})).is_empty(), "Played Rite missing from checkpoint."): return
	if not await t.resume(legacy) or not await active(t): return
	await shelf(t)

static func shelf(t) -> void:
	t.begin("rite_scavenger", "Rite on the Scavenger shelf", "Resume a generated Scavenger with compatible saved stock containing the Rite.")
	var fixture: Dictionary = ShopSuite._scavenger_fixture(t._run_engine)
	if not t.require_state(not fixture.is_empty(), "No Scavenger fixture."): return
	var state: Dictionary = fixture["state"]
	var coord: Vector2i = fixture["coord"]
	state["mode"] = "room"
	state["current_room"] = coord
	var room: Dictionary = t._run_engine.room_metadata(state, coord)
	var stock: Array = t._run_engine.merchant_offer_ids(state, "scavenger")
	if not stock.has(RITE_ID): stock[SCAVENGER_STOCK_SLOT] = RITE_ID
	room["merchant_stock"] = stock
	state = t._run_engine._store_room_metadata(state, coord, room)
	if not t.require_state(RITE_ID in t._run_engine.merchant_offer_ids(state, "scavenger"), "Production stock filter removed the Rite."): return
	if not await t.resume(state): return
	var shop: Control = t.scene._scavenger_shop_view
	if not t.shown(shop): t.scene._on_merchant_return_to_shop_pressed()
	if not t.require_state(await t.wait_for(func() -> bool: return t.shown(shop) and find_card(shop) != null), "Scavenger did not present the stocked Rite."): return
	await t.settle()
	if not await face(t, find_card(shop)): return
	t.begin("rite_scavenger_hover", "Rite shelf hover", "Hover the production Magic shelf offer.")
	var offer: Control = shop.find_child("MagicOffer_" + RITE_ID, true, false)
	if not t.require_state(t.shown(offer), "Expected a live Scavenger offer hit target."): return
	t.pointer(offer.get_global_rect().get_center())
	await t.process_frame
	if t.scene._card_focus_tooltip_stack._follow_target != offer: offer.mouse_entered.emit()
	await hover(t)

static func face(t, widget: CardWidget) -> bool:
	if not check_face(t, widget): return false
	return await t.frame(true)

static func check_face(t, widget: CardWidget) -> bool:
	if not t.require_state(t.shown(widget), "Expected a visible Rite card widget."): return false
	var actual := ""
	var icons := PackedStringArray()
	for label: Node in widget.find_children("*", "Control", true, false):
		if not label.has_meta("summary_rules_text") or not label.is_visible_in_tree(): continue
		actual = label.get_parsed_text() if label is RichTextLabel else str(label.text)
		icons.append_array(label.get_meta("inline_icon_keys", PackedStringArray()))
	actual = actual.replace("\u00a0", " ").strip_edges()
	var terms: Array[String] = Glossary.ids_in_text("Rite: " + actual)
	t.checks.merge({"face": actual, "face_icon_keys": Array(icons), "keyword_ids": terms,
		"card_path": str(t.viewport.get_path_to(widget)), "lowercase_move_is_plain": not terms.has("move") and not icons.has("move")})
	return t.require_state(actual == FACE and terms == TERMS and not icons.has("move"), "Unexpected Rite rules text or keywords.")

static func hover(t) -> bool:
	var stack: Control = t.scene._card_focus_tooltip_stack
	if not t.require_state(await t.wait_for(func() -> bool: return t.shown(stack)), "Expected the visible card focus tooltip stack."): return false
	await t.settle()
	var entries: Array = stack._entries
	var panels: Array = entries.map(func(entry: Dictionary) -> String: return str(entry["glossary_key"]))
	var words: String = tooltip_words(stack)
	t.checks["hover_panels"] = panels
	t.checks["hover_words"] = words
	return await t.frame(not panels.has("move") and not words.contains("independent Movement"))

static func active(t) -> bool:
	var badge: Control = t.scene.find_child("ActiveRite_0", true, false)
	if not t.require_state(t.shown(badge) and badge.get_meta("rite_card_id") == RITE_ID, "Expected the active Tailwinds badge."): return false
	t.pointer(badge.get_global_rect().get_center())
	var tooltip: Window
	for child: Node in badge.get_children():
		if child is Window and child.visible: tooltip = child
	if tooltip == null:
		await t.wait_for(func() -> bool:
			return badge.get_children().any(func(child: Node) -> bool: return child is Window and child.visible)
		)
		for child: Node in badge.get_children():
			if child is Window and child.visible: tooltip = child
	if not t.require_state(tooltip != null, "Expected a live active Rite tooltip window."): return false
	var words: String = tooltip_words(tooltip)
	t.checks["active_tooltip"] = words
	t.checks["badge"] = str(t.viewport.get_path_to(badge))
	return await t.frame(words.contains(RULE) and not words.contains("independent Movement"))

static func tooltip_words(tooltip: Node) -> String:
	var parts := PackedStringArray()
	for control: Node in tooltip.find_children("*", "Control", true, false):
		if not control.is_visible_in_tree(): continue
		if control is Label: parts.append(control.text)
		if control is RichTextLabel: parts.append(control.get_parsed_text())
	return "\n".join(parts)

static func find_card(parent: Node) -> CardWidget:
	for node: Node in parent.find_children("*", "Control", true, false):
		if node is CardWidget and node.card_id == RITE_ID and node.is_visible_in_tree(): return node as CardWidget
	return null
