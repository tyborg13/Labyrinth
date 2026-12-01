extends RefCounted

# Production rest-pose alpha sources in the same painter order as the board.
# Live rim drawing remains separate: idle/walk phase never rebuilds rest masks.
const BodyAlpha = preload("res://scripts/board_occlusion_alpha.gd")
const Assets = preload("res://scripts/asset_loader.gd")
const StaticFacing = preload("res://scripts/static_enemy_facing.gd")
const Surface = preload("res://scripts/board_surface_rules.gd")
const SurfacePaint = preload("res://scripts/board_surface_presentation.gd")
const Field = preload("res://scripts/board_pixel_surface_field.gd")
const DragonProps = preload("res://scripts/dragon_board_props.gd")
const Pathing = preload("res://scripts/path_utils.gd")
const ThreatPaint = preload("res://scripts/board_layer_slices.gd")
const FloorRed = preload("res://scripts/pass_forecast_red_tiles.gd")
const DEATH_SITE_ID := "death_site_embers"
const FILL_SURFACES := ["fire", "electrified", "ice"]
static var _flipped_walls: Dictionary

# Copy live body textures into independent slots. Viewport textures can keep
# animating in place, so a rim never reads them back or bakes a rest outline.
class BodyAtlas extends SubViewport:
	const GROUP := &"_board_occlusion_body_atlases"
	const HeroRenderer = preload("res://scripts/protagonist_cutout/renderer.gd")
	const MaquetteRenderer = preload("res://scripts/maquette_cutout_runtime/renderer.gd")
	const POSE_META := &"_rim_submitted_pose"

	class SubmittedPose extends RefCounted:
		var stamp: Array
		var owned: Array
		var revision: int = 0
		var action_stamp: Array

	var regions: Dictionary = {}
	var _sprites: Dictionary = {}
	var _sizes: Dictionary = {}
	var _live: Dictionary = {}
	var _stamps: Dictionary = {}
	var _draws: Dictionary = {}
	var _dirty: bool = false
	var update_requests: int = 0
	var has_consumers: Callable

	func _init() -> void:
		name = "UnitRimBodyMasks"
		add_to_group(GROUP)
		transparent_bg = true
		disable_3d = true
		world_2d = World2D.new()
		render_target_update_mode = SubViewport.UPDATE_DISABLED

	func _ready() -> void:
		RenderingServer.frame_pre_draw.connect(_sample_live)

	func _exit_tree() -> void:
		RenderingServer.frame_pre_draw.disconnect(_sample_live)

	func _request_update() -> void:
		update_requests += 1
		render_target_update_mode = SubViewport.UPDATE_ONCE

	func samples_view(view: SubViewport) -> bool:
		var source: Texture2D = view.get_texture()
		for sprite: Sprite2D in _sprites.values():
			if _bound_texture(sprite) == source: return true
		return false

	func has_known_inputs() -> bool:
		if get_child_count(true) != _sprites.size(): return false
		for sprite: Sprite2D in _sprites.values():
			# Shader samplers and scene-local viewport aliases can bring
			# dependencies that are not named by the slot's sprite texture.
			if sprite.use_parent_material or (sprite.material != null and not sprite.material is CanvasItemMaterial): return false
			var texture: Texture2D = _bound_texture(sprite)
			if texture == null or texture is ImageTexture or texture is CompressedTexture2D: continue
			if texture is ViewportTexture and texture.viewport_path.is_empty(): continue
			return false
		return true

	static func _bound_texture(sprite: Sprite2D) -> Texture2D:
		var texture: Texture2D = sprite.texture
		while texture is AtlasTexture: texture = texture.atlas
		return texture

	func _sample_live() -> void:
		if _draws.is_empty() or (has_consumers.is_valid() and not has_consumers.call()): return
		var changed: bool = _dirty
		_dirty = false
		for key: String in _live:
			var draw: Dictionary = _live[key]
			var stamp: Array = raster_stamp(draw)
			if _stamps.get(key, []) == stamp: continue
			_stamps[key] = stamp
			changed = true
		if changed: _request_update()

	func sync(draws: Dictionary, layout: Callable) -> void:
		if _draws == draws: return
		_draws = draws.duplicate()
		var changed: bool = _dirty
		for key: String in _sprites.keys():
			if draws.has(key): continue
			var sprite: Sprite2D = _sprites[key]
			sprite.hide()
			sprite.queue_free()
			_sprites.erase(key)
			_stamps.erase(key)
			changed = true
		_live.clear()
		if draws.is_empty():
			regions.clear()
			_sizes.clear()
			render_target_update_mode = SubViewport.UPDATE_DISABLED
			_dirty = false
			return
		var sizes: Dictionary = {}
		for key: String in draws:
			var draw: Dictionary = draws[key]
			sizes[key] = draw.get("raster_size", Vector2i(draw["texture"].get_size()))
		if _sizes != sizes:
			var packed: Dictionary = layout.call(sizes)
			regions = packed["regions"]
			size = packed["size"]
			_sizes = sizes
			changed = true
		for key: String in draws:
			var draw: Dictionary = draws[key]
			var sprite: Sprite2D = _sprites.get(key)
			if sprite == null:
				sprite = Sprite2D.new()
				sprite.centered = false
				sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				add_child(sprite)
				_sprites[key] = sprite
			var texture: Texture2D = draw["texture"]
			if sprite.texture != texture:
				sprite.texture = texture
				changed = true
			var material: Material = draw.get("material")
			if sprite.material != material:
				sprite.material = material
				changed = true
			var region: Rect2i = regions[key]
			var position := Vector2(region.position)
			if sprite.position != position:
				sprite.position = position
				changed = true
			var scale: Vector2 = Vector2(region.size) / texture.get_size()
			if sprite.scale != scale:
				sprite.scale = scale
				changed = true
			if draw.has("renderer") or draw.has("dissolve"): _live[key] = draw
		_dirty = changed

	# These are the production renderers' submitted pose stamps. In particular the
	# maquette stamp includes the quantized display pose, rather than its clock.
	static func raster_stamp(draw: Dictionary) -> Array:
		var renderer: Variant = draw.get("renderer")
		var effect: Variant = draw.get("dissolve")
		var pose: Variant = []
		var gear_revision: int = 0
		if renderer is HeroRenderer:
			var hero: HeroRenderer = renderer
			pose = _pose_revision(hero, hero._pose_signature)
			gear_revision = hero._gear_revision
		elif renderer is MaquetteRenderer:
			var maquette: MaquetteRenderer = renderer
			pose = _pose_revision(maquette, maquette._render_signature)
		elif is_instance_valid(renderer):
			var generated: Variant = renderer.get("_render_signature") if renderer.has_method("_shown_clip") else renderer.get("_pose_signature")
			if generated is Array: pose = _pose_revision(renderer, generated)
			if renderer.has_method("set_gear"): gear_revision = int(renderer.get("_gear_revision"))
		var coverage: BodyAlpha.ActionCoverage
		if is_instance_valid(renderer):
			coverage = BodyAlpha.ActionCoverage.of(renderer)
			if "rigs" in renderer and BodyAlpha.ActorInputs.clip(renderer) not in ["idle", "rest"]:
				coverage = BodyAlpha.ActionCoverage.sample(renderer)
		return [draw.get("texture"), renderer.get_instance_id() if is_instance_valid(renderer) else 0,
			pose, effect.dissolve_progress() if is_instance_valid(effect) else 0.0, gear_revision,
			coverage.revision if coverage != null else 0]

	# The rim coverage gate uses the same submitted pose as the atlas. Keep
	# its stamp object on held poses so polling cannot rebuild the stamp.
	static func action_stamp(renderer: Node) -> Array:
		var stamp: Array
		var gear_revision: int = 0
		if renderer is HeroRenderer:
			var hero: HeroRenderer = renderer
			stamp = hero._pose_signature
			gear_revision = hero._gear_revision
		elif renderer is MaquetteRenderer:
			stamp = (renderer as MaquetteRenderer)._render_signature
		else:
			var generated: Variant = renderer.get("_render_signature") if renderer.has_method("_shown_clip") else renderer.get("_pose_signature")
			if not generated is Array: return raster_stamp({"renderer": renderer})
			stamp = generated
			if renderer.has_method("set_gear"): gear_revision = int(renderer.get("_gear_revision"))
		var pose: SubmittedPose = _submitted_pose(renderer, stamp)
		var coverage: BodyAlpha.ActionCoverage = BodyAlpha.ActionCoverage.sample(renderer)
		if (pose.action_stamp.is_empty() or pose.action_stamp[2] != pose.revision
				or pose.action_stamp[4] != gear_revision or pose.action_stamp[5] != coverage.revision):
			pose.action_stamp = [null, renderer.get_instance_id(), pose.revision, 0.0, gear_revision, coverage.revision]
		return pose.action_stamp

	static func _pose_revision(renderer: Node, stamp: Array) -> int:
		return _submitted_pose(renderer, stamp).revision

	static func _submitted_pose(renderer: Node, stamp: Array) -> SubmittedPose:
		var pose: SubmittedPose = renderer.get_meta(POSE_META) if renderer.has_meta(POSE_META) else null
		if pose == null:
			pose = SubmittedPose.new()
			renderer.set_meta(POSE_META, pose)
		# Renderers replace the array when submitting a changed pose.
		# The hero also clears it on gear changes before submitting again.
		if not is_same(pose.stamp, stamp) or pose.owned.size() != stamp.size():
			pose.stamp = stamp
			if pose.owned != stamp:
				pose.owned = stamp.duplicate()
				pose.revision += 1
		return pose

static func rim_action(source: Dictionary) -> bool:
	var renderer: Variant = source.get("renderer")
	if not is_instance_valid(renderer) or bool(renderer.get("reduced_motion")): return false
	var clip: String = BodyAlpha.ActorInputs.clip(renderer)
	return clip not in ["rest", "idle", "walk", "death"]

static func death_alpha(board: Control, unit: Dictionary) -> float:
	return float(board.call("_health_bar_owner_alpha", unit)) if bool(unit.get("death_animation", false)) else 1.0

static func noctyrax_refuge_centers(state: Dictionary) -> Array[Vector2i]:
	var centers: Array[Vector2i]
	var has_noctyrax: bool = false
	var snuffed_id: int = -1
	for enemy: Dictionary in state.get("enemies", []):
		if str(enemy.get("type", "")) != "noctyrax" or int(enemy.get("hp", 0)) <= 0: continue
		has_noctyrax = true
		for action: Dictionary in enemy.get("intent", {}).get("actions", []):
			if bool(action.get("snuff_brazier", false)): snuffed_id = int(action.get("brazier_id", -1))
	if not has_noctyrax: return centers
	for brazier: Dictionary in state.get("guardian_braziers", []):
		if bool(brazier.get("lit", true)) and int(brazier.get("id", -1)) != snuffed_id:
			centers.append(brazier["pos"])
	return centers

static func noctyrax_refuge_edges(grid: Array, tile: Vector2i, centers: Array[Vector2i]) -> PackedInt32Array:
	var edges := PackedInt32Array()
	if centers.is_empty() or not Pathing.is_passable(grid, tile): return edges
	for center: Vector2i in centers:
		if Pathing.manhattan(tile, center) > 2: continue
		for index: int in Pathing.DIRS_4.size():
			if Pathing.manhattan(tile + Pathing.DIRS_4[index], center) > 2: edges.append(index)
	return edges

