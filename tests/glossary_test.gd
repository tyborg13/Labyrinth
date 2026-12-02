extends SceneTree

const Fixture = preload("res://tests/glossary_fixture.gd")
const STRUCTURE_PATH: String = "res://tests/glossary_card_structure_before.json"
const Glossary = preload("res://scripts/glossary.gd")
const ActionIcons = preload("res://scripts/action_icon_library.gd")
const CardHover = preload("res://scripts/card_keyword_hover.gd")
const Stack = preload("res://scripts/card_focus_tooltip_stack.gd")
const GameData = preload("res://scripts/game_data.gd")
const InlineIconText = preload("res://scripts/inline_icon_text.gd")
const ParallelRuntime = preload("res://scripts/parallel_runtime.gd")
const ProgressionStore = preload("res://scripts/progression_store.gd")
const SettingsStore = preload("res://scripts/settings_store.gd")
const CoverageSuite = preload("res://tests/suites/glossary_coverage_suite.gd")
const TooltipSuite = preload("res://tests/suites/tooltip_consistency_suite.gd")

var VIEWPORT_SIZE := Vector2i(1920, 1080)
const OWNER_POSITION := Vector2(1800, 80)
const OWNER_SIZE := Vector2(60, 60)
const CHOICE_TEST_TOP: float = 200.0
const CHOICE_TEST_SIZE := Vector2(100, 100)
const CHOICE_TALL_PANEL_HEIGHT: float = 200.0
var _failures: Array[String]
var _checks: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	ParallelRuntime.apply_from_environment()
	ProgressionStore.set_storage_path("user://glossary_progression.json")
	ProgressionStore.set_run_storage_path("user://glossary_run.save")
	SettingsStore.set_storage_path("user://glossary_settings.json")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):
			var dimensions: PackedStringArray = arg.trim_prefix("--size=").split("x")
			VIEWPORT_SIZE = Vector2i(int(dimensions[0]), int(dimensions[1]))
	root.size = VIEWPORT_SIZE
	root.content_scale_size = VIEWPORT_SIZE
	CoverageSuite.run(_expect)
	_card_structure()
	_test_data()
	_test_numbered_definitions()
	TooltipSuite.run(_expect)
	await _test_inline_hover()
	await _test_stack()
	await _test_choice_placement()
	await _test_live_relic_hooks()
	for failure: String in _failures:
		push_error(failure)
	print("GLOSSARY TEST RESULT: %s (%d checks, %d failures)" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)

# Compare structure only with the actual pre-glossary ActionIconLibrary output.
# No title or definition text is stored in the migration fixture.
func _card_structure() -> void:
	var baseline: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STRUCTURE_PATH)) as Dictionary
	var before: Dictionary = baseline["cards"]
	_expect(before.size() == GameData.cards().size(), "Structural comparison covers every card")
	for id: String in GameData.cards():
		_expect(before.has(id), "Card has base structural capture: " + id)
		if not before.has(id): continue
		var card: Dictionary = GameData.card_def(id)
		var leading: Array = []
		if ActionIcons.card_is_rite(card): leading.append("rite")
		var entries: Array[Dictionary] = CardHover.entries_for_card(id, ActionIcons.rows_for_card(card), leading)
		if bool(card.get("light_vision_family", false)):
			for entry: Dictionary in entries:
				_expect(str(entry["icon"]) not in ["truesight", "dispel_umbra", "radiance"], "Live Light/Vision stacks omit retired terms: " + id)
			continue
		var expected: Array = preload("res://tests/fixtures/approved_glossary_structure.gd").entries(id, before)
		if id == "caltrops":
			# The historical capture includes a damage panel for a status-only area.
			expected = expected.filter(func(entry: Dictionary) -> bool: return entry["icon"] != "ranged")
		_expect(entries.size() == expected.size(), "Keyword panel count unchanged: " + id)
		for index: int in range(mini(entries.size(), expected.size())):
			_expect(entries[index]["icon"] == expected[index]["icon"], "Keyword panel order unchanged: %s/%d" % [id, index])
			var lines: int = str(entries[index]["description"]).split("\n", false).size()
			var expected_lines: int = int(expected[index]["body_lines"])
			_expect(lines == expected_lines, "Keyword body-line count unchanged: %s/%d (%s): base=%d current=%d" % [id, index, entries[index]["icon"], expected[index]["body_lines"], lines])

