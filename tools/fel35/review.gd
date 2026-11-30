extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Threats = preload("res://scripts/threat_tiles.gd")
const FRAME := Vector2i(1920, 1080)
const FPS := 60
const SIZE := 9
const HP := 20
const SETTLE := 16
const RECOVERY_LIMIT := 120
const HIT_PHASE := 0.05
const DOOR_PHASE := 0.65
const DEATH_PHASE := 0.22
const HERO_TILE := Vector2i(3, 3)
const BOSS_TILE := Vector2i(4, 4)
const STONE_TILE := Vector2i(6, 6)
const BACK := "enemy_1"
const FRONT := "enemy_2"

var board: Control
var manager: Node
var layer: Node
var state: Dictionary
var showing: Dictionary
var dry: bool
var baseline: bool

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	_setup()
	if not await _preview(): return
	if not await _hit_rest(): return
	if not baseline:
		if not await _procedural(): return
		if not await _dark_origin(): return
		if not await _foreground(): return
		if not await _hover(): return
	quit()

func _setup() -> void:
	dry = DisplayServer.get_name() == "headless"
	baseline = OS.get_environment("FEL35_REVIEW_BASELINE") == "1"
	Engine.max_fps = FPS
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size = FRAME
	root.size = FRAME
	board = Board.new()
	root.add_child(board)
	board.size = FRAME
	manager = board.get_node("OcclusionSilhouettes")
	layer = board.get_node("UnitAttackShowThrough")

func _fixture(enemies: Array, prop: String = "") -> void:
	var grid: Array = []
	var warnings: Array[Vector2i]
	for y: int in SIZE:
		var row: Array = []
		for x: int in SIZE:
			var tile := Vector2i(x, y)
			var wall: bool = x == 0 or y == 0 or x == SIZE - 1 or y == SIZE - 1
			row.append("wall" if wall else "floor")
			if not wall: warnings.append(tile)
		grid.append(row)
	var terrain: Array = []
	if prop == "door": grid[STONE_TILE.y][STONE_TILE.x] = "door"
	if prop == "dragon_spire": terrain.append({"id": "worldspine", "kind": prop, "pos": STONE_TILE, "hp": HP, "max_hp": HP})
	state = {"grid": grid, "room_coord": Vector2i.ZERO, "turn": 1,
		"player": {"pos": HERO_TILE, "hp": HP, "max_hp": HP}, "enemies": enemies, "terrain": terrain}
	showing = {"isolated_enemy_actor_keys": [], "threats_at_rest": {"hero_tile": HERO_TILE,
		"threats": [{"key": BACK, "tiles": warnings}]}}
	if prop == "door": showing["door_opening"] = {"tile": STONE_TILE, "progress": DOOR_PHASE}
	layer.clear()
	_submit()

func _enemy(id: int, type: String, tile: Vector2i) -> Dictionary:
	return {"id": id, "type": type, "pos": tile, "hp": HP, "max_hp": HP}

func _submit(extra: Dictionary = {}) -> void:
	var none: Array[Vector2i]
	board.set_combat_state(state, none, none, Vector2i(-1, -1), "", "", {}, {}, showing.merged(extra, true))

func _preview() -> bool:
	_fixture([_enemy(1, "warden", Vector2i(7, 6))])
	await _frames(SETTLE)
	var before: Dictionary = _ink_tiles("player")
	if not _require(not before.is_empty(), "preview fixture has no hero-covered warning"): return false
	_submit({"effect": {"actor_key": "player", "preview": true}, "focus_actor_keys": ["player"]})
	await _frames(SETTLE)
	var current: Dictionary = _ink_tiles("player")
	var hidden: int = 0
	for tile: Vector2i in before:
		if not current.has(tile): hidden += 1
	if baseline:
		print("FEL35 F33_PREVIEW_BASELINE hidden=%d" % hidden)
		return _require(hidden > 0, "baseline preview did not suppress a committed warning")
	var old: int = int(OS.get_environment("FEL35_PREVIEW_BEFORE"))
	print("FEL35 F33_PREVIEW hidden_before=%d after=%d" % [old, hidden])
	return _require(hidden == 0, "preview hides a committed warning") and _save("review-preview")