# Rule decals and exit targets have a board-wide floor pass. Their lifted
# medallions and HUD passes are separate and need no show-through.
static func _floor_sources(board: Control, entries: Array[Dictionary], previous_content: Dictionary,
		tiles: Array[Vector2i], visible: Dictionary) -> bool:
	var state: Dictionary = board.get("combat_state")
	var shown: Dictionary = board.get("presentation")
	var exits: Dictionary = board.get("exit_tiles")
	var danger: Dictionary = board.get("_rest_threat_tile_alphas")
	var owners_by_tile: Dictionary = board._floor_threat_coverage.get("owners", {})
	var lob: Dictionary = board.LobView.floor_marks(board)
	var enemy_rule: bool = state.get("battlefield_rule", {}).get("source", {}).get("kind") == "enemy"
	var previous_attacks: Dictionary = {}
	for entry: Dictionary in previous_content.values():
		var source: Dictionary = entry["source"]
		if source.has("attack_paint"): previous_attacks[source["tile"]] = true
	var marks: Dictionary = {}
	var decals: Dictionary = {}
	var has_attacks: bool = false
	for decal: Dictionary in shown.get("impact_decals", []):
		if not bool(decal.get("baked_strike", false)): decals[decal.get("tile", Vector2i(-1, -1))] = true
	for mark: Dictionary in state.get("meteor_marks", []):
		for tile: Vector2i in mark.get("tiles", []): marks[tile] = true
	for tile: Vector2i in tiles:
		if not visible.has(tile): continue
		var attack: bool = lob.has(tile) or (float(danger.get(tile, 0.0)) > 0.0 and _has_attack_owner(owners_by_tile.get(tile, []), enemy_rule))
		var fading: bool = not attack and previous_attacks.has(tile)
		if danger.has(tile) or marks.has(tile) or attack or fading:
			_add_floor(board, entries, "danger", tile)
			if attack or fading:
				var source: Dictionary = entries.back()
				source["fill"] = true
				source["attack_active"] = attack
				has_attacks = true
		if exits.has(tile) or tile in shown.get("objective_exit_target_tiles", []):
			_add_floor(board, entries, "exit", tile)
		if decals.has(tile) or board.call("_tile_has_moss", "floor", tile):
			_add_floor(board, entries, "decorative_decal", tile)
	return has_attacks

static func _has_attack_owner(owners: Array, enemy_rule: bool) -> bool:
	for key: String in owners:
		if key.begins_with("enemy_") or (enemy_rule and key == FloorRed.RULE_KEY): return true
	return false

static func attack_paint(board: Control, source: Dictionary, prior: Dictionary, lob: Dictionary) -> Dictionary:
	var tile: Vector2i = source["tile"]
	if source["attack_active"]: return ThreatPaint.threat_paint(board, tile, {"lob_marks": lob}, source["diamond"])
	var paint: Dictionary = prior["source"]["attack_paint"]
	return ThreatPaint.threat_geometry(board, tile, paint["alpha"], paint["hero"], source["diamond"])

static func _add_floor(board: Control, entries: Array[Dictionary], kind: String, tile: Vector2i, parts: Array[Dictionary] = [], surface_kind: String = "") -> void:
	var diamond: PackedVector2Array = board.call("_tile_polygon", tile)
	var bounds := Rect2(diamond[0], Vector2.ZERO)
	for point: Vector2 in diamond: bounds = bounds.expand(point)
	for part: Dictionary in parts: bounds = bounds.merge(part["rect"])
	entries.append({"key": "%s:%s" % [kind, tile], "kind": kind, "tile": tile, "data": {},
		"eligible": true, "fill": kind in ["exit", "refuge"] or surface_kind in FILL_SURFACES,
		"surface_kind": surface_kind, "rect": bounds, "diamond": diamond, "parts": parts})

static func _surface_stamps_by_tile(ground: Node) -> Dictionary:
	var by_tile: Dictionary = {}
	if not is_instance_valid(ground): return by_tile
	for key: Variant in ground.depth.stamps:
		if not key is Array or key.size() < 3 or not key[0] is Vector2i: continue
		var stamp: Node = ground.depth.stamps[key]
		if is_instance_valid(stamp) and stamp.visible: by_tile.get_or_add(key[0], []).append(stamp)
	return by_tile

static func _add_surface(board: Control, entries: Array[Dictionary], state: Dictionary, tile: Vector2i,
		ground: Node, depth_stamps: Array) -> void:
	var flags: int = ground.field.tiles.get(tile, 0) if is_instance_valid(ground) else 0
	var surface: Dictionary = Surface.surface_at(state, tile)
	var kind: String = Surface.kind(str(surface.get("elemental", "")))
	if flags == 0 and not bool(surface.get("rubble", false)) and kind not in Surface.ELEMENTAL_KINDS: return
	var parts: Array[Dictionary]
	if is_instance_valid(ground) and flags != 0:
		for stamp: Node in depth_stamps:
			var ink: ShaderMaterial = stamp.material
			var region: Vector4 = ink.get_shader_parameter("art_rect")
			parts.append({"rect": stamp.rect, "mask_texture": ink.get_shader_parameter("art_texture"),
				"mask_region": Rect2i(int(region.x), int(region.y), int(region.z), int(region.w))})
		if ground.sheet.ink != null and (Field.tile_kind(flags, 1) or Field.has_electrified_decal(flags)):
			var sheet: Variant = ground.sheet
			var atlas: Texture2D = sheet.ink.get_shader_parameter("atlas")
			var scale: Vector2 = (ground.get_viewport().get_stretch_transform() * ground.get_global_transform()).get_scale().abs()
			var cell: Vector2 = Vector2.ONE * sheet.cell_px / scale
			var cells := Vector2i(sheet.bounds.size)
			for pass_index: int in 2:
				var stamp: Node = sheet.stamps.get(Vector3i(tile.x, tile.y, pass_index))
				if not is_instance_valid(stamp): continue
				var rows: Vector2i = stamp.rows_at(sheet.tick)
				for row: int in [rows.x, rows.y]:
					if row < 0: continue
					parts.append({"rect": Rect2(stamp.position + sheet.bounds.position * cell, sheet.bounds.size * cell),
						"mask_texture": atlas, "mask_region": Rect2i(Vector2i(0, row * cells.y), Vector2i(sheet.frames * cells.x, cells.y)),
						"sheet_cells": cells, "sheet_frames": sheet.frames})
	if bool(surface.get("rubble", false)):
		var texture: Texture2D = SurfacePaint.rubble_texture(tile)
		if texture != null:
			var canvas: Rect2 = SurfacePaint.rubble_rect(board._tile_center(tile), board._tile_width())
			var used: Rect2i = Assets.texture_used_rect(texture)
			var scale: Vector2 = canvas.size / texture.get_size()
			var bounds := Rect2(canvas.position + Vector2(used.position) * scale, Vector2(used.size) * scale)
			parts.append({"rect": bounds, "mask_texture": texture, "mask_region": used})
	var surface_kind: String = kind if not kind.is_empty() else ("rubble" if bool(surface.get("rubble", false)) else "")
	_add_floor(board, entries, "surface", tile, parts, surface_kind)


static func brazier_marker_colors(board: Control) -> Dictionary:
	var colors: Dictionary = {}
	for marker: Dictionary in board._noctyrax_brazier_markers(false):
		colors[marker["tile"]] = marker["color"]
	return colors

static func collect(board: Control, previous_content: Dictionary = {}) -> Array[Dictionary]:
	var entries: Array[Dictionary]
	var state: Dictionary = board.get("combat_state")
	var shown: Dictionary = board.get("presentation")
	var grid: Array = state.get("grid", [])
	var ground: Node = board.get("_pixel_ground")
	var depth_stamps: Dictionary = _surface_stamps_by_tile(ground)
	var scene_props: Dictionary = board._index_dictionary_entries_by_tile(shown.get("scene_props", []), "tile")
	var brazier_colors: Dictionary = brazier_marker_colors(board)
	var terrain_by_tile: Dictionary = board._index_dictionary_entries_by_tile(state.get("terrain", []), "pos")
	for terrain: Dictionary in shown.get("terrain_destruction_units", []):
		if terrain.get("kind") == "crag_outcrop":
			terrain_by_tile.get_or_add(terrain["pos"], []).append(terrain)
	var lifted_loot: Dictionary = {}
	var destroying_terrain: Dictionary = destroying_terrain_keys(board, shown)
	var units_by_tile: Dictionary = {}
	var tiles: Array[Vector2i] = board.call("_rendered_tiles_in_draw_order")
	var visible: Dictionary = {}
	for tile: Vector2i in tiles:
		if board.call("_board_tile_is_visible_to_player", tile): visible[tile] = true
	var has_attacks: bool = _floor_sources(board, entries, previous_content, tiles, visible)
	var death_site: Dictionary = shown.get("death_site_embers", {})
	if not death_site.is_empty():
		_add_object(board, entries, "loot", {"id": DEATH_SITE_ID, "kind": "dropped_embers", "pos": death_site.get("tile", Vector2i(-1, -1))}, true)
	var refuges: Array[Vector2i] = noctyrax_refuge_centers(state)
	for loot: Dictionary in state.get("loot", []):
		if board.call("_loot_renders_below_path", loot): _add_object(board, entries, "loot", loot, true)
		else: lifted_loot.get_or_add(loot.get("pos", Vector2i(-1, -1)), []).append(loot)
	for trap: Dictionary in state.get("traps", []):
		_add_object(board, entries, "trap", trap, true)
	# Depth projection can search the whole board for a moving cutout. Resolve
	# it once per actor and retain the original order within each tile.
	for unit: Dictionary in board.call("_visible_units"):
		if board.call("_unit_is_preview_echo", unit): continue
		var tile: Vector2i = board.call("_effective_unit_tile", unit)
		units_by_tile.get_or_add(tile, []).append(unit)
	for tile: Vector2i in tiles:
		# Rendered tiles can briefly describe a previous board while a new state lands.
		if tile.y < 0 or tile.y >= grid.size() or tile.x < 0 or tile.x >= (grid[tile.y] as Array).size(): continue
		if visible.has(tile):
			_add_surface(board, entries, state, tile, ground, depth_stamps.get(tile, []))
			if not refuges.is_empty() and not noctyrax_refuge_edges(grid, tile, refuges).is_empty():
				_add_floor(board, entries, "refuge", tile)
			for prop: Dictionary in scene_props.get(tile, []):
				var texture: Texture2D = board.call("_texture_for_scene_prop", prop)
				if texture == null: continue
				var kind: String = str(prop.get("kind", "scene_prop"))
				var source: Dictionary = _blocker(tile, board.call("_scene_prop_rect", texture, prop), kind, texture)
				if brazier_colors.has(tile) and kind in ["watch_brazier_dark", "watch_brazier_lit"]:
					# Keep the existing prop and its place in the occluder order.
					source.merge({"key": "brazier:%s" % str(tile), "data": {}, "brazier_color": brazier_colors[tile]})
				entries.append(source)
			var tile_id: String = board.call("_display_tile_id", str(grid[tile.y][tile.x]), tile)
			if tile_id == "wall" and not board.call("_is_outer_boundary_tile", grid, tile): tile_id = "pillar"
			if tile_id == "pillar":
				var texture: Texture2D = (board.get("_prop_textures") as Dictionary).get("pillar")
				if texture != null: entries.append(_blocker(tile, board.call("_prop_draw_rect", texture, board.call("_prop_rect_for_tile", tile)), "pillar", texture))
			elif tile_id == "wall":
				for segment: Dictionary in board.call("_boundary_prop_segments", tile_id, grid, tile):
					entries.append(_blocker(tile, segment["draw_rect"], "wall", segment["texture"], Rect2i(segment.get("source_rect", Rect2()))))
			elif tile_id == "door":
				var texture: Texture2D = board.call("_door_texture_for_tile", grid, tile)
				_prepare_door_flip(board, texture)
				if texture != null: entries.append(_blocker(tile, board.call("_prop_draw_rect", texture, board.call("_door_rect_for_tile", tile, grid)), "door", texture))
		elif has_attacks:
			var stone: Dictionary = attack_only_stone(board, grid, tile)
			if not stone.is_empty(): entries.append(stone)
		for terrain: Dictionary in terrain_by_tile.get(tile, []):
			_add_object(board, entries, "terrain", terrain, false,
				destroying_terrain.is_empty() or not destroying_terrain.has(board._terrain_key(terrain)))
		for loot: Dictionary in lifted_loot.get(tile, []):
			_add_object(board, entries, "loot", loot)
		for unit: Dictionary in units_by_tile.get(tile, []):
			# Privacy is stricter than an animated Umbra edge: never reconstitute
			# a clipped/hidden actor through the topmost outline pass.
			if not board.call("_umbra_actor_clip_for_unit", unit).is_empty() or bool(unit.get("burrowed", false)): continue
			var visible_origin: bool = board.call("_board_tile_is_visible_to_player", unit.get("pos", Vector2i(-1, -1)))
			var entry: Dictionary = _blocker(tile, board.call("_unit_draw_rect", unit))
			# The board's visible roster already tests actor visibility. Keep
			# dark-origin actors out of the legacy unit rims and floor checker.
			entry.merge({"key": str(unit.get("key", "")), "kind": "unit" if visible_origin else "attack_body", "data": unit,
				"eligible": int(unit.get("hp", 0)) > 0 and not bool(unit.get("death_animation", false))}, true)
			entry.merge(_unit_mask(board, unit), true)
			if entry.get("time_coverage", false): entry["eligible"] = false
			entries.append(entry)
	return entries