func _test_data() -> void:
	_expect(Glossary.lookup("Skill Points")["id"] == "skill_point", "Existing plural resource label remains an alias")
	for key: String in ActionIcons.KEYWORDS:
		if ActionIcons.MARKED_MOVE_DESCRIPTIONS.has(key):
			_expect(ActionIcons.description(key) == ActionIcons.MARKED_MOVE_DESCRIPTIONS[key] and Glossary.lookup(key)["id"] == "marked", "Move copy is contextual; shared keyword is Marked: " + key)
		elif key == "flurry":
			_expect(Glossary.lookup(key).is_empty() and not ActionIcons.all_icon_keys().has(key), "Dormant Flurry stays outside the live glossary and icon inventory")
		elif key in ["surface_consume", "quicken", "next_attack", "skate", "fireproof"]:
			_expect(Glossary.lookup(key).is_empty() and ActionIcons.label(key).is_empty(), "Retired keyword keeps only the art: " + key)
		elif key != "dive":
			_expect(ActionIcons.description(key) == Glossary.definition(key), "Card/nested token reads glossary: " + key)
	var skill: Dictionary = Glossary._entries["skill_reavers_edge"]
	var saved_skill: Dictionary = skill.duplicate(true)
	skill["name"] = "live skill name"
	skill["definition"] = "live skill description"
	_expect(ActionIcons.tooltip("skill_reavers_edge") == "live skill name\nlive skill description", "Skill tooltip reads live glossary name and definition")
	Glossary._entries["skill_reavers_edge"] = saved_skill
	var public_copy: Dictionary = Glossary.lookup("health")
	public_copy["definition"] = "must not escape"
	_expect(Glossary.definition("health") != "must not escape", "Public glossary lookup retains copy isolation")
	var warning_baseline: int = Glossary._missing_definitions.size()
	_expect(ActionIcons.token_tooltip({"kind": "text", "text": "fixture"}).is_empty() and Glossary._missing_definitions.size() == warning_baseline, "Plain text without a concept needs no definition or warning")
	# Prove the lookup is live, not still backed by the legacy dictionary.
	var saved: Dictionary = Glossary._entries["follow_up"]
	Glossary._entries["follow_up"] = saved.duplicate(true)
	Glossary._entries["follow_up"]["definition"] = "debug glossary source sentinel"
	Glossary._entries["follow_up"]["name"] = "debug glossary name sentinel"
	_expect(ActionIcons.description("follow_up") == "debug glossary source sentinel", "Keyword text comes from glossary")
	var entries: Array[Dictionary] = ActionIcons.tooltip_entries_for_rows([[{"icon": "follow_up"}]])
	_expect(entries.size() == 1 and entries[0]["title"] == "debug glossary name sentinel" and entries[0]["description"] == "debug glossary source sentinel", "Card title and body both read live glossary")
	Glossary._entries["follow_up"] = saved
	Glossary._entries["follow_up"] = saved.duplicate(true)
	Glossary._entries["follow_up"]["definition"] = "   "
	var warning_count: int = Glossary._missing_definitions.size()
	_expect(Glossary.definition("follow_up") == saved["name"], "Blank definition falls back to its label")
	_expect(Glossary.definition("follow_up") == saved["name"] and Glossary._missing_definitions.size() == warning_count + 1, "Blank definition warns once")
	Glossary._entries["follow_up"] = saved
	Glossary._entries.erase("follow_up")
	_expect(ActionIcons.description("follow_up") == saved["name"], "Missing definition uses registry fallback label")
	_expect(Glossary._missing_definitions.size() == warning_count + 1, "Missing entry with same id does not repeat warning")
	Glossary._entries["follow_up"] = saved
	Glossary._missing_definitions.erase("follow_up")
	for status: String in ["Freeze", "Frozen", "Chilled", "Petrify"]:
		_expect(Glossary.lookup(status).is_empty(), "Retired status has no glossary entry: " + status)
	_expect(Glossary.lookup("not_a_concept").is_empty(), "Unknown lookup is empty")
	_expect(Glossary.ids_in_text("@icon(empower) Health; @icon(empower) Follow-up; @icon(health)") == ["empower", "health", "follow_up"], "Token and keyword first appearance with overlap/dedup")
	_expect(Glossary.ids_in_text("[color=red]Stagger[/color] misfire timekeeper") == ["stagger"], "Word boundaries and BBCode")
	_expect(Glossary.ids_in_text("Fire Ice @icon(surface_fire) @icon(element_ice)") == ["surface_fire", "element_ice"], "Ambiguous names never alias elements to surfaces")
	_expect(Glossary.ids_in_text("Each time you swap targets, consume ground before your next attack.").is_empty(), "Ordinary prose does not invent Time, Swap or item Consume mechanics")
	_expect(Glossary.ids_in_text("Remove the @term(surface_rubble).") == ["surface_rubble"], "Ground removal links to the named ground")
	_expect(Glossary.ids_in_text("Time @icon(item) Swap") == ["time", "item", "swap"], "Authored keywords and explicit tokens still resolve")
	var many: String = "@icon(health) @icon(block) @icon(stoneskin) @icon(time) @icon(move) @icon(draw) @icon(empower)"
	_expect(Glossary.ids_in_text(many, Glossary.MAX_RELIC_PANELS) == ["health", "block", "stoneskin", "time", "move", "draw"], "Six panels in appearance order; no more indicator")

