extends "../drr16/fight.gd"
## Measure production geometry and capture the same four expanded HUD states on both projects.

const ActorPresentation = preload("res://scripts/actor_presentation.gd")
const Data = preload("res://scripts/game_data.gd")
const Placement = preload("res://scripts/intent_chip_placement.gd")
const ShadowCache = preload("res://scripts/unit_shadow_cache_resource.gd")
const VIEW_OFFSETS := {
	"front_l": Vector2i(0, 4), "front_r": Vector2i(3, 0),
	"rear_l": Vector2i(0, -2), "rear_r": Vector2i(-2, 0),
}
const PROOF_ENEMY_ID: int = 20
const MUTATION_PX: float = 1.0
const FRONT_REST := "res://assets/units/vaeloryx_cutout/front/rest.png"
const REAR_REST := "res://assets/units/vaeloryx_cutout/rear/rest.png"
const CAPTURES := "user://probes/drr17_live"

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dry = args.has("--dry-run")
	_take = "rest_back"
	var baseline: bool = args.has("--baseline")
	var fixture_dir: String = _arg(args, "--fixture")
	var result: String = _arg(args, "--take-result")
	if fixture_dir.is_empty() or result.is_empty() or _dry != (DisplayServer.get_name() == "headless"):
		_fail("supply a verified fixture and receipt path; use --dry-run only with headless Godot")
		return
	if _dry:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Progression.set_run_storage_path(fixture_dir.path_join("current_run.save"))
	Progression.set_storage_path(fixture_dir.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr17-live.save")
	Progression.set_storage_path("user://drr17-profile.json")
	if _base.get("dragon_inspection", {}).get("id") != "vaeloryx" or not await _mount(_fixture()):
		_fail("could not mount verified Vaeloryx fight")
		return
	var board: Control = _scene.get("board_view")
	var state: Dictionary = _scene.get("_combat_state").duplicate(true)
	var fight: Dictionary = await _fight(board, state, baseline)
	if fight.size() != VIEW_OFFSETS.size():
		_fail("incomplete live fight samples")
		return
	var receipt := {"fight": fight, "size": [SIZE.x, SIZE.y], "ui_scale": 1.0,
		"fixture": _base["inspection_fixture"]["state_contract"]["run_state_sha256"]}
	if _dry:
		receipt["placement"] = _roster(board, state, baseline)
		if receipt["placement"].is_empty():
			_fail("incomplete live roster samples")
			return
		receipt["profiles"] = _without_vaeloryx(ActorPresentation.PROFILES)
		receipt["contacts"] = _without_vaeloryx(ActorPresentation.GROUND_CONTACT)
		receipt["cache"] = _shadow_inventory(board)
	var file := FileAccess.open(result, FileAccess.WRITE)
	if file == null:
		_fail("could not write live proof receipt")
		return
	file.store_string(JSON.stringify(receipt, "\t", true, true))
	file.close()
	print("DRR17 LIVE %s %s fight_views=%d" % ["HEADLESS" if _dry else "NATIVE", "release" if baseline else "task", fight.size()])
	quit()

func _fight(board: Control, state: Dictionary, baseline: bool) -> Dictionary:
	var initial: Dictionary = state.duplicate(true)
	var samples: Dictionary = {}
	for view: String in VIEW_OFFSETS:
		var actor: Dictionary = _submit(board, initial, _boss(initial), view)
		if actor.is_empty() or not _facing_matches(board, actor, view):
			push_error("DRR17 fight could not select " + view)
			return {}
		var renderer: Node = board.call("unit_cutout_renderer", actor)
		var mirrored: bool = renderer.get("mirrored")
		var point: Vector2 = board.get_global_transform_with_canvas() * Vector2(board.call("_tile_center", actor["pos"]))
		var hover := InputEventMouseMotion.new()
		hover.position = point
		hover.global_position = point
		_surface.push_input(hover, true)
		await _frame()
		if not _facing_matches(board, actor, view):
			push_error("DRR17 fight did not hold " + view)
			return {}
		var intent: Rect2 = board.call("enemy_intent_visual_global_rect", actor["key"])
		var center: Vector2 = board.call("_unit_center", actor)
		var body: Rect2 = board.call("_unit_draw_rect_for_center", actor, center)
		var rear: bool = view.begins_with("rear")
		var path: String = REAR_REST if rear else FRONT_REST
		var texture: Texture2D = preload("res://scripts/asset_loader.gd").load_texture_source_first(path)
		if texture == null or not intent.has_area():
			push_error("DRR17 fight missing rest or expanded intent for %s (intent=%s)" % [view, actor.get("intent")])
			return {}
		var painted := Rect2(texture.get_image().get_used_rect())
		var scale: Vector2 = body.size / Vector2(texture.get_size())
		var opaque := Rect2(body.position + painted.position * scale, painted.size * scale)
		if mirrored:
			opaque.position.x = body.end.x - painted.end.x * scale.x
		var clearance: Rect2 = board.call("_enemy_hud_actor_clear_rect", actor, center)
		var shape: Dictionary = Placement.unit_rest_silhouette(board, actor)
		var coverage: Rect2 = shape.get("rect", Rect2())
		var to_screen: Transform2D = board.get_global_transform_with_canvas()
		var shadow: Dictionary = _shadow(board, actor, baseline)
		samples[view] = {
			"coverage": _rect_values(to_screen * coverage), "art": _rect_values(to_screen * opaque),
			"clearance": _rect_values(to_screen * clearance), "intent": _rect_values(intent),
			"expected_clearance": _rect_values(to_screen * opaque.grow(board.ENEMY_HUD_ACTOR_CLEARANCE)),
			"gap": (to_screen * opaque.position).y - intent.end.y,
			"placement": _placement(board, actor), "shadow": shadow,
		}
		if not _dry:
			var picture: Image = _surface.get_texture().get_image()
			if picture == null or picture.get_size() != SIZE or DirAccess.make_dir_recursive_absolute(CAPTURES) != OK:
				return {}
			if picture.save_png(CAPTURES.path_join(view + ".png")) != OK:
				return {}
	return samples

func _submit(board: Control, initial: Dictionary, enemy: Dictionary, view: String) -> Dictionary:
	var state: Dictionary = initial.duplicate(true)
	state["enemies"] = [enemy.duplicate(true)]
	state["player"]["pos"] = (enemy["pos"] as Vector2i) + VIEW_OFFSETS[view]
	_scene.set("_combat_state", state)
	_scene.call("_render_board_state", state, {})
	for unit: Dictionary in board.call("_visible_units"):
		if unit.get("role") == "enemy" and unit["id"] == enemy["id"]:
			return unit
	return {}

func _facing_matches(board: Control, unit: Dictionary, view: String) -> bool:
	var rear: bool = view.begins_with("rear")
	var expected := {"facing": "rear" if rear else "front", "mirrored": view.ends_with("_r")}
	if unit["type"] == "storm_capacitor":
		# The capacitor reflects motion, with rotationally symmetric rest paint.
		expected["mirrored"] = false
	var renderer: Node = board.call("unit_cutout_renderer", unit)
	if is_instance_valid(renderer):
		return renderer.get("facing") == expected["facing"] and renderer.get("mirrored") == expected["mirrored"]
	if preload("res://scripts/static_enemy_facing.gd").handles(unit["type"]):
		return board.presentation.get("static_enemy_facings", {}).get(unit["key"], {}) == expected
	return true # Legacy single-view art uses the same placement from every approach.

func _roster(board: Control, state: Dictionary, baseline: bool) -> Dictionary:
	var initial: Dictionary = state.duplicate(true)
	var combat := Combat.new()
	var all: Dictionary = {}
	var changed: Dictionary = {}
	for kind: String in Data.enemies():
		if kind == "vaeloryx":
			continue
		all[kind] = {}
		var enemy: Dictionary = combat._spawned_enemy_entry(initial, kind, PROOF_ENEMY_ID, BOSS_ORIGIN, false)
		for view: String in VIEW_OFFSETS:
			var unit: Dictionary = _submit(board, initial, enemy, view)
			if unit.is_empty() or not _facing_matches(board, unit, view):
				push_error("DRR17 roster missing correct %s %s" % [kind, view])
				return {}
			all[kind][view] = _placement(board, unit)
			if not baseline and kind == "lightning_wisp" and view == "rear_r":
				changed["others"] = _mutated_placement(board, unit)
	if not baseline:
		var unit: Dictionary = _submit(board, initial, _boss(initial), "front_l")
		changed["front"] = _mutated_placement(board, unit)
	return {"enemies": all, "mutated": changed}

func _placement(board: Control, unit: Dictionary) -> Dictionary:
	var to_screen: Transform2D = board.get_global_transform_with_canvas()
	var center: Vector2 = board.call("_unit_center", unit)
	var rect: Rect2 = board.call("_unit_draw_rect", unit)
	var draw: Rect2 = board.call("_unit_texture_draw_rect", unit, center)
	var source_anchor: Vector2 = (center - rect.position) * ActorPresentation.SOURCE_SIZE / rect.size
	var renderer: Node = board.call("unit_cutout_renderer", unit)
	if is_instance_valid(renderer) and ActorPresentation.has_profile(unit["type"]):
		source_anchor = ActorPresentation.floor_anchor(unit["type"], renderer.get("facing"), renderer.get("mirrored"))
	var anchor: Vector2 = to_screen * (rect.position + source_anchor * rect.size / ActorPresentation.SOURCE_SIZE)
	return {"rect": _rect_values(to_screen * rect), "draw": _rect_values(to_screen * draw),
		"source_anchor": [source_anchor.x, source_anchor.y], "anchor": [anchor.x, anchor.y],
		"texture": ShadowCache.source_path(board.call("_texture_for_unit", unit)) if not is_instance_valid(renderer) else "cutout"}

func _mutated_placement(board: Control, unit: Dictionary) -> Dictionary:
	var cache: Dictionary = board.get("_unit_draw_rect_cache")
	var item: Array = cache[unit["key"]]
	var original: Rect2 = item[10]
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var delta: Vector2 = transform.affine_inverse().basis_xform(Vector2.RIGHT * MUTATION_PX)
	item[10] = Rect2(original.position + delta, original.size)
	var changed: Dictionary = _placement(board, unit)
	item[10] = original
	return changed

func _shadow(board: Control, unit: Dictionary, baseline: bool) -> Dictionary:
	var center: Vector2 = board.call("_unit_center", unit)
	var rear: Node = null if baseline else board.call("_vaeloryx_rear_hud_renderer", unit)
	var texture: Texture2D = board.call("_unit_hud_anchor_texture", unit) if baseline else board.call("_unit_shadow_texture", unit, rear)
	var draw: Rect2 = board.call("_unit_draw_rect_for_texture", unit, center, texture) if baseline else board.call("_unit_shadow_texture_rect", unit, center, texture, rear)
	var source: String = ShadowCache.source_path(texture)
	var reflected: bool = rear != null and bool(rear.get("mirrored"))
	var geometry: Array = board.call("_unit_shadow_draw_geometry", texture, draw, unit["type"]) if baseline else board.call("_unit_shadow_draw_geometry", texture, draw, unit["type"], reflected)
	var mesh: ArrayMesh = board.call("_unit_shadow_draw_mesh", texture, draw, unit["type"], geometry, true) if baseline else board.call("_unit_shadow_draw_mesh", texture, draw, unit["type"], geometry, true, reflected)
	var prebuilt: Dictionary = board.get("_unit_shadow_precomputed_entries")
	var staged: Dictionary = prebuilt.get(source, {}).get("shadow_data", {})
	var data: Dictionary = board.call("_unit_shadow_data_for_texture", texture)
	var bounds: Rect2 = data.get("bounds", Rect2())
	var origin: Vector2 = center if rear != null else board.call("_unit_shadow_foot_point", texture, draw, bounds, unit["type"])
	var to_screen: Transform2D = board.get_global_transform_with_canvas()
	var screen_origin: Vector2 = to_screen * origin
	return {"source": source, "draw": _rect_values(to_screen * draw), "origin": [screen_origin.x, screen_origin.y],
		"mesh": var_to_str(mesh.surface_get_arrays(0)).sha256_text() if mesh != null else "",
		"rebuilt": not staged.is_empty() and is_same(data, staged),
		"fingerprint": (board.get("_unit_shadow_precomputed_source_sha256") as Dictionary).get(source, ""),
		"file_sha256": FileAccess.get_sha256(source)}

func _without_vaeloryx(rows: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for kind: String in rows:
		if kind != "vaeloryx":
			result[kind] = var_to_str(rows[kind])
	return result

func _shadow_inventory(board: Control) -> Dictionary:
	var entries: Dictionary = board.get("_unit_shadow_precomputed_entries")
	var hashes: Dictionary = board.get("_unit_shadow_precomputed_source_sha256")
	var result: Dictionary = {}
	for key: String in entries.keys() + hashes.keys():
		if key != REAR_REST:
			result[key] = [var_to_str(entries.get(key)), hashes.get(key)]
	return result