static func destroying_terrain_keys(board: Control, shown: Dictionary) -> Dictionary:
	var keys: Dictionary = {}
	for terrain: Dictionary in shown.get("terrain_destruction_units", []):
		keys[board._terrain_key(terrain)] = true
	return keys

static func _blocker(tile: Vector2i, rect: Rect2, prop_kind: String = "", texture: Texture2D = null, region: Rect2i = Rect2i()) -> Dictionary:
	return {"tile": tile, "rect": rect, "kind": "prop", "prop_kind": prop_kind, "eligible": false, "mask_texture": texture, "mask_region": region, "mask_pose": "rest"}

static func _add_object(board: Control, entries: Array[Dictionary], kind: String, data: Dictionary, ground: bool = false,
		terrain_rim_allowed: bool = true) -> void:
	var tile: Vector2i = data.get("pos", Vector2i(-1, -1))
	if not board.call("_board_tile_is_visible_to_player", tile): return
	if kind == "loot" and (bool(data.get("claimed", false)) or float(board.call("_missed_equipment_disintegration_progress", data)) >= 0.0): return
	if kind == "terrain" and not Surface.terrain_is_live(data):
		if data.get("kind") != "crag_outcrop" or not data.has("destruction_progress"): return
	var entry: Dictionary = {"key": "%s:%s:%s" % [kind, str(data.get("id", "")), str(tile)],
		"tile": tile, "kind": kind, "data": data, "ground": ground, "eligible": true, "fill": kind == "trap"}
	var draw: Dictionary = drawing(board, entry)
	if draw.is_empty(): return
	entry["rect"] = draw["rect"]
	entry["mask_texture"] = draw["texture"]
	entry["mask_pose"] = "rest"
	if kind == "terrain": entry["eligible"] = false
	if kind == "loot" or (kind == "terrain" and terrain_rim_allowed and int(data.get("max_hp", 0)) > 0):
		entry["object_xray"] = true
	if kind == "terrain" and data.get("kind") == "crag_outcrop":
		entry = _outcrop_geometry(board, entry, data)
		if not (entry["mask_region"] as Rect2i).has_area(): return
	entries.append(entry)

static func _unit_mask(board: Control, unit: Dictionary) -> Dictionary:
	var texture: Texture2D = board.call("_unit_hud_anchor_texture", unit)
	var renderer: Node = board.call("unit_cutout_renderer", unit)
	var facing: String = "front"
	var mirrored: bool = false
	var pose_set: String = "rest"
	if is_instance_valid(renderer):
		pose_set = str(renderer.get("clip"))
		facing = str(renderer.get("facing"))
		mirrored = bool(renderer.get("mirrored"))
		# Hero rest_texture is the production's gear-aware neutral rest, also
		# used by HUD/obstruction registration. Enemy layouts declare both views.
		if str(unit.get("type", "")) == "player":
			texture = renderer.call("rest_texture")
		else:
			var rigs: Dictionary = renderer.get("rigs")
			var rig: Node = rigs.get(facing)
			if is_instance_valid(rig):
				var source: String = str((rig.get("layout") as Dictionary).get("rest_source", ""))
				if not source.is_empty():
					texture = Assets.load_texture_source_first(rig.call("_resolve", source))
				else:
					# Older dedicated rigs predate rest_source in their layout.
					# Their renderer still declares the production rest asset.
					var constants: Dictionary = renderer.get_script().get_script_constant_map()
					var rest_path: String = str(constants.get("REST_PATH", ""))
					var layout_path: String = rig.call("_layout_path", facing) if rest_path.is_empty() else ""
					var path: String = rest_fallback_path(layout_path, facing, rest_path)
					if not path.is_empty() and (ResourceLoader.exists(path) or FileAccess.file_exists(path)):
						texture = Assets.load_texture_source_first(path)
	elif StaticFacing.handles(str(unit.get("type", ""))):
		texture = board.call("_texture_for_unit", unit)
	var view: SubViewport = renderer.get("viewport") if is_instance_valid(renderer) else null
	var timed: Shader = RasterInputs.find_time_coverage(view) if is_instance_valid(view) else null
	var result := {"mask_texture": texture, "mask_flip": mirrored, "mask_pose": "%s:%s:%s" % [facing, str(mirrored), pose_set],
		"renderer": renderer}
	if timed != null:
		RasterInputs.warn_time_coverage(view, timed)
		result["time_coverage"] = true
	return result

static func rest_fallback_path(layout_path: String, facing: String, rest_path: String) -> String:
	if rest_path.is_empty(): return layout_path.get_base_dir().path_join(facing + "/rest.png")
	return rest_path.replace("/front/", "/rear/") if facing == "rear" else rest_path

static func pose_set_signature(board: Control) -> Array:
	var signature: Array = []
	for unit: Dictionary in board.call("_visible_units"):
		var renderer: Node = board.call("unit_cutout_renderer", unit)
		if is_instance_valid(renderer): signature.append([unit.get("key", ""), renderer.get("facing"), renderer.get("mirrored"), renderer.get("clip")])
	return signature

static func is_action_pose(source: Dictionary) -> bool:
	var pose: String = source["mask_pose"]
	return not pose.ends_with(":idle") and not pose.ends_with(":rest")

static func attack_body_drawing(board: Control, source: Dictionary) -> Dictionary:
	var effect: Control = board._enemy_shadow_dissolve_effects_by_key.get(source["key"])
	if is_instance_valid(effect) and effect.visible and source["data"].get("death_animation", false):
		# Use the same effect and UV transform as the painted dissolve. Only
		# its alpha is sampled when it masks a dotted outline.
		var rect: Rect2 = effect.expanded_rect()
		var source_rect: Rect2 = effect.source_rect()
		var texture: Texture2D = effect.get("_source_texture")
		var size := Vector2i((texture.get_size() * rect.size / source_rect.size).ceil())
		return {"texture": effect.get("_draw_texture"), "rect": rect, "raster_size": size,
			"material": effect.material, "on_top": true, "dissolve": effect, "renderer": source.get("renderer")}
	return drawing(board, source)

static func drawing(board: Control, entry: Dictionary) -> Dictionary:
	if entry.has("object_xray_draw"): return entry["object_xray_draw"]
	if entry.has("brazier_color"):
		# The standing prop texture excludes the separately painted flame.
		return {"texture": entry["mask_texture"], "rect": entry["rect"]}
	var data: Dictionary = entry["data"]
	var tile: Vector2i = entry["tile"]
	var texture: Texture2D
	var rect: Rect2
	match str(entry["kind"]):
		"unit", "attack_body":
			texture = board.call("_texture_for_unit", data)
			rect = board.call("_unit_texture_draw_rect", data, board.call("_unit_center", data))
			var shake: float = board.call("_unit_impact_shake_strength", data)
			if shake > 0.0: rect.position.x += sin(preload("res://scripts/presentation_clock.gd").ticks_msec() * 0.09) * 3.0 * shake
		"trap":
			texture = board.call("_trap_idle_texture", data)
			rect = board.call("_trap_visual_draw_rect", data)
		"loot":
			texture = board.call("_loot_texture", data)
			if texture != null:
				rect = board.call("_loot_rect_for_tile", tile, texture, data)
				if board.call("_is_floating_loot", data):
					rect.position += board.call("_equipment_pickup_bob_offset", board.call("_equipment_pickup_pulse", tile, data))
		"terrain":
			var art_kind: String = board.call("_terrain_art_kind", str(data.get("kind", "")))
			texture = (board.get("_terrain_textures") as Dictionary).get(art_kind)
			if texture != null: rect = board.call("_terrain_rect_for_tile", tile, texture, art_kind)
	if texture == null or rect.get_area() <= 0.0: return {}
	var draw := {"texture": texture, "rect": rect}
	if texture is ViewportTexture:
		var renderer: Variant = entry.get("renderer") if entry.has("renderer") else board.call("unit_cutout_renderer", data)
		if is_instance_valid(renderer): draw["renderer"] = renderer
	return draw


static func gets_occluder_edge(source: Dictionary) -> bool:
	return source.get("prop_kind") in ["pillar", "door"] or (
		source["kind"] == "terrain" and (source.get("data", {}) as Dictionary).get("kind") == "wooden_crate")

static func is_attack_occluder(source: Dictionary) -> bool:
	return source.get("prop_kind") in ["pillar", "door", "wooden_crate", "wooden_box"] or (
		source["kind"] == "terrain" and (source.get("data", {}) as Dictionary).get("kind") in ["wooden_crate", "wooden_box"])