func _test_numbered_definitions() -> void:
	_expect(Glossary.definition("draw") == "Draw X cards.", "The glossary keeps X without a source")
	_expect(Glossary.fill_amount("X. Expose. @pattern(cross)", 6) == "6. Expose. @pattern(cross)", "Only standalone X is filled")
	_expect(Glossary.fill_amount("An X-Health Outcrop.", 8) == "An 8-Health Outcrop.", "The displayed amount uses an before eight")
	_expect(Glossary.fill_amount("An X-Health Outcrop.", 1) == "A 1-Health Outcrop.", "The displayed amount uses a before one")
	_expect(ActionIcons.token_tooltip(ActionIcons.health_loss_token(1)) == "Health\nLose 1 Health.", "A signed cost displays the amount lost")
	var card: Dictionary = GameData.card_def("spark_focus")
	var entries: Array[Dictionary] = ActionIcons.tooltip_entries_for_rows(ActionIcons.rows_for_card(card))
	_expect(entries.any(func(entry: Dictionary) -> bool: return entry["title"] == "Draw" and entry["description"] == "Draw 1 card."), "Card Draw names the live number and singular noun")
	_expect(entries.any(func(entry: Dictionary) -> bool: return entry["title"] == "Vision" and entry["description"] == "For 2 turns, each hidden enemy is visible to you."), "Vision uses the duration rather than the adjacent Time icon")
	var push: Dictionary = {"type": "push", "amount": 2, "damage": 3, "range": 1}
	var intent: Dictionary = ActionIcons.tokens_for_action(push, {"actor_kind": "enemy"}).back()
	_expect(ActionIcons.token_tooltip(intent) == ActionIcons.tooltip("push", 2), "Enemy Push fills the same definition as card Push")
	var charm: Dictionary = GameData.relic_def("thawing_charm")
	_expect(Glossary.amount_in_text("illuminate", charm["description"]) == 1, "Relic copy supplies its resolved Light radius")
	_expect(Glossary.amount_in_text("illuminate", "Create Light 1 or Light 2.") == null, "Competing numbers leave a shared tooltip generic")
	_expect(Glossary.amount_in_text("illuminate", "Create Light 10.") == 10, "A terminal period preserves the full relic number")

