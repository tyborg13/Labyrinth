extends "res://spec/peer_benchmark/director_tools/real_fight_clip_probe.gd"

## A settled, production Continue fixture, with a headless sweep and a native
## still mode sharing the same boundary regression state.
const Capture = preload("res://tools/fel60/badge_capture.gd")
const Groups = preload("res://scripts/mark_badge_groups.gd")
const Marked = preload("res://scripts/enemy_mechanics/marked_strike.gd")
const Lob = preload("res://scripts/enemy_mechanics/lob_view.gd")
const Icefall = preload("res://scripts/enemy_mechanics/icefall_view.gd")
const Burrow = preload("res://scripts/enemy_mechanics/burrow.gd")
const BurrowView = preload("res://scripts/enemy_mechanics/burrow_view.gd")
const Boss = preload("res://scripts/boss_area_marks.gd")
const BossFixture = preload("res://tests/suites/boss_area_rules_suite.gd")
const SurfaceCards = preload("res://scripts/surface_card_rules.gd")
const Layers = preload("res://scripts/board_layer_slices.gd")

const MARK_KINDS := ["lob", "icefall", "burrow", "area", "meteorfall"]
const FIRE_FIXTURE_HERO := Vector2i(3, 6)
const REGRESSION_HERO := Vector2i(3, 7)
const REGRESSION_ARM := Vector2i(3, 8)
const MORTAR_INDEX: int = 1
const PROOF_REDUCED_MOTION: bool = true
const SWEEP_MIN_SOURCE_DISTANCE: int = 2
const TIMING_SAMPLES: int = 11
const TIMING_REPEATS: int = 40

func _sample_frames() -> void:
	var state: Dictionary = _capture_scene.get("_combat_state").duplicate(true)
	_check(root.content_scale_size == FRAME_SIZE and is_equal_approx(root.content_scale_factor, 1.0), "1920x1080 at 100% UI scale")
	var mortar: Dictionary = state["enemies"][MORTAR_INDEX]
	_check(state["player"]["pos"] == FIRE_FIXTURE_HERO and mortar["type"] == "slag_mortar", "Fire fixture actors")
	var aim: Dictionary = _authored_intent("slag_mortar", "lob_slag")
	_manifest["initial_mortar_intent"] = mortar.get("intent", {}).get("id", "")
	# Force only the revealed action for the direct regression. The resolver
	# writes the held mark through the same in-bounds pattern as live combat.
	state["player"]["pos"] = REGRESSION_HERO
	mortar["intent"] = aim
	Marked.resolve(_combat_engine, state, MORTAR_INDEX, aim["actions"][0])
	mortar["intent"] = _authored_intent("slag_mortar", "slag_lands")
	_check((mortar.get("lob_tiles", []) as Array).has(REGRESSION_ARM), "The real Lob Slag pattern marks the boundary arm")
	_capture_scene.set("_combat_state", state)
	_capture_scene.call("_render_board_state", state, {"reduced_motion": PROOF_REDUCED_MOTION})
	await process_frame

	var painter := Capture.new()
	painter.size = _capture_board.size
	_capture_board.add_child(painter)
	painter.show_behind_parent = true
	painter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capture_board._copy_resolved_board_layout_to(painter)
	painter.exit_tiles = _capture_board.exit_tiles
	painter.combat_state = state
	painter.presentation = _capture_board.presentation
	var rendered: Array[Vector2i] = _capture_board._rendered_tiles_in_draw_order()
	var regression_numbers: Dictionary = _lob_numbers(painter)
	var regression_marks: Dictionary = Lob.floor_marks(painter)
	painter.source_index = MORTAR_INDEX
	var badges: Array[Dictionary] = await _paint(painter, "lob")
	painter.source_index = 0
	var badge: Dictionary = {}
	for entry: Dictionary in badges:
		if entry["anchor"] == _tile_json(REGRESSION_ARM): badge = entry
	var outlined: bool = rendered.has(REGRESSION_ARM) and not Layers.threat_paint(_capture_board, REGRESSION_ARM, {"lob_marks": regression_marks}).is_empty()
	var live_hover_regions: int = _live_hover_regions(REGRESSION_ARM, Lob.mark_tooltip(state, mortar))
	_check(regression_numbers.has(REGRESSION_ARM) and not outlined, "Boundary arm remains a rules mark outside the danger-outline pass")
	_manifest["regression"] = {
		"tile": _tile_json(REGRESSION_ARM), "cell": CapturePaths.tile_id(state["grid"], REGRESSION_ARM),
		"outline": int(outlined), "badge": int(not badge.is_empty()), "chip": badge, "badges": badges,
		"live_hover_regions": live_hover_regions,
	}
	var expect_badge: bool = OS.get_environment("FEL60_EXPECT_RELEASE") == "1"
	_check((not badge.is_empty()) == expect_badge, "Boundary chip and its hover regions are present only on release")
	_check(live_hover_regions == (2 if expect_badge else 0), "The live board drops both boundary hover regions")
	_check(badges.size() == (5 if expect_badge else 4), "Four on-board Lob chips remain")
	print("FEL60 REGRESSION mark=lob tile=%d,%d cell=%s outline=%d badge=%d" % [
		REGRESSION_ARM.x, REGRESSION_ARM.y, _manifest["regression"]["cell"], int(outlined), int(not badge.is_empty())])
	if _validate_only:
		await _sweep(painter, state, rendered)
	else:
		painter.hide()
		await _capture_still()
	painter.queue_free()