# Stone is painted even when its floor is covered by Umbra. Its exposed body
# can hide a visible attack on the adjacent floor. Keep this source outside
# the legacy surface, loot and unit coverage paths.
static func attack_only_stone(board: Control, grid: Array, tile: Vector2i) -> Dictionary:
	var kind: String = str(grid[tile.y][tile.x])
	if kind == "door": kind = board._display_tile_id(kind, tile)
	if kind == "wall" and not board._is_outer_boundary_tile(grid, tile): kind = "pillar"
	var texture: Texture2D
	var frame: Rect2
	match kind:
		"pillar":
			texture = board._prop_textures.get("pillar")
			frame = board._prop_rect_for_tile(tile)
		"door":
			texture = board._door_texture_for_tile(grid, tile)
			_prepare_door_flip(board, texture)
			frame = board._door_rect_for_tile(tile, grid)
	if texture == null: return {}
	var source: Dictionary = _blocker(tile, board._prop_draw_rect(texture, frame), kind, texture)
	source["kind"] = "attack_prop"
	return source

static func opening_door_mask(board: Control, grid: Array, source: Dictionary) -> Dictionary:
	if source.get("prop_kind") != "door": return {}
	var tile: Vector2i = source["tile"]
	var opening: Texture2D = board._door_opening_texture_for_tile(grid, tile)
	if opening == null: return {}
	_prepare_door_frame(board, grid, tile, opening)
	return {"mask_texture": opening, "rect": board._door_opening_draw_rect(opening, source["mask_texture"],
		source["rect"], board._door_uses_flipped_orientation(grid, tile))}

static func _prepare_door_flip(board: Control, texture: Texture2D) -> void:
	if texture == null or texture.has_meta("_board_cpu_image") or texture.has_meta("asset_source_path"): return
	if not "_prop_textures" in board: return
	var props: Dictionary = board.get("_prop_textures")
	if texture != props.get("door_col") or texture == props.get("door"): return
	_retain_flipped_pixels(props.get("door"), texture)

static func flipped_wall_texture(source: Texture2D) -> Texture2D:
	if source == null: return null
	var key: String = Assets._texture_processing_cache_key(source)
	if _flipped_walls.has(key): return _flipped_walls[key]
	# Use the same decoded texture and atlas crop as the existing wall flip.
	# The upload and the painter keep the very same flipped bytes.
	var original: Image = Assets._texture_to_image(source)
	if original == null or original.is_empty(): return source
	var pixels: Image = original.duplicate()
	pixels.flip_x()
	var flipped := ImageTexture.create_from_image(pixels)
	BodyAlpha.SourceImages.register_snapshot(flipped, pixels)
	_flipped_walls[key] = flipped
	return flipped

static func _retain_flipped_pixels(source: Texture2D, flipped: Texture2D) -> void:
	var original: Image = BodyAlpha.cpu_texture_source(source)
	if original == null: return
	var pixels: Image = original.duplicate()
	pixels.flip_x()
	BodyAlpha.SourceImages.register_snapshot(flipped, pixels)

static func _prepare_door_frame(board: Control, grid: Array, tile: Vector2i, texture: Texture2D) -> void:
	if texture.has_meta("_board_cpu_image"): return
	if not board.has_method("_door_opening_frames_for_tile"): return
	var frames: Array[Texture2D] = board._door_opening_frames_for_tile(grid, tile)
	var index: int = frames.find(texture)
	if index < 0: return
	var sheet: Image = board.get_meta("_board_door_source", null) as Image if board.has_meta("_board_door_source") else null
	if sheet == null:
		sheet = BodyAlpha.cpu_texture_source(Assets.load_texture(board.DOOR_OPENING_SHEET_PATH))
		if sheet == null: return
		board.set_meta("_board_door_source", sheet)
	var region: Rect2i = board.DOOR_OPENING_FRAME_REGIONS[index]
	var size := Vector2i(texture.get_size())
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.blit_rect(sheet, region, size - region.size)
	if board._door_uses_flipped_orientation(grid, tile): image.flip_x()
	BodyAlpha.SourceImages.register_snapshot(texture, image)

static func static_content_geometry(board: Control, source: Dictionary, alpha: RefCounted) -> Dictionary:
	var grid: Array = board.combat_state.get("grid", [])
	var door: Dictionary = opening_door_mask(board, grid, source)
	if not door.is_empty():
		return source.merged({"rect": door["rect"], "mask": alpha.mask_for(door)}, true)
	var terrain: Dictionary = source.get("data", {})
	var kind: String = terrain.get("kind", "")
	if kind == "crag_outcrop":
		var paint: Dictionary = source.duplicate(false) if source.has("mask_region") else _outcrop_geometry(board, source, terrain)
		paint["mask"] = alpha.mask_for(paint) if (paint["mask_region"] as Rect2i).has_area() else {}
		return paint
	if kind != "dragon_spire": return source
	var tile: Vector2i = source["tile"]
	var width: float = board._tile_width()
	var rise: float = board._procedural_terrain_rise(terrain) if board.has_method("_procedural_terrain_rise") else 1.0
	var shape: Dictionary = procedural_mask(board, {"kind": kind, "tile": tile, "width": width, "rise": rise})
	if shape.is_empty(): return source
	var rect: Rect2 = shape["bounds"]
	rect.position += board._tile_center(tile)
	return source.merged({"rect": rect, "mask": alpha.mask_from_image(shape["image"], str([kind, tile, width, rise]))}, true)

static func _outcrop_geometry(board: Control, source: Dictionary, terrain: Dictionary) -> Dictionary:
	var region: Rect2i = board._outcrop_paint_region(terrain)
	return source.merged({
		"rect": board._outcrop_paint_rect(source["rect"], region),
		"mask_region": region,
	}, true)

# The live spire renderer paints opaque stone facets over its reference sprite.
static func procedural_mask(board: Control, asset: Dictionary) -> Dictionary:
	if asset["kind"] != "dragon_spire": return {}
	var faces: Array[PackedVector2Array]
	var record := func(command: Array) -> void:
		if command[0] == "polygon": faces.append(command[1])
	var tile: Vector2i = asset["tile"]
	var seed: int = tile.x * 101 + tile.y * 307
	DragonProps.draw_spire(board, Vector2.ZERO, asset["width"], seed, asset["rise"], 1.0, record)
	if faces.is_empty(): return {}
	var bounds := Rect2(faces[0][0], Vector2.ZERO)
	for face: PackedVector2Array in faces:
		for point: Vector2 in face: bounds = bounds.expand(point)
	var origin: Vector2 = bounds.position.floor()
	var size := Vector2i(bounds.end.ceil() - origin)
	if size.x <= 0 or size.y <= 0: return {}
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	# Scan each facet along pixel centers. Paint only its covered spans.
	for face: PackedVector2Array in faces:
		var min_y: int = maxi(0, ceili(minf(face[0].y, minf(face[1].y, face[2].y)) - origin.y - 0.5))
		var max_y: int = mini(size.y, ceili(maxf(face[0].y, maxf(face[1].y, face[2].y)) - origin.y - 0.5))
		for y: int in range(min_y, max_y):
			var scan_y: float = origin.y + float(y) + 0.5
			var left: float = INF
			var right: float = -INF
			for edge: int in range(face.size()):
				var a: Vector2 = face[edge]
				var b: Vector2 = face[(edge + 1) % face.size()]
				if (a.y > scan_y) == (b.y > scan_y): continue
				var x: float = lerpf(a.x, b.x, (scan_y - a.y) / (b.y - a.y))
				left = minf(left, x)
				right = maxf(right, x)
			if left >= right: continue
			var start: int = clampi(ceili(left - origin.x - 0.5), 0, size.x)
			var end: int = clampi(ceili(right - origin.x - 0.5), start, size.x)
			if end > start: image.fill_rect(Rect2i(start, y, end - start, 1), Color.WHITE)
	return {"image": image, "bounds": Rect2(origin, size)}

# Shader installation affects eligibility even on hidden rig parts. Listen to
# material, shader and tree edits independently of the visible raster walk.
class SourceMaterials extends RefCounted:
	const Coverage = preload("res://scripts/board_occlusion_alpha.gd").ShaderCoverage
	const CACHE_META := &"_rim_source_materials"

	var _view: WeakRef
	var _display: WeakRef
	var _display_dirty: bool = true
	var _dirty: bool = true
	var _timed: Shader
	var _watches: Dictionary = {}

	static func for_view(view: SubViewport) -> SourceMaterials:
		if view.has_meta(CACHE_META): return view.get_meta(CACHE_META)
		var state := SourceMaterials.new()
		state._view = weakref(view)
		view.set_meta(CACHE_META, state)
		return state

	func display() -> SubViewport:
		if _display_dirty:
			_display_dirty = false
			var view: SubViewport = _view.get_ref()
			var attached: SubViewport = HoleMasks.body_display(view) if view != null else null
			_display = weakref(attached) if attached != null else null
		return _display.get_ref() if _display != null else null

	func timed_shader() -> Shader:
		if not _dirty: return _timed
		_dirty = false
		_timed = null
		for watched: Signal in _watches:
			if is_instance_valid(watched.get_object()): watched.disconnect(_watches[watched])
		_watches.clear()
		var view: SubViewport = _view.get_ref()
		if view == null: return null
		var parent: Node = view.get_parent()
		if parent != null: _watch(parent.child_order_changed, _invalidate_display)
		_watch(view.tree_entered, _invalidate_display)
		_watch_tree(view)
		var composite: SubViewport = display()
		if composite != null: _watch_tree(composite)
		return _timed

	func _invalidate() -> void:
		_dirty = true

	func _invalidate_display() -> void:
		_display_dirty = true
		_invalidate()

	func _watch(event: Signal, listener: Callable) -> void:
		if _watches.has(event): return
		event.connect(listener)
		_watches[event] = listener

	func _watch_tree(node: Node) -> void:
		_watch(node.child_order_changed, _invalidate)
		if node is CanvasItem:
			var material: Material = node.material
			var id: int = material.get_instance_id() if material != null else 0
			_watch(node.property_list_changed, _material_changed.bind(node, id))
			if material is ShaderMaterial:
				_watch(material.changed, _invalidate)
				var shader: Shader = material.shader
				if shader != null:
					_watch(shader.changed, _invalidate)
					if Coverage.for_shader(shader).reads_time: _timed = shader
		for child: Node in node.get_children(): _watch_tree(child)

	func _material_changed(item: CanvasItem, previous: int) -> void:
		var material: Material = item.material
		var current: int = material.get_instance_id() if material != null else 0
		if previous != current: _invalidate()