func _test_inline_hover() -> void:
	var label := RichTextLabel.new()
	label.size = Vector2(200, 60)
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(label)
	InlineIconText.apply_to(label, "@icon(stagger)")
	_expect(label.get_script() == null, "Inline renderer does not silently install a script")
	InlineIconText.apply_to(label, "@icon(stagger)", InlineIconText.DEFAULT_ICON_SCALE, true)
	_expect(label.get_script() == InlineIconText.GlossaryRichLabel, "Custom tooltip installation is explicit opt-in")
	await _settle()
	var hovered_definition: bool = false
	for y: int in range(0, 60, 2):
		for x: int in range(0, 80, 2):
			if label.get_tooltip(Vector2(x, y)) == ActionIcons.tooltip("stagger"):
				hovered_definition = true
	_expect(hovered_definition, "Laid-out inline image hit test returns glossary definition")
	for markup: String in ["@kw(stagger)", "@term(stagger|Staggered)"]:
		InlineIconText.apply_to(label, markup, InlineIconText.DEFAULT_ICON_SCALE, true)
		_expect(not label.hint_underlined, "Gold keyword hints have no underline")
		await _settle()
		var word_hovered: bool = false
		# Text lies to the right of the icon for @term; @kw has no image.
		var text_start: int = int(label.get_meta("inline_icon_size")) + 4 if markup.begins_with("@term") else 0
		for y: int in range(0, 60, 2):
			for x: int in range(text_start, 200, 2):
				if label.get_tooltip(Vector2(x, y)) == ActionIcons.tooltip("stagger"):
					word_hovered = true
		_expect(word_hovered, "Rendered token words are glossary hover triggers: " + markup)
	var existing: Script = label.get_script()
	InlineIconText.apply_to(label, "@icon(health)", InlineIconText.DEFAULT_ICON_SCALE, true)
	_expect(label.get_script() == existing, "Opt-in preserves an existing label script")
	label.queue_free()
	await _settle()

