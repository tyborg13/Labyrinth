extends RefCounted

const View = preload("res://scripts/event_view.gd")
const Events = preload("res://scripts/event_rules.gd")
const Data = preload("res://scripts/game_data.gd")
const Run = preload("res://scripts/run_engine.gd")
const Fixtures = preload("res://tests/suites/event_view_suite.gd")

const DOOR_ID: String = "hungry_door"
const FIXTURE_ITEM: String = "crimson_draught"
const INVENTORIES: Array = ["pack", "equipped", "none"]
const SETTLE_FRAMES: int = 3
const PROOF_SIZE := Vector2i(1920, 1080)
static var _inline_icon_pattern := RegEx.create_from_string("@icon\\([^)]+\\)")

static func door_state(inventory: String) -> Dictionary:
	var state: Dictionary = Fixtures.fixture(DOOR_ID)
	var packed: Array[String]
	var equipped: Array[String]
	if inventory == "pack": packed.append(FIXTURE_ITEM)
	if inventory == "equipped": equipped.append(FIXTURE_ITEM)
	state["item_inventory"] = packed
	state["equipped_items"] = equipped
	return Run.new()._rebuild_deck_cards(state)

static func present(view: Control, state: Dictionary, reduced_motion: bool = true) -> void:
	view.present(state, reduced_motion)
	view.finish_animation_for_test()
	for frame: int in range(SETTLE_FRAMES): await view.get_tree().process_frame

