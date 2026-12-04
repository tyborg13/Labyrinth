extends Node2D

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Threats = preload("res://scripts/threat_tiles.gd")
const Isolation = preload("res://scripts/board_threat_isolation.gd")
const Ink = preload("res://scripts/board_occlusion_unit_attacks.gdshader")
const UNIFORM_ROWS := 16
const MOTION_POSITIONS := ["unit_world_positions", "unit_footprint_world_positions", "unit_texture_origins",
	"unit_throw_ground_positions"]

class AttackOutline extends Control:
	var paint: Dictionary
	var isolated: Array = []

	func _draw() -> void:
		Threats.draw_tile_outline(self, paint, isolated, Isolation.DIM_ALPHA)

var tiles: Dictionary = {}
var pack_atlas: Callable
var atlas_layout: Callable
var _manager: Node2D
var _live_atlas: SubViewport
var _live_tiles: Dictionary = {}
var _active_clips: Dictionary = {}
var _pose_tiles: Dictionary = {}
var _fading_tiles: Dictionary = {}
var _strength_clock: float = 0.0
var fade_seconds: float
var _rest_units: Dictionary = {}
var _motion: Dictionary = {}
var _submitted_state: Dictionary
var _submitted_presentation: Dictionary
var _submitted_layout: Dictionary
var _submitted_poses: Array
var _submitted_hero: Texture2D
var _coverage: Dictionary = {}
var _atlas_images: Dictionary = {}
var _atlas: Dictionary = {}
var _grid: Vector4

func _ready() -> void:
	# Cutout renderers advance hit recovery before the overlay samples it.
	process_priority = 1
	set_process(false)

func submission_changed(board: Control, structural: bool, changes: Dictionary) -> bool:
	if changes.has("isolated_enemy_actor_keys"):
		for entry: Dictionary in tiles.values(): _apply_owner_alpha(board, entry)
	if not structural and not MOTION_POSITIONS.any(func(field: String) -> bool: return changes.has(field)):
		return false
	var next: Dictionary = {}
	for field: String in MOTION_POSITIONS:
		for key: String in board.presentation.get(field, {}): next[key] = true
	if next == _motion: return false
	_motion = next
	return true

func invalidate_pose(tile: Vector2i) -> void:
	if not _live_tiles.has(tile): return
	_pose_tiles[tile] = true
	set_process(true)