func _test_stack() -> void:
	var stack := Stack.new()
	root.add_child(stack)
	var owner := Stack.RelicOwner.new()
	owner.position = Vector2(VIEWPORT_SIZE.x - 120, OWNER_POSITION.y)
	owner.size = OWNER_SIZE
	owner.focus_mode = Control.FOCUS_ALL
	root.add_child(owner)
	await _settle()
	var relic: Dictionary = GameData.relic_def("iron_lung")
	owner.tooltip_text = "%s\n%s\nUsed this combat." % [relic["name"], relic["description"]]
	stack.bind_relic(owner, relic)
	owner.mouse_entered.emit()
	await _settle()
	_expect(stack.visible and stack.entry_icon_keys() == ["relic", "health", "stoneskin", "empower"], "Hover displays relic plus deduplicated definitions")
	_expect(str(stack._entries[0]["description"]).ends_with("Used this combat."), "Live badge details preserved")
	_expect(owner.get_tooltip(Vector2.ZERO).is_empty() and not owner.tooltip_text.is_empty(), "Native popup suppressed without losing controller discovery")
	_expect(is_equal_approx(stack.get_global_rect().end.x, VIEWPORT_SIZE.x - Stack.SAFE_MARGIN), "Right-edge owned stack clamps to screen")
	_expect(is_equal_approx(stack.position.y, owner.get_global_rect().end.y + Stack.OWNED_RELIC_GAP), "Owned stack starts eight pixels below icon")
	_expect(not stack.get_global_rect().intersects(owner.get_global_rect()), "Owned stack does not overlap its icon")
	_expect(Rect2(Vector2.ZERO, Vector2(VIEWPORT_SIZE)).encloses(stack.get_global_rect()), "Stack fits viewport")
	stack.hide_stack()
	_expect(stack.visible, "Hand hover cleanup preserves a hovered relic")
	owner.grab_focus()
	stack.hide_stack()
	_expect(stack.visible, "Hand hover cleanup preserves a focused relic")
	owner.mouse_exited.emit()
	_expect(stack.visible, "Focus persists after pointer leaves")
	owner.release_focus()
	_expect(not stack.visible, "Last interaction exit hides stack")
	owner.grab_focus()
	var second := Stack.RelicOwner.new()
	second.focus_mode = Control.FOCUS_ALL
	root.add_child(second)
	stack.bind_relic(second, GameData.relic_def("ember_lens"))
	second.mouse_entered.emit()
	_expect(stack._follow_target == second, "Hover temporarily replaces the focused owner's stack")
	second.mouse_exited.emit()
	_expect(stack._follow_target == owner, "Pointer exit restores the still-focused relic")
	second.queue_free()
	owner.release_focus()
	await _pointer(owner.get_global_rect().get_center())
	var click := InputEventMouseButton.new()
	click.position = owner.get_global_rect().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	click = click.duplicate()
	click.pressed = false
	root.push_input(click, true)
	await _settle()
	_expect(owner.has_focus() and stack.visible, "Real mouse click focuses badge and shows its hovered stack")
	await _pointer(Vector2(8, 8))
	_expect(not stack.visible, "Mouse-click focus does not pin the stack after exit")
	# Navigation can pin an already mouse-focused badge through its public path.
	stack.prepare_navigation_focus(owner)
	owner.grab_focus()
	await _settle()
	_expect(stack.visible and bool(owner.get_meta("glossary_focused", false)), "prepare_navigation_focus pins an already focused badge")
	for wheel: int in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		await _mouse_button(Vector2(8, 8), wheel)
		_expect(stack.visible and bool(owner.get_meta("glossary_focused", false)), "Mouse wheel never dismisses keyboard/controller-pinned stack")
	await _mouse_button(Vector2(8, 8), MOUSE_BUTTON_LEFT)
	_expect(not stack.visible and not bool(owner.get_meta("glossary_focused", false)), "Click elsewhere unpins keyboard focus")
	stack.prepare_navigation_focus(owner)
	owner.grab_focus()
	await _settle()
	_expect(stack.visible, "Navigation repins after an outside click")
	owner.release_focus()
	owner.tooltip_text = ""
	stack.show_relic(owner, GameData.relic_def("thawing_charm"))
	_expect(stack._entries.any(func(entry: Dictionary) -> bool: return entry.get("semantic_key", "") == "illuminate" and str(entry["description"]).contains("within 1 tile")), "The owned relic popup uses the same resolved Light radius")
	stack.show_relic(owner, {"name": relic["name"], "description": "@icon(health) @icon(block) @icon(stoneskin) @icon(time) @icon(move) @icon(draw) @icon(empower)"})
	_expect(stack.entry_icon_keys() == ["relic", "health", "block", "stoneskin", "time", "move", "draw"], "Relic shows first six concepts without a more panel")
	var saved_definition: Dictionary = Glossary._entries["follow_up"]
	Glossary._entries.erase("follow_up")
	stack.show_relic(owner, {"description": "@icon(follow_up)"})
	_expect(stack._entries[1]["title"] == saved_definition["name"] and stack._entries[1]["description"] == saved_definition["name"], "Missing relic entry retains its known icon label as title and body")
	Glossary._entries["follow_up"] = saved_definition
	Glossary._missing_definitions.erase("follow_up")
	stack.show_relic(owner, {"name": "Missing definition fixture", "description": "@icon(debug_missing_glossary)"})
	_expect(stack.entry_count() == 2 and not str(stack._entries[1]["description"]).is_empty(), "Missing explicit concept still renders a nonempty fallback panel")
	var warned: int = Glossary._missing_definitions.size()
	stack.show_relic(owner, {"description": "@icon(debug_missing_glossary)"})
	_expect(Glossary._missing_definitions.size() == warned, "Repeated missing relic concept warns once")
	Glossary._missing_definitions.erase("debug_missing_glossary")
	var bbcode_entries: Array = [{"icon": "health", "texture": ActionIcons.icon_texture("health"), "title": "Health", "description": "[b]Health @icon(health)[/b]"}]
	stack.show_for(owner, bbcode_entries, true)
	await _settle()
	var rich_nodes: Array[Node] = stack.find_children("*", "RichTextLabel", true, false)
	_expect(rich_nodes.size() == 1, "BBCode definition uses one shared rich body")
	if not rich_nodes.is_empty():
		var rich: RichTextLabel = rich_nodes[0] as RichTextLabel
		_expect(not rich.get_parsed_text().contains("[b]") and not rich.get_parsed_text().contains("@icon"), "Definition renders BBCode and inline image markup")
	for id: String in GameData.relics():
		# Test authored description rather than the live-counter fixture above.
		owner.tooltip_text = ""
		stack.show_relic(owner, GameData.relic_def(id))
		await _settle()
		_expect(stack.entry_count() <= 7, "Relic has at most six glossary panels: " + id)
		_expect(Rect2(Vector2.ZERO, Vector2(VIEWPORT_SIZE)).encloses(stack.get_global_rect()), "Every relic stack fits: " + id + " " + str(stack.get_global_rect()))
	owner.position.y = VIEWPORT_SIZE.y - OWNER_SIZE.y - 12.0
	stack.show_relic(owner, GameData.relic_def("breaking_wheel"))
	await _settle()
	_expect(int(stack.get_meta("glossary_owned_split")) < stack.entry_count(), "Owned bottom overflow flows into a second column")
	_expect(stack.position.y < owner.get_global_rect().end.y + Stack.OWNED_RELIC_GAP and stack.get_global_rect().end.y <= VIEWPORT_SIZE.y - Stack.SAFE_MARGIN, "Owned overflow clamps vertically")
	owner.hide()
	await _settle()
	_expect(not stack.visible, "Hidden owner closes stack")
	owner.queue_free()
	stack.queue_free()
	await _settle()