func _hit_rest() -> bool:
	_fixture([_enemy(1, "frostglass_lancer", BOSS_TILE)])
	await _frames(SETTLE)
	var initial: Dictionary = _ink_tiles(BACK)
	if not _require(not initial.is_empty(), "Lancer fixture has no covered warning"): return false
	var tile: Vector2i = initial.keys()[0]
	var renderer: Node = board.unit_cutout_renderer(_actor(BACK))
	if not _require(is_instance_valid(renderer), "Lancer rig is missing"): return false
	_submit({"frostglass_lancer_motion": {BACK: {"clip": "hit", "phase": HIT_PHASE}}})
	await _frames(2)
	_submit()
	await _frames(2)
	if not _require(renderer.clip == "hit" and _strength(tile, BACK) <= 0.0, "hit fixture did not suppress the Lancer"): return false
	var submission: Dictionary = board.presentation
	var rebuilds: int = manager.coverage_builds
	if baseline:
		for frame: int in RECOVERY_LIMIT:
			if renderer.clip == "idle": break
			await _frames(1)
		if not _require(_strength(tile, BACK) <= 0.0, "baseline restored before a board submission"): return false
		manager.invalidate()
		await _frames(1)
	var waited: int = 0
	var changed_geometry: int = 0
	var changed_strengths: int = 0
	var last: Array = _texture_ids(tile)
	while waited < RECOVERY_LIMIT and _strength(tile, BACK) < 1.0:
		await _frames(1)
		waited += 1
		var current: Array = _texture_ids(tile)
		if last[0] != current[0] and last[0] != 0: changed_geometry += 1
		if last[1] != current[1] and last[1] != 0: changed_strengths += 1
		last = current
	if baseline:
		print("FEL35 F33_FADE_BASELINE uploads=%d" % changed_geometry)
		return _require(changed_geometry > 0 and _strength(tile, BACK) == 1.0, "baseline fade uploads did not reproduce")
	# The return boundary binds the one new rest geometry. Its fade retains
	# both textures, even when independently recovering actors overlap.
	var uploads: int = maxi(0, changed_geometry - 1) + maxi(0, changed_strengths - 1)
	var restored: bool = _strength(tile, BACK) == 1.0 and renderer.clip == "idle" and is_same(board.presentation, submission) and manager.coverage_builds == rebuilds
	print("FEL35 F33_HIT_REST lancer outline_restored=%s frames=%d" % [str(restored), waited])
	print("FEL35 F33_FADE texture_uploads_per_fade=%d -> %d" % [int(OS.get_environment("FEL35_FADE_BEFORE")), uploads])
	return _require(restored and uploads == 0, "expected autonomous hit recovery and retained fade textures") and _save("review-hit-rest")

func _procedural() -> bool:
	var wrong: int = 0
	for prop: String in ["dragon_spire", "door"]:
		_fixture([_enemy(1, "zekarion", BOSS_TILE)], prop)
		await _frames(SETTLE)
		var wanted: Dictionary = {}
		for mask: Dictionary in manager._unit_attack_prop_masks:
			if mask["tile"] == STONE_TILE: wanted = mask["coverage_source"]
		if not _require(not wanted.is_empty(), "resolved %s mask is missing" % prop): return false
		var checked: int = 0
		for entry: Dictionary in layer.tiles.values():
			for row: Dictionary in entry["rows"]:
				var actual: Dictionary = row["source"]
				if actual["tile"] != STONE_TILE or actual["kind"] not in ["terrain", "prop"]: continue
				var bounds: Rect2 = wanted["rect"]
				var size: Vector2i = wanted["mask"]["size"]
				for y: int in size.y:
					for x: int in size.x:
						var uv: Vector2 = (Vector2(x, y) + Vector2.ONE * 0.5) / Vector2(size)
						var point: Vector2 = bounds.position + uv * bounds.size
						wrong += int(Alpha.opaque_at(actual, point) != Alpha.opaque_at(wanted, point))
						checked += 1
		if not _require(checked > 0, "no dotted warning intersects the resolved %s mask" % prop): return false
		if not _save("review-" + prop): return false
	print("FEL35 F33_PROCEDURAL wrong_px=%d" % wrong)
	return _require(wrong == 0, "foreground ink disagrees with prop mask")

