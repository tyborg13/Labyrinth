extends SceneTree

# fel-87: Steam Deck framing mockup. Probe-only calls on existing APIs; no game changes.
# Renders the real run scene on the Deck's logical canvas (1280x800 physical, UI scale 1.15,
# canvas_items/expand from 1920x1080), in controller mode, and captures per fight:
#   today         - the production controller opening (default focus and camera)
#   proposal      - board focus (hand tucked) + camera framed into the open HUD rectangle at up to 1.25x
#   proposal_hand - the same camera with the hand raised (the trade-off)

const Fixtures = preload("res://tools/fel83/fixtures.gd")
const Metrics = preload("res://tools/fel83/board_metrics.gd")
const Hud = preload("res://tools/fel83/hud_metrics.gd")
const IntentBadges = preload("res://scripts/intent_badges.gd")
const InitialGraph = preload("res://scripts/initial_run_graph.gd")
const RunScene = preload("res://scenes/run_scene.tscn")
const ParallelRuntime = preload("res://scripts/parallel_runtime.gd")
const Progression = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const CelLook = preload("res://scripts/cel_look.gd")

const PHYSICAL := Vector2i(1280, 800)
const NATIVE := Vector2(1920.0, 1080.0)
const DECK_UI_SCALE := 1.15
const ZOOM_MULTIPLIER := 1.25
const FIT_MARGIN := 12.0 # logical px kept clear inside the open rectangle
const SCENES := ["early", "crowded", "dragon"]
const OBSTACLE_SKIP := ["card_tooltip", "action_banner", "tutorial_prompt", "log", "action_choices"]
const OUTPUT := "user://fel87"
const SETTLE_SECONDS := 0.8
const STEP_SECONDS := 0.35

var _headless: bool
var _output: String
var _failed := false
var _rows: Array[Dictionary]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	ParallelRuntime.apply_from_environment()
	_headless = DisplayServer.get_name() == "headless"
	_output = OS.get_environment("FEL87_OUTPUT")
	if _output.is_empty(): _output = OUTPUT
	Settings.set_storage_path("user://fel87_settings.json")
	var settings := Settings.default_settings()
	settings["ui_scale"] = DECK_UI_SCALE
	settings["edge_smoothing"] = Settings.STEAM_DECK_EDGE_SMOOTHING_DEFAULT
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	Settings.save_settings(settings)
	Settings.apply_settings(settings, root, false)
	_check(CelLook.mode == "all" and not CelLook._files.is_empty(), "LABYRINTH_CEL_LOOK must be all")
	_check(is_equal_approx(root.content_scale_factor, DECK_UI_SCALE), "root carries the Deck UI scale")
	var fights := Fixtures.make()
	for fixture: String in SCENES:
		var state: Dictionary = fights.get(fixture, {})
		if not _check(state.get("mode") == "combat", "fixture %s mounts a fight" % fixture):
			quit(1)
			return
		var combat: Dictionary = state["combat_state"]
		print("FEL87 FIXTURE %s seed=%s room=%s enemies=%d hand=%s" % [
			fixture, state["seed"], state["current_room"], combat["enemies"].size(), combat["deck"]["hand"]])
	for fixture: String in SCENES:
		await _sample(fixture, fights[fixture])
		if _failed:
			quit(1)
			return
	var directory := ProjectSettings.globalize_path(_output)
	DirAccess.make_dir_recursive_absolute(directory)
	var file := FileAccess.open(directory.path_join("measurements.json"), FileAccess.WRITE)
	if not _check(file != null, "write measurements.json"):
		quit(1)
		return
	file.store_string(JSON.stringify({"version": 1, "headless": _headless, "physical": [PHYSICAL.x, PHYSICAL.y],
		"logical": _point(Vector2(_logical_size())), "ui_scale": DECK_UI_SCALE, "frames": _rows}, "\t") + "\n")
	file.close()
	print(directory)
	print("FEL87 %s PASS frames=%d" % ["DRY RUN" if _headless else "CAPTURE", _rows.size()])
	quit()

func _logical_size() -> Vector2i:
	var fit: float = minf(PHYSICAL.x / NATIVE.x, PHYSICAL.y / NATIVE.y) * DECK_UI_SCALE
	return Vector2i(Vector2(PHYSICAL) / fit)

