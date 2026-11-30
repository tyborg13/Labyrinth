extends "capture.gd"
## Compare the live projections of matching saved dragon encounters.

const Actor = preload("res://scripts/actor_presentation.gd")
const Shadow = preload("res://scripts/unit_shadow_cache_resource.gd")
const Caption = preload("res://scripts/action_caption_placement.gd")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var fixture: String = _arg(args, "--fixture")
	var result: String = _arg(args, "--take-result")
	_dragon = _arg(args, "--dragon")
	_dry = DisplayServer.get_name() == "headless"
	_take = "idle"
	if not _dry or fixture.is_empty() or result.is_empty():
		_fail("expected headless runner, verified fixture and receipt path")
		return
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Progression.set_run_storage_path(fixture.path_join("current_run.save"))
	Progression.set_storage_path(fixture.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr24-merge-parity.save")
	Progression.set_storage_path("user://drr24-merge-parity-profile.json")
	if _base.get("dragon_inspection", {}).get("id") != _dragon or not await _mount(_base.duplicate(true)):
		_fail("could not mount verified " + _dragon + " fixture")
		return
	var board: Control = _scene.get("board_view")
	var initial: Dictionary = _base["combat_state"]
	var views: Dictionary = {}
	for view: String in VIEWS:
		var state: Dictionary = _take_state(initial, VIEWS[view])
		_install(state)
		await _frame()
		var unit: Dictionary = _unit(board)
		var pose: Dictionary = _snapshot()
		if unit.is_empty() or pose.get("facing") != view.get_slice("_", 0) or pose.get("mirrored") != view.ends_with("_r"):
			_fail("%s did not present %s: %s" % [_dragon, view, pose])
			return
		var geometry: Dictionary = _measure(board, unit, pose)
		var caption: Dictionary = _measure_caption(board, state, unit)
		if caption.is_empty() or not (geometry["overlay"] as Rect2).has_area():
			_fail("missing boss bar or caption geometry for %s %s (intent=%s)" % [_dragon, view, unit.get("intent", {})])
			return
		geometry["caption"] = caption
		views[view] = geometry
	var file := FileAccess.open(result, FileAccess.WRITE)
	if file == null:
		_fail("could not write parity receipt")
		return
	file.store_string(JSON.stringify({"fixture": _base["inspection_fixture"]["state_contract"]["run_state_sha256"],
		"dragon": _dragon, "views": views}, "\t", true, true))
	file.close()
	quit()

func _unit(board: Control) -> Dictionary:
	# A wind ghost can share Vaeloryx's type and precede the live enemy in draw order.
	for unit: Dictionary in board.call("_visible_units"):
		if unit["type"] == _dragon and str(unit["key"]).begins_with("enemy_"):
			return unit
	return {}

func _measure(board: Control, unit: Dictionary, pose: Dictionary) -> Dictionary:
	var to_screen: Transform2D = board.get_global_transform_with_canvas()
	var center: Vector2 = board.call("_unit_center", unit)
	var rect: Rect2 = board.call("_unit_draw_rect_for_center", unit, center)
	var draw: Rect2 = board.call("_unit_texture_draw_rect", unit, center)
	var anchor: Vector2 = Actor.floor_anchor(_dragon, pose["facing"], pose["mirrored"])
	var overlay: Control = _scene.get("_boss_health_overlay")
	return {
		"scale": (to_screen * rect).size / Actor.SOURCE_SIZE,
		"art_scale": board.call("_unit_art_scale", unit), "rect": to_screen * rect, "draw": to_screen * draw,
		"source_anchor": anchor, "screen_anchor": to_screen * (rect.position + anchor * rect.size / Actor.SOURCE_SIZE),
		"origin": to_screen * Vector2(board.call("_board_origin")), "tile_width": board.call("_tile_width"),
		"clearance": to_screen * Rect2(board.call("_enemy_hud_actor_clear_rect", unit, center)),
		"intent": board.call("enemy_intent_visual_global_rect", unit["key"]),
		"overlay": overlay.get_global_rect() if overlay.is_visible_in_tree() else Rect2(),
		"shadow": _measure_shadow(board, unit, center, rect, pose),
	}

func _measure_shadow(board: Control, unit: Dictionary, center: Vector2, body: Rect2, pose: Dictionary) -> Dictionary:
	var rear: Node = board.call("_production_rear_renderer", unit) if board.has_method("_production_rear_renderer") else null
	var texture: Texture2D = board.call("_unit_hud_anchor_texture", unit)
	var neutral: Rect2 = board.call("_unit_draw_rect_for_texture", unit, center, texture)
	var rect: Rect2 = neutral
	var tharokh_scale: float = board.call("_tharokh_board_scale", unit)
	if board.has_method("_unit_shadow_texture"):
		texture = board.call("_unit_shadow_texture", unit, rear)
		rect = board.call("_unit_shadow_texture_rect", unit, center, texture, rear)
	else:
		rect.position = center + (rect.position - center) * tharokh_scale
		rect.size *= tharokh_scale
	var mirror: bool = rear != null and bool(rear.get("mirrored"))
	var geometry: Array = board.call("_unit_shadow_draw_geometry", texture, rect, _dragon, mirror) if board.has_method("_unit_shadow_texture") else board.call("_unit_shadow_draw_geometry", texture, rect, _dragon)
	var bounds: Rect2 = board.call("_unit_shadow_bounds_for_texture", texture)
	var origin: Vector2 = center if rear != null else board.call("_unit_shadow_foot_point", texture, rect, bounds, _dragon)
	origin.y += float(board.call("_tile_height")) * board.UNIT_SHADOW_FOOT_OFFSET_Y_RATIO
	var contact: RefCounted = board.get("_unit_ground_contact")
	var contact_mesh: ArrayMesh = contact.mesh_for(_dragon, pose["facing"], neutral.size if _dragon == "tharokh" else body.size)
	var contact_transform: Transform2D = contact.root_transform(center, pose["mirrored"]).scaled_local(Vector2.ONE * tharokh_scale)
	return {"texture": Shadow.source_path(texture), "rect": rect, "origin": origin,
		"silhouette": var_to_str(geometry).sha256_text(),
		"contact": var_to_str(contact_mesh.surface_get_arrays(0)).sha256_text() if contact_mesh != null else "",
		"contact_transform": contact_transform, "alpha": board.call("_unit_shadow_alpha_scale", unit)}

func _measure_caption(board: Control, state: Dictionary, unit: Dictionary) -> Dictionary:
	var boss: Dictionary = _boss(state)
	var intent: Dictionary = boss.get("intent", {})
	if intent.get("name", "") == "":
		return {}
	var index: int = (state["enemies"] as Array).find(boss)
	var combat: RefCounted = _scene.get("_combat_engine")
	var actions: Dictionary = combat.call("resolve_enemy_turn_with_steps", state.duplicate(true), index)
	var steps: Array = actions.get("steps", [])
	var context: Array[Dictionary] = Caption.enemy_actions(steps)
	var banner: Control = _scene.get("action_banner")
	var scrim: Control = banner.get_node("ActionCaptionScrim")
	var captions: Dictionary = {}
	for step_index: int in steps.size():
		var step: Dictionary = steps[step_index].duplicate(false)
		if step.get("actor_key") != unit["key"] or step.get("kind") != "intent":
			continue
		step["caption_action"] = context[step_index]
		_scene.get("_hero_facing").enemy_step = step
		_scene.call("_set_action_banner", "%s: %s" % [unit.get("name", _dragon), intent["name"]])
		if banner.is_visible_in_tree():
			captions[str(step_index)] = {"text": banner.text, "label": banner.get_global_rect(),
				"scrim": scrim.get_global_transform_with_canvas() * Rect2(scrim.call("caption_scrim_rect")),
				"occlusion": board.call("action_caption_rects", context[step_index].get("tiles", []))}
	_scene.call("_set_action_banner", "")
	_scene.get("_hero_facing").enemy_step = {}
	return captions
