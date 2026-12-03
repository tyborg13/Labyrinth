extends RefCounted
## Stage unmeasured prerequisites, then deliver one measured viewport input.
const Cases = preload("res://tools/fel79/cases.gd")

var scene: Control
var board: Control
var window: Window
var pointer: Vector2 = Cases.PARK
var point: Vector2
var slot: int = -1
var kind: String = "click"
var keycode: Key
var button: MouseButton = MOUSE_BUTTON_LEFT
var failure: String

func _init(host: Control, field: Control, viewport: Window) -> void:
	scene = host
	board = field
	window = viewport

func stage(recipe: Dictionary) -> bool:
	motion(Cases.PARK)
	await settle()
	var action: String = recipe["action"]
	if recipe.has("card"):
		var state: Dictionary = scene.get("_combat_state")
		slot = state["deck"]["hand"].find(recipe["card"])
		if slot < 0 or card(slot) == null: return reject("fixture card missing from real hand")
		point = center(card(slot))
	if action == "hover":
		kind = "motion"
		return true
	if action == "select":
		if recipe["route"] == "keyboard":
			set_key((KEY_1 + slot) as Key)
		else:
			motion(point)
			await settle()
			point = center(card(slot))
		return true
	if action in ["aim", "hit", "block", "draw", "heal", "cancel"]:
		motion(point)
		await settle()
		click(center(card(slot)))
		await settle()
		if int(scene.get("_selected_card_index")) != slot: return reject("card click did not select fixture card")
		if action in ["aim", "hit", "cancel"]:
			var target: Vector2i = Cases.primary(recipe)
			if not (scene.get("_pending_target_tiles") as Array).has(target):
				return reject("target tile is outside the real aiming set")
			point = tile(target)
			if action == "aim":
				motion(Cases.PARK)
				await settle()
				kind = "motion"
				point = tile(target)
				if scene.get("_hovered_board_tile") == target: return reject("target is already aimed before pointer input")
				return true
			motion(point)
			await settle()
			point = tile(target)
			if scene.get("_hovered_board_tile") != target: return reject("pointer did not aim at the real board tile")
			if action == "cancel":
				if recipe["route"] == "keyboard": set_key(KEY_ESCAPE)
				else: button = MOUSE_BUTTON_RIGHT
		else:
			if not scene.call("_pending_card_requires_confirmation"): return reject("self card does not await confirmation")
			if recipe["route"] == "keyboard":
				motion(Cases.PARK)
				await settle()
				set_key((KEY_1 + slot) as Key)
				return true
			point = tile(Cases.HERO) if action != "heal" else center(card(slot))
			motion(point)
			await settle()
			point = tile(Cases.HERO) if action != "heal" else center(card(slot))
		return true
	if action == "move":
		motion(tile(Cases.HERO))
		click(tile(Cases.HERO))
		await settle()
		var target: Vector2i = recipe["tile"]
		if not bool(scene.get("_player_movement_selected")) or not (scene.get("_player_movement_target_tiles") as Array).has(target):
			return reject("hero click did not expose requested movement tile")
		motion(tile(target))
		await settle()
		point = tile(target)
		return true
	if action == "pass":
		var chip: Button = scene.call("_selected_card_forecast_chip")
		if not available(chip) or chip.disabled: return reject("Pass button does not accept input")
		if recipe["route"] == "keyboard": set_key(KEY_P)
		else:
			motion(center(chip))
			await settle()
			point = center(chip)
		return true
	var open_button: Button = scene.get("grimoire_button" if recipe["menu"] == "grimoire" else "loadout_button")
	if not available(open_button): return reject("menu button is missing")
	if action == "open":
		motion(center(open_button))
		await settle()
		point = center(open_button)
		return true
	motion(center(open_button))
	click(center(open_button))
	await settle()
	var overlay: Control = menu(recipe["menu"])
	if not available(overlay): return reject("menu click did not open overlay")
	if recipe["route"] == "keyboard":
		set_key(KEY_ESCAPE)
	else:
		var close: Button = close_button(overlay, recipe["menu"])
		if not available(close): return reject("visible close button is missing")
		motion(center(close))
		await settle()
		point = center(close)
	return true

func deliver() -> void:
	match kind:
		"motion": motion(point)
		"click": click(point, button)
		"key":
			for down: bool in [true, false]:
				var event := InputEventKey.new()
				event.keycode = keycode
				event.physical_keycode = keycode
				event.pressed = down
				window.push_input(event, true)

func receipt() -> Dictionary:
	if kind == "key":
		return {"kind": kind, "key": OS.get_keycode_string(keycode)}
	return {"kind": kind, "point": [point.x, point.y], "button": int(button) if kind == "click" else null}

func set_key(value: Key) -> void:
	kind = "key"
	keycode = value

func settle() -> void:
	for frame: int in Cases.SETTLE_FRAMES:
		await window.get_tree().process_frame

func motion(position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	event.relative = position - pointer
	pointer = position
	window.push_input(event, true)

func click(position: Vector2, index: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = index
		event.position = position
		event.global_position = position
		event.pressed = down
		window.push_input(event, true)

func tile(coord: Vector2i) -> Vector2:
	return board.get_global_transform_with_canvas() * Vector2(board.call("_tile_center", coord))

func card(index: int) -> Control:
	return scene.call("_hand_card_control", index)

func menu(id: String) -> Control:
	return scene.get("_grimoire_scrim" if id == "grimoire" else "_upgrade_scrim")

func reject(message: String) -> bool:
	failure = message
	return false

static func available(control: Control) -> bool:
	return is_instance_valid(control) and control.is_visible_in_tree()

static func center(control: Control) -> Vector2:
	return control.get_global_transform_with_canvas() * (control.size * 0.5)

static func close_button(node: Node, id: String) -> Button:
	if node is Button and available(node):
		if (id == "grimoire" and node.tooltip_text == "Close Grimoire") or node.name == "CloseCharacterOverlay":
			return node
	for child: Node in node.get_children():
		var found: Button = close_button(child, id)
		if found != null: return found
	return null