func _sample(fixture: String, state: Dictionary) -> void:
	Progression.set_storage_path("user://fel87_%s_profile.json" % fixture)
	Progression.set_run_storage_path("user://fel87_%s_run.save" % fixture)
	root.get_node("InputRouter").call("set_forced_state_for_test", "controller", "steam_deck")
	var logical := _logical_size()
	var viewport := SubViewport.new()
	viewport.size = PHYSICAL
	viewport.size_2d_override = logical
	viewport.size_2d_override_stretch = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	Settings.inherit_edge_smoothing(viewport, root)
	var scene: Control = RunScene.instantiate()
	root.set_meta(InitialGraph.SEED_OVERRIDE, state["seed"])
	viewport.add_child(scene)
	root.remove_meta(InitialGraph.SEED_OVERRIDE)
	await process_frame
	scene.call("_load_run_state", state.duplicate(true))
	scene.call("_close_dialogue")
	await _settle(SETTLE_SECONDS)
	var board: Control = scene.get("board_view")
	var combat: Dictionary = state["combat_state"]
	var presentation: Dictionary = board.get("presentation")
	_check(bool(presentation.get("controller_combat_navigation", false)), fixture + " controller combat layout")
	_check(viewport.size == PHYSICAL and scene.get_viewport_rect().size == Vector2(logical), fixture + " Deck canvas %s on %s" % [logical, PHYSICAL])
	_check(not scene.get("_animation_lock") and not scene.get("_dialogue_active"), fixture + " opening settled")
	var screen := Rect2(Vector2.ZERO, Vector2(logical))
	var default_zoom: float = board.call("_default_navigation_zoom_for_viewport")

	# 1. Today: the production controller opening.
	await _record(fixture, "today", scene, viewport, combat, screen, {"default_zoom": default_zoom})
	if _failed: return

	# 2. Proposal: the turn starts on the board (hand tucked), camera framed into the open rectangle.
	scene.call("_controller_enter_board", false)
	await _settle(STEP_SECONDS)
	_check(not bool(scene.get("_controller_hand_focused")), fixture + " board focus tucks the hand")
	var clear := _open_rect(scene, screen)
	var framing := await _frame(board, combat, clear, default_zoom)
	framing["open_rect"] = _rect(clear)
	framing["default_zoom"] = default_zoom
	await _record(fixture, "proposal", scene, viewport, combat, screen, framing)
	if _failed: return

	# 3. Proposal with the hand raised: same camera, the trade-off.
	scene.call("_controller_set_hand_focused", true)
	await _settle(STEP_SECONDS)
	_check(bool(scene.get("_controller_hand_focused")), fixture + " hand raised")
	var nav: Dictionary = board.call("navigation_snapshot")
	_check(is_equal_approx(nav["zoom"], framing["zoom"]), fixture + " raising the hand keeps the camera")
	await _record(fixture, "proposal_hand", scene, viewport, combat, screen, framing)
	viewport.queue_free()
	await process_frame

func _frame(board: Control, combat: Dictionary, clear: Rect2, default_zoom: float) -> Dictionary:
	var inner := clear.grow(-FIT_MARGIN)
	var target: float = default_zoom * ZOOM_MULTIPLIER
	var content := _content_rect(board, combat)
	var to_board: Transform2D = board.get_global_transform_with_canvas().affine_inverse()
	board.call("set_navigation_zoom", target, to_board * content.get_center())
	await _settle(0.1)
	content = _content_rect(board, combat)
	for attempt: int in range(3):
		var ratio: float = minf(inner.size.x / content.size.x, inner.size.y / content.size.y)
		if ratio >= 1.0:
			break
		var current: float = board.call("navigation_snapshot")["zoom"]
		var reduced: float = maxf(default_zoom, current * ratio)
		if is_equal_approx(reduced, current):
			break
		board.call("set_navigation_zoom", reduced, to_board * content.get_center())
		await _settle(0.1)
		content = _content_rect(board, combat)
	var nav: Dictionary = board.call("navigation_snapshot")
	var delta: Vector2 = inner.get_center() - content.get_center()
	to_board = board.get_global_transform_with_canvas().affine_inverse()
	board.call("set_navigation_pan", (nav["pan"] as Vector2) + to_board.basis_xform(delta), false)
	await _settle(0.1)
	var after := _content_rect(board, combat)
	nav = board.call("navigation_snapshot")
	return {
		"requested_zoom": target, "zoom": nav["zoom"], "multiplier": float(nav["zoom"]) / default_zoom,
		"pan": _point(nav["pan"]), "content_rect": _rect(after), "content_fits": inner.encloses(after),
		"content_center_error": _point(inner.get_center() - after.get_center()),
	}

