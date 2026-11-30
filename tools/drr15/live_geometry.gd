extends "fight.gd"
## Compare production draw geometry on the matched encounter and its dragon roster.

const Actor = preload("res://scripts/actor_presentation.gd")
const VIEWS := {
	"front": Vector2i.DOWN, "front_mirrored": Vector2i.RIGHT,
	"rear": Vector2i.UP, "rear_mirrored": Vector2i.LEFT,
}
const PROOF_ROSTER := {
	"lightning_wisp": Vector2i(1, 6),
	"iskaldra": Vector2i(0, 0), "noctyrax": Vector2i(2, 0),
	"tharokh": Vector2i(0, 2), "vaeloryx": Vector2i(6, 0), "vyraketh": Vector2i(6, 4),
}
const PROOF_ENEMY_ID_START := 20

func _capture() -> Dictionary:
	var board: Control = _scene.get("board_view")
	var actor: Dictionary = _boss_unit(board)
	var baseline: bool = OS.get_cmdline_user_args().has("--baseline")
	_hover_boss(board, actor)
	await _frame()
	var hud: Dictionary = _measure_hud(board, actor, baseline)
	if hud.is_empty():
		_fail("Could not measure expanded Skybreak HUD")
		return {}

	var state: Dictionary = _scene.get("_combat_state").duplicate(true)
	var combat := Combat.new()
	var enemy_id: int = PROOF_ENEMY_ID_START
	for kind: String in PROOF_ROSTER:
		state["enemies"].append(combat._spawned_enemy_entry(state, kind, enemy_id, PROOF_ROSTER[kind], kind == "lightning_wisp"))
		enemy_id += 1
	_scene.call("_render_board_state", state, {})
	await _frame()

	var actual: Dictionary = {}
	var mutated: Dictionary = {}
	for unit: Dictionary in board.call("_visible_units"):
		var kind: String = unit["type"]
		var renderer: Node = board.call("unit_cutout_renderer", unit)
		if not is_instance_valid(renderer):
			_fail("Live draw probe missing renderer: " + kind)
			return {}
		actual[kind] = {}
		mutated[kind] = {}
		for view: String in VIEWS:
			if not _set_view(renderer, kind, view):
				_fail("Live draw probe could not select %s for %s" % [view, kind])
				return {}
			actual[kind][view] = _placement(board, unit, renderer)
			# Alter only the live board draw cache. Both measurements call the
			# production getters, and the original cache entry is restored.
			if not baseline and ((kind == "zekarion" and view == "front")
					or (kind == "lightning_wisp" and view == "rear_mirrored")):
				mutated[kind][view] = _mutated_placement(board, unit, renderer)
	if actual.size() != PROOF_ROSTER.size() + 2 or not actual.has_all(["player", "zekarion"]):
		_fail("Incomplete live draw roster: " + str(actual.keys()))
		return {}
	return {"frames": 1, "placements": actual, "mutated": mutated, "hud": hud}

func _set_view(renderer: Node, kind: String, view: String) -> bool:
	var facing: String = view.get_slice("_", 0)
	var mirrored: bool = view.ends_with("_mirrored")
	var motion: Dictionary = {"clip": "rest", "direction": VIEWS[view]}
	if kind == "player":
		motion["hero_facing"] = {"facing": facing, "mirrored": mirrored}
	renderer.call("present", motion, true)
	return renderer.get("facing") == facing and renderer.get("mirrored") == mirrored

func _placement(board: Control, unit: Dictionary, renderer: Node) -> Dictionary:
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var center: Vector2 = board.call("_unit_center", unit)
	var rect: Rect2 = board.call("_unit_draw_rect", unit)
	var draw: Rect2 = board.call("_unit_texture_draw_rect", unit, center)
	var source_anchor: Vector2 = (center - rect.position) * Actor.SOURCE_SIZE / rect.size
	var kind: String = unit["type"]
	if Actor.has_profile(kind):
		source_anchor = Actor.floor_anchor(kind, renderer.get("facing"), renderer.get("mirrored"))
	var anchor: Vector2 = transform * (rect.position + source_anchor * rect.size / Actor.SOURCE_SIZE)
	var screen_center: Vector2 = transform * center
	return {"rect": _rect_values(_screen_rect(rect, transform)), "draw": _rect_values(_screen_rect(draw, transform)),
		"source_anchor": [source_anchor.x, source_anchor.y], "anchor": [anchor.x, anchor.y],
		"center": [screen_center.x, screen_center.y]}

func _mutated_placement(board: Control, unit: Dictionary, renderer: Node) -> Dictionary:
	var cache: Dictionary = board.get("_unit_draw_rect_cache")
	var entry: Array = cache[unit["key"]]
	var before: Rect2 = entry[10]
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var delta: Vector2 = transform.affine_inverse().basis_xform(Vector2.RIGHT)
	entry[10] = Rect2(before.position + delta, before.size)
	var mutated: Dictionary = _placement(board, unit, renderer)
	entry[10] = before
	return mutated

func _measure_hud(board: Control, unit: Dictionary, front_only: bool) -> Dictionary:
	var result: Dictionary = {}
	var renderer: Node = board.call("unit_cutout_renderer", unit)
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var front: Texture2D = (board.get("_unit_textures") as Dictionary).get("zekarion")
	var rear: Texture2D = (board.get("_unit_rear_textures") as Dictionary).get("zekarion")
	if front == null or (not front_only and rear == null):
		return {}
	for view: String in VIEWS:
		if front_only and view.begins_with("rear"):
			continue
		if not _set_view(renderer, "zekarion", view):
			return {}
		var texture: Texture2D = rear if view.begins_with("rear") else front
		var image: Image = texture.get_image()
		var alpha: Rect2i = image.get_used_rect()
		var rect: Rect2 = board.call("_unit_draw_rect", unit)
		var opaque: Vector2 = rect.position + Vector2(alpha.position) * rect.size / Vector2(image.get_size())
		var hud: Rect2 = board.call("enemy_intent_visual_global_rect", unit["key"])
		if not hud.has_area():
			return {}
		var clear_rect: Rect2 = board.call("_enemy_hud_actor_clear_rect", unit, board.call("_unit_center", unit))
		var y: float = (transform * opaque).y
		result[view] = {"opaque_top": y, "hud_bottom": hud.end.y, "gap": y - hud.end.y,
			"clearance": _rect_values(_screen_rect(clear_rect, transform)), "hud": _rect_values(hud)}
	return result
