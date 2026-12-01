extends SceneTree
## Compare live dragon projection, intents and shadows at a fixed viewport size.

const Board = preload("res://scripts/combat_board_view.gd")
const Layout = preload("res://tests/suites/combat_board_layout_suite.gd")
const Catalog = preload("res://scripts/game_data.gd")
const Actor = preload("res://scripts/actor_presentation.gd")
const Cache = preload("res://scripts/unit_shadow_cache_resource.gd")
const ViewportSize := Vector2i(1920, 1080)
const FitRect := Rect2(36, 122, 1848, 616)
const BossOrigin := Vector2i(3, 3)
const BossKey := "enemy_92"
const Views := {
	"front_l": Vector2i(0, 3), "front_r": Vector2i(3, 0),
	"rear_l": Vector2i(0, -3), "rear_r": Vector2i(-3, 0),
}
const Dragons := ["vaeloryx", "zekarion", "tharokh", "vyraketh", "iskaldra", "noctyrax"]

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Supply the parity receipt path")
		quit(1)
		return
	root.size = ViewportSize
	var samples: Dictionary = {}
	for dragon: String in Dragons:
		var board := Board.new()
		board.size = Vector2(ViewportSize)
		root.add_child(board)
		var def: Dictionary = Catalog.enemy_def(dragon)
		var footprint: Array = def["footprint"]
		var enemy := {"id": 92, "type": dragon, "pos": BossOrigin, "hp": def["max_hp"], "max_hp": def["max_hp"],
			"footprint": Vector2i(footprint[0], footprint[1]), "intent": def["intents"][0]}
		samples[dragon] = {}
		for view: String in Views:
			var state := Layout._state_with_enemy(enemy)
			state["player"]["pos"] = BossOrigin + Views[view]
			var presentation := {"board_framing_mode": "combat", "board_fit_rect": FitRect,
				"show_all_enemy_intents": true, "reduced_motion": true}
			board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, presentation)
			var unit: Dictionary = board.call("_units_by_key", board.call("_visible_units")).get(BossKey, {})
			var sample: Dictionary = _sample(board, unit, view)
			if sample.is_empty():
				push_error("Incomplete parity sample for %s %s" % [dragon, view])
				quit(1)
				return
			samples[dragon][view] = sample
		board.free()
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		push_error("Could not write parity receipt")
		quit(1)
		return
	file.store_string(JSON.stringify(samples, "\t", true, true))
	file.close()
	print("DRR22 PARITY RECEIPT actors=%d samples=%d" % [samples.size(), samples.size() * Views.size()])
	quit()

func _sample(board: Control, unit: Dictionary, view: String) -> Dictionary:
	if unit.is_empty():
		return {}
	var renderer: Node = board.call("unit_cutout_renderer", unit)
	var facing: String = view.get_slice("_", 0)
	var mirrored: bool = view.ends_with("_r")
	if not is_instance_valid(renderer) or renderer.get("facing") != facing or renderer.get("mirrored") != mirrored:
		return {}
	var center: Vector2 = board.call("_unit_center", unit)
	var body: Rect2 = board.call("_unit_draw_rect_for_center", unit, center)
	var draw: Rect2 = board.call("_unit_texture_draw_rect", unit, center)
	var source := Actor.floor_anchor(unit["type"], facing, mirrored)
	var anchor := body.position + source * body.size / Actor.SOURCE_SIZE
	var clearance: Rect2 = board.call("_enemy_hud_actor_clear_rect", unit, center)
	var hud: Rect2 = board.call("_unit_health_bar_rect", unit, center)
	var intent: Rect2 = board.call("enemy_intent_visual_global_rect", BossKey)
	var shadow := _shadow(board, unit, center, renderer)
	if not draw.has_area() or not clearance.has_area() or not intent.has_area() or shadow.is_empty():
		return {}
	return {"body": _rect(body), "draw": _rect(draw), "anchor": [anchor.x, anchor.y],
		"source_anchor": [source.x, source.y], "scale": body.size.x / Actor.SOURCE_SIZE,
		"board_width": board.call("_tile_width"), "board_origin": str(board.call("_board_origin")),
		"clearance": _rect(clearance), "hud": _rect(hud), "intent": _rect(intent), "shadow": shadow}

func _shadow(board: Control, unit: Dictionary, center: Vector2, renderer: Node) -> Dictionary:
	var kind: String = unit["type"]
	var rear: Node
	var texture: Texture2D
	var rect: Rect2
	var reflected: bool = false
	var geometry: Array
	var mesh: ArrayMesh
	if board.has_method("_unit_shadow_texture"):
		rear = board.call("_vaeloryx_rear_hud_renderer", unit)
		texture = board.call("_unit_shadow_texture", unit, rear)
		rect = board.call("_unit_shadow_texture_rect", unit, center, texture, rear)
		reflected = rear != null and bool(rear.get("mirrored"))
		geometry = board.call("_unit_shadow_draw_geometry", texture, rect, kind, reflected)
		mesh = board.call("_unit_shadow_draw_mesh", texture, rect, kind, geometry, true, reflected)
	else:
		# Release 4936e0cae submits a neutral texture shadow for every cutout.
		texture = board.call("_unit_hud_anchor_texture", unit)
		rect = board.call("_unit_draw_rect_for_texture", unit, center, texture)
		var body_scale: float = board.call("_tharokh_board_scale", unit)
		if body_scale != 1.0:
			rect.position = center + (rect.position - center) * body_scale
			rect.size *= body_scale
		geometry = board.call("_unit_shadow_draw_geometry", texture, rect, kind)
		mesh = board.call("_unit_shadow_draw_mesh", texture, rect, kind, geometry, true)
	if mesh == null or texture == null:
		return {}
	var extent: Rect2 = board.call("_unit_shadow_bounds_for_texture", texture)
	var origin: Vector2 = center if rear != null else board.call("_unit_shadow_foot_point", texture, rect, extent, kind)
	var contact: RefCounted = board.get("_unit_ground_contact")
	var contact_mesh: ArrayMesh
	if Actor.GROUND_CONTACT.has(kind):
		var contact_rect: Rect2 = board.call("_unit_draw_rect_for_texture", unit, center, texture) if kind == "tharokh" else board.call("_unit_draw_rect_for_center", unit, center)
		contact_mesh = contact.mesh_for(kind, renderer.get("facing"), contact_rect.size)
	return {"source": Cache.source_path(texture), "rect": _rect(rect), "origin": [origin.x, origin.y],
		"mesh": var_to_str(mesh.surface_get_arrays(0)).sha256_text(),
		"contact": var_to_str(contact_mesh.surface_get_arrays(0)).sha256_text() if contact_mesh != null else ""}

func _rect(value: Rect2) -> Array:
	return [value.position.x, value.position.y, value.size.x, value.size.y]