func _content_rect(board: Control, combat: Dictionary) -> Rect2:
	# Fighters, their intent badges and every threatened tile, in canvas (logical) pixels.
	var to_screen: Transform2D = board.get_global_transform_with_canvas()
	var keys: Array[String] = ["player"]
	for enemy: Dictionary in combat["enemies"]:
		if int(enemy["hp"]) > 0: keys.append("enemy_%d" % enemy["id"])
	var bounds := Rect2()
	for unit: Dictionary in board.call("_visible_units"):
		if not keys.has(str(unit["key"])): continue
		var center: Vector2 = board.call("_unit_center", unit)
		var sprite: Rect2 = board.call("_unit_texture_draw_rect", unit, center)
		bounds = _merge(bounds, to_screen * sprite)
	var presentation: Dictionary = board.get("presentation")
	for badge: Dictionary in IntentBadges.layouts(board, presentation.get("threats_at_rest", {}).get("badges", [])):
		if float(badge.get("alpha", 1.0)) > 0.0:
			bounds = _merge(bounds, to_screen * (badge["rect"] as Rect2))
	var coverage: Dictionary = board.get("_floor_threat_coverage")
	var tiles: Array = (coverage.get("owners", coverage.get("alphas", {})) as Dictionary).keys()
	tiles.append(combat["player"]["pos"])
	for tile: Vector2i in tiles:
		var polygon: PackedVector2Array = board.call("_tile_polygon", tile)
		for vertex: Vector2 in polygon:
			bounds = _merge(bounds, Rect2(to_screen * vertex, Vector2.ZERO))
	return bounds

func _open_rect(scene: Control, screen: Rect2) -> Rect2:
	# Largest empty axis-aligned rectangle between the resting HUD panels.
	var obstacles: Array[Rect2]
	var groups: Dictionary = Hud.groups(scene, screen)
	for name: String in groups:
		if OBSTACLE_SKIP.has(name): continue
		for part: Rect2 in (groups[name]["parts"] as Dictionary).values():
			var clipped := part.intersection(screen)
			if clipped.has_area(): obstacles.append(clipped)
	var xs: Array[float] = [screen.position.x, screen.end.x]
	var ys: Array[float] = [screen.position.y, screen.end.y]
	for rect: Rect2 in obstacles:
		xs.append_array([rect.position.x, rect.end.x])
		ys.append_array([rect.position.y, rect.end.y])
	xs.sort()
	ys.sort()
	var best := Rect2()
	for left: float in xs:
		for right: float in xs:
			if right - left < 64.0: continue
			for top: float in ys:
				for bottom: float in ys:
					if bottom - top < 64.0: continue
					var candidate := Rect2(left, top, right - left, bottom - top)
					if candidate.get_area() <= best.get_area(): continue
					var free := true
					for rect: Rect2 in obstacles:
						if candidate.intersects(rect, false):
							free = false
							break
					if free: best = candidate
	return best

func _record(fixture: String, variant: String, scene: Control, viewport: SubViewport, combat: Dictionary, screen: Rect2, extra: Dictionary) -> void:
	if not _headless:
		await RenderingServer.frame_post_draw
	var id := "%s_%s" % [fixture, variant]
	var row: Dictionary = {"id": id, "png": id + ".png", "scene": fixture, "variant": variant,
		"hand_focused": scene.get("_controller_hand_focused"), "nav": _nav(scene.get("board_view"))}
	row.merge(extra)
	row.merge(Metrics.sample(scene, combat, Vector2i(screen.size), _headless))
	_rows.append(row)
	print("FEL87 STATE %s zoom=%.4f hand_focused=%s fits=%s" % [id, row["nav"]["zoom"], row["hand_focused"], extra.get("content_fits", "-")])
	if not _headless:
		var image := viewport.get_texture().get_image()
		if _check(image != null and image.get_size() == PHYSICAL, "exact PNG size " + id):
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_output))
			_check(image.save_png(_output.path_join(id + ".png")) == OK, "save " + id)

func _nav(board: Control) -> Dictionary:
	var nav: Dictionary = board.call("navigation_snapshot")
	return {"zoom": nav["zoom"], "pan": _point(nav["pan"])}

func _merge(bounds: Rect2, rect: Rect2) -> Rect2:
	if bounds.size == Vector2.ZERO and bounds.position == Vector2.ZERO: return rect
	return bounds.merge(rect)

func _rect(value: Rect2) -> Array:
	return [value.position.x, value.position.y, value.size.x, value.size.y]

func _point(value: Vector2) -> Array:
	return [value.x, value.y]

func _settle(seconds: float) -> void:
	await create_timer(seconds).timeout
	await process_frame
	await process_frame

func _check(condition: bool, message: String) -> bool:
	if not condition:
		_failed = true
		push_error("FEL87 " + message)
	return condition