func _live_hover_regions(tile: Vector2i, copy: String) -> int:
	var effects: Control = _capture_board._effects_render_layer
	var canvases: Array[Control]
	canvases.append(effects)
	canvases.append_array(effects._layer_slices.canvases)
	var count: int = 0
	for canvas: Control in canvases:
		if not canvas.is_visible_in_tree(): continue
		for region: Dictionary in canvas._tile_tooltip_regions.values():
			if region["tile"] == tile and region["tooltip"] == copy: count += 1
	return count

func _capture_still() -> void:
	await RenderingServer.frame_post_draw
	var frame: Image = root.get_texture().get_image()
	_check(frame != null and frame.get_size() == FRAME_SIZE, "Regression still is exactly 1920x1080")
	_frame_size = root.size
	_save_frame(frame)

func _paint(painter: Control, kind: String) -> Array[Dictionary]:
	painter.mark_kind = kind
	painter.queue_redraw()
	return await painter.sampled

func _sweep(painter: Control, base: Dictionary, rendered: Array[Vector2i]) -> void:
	var floor: Array[Vector2i] = _capture_board.controller_navigable_tiles()
	var states: Array[Dictionary]
	var board_visibility: Dictionary = {
		"active_door_tiles": _capture_board.presentation.get("active_door_tiles", {}),
		"locked_door_tiles": _capture_board.presentation.get("locked_door_tiles", {}),
		"umbra_visible_tiles": _capture_board.presentation.get("umbra_visible_tiles"),
	}
	var rendered_ids: Dictionary = {}
	for tile: Vector2i in rendered: rendered_ids[CapturePaths.tile_id(base["grid"], tile)] = true
	_manifest["rendered_tile_ids"] = rendered_ids.keys()
	_manifest["hero_floor_cells"] = floor.size()
	_manifest["sweep"] = {}
	for kind: String in MARK_KINDS:
		var rows: Array[Dictionary]
		for hero: Vector2i in floor:
			var state: Dictionary = _sweep_state(base, floor, hero, kind)
			painter.combat_state = state
			painter.presentation = board_visibility
			var numbers: Dictionary = _numbers(painter, kind)
			var badges: Array[Dictionary] = await _paint(painter, kind)
			for badge: Dictionary in badges:
				var anchor := Vector2i(badge["anchor"][0], badge["anchor"][1])
				badge["cell"] = CapturePaths.tile_id(state["grid"], anchor)
				badge["outline_cell"] = rendered.has(anchor) and painter._board_tile_is_visible_to_player(anchor) and numbers.has(anchor)
			rows.append({"hero": _tile_json(hero), "badges": badges})
			if not numbers.is_empty(): states.append({"state": state, "numbers": numbers})
		_check(rows.any(func(row: Dictionary) -> bool: return not row["badges"].is_empty()), "Sweep paints " + kind)
		_manifest["sweep"][kind] = rows
	_benchmark(painter, states)
	_special_cells(painter, base)

func _sweep_state(base: Dictionary, floor: Array[Vector2i], hero: Vector2i, kind: String) -> Dictionary:
	var state: Dictionary = base.duplicate(true)
	state["player"]["pos"] = hero
	var enemy: Dictionary = state["enemies"][MORTAR_INDEX]
	var types: Dictionary = {"lob": "slag_mortar", "icefall": "hoarfrost_seer", "burrow": "burrow_grub", "area": "zekarion"}
	enemy["type"] = types.get(kind, "slag_mortar")
	# Pick the closest floor at a legal Lob range. Icefall cannot reach every
	# hero cell from one fixed source, so it uses the same fixture source rule.
	var best_distance: float = INF
	for tile: Vector2i in floor:
		var distance: int = CapturePaths.manhattan(tile, hero)
		if distance >= SWEEP_MIN_SOURCE_DISTANCE and distance < best_distance:
			enemy["pos"] = tile
			best_distance = distance
	state["enemies"] = [enemy] if kind != "meteorfall" else []
	for field: String in ["lob_tiles", "lob_center", "lob_centers", "icefall_tiles", "burrowed", "erupt_tile"]:
		enemy.erase(field)
	match kind:
		"lob", "icefall":
			var lob: bool = kind == "lob"
			var intent: Dictionary = _authored_intent(enemy["type"], "lob_slag" if lob else "icefall")
			enemy["intent"] = intent
			Marked.resolve(_combat_engine, state, 0, intent["actions"][0])
			enemy["intent"] = _authored_intent(enemy["type"], "slag_lands" if lob else "icefall_land")
		"burrow":
			var intent: Dictionary = _authored_intent(enemy["type"], "burrow")
			Burrow.resolve(_combat_engine, state, 0, intent["actions"][0])
			enemy["intent"] = _authored_intent(enemy["type"], "erupt")
		"area":
			BossFixture.declare(_combat_engine, state, "skybreak")
		"meteorfall":
			var action: Dictionary = GameData.cards()["meteorfall"]["actions"][0]
			SurfaceCards.place_meteor_marks(_combat_engine, state, action, hero)
	return state