func sync(manager: Node2D, sources: Array[Dictionary], masks: Array[Dictionary], grid: Vector4, poses: Array,
		force: bool = false) -> void:
	_manager = manager
	force = force or _position_changed(manager.board)
	_pose_tiles.clear()
	var board: Control = manager.board
	var layout: Dictionary = board._board_layout_cache_tile_polygons
	var hero: Texture2D = board._unit_textures.get("player")
	# Ground animation and the legacy prop checker can invalidate coverage
	# without changing unit rest geometry or the committed danger paint.
	if (not force and grid == _grid and hero == _submitted_hero and _submitted_poses == poses
			and is_same(_submitted_state, board.combat_state)
			and is_same(_submitted_presentation, board.presentation) and is_same(_submitted_layout, layout)):
		return
	_submitted_state = board.combat_state
	_submitted_presentation = board.presentation
	_submitted_layout = layout
	_submitted_poses = poses
	_submitted_hero = hero
	_grid = grid
	var rest_units: Dictionary = {}
	var units: Array[Dictionary]
	var attacks: Array[Dictionary]
	_active_clips.clear()
	_live_tiles.clear()
	for index: int in sources.size():
		var source: Dictionary = sources[index]
		if source.get("attack_active", false): attacks.append(source)
		if source["kind"] not in ["unit", "attack_body"]: continue
		var key: String = source["key"]
		var renderer: Variant = source.get("renderer")
		var action: bool = _in_action(renderer)
		var moving: bool = action or _motion.has(key) or not source["eligible"]
		var rest: Dictionary
		if source["eligible"] and not source["mask"].is_empty():
			rest = _rest_units.get(key, {}) if moving else source
		if not rest.is_empty():
			rest_units[key] = rest
		var draw: Dictionary
		var order: Vector3i = manager.body_order(key)
		if moving:
			draw = Sources.attack_body_drawing(board, source)
			if action: _active_clips[key] = renderer
			var tile: Vector2i = source["tile"]
			if not _live_tiles.has(tile): _live_tiles[tile] = []
			_live_tiles[tile].append({"source": source, "draw": draw, "order": order})
		units.append({"source": source, "rest": rest, "rest_geometry": Alpha._geometry(rest) if not rest.is_empty() else [],
			"index": index, "moving": moving, "draw": draw,
			"order": order})
	_rest_units = rest_units
	if tiles.is_empty() and (attacks.is_empty() or units.is_empty()):
		_active_clips.clear()
		_live_tiles.clear()
		_sync_live_atlas({})
		return
	# Only retained overlays with a possible settled painter can sample a live
	# body. A moving body can suppress dots, but it never paints any itself.
	var retained: Dictionary = {}
	var relevant_clips: Dictionary = {}
	var needed: Dictionary = {}
	for source: Dictionary in attacks:
		var tile: Vector2i = source["tile"]
		var prior: Dictionary = tiles.get(tile, {})
		var coverage: Dictionary = _covered_by(source, units)
		var on: bool = manager.switched_on(coverage["amount"], prior.get("on", false), false)
		if on or not prior.is_empty():
			retained[tile] = {"source": source, "covered": coverage["keys"], "on": on}
	for tile: Vector2i in tiles:
		if retained.has(tile) or not board._board_tile_is_visible_to_player(tile): continue
		var source: Dictionary = tiles[tile]["source"]
		retained[tile] = {"source": source, "covered": _covered_by(source, units)["keys"], "on": false}
	# A clip can finish without a new submission (for example hit recovery).
	# Keep that transition watch even if every possible painter is moving.
	var attack_regions: Array[Rect2]
	for source: Dictionary in attacks: attack_regions.append(source["rect"])
	for plan: Dictionary in retained.values(): attack_regions.append(plan["source"]["rect"])
	for unit: Dictionary in units:
		var actor: Dictionary = unit["source"]
		var rest: Dictionary = unit["rest"]
		var key: String = actor["key"]
		if not _active_clips.has(key): continue
		var rect: Rect2 = rest.get("rect", actor["rect"])
		if attack_regions.any(func(region: Rect2) -> bool: return region.intersects(rect)):
			relevant_clips[key] = _active_clips[key]
	for plan: Dictionary in retained.values():
		var rect: Rect2 = plan["source"]["rect"]
		var covered: Dictionary = plan["covered"]
		if not units.any(func(unit: Dictionary) -> bool: return not unit["moving"] and covered.has(unit["source"]["key"])): continue
		for unit: Dictionary in units:
			var draw: Dictionary = unit["draw"]
			if draw.is_empty() or not rect.intersects(draw["rect"]): continue
			var actor: Dictionary = unit["source"]
			var key: String = actor["key"]
			needed[key] = draw
			if _active_clips.has(key): relevant_clips[key] = _active_clips[key]
	_active_clips = relevant_clips
	_sync_live_atlas(needed)
	var props: Dictionary = manager.unit_attack_props(sources, masks)
	if not _active_clips.is_empty(): set_process(true)
	var updated: Dictionary = {}
	var lob: Dictionary
	var lob_ready: bool = false
	for source: Dictionary in attacks:
		var tile: Vector2i = source["tile"]
		var prior: Dictionary = tiles.get(tile, {})
		if not retained.has(tile): continue
		var plan: Dictionary = retained[tile]
		var on: bool = plan["on"]
		if not lob_ready:
			lob = manager.board.LobView.floor_marks(manager.board)
			lob_ready = true
		var paint: Dictionary = Sources.attack_paint(manager.board, source, {}, lob)
		if paint.is_empty(): continue
		_sync_tile(tile, prior, source, paint, on, units, props, plan["covered"])
		var owners: Array[String] = Isolation.tile_keys(board, tile, true)
		var entry: Dictionary = tiles[tile]
		if entry.get("owners", []) != owners:
			entry["owners"] = owners
			_apply_owner_alpha(board, entry)
		updated[tile] = true
	# A removed intent keeps its last outline during the existing content fade.
	for tile: Vector2i in tiles.keys():
		if updated.has(tile): continue
		var entry: Dictionary = tiles[tile]
		if not manager.board._board_tile_is_visible_to_player(tile):
			_retire(tile)
			continue
		var source: Dictionary = entry["source"]
		var coverage: Dictionary = _covered_by(source, units)
		_sync_tile(tile, entry, source, entry["paint"], false, units, props, coverage["keys"])

