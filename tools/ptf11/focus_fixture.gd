extends RefCounted

const ViewSuite = preload("res://tests/suites/event_view_suite.gd")
const PROOF_SIZE := Vector2i(1920, 1080)
const WOUNDED_HEALTH: int = 55

static func stocked(event_id: String) -> Dictionary:
	var state: Dictionary = ViewSuite.fixture(event_id, true)
	state["player_hp"] = WOUNDED_HEALTH
	return state

static func select(view: Control, choice_id: String, controller: bool) -> bool:
	var press: InputEvent
	if controller:
		var button := InputEventJoypadButton.new()
		button.button_index = JOY_BUTTON_DPAD_DOWN
		button.pressed = true
		press = button
	else:
		var key := InputEventKey.new()
		key.keycode = KEY_DOWN
		key.pressed = true
		press = key
	for step: int in range(view.choices.size()):
		view.handle_input(press)
		if controller:
			var release: InputEventJoypadButton = press.duplicate()
			release.pressed = false
			view.handle_input(release)
		var index: int = view.focused_choice_index()
		if index >= 0 and view.choices[index].choice_id == choice_id:
			return view.choices[index].has_focus()
	return false

static func picture(line: Dictionary) -> String:
	if line.is_empty(): return "-"
	return "%s:%s" % [line["kind"], ",".join(line["ids"])]

static func plates(line: Dictionary) -> Array[String]:
	var result: Array[String]
	if line.is_empty(): return result
	var kind: String = line["kind"]
	var ids: Array = line["ids"]
	if kind == "group":
		for part: Dictionary in line["parts"]: result.append_array(plates(part))
	elif kind == "item":
		for id: String in ids: result.append("item:" + id)
	elif kind in ["transform", "reforge"]:
		for index: int in range(0, ids.size() - 1, 2):
			result.append("%s:%s,%s" % [kind, ids[index], ids[index + 1]])
	else:
		result.append(picture(line))
	return result

static func point(control: Control, local: Vector2) -> Vector2:
	return control.get_global_transform_with_canvas() * local

static func move_pointer(view: Control, position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	view.handle_input(motion)
	view.get_viewport().push_input(motion, true)
	await view.get_tree().process_frame

static func full_health(state: Dictionary) -> Dictionary:
	state["player_hp"] = state["player_max_hp"]
	return state
