extends RefCounted
## Push device events through the fixture viewport's normal input and GUI routing.

var viewport: SubViewport
var scene: Control


func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	viewport.push_input(event, true)


func tap(code: Key) -> void:
	key(code, true)
	key(code, false)


func digit(index: int) -> Key:
	return (KEY_1 + index) as Key


func point_at_tile(tile: Vector2i) -> Vector2:
	var board: Control = scene.board_view
	var position: Vector2 = board.get_global_transform_with_canvas() * (board.call("_tile_center", tile) as Vector2)
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	motion.relative = position - viewport.get_mouse_position()
	viewport.push_input(motion, true)
	return position


func button(position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = position
	event.global_position = position
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	viewport.push_input(event, true)