func _authored_intent(type: String, id: String) -> Dictionary:
	return _combat_engine._intent_by_id(GameData.enemy_def(type)["intents"], id).duplicate(true)

func _lob_numbers(painter: Control) -> Dictionary:
	var result: Dictionary = {}
	var marks: Dictionary = Lob.floor_marks(painter)
	for tile: Vector2i in marks: result[tile] = marks[tile]["damage"]
	return result

func _numbers(painter: Control, kind: String) -> Dictionary:
	var state: Dictionary = painter.combat_state
	if kind == "lob": return _lob_numbers(painter)
	var result: Dictionary = {}
	match kind:
		"icefall":
			var enemy: Dictionary = state["enemies"][0]
			var amount: int = Icefall.landing_damage(state, enemy)
			for tile: Vector2i in enemy.get("icefall_tiles", []): result[tile] = amount
		"burrow":
			for mark: Dictionary in BurrowView.marks(state): result[mark["tile"]] = mark["damage"]
		"area":
			for tile: Vector2i in Boss.tiles(state, state["enemies"][0]): result[tile] = null
		"meteorfall":
			for mark: Dictionary in state.get("meteor_marks", []):
				for tile: Vector2i in mark["tiles"]: result[tile] = mark["damage"]
	return result

func _benchmark(painter: Control, states: Array[Dictionary]) -> void:
	var release_path: String = OS.get_environment("FEL60_RELEASE_GROUPS_SOURCE")
	var release: GDScript
	if not release_path.is_empty():
		release = GDScript.new()
		release.source_code = FileAccess.get_file_as_string(release_path)
		if release.reload() != OK:
			_check(false, "Load the exact release grouping source for paired timing")
			return
	var samples: Array[float]
	var release_samples: Array[float]
	for sample: int in range(TIMING_SAMPLES + 1):
		var base_usec: float = 0.0
		if release != null and sample % 2 == 0: base_usec = _time_groups(release, painter, states)
		var branch_usec: float = _time_groups(Groups, painter, states)
		if release != null and sample % 2 != 0: base_usec = _time_groups(release, painter, states)
		if sample == 0: continue
		samples.append(branch_usec)
		if release != null: release_samples.append(base_usec)
	_manifest["groups_usec_per_call"] = samples
	if release != null: _manifest["paired_release_groups_usec_per_call"] = release_samples

func _time_groups(script: GDScript, painter: Control, states: Array[Dictionary]) -> float:
	var elapsed: int = 0
	for entry: Dictionary in states:
		painter.combat_state = entry["state"]
		var numbers: Dictionary = entry["numbers"]
		var started: int = Time.get_ticks_usec()
		for repetition: int in range(TIMING_REPEATS): script.groups(painter, numbers)
		elapsed += Time.get_ticks_usec() - started
	return float(elapsed) / (states.size() * TIMING_REPEATS)

func _special_cells(painter: Control, base: Dictionary) -> void:
	painter.combat_state = base.duplicate(true)
	var grid: Array = painter.combat_state["grid"]
	var tile := REGRESSION_HERO
	var observed: Dictionary = {}
	for cell: String in ["stone", "wall", "pillar", "door", "void", "empty", ""]:
		grid[tile.y][tile.x] = cell
		observed[cell] = Groups.anchors(painter, {tile: 5}).has(tile)
	_manifest["interior_cell_eligibility"] = observed
	grid[tile.y][tile.x] = "empty"
	var left: Vector2i = tile + Vector2i.LEFT
	var right: Vector2i = tile + Vector2i.RIGHT
	grid[left.y][left.x] = "stone"
	grid[right.y][right.x] = "stone"
	var connected: Array[Dictionary] = Groups.groups(painter, {left: 3, tile: 3, right: 3})
	_check(connected.size() == 1 and connected[0]["tiles"].size() == 3, "An off-floor tile still connects its neighbors")
	painter.presentation = {"umbra_visible_tiles": []}
	_check(Groups.groups(painter, {left: 3, tile: 3, right: 3}).is_empty(), "A completely unseen group has no badge")
