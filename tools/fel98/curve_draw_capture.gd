extends RefCounted
## Replay only the published curve-capable draw operations, without waiting for
## a frame. The scratch painter submits each intercepted polyline to a detached RID.

const Slices = preload("res://scripts/board_threat_isolation.gd")
const LEGACY_DEPTH := "_draw_enemy_threat_depth_pass"
const ECHO_DEPTH := "_draw_illusion_echo_depth_pass"
const INVALID := Vector2i(-1, -1)

var _canvas: RID
var _commands: Dictionary

func sample(board: Control) -> Dictionary:
	_commands = {}
	_canvas = RenderingServer.canvas_item_create()
	var script: GDScript = board.get_script()
	script.set_meta("fel98_curve_sink", _draw_polyline)
	for layer: Control in board._scene_render_layers_by_tile.values():
		_draw_layer(layer)
	_draw_layer(board._effects_render_layer)
	script.remove_meta("fel98_curve_sink")
	RenderingServer.free_rid(_canvas)
	return _commands

func _draw_layer(layer: Control) -> void:
	if not is_instance_valid(layer) or not layer.is_visible_in_tree(): return
	var slices = layer._layer_slices
	if Slices.supports(layer._render_layer_kind, layer.presentation, layer._has_threat_floor_slot()):
		for canvas: Control in slices.canvases:
			if not canvas.is_visible_in_tree() or is_zero_approx(canvas.modulate.a): continue
			for operation: Array in canvas._render_slice_ops:
				if operation[0] == "_draw_isolated_arrow" or (
					operation[0] == "_draw_effect_overlay" and bool(canvas.presentation.get("effect", {}).get("preview", false))
				):
					canvas.callv(operation[0], operation[1])
		return
	if layer._render_layer_kind == "scene_tile":
		var tile: Vector2i = layer._render_layer_tile
		if tile == INVALID or layer._render_layer_scene_effect_pass != 0: return
		layer.call(LEGACY_DEPTH if layer.has_method(LEGACY_DEPTH) else ECHO_DEPTH, tile)
	elif layer._render_layer_kind == "effects" and bool(layer.presentation.get("effect", {}).get("preview", false)):
		layer._draw_effect_overlay()

func _draw_polyline(effect: Dictionary, points: PackedVector2Array, color: Color, width: float, antialias: bool) -> void:
	var colors := PackedColorArray([color])
	RenderingServer.canvas_item_add_polyline(_canvas, points, colors, width, antialias)
	var key: String = effect.get("_fel98_curve_owner", effect.get("actor_key", ""))
	if not key.begins_with("enemy_"): return
	_commands[key] = int(_commands.get(key, 0)) + 1