func _covered_by(source: Dictionary, units: Array[Dictionary]) -> Dictionary:
	var tile: Vector2i = source["tile"]
	var cached: Dictionary = _coverage.get(tile, {})
	var keys: Dictionary = {}
	var blockers: Array[Dictionary]
	var rect: Rect2 = source["rect"]
	# A moving actor can change the settled set without touching this tile.
	# Keep its previous exact union if the overlapping blockers still match.
	var signature: Array = [source["mask"].get("key"), Alpha._geometry(source)]
	for unit: Dictionary in units:
		var rest: Dictionary = unit["rest"]
		if rest.is_empty(): continue
		# Large actors paint at the front of their footprint. That depth tile
		# is the one with the visible outline at the actor's feet.
		if rest["tile"] == tile or not rect.intersects(rest["rect"]): continue
		keys[rest["key"]] = true
		blockers.append(rest)
		signature.append([rest["key"], unit["rest_geometry"]])
	if cached.get("signature") == signature: return cached
	var amount: float = Alpha.coverage(source, blockers) if not blockers.is_empty() else 0.0
	var result := {"keys": keys, "amount": amount, "signature": signature}
	_coverage[tile] = result
	return result

func _sync_tile(tile: Vector2i, entry: Dictionary, source: Dictionary, paint: Dictionary,
		on: bool, units: Array[Dictionary], props: Dictionary, covering: Dictionary) -> void:
	if entry.is_empty():
		var canvas := AttackOutline.new()
		canvas.name = "Attack_%d_%d" % [tile.x, tile.y]
		canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material := ShaderMaterial.new()
		material.shader = Ink
		canvas.material = material
		canvas.hide()
		add_child(canvas)
		entry = {"canvas": canvas, "alpha": 0.0, "strengths": {}, "returning": {}}
		tiles[tile] = entry
	entry.merge({"source": source, "paint": paint, "on": on}, true)
	var rows: Array[Dictionary]
	var rect: Rect2 = source["rect"]
	var first: int = 2147483647
	for unit: Dictionary in units:
		var rest: Dictionary = unit["rest"]
		var draw: Dictionary = unit["draw"]
		var moving: bool = unit["moving"]
		var actor: Dictionary = unit["source"]
		var paints: bool = covering.has(actor["key"])
		if paints: first = mini(first, unit["index"])
		if moving:
			if draw.is_empty() or not rect.intersects(draw["rect"]):
				if paints: rows.append({"source": rest, "index": unit["index"], "paint": true, "moving": true, "skip": true, "order": unit["order"]})
				continue
			var live_source: Dictionary = actor.merged({"rect": draw["rect"]}, true)
			var region: Rect2i = _live_atlas.regions.get(actor["key"], Rect2i()) if is_instance_valid(_live_atlas) else Rect2i()
			rows.append({"source": live_source, "index": unit["index"], "paint": paints, "moving": true,
				"region": region, "skip": not region.has_area(), "on_top": draw.get("on_top", false), "order": unit["order"]})
		elif not rest.is_empty() and rect.intersects(rest["rect"]):
			rows.append({"source": rest, "index": unit["index"], "paint": paints, "moving": false, "order": unit["order"]})
	# Resolved prop masks clip dots in the same painter order as the board.
	for index: int in props:
		var front: Dictionary = props[index]
		if index > first and not front["mask"].is_empty() and rect.intersects(front["rect"]):
			rows.append({"source": front, "index": index, "paint": false, "moving": false})
	_sort_rows(rows, not props.is_empty())
	var signature: Array = []
	for row: Dictionary in rows:
		var item: Dictionary = row["source"]
		signature.append([item.get("key", ""), Alpha._geometry(item), row["paint"], row["moving"],
			row.get("region"), row.get("skip", false)])
	if signature != entry.get("signature", []):
		entry["signature"] = signature
		_update_rows(entry, rows)
	var canvas: AttackOutline = entry["canvas"]
	if canvas.paint != paint:
		canvas.paint = paint
		canvas.queue_redraw()
	if entry.get("grid") != _grid:
		entry["grid"] = _grid
		canvas.material.set_shader_parameter("grid", _grid)
	if entry["alpha"] != float(on) or not entry["returning"].is_empty():
		_fading_tiles[tile] = true
		set_process(true)
	else:
		_fading_tiles.erase(tile)