func _test_choice_placement() -> void:
	var top_bar := Control.new()
	top_bar.size = Vector2(VIEWPORT_SIZE.x, 80.0)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_bar)
	var banner := Control.new()
	banner.size = Vector2(VIEWPORT_SIZE.x, 80.0)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.hide()
	root.add_child(banner)
	var row := Control.new()
	root.add_child(row)
	var stack := Stack.new()
	root.add_child(stack)
	var choices: Array[Control]
	for left: float in [400.0, VIEWPORT_SIZE.x * 0.5 - 50.0, VIEWPORT_SIZE.x - 500.0]:
		var choice := Stack.RelicOwner.new()
		choice.position = Vector2(left, CHOICE_TEST_TOP)
		choice.size = CHOICE_TEST_SIZE
		row.add_child(choice)
		stack.bind_relic(choice, {"name": "debug owner title", "description": "@icon(health)"}, row, null, top_bar, banner)
		choices.append(choice)
	for index: int in range(choices.size()):
		var choice: Control = choices[index]
		choice.mouse_entered.emit()
		await _settle()
		var bounds: Rect2 = stack.get_global_rect()
		_expect(stack.entry_icon_keys() == ["health"], "Choice omits redundant owner name and description")
		_expect(Rect2(Vector2.ZERO, Vector2(VIEWPORT_SIZE)).encloses(bounds), "Choice stack fits screen")
		for other: Control in choices:
			_expect(not bounds.intersects(other.get_global_rect()), "Choice stack avoids every card")
		if index == 0:
			_expect(is_equal_approx(bounds.end.x, choice.position.x - Stack.RELIC_CHOICE_GAP), "Left choice uses outer side")
			_expect(is_equal_approx(bounds.position.y, choice.position.y), "Left choice top aligns")
		elif index == 2:
			_expect(is_equal_approx(bounds.position.x, choice.get_global_rect().end.x + Stack.RELIC_CHOICE_GAP), "Right choice uses outer side")
			_expect(is_equal_approx(bounds.position.y, choice.position.y), "Right choice top aligns")
		else:
			_expect(is_equal_approx(bounds.position.y, choice.get_global_rect().end.y + Stack.RELIC_CHOICE_GAP), "Middle choice goes below row")
			_expect(is_equal_approx(bounds.get_center().x, choice.get_global_rect().get_center().x), "Middle choice centers under owner")
		choice.mouse_exited.emit()
	var edge: Control = choices.front()
	edge.mouse_entered.emit()
	await _settle()
	edge.position.x = stack.size.x + Stack.RELIC_CHOICE_SIDE_CLEARANCE
	await _settle()
	_expect(is_equal_approx(stack.get_global_rect().end.x, edge.position.x - Stack.RELIC_CHOICE_GAP), "Exactly panel width plus 24 pixels admits outer placement")
	edge.position.x -= 1.0
	await _settle()
	_expect(is_equal_approx(stack.position.y, edge.get_global_rect().end.y + Stack.RELIC_CHOICE_GAP), "Insufficient outer room falls below row")
	_expect(not stack.get_global_rect().intersects(edge.get_global_rect()), "Outer fallback avoids owner")
	var passes: int = stack._layout_passes
	await _settle()
	_expect(stack._layout_passes == passes, "Unchanged choice layout does no arranging")
	choices.back().size.y += 90.0
	await _settle()
	_expect(is_equal_approx(stack.position.y, choices.back().get_global_rect().end.y + Stack.RELIC_CHOICE_GAP), "Below flow anchors to tallest card in row")
	_expect(stack._layout_passes > passes, "Neighbour height invalidates cached layout")
	choices.back().size.y = CHOICE_TEST_SIZE.y
	# Force differently sized rows to prove the four-column fallback and its
	# return to a single outer column; these dimensions are proof-only.
	for choice: Control in choices:
		choice.position.y = VIEWPORT_SIZE.y - 480.0
	var middle: Control = choices[1]
	stack.show_relic(middle, {"description": "@icon(health) @icon(block) @icon(stoneskin) @icon(time) @icon(move) @icon(draw)"})
	var panels: Array[Node] = stack.find_children("CardFocusTooltip_*", "PanelContainer", true, false)
	for index: int in [0, 3]:
		(panels[index] as Control).custom_minimum_size.y = CHOICE_TALL_PANEL_HEIGHT
	await _settle()
	_expect(int(stack.get_meta("glossary_choice_columns")) == 4, "Tall three-column flow falls back to four columns")
	_expect(stack.get_global_rect().end.y <= VIEWPORT_SIZE.y - Stack.RELIC_CHOICE_SCREEN_MARGIN, "Four-column fallback respects bottom margin")
	_expect(is_equal_approx((panels[0] as Control).position.y, (panels[3] as Control).position.y), "First four panels remain in first row")
	_expect((panels[4] as Control).position.y > (panels[3] as Control).position.y, "Remaining panels move to second row")
	# Move the whole row down until the four-column block also overflows.
	for choice: Control in choices:
		choice.position.y += 150.0
	await _settle()
	_expect(bool(stack.get_meta("glossary_choice_above")), "Four-column overflow moves above entire row")
	_expect(is_equal_approx(stack.get_global_rect().end.y, middle.position.y - Stack.RELIC_CHOICE_GAP), "Above flow ends twelve pixels before row top")
	_expect(stack.position.y >= Stack.RELIC_CHOICE_SCREEN_MARGIN, "Above flow respects top margin")
	var natural_size: Vector2 = stack.size
	# A banner collision is not automatically an impossible fit: use the
	# available region above it when the unchanged block fits there.
	banner.position.y = middle.position.y - 120.0
	banner.show()
	await _settle()
	_expect(is_equal_approx(stack.get_global_rect().end.y, banner.position.y - Stack.RELIC_CHOICE_GAP), "Above fallback uses available space above the banner")
	_expect(not stack.get_global_rect().intersects(banner.get_global_rect()) and not bool(stack.get_meta("glossary_choice_overflow")), "Avoidable banner intersection is not reported as impossible")
	banner.hide()
	await _settle()
	# Force the HUD bound to displace an otherwise-valid above-row block. This
	# fails if the TopBar clamp is removed; impossible fit is reported, not shrunk.
	top_bar.size.y = stack.position.y + 30.0
	await _settle()
	_expect(is_equal_approx(stack.position.y, top_bar.get_global_rect().end.y + Stack.RELIC_CHOICE_GAP), "Above fallback clamps after TopBar plus twelve pixels")
	_expect(not stack.get_global_rect().intersects(top_bar.get_global_rect()), "Clamped above fallback never covers TopBar")
	_expect(stack.size.is_equal_approx(natural_size) and bool(stack.get_meta("glossary_choice_overflow")), "Impossible above-row fit reports overflow and shrinks nothing")
	top_bar.size.y = 80.0
	row.move_child(middle, 0)
	middle.position.y = 24.0
	await _settle()
	_expect(int(stack.get_meta("glossary_choice_columns")) == 1, "Flow can return to fitting outer column")
	_expect(is_equal_approx(stack.size.x, (panels[0] as Control).size.x), "Outer column releases previous flow width")
	row.queue_free()
	top_bar.queue_free()
	banner.queue_free()
	stack.queue_free()
	await _settle()

