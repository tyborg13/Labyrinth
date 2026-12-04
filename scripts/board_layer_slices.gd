extends RefCounted

## Ordered retained slices, split only at original command boundaries. Clock
## invalidations visit animated slices; input invalidations rebuild the plan and
## repaint both kinds. Each child uses the original board methods and material,
## with identity local coordinates, so no texture baking or resampling occurs.
## Ambient and foreground have no independently static visible primitives: their
## buffers/transforms/motes move together. Keep each as one animated slice. HUD
## chip paint below mirrors Badges._draw_chip with only its halo omitted; use
## that renderer's constants and keep both command sequences aligned.
const Badges = preload("res://scripts/intent_badges.gd")
const Threats = preload("res://scripts/threat_tiles.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Forecast = preload("res://scripts/combat_hud_forecast.gd")
const HudRetention = preload("res://scripts/board_hud_retention.gd")
const STATE_FIELDS: Array = [
	"combat_state", "move_tiles", "attack_tiles", "selected_tile", "status_label",
	"status_detail", "exit_tiles", "exit_icon_ids", "presentation", "_hover_tile", "_controller_focus_tile",
	"_navigation_zoom", "_navigation_pan", "_navigation_uses_default_zoom", "_navigation_content_signature",
	"_floor_variant_by_tile", "_moss_tiles_by_surface", "_board_layout_signature", "_board_visual_framing_signature",
	"_board_layout_cache_visual_top_offset",
	"_floor_variant_signature", "_moss_signature", "_damage_preview_cache",
	"_visible_units_cache", "_units_by_draw_tile_cache", "_scene_props_by_tile", "_terrain_by_tile", "_loot_by_tile",
	"_traps_by_tile", "_campfire_scene_props_cache", "_grid_tile_ids_cache",
	"_ability_tiles_cache", "_move_tiles_lookup_cache", "_attack_tiles_lookup_cache",
	"_focus_tiles_lookup_cache", "_objective_exit_tiles_lookup_cache",
	"_projected_attack_tiles_lookup_cache", "_summon_tiles_lookup_cache", "_projected_destination_tiles_lookup_cache",
	"_ability_tiles_lookup_cache",
	"_ambient_element_id_cache", "_equipment_pickup_beacon_cache",
	"_preview_unit_pulse_cache", "_submission_cache_valid", "_idle_elapsed",
	"_umbra_return_start_by_tile", "_foreground_obstruction_entries_cache", "_foreground_obstruction_geometry_inputs", "_hud_health_rects_cache",
	"_terrain_health_bar_sources",
	"_hud_layout_entries_cache", "_rest_threat_tile_alphas", "_rule_threat_tiles", "_floor_threat_coverage", "_marker_threat_coverage"
]

var canvases: Array[Control]
var _animated: Array[bool]
var _initialized: bool = false
var _retained_plan_canvases: Dictionary = {}

# Only operations whose inputs are the literal command arguments qualify. Other
# callbacks can read late-bound state, shared resources or the presentation clock.
static func literal_paint(operations: Array, fixed_projection: bool = false) -> bool:
	for operation: Array in operations:
		if fixed_projection and operation[0] == "_draw_tile_ring": continue
		if operation[0] not in ["draw_colored_polygon", "draw_polyline", "draw_line"]: return false
	return true

func _set_plan_ops(layer: Control, canvas: Control, operations: Array, created: bool = false) -> bool:
	var previous: Array = canvas.get("_render_slice_ops")
	canvas.set("_render_slice_ops", operations)
	if layer._render_layer_kind == "hud" and HudRetention.enabled(layer): return false
	if created or not _initialized or layer._board_redraw_baseline(): return true
	if layer._render_layer_kind not in ["overlays", "scene_tile"]: return true
	if previous != operations: return true
	var owner: Control = layer._render_instrumentation_owner
	# Passive hover validates the projection. An unchanged ring consumes only
	# that projection and its arguments, even when its slice alpha changes.
	var fixed_projection: bool = layer._render_layer_kind == "overlays" and is_instance_valid(owner) and owner._submitting_focus_delta
	return not literal_paint(operations, fixed_projection)

static func supports(kind: String) -> bool:
	return kind in ["ambient", "overlays", "foreground", "hud"]

func invalidate(layer: Control, clock_only: bool, reuse_plan: bool = false) -> void:
	var rebuilt: bool = not _initialized or (not clock_only and not reuse_plan)
	if rebuilt:
		_retained_plan_canvases.clear()
		_rebuild(layer)
	elif reuse_plan and not clock_only:
		layer.queue_redraw()
	var trace: RefCounted = layer.get("_board_redraw_trace")
	if layer._render_layer_kind == "hud" and HudRetention.enabled(layer):
		var aim: RefCounted = layer.get("_render_instrumentation_owner").get("_aim_focus")
		if rebuilt: aim.sync_hud_source(layer)
		for index: int in range(canvases.size()):
			if not rebuilt and not _animated[index]: continue
			var canvas: Control = canvases[index]
			canvas._idle_elapsed = layer._idle_elapsed
			if trace != null: trace.inherit_reason(layer, canvas, clock_only)
			aim.sync_hud_source(canvas)
		_retained_plan_canvases.clear()
		return
	for index: int in range(canvases.size()):
		var canvas: Control = canvases[index]
		if rebuilt and _retained_plan_canvases.has(canvas): continue
		if not clock_only or _animated[index]:
			canvas.set("_idle_elapsed", layer.get("_idle_elapsed"))
			if trace != null: trace.inherit_reason(layer, canvas, clock_only)
			canvas.queue_redraw()
	_retained_plan_canvases.clear()

func _rebuild(layer: Control) -> void:
	# These two plans contain one argument-free animated callback. Input changes
	# reach their existing canvases through retained-state bindings; rebuilding
	# their operation/group arrays cannot change the plan or its paint order.
	var kind: String = str(layer.get("_render_layer_kind"))
	var has_state: bool = not (layer.get("combat_state") as Dictionary).is_empty()
	if _initialized and kind in ["ambient", "foreground"] and has_state == (not canvases.is_empty()):
		for canvas: Control in canvases:
			canvas.size = layer.size
			canvas.material = layer.material
			if not bool(canvas.get("_board_layout_cache_valid")):
				layer.call("_copy_resolved_board_layout_to", canvas)
		layer.queue_redraw()
		return
	var operations: Array = []
	layer.set("_slice_building", true)
	layer.set("_slice_operations", operations)
	if not (layer.get("combat_state") as Dictionary).is_empty():
		match str(layer.get("_render_layer_kind")):
			"ambient": operations.append(["_draw_ambient_render_layer", [], true])
			"foreground": operations.append(["_draw_foreground_render_layer", [], true])
			"overlays": layer.call("_draw_overlay_render_layer")
			"hud": _hud_operations(layer)
	layer.set("_slice_building", false)
	var groups: Array = []
	var animated: Array[bool]
	for operation: Array in operations:
		var on_clock: bool = bool(operation[2])
		if groups.is_empty() or animated.back() != on_clock:
			groups.append([])
			animated.append(on_clock)
		(groups.back() as Array).append(operation.slice(0, 2))
	# The original layer keeps the first static segment. Its public node identity,
	# direct queue_redraw path, draw counters and primary tooltip regions survive.
	var parent_ops: Array = []
	if not groups.is_empty() and not animated[0]:
		parent_ops = groups.pop_front()
		animated.pop_front()
	var repaint_parent: bool = _set_plan_ops(layer, layer, parent_ops)
	# Retain node identities on ordinary changes; discard only unused tail slots.
	if canvases.size() != groups.size():
		var owner: Control = layer.get("_render_instrumentation_owner") as Control
		if is_instance_valid(owner): owner.call("_invalidate_retained_slice_list")
	while canvases.size() > groups.size():
		var stale: Control = canvases.pop_back()
		layer.remove_child(stale)
		stale.queue_free()
	for index: int in range(groups.size()):
		var canvas: Control
		var created: bool = index >= canvases.size()
		if index < canvases.size():
			canvas = canvases[index]
		else:
			canvas = layer.get_script().new() as Control
			canvas.name = "RetainedSlice%d" % index
			canvas.set("_is_dynamic_render_layer", true)
			canvas.set("_is_layer_slice_canvas", true)
			canvas.set("_render_layer_kind", layer.get("_render_layer_kind"))
			canvas.set("_render_instrumentation_owner", layer.get("_render_instrumentation_owner"))
			canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
			canvas.focus_mode = Control.FOCUS_NONE
			# Set before entering the tree: _ready must never construct a board.
			canvas.set("_render_slice_ops", groups[index])
			# Observers bind to the original HUD node, including first-paint proof.
			canvas.connect("intent_callout_drawn", func(layout: Dictionary) -> void: layer.emit_signal("intent_callout_drawn", layout))
			layer.add_child(canvas)
			canvases.append(canvas)
		canvas.size = layer.size
		canvas.material = layer.material
		if not _set_plan_ops(layer, canvas, groups[index], created):
			_retained_plan_canvases[canvas] = true
		if created:
			# Existing slices already receive changed fields through the owner's
			# normal retained-state/asset binding path. Copy all bindings only once.
			for field: String in STATE_FIELDS:
				canvas.set(field, layer.get(field))
			var owner: Control = layer.get("_render_instrumentation_owner") as Control
			for field: String in owner.get("_retained_asset_bindings"):
				canvas.set(field, layer.get(field))
			for field: String in ["health_ghost_tracker", "status_pop_tracker", "_art_treatment", "_art_treatment_enabled"]:
				canvas.set(field, layer.get(field))
		for field: String in ["_hover_tile", "_controller_focus_tile", "_idle_elapsed", "_hud_health_rects_cache", "_hud_layout_entries_cache"]:
			canvas.set(field, layer.get(field))
		if created or not bool(canvas.get("_board_layout_cache_valid")):
			layer.call("_copy_resolved_board_layout_to", canvas)
	_animated = animated
	_initialized = true
	layer.set("_slice_operations", [])
	# Empty parent canvases need one clearing submission after a previous plan.
	if repaint_parent: layer.queue_redraw()

static func _hud_operations(board: Control) -> void:
	# Match the unsliced HUD without applying forecast values to body rosters.
	var units: Array[Dictionary]
	var owner: Control = board._render_instrumentation_owner
	var focus_delta: bool = is_instance_valid(owner) and owner._submitting_focus_delta
	for unit: Dictionary in board.call("_visible_units"):
		# Destination echoes participate in depth paint, with no HUD entry.
		if focus_delta and board._unit_is_preview_echo(unit): continue
		units.append(Forecast.unit(unit, board.presentation))
	board.call("_slice_op", "_draw_noctyrax_brazier_markers", [])
	var font: Font = board.get_theme_default_font()
	for entry: Dictionary in board.call("_health_bar_draw_entries", units):
		var unit: Dictionary = entry["unit"]
		var alpha: float = board.call("_health_bar_owner_alpha", unit)
		# Terrain's entry also paints its nonlethal damage band. Its owner can be
		# fully opaque while that band still samples the preview pulse clock.
		var terrain_pulse: bool = bool(entry["terrain"]) and not unit.has("destruction_progress") and not bool(board.presentation.get("reduced_motion", false)) and board.call("_damage_preview_shows_lost_hp", board.call("_terrain_damage_preview", unit))
		board.call("_slice_op", "_draw_health_bar_entry", [entry], (alpha > 0.0 and alpha < 1.0) or terrain_pulse)
		if font != null and not bool(entry["terrain"]) and not bool(unit.get("death_animation", false)):
			var preview: Dictionary = board.call("_unit_damage_preview", unit)
			if not board.call("_damage_preview_shows_lost_hp", preview): continue
			var health: Rect2 = board.get("_hud_health_rects_cache").get(str(unit.get("key", "")), Rect2())
			if health.size.x <= 0.0 or health.size.y <= 0.0: continue
			var rect: Rect2 = board.call("_health_bar_content_rect", unit, health)
			board.call("_slice_op", "_draw_health_damage_preview", [unit, rect, preview], not bool(board.presentation.get("reduced_motion", false)))
			board.call("_slice_op", "_draw_health_bar_text", [unit, rect, preview, font])
	board.call("_slice_op", "_draw_unit_hud_details", [units, font])
	board.call("_slice_op", "_draw_slice_hud_chips", [])
	var measured: Array[Dictionary] = Badges.layouts(board, board.presentation.get("threats_at_rest", {}).get("badges", []))
	board.call("_slice_op", "_draw_slice_intent_orders", [measured])
	for on_top: bool in [false, true]:
		for badge: Dictionary in measured:
			if bool(badge["above_everything"]) != on_top: continue
			if bool(badge.get("danger", false)):
				board.call("_slice_op", "_draw_slice_intent_halo", [badge], not bool(board.presentation.get("reduced_motion", false)))
			board.call("_slice_op", "_draw_slice_intent_chip", [badge])

# The aiming lift and occlusion window retain their creature-only geometry.
static func threat_paint(board: Control, tile: Vector2i, _sources: Dictionary, polygon: PackedVector2Array = PackedVector2Array(), targeting: bool = false) -> Dictionary:
	var coverage: Dictionary = board._floor_threat_coverage
	var keys: Array = coverage.get("owners", {}).get(tile, [])
	if keys.is_empty(): return {}
	var layered: Dictionary = coverage["layered_keys"]
	keys = keys.filter(func(key: String) -> bool: return not layered.has(key))
	if keys.is_empty(): return {}
	if polygon.is_empty(): polygon = board.call("_tile_polygon", tile)
	var paint: Dictionary = Threats.cached_geometry(board, coverage, tile, polygon).duplicate(false)
	var masks: Dictionary = paint["contours"].duplicate()
	for key: String in layered: masks.erase(key)
	paint["contours"] = masks
	var lob_centers: Dictionary = coverage["lob_centers"]
	paint["hero"] = bool(lob_centers[tile]) if lob_centers.has(tile) else tile == Threats.hero_tile(board.presentation, targeting)
	var alpha: float = 0.0
	var creature_owners: Array[String]
	for key: String in keys:
		creature_owners.append(key)
		alpha = maxf(alpha, paint["key_alphas"][key])
	paint["creature_owners"] = creature_owners
	paint["creature_alpha"] = alpha
	return paint

# The hero pulse stays on its existing overlay. Non-battlefield Snare
# pressure also keeps its old paint because it has no creature or rule owner.
static func threat_operations(board: Control, tile: Vector2i, polygon: PackedVector2Array, sources: Dictionary) -> void:
	if tile == board.get("_threat_lift_tile") or not board._rest_threat_tile_alphas.has(tile): return
	var coverage: Dictionary = board._floor_threat_coverage
	var lob: Dictionary = coverage.get("lob_centers", {})
	var hero: bool = lob.get(tile, tile == Threats.hero_tile(board.presentation))
	var legacy: Array[String]
	for key: String in coverage.get("owners", {}).get(tile, []):
		if not key.begins_with("enemy_") and not coverage["layered_keys"].has(key): legacy.append(key)
	if not hero and legacy.is_empty(): return
	var paint: Dictionary = threat_paint(board, tile, sources, polygon)
	if paint.is_empty(): return
	if hero:
		_threat_fill_operations(board, paint)
	elif not legacy.is_empty():
		var alpha: float = 0.0
		for key: String in legacy: alpha = maxf(alpha, paint["key_alphas"][key])
		board._threat_slice_keys.assign(legacy)
		_fill(board, paint, Palette.DANGER, alpha, Threats.FILL_ALPHA, false, true)
	for key: String in legacy:
		if paint["contours"].has(key): _threat_outline_operations(board, paint, key)

static func _threat_outline_operations(board: Control, paint: Dictionary, key: String) -> void:
	var owners: Array[String]
	owners.append(key)
	board._threat_slice_keys = owners
	for arguments: Array in paint["outline_ops"][key]:
		board.call("_slice_op", "draw_colored_polygon", arguments)

static func threat_window_operations(board: Control, paint: Dictionary) -> void:
	_threat_fill_operations(board, paint, not bool(paint["hero"]) or bool(board.presentation.get("reduced_motion", false)))
	for key: String in paint["contours"]:
		_threat_outline_operations(board, paint, key)
	board._threat_slice_keys.clear()

# The release marker's fill is lifted above the hover highlights.
static func lifted_threat_operations(board: Control, tile: Vector2i, polygon: PackedVector2Array, sources: Dictionary) -> void:
	var paint: Dictionary = _marker_paint(board, tile, polygon, sources)
	if paint.is_empty(): return
	_threat_fill_operations(board, paint)

static func _marker_paint(board: Control, tile: Vector2i, polygon: PackedVector2Array, sources: Dictionary) -> Dictionary:
	return sources["marker_paint"] if sources.has("marker_paint") else threat_paint(board, tile, {}, polygon, true)

static func _threat_fill_operations(board: Control, paint: Dictionary, include_hero: bool = true) -> void:
	board._threat_slice_keys.assign(paint["creature_owners"])
	_fill(board, paint, Palette.DANGER, paint["creature_alpha"], Threats.FILL_ALPHA, paint["hero"], include_hero)

static func _fill(board: Control, paint: Dictionary, color: Color, alpha: float, rest_alpha: float, pulse: bool, include_hero: bool) -> void:
	if pulse:
		if include_hero:
			board.call("_slice_op", "_draw_slice_threat_fill", [paint["inner"], alpha, color], not bool(board.presentation.get("reduced_motion", false)))
	else:
		board.call("_slice_op", "draw_colored_polygon", [paint["inner"], Color(color, rest_alpha * alpha)])

static func _threat_tag_operations(board: Control, tile: Vector2i, paint: Dictionary, sources: Dictionary) -> void:
	for tag: Dictionary in sources.get("zone_tags", []):
		if tag["tile"] == tile: board.call("_slice_op", "_draw_slice_threat_tag", [tag, paint["center"]])

static func objective_operations(board: Control, tile: Vector2i, polygon: PackedVector2Array) -> void:
	if not board.call("_snare_sealing_threshold", tile): board.call("_slice_op", "draw_colored_polygon", [polygon, Color(0.15, 0.70, 0.72, 0.30)])
	board.call("_slice_op", "_draw_objective_exit_ring", [tile], true)
	board.call("_slice_op", "_draw_objective_exit_icon", [tile])

static func draw_intent_chip(board: Control, badge: Dictionary, triangle_batch: RefCounted) -> void:
	var font: Font = Typography.ui_font()
	var center: Vector2 = badge["center"]
	var alpha: float = float(badge.get("alpha", 1.0))
	var ring: Color = Badges.ring_color(badge)
	var end: float = Badges.plate_end(badge, font)

	if end > 0.0:
		var plate := Rect2(center + Vector2(Badges.PLATE_START, -Badges.PLATE_HEIGHT * 0.5), Vector2(end - Badges.PLATE_START, Badges.PLATE_HEIGHT))
		board.draw_rect(plate, Color(Badges.PLATE_FILL, 0.92 * alpha))
		board.draw_line(plate.position, Vector2(plate.end.x, plate.position.y), Color(ring, 230.0 / 255.0 * alpha), 1.0, true)
		board.draw_line(Vector2(plate.position.x, plate.end.y), plate.end, Color(ring, 230.0 / 255.0 * alpha), 1.0, true)
		var finial: Vector2 = center + Vector2(end + 1.0, 0.0)
		board.draw_colored_polygon(PackedVector2Array([finial + Vector2(0, -5), finial + Vector2(5, 0), finial + Vector2(0, 5), finial + Vector2(-5, 0)]), Color(ring, alpha))
		var x: float = Badges._draw_number(board, font, str(badge["number"]), center.x + Badges.NUMBER_START, center.y + 1.0, Badges.PRIMARY_FONT_SIZE, alpha)
		if not str(badge.get("secondary_icon", "")).is_empty():
			x += Badges.SECONDARY_GAP
			Badges._draw_icon(board, str(badge["secondary_icon"]), Rect2(Vector2(x, center.y - Badges.SECONDARY_ICON_SIZE * 0.5), Vector2.ONE * Badges.SECONDARY_ICON_SIZE), alpha)
			Badges._draw_number(board, font, str(badge.get("secondary_number", "")), x + Badges.SECONDARY_ICON_SIZE, center.y + 1.0, Badges.SECONDARY_FONT_SIZE, alpha)
	if triangle_batch != null:
		triangle_batch.circle(center, Badges.MEDALLION_DIAMETER * 0.5, Color(Badges.MEDALLION_FILL, alpha), true)
		triangle_batch.flush(board)
	else:
		board.draw_circle(center, Badges.MEDALLION_DIAMETER * 0.5, Color(Badges.MEDALLION_FILL, alpha), true, -1.0, true)
	board.draw_arc(center, Badges.MEDALLION_DIAMETER * 0.5 - 1.0, 0.0, TAU, Badges.CIRCLE_SEGMENTS, Color(ring, alpha), 2.0, true)
	board.draw_arc(center, Badges.MEDALLION_DIAMETER * 0.5 - 4.0, 0.0, TAU, Badges.CIRCLE_SEGMENTS, Color(ring.r * 0.5, ring.g * 0.5, ring.b * 0.5, alpha), 1.0, true)
	var icon_rect := Rect2(center - Vector2.ONE * Badges.PRIMARY_ICON_SIZE * 0.5, Vector2.ONE * Badges.PRIMARY_ICON_SIZE)
	Badges._draw_icon(board, str(badge["icon"]), icon_rect, alpha)
	if bool(badge.get("cancelled", false)):
		board.draw_line(Vector2(icon_rect.position.x, icon_rect.end.y), Vector2(icon_rect.end.x, icon_rect.position.y), Color(Palette.TEXT_2, alpha), 2.0, true)
	Badges._draw_repeat_pip(board, badge, center, alpha)

