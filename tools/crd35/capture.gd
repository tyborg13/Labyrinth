extends "res://tests/pre_battle_fixture.gd"

const Fixture = preload("res://tools/crd35/fixture.gd")
const Guided = preload("res://scripts/guided_combat_scenario.gd")
const Grimoire = preload("res://scripts/grimoire_library.gd")
const Menu = preload("res://scripts/character_menu_view.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const TooltipProof = preload("res://tests/suites/empower_seal_tooltip_suite.gd")
const TestClock = preload("res://tests/helpers/presentation_test_clock.gd")
const FocusWait = preload("res://tests/helpers/controller_card_focus_wait.gd")
const RunSceneScript = preload("res://scripts/run_scene.gd")

const REST_POINTER := Vector2(1500, 650)
const EMPOWER_TEXT: String = "Empower for 1 Health: +4 damage."
const TIMES: Dictionary = {"shadow_step": 3, "patch_up": 2, "bloody_lunge": 6}
const FACE_TOKENS: Dictionary = {
	"shadow_step": {"blink": ["3"], "draw": ["1"]},
	"patch_up": {"exhaust": [""], "heal": ["3"]},
	"bloody_lunge": {"move": ["2"], "melee": ["9", "+4"], "empower": [""], "health_cost": ["−1"]},
}
const KEYWORDS: Dictionary = {
	"shadow_step": {"blink": "up to 3 tiles away", "draw": "Draw 1 card."},
	"patch_up": {"exhaust": "until the end of combat", "heal": "Restore 3 Health."},
	"bloody_lunge": {"empower": EMPOWER_TEXT},
}
# The catalog only gives standalone pages to certain gear cards. Use each
# starter's real Granted Cards preview until dedicated pages are specified.
const TODO_DESIGN_GRIMOIRE_CARD_PAGES: Dictionary = {
	"shadow_step": "patched_cloak",
	"patch_up": "patched_cloak",
	"bloody_lunge": "training_sword",
}

var _output: String
var _headless: bool
var _scene: Node
var _captures: int

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_headless = DisplayServer.get_name() == "headless"
	_output = OS.get_environment("CRD35_OUTPUT")
	if not _headless and not _output.is_absolute_path():
		_fail("Run capture.sh with an output directory")
		quit(1)
		return
	_setup()
	_viewport.gui_embed_subwindows = true
	_viewport.notify_mouse_entered()
	var router: Node = root.get_node("InputRouter")
	router.set_forced_state_for_test("pointer", "xbox")
	var run: Dictionary = Fixture.first_fight(RunEngine.new())
	var battle: Dictionary = run.get("combat_state", {})
	if battle.is_empty() or battle.has(Guided.STATE_KEY) or not Fixture.deal_review_hand(battle):
		_fail("Expected an ordinary first fight with the three starter cards in hand")
	else:
		_scene = await _instance(run)
		_scene.call("_close_large_map")
		await _pointer(REST_POINTER)
		await _settle()
		_expect(is_equal_approx(Typography.ui_scale(_scene), 1.0), "Capture uses 100% UI scale")
		await _hand()
		await _controller_focus(router)
		await _deck()
		await _grimoire()
		_scene.queue_free()
	router.clear_forced_state_for_test()
	_viewport.queue_free()
	await process_frame
	print("CRD35 CAPTURE %s states=%d mode=%s" % [
		"FAIL" if _failed else "PASS", _captures, "headless" if _headless else "native"])
	quit(int(_failed))

func _hand() -> void:
	for index: int in range(Fixture.CARDS.size()):
		_face(_scene.call("_hand_card_control", index), Fixture.CARDS[index], "hand")
	await _save("hand")
	for index: int in range(Fixture.CARDS.size()):
		var id: String = Fixture.CARDS[index]
		var card: Control = _scene.call("_hand_card_control", index)
		await _pointer(_center(card))
		await TestClock.rendered_frames(self, RunSceneScript.HAND_HOVER_REST_RENDERED_FRAMES)
		await _settle()
		_expect(int(_scene.get("_hovered_card_index")) == index, "Pointer must reach " + id)
		_keyword_stack(id, "hover")
		await _save(id + "_hover")
		if id == "bloody_lunge":
			await _empower(card)
		await _pointer(REST_POINTER)
		await _settle()

func _controller_focus(router: Node) -> void:
	router.set_forced_state_for_test("controller", "xbox")
	_scene.set("_controller_region", "hand")
	_scene.call("_controller_set_hand_focused", true)
	for index: int in range(Fixture.CARDS.size()):
		var id: String = Fixture.CARDS[index]
		_scene.call("_controller_set_hand_index", index)
		await FocusWait.settle(self, _scene, _expect, id)
		_keyword_stack(id, "focus")
	router.set_forced_state_for_test("pointer", "xbox")

func _keyword_stack(id: String, interaction: String) -> void:
	var message: String = "TODO_DESIGN_%s_%s" % [interaction, id]
	var stack: Control = _scene.get("_card_focus_tooltip_stack")
	_expect(stack.is_visible_in_tree(), message + ": the keyword stack must be visible")
	var rendered: String = "\n".join(TooltipProof.rendered_lines(stack)).to_lower()
	for term: String in KEYWORDS[id]:
		_expect(stack.entry_icon_keys().has(term) and rendered.contains(str(KEYWORDS[id][term]).to_lower()),
			"%s: missing or incorrect %s row: %s" % [message, term, rendered])
	if stack.is_visible_in_tree():
		_expect(_viewport.get_visible_rect().grow(1.0).encloses(stack.get_global_rect()),
			message + ": keyword stack exceeds the viewport")

func _empower(card: Control) -> void:
	var seal := card.get_node_or_null("EmpowerSeal") as Button
	_expect(seal != null and seal.is_visible_in_tree(), "TODO_DESIGN_empower_panel: Empower seal should be offered")
	if seal == null: return
	_expect(seal.tooltip_text.begins_with(EMPOWER_TEXT + "\n"),
		"TODO_DESIGN_empower_panel: the offer must state 1 Health and +4 damage")
	await _pointer(_center(seal))
	await _settle()
	_expect(_viewport.gui_get_hovered_control() == seal, "Pointer must reach the Empower seal")
	if not _headless:
		var panel: Window = await TooltipProof.wait_for_tooltip(self, _viewport, seal.tooltip_text)
		_expect(panel != null, "TODO_DESIGN_empower_panel: native tooltip did not open with the expected text")
		if panel != null:
			_expect(Rect2i(Vector2i.ZERO, PROBE_VIEWPORT).encloses(Rect2i(panel.position, panel.size)),
				"TODO_DESIGN_empower_panel: tooltip exceeds the viewport")
	await _save("bloody_lunge_empower")

func _deck() -> void:
	_scene.call("_open_character_overlay", "equipment")
	await _settle()
	var overlay: Control = _scene.get("_upgrade_scrim")
	var grid: Control = overlay.find_child("CharacterDeckGrid", true, false)
	_expect(grid != null and grid.is_visible_in_tree(), "Deck view must show its actual starter card list")
	if grid == null: return
	for id: String in Fixture.CARDS:
		var badge: Control
		for child: Control in grid.get_children():
			if child.tooltip_text == "card:" + id:
				badge = child
				break
		_expect(badge != null, "TODO_DESIGN_deck_%s: card must be listed" % id)
		if badge == null: continue
		var ancestor: Node = grid.get_parent()
		while ancestor != null and not ancestor is ScrollContainer:
			ancestor = ancestor.get_parent()
		var scroll := ancestor as ScrollContainer
		if scroll != null: scroll.ensure_control_visible(badge)
		await _settle()
		Menu.show_inspection(_scene, badge)
		await _settle()
		var tooltip: Control = _scene.get("_controller_loadout_tooltip")
		_face(_find_card(tooltip, id), id, "deck")
		await _save(id + "_deck")
	_scene.call("_close_card_upgrade_overlay")

func _grimoire() -> void:
	_scene.call("_on_grimoire_button_pressed")
	await _settle()
	var overlay: Control = _scene.get("_grimoire_scrim")
	for id: String in Fixture.CARDS:
		var entry: String = Grimoire.equipment_card_entry_id(id)
		if Grimoire.entry_def(entry).is_empty():
			entry = Grimoire.equipment_entry_id(TODO_DESIGN_GRIMOIRE_CARD_PAGES[id])
			print("CRD35 TODO_DESIGN_GRIMOIRE_CARD_PAGES card=%s preview=%s" % [id, entry])
		overlay.call("_on_grimoire_entry_pressed", entry)
		await _settle()
		_expect(overlay.is_visible_in_tree() and overlay.get("_grimoire_detail_entry") == entry,
			"TODO_DESIGN_grimoire_%s: card page must be visible" % id)
		_face(_find_card(overlay.get("_grimoire_detail_content"), id), id, "grimoire")
		await _save(id + "_grimoire")
	overlay.call("close")

func _face(widget: CardWidget, id: String, surface: String) -> void:
	var message: String = "TODO_DESIGN_%s_%s" % [surface, id]
	_expect(widget != null and widget.is_visible_in_tree() and widget.card_id == id, message + ": missing face")
	if widget == null: return
	_expect(widget.get("_time_badge").value == TIMES[id], message + ": incorrect Time")
	var summary: Control = widget.get("_summary_icon_box")
	var displayed: Dictionary = {}
	for token: Control in summary.find_children("SummaryToken_*", "Control", true, false):
		if not token.is_visible_in_tree(): continue
		var values: Array = displayed.get(str(token.get_meta("tooltip_loop_route")["icon"]), [])
		var amount: String = ""
		for child: Control in token.get_children():
			if child is Label and child.has_meta("summary_value_suffix"): amount = child.text
		values.append(amount)
		displayed[token.get_meta("tooltip_loop_route")["icon"]] = values
		_expect(_viewport.get_visible_rect().grow(1.0).encloses(token.get_global_rect()), message + ": a face token exceeds the viewport")
	_expect(displayed == FACE_TOKENS[id], message + ": incorrect rendered tokens " + str(displayed))

func _find_card(scope: Node, id: String) -> CardWidget:
	if scope == null: return null
	if scope is CardWidget and scope.card_id == id: return scope
	for child: Node in scope.get_children():
		var card: CardWidget = _find_card(child, id)
		if card != null: return card
	return null

func _center(control: Control) -> Vector2:
	return control.get_global_transform_with_canvas() * (control.size * 0.5)

func _save(stem: String) -> void:
	_captures += 1
	if _headless: return
	var path: String = _output.path_join(stem + "_1920x1080.png")
	await _capture(path)
	if FileAccess.file_exists(path): print(path)