# Captures the raster inputs themselves, including writes made after a renderer
# submits its pose. Reuse both buffers for continuously animated viewports.
class RasterInputs extends RefCounted:
	const Coverage = preload("res://scripts/board_occlusion_alpha.gd").ShaderCoverage
	const CutoutRig = preload("res://scripts/protagonist_cutout/rig.gd")
	const HeroRenderer = BodyAtlas.HeroRenderer
	const MaquetteRenderer = BodyAtlas.MaquetteRenderer

	class MeshPaint extends RefCounted:
		var faces: Array
		var geometry: Array
		var dirty: bool = true

		func invalidate() -> void:
			dirty = true

	var revision: int = 0
	var time_shader: Shader
	var values: Array = []
	var _next: Array = []
	var _textures: Dictionary = {}
	var _shaders: Dictionary = {}
	var _source_materials: SourceMaterials
	var _view_id: int = 0
	var _bone_epochs: Dictionary = {}
	var _epoch: int = 0
	var _authored_meshes: Dictionary = {}
	var _nodes: Array[Node]
	var _subtree_ends: PackedInt32Array
	var _ancestry: PackedInt32Array
	var _authored: PackedByteArray
	var _tree_dirty: bool = true
	var _authored_mesh: bool
	var _using_authored_inputs: bool

	func refresh(view: SubViewport, renderer: Variant) -> void:
		_epoch += 1
		var id: int = view.get_instance_id()
		if _view_id != id:
			_view_id = id
			_source_materials = SourceMaterials.for_view(view)
			_tree_dirty = true
		if _tree_dirty:
			_nodes.clear()
			_subtree_ends.clear()
			_ancestry = PackedInt32Array()
			_authored.clear()
			_index_tree(view, false)
			_tree_dirty = false
		time_shader = _source_materials.timed_shader()
		_next.clear()
		_next.append_array([view.size, view.size_2d_override, view.size_2d_override_stretch, view.canvas_transform,
			view.global_canvas_transform, view.canvas_cull_mask, view.transparent_bg,
			view.canvas_item_default_texture_filter, view.canvas_item_default_texture_repeat,
			view.snap_2d_transforms_to_pixel, view.snap_2d_vertices_to_pixel, view.msaa_2d,
			view.use_hdr_2d, view.render_target_clear_mode, _ancestry])
		if renderer is HeroRenderer:
			var hero: HeroRenderer = renderer
			_next.append_array([hero.facing, hero.mirrored, hero.reduced_motion, hero._gear_revision])
		elif renderer is MaquetteRenderer:
			var maquette: MaquetteRenderer = renderer
			_next.append_array([maquette.facing, maquette.mirrored, maquette.reduced_motion])
		elif is_instance_valid(renderer):
			_next.append(renderer.get("facing"))
			_next.append(renderer.get("mirrored"))
			_next.append(renderer.get("reduced_motion"))
			if renderer.has_method("set_gear"): _next.append(renderer.get("_gear_revision"))
		var index: int = 0
		while index < _nodes.size():
			_authored_mesh = _authored[index] != 0
			if _sample_node(_nodes[index]): index += 1
			else: index = _subtree_ends[index]
		if _next != values:
			var previous: Array = values
			values = _next
			_next = previous
			revision += 1

	# Reuse the render gate's authored input declaration for unshaded private
	# canvases. Custom paint still needs the general-purpose shader inspector.
	func refresh_if_changed(view: SubViewport, renderer: Variant) -> void:
		var gate: RefCounted
		if renderer is HeroRenderer: gate = (renderer as HeroRenderer)._render_gate
		elif renderer is MaquetteRenderer: gate = (renderer as MaquetteRenderer)._render_gate
		var current: Array = gate.raster_inputs() if gate != null else []
		if not current.is_empty():
			time_shader = null
			if not _using_authored_inputs or values != current:
				values = current
				revision += 1
			_using_authored_inputs = true
			return
		_using_authored_inputs = false
		refresh(view, renderer)

	func _put_collection(value: Variant) -> void:
		# Retained stamps must own mutable geometry (including the packed
		# index arrays nested in Polygon2D.polygons) before a rig edits it.
		# Keep the previous owned copy when the contents are still equal.
		var index: int = _next.size()
		if index < values.size():
			var previous: Variant = values[index]
			if typeof(previous) == typeof(value) and previous == value:
				_next.append(previous)
				return
		if value is Array or value is Dictionary: _next.append(value.duplicate(true))
		else: _next.append(value.duplicate())

	func _index_tree(node: Node, authored: bool, parent_index: int = -1) -> void:
		var index: int = _nodes.size()
		_nodes.append(node)
		_ancestry.append(parent_index)
		_subtree_ends.append(0)
		_authored.append(int(authored))
		if not node.child_order_changed.is_connected(_invalidate_tree):
			node.child_order_changed.connect(_invalidate_tree)
		for child: Node in node.get_children(): _index_tree(child, authored or node is CutoutRig, index)
		_subtree_ends[index] = _nodes.size()

	func _invalidate_tree() -> void:
		_tree_dirty = true

	func _sample_node(node: Node) -> bool:
		_next.append(node.get_instance_id())
		if node is CanvasItem:
			var item := node as CanvasItem
			_next.append(item.visible)
			if not item.visible: return false
			# A local or descendant shader can use inherited COLOR.rgb to
			# determine coverage. Keep the whole chain in raster order.
			_next.append_array([item.modulate, item.self_modulate, item.get_transform(), item.top_level, item.z_index,
				item.z_as_relative, item.show_behind_parent, item.y_sort_enabled, item.clip_children,
				item.light_mask, item.visibility_layer, item.texture_filter, item.texture_repeat])
			var inherited: bool = item.use_parent_material
			var material: Material = Coverage.material_for(item) if inherited else item.material
			_next.append(material)
			if material != null: _material(material, item)
			_next.append(inherited)
			if node is Sprite2D:
				var sprite := node as Sprite2D
				_texture(sprite.texture)
				_next.append_array([sprite.centered, sprite.offset, sprite.region_enabled, sprite.region_rect,
					sprite.region_filter_clip_enabled, sprite.hframes, sprite.vframes, sprite.frame,
					sprite.flip_h, sprite.flip_v])
			elif node is Polygon2D:
				var mesh := node as Polygon2D
				_texture(mesh.texture)
				_mesh_paint(mesh)
				_next.append_array([mesh.skeleton, mesh.color, mesh.offset, mesh.texture_offset,
					mesh.texture_rotation, mesh.texture_scale, mesh.antialiased, mesh.invert_enabled,
					mesh.invert_border, mesh.internal_vertex_count])
				_skinning(mesh)
			elif node is Bone2D:
				_next.append(node.rest)
			elif node is CanvasModulate:
				_next.append(node.color)
		elif node is CanvasLayer:
			_next.append_array([node.layer, node.visible, node.transform, node.custom_viewport,
				node.follow_viewport_enabled, node.follow_viewport_scale])
		return true

	func _mesh_paint(mesh: Polygon2D) -> void:
		var faces: Array = mesh.polygons
		if not _authored_mesh:
			_next.append_array([mesh.polygon, mesh.uv, mesh.vertex_colors])
			_put_collection(faces)
			return
		# CanvasItem.draw publishes Polygon2D's paint commands after a
		# geometry setter queues redraw. A held mesh keeps its owned
		# snapshot. An unknown mesh uses the direct value snapshot path.
		var id: int = mesh.get_instance_id()
		var cached: MeshPaint = _authored_meshes.get(id)
		if cached == null:
			cached = MeshPaint.new()
			mesh.draw.connect(cached.invalidate)
			mesh.tree_exiting.connect(_forget_mesh.bind(id), CONNECT_ONE_SHOT)
			_authored_meshes[id] = cached
		if cached.dirty or not is_same(cached.faces, faces):
			var snapshot: Array = [mesh.polygon, mesh.uv, mesh.vertex_colors, faces]
			for index: int in mesh.get_bone_count(): snapshot.append(mesh.get_bone_weights(index))
			if cached.geometry != snapshot:
				snapshot[3] = faces.duplicate(true)
				cached.geometry = snapshot
			cached.faces = faces
			cached.dirty = false
		_next.append(cached.geometry)

	func _forget_mesh(id: int) -> void:
		_authored_meshes.erase(id)

	func _skinning(mesh: Polygon2D) -> void:
		var count: int = mesh.get_bone_count()
		_next.append(count)
		if count == 0: return
		var skeleton: Skeleton2D = mesh.get_node_or_null(mesh.skeleton) if not mesh.skeleton.is_empty() else null
		_next.append(skeleton.get_instance_id() if skeleton != null else 0)
		if skeleton != null: _next.append(skeleton.global_transform)
		for index: int in count:
			var path: NodePath = mesh.get_bone_path(index)
			_next.append(path)
			if not _authored_mesh: _next.append(mesh.get_bone_weights(index))
			var bone: Bone2D = skeleton.get_node_or_null(path) if skeleton != null else null
			var id: int = bone.get_instance_id() if bone != null else 0
			_next.append(id)
			if bone == null or _bone_epochs.get(id, -1) == _epoch: continue
			_bone_epochs[id] = _epoch
			# Skinning consumes the skeleton's poses even when the bone's
			# CanvasItem and its children are hidden.
			_next.append(bone.global_transform)
			_next.append(bone.get_skeleton_rest())

	func _material(material: Material, item: CanvasItem) -> void:
		if material is CanvasItemMaterial:
			_next.append(material.blend_mode)
			_next.append(material.light_mode)
			_next.append(material.particles_animation)
			_next.append(material.particles_anim_h_frames)
			_next.append(material.particles_anim_v_frames)
			_next.append(material.particles_anim_loop)
		if not material is ShaderMaterial: return
		var shader: Shader = material.shader
		_next.append(shader)
		if shader == null: return
		var state: Coverage = shader_inputs(shader)
		_next.append(state.revision)
		for name: StringName in state.coverage:
			if state.parameters[name][0] == "global":
				# Runtime shader globals cannot be read back outside the editor.
				_next.append(_epoch)
				continue
			var value: Variant = state.value(material, item, name)
			var lanes: int = state.coverage[name]
			if value is Color and lanes != Coverage.ALL:
				for index: int in 4:
					if lanes & (1 << index): _next.append(value[index])
			elif value is Vector2 or value is Vector3 or value is Vector4:
				var components: int = 2 if value is Vector2 else (3 if value is Vector3 else 4)
				for index: int in components:
					if lanes & (1 << index): _next.append(value[index])
			else:
				_shader_value(value)

	static func find_time_coverage(view: SubViewport) -> Shader:
		return SourceMaterials.for_view(view).timed_shader()

	static func warn_time_coverage(view: SubViewport, shader: Shader) -> void:
		var warned: Dictionary = view.get_meta(&"_rim_time_shader_warnings", {})
		var id: int = shader.get_instance_id()
		if warned.has(id): return
		warned[id] = true
		view.set_meta(&"_rim_time_shader_warnings", warned)
		var label: String = shader.resource_path if not shader.resource_path.is_empty() else shader.resource_name
		if label.is_empty(): label = "inline Shader %d" % id
		var source_name: String = str(view.get_path()) if view.is_inside_tree() else str(view.name)
		push_warning("Rim holes disabled for %s because coverage reads TIME (%s)." % [source_name, label])

	func shader_inputs(shader: Shader) -> Coverage:
		var id: int = shader.get_instance_id()
		var state: Coverage = _shaders.get(id)
		if state == null:
			state = Coverage.for_shader(shader)
			_shaders[id] = state
		else:
			state.refresh(shader)
		return state

	func _shader_value(value: Variant) -> void:
		if value is Texture2D: _texture(value)
		elif value is Array:
			_next.append(value.size())
			for item: Variant in value: _shader_value(item)
		else:
			var type: int = typeof(value)
			if type == TYPE_DICTIONARY or (type >= TYPE_PACKED_BYTE_ARRAY and type <= TYPE_PACKED_VECTOR4_ARRAY):
				_put_collection(value)
			else:
				_next.append(value)

	func _texture(texture: Texture2D) -> void:
		_next.append(texture)
		if texture == null: return
		var id: int = texture.get_instance_id()
		if not _textures.has(id):
			_textures[id] = 0
			texture.changed.connect(_texture_changed.bind(id))
		_next.append(_textures[id])
		if texture is AtlasTexture:
			_next.append(texture.region)
			_next.append(texture.margin)
			_next.append(texture.filter_clip)
			_texture(texture.atlas)

	func _texture_changed(id: int) -> void:
		_textures[id] += 1