static func _sort_rows(rows: Array[Dictionary], has_props: bool) -> void:
	if not has_props:
		rows.sort_custom(_draws_in_front)
		return
	# Props still use board-source order. Keep their slots, and order the
	# actors within their remaining slots by the retained body canvases.
	rows.sort_custom(_source_draws_in_front)
	var actors: Array[Dictionary]
	for row: Dictionary in rows:
		if row.has("order"): actors.append(row)
	actors.sort_custom(_draws_in_front)
	var actor: int
	for index: int in rows.size():
		if not rows[index].has("order"): continue
		rows[index] = actors[actor]
		actor += 1

static func _draws_in_front(a: Dictionary, b: Dictionary) -> bool:
	var a_order: Vector3i = a["order"]
	var b_order: Vector3i = b["order"]
	if a_order.x != b_order.x: return a_order.x > b_order.x
	if a_order.y != b_order.y: return a_order.y > b_order.y
	if a_order.z != b_order.z: return a_order.z > b_order.z
	return _source_draws_in_front(a, b)

static func _source_draws_in_front(a: Dictionary, b: Dictionary) -> bool:
	var a_order: Vector3i = a.get("order", Vector3i.ZERO)
	var b_order: Vector3i = b.get("order", Vector3i.ZERO)
	var a_depth: int = a_order.x if a.get("moving", false) and not a.get("skip", false) else 0
	var b_depth: int = b_order.x if b.get("moving", false) and not b.get("skip", false) else 0
	if a_depth != b_depth: return a_depth > b_depth
	if a["source"]["tile"] == b["source"]["tile"] and a.get("on_top", false) != b.get("on_top", false):
		return a.get("on_top", false)
	return a["index"] > b["index"]

static func _in_action(renderer: Variant) -> bool:
	if not is_instance_valid(renderer): return false
	var clip: String = Alpha.ActorInputs.clip(renderer)
	return clip not in ["idle", "rest"]

func _apply_owner_alpha(board: Control, entry: Dictionary) -> void:
	var canvas: AttackOutline = entry["canvas"]
	var owners: Array = entry.get("owners", [])
	var selected: Array = board.presentation.get("isolated_enemy_actor_keys", [])
	var splittable: bool = owners.size() > 1 and Isolation.alpha_for(owners, selected) == 1.0
	var per_source: Array = selected if splittable else []
	if per_source != canvas.isolated:
		canvas.isolated = per_source
		canvas.queue_redraw()
	board._overlay_render_layer._layer_slices._apply_alpha(canvas, owners, selected)

func _sync_live_atlas(draws: Dictionary) -> void:
	if not draws.is_empty() and not is_instance_valid(_live_atlas):
		_live_atlas = Sources.BodyAtlas.new()
		_live_atlas.name = "AttackBodyMasks"
		_live_atlas.has_consumers = _has_visible_outline
		add_child(_live_atlas)
	if is_instance_valid(_live_atlas): _live_atlas.sync(draws, atlas_layout)

