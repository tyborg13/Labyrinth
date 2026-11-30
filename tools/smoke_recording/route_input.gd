extends RefCounted
## Send viewport-space events through the same GUI and board pickers as a player.

const Diagnostics = preload("res://tools/smoke_recording/route_diagnostics.gd")
const ROUTE_MOUSE_DEVICE: int = 157009
const ROUTE_JOYPAD_META: StringName = &"cap09_route_event"

class MouseFilter:
	extends Node

	func _input(event: InputEvent) -> void:
		if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device != ROUTE_MOUSE_DEVICE:
			get_viewport().set_input_as_handled()

var tree: SceneTree
var position := Vector2.ZERO
var warp_pointer: bool
var diagnostics := Diagnostics.new()

func _init(scene_tree: SceneTree, native: bool) -> void:
	tree = scene_tree
	warp_pointer = native

func install_filter() -> void:
	# _input visits the tree in reverse order. An internal back child stays
	# after ordinary root children, including either scene after a scene change.
	tree.root.add_child(MouseFilter.new(), false, Node.INTERNAL_MODE_BACK)
	print("CAP09 INPUT FILTER: route-only mouse")

func point(control: Control) -> Vector2:
	return control.get_global_transform_with_canvas() * (control.size * 0.5)

func motion(destination: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.device = ROUTE_MOUSE_DEVICE
	event.position = destination
	event.global_position = destination
	event.relative = destination - position
	position = destination
	if warp_pointer: tree.root.warp_mouse(destination)
	tree.root.push_input(event, true)

func click_control(target: Control) -> void:
	await click(point(target), MOUSE_BUTTON_LEFT, target)

func click(destination: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT, target: Control = null) -> void:
	diagnostics.remember(destination, target)
	motion(destination)
	await tree.process_frame
	diagnostics.record_hover(tree.root.gui_get_hovered_control())
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.device = ROUTE_MOUSE_DEVICE
		event.button_index = button
		event.pressed = pressed
		event.button_mask = (1 << (button - 1)) if pressed else 0
		event.position = position
		event.global_position = position
		tree.root.push_input(event, true)
		await tree.process_frame

func joy(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		# Controller action bindings use the default device ID.
		event.set_meta(ROUTE_JOYPAD_META, true)
		event.button_index = button
		event.pressed = pressed
		event.pressure = 1.0 if pressed else 0.0
		tree.root.push_input(event, true)
		await tree.process_frame

func usable(control: Control) -> bool:
	return (
		is_instance_valid(control) and control.is_visible_in_tree()
		and control.size.x > 0.0 and control.size.y > 0.0
		and (not control is BaseButton or not (control as BaseButton).disabled)
	)