func _dark_origin() -> bool:
	_fixture([_enemy(1, "zekarion", BOSS_TILE)])
	var visible: Array[Vector2i]
	for y: int in SIZE:
		for x: int in SIZE:
			var tile := Vector2i(x, y)
			if tile != BOSS_TILE: visible.append(tile)
	var extra: Dictionary = {"umbra_visible_tiles": visible, "visible_enemy_ids": [1]}
	_submit(extra)
	await _frames(SETTLE)
	var drawn: bool = not board._board_tile_is_visible_to_player(BOSS_TILE) and not _ink_tiles(BACK).is_empty()
	print("FEL35 F33_DARK_ORIGIN covered_outline_drawn=%s" % str(drawn))
	if not _require(drawn, "dark origin dropped a visible dragon") or not _save("review-dark-origin"): return false
	_submit(extra.merged({"umbra_action_actor_clips": {BACK: {"hidden_tile": BOSS_TILE, "visible_tile": BOSS_TILE + Vector2i.RIGHT}}}))
	await _frames(SETTLE)
	return _require(_ink_tiles(BACK).is_empty(), "Umbra clipped dragon contributes ink")

func _foreground() -> bool:
	var front_tile := BOSS_TILE + Vector2i(2, 2)
	_fixture([_enemy(1, "zekarion", BOSS_TILE), _enemy(2, "warden", front_tile)])
	await _frames(SETTLE)
	var front: Dictionary = _actor(FRONT)
	var at: Vector2 = board.world_position_for_unit_origin(front, BOSS_TILE + Vector2i.ONE)
	_submit({"unit_world_positions": {FRONT: at}, "unit_draw_tiles": {FRONT: front_tile},
		"warden_motion": {FRONT: {"clip": "walk", "phase": 0.5, "direction": Vector2i.RIGHT}}})
	await _frames(2)
	var moving: Vector2i = _front_mask_pixels(false)
	if not _require(moving.x > 0, "walk mask did not register in front of dragon ink") or not _save("review-moving"): return false
	var dying: Dictionary = front.merged({"death_progress": DEATH_PHASE, "pos": front_tile}, true)
	state = state.duplicate(true)
	state["enemies"].pop_back()
	_submit({"unit_world_positions": {FRONT: at}, "unit_draw_tiles": {FRONT: front_tile}, "death_animation_units": [dying]})
	await _frames(2)
	var dissolving: Vector2i = _front_mask_pixels(true)
	var wrong: int = moving.y + dissolving.y
	print("FEL35 F33_FOREGROUND_MOVING dots_on_front_body_px=%d" % wrong)
	return _require(dissolving.x > 0 and wrong == 0, "walk or dissolve failed to mask rear dots") and _save("review-dissolve")

func _front_mask_pixels(dissolve: bool) -> Vector2i:
	var atlas: SubViewport = layer._live_atlas
	if not is_instance_valid(atlas) or not atlas.regions.has(FRONT): return Vector2i.ZERO
	var sprite: Sprite2D = atlas._sprites[FRONT]
	var effect: Control = board._enemy_shadow_dissolve_effects_by_key.get(FRONT)
	if dissolve and (not is_instance_valid(effect) or sprite.material != effect.material): return Vector2i.ZERO
	var raster: Image = atlas.get_texture().get_image() if not dry else null
	var front_source: Dictionary
	for source: Dictionary in manager.current_sources():
		if source.get("key") == FRONT: front_source = source
	if front_source.is_empty() or (not dry and (raster == null or raster.is_empty())): return Vector2i.ZERO
	var counts := Vector2i.ZERO
	for entry: Dictionary in layer.tiles.values():
		if entry["strengths"].get(BACK, 0.0) < 1.0: continue
		var rows: Array = entry["rows"]
		var behind: int = rows.find_custom(func(row: Dictionary) -> bool: return row["source"].get("key") == BACK)
		var front: int = rows.find_custom(func(row: Dictionary) -> bool: return row["source"].get("key") == FRONT)
		if front < 0 or behind <= front or not rows[front]["moving"] or not rows[front].has("region"): continue
		var rect: Rect2 = rows[front]["source"]["rect"]
		var submitted: PackedFloat32Array = entry["geometry_texels"]
		var row_index: int = 0
		for index: int in front:
			if not rows[index].get("skip", false): row_index += 1
		var offset: int = 12 * row_index
		var row_rect := Rect2(submitted[offset], submitted[offset + 1], submitted[offset + 2], submitted[offset + 3])
		var region: Rect2i = rows[front]["region"]
		var row_region := Rect2i(int(submitted[offset + 4]), int(submitted[offset + 5]), int(submitted[offset + 6]), int(submitted[offset + 7]))
		var use_live: bool = submitted[offset + 8] == 1.0 and row_region == region
		var grid: Vector4 = entry["grid"]
		for operation: Array in Threats.outline_operations(entry["paint"]):
			var line: PackedVector2Array = operation[0]
			for edge: int in range(line.size() - 1):
				var steps: int = ceili(line[edge].distance_to(line[edge + 1]))
				for step: int in steps:
					var point: Vector2 = line[edge].lerp(line[edge + 1], (step + 0.5) / steps)
					var cell := ((point - Vector2(grid.x, grid.y)) / Vector2(grid.z, grid.w)).floor()
					if posmod(int(cell.x + cell.y), 2) != 0 or not rect.has_point(point): continue
					if not Alpha.opaque_at(rows[behind]["source"], point): continue
					var uv: Vector2 = (point - rect.position) / rect.size
					var texel := region.position + Vector2i(uv * Vector2(region.size))
					var occupied: bool = raster.get_pixelv(texel).a > 0.0 if raster != null else Alpha.opaque_at(front_source, point)
					if not occupied: continue
					counts.x += 1
					counts.y += int(not use_live or not row_rect.has_point(point))
	return counts