func _has_visible_outline() -> bool:
	return is_visible_in_tree() and tiles.values().any(func(entry: Dictionary) -> bool:
		var canvas: AttackOutline = entry["canvas"]
		return canvas.visible and canvas.modulate.a > 0.0 and (entry["rows"] as Array).any(func(row: Dictionary) -> bool:
			return row["moving"] and not row.get("skip", false)))

func _update_rows(entry: Dictionary, rows: Array[Dictionary]) -> void:
	entry["rows"] = rows
	var expanded: bool = false
	var strengths: Dictionary = {}
	var returning: Dictionary = {}
	var previous: Dictionary = entry["strengths"]
	for row: Dictionary in rows:
		var item: Dictionary = row["source"]
		if not row["moving"]:
			var mask: Dictionary = item["mask"]
			var mask_key: Variant = mask.get("raster_geometry", mask["key"])
			if not _atlas_images.has(mask_key):
				_atlas_images[mask_key] = Alpha.occupancy_image(mask)
				expanded = true
		if not row["paint"]: continue
		var key: String = item["key"]
		var prior: float = previous.get(key, 1.0)
		strengths[key] = -1.0 if row["moving"] else maxf(0.0, prior)
		if not row["moving"] and prior < 1.0: returning[key] = _strength_clock - strengths[key]
	entry["strengths"] = strengths
	entry["returning"] = returning
	if expanded:
		_atlas = pack_atlas.call(_atlas_images)
		for other: Dictionary in tiles.values():
			if other.has("rows"): _bind_geometry(other)
	else:
		_bind_geometry(entry)
	_bind_strengths(entry)

func _bind_geometry(entry: Dictionary) -> void:
	var ink: ShaderMaterial = entry["canvas"].material
	var texels := PackedFloat32Array()
	for row: Dictionary in entry["rows"]:
		if row.get("skip", false): continue
		var item: Dictionary = row["source"]
		var rect: Rect2 = item["rect"]
		var live: bool = row["moving"]
		var mask: Dictionary = item.get("mask", {})
		var region: Rect2i = row["region"] if live else _atlas["regions"][mask.get("raster_geometry", mask["key"])]
		texels.append_array(PackedFloat32Array([rect.position.x, rect.position.y, rect.size.x, rect.size.y,
			region.position.x, region.position.y, region.size.x, region.size.y,
			float(live), float(item.get("mask_flip", false)), 0.0, 0.0]))
	if not _atlas.is_empty(): ink.set_shader_parameter("bodies", _atlas["texture"])
	if is_instance_valid(_live_atlas): ink.set_shader_parameter("live_bodies", _live_atlas.get_texture())
	var count: int = int(texels.size() / 12.0)
	ink.set_shader_parameter("body_count", count)
	if count == 0 or entry.get("geometry_texels") == texels: return
	entry["geometry_texels"] = texels
	if count <= UNIFORM_ROWS:
		var values := PackedVector4Array()
		for index: int in range(0, texels.size(), 4):
			values.append(Vector4(texels[index], texels[index + 1], texels[index + 2], texels[index + 3]))
		ink.set_shader_parameter("body_row_values", values)
	else:
		var image := Image.create_from_data(3, count, false, Image.FORMAT_RGBAF, texels.to_byte_array())
		_update_row_texture(entry, ink, &"body_rows", image)

func _bind_strengths(entry: Dictionary) -> void:
	var ink: ShaderMaterial = entry["canvas"].material
	var texels := PackedFloat32Array()
	for row: Dictionary in entry["rows"]:
		if row.get("skip", false): continue
		var key: String = row["source"].get("key", "")
		var returning: bool = row["paint"] and entry["returning"].has(key)
		var value: float = entry["returning"][key] if returning else (
			maxf(0.0, entry["strengths"].get(key, 0.0)) if row["paint"] else 0.0)
		texels.append(value)
		texels.append(float(returning))
	ink.set_shader_parameter("strength_clock", _strength_clock)
	if not texels.is_empty() and entry.get("strength_texels") != texels:
		entry["strength_texels"] = texels
		var count: int = int(texels.size() / 2.0)
		if count <= UNIFORM_ROWS:
			var values := PackedVector2Array()
			for index: int in range(0, texels.size(), 2):
				values.append(Vector2(texels[index], texels[index + 1]))
			ink.set_shader_parameter("body_strength_values", values)
		else:
			var image := Image.create_from_data(1, count, false, Image.FORMAT_RGF, texels.to_byte_array())
			_update_row_texture(entry, ink, &"body_strengths", image)
	_refresh_visibility(entry)