static func pointer(view: Control, point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	view.handle_input(motion)
	view.get_viewport().push_input(motion, true)
	await view.get_tree().process_frame

static func row_point(row: RichTextLabel) -> Vector2:
	return row.get_global_transform_with_canvas() * (row.size * 0.5)

static func shown(view: Control) -> String:
	var preview: Control = view.hover_preview
	if not is_instance_valid(preview.current) or not preview.current.is_visible_in_tree() or preview.current_line.is_empty():
		return ""
	var line: Dictionary = preview.current_line
	return "%s:%s" % [line["kind"], ",".join(line["ids"])]

static func door_rows(view: Control, inventory: String, defects: Array[String]) -> int:
	var state: Dictionary = door_state(inventory)
	await present(view, state)
	var engine := Run.new()
	for index: int in range(view.choices.size()):
		var button: Button = view.choices[index]
		var rows: Array[String]
		var hover: Array[String]
		var title_point: Vector2 = button.get_global_transform_with_canvas() * Vector2(button.size.x * 0.5, 20.0)
		await pointer(view, title_point)
		hover.append(shown(view))
		for row: RichTextLabel in button.rows:
			rows.append(row.get_parsed_text())
			await pointer(view, row_point(row))
			hover.append(shown(view))
		_focus(view, index)
		print("PTF10 DOOR state=%s choice=%s available=%s rows=%s hover=%s focus=%s" % [
			inventory, button.choice_id, str(button.available), JSON.stringify(rows), JSON.stringify(hover), JSON.stringify(shown(view))])
		await _audit_choice(view, state, DOOR_ID, index, engine, defects)
	return view.choices.size()

static func audit(view: Control, defects: Array[String]) -> int:
	var engine := Run.new()
	var count: int = 0
	var template: Dictionary = engine.create_new_run(Fixtures.FIXTURE_SEED, Fixtures.Store.default_data())
	var ids: Array = Data.events().keys()
	ids.sort()
	for id: String in ids:
		if id == DOOR_ID: continue
		var state: Dictionary = Fixtures.fixture(id, true, template)
		var choices: Array = Data.event_def(id)["choices"]
		var mixed_indices: Array[int]
		for index: int in range(choices.size()):
			if _mixed(choices[index]["effects"]): mixed_indices.append(index)
		if mixed_indices.is_empty(): continue
		await present(view, state)
		for index: int in mixed_indices:
			await _audit_choice(view, state, id, index, engine, defects)
			count += 1
	return count

static func _mixed(effects: Array) -> bool:
	var loss: bool = false
	var gain: bool = false
	for effect: Dictionary in effects:
		var kind: String = effect["type"]
		if kind in ["hp", "max_hp", "embers"]:
			loss = loss or int(effect["amount"]) < 0
			gain = gain or int(effect["amount"]) > 0
		elif kind == "omen":
			var bane: bool = Data.omen_def(effect["id"])["kind"] == "bane"
			loss = loss or bane
			gain = gain or not bane
		elif kind in ["lose_item", "reforge", "transform_magic"]:
			loss = true
			gain = gain or kind != "lose_item"
		else:
			gain = true
	return loss and gain

static func _audit_choice(view: Control, state: Dictionary, id: String, index: int, engine: RefCounted, defects: Array[String]) -> void:
	var button: Button = view.choices[index]
	var key: String = id + "/" + button.choice_id
	if id == DOOR_ID:
		key += "/" + ("pack" if not state["item_inventory"].is_empty() else "equipped" if not state["equipped_items"].is_empty() else "none")
	for issue: String in view.fit_report():
		_add(defects, "%s: %s" % [key, issue])
	var effects: Array = Events.choice_def(id, button.choice_id)["effects"]
	var lines: Array[Dictionary] = view.cached_preview_lines(button.choice_id)
	if lines.size() != effects.size():
		_add(defects, key + ": effect row count")
		return
	var visible: Array[RichTextLabel]
	for row: RichTextLabel in button.rows:
		if row.has_meta("event_preview"): visible.append(row)
		var bounds: Rect2 = row.get_global_rect()
		if not row.is_visible_in_tree() or not button.get_global_rect().grow(1.0).encloses(bounds):
			_add(defects, key + ": row outside choice " + row.get_parsed_text())
		if row.get_parsed_text().strip_edges().is_empty():
			_add(defects, key + ": empty rendered row")
	if not button.available: return
	var resolved: Dictionary = engine.resolve_map_event(state, button.choice_id)
	if Events.preview_choice(state, button.choice_id) != resolved["event_state"]["outcomes"]:
		_add(defects, key + ": preview differs from commit")
	var transaction: Dictionary = Events.apply_effects(state, effects, Events.rng_for(state, "choice|%s" % button.choice_id), engine)
	var cursor: int = 0
	var preview_ids: Array[String]
	var preview_kinds: Array[String]
	var pointer_points: Array[Vector2]
	for effect_index: int in range(lines.size()):
		var line: Dictionary = lines[effect_index]
		var outcomes: Array = transaction["effect_outcomes"][effect_index]
		var expected: Array[Dictionary] = _expected_rows(line, outcomes)
		if cursor >= visible.size():
			_add(defects, key + ": missing effect row " + str(line["text"]))
			continue
		# A grouped baseline row consumes one slot, so later effects are still
		# checked in authored order.
		var first_text: String = visible[cursor].get_parsed_text()
		if expected.size() > 1 and not _matches_row_text(visible[cursor], expected[0]["text"]):
			_add(defects, key + ": results share a row or appear only on hover " + first_text)
			cursor += 1
			continue
		for entry: Dictionary in expected:
			if not entry.get("ids", []).is_empty():
				preview_ids.append_array(entry["ids"])
				preview_kinds.append(entry["kind"])
			if cursor >= visible.size():
				_add(defects, key + ": missing rendered row " + str(entry["text"]))
				break
			var row: RichTextLabel = visible[cursor]
			cursor += 1
			if not _matches_row_text(row, entry["text"]):
				_add(defects, "%s: expected %s saw %s" % [key, entry["text"], row.get_parsed_text()])
			pointer_points.append(row_point(row))
	if cursor != visible.size():
		_add(defects, key + ": extra rendered rows")
	var expected_preview: String = ""
	if not preview_kinds.is_empty():
		var preview_kind: String = "group" if preview_kinds.size() > 1 else preview_kinds[0]
		expected_preview = "%s:%s" % [preview_kind, ",".join(preview_ids)]
	for point: Vector2 in pointer_points:
		await pointer(view, point)
		if shown(view) != expected_preview:
			_add(defects, "%s: expected hover %s saw %s" % [key, expected_preview, shown(view)])
	_focus(view, index)
	if shown(view) != expected_preview:
		_add(defects, "%s: expected focus %s saw %s" % [key, expected_preview, shown(view)])

static func _expected_rows(line: Dictionary, outcomes: Array) -> Array[Dictionary]:
	var result: Array[Dictionary]
	var kind: String = line["kind"]
	var ids: Array = line["ids"]
	if kind in ["relic", "equipment", "card", "item", "lose_item"] and not ids.is_empty():
		for outcome: Dictionary in outcomes:
			var id: String = outcome["id"]
			var definition: Dictionary
			match kind:
				"relic": definition = Data.relic_def(id)
				"equipment": definition = Data.equipment_def(id)
				_: definition = Data.card_def(id)
			var verb: String = "Lose" if kind == "lose_item" else "Gain"
			result.append({"text": "%s %s." % [verb, definition["name"]], "kind": kind, "ids": [id]})
		return result
	if kind == "transform":
		for outcome: Dictionary in outcomes:
			if not outcome.has("to"): continue
			var before: String = outcome["from"]
			var after: String = outcome["to"]
			result.append({"text": "%s becomes %s." % [Data.card_def(before)["name"], Data.card_def(after)["name"]],
				"kind": kind, "ids": [before, after]})
		if not result.is_empty(): return result
	var text: String = line["text"]
	var resource: String = ""
	var amount: int = 0
	if not outcomes.is_empty():
		var outcome: Dictionary = outcomes[0]
		amount = int(outcome.get("amount", 0))
		if outcome["type"] in ["hp", "heal", "heal_percent", "max_hp"]: resource = "health"
		if outcome["type"] == "embers": resource = "ember"
		match str(outcome["type"]):
			"hp": text = "Lose %d @icon(health)." % absi(amount) if text.begins_with("Lose") else "Heal %d @icon(health)." % amount
			"heal", "heal_percent": text = "Heal %d @icon(health)." % amount
			"max_hp": text = "%s%d max @icon(health)." % [text.left(1), absi(amount)]
			"embers": text = "Pay %d Embers." % absi(amount) if text.begins_with("Pay") else "Gain %d Embers." % amount
	# RichTextLabel returns a space for inline images.
	text = _inline_icon_pattern.sub(text, " ", true)
	if kind in ["card_choice", "reforge", "omen", "defiance"] and not ids.is_empty():
		result.append({"text": text, "kind": kind, "ids": ids})
	elif not resource.is_empty() and amount != 0:
		result.append({"text": text, "kind": "cost" if amount < 0 else "gain", "ids": [resource]})
	else:
		result.append({"text": text})
	return result

static func _focus(view: Control, index: int) -> void:
	# Older EventView versions only refresh preview on focus_entered.
	if view.focused_choice_index() == index: view.choices[index].release_focus()
	view.move_focus(index - view.focused_choice_index())

static func _add(defects: Array[String], issue: String) -> void:
	if not defects.has(issue): defects.append(issue)

static func _matches_row_text(row: RichTextLabel, expected: String) -> bool:
	var copy: String = expected.replace("@kw(movement)", "Movement")
	var rendered: String = row.get_parsed_text()
	if rendered == copy:
		return true
	# pol-90 can keep the last two words together on a wrapped detail row.
	var separator: int = copy.strip_edges(false).rfind(" ")
	return separator >= 0 and row.get_line_count() >= 2 and rendered == (
		copy.substr(0, separator) + "\u00a0" + copy.substr(separator + 1))