func _hover() -> bool:
	_fixture([_enemy(1, "warden", Vector2i(6, 5)), _enemy(2, "crawler", Vector2i(6, 3))])
	await _frames(SETTLE)
	var tile := Vector2i(-1, -1)
	for candidate: Vector2i in _ink_tiles("player"):
		var canvas: Control = _floor_outline(candidate)
		if is_instance_valid(canvas):
			tile = candidate
			break
	if not _require(tile.x >= 0, "floor and body outline were not both present"): return false
	_submit({"isolated_enemy_actor_keys": [FRONT]})
	var floor_alpha: float = 1.0
	var dots_alpha: float = 1.0
	var equal: bool = true
	for frame: int in SETTLE:
		await _frames(1)
		var floor: Control = _floor_outline(tile)
		if not is_instance_valid(floor): return _require(false, "lost floor outline during hover")
		floor_alpha = floor.modulate.a
		dots_alpha = layer.tiles[tile]["canvas"].modulate.a
		equal = equal and is_equal_approx(floor_alpha, dots_alpha)
	equal = equal and floor_alpha < 1.0
	print("FEL35 F33_HOVER_DIM alpha_floor=%.3f alpha_dots=%.3f equal=%s" % [floor_alpha, dots_alpha, str(equal)])
	return _require(equal, "floor and dots must share one owner transition") and _save("review-hover")

func _floor_outline(tile: Vector2i) -> Control:
	var paint: Dictionary = layer.tiles.get(tile, {}).get("paint", {})
	var outlines: Array = Threats.outline_operations(paint)
	for canvas: Control in board._overlay_render_layer._layer_slices.canvases:
		if BACK not in canvas.get_meta("threat_actor_keys", []): continue
		for op: Array in canvas._render_slice_ops:
			if op[0] == "draw_polyline" and op[1] in outlines: return canvas
	return null

func _actor(key: String) -> Dictionary:
	for actor: Dictionary in board._visible_units():
		if actor["key"] == key: return actor
	return {}

func _ink_tiles(key: String) -> Dictionary:
	var found: Dictionary = {}
	for tile: Vector2i in layer.tiles:
		if _strength(tile, key) > 0.0 and layer.tiles[tile]["canvas"].visible: found[tile] = true
	return found

func _strength(tile: Vector2i, key: String) -> float:
	return layer.tiles.get(tile, {}).get("strengths", {}).get(key, 0.0)

func _texture_ids(tile: Vector2i) -> Array:
	var entry: Dictionary = layer.tiles.get(tile, {})
	if entry.is_empty(): return [0, 0]
	var ink: ShaderMaterial = entry["canvas"].material
	var geometry: Texture2D = ink.get_shader_parameter("body_rows")
	var strength: Texture2D
	if not baseline: strength = ink.get_shader_parameter("body_strengths")
	return [geometry.get_instance_id() if geometry != null else 0, strength.get_instance_id() if strength != null else 0]

func _frames(count: int) -> void:
	for frame: int in count:
		if dry: await process_frame
		else: await RenderingServer.frame_post_draw

func _save(name: String) -> bool:
	if dry: return true
	var filename: String = OS.get_environment("FEL35_REVIEW_OUT").path_join(name + ".png")
	var image: Image = root.get_texture().get_image()
	if not _require(image != null and image.get_size() == FRAME and image.save_png(filename) == OK, "could not save " + filename): return false
	print(filename)
	return true

func _require(ok: bool, message: String) -> bool:
	if not ok:
		push_error("FEL35 REVIEW " + message)
		quit(1)
	return ok