static func _update_row_texture(entry: Dictionary, ink: ShaderMaterial, name: StringName, image: Image) -> void:
	var rows: ImageTexture = entry.get(name)
	if rows != null and Vector2i(rows.get_size()) == image.get_size():
		rows.update(image)
		return
	rows = ImageTexture.create_from_image(image)
	entry[name] = rows
	ink.set_shader_parameter(name, rows)

static func _refresh_visibility(entry: Dictionary) -> void:
	var canvas: AttackOutline = entry["canvas"]
	canvas.visible = entry["alpha"] > 0.0 and entry["strengths"].values().any(func(value: float) -> bool: return value > 0.0)

func _position_changed(board: Control) -> bool:
	for tile: Vector2i in _pose_tiles:
		for registered: Dictionary in _live_tiles.get(tile, []):
			var source: Dictionary = registered["source"]
			if _manager.body_order(source["key"]) != registered["order"]: return true
			if Sources.attack_body_drawing(board, source) != registered["draw"]: return true
	return false

func _process(delta: float) -> void:
	var clip_ended: bool = _active_clips.values().any(func(renderer: Variant) -> bool: return not _in_action(renderer))
	if clip_ended or not _pose_tiles.is_empty():
		_manager.refresh_unit_attack_poses(clip_ended)
	var step: float = delta / fade_seconds
	_strength_clock += step
	for tile: Vector2i in _fading_tiles.keys():
		var entry: Dictionary = tiles[tile]
		var target: float = float(entry["on"])
		var previous: float = entry["alpha"]
		entry["alpha"] = move_toward(previous, target, step)
		if target == 0.0 and entry["alpha"] == 0.0:
			_retire(tile)
			continue
		var returning: Dictionary = entry["returning"]
		var strengths: Dictionary = entry["strengths"]
		var canvas: AttackOutline = entry["canvas"]
		var ramping: bool = not returning.is_empty()
		if ramping:
			# Geometry and ramp origins remain retained during the fade.
			canvas.material.set_shader_parameter("strength_clock", _strength_clock)
			for key: String in returning.keys():
				strengths[key] = minf(1.0, _strength_clock - float(returning[key]))
				if strengths[key] == 1.0: returning.erase(key)
		if entry["alpha"] != previous: canvas.self_modulate.a = entry["alpha"]
		if ramping or entry["alpha"] != previous: _refresh_visibility(entry)
		if entry["alpha"] == target and returning.is_empty(): _fading_tiles.erase(tile)
	if tiles.is_empty() and not _live_tiles.is_empty():
		_live_tiles.clear()
		_sync_live_atlas({})
	set_process(not _active_clips.is_empty() or not _fading_tiles.is_empty())

func _retire(tile: Vector2i) -> void:
	var canvas: AttackOutline = tiles[tile]["canvas"]
	canvas.hide()
	canvas.queue_free()
	tiles.erase(tile)
	_fading_tiles.erase(tile)

func clear() -> void:
	for tile: Vector2i in tiles.keys(): _retire(tile)
	_rest_units.clear()
	_submitted_state = {}
	_submitted_presentation = {}
	_submitted_layout = {}
	_submitted_poses = []
	_submitted_hero = null
	_coverage.clear()
	_atlas_images.clear()
	_atlas.clear()
	_live_tiles.clear()
	_active_clips.clear()
	_pose_tiles.clear()
	_strength_clock = 0.0
	_sync_live_atlas({})
	set_process(false)