# Both rim materials use the same mask job for a given body/frame.
class HoleMasks extends Node:
	const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
	const Pixels = preload("res://scripts/maquette_cutout_runtime/pixel_presentation.gd")
	const MAX_STATIC_MASKS := 64
	# These continuous idle rigs repeat exact raster inputs within a loop.
	# Keep recent idle poses while other actors move. Let one-shot clips
	# continue writing to their single mutable output.
	const RECENT_IDLE_RENDERERS := [
		"res://scripts/crawler_cutout/renderer.gd",
		"res://scripts/stone_warden_cutout/renderer.gd",
		"res://scripts/vaeloryx_cutout/renderer.gd",
	]
	const RECENT_IDLE_PHASES := 28
	const RECENT_IDLE_TEXELS := 24 * 1024 * 1024
	const SPARE_R8_TEXELS := 2 * 1024 * 1024
	const THREAD_SETTING := "rendering/driver/threads/thread_model"
	const SAFE_THREAD_MODEL := 1
	const TRACE_ENV := "LABYRINTH_FEL43_TRACE"

	signal time_coverage_changed

	static var _thread_checked: bool = false
	static var _safe_thread: bool = false

	class Phase extends RefCounted:
		var key: Array
		var raster: Array

	class Region extends RefCounted:
		var key: Array
		var live: bool
		var view: WeakRef
		var renderer: WeakRef
		var inputs: RasterInputs
		var seen: int = -1
		var selected: int = -1
		var drawn_revision: int = -1
		var phase_revision: int = -1
		var phase_key: Array
		var phases: Array[Phase]
		var phase_capacity: int = 0
		var recent_idle: bool = false
		var result: Texture2D
		var result_job: Dictionary
		var software_texture: ImageTexture
		var texture_revision: int = 0
		var timed: bool = false

		func texture_changed() -> void:
			texture_revision += 1

	class ViewportState extends RefCounted:
		var view: WeakRef
		var mode: RenderingServer.ViewportUpdateMode
		var size: Vector2i
		var entered_at_frame: int

		func _init(node: Viewport) -> void:
			view = weakref(node)

		func invalidate_size() -> void:
			size = Vector2i.ZERO

	class Mask extends RefCounted:
		var texture: Texture2D
		var revision: int = -1
		var touched: int = -1
		var source: Region
		var job: Dictionary = {}
		var recent_idle: bool = false

	class DrawTrace extends RefCounted:
		const PERIOD_USEC := 1_000_000
		var since: int
		var frames: int
		var forced_draws: int
		var views_drawn: int
		var force_draw_usec: int
		var max_usec: int
		var computes: int
		var live_requests: int
		var visible_live: int
		var sync_origin: int
		var async_origin: int

		func begin(combat: bool) -> void:
			if not combat:
				if since != 0: _reset(0)
				return
			if since == 0: _reset(Time.get_ticks_usec())
			frames += 1

		func draw(started: int, views: int) -> void:
			var elapsed: int = Time.get_ticks_usec() - started
			forced_draws += 1
			views_drawn += views
			force_draw_usec += elapsed
			max_usec = maxi(max_usec, elapsed)

		func report() -> void:
			if since == 0: return
			var now: int = Time.get_ticks_usec()
			if now - since < PERIOD_USEC: return
			print(("FEL43 TRACE frames=%d forced_draws=%d views_drawn=%d force_draw_usec=%d " +
				"max_usec=%d computes=%d live_requests=%d visible_live=%d gpu_reads=%d async_reads=%d") %
				[frames, forced_draws, views_drawn, force_draw_usec, max_usec, computes, live_requests, visible_live,
					Alpha.SourceImages.gpu_reads - sync_origin, Alpha.SourceImages.async_reads - async_origin])
			_reset(now)

		func _reset(started: int) -> void:
			since = started
			frames = 0
			forced_draws = 0
			views_drawn = 0
			force_draw_usec = 0
			max_usec = 0
			computes = 0
			live_requests = 0
			visible_live = 0
			sync_origin = Alpha.SourceImages.gpu_reads
			async_origin = Alpha.SourceImages.async_reads

	var builds: int = 0
	var _rims: Dictionary = {}
	var _regions: Dictionary = {}
	var _masks: Dictionary = {}
	var _live_draws: Dictionary = {}
	var _drawn_sources: Dictionary = {}
	var _draw_displays: Dictionary = {}
	var _viewports: Dictionary = {}
	var _suspended_modes: Dictionary = {}
	var _static_used: Dictionary = {}
	var _erase: Array = []
	var _deferred_retired: Array[Texture2DRD]
	var _bound_masks: Dictionary = {}
	var _new_bindings: Array[Dictionary]
	var _recyclable_sizes: Dictionary = {}
	var _spare_r8: Dictionary = {}
	var _debug_unpooled: Array[WeakRef]
	var _spare_texels: int
	var _pass := Alpha.RimHolePass.new()
	var _gpu: bool
	var _headless: bool
	var _raster: Alpha.ActionRaster
	var _frame: int = 0
	var _serial: int = 0
	var _static_count: int = 0
	var _recent_idle_texels: int = 0
	var _batch: Alpha.RimHolePass.Batch
	var _time_dirty: bool = false
	var _trace: DrawTrace
	var trace_combat: Callable
	var allow_preparation: Callable
	var software_proof: bool = false
	var stepped_builds: int = 0

	func _ready() -> void:
		name = "RimHoleMasks"
		_headless = DisplayServer.get_name() == "headless"
		if OS.get_environment(TRACE_ENV) == "1": _trace = DrawTrace.new()
		var has_rd: bool = _has_rendering_device()
		if not _thread_checked:
			_thread_checked = true
			var setting: Variant = ProjectSettings.get_setting_with_override(THREAD_SETTING)
			var model: int = SAFE_THREAD_MODEL if setting == null else int(setting)
			var inline_draw: bool = RenderingServer.is_on_render_thread()
			_safe_thread = model == SAFE_THREAD_MODEL and inline_draw
			print("RIM HOLES thread_model=%d render_thread_inline=%s backend=%s" %
				[model, inline_draw, "compute" if _safe_thread and has_rd else "software"])
		_gpu = _safe_thread and has_rd
		if _gpu:
			var tree: SceneTree = get_tree()
			_track_viewport(tree.root)
			for node: Node in tree.root.find_children("*", "Viewport", true, false):
				_track_viewport(node)
			tree.node_added.connect(_track_viewport)
			tree.node_removed.connect(_untrack_viewport)
		RenderingServer.frame_pre_draw.connect(sample)

	func _has_rendering_device() -> bool:
		return RenderingServer.get_rendering_device() != null

	func _exit_tree() -> void:
		RenderingServer.frame_pre_draw.disconnect(sample)
		for id: int in _rims: _set_mask(_rims[id], null)
		if _gpu:
			get_tree().node_added.disconnect(_track_viewport)
			get_tree().node_removed.disconnect(_untrack_viewport)
			_viewports.clear()
			var pass_to_release: Alpha.RimHolePass = _pass
			RenderingServer.call_on_render_thread(func() -> void: pass_to_release.release())

	func bind(rim: Sprite2D, draw: Dictionary) -> void:
		var texture: Texture2D = draw["texture"]
		var rect := Rect2i(Vector2i.ZERO, Vector2i(texture.get_size()))
		if texture is AtlasTexture:
			var atlas: AtlasTexture = texture
			texture = atlas.atlas
			var lower := Vector2i(atlas.region.position.round())
			var upper := Vector2i(atlas.region.end.round())
			rect = Rect2i(lower, upper - lower)
		var id: int = rim.get_instance_id()
		var binding: Variant = _rims.get(id)
		if binding != null:
			var current: Region = binding["source"]
			if current.key[0] == texture and current.key[1] == rect: return
		var key: Array = [texture, rect]
		var source: Region = _regions.get(key)
		if source == null:
			source = Region.new()
			source.key = key
			source.live = texture is ViewportTexture
			var renderer: Variant = draw.get("renderer")
			if is_instance_valid(renderer):
				var view: SubViewport = Alpha.ActorInputs.view(renderer)
				source.view = weakref(view) if is_instance_valid(view) else null
				source.renderer = weakref(renderer)
			if source.live:
				source.inputs = RasterInputs.new()
				source.phase_capacity = stepped_capacity(renderer)
				var script: Script = renderer.get_script() if is_instance_valid(renderer) else null
				source.recent_idle = script != null and RECENT_IDLE_RENDERERS.has(script.resource_path)
			else: texture.changed.connect(source.texture_changed)
			_regions[key] = source
		if not source.live and not _static_used.has(texture): _static_used[texture] = -1
		if binding == null:
			_rims[id] = {"sprite": weakref(rim), "source": source, "material": weakref(rim.material), "mask": null}
		else:
			binding["source"] = source

	func clear_static() -> void:
		for key: Array in _masks:
			if not (_masks[key] as Mask).source.live: _erase.append(key)
		for key: Array in _erase: _retire_mask(key)
		_erase.clear()
		_static_used.clear()

	func sample() -> void:
		if _trace != null: _trace.begin(trace_combat.is_valid() and trace_combat.call())
		_frame += 1
		for id: int in _rims:
			var binding: Dictionary = _rims[id]
			var rim: Sprite2D = binding["sprite"].get_ref()
			if not is_instance_valid(rim) or rim.is_queued_for_deletion():
				_set_mask(binding, null)
				_erase.append(id)
				continue
			var material: ShaderMaterial = rim.material
			if _bound_material(binding) != material:
				_set_mask(binding, null)
				binding["material"] = weakref(material)
			if material == null: continue
			var source: Region = binding["source"]
			var view: SubViewport = source.view.get_ref() if source.view != null else null
			if source.live and source.view != null and view == null:
				_set_mask(binding, null)
				_erase.append(id)
				continue
			source.seen = _frame
			if not _uses_holes(rim, material, source, view):
				_set_mask(binding, null)
				continue
			if not source.live: _static_used[source.key[0]] = _frame
			var region: Rect2i = source.key[1]
			if not region.has_area() or region.size.x > Alpha.RimHolePass.MAX_SIDE or region.size.y > Alpha.RimHolePass.MAX_SIDE:
				_set_mask(binding, null)
				continue
			if source.selected != _frame:
				source.result = _select_mask(source, view)
				source.selected = _frame
			if not _headless or software_proof:
				var output := source.result as Texture2DRD
				if output != null and source.result_job.get("completed_revision", -1) < 0:
					# First writes run on the inline render thread. A spare
					# may still contain its prior owner's mask until then.
					_new_bindings.append({"binding": binding, "mask": output, "job": source.result_job})
				else:
					_set_mask(binding, source.result)
		for id: int in _erase: _rims.erase(id)
		_erase.clear()
		_collect_unused()
		_queue_unbound_retirements()
		_flush()
		for pending: Dictionary in _new_bindings:
			var ready: bool = pending["job"].get("completed_revision", -1) >= 0
			_set_mask(pending["binding"], pending["mask"] if ready else null)
		_new_bindings.clear()
		if _trace != null: _trace.report()
		if _time_dirty:
			_time_dirty = false
			time_coverage_changed.emit()

	func _uses_holes(rim: Sprite2D, material: ShaderMaterial, source: Region, view: SubViewport) -> bool:
		if not rim.is_visible_in_tree() or rim.self_modulate.a <= 0.0: return false
		var color: Color = material.get_shader_parameter("rim_color")
		if color.a <= 0.0: return false
		var over: Variant = material.get_shader_parameter("over_alpha")
		if over == null or color.a * rim.self_modulate.a > float(over): return true
		# The fill is independent of the hole texture. Only suppress the
		# residual when inherited modulation cannot lift it above over_alpha.
		var item: CanvasItem = rim
		while item != null:
			if item.modulate.a > 1.0: return true
			if item.top_level: break
			item = item.get_parent_item()
		# Do not remove an early draw that also supplied an atlas's raw input.
		return source.live and (view == null or not _known_ordinary_draw(view))

	static func _bound_material(binding: Dictionary) -> ShaderMaterial:
		var reference: WeakRef = binding["material"]
		return reference.get_ref() if reference != null else null

	func _set_mask(binding: Dictionary, texture: Texture2D) -> void:
		var previous: Texture2D = binding["mask"]
		if previous == texture: return
		var material: ShaderMaterial = _bound_material(binding)
		if material != null:
			material.set_shader_parameter("body_holes", texture)
			if (previous == null) != (texture == null):
				material.set_shader_parameter("body_rim", texture != null)
		if previous != null:
			var users: int = _bound_masks[previous] - 1
			if users == 0: _bound_masks.erase(previous)
			else: _bound_masks[previous] = users
		if texture != null: _bound_masks[texture] = _bound_masks.get(texture, 0) + 1
		binding["mask"] = texture

	func _queue_unbound_retirements() -> void:
		for index: int in range(_debug_unpooled.size() - 1, -1, -1):
			var retired: Texture2DRD = _debug_unpooled[index].get_ref()
			if retired != null:
				if retired.get_reference_count() > 2: continue
				_batch_for_write().retire(retired)
			_debug_unpooled.remove_at(index)
		# An evicted cache entry can still paint this frame. Retire only after
		# every managed material has switched or cleared its uniform.
		for index: int in range(_deferred_retired.size() - 1, -1, -1):
			var texture: Texture2DRD = _deferred_retired[index]
			if _bound_masks.has(texture): continue
			var size: Vector2i = _recyclable_sizes.get(texture, Vector2i.ZERO)
			_recyclable_sizes.erase(texture)
			if size != Vector2i.ZERO and _spare_texels + size.x * size.y <= SPARE_R8_TEXELS:
				if not _spare_r8.has(size): _spare_r8[size] = []
				_spare_r8[size].append(texture)
				_spare_texels += size.x * size.y
			else:
				_batch_for_write().retire(texture)
			_deferred_retired.remove_at(index)

	func _take_r8(size: Vector2i) -> Texture2DRD:
		if not _spare_r8.has(size): return Texture2DRD.new()
		var spares: Array = _spare_r8[size]
		var texture: Texture2DRD = spares.pop_back()
		if spares.is_empty(): _spare_r8.erase(size)
		_spare_texels -= size.x * size.y
		# The local reference and the render pass's output record are
		# expected. An external material may use any uniform name.
		if OS.is_debug_build() and is_inside_tree() and texture.get_reference_count() > 2:
			_debug_unpooled.append(weakref(texture))
			return Texture2DRD.new()
		return texture

	func _select_mask(source: Region, view: SubViewport) -> Texture2D:
		var renderer: Variant = source.renderer.get_ref() if source.renderer != null else null
		var key: Array = source.key
		var revision: int = source.texture_revision
		if source.live and view != null:
			source.inputs.refresh_if_changed(view, renderer)
			if source.selected != _frame - 1: source.drawn_revision = -1
			# A hidden rim can miss an intervening draw into its source.
			# Its previous unphased result no longer proves the live pose.
			if source.recent_idle and source.selected >= 0 and source.selected != _frame - 1:
				source.inputs.revision += 1
			var timed: bool = source.inputs.time_shader != null
			_time_dirty = _time_dirty or source.timed != timed
			source.timed = timed
			if timed:
				RasterInputs.warn_time_coverage(view, source.inputs.time_shader)
				return null
			revision = source.inputs.revision
		if _gpu and not _pass._prepared:
			RenderingServer.call_on_render_thread(_pass.prepare)
		var compute: bool = _gpu and not _pass._failed
		var cache_phases: bool = compute or (_headless and not software_proof)
		var stepped: bool = source.live and view != null and cache_phases and source.phase_capacity > 0 \
			and is_instance_valid(renderer) and renderer._shown_clip() == "idle"
		var recent_idle: bool = source.recent_idle and view != null and compute and is_instance_valid(renderer) \
			and renderer.clip == "idle" and not renderer.reduced_motion \
			and view.render_target_clear_mode == SubViewport.CLEAR_MODE_ALWAYS \
			and source.key[0] == view.get_texture() and _known_ordinary_draw(view)
		if stepped or recent_idle:
			key = _stepped_key(source, RECENT_IDLE_PHASES if recent_idle else source.phase_capacity)
			revision = 0
		if key != source.key and is_instance_valid(renderer) and "rigs" in renderer:
			_prepare_live_output(source)
		var mask: Mask = _masks.get(key)
		if mask == null:
			mask = _new_mask(source, compute, recent_idle)
			_masks[key] = mask
		_serial += 1
		mask.touched = _serial
		if compute:
			source.result_job = mask.job
			if mask.job["completed_revision"] == revision:
				if stepped and source.drawn_revision != source.inputs.revision and not _known_ordinary_draw(view):
					# Unlike a cache entry, the source viewport contains only
					# the last submitted pose. Refresh even if visibility or
					# an atlas consumes the texture before the ordinary draw.
					_request_source_draw(source, view)
				return mask.texture
			if mask.job["queued_revision"] == revision: return mask.texture
			mask.job["queued_revision"] = revision
			_batch_for_write().add_job(mask.job)
			if view != null: _request_source_draw(source, view)
		else:
			if mask.revision == revision: return mask.texture
			if not _headless or software_proof: mask.texture = _software_mask(source, view, renderer)
			mask.revision = revision
		builds += 1
		if stepped: stepped_builds += 1
		return mask.texture

	func _new_mask(source: Region, compute: bool, recent_idle: bool = false) -> Mask:
		var mask := Mask.new()
		mask.source = source
		mask.recent_idle = recent_idle
		var region: Rect2i = source.key[1]
		if recent_idle: _recent_idle_texels += region.get_area()
		if not source.live: _static_count += 1
		if compute:
			mask.texture = _take_r8(region.size)
			var texture: Texture2D = source.key[0]
			mask.job = {"source": texture.get_rid(), "source_ref": texture, "view": source.view,
				"region": region, "mask": mask.texture, "queued_revision": -1, "completed_revision": -1}
		return mask

	func _prepare_live_output(source: Region) -> void:
		if not _gpu or _pass._failed: return
		if allow_preparation.is_valid() and not allow_preparation.call(): return
		var mask: Mask = _masks.get(source.key)
		if mask != null and (mask.job.get("prepared", false) or mask.job["completed_revision"] >= 0): return
		var started: int = Time.get_ticks_usec()
		if Alpha.PreparationBudget.begin() == 0 or not Alpha.PreparationBudget.reserve_output(): return
		if mask == null:
			mask = _new_mask(source, true)
			_masks[source.key] = mask
		RenderingServer.call_on_render_thread(_pass.prepare_job.bind(mask.job))
		Alpha.PreparationBudget.finish(started)

	func _will_draw_normally(view: SubViewport) -> bool:
		# A phase match does not establish what is in the viewport now.
		# Only trust an unconditional draw. Visibility can be determined
		# before any board sprite samples a newly revealed texture.
		var mode := RenderingServer.viewport_get_update_mode(view.get_viewport_rid())
		return mode == RenderingServer.VIEWPORT_UPDATE_ONCE or mode == RenderingServer.VIEWPORT_UPDATE_ALWAYS

	func _known_ordinary_draw(view: SubViewport) -> bool:
		return _will_draw_normally(view) and _draws_before_atlases(view)

	func _draws_before_atlases(view: SubViewport) -> bool:
		if not view.is_inside_tree() or view.is_queued_for_deletion() or SourceMaterials.for_view(view).display() != null: return false
		var source: ViewportState = _viewports.get(view.get_viewport_rid())
		if source == null or view.get_parent() == null: return false
		var parent: Viewport = view.get_parent().get_viewport()
		# The group is populated before tree-entered callbacks. An atlas
		# can be active there before node_added has registered its order.
		for node: Node in get_tree().get_nodes_in_group(BodyAtlas.GROUP):
			var atlas := node as BodyAtlas
			if atlas == null or atlas.get_parent() == null or not atlas.has_known_inputs(): return false
			var target: ViewportState = _viewports.get(atlas.get_viewport_rid())
			if target == null: return false
			if not atlas.samples_view(view): continue
			# Only different observed frames establish order: node_added
			# within one frame can be inverted by tree-entered callbacks.
			if source.entered_at_frame >= target.entered_at_frame or atlas.get_parent().get_viewport() != parent:
				return false
		return true

	static func stepped_capacity(renderer: Node) -> int:
		if not is_instance_valid(renderer) or not renderer.has_method("seed_idle_phase"): return 0
		var seconds: float = renderer.motion_data()["clips"]["idle"]["seconds"]
		return ceili(seconds * Pixels.LOOP_FPS)

	func _stepped_key(source: Region, capacity: int) -> Array:
		var revision: int = source.inputs.revision
		if source.phase_revision == revision and _masks.has(source.phase_key): return source.phase_key
		var values: Array = source.inputs.values
		source.phase_revision = revision
		for index: int in range(source.phases.size() - 1, -1, -1):
			var phase: Phase = source.phases[index]
			if phase.raster != values: continue
			for shift: int in range(index + 1, source.phases.size()):
				source.phases[shift - 1] = source.phases[shift]
			source.phases[-1] = phase
			source.phase_key = phase.key
			return phase.key
		var phase := Phase.new()
		# Equality above uses the full stamp. The cache index uses the unique
		# selection serial so collecting entries never hashes their rasters.
		phase.key = [source.key[0], source.key[1], _serial]
		phase.raster = values.duplicate()
		source.phases.append(phase)
		if source.phases.size() > capacity: _retire_mask(source.phases.pop_front().key)
		source.phase_key = phase.key
		return phase.key

	func _collect_unused() -> void:
		for key: Array in _masks:
			var source: Region = (_masks[key] as Mask).source
			if source.live and source.seen == _frame: continue
			if not source.live and int(_static_used.get(key[0], -1)) == _frame: continue
			_erase.append(key)
		for key: Array in _erase: _retire_mask(key)
		_erase.clear()
		for key: Array in _regions:
			var source: Region = _regions[key]
			if source.seen == _frame: continue
			if not source.live and int(_static_used.get(key[0], -1)) == _frame: continue
			_erase.append(key)
		for key: Array in _erase: _regions.erase(key)
		_erase.clear()
		for texture: Texture2D in _static_used:
			if _static_used[texture] != _frame: _erase.append(texture)
		for texture: Texture2D in _erase: _static_used.erase(texture)
		_erase.clear()
		while _static_count > MAX_STATIC_MASKS:
			_retire_oldest(false)
		while _recent_idle_texels > RECENT_IDLE_TEXELS:
			_retire_oldest(true)

	func _retire_oldest(recent_idle: bool) -> void:
		var oldest: Array
		var age: int = _serial + 1
		for key: Array in _masks:
			var mask: Mask = _masks[key]
			if (mask.recent_idle if recent_idle else not mask.source.live) and mask.touched < age:
				oldest = key
				age = mask.touched
		if recent_idle:
			var source: Region = (_masks[oldest] as Mask).source
			for phase: Phase in source.phases:
				if phase.key != oldest: continue
				source.phases.erase(phase)
				break
		_retire_mask(oldest)

	func _retire_mask(key: Array) -> void:
		var mask: Mask = _masks.get(key)
		if mask == null: return
		if mask.source.result == mask.texture:
			mask.source.result = null
			if mask.source.result_job == mask.job: mask.source.result_job = {}
		if not mask.source.live: _static_count -= 1
		if mask.recent_idle: _recent_idle_texels -= (mask.source.key[1] as Rect2i).get_area()
		if mask.texture is Texture2DRD:
			# Only completed phase outputs can enter the same-size spare pool.
			if key.size() > mask.source.key.size() and mask.job.get("completed_revision", -1) >= 0:
				_recyclable_sizes[mask.texture] = (mask.source.key[1] as Rect2i).size
			_deferred_retired.append(mask.texture)
		_masks.erase(key)

	func _batch_for_write() -> Alpha.RimHolePass.Batch:
		if _batch == null: _batch = _pass.acquire_batch()
		return _batch

	func _flush() -> void:
		if not _live_draws.is_empty(): _draw_live_inputs()
		if _batch == null: return
		if _trace != null and _trace.since != 0: _trace.computes += _batch.job_count
		RenderingServer.call_on_render_thread(_batch.dispatch)
		_batch = null

	func _request_source_draw(source: Region, view: SubViewport) -> void:
		_drawn_sources[source] = source.inputs.revision
		_request_live_draw(view)

	func _request_live_draw(view: SubViewport) -> void:
		if _trace != null and _trace.since != 0:
			_trace.live_requests += 1
			_trace.visible_live += int(_has_visible_rim(view))
		var rid: RID = view.get_viewport_rid()
		_queue_live_view(view, rid)
		var display: SubViewport = SourceMaterials.for_view(view).display()
		if display != null:
			var display_rid: RID = display.get_viewport_rid()
			_queue_live_view(display, display_rid)
			_draw_displays[rid] = display_rid

	func _has_visible_rim(view: SubViewport) -> bool:
		for binding: Dictionary in _rims.values():
			var source: Region = binding["source"]
			if source.view == null or source.view.get_ref() != view: continue
			var rim: Sprite2D = binding["sprite"].get_ref()
			if not is_instance_valid(rim) or rim.is_queued_for_deletion() or not rim.is_visible_in_tree(): continue
			var ink := rim.material as ShaderMaterial
			if ink == null: continue
			var color: Color = ink.get_shader_parameter("rim_color")
			var over: Variant = ink.get_shader_parameter("over_alpha")
			if color.a * rim.self_modulate.a <= (float(over) if over != null else 0.0): continue
			if rim.get_viewport_rect().intersects(rim.get_global_transform_with_canvas() * rim.get_rect()): return true
		return false

	func _queue_live_view(view: SubViewport, rid: RID) -> void:
		var state: ViewportState = _viewports.get(rid)
		if state == null: state = ViewportState.new(view)
		_live_draws[rid] = state

	static func body_display(view: SubViewport) -> SubViewport:
		var parent: Node = view.get_parent()
		if parent == null: return null
		var display := parent.get_node_or_null("DragonBodyFxDisplay") as SubViewport
		if is_instance_valid(display) and display.get("body") == view and display.get("particles").is_valid(): return display
		return null

	func _track_viewport(node: Node) -> void:
		if not node is Viewport: return
		var rid: RID = node.get_viewport_rid()
		if _viewports.has(rid): return
		var state := ViewportState.new(node)
		state.entered_at_frame = _frame
		if node is SubViewport: node.size_changed.connect(state.invalidate_size)
		_viewports[rid] = state

	func _untrack_viewport(node: Node) -> void:
		if not node is Viewport: return
		var rid: RID = node.get_viewport_rid()
		var state: ViewportState = _viewports.get(rid)
		if state == null: return
		if node is SubViewport: node.size_changed.disconnect(state.invalidate_size)
		_viewports.erase(rid)

	func _discard_undrawn_jobs(skipped: Array) -> void:
		if _batch == null: return
		var count: int = _batch.job_count
		var kept: int = 0
		for index: int in count:
			var job: Dictionary = _batch.jobs[index]
			var source: WeakRef = job["view"]
			if source != null:
				var view: SubViewport = source.get_ref()
				var rid: RID = view.get_viewport_rid() if view != null else RID()
				if view == null or skipped.has(rid) or skipped.has(_draw_displays.get(rid, RID())):
					job["queued_revision"] = -1
					continue
			_batch.jobs[kept] = job
			kept += 1
		for index: int in range(kept, count): _batch.jobs[index] = {}
		_batch.job_count = kept

	func _draw_live_inputs() -> void:
		# Dispatch from frame_pre_draw runs before the viewport render loop.
		# Draw the inputs offscreen first so compute and the visible board
		# draw both use the current pose. Leave other viewports' updates for
		# the ordinary draw, including one-shot HUD and atlas updates.
		if not _safe_thread:
			_live_draws.clear()
			_draw_displays.clear()
			_drawn_sources.clear()
			return
		for rid: RID in _live_draws:
			var state: ViewportState = _live_draws[rid]
			var target: SubViewport = state.view.get_ref()
			if target == null or not target.is_inside_tree():
				_erase.append(rid)
				continue
			# Retry an undersized observation. It may be a transient target
			# allocation before the scene emits its next size change.
			if state.size.x < 2 or state.size.y < 2: state.size = _live_target_size(target)
			if state.size.x < 2 or state.size.y < 2: _erase.append(rid)
		if not _erase.is_empty(): _discard_undrawn_jobs(_erase)
		for rid: RID in _erase: _live_draws.erase(rid)
		_erase.clear()
		if _live_draws.is_empty():
			_draw_displays.clear()
			_drawn_sources.clear()
			return
		for view: RID in _viewports:
			if _live_draws.has(view): continue
			var mode := RenderingServer.viewport_get_update_mode(view)
			if mode == RenderingServer.VIEWPORT_UPDATE_DISABLED: continue
			var state: ViewportState = _viewports[view]
			state.mode = mode
			_suspended_modes[view] = state
			RenderingServer.viewport_set_update_mode(view, RenderingServer.VIEWPORT_UPDATE_DISABLED)
		for view: RID in _live_draws:
			var mode := RenderingServer.viewport_get_update_mode(view)
			if mode != RenderingServer.VIEWPORT_UPDATE_ONCE:
				var state: ViewportState = _live_draws[view]
				state.mode = mode
				_suspended_modes[view] = state
			RenderingServer.viewport_set_update_mode(view, RenderingServer.VIEWPORT_UPDATE_ONCE)
		# This draw has no presentation or elapsed time. Existing pre/post
		# draw observers run on the ordinary frame around it.
		var blocked: bool = RenderingServer.is_blocking_signals()
		RenderingServer.set_block_signals(true)
		var trace_started: int = Time.get_ticks_usec() if _trace != null and _trace.since != 0 else 0
		RenderingServer.force_draw(false, 0.0)
		if trace_started != 0: _trace.draw(trace_started, _live_draws.size())
		RenderingServer.set_block_signals(blocked)
		for source: Region in _drawn_sources:
			var target: SubViewport = source.view.get_ref()
			if target == null: continue
			var rid: RID = target.get_viewport_rid()
			if not _live_draws.has(rid): continue
			if _draw_displays.has(rid) and not _live_draws.has(_draw_displays[rid]): continue
			source.drawn_revision = _drawn_sources[source]
		_drawn_sources.clear()
		_draw_displays.clear()
		for rid: RID in _suspended_modes:
			var state: ViewportState = _suspended_modes[rid]
			var view: Viewport = state.view.get_ref()
			# Detaching unregisters the viewport but leaves its RID alive.
			if view != null:
				RenderingServer.viewport_set_update_mode(rid, state.mode)
		_suspended_modes.clear()
		_live_draws.clear()

	func _live_target_size(view: SubViewport) -> Vector2i:
		# SubViewport.size is clamped to two. The render target can still
		# be smaller if the server has resized it directly.
		var device: RenderingDevice = RenderingServer.get_rendering_device()
		if device != null:
			var texture: RID = RenderingServer.viewport_get_texture(view.get_viewport_rid())
			var rd_texture: RID = RenderingServer.texture_get_rd_texture(texture)
			if rd_texture.is_valid() and device.texture_is_valid(rd_texture):
				var format: RDTextureFormat = device.texture_get_format(rd_texture)
				return Vector2i(format.width, format.height)
		return view.size

	func _software_mask(source: Region, view: SubViewport, renderer: Variant) -> Texture2D:
		var region: Rect2i = source.key[1]
		var bits: PackedByteArray
		if source.live:
			if not is_instance_valid(renderer) or view == null: return null
			var rig: Node2D = Alpha.ActorInputs.rig(renderer)
			if not is_instance_valid(rig): return null
			if _raster == null:
				_raster = Alpha.ActionRaster.new()
				_raster.source_pixels = Alpha.cpu_texture_source
				_raster.single_quad = true
			_raster.shader_inputs = source.inputs.shader_inputs
			bits = _raster.capture(view, rig, 1.0)
		else:
			var image: Image = Alpha.cpu_texture_source(source.key[0])
			if image == null or image.is_empty(): return null
			bits = Alpha.solid_pixels(image, region)
		var holes: Image = Alpha.hole_image(bits, region.size)
		if source.software_texture == null:
			source.software_texture = ImageTexture.create_from_image(holes)
		else:
			source.software_texture.update(holes)
			if _headless:
				# The dummy backend keeps the initial image and ignores uploads.
				# Reflect the update in its CPU copy for the software witnesses.
				source.software_texture.get_image().copy_from(holes)
		return source.software_texture
