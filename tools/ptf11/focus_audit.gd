extends SceneTree

const Fixture = preload("focus_fixture.gd")
const Formatter = preload("res://scripts/event_preview.gd")
const Reward = preload("res://scripts/event_reward_preview.gd")
const Rules = preload("res://scripts/event_rules.gd")
const Data = preload("res://scripts/game_data.gd")
const Run = preload("res://scripts/run_engine.gd")
const View = preload("res://scripts/event_view.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Text = preload("res://scripts/event_view_text.gd")
const Glossary = preload("res://scripts/glossary.gd")
const SETTLE_FRAMES: int = 3
const OFF_CHOICE := Vector2(3, 3)
const CENTER_TOLERANCE: float = 1.0
const MIN_GROUP_SCALE: float = 0.75
const ASH_ALL: String = "ash_confessional/all"
const PARTIAL_SPELLS: Array[String] = ["guiding_flare", "dawnstep"]
const CHANGED_ROW: String = "Dawnstep becomes Guiding Flare."

var _canvas: SubViewport
var _view: Control
var _baseline: bool
var _failures: int = 0
var _choices: int = 0
var _row_mismatches: int = 0
var _input_mismatches: int = 0
var _name_only: int = 0
var _zero_plates: int = 0
var _smallest: float = INF
var _smallest_key: String = ""
var _smallest_content: float
var _smallest_tooltip: float
var _below_group_scale: int = 0
var _ash_native_width_fit: bool = false

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_baseline = OS.get_cmdline_user_args().has("--baseline")
	_run.call_deferred()

func _run() -> void:
	_canvas = SubViewport.new()
	_canvas.size = Fixture.PROOF_SIZE
	root.add_child(_canvas)
	_view = View.new()
	_canvas.add_child(_view)
	for event_id: String in Data.events():
		await _present(Fixture.stocked(event_id))
		for index: int in range(_view.choices.size()):
			if _view.choices[index].available: await _audit_choice(event_id, index)
	if not _baseline: await _check_interleaved_pairs()
	await _check_full_health()
	_check_defiance_renderer()
	_partial_transform()
	await _check_motion()
	print("PTF11 TOTAL choices=%d row_mismatches=%d input_mismatches=%d name_only=%d zero_plates=%d failures=%d" % [_choices, _row_mismatches, _input_mismatches, _name_only, _zero_plates, _failures])
	print("PTF11 SMALLEST %s scale=%.6f content=%.6f tooltip=%.6f" % [_smallest_key, _smallest, _smallest_content, _smallest_tooltip])
	if not _baseline: print("PTF13 GROUP SCALE minimum=%.2f below=%d" % [MIN_GROUP_SCALE, _below_group_scale])
	_canvas.free()
	quit(1 if _failures or _below_group_scale or (not _baseline and not _ash_native_width_fit) else 0)

func _present(state: Dictionary, reduced: bool = true) -> void:
	_view.present(state, reduced)
	_view.finish_animation_for_test()
	for frame: int in range(SETTLE_FRAMES): await process_frame

func _audit_choice(event_id: String, index: int) -> void:
	var choice: Button = _view.choices[index]
	var key: String = event_id + "/" + choice.choice_id
	var expected: Array[String]
	var picture_rows: Array[Dictionary]
	var missing: Array[String]
	for row: RichTextLabel in choice.rows:
		var line: Dictionary = row.get_meta("event_preview")
		var row_plates: Array[String] = _expected_plates(line)
		if row_plates.is_empty():
			missing.append(line["text"])
		else:
			picture_rows.append(line)
			expected.append_array(row_plates)
	_choices += 1
	_expect(Fixture.select(_view, choice.choice_id, false), key + " receives keyboard focus")
	var focus: Array[String] = Fixture.plates(_view.hover_preview.current_line)
	_expect(Fixture.select(_view, choice.choice_id, true), key + " receives controller focus")
	var same_input: bool = Fixture.plates(_view.hover_preview.current_line) == focus
	_view.preview_choice(index)
	same_input = same_input and Fixture.plates(_view.hover_preview.current_line) == focus
	var stage: Control = _view.hover_preview.current
	if focus != expected:
		_row_mismatches += 1
		_check(false, "%s expected %s saw %s" % [key, expected, focus])
		var unmatched: Array[String] = focus.duplicate()
		for line: Dictionary in picture_rows:
			for id: String in _expected_plates(line):
				if unmatched.has(id): unmatched.erase(id)
				else: missing.append(line["text"])
	if not focus.is_empty():
		_audit_renderer(stage, key)
	# Title, side gap, and every displayed text row all use the same preview.
	var points: Array[Vector2] = [Fixture.point(choice, Vector2(choice.size.x * 0.5, 16.0)), Fixture.point(choice, Vector2(4.0, choice.size.y * 0.5))]
	for row: RichTextLabel in choice.rows: points.append(Fixture.point(row, row.size * 0.5))
	for position: Vector2 in points:
		await Fixture.move_pointer(_view, position)
		same_input = same_input and Fixture.plates(_view.hover_preview.current_line) == focus
		if not _baseline and not focus.is_empty(): same_input = same_input and _view.hover_preview.current == stage
	if not _baseline and not focus.is_empty() and focus == expected: _check_built_rows(stage, picture_rows, key)
	if not focus.is_empty() and (stage.get_meta("preview_line", {}).get("kind") == "group" or (_baseline and focus.size() > 1)):
		_measure_group(stage, key, focus)
	if not same_input: _input_mismatches += 1
	_check(same_input, key + " choice preview is identical for focus, title, gap and each row")
	print("%s plates=[%s] missing=%s" % [key, "|".join(focus), JSON.stringify(missing)])

# Derive expectations from the displayed copy and identities, independent of
# the preview selector and its signed amount metadata.
func _expected_plates(line: Dictionary) -> Array[String]:
	var kind: String = line["kind"]
	var text: String = line["text"]
	var result: Array[String]
	if text.contains("@icon(defiance)"): result.append("defiance:defiance")
	elif kind != "plain" and Reward.can_build_hover_line(line): result.append_array(Fixture.plates(line))
	elif _has_amount(text) and _amount(text) != 0:
		var resource: String = "health" if text.contains("@icon(health)") else "ember"
		if text.contains("@icon(health)") or text.ends_with(" Embers."):
			var sign: String = "cost" if text.begins_with("Lose ") or text.begins_with("Pay ") or text.begins_with("−") else "gain"
			result.append(sign + ":" + resource)
	return result

func _has_amount(text: String) -> bool:
	return text.begins_with("+") or text.begins_with("−") or text.begins_with("Gain ") or text.begins_with("Lose ") or text.begins_with("Heal ") or text.begins_with("Pay ")

func _amount(text: String) -> int:
	var index: int = 0 if text.begins_with("+") or text.begins_with("−") else 1
	return text.get_slice(" ", index).replace("−", "-").to_int()

func _check_built_rows(stage: Control, rows: Array[Dictionary], key: String) -> void:
	var content: Control = stage.get_node("Rewards")
	var grouped: bool = rows.size() > 1
	var slots: Array[Array]
	var last_was_pair: bool = false
	for line: Dictionary in rows:
		var is_pair: bool = line["kind"] in ["transform", "reforge"]
		if is_pair and last_was_pair: slots.back().append(line)
		else: slots.append([line])
		last_was_pair = is_pair
	if grouped:
		var has_slots: bool = content is HBoxContainer and content.get_child_count() == slots.size()
		_expect(has_slots, key + " has one horizontal slot per pair run or other picture row")
		if not has_slots: return
		_expect(content.alignment == BoxContainer.ALIGNMENT_CENTER, key + " keeps the Rewards row centred")
	for index: int in range(slots.size()):
		var part: Control = content.get_child(index) if grouped else content
		if grouped:
			var center: float = part.position.y + part.size.y * 0.5
			_expect(part.size_flags_vertical == Control.SIZE_SHRINK_CENTER and absf(center - content.size.y * 0.5) <= CENTER_TOLERANCE, key + " centres each slot vertically")
		var lines: Array = slots[index]
		var line: Dictionary = lines[0]
		if line["kind"] in ["transform", "reforge"]: _check_pair_column(part, lines, grouped, key)
		else: _check_picture(part, line, key)

func _check_pair_column(column: Control, lines: Array, grouped: bool, key: String) -> void:
	_expect(column is VBoxContainer, key + " has a vertical pair column")
	if not column is VBoxContainer: return
	if grouped: _expect(column.alignment == BoxContainer.ALIGNMENT_CENTER, key + " keeps the pair column centred")
	var row: int = 0
	for line: Dictionary in lines:
		var ids: Array = line["ids"]
		for index: int in range(0, ids.size() - 1, 2):
			var pair: Node = column.get_child(row) if row < column.get_child_count() else null
			var has_arrow: bool = pair is HBoxContainer and pair.get_child_count() == 3 and pair.get_child(1) is Label and pair.get_child(1).text == "→"
			_expect(has_arrow, key + " keeps both plates and the arrow inside each pair")
			if has_arrow: _check_picture(pair, {"kind": line["kind"], "ids": ids.slice(index, index + 2)}, key)
			row += 1
	_expect(column.get_child_count() == row, key + " has exactly one row per pair")

func _check_picture(part: Node, line: Dictionary, key: String) -> void:
	var kind: String = line["kind"]
	if kind in ["card", "card_choice", "item", "lose_item", "transform"]:
		var drawn: Array[String]
		for card: Control in part.find_children("CardWidget", "", true, false): drawn.append(card.get("card_id"))
		_expect(drawn == line["ids"], key + " shows the exact card faces in row order")
	elif kind in ["relic", "equipment", "omen", "defiance", "reforge"]:
		var drawn: Array[String]
		if part.has_meta("reward_id"): drawn.append(part.get_meta("reward_id"))
		for node: PanelContainer in part.find_children("*", "PanelContainer", true, false):
			if node.has_meta("event_reward_plate") and node.has_meta("reward_id"): drawn.append(node.get_meta("reward_id"))
		_expect(drawn == line["ids"], key + " shows the exact icon plates in row order")
	if kind != "plain" and kind != "defiance": return
	var title: Label = part.find_child("RewardName", true, false)
	var text: String = line["text"]
	for icon: String in ["health", "defiance"]:
		text = text.replace("@icon(%s)" % icon, Icons.label(icon))
	_expect(title != null and title.text == text, key + " renders exact caption " + text)
	if title != null and _expected_plates(line)[0].begins_with("cost:"):
		_expect(title.get_theme_color("font_color") == Text.tone(line["text"]), key + " uses the choice row's cost colour")

func _audit_renderer(stage: Control, key: String) -> void:
	for title: Label in stage.find_children("RewardName", "Label", true, false):
		var contents: Node = title.get_parent()
		if _has_amount(title.text):
			if _amount(title.text) == 0:
				_zero_plates += 1
				_check(false, key + " zero plate " + title.text)
		elif not contents.has_node("RewardDescription") and contents.find_child("CardWidget", true, false) == null:
			_name_only += 1
			print("PTF11 NAME ONLY %s %s" % [key, title.text])
			_check(false, key + " name-only icon plate " + title.text)
	for card: Control in stage.find_children("CardWidget", "", true, false):
		var rules: RichTextLabel = card.get("desc_label")
		var summary: Control = card.find_child("IconSummary", true, false)
		var has_summary: bool = summary != null and summary.visible and summary.get_child_count() > 0
		if not has_summary and (rules == null or not rules.visible or rules.get_parsed_text().strip_edges().is_empty()):
			_name_only += 1
			print("PTF11 NAME ONLY %s %s" % [key, card.get("card_id")])
			_check(false, key + " name-only card " + str(card.get("card_id")))

func _measure_group(stage: Control, key: String, parts: Array[String]) -> void:
	var content: Control = stage.get_node("Rewards")
	var scale_factor: float = content.scale.x * stage.scale.x
	if key == ASH_ALL:
		_ash_native_width_fit = is_equal_approx(content.scale.x, 1.0)
		print("PTF13 ASH %s scale=%.6f content=%.6f tooltip=%.6f width=%.1f max_width=%.1f native_width_fit=%s" % [key, scale_factor, content.scale.x, stage.scale.x, content.get_combined_minimum_size().x, Reward.MAX_WIDTH, _ash_native_width_fit])
	if not _baseline and scale_factor < MIN_GROUP_SCALE:
		_below_group_scale += 1
		print("PTF13 BELOW GROUP SCALE %s scale=%.6f content=%.6f tooltip=%.6f parts=[%s]" % [key, scale_factor, content.scale.x, stage.scale.x, "|".join(parts)])
	if scale_factor >= _smallest: return
	_smallest = scale_factor
	_smallest_key = key
	_smallest_content = content.scale.x
	_smallest_tooltip = stage.scale.x

func _check_interleaved_pairs() -> void:
	var state: Dictionary = Fixture.stocked("ash_confessional")
	var ash: Array[Dictionary] = Formatter.display_rows(Rules.preview_lines(state, "ash_confessional", "all"))
	var forge: Array[Dictionary] = Formatter.display_rows(Rules.preview_lines(Fixture.stocked("abandoned_forge"), "abandoned_forge", "weapon"))
	var offer: Dictionary = {"kind": "card_choice", "ids": PARTIAL_SPELLS, "text": ""}
	var double_transform: Dictionary = ash[0].duplicate(true)
	double_transform["ids"].append_array(ash[1]["ids"])
	var rows: Array[Dictionary] = [forge[1], double_transform, forge[0], ash[3], ash[2], offer]
	var stage: Control = Reward.build(Reward.hover_line(rows), state)
	_canvas.add_child(stage)
	for frame: int in range(SETTLE_FRAMES): await process_frame
	var failures_before: int = _failures
	_check_built_rows(stage, rows, "interleaved pair fixture")
	print("PTF13 INTERLEAVED parts=%d failures=%d" % [rows.size(), _failures - failures_before])
	stage.free()

func _check_full_health() -> void:
	await _present(Fixture.full_health(Fixture.stocked("patient_surgeon")))
	var key: String = "patient_surgeon/stitches (full Health)"
	_expect(Fixture.select(_view, "stitches", true), key + " receives focus")
	var actual: Array[String] = Fixture.plates(_view.hover_preview.current_line)
	print("PTF11 FULL HEALTH %s plates=%s" % [key, JSON.stringify(actual)])
	_check(actual == ["cost:ember"], key + " renders only the cost")
	if not actual.is_empty(): _audit_renderer(_view.hover_preview.current, key)
	await _present(Fixture.full_health(Fixture.stocked("moth_library")))
	_expect(Fixture.select(_view, "burn", true), "moth_library/burn (full Health) receives focus")
	_check(_view.hover_preview.current_line.is_empty() and is_equal_approx(_view.preview_brightness, 1.0), "A choice with only a zero heal leaves the painting visible")
	if not _view.hover_preview.current_line.is_empty(): _audit_renderer(_view.hover_preview.current, "moth_library/burn (full Health)")
	var zero: Dictionary = Reward.row_hover_line({"kind": "plain", "ids": [], "text": "Gain 0 Embers."})
	_check(zero.is_empty(), "Zero Ember substitution has no picture")
	if not zero.is_empty(): _zero_plates += 1

func _check_defiance_renderer() -> void:
	var id: String = "defiance"
	var text: String = str(Rules.preview_lines(Fixture.stocked("shrine_last_door"), "shrine_last_door", "kneel")[1]["text"])
	var stage: Control = Reward.build({"kind": id, "ids": [id], "text": text}, {})
	_audit_renderer(stage, "direct:defiance")
	var plate: Control = stage.find_child("EventRewardPlate", true, false)
	_check(plate.get_meta("reward_description", "") == Glossary.definition(id), "Defiance exposes the existing glossary body to keyword panels")
	stage.free()

func _partial_transform() -> void:
	var state: Dictionary = Fixture.stocked("mirror_of_skins")
	state["attuned_magic_cards"] = PARTIAL_SPELLS.duplicate()
	var definitions: Dictionary = Data.cards()
	var original: Dictionary = definitions.duplicate()
	for id: String in original:
		definitions[id] = (original[id] as Dictionary).duplicate()
		definitions[id]["reward_pool"] = id == PARTIAL_SPELLS[0]
	var receipt: Dictionary = Run.new().resolve_map_event(state, "trade")
	var lines: Array[Dictionary] = Rules.preview_lines(state, "mirror_of_skins", "trade")
	var rows: Array[Dictionary] = Formatter.display_rows(lines)
	var same_spell: Array[String] = [PARTIAL_SPELLS[0]]
	state["attuned_magic_cards"] = same_spell
	var unchanged: Array[Dictionary] = Formatter.display_rows(Rules.preview_lines(state, "mirror_of_skins", "trade"))
	definitions.clear()
	definitions.merge(original)
	print("PTF11 PARTIAL outcomes=%s rows=%s unchanged=%s" % [JSON.stringify(receipt["event_state"]["outcomes"]), JSON.stringify(rows), JSON.stringify(unchanged)])
	_check(rows.size() == 1 and rows[0]["text"] == CHANGED_ROW and rows[0]["ids"] == [PARTIAL_SPELLS[1], PARTIAL_SPELLS[0]], "Partial transform lists only the changed spell")
	_check(unchanged.size() == 1 and unchanged[0]["text"] == "Nothing changes.", "Unchanged transform keeps the empty message")

func _check_motion() -> void:
	await _present(Fixture.stocked("hungry_door"), false)
	var row: RichTextLabel = _view.choices[0].rows[2]
	await Fixture.move_pointer(_view, Fixture.point(row, row.size * 0.5))
	var before: Array[String] = Fixture.plates(_view.hover_preview.current_line)
	_view.set_reduced_motion(true)
	var reduced: Array[String] = Fixture.plates(_view.hover_preview.current_line)
	_view.set_reduced_motion(false)
	var normal: Array[String] = Fixture.plates(_view.hover_preview.current_line)
	print("PTF11 MOTION before=%s reduced=%s normal=%s" % [before, reduced, normal])
	_check(not before.is_empty() and before == reduced and before == normal, "Both Reduced Motion toggles keep the choice preview")
	await Fixture.move_pointer(_view, Fixture.point(_view.art, _view.art.size * 0.5))
	_expect(_view.hover_preview.current_line.is_empty(), "Moving to the art clears the preview")
	await Fixture.move_pointer(_view, OFF_CHOICE)
	_expect(_view.hover_preview.current_line.is_empty(), "Moving off the event clears the preview")

func _check(condition: bool, message: String) -> void:
	if not _baseline: _expect(condition, message)

func _expect(condition: bool, message: String) -> void:
	if condition: return
	_failures += 1
	print("PTF11 FAIL " + message)