func _test_live_relic_hooks() -> void:
	var scene: Node = load("res://scenes/run_scene.tscn").instantiate()
	root.add_child(scene)
	await _settle()
	var state: Dictionary = (scene.get("_run_state") as Dictionary).duplicate(true)
	state["relics"] = ["iron_lung"]
	state["mode"] = "room"
	scene.set("_run_state", state)
	scene.call("_refresh_relic_bar")
	var badge: Control = scene.call("_relic_frame_for_id", "iron_lung") as Control
	var stack: Control = scene.get("_card_focus_tooltip_stack") as Control
	_expect(badge != null, "Production owned badge exists")
	if badge != null:
		badge.mouse_entered.emit()
		_expect(stack.visible and stack.entry_icon_keys() == ["relic", "health", "stoneskin", "empower"], "Production owned hover shows exactly the relic and three concepts after Health Cost merges")
		badge.mouse_exited.emit()
		var candidates: Array = scene.call("_controller_header_focus_controls")
		_expect(candidates.has(badge), "Owned relic remains discoverable by controller")
		# Controller calls grab_focus through its existing candidate routing.
		scene.call("_controller_set_focus_candidate", {"kind": "relic", "key": "glossary-test", "control": badge}, false)
		_expect(badge.has_focus() and stack.visible, "Production controller focus opens same stack")
		# A click elsewhere clears persistent glossary focus but preserves native
		# focus. Controller routing must re-pin it even without focus_entered.
		await _pointer(Vector2(8, 8))
		await _mouse_button(Vector2(8, 8), MOUSE_BUTTON_LEFT)
		_expect(badge.has_focus() and not stack.visible, "Controller reentry fixture retains unpinned native badge focus")
		var candidate: Dictionary = scene.call("_controller_candidate_for_control", badge)
		scene.call("_controller_set_focus_candidate", candidate, true)
		await _settle()
		_expect(badge.has_focus() and stack.visible and stack._follow_target == badge and bool(badge.get_meta("glossary_focused", false)), "Production controller routing re-pins an already focused badge")
		badge.release_focus()
	state = Fixture.treasure_state()
	scene.call("_load_run_state", state)
	scene.call("_close_dialogue")
	for _step: int in range(Fixture.REVEAL_STEPS):
		if not bool(scene.get("_treasure_reveal_active")): break
		await create_timer(Fixture.REVEAL_POLL_SECONDS).timeout
	await _settle()
	var bar: Control = scene.get("_relic_choice_bar") as Control
	var choice: Control = bar.get_node_or_null("RelicChoice_iron_lung") as Control
	_expect(choice != null, "Production relic choice exists after reveal")
	if choice == null:
		scene.queue_free()
		await _settle()
		return
	choice.mouse_entered.emit()
	_expect(stack.visible and stack.entry_icon_keys() == ["health", "stoneskin", "empower"], "Production choice hover shows exactly three glossary concepts after Health Cost merges")
	choice.mouse_exited.emit()
	choice.grab_focus()
	_expect(choice.has_focus() and stack.visible, "Production choice keyboard focus wired")
	state["pending_reward"] = {"relic_id": "iron_lung", "boss_id": "dragon"}
	scene.set("_run_state", state)
	scene.call("_add_dragon_reward_stack")
	await _settle()
	var dragon_rules: RichTextLabel = bar.find_child("DragonRewardRules", true, false) as RichTextLabel
	_expect(dragon_rules != null and dragon_rules.get_script() == InlineIconText.GlossaryRichLabel, "Interactive DragonRewardRules explicitly installs styled glossary tooltip")
	scene.queue_free()
	await _settle()

func _mouse_button(point: Vector2, button: MouseButton) -> void:
	var click := InputEventMouseButton.new()
	click.position = point
	click.global_position = point
	click.button_index = button
	click.pressed = true
	root.push_input(click, true)
	click = click.duplicate()
	click.pressed = false
	root.push_input(click, true)
	await _settle()

func _pointer(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	await _settle()

func _settle() -> void:
	await process_frame
	await process_frame

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)
