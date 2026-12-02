extends RefCounted

const OpeningBoon = preload("res://scripts/opening_boon_rules.gd")
const EMPTY_WALLET: int = 0
const LEVEL_COST: int = 180
const CHOICE_REVEAL_TIMEOUT_MS: int = 2000
const ACTION_CAPTION: String = "Level up, continue"
const TRAVEL_DIRECTION := Vector2i.RIGHT

static func run(probe: SceneTree, scene: Node, engine: RefCounted, base: Dictionary) -> void:
	scene._close_pinned_tooltip()
	var hearth: Dictionary = _hearth_state(engine, base)
	if hearth.is_empty():
		probe._fail("The run fixture has no Ember Hearth.")
	else:
		await _hearth_choices(probe, scene, engine, hearth)
	await _empty_gear(probe, scene, engine, base)

static func _hearth_state(engine: RefCounted, base: Dictionary) -> Dictionary:
	var state: Dictionary = base.duplicate(true)
	for room: Dictionary in state["rooms"].values():
		if room.get("type") != "campfire": continue
		room.merge({"revealed": true, "visited": true, "cleared": false, "sealed": false}, true)
		state["current_room"] = room["coord"]
		state["mode"] = "campfire"
		state["current_room_layout"] = engine._display_layout_for_room(int(state["seed"]), room, TRAVEL_DIRECTION)
		return state
	return {}

static func _hearth_choices(probe: SceneTree, scene: Node, engine: RefCounted, hearth: Dictionary) -> void:
	await _load(probe, scene, engine.set_held_embers(hearth, LEVEL_COST))
	var affordable: Control = _strength(scene._relic_choice_bar)
	var affordable_caption: Label = _label(affordable, ACTION_CAPTION)
	if affordable_caption == null or not affordable.get_meta("choice_enabled", false):
		probe._fail("Draw Strength must display its action caption when affordable.")
		return
	var caption_color: Color = affordable_caption.get_theme_color("font_color")
	await _load(probe, scene, engine.set_held_embers(hearth, EMPTY_WALLET))
	var bar: HBoxContainer = scene._relic_choice_bar
	var deadline: int = Time.get_ticks_msec() + CHOICE_REVEAL_TIMEOUT_MS
	while not _revealed(bar) and Time.get_ticks_msec() < deadline:
		await probe.process_frame
	var locked: Control = _strength(bar)
	var caption: Label = _label(locked, ACTION_CAPTION)
	var words: String = probe.visible_words(locked)
	var correct: bool = caption != null and caption.get_theme_color("font_color") == caption_color
	correct = correct and _revealed(bar) and not locked.get_meta("choice_enabled", true) and locked.focus_mode == Control.FOCUS_NONE
	correct = correct and _label(locked, "NEED 180") != null and _label(locked, "HELD 0") != null
	correct = correct and not words.contains("Need 180 Embers")
	await probe.capture_state("hearth_draw_strength_unaffordable", bar, correct, words)

static func _empty_gear(probe: SceneTree, scene: Node, engine: RefCounted, base: Dictionary) -> void:
	var state: Dictionary = OpeningBoon.choose(engine, base, "")
	state["item_inventory"] = []
	state["equipped_items"] = []
	await _load(probe, scene, state)
	scene._open_character_overlay("equipment")
	await probe._settle()
	var dialog: Control = scene._upgrade_dialog
	var pack: Control = dialog.find_child("EquipmentInventoryPanel", true, false)
	var item_rows: Node = pack.find_child("ItemInventoryRows", true, false) if pack != null else null
	var copy: String = probe.visible_words(pack)
	var correct: bool = scene._progression_overlay_mode == "equipment" and _label(item_rows, "No items") != null
	correct = correct and copy.contains("PACK") and copy.contains("0 items")
	correct = correct and _label(dialog.find_child("CharacterEquippedItems", true, false), "ITEMS") != null
	await probe.capture_state("character_gear_no_items", dialog, correct, copy)

static func _load(probe: SceneTree, scene: Node, state: Dictionary) -> void:
	await scene._load_run_state(state)
	scene._close_dialogue()
	scene._close_large_map()
	await probe._settle()

static func _strength(bar: HBoxContainer) -> Control:
	for panel: Node in bar.get_children():
		if panel.get_meta("choice_id", "") == "strength":
			return panel as Control
	return null

static func _label(owner: Node, copy: String) -> Label:
	if owner == null: return null
	for label: Label in owner.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text == copy:
			return label
	return null

static func _revealed(bar: HBoxContainer) -> bool:
	return bar.get_child_count() > 0 and bar.get_children().all(
		func(panel: Node) -> bool: return panel.get_meta("choice_revealed", false))
