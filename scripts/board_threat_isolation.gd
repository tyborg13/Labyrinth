extends "res://scripts/board_layer_slices.gd"

## Hover identity is presentation state. Retained command owners animate their
## CanvasItem alpha; neither the tween nor a held hover invalidates board paint.
const ZoneStyle = preload("res://scripts/threat_zone_style.gd")
const DIM_ALPHA: float = ZoneStyle.DIM_ALPHA
const TRANSITION_SECONDS: float = ZoneStyle.ISOLATION_SECONDS
const FOCUS_SPARE_LIMIT: int = 16
const OPENING_TILE_SLICE_COUNT: int = 2
const SLICE_ASSET_BINDINGS: StringName = &"slice_asset_bindings"
const Red = preload("res://scripts/pass_forecast_red_tiles.gd")
const HoverActor = preload("res://scripts/board_hover_actor.gd")
const Lob = preload("res://scripts/enemy_mechanics/lob_view.gd")
const Connectors = preload("res://scripts/board_threat_connectors.gd")

var _focus_spares: Array[Control]
var _opening_canvases: Array[Control]

static func resolve(scene: Node, state: Dictionary, tile: Vector2i, rest: Dictionary, allow_reverse: bool = true, shown: Dictionary = {}) -> Array[String]:
	var keys: Array[String]
	# A display forecast may schedule an enemy; only the committed actor owns
	# the live interaction phase while the player is still choosing a target.
	if scene._animation_lock or not scene._combat_engine.is_player_turn(scene._combat_state): return keys
	var direct: String = HoverActor.key_at_tile(scene, state, tile, scene._turn_order_hovered_enemy_key)
	if not direct.is_empty():
		keys.append(direct)
		return keys
	if not allow_reverse or tile.x < 0: return keys
	for key: String in marked_keys(scene, state, tile, rest, shown):
		if not keys.has(key): keys.append(key)
	keys.sort()
	return keys

static func decorate(scene: Node, state: Dictionary, presentation: Dictionary, tile: Vector2i, intent_preview: Variant = null, prepared_rest: Variant = null) -> void:
	var intent_state: Dictionary = scene._enemy_intent_preview_state(state) if intent_preview == null else intent_preview
	var rest: Dictionary
	if prepared_rest != null and is_same(intent_state, scene._combat_state):
		rest = prepared_rest
	else:
		rest = scene._stage_hover_refresh.rest_badges(scene, intent_state, "")
	if rest.has(Red.FLOOR_KEY) or rest.has(Threats.LOB_AIM_KEY) or rest.has(Threats.MARKER_KEY):
		rest = rest.duplicate(false)
	for key: String in [Red.FLOOR_KEY, Threats.LOB_AIM_KEY, Threats.MARKER_KEY]:
		if rest.has(key):
			presentation[key] = rest[key]
			rest.erase(key)
	presentation[Threats.REST_KEY] = rest
	var card_aiming: bool = scene._targeted_card_aiming_active()
	var keys: Array[String] = resolve(scene, state, tile, rest, not card_aiming, presentation)
	presentation["isolated_enemy_actor_keys"] = keys
	var board: Control = scene.board_view
	if is_instance_valid(board) and board._threat_connectors != null:
		presentation[Connectors.FOCUS_KEY] = _connector_keys(scene, state, tile, rest, presentation, keys, card_aiming)
		presentation[Connectors.ALL_KEY] = presentation.get("show_all_enemy_intents", scene.get("_show_all_enemy_intents") == true)
		# A Details toggle or a legal movement aim can change line visibility
		# without changing the board's floor coverage or its isolation keys.
		board._threat_connectors.sync_visibility(presentation, scene._animation_lock)
	presentation["hover_owner_tile"] = scene._hovered_board_tile
	presentation["threat_isolation_hero_preview"] = scene._selected_card_index >= 0 or scene._player_movement_selected
	if bool(presentation.get("board_targeting", false)):
		# A forecast may omit room_coord; keep the committed room identity for
		# releasing paint children when aiming hands back to live combat.
		presentation["board_targeting_room_coord"] = scene._combat_state.get("room_coord", scene._run_state.get("current_room"))
	var visible_keys: Array[String]
	if not keys.is_empty():
		var visible_ids: Array = presentation.get("visible_enemy_ids", [])
		if not presentation.has("visible_enemy_ids"): visible_ids = scene._combat_engine.visible_enemy_ids(state)
		for id: int in visible_ids:
			var key: String = "enemy_%d" % id
			if keys.has(key): visible_keys.append(key)
		if not visible_keys.is_empty(): presentation["expanded_enemy_actor_keys"] = visible_keys
	update_rail(scene, visible_keys)

static func _connector_keys(scene: Node, state: Dictionary, tile: Vector2i, rest: Dictionary, shown: Dictionary, keys: Array[String], card_aiming: bool) -> Array[String]:
	if scene._animation_lock or not scene._combat_engine.is_player_turn(scene._combat_state): return keys
	if tile.x < 0: return keys
	# A legal destination may coincide with an enemy's forecast footprint.
	# For the lines, the destination takes precedence over that focus.
	if _is_movement_destination(scene, tile, card_aiming):
		return marked_keys(scene, state, tile, rest, shown, true)
	return keys

static func _is_movement_destination(scene: Node, tile: Vector2i, card_aiming: bool) -> bool:
	if scene._player_movement_selected:
		return not scene._player_movement_action.has("_illusion_id") and scene._player_movement_target_tiles.has(tile)
	if not card_aiming: return false
	var preview: Dictionary = scene._active_card_preview()
	return str(preview.get("action", {}).get("type", "")) in ["move", "blink"] and preview.get("target_tiles", []).has(tile)

static func alpha_for(keys: Array, selected: Array) -> float:
	if keys.is_empty() or selected.is_empty(): return 1.0
	for key: String in keys:
		if selected.has(key): return 1.0
	return DIM_ALPHA

static func tile_keys(board: Control, tile: Vector2i, floor: bool = false) -> Array[String]:
	var coverage: Dictionary = board._floor_threat_coverage if floor else board._marker_threat_coverage
	var keys: Array[String]
	keys.assign(coverage.get("owners", {}).get(tile, []))
	return keys

static func update_rail(scene: Node, keys: Array) -> void:
	if scene._turn_order_bar == null: return
	for slot: Control in scene._turn_order_bar.get_children():
		var actor: String = str(slot.get_meta("turn_order_actor_key", ""))
		if not actor.begins_with("enemy:"): continue
		var parts: Dictionary = slot.get_meta("perf03_retained_parts", {})
		var edge: Control = parts.get("edge")
		if edge == null: continue
		# Both inspection and threat isolation feed the one retained animator.
		slot.set_meta("threat_isolation_hovered", not bool(slot.get_meta("turn_order_hidden_by_umbra", false)) and keys.has(actor.trim_prefix("enemy:")))
		preload("res://scripts/board_rail_highlight.gd").apply(slot, scene.board_view.plate_visibility)

static func intent_enemy_at_point(board: Control, point: Vector2) -> Dictionary:
	var units: Array[Dictionary] = board._visible_units()
	for badge: Dictionary in preload("res://scripts/intent_badges.gd").layouts(board, board.presentation.get("threats_at_rest", {}).get("badges", [])):
		if not (badge.get("rect", Rect2()) as Rect2).has_point(point): continue
		for unit: Dictionary in units:
			if str(unit.get("key", "")) == str(badge["key"]): return unit
	return {}

static func enemy_at_point(board: Control, point: Vector2) -> Dictionary:
	var intent: Dictionary = intent_enemy_at_point(board, point)
	if not intent.is_empty(): return intent
	# Hit testing must not reverse the board's shared retained roster.
	var units: Array[Dictionary]
	units.assign(board._visible_units())
	units.reverse()
	for unit: Dictionary in units:
		if str(unit.get("role", "")) != "enemy": continue
		if board._unit_draw_rect(unit).has_point(point): return unit
	return {}

static func enemy_at_tile(board: Control, tile: Vector2i) -> Dictionary:
	for unit: Dictionary in board._visible_units():
		if str(unit.get("role", "")) == "enemy" and board._unit_footprint_tiles(unit).has(tile): return unit
	return {}

static func supports(kind: String, shown: Dictionary = {}, floor_slot: bool = false) -> bool:
	return floor_slot or kind in ["ambient", "overlays", "foreground", "hud"] or (shown.has("isolated_enemy_actor_keys") and kind in ["scene_tile", "effects", "effect_telegraphs"])

func refresh_alpha(selected: Array) -> void:
	for canvas: Control in canvases:
		var keys: Array = canvas.get_meta("threat_actor_keys", [])
		if not keys.is_empty(): _apply_alpha(canvas, keys, selected, bool(canvas.presentation.get("reduced_motion", false)))

func _apply_alpha(canvas: Control, keys: Array, selected: Array, reduced: bool = false) -> void:
	canvas.set_meta("threat_actor_keys", keys.duplicate())
	# Reused slice slots can change from enemy paint to hero/floor paint.
	# Unowned paint must never inherit a retiring enemy’s in-flight fade.
	if keys.is_empty() or reduced:
		var retiring: Tween = canvas.get_meta("rd04_tween") if canvas.has_meta("rd04_tween") else null
		if retiring != null and retiring.is_valid(): retiring.kill()
		var alpha: float = alpha_for(keys, selected)
		canvas.modulate.a = alpha
		canvas.set_meta("rd04_alpha", alpha)
		return
	var target: float = alpha_for(keys, selected)
	if is_equal_approx(float(canvas.get_meta("rd04_alpha", 1.0)), target): return
	canvas.set_meta("rd04_alpha", target)
	var previous: Tween = canvas.get_meta("rd04_tween") if canvas.has_meta("rd04_tween") else null
	if previous != null and previous.is_valid(): previous.kill()
	var tween: Tween = canvas.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(canvas, "modulate:a", target, TRANSITION_SECONDS)
	canvas.set_meta("rd04_tween", tween)

func _rebuild(layer: Control) -> void:
	var kind: String = str(layer.get("_render_layer_kind"))
	var owner: Control = layer.get("_render_instrumentation_owner")
	var profile_overlay: bool = kind == "overlays" and is_instance_valid(owner) and owner._submission_performance_instrumentation_enabled
	var started: int = Time.get_ticks_usec() if profile_overlay else 0
	var reuse_focus_canvases: bool = kind == "overlays" and is_instance_valid(owner) and owner._submitting_focus_delta
	if not reuse_focus_canvases: _discard_focus_spares(layer)
	if not layer.presentation.has("isolated_enemy_actor_keys") and not layer._has_threat_floor_slot():
		super._rebuild(layer)
		return
	# These two plans contain one argument-free animated callback. Input changes
	# reach their existing canvases through retained-state bindings; rebuilding
	# their operation/group arrays cannot change the plan or its paint order.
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
			"scene_tile": layer.call("_build_threat_scene_operations")
			"effects": layer.call("_build_threat_effect_operations")
			"effect_telegraphs": layer.call("_build_threat_telegraph_operations")
	layer.set("_slice_building", false)
	if profile_overlay: started = owner._record_submission_performance_phase("overlay_plan", started)
	var groups: Array = []
	var animated: Array[bool]
	var owners: Array = []
	var split_surface: bool = layer._has_threat_floor_slot()
	var after_surface: bool = false
	for operation: Array in operations:
		var on_clock: bool = bool(operation[2])
		var keys: Array = operation[3] if operation.size() > 3 else []
		if groups.is_empty() or after_surface or animated.back() != on_clock or owners.back() != keys:
			groups.append([])
			animated.append(on_clock)
			owners.append(keys)
		(groups.back() as Array).append(operation.slice(0, 2))
		after_surface = split_surface and operation[0] == "_draw_board_surface"
	# The original layer keeps the first static segment. Its public node identity,
	# direct queue_redraw path, draw counters and primary tooltip regions survive.
	var parent_ops: Array = []
	if kind != "scene_tile" and not groups.is_empty() and not animated[0] and owners[0].is_empty():
		parent_ops = groups.pop_front()
		animated.pop_front()
		owners.pop_front()
	if profile_overlay: started = owner._record_submission_performance_phase("overlay_group", started)
	var repaint_parent: bool = _set_plan_ops(layer, layer, parent_ops)
	# Retain node identities on ordinary changes; discard only unused tail slots.
	if canvases.size() != groups.size():
		if is_instance_valid(owner): owner.call("_invalidate_retained_slice_list")
	while canvases.size() > groups.size():
		var stale: Control = canvases.pop_back()
		if reuse_focus_canvases and canvases.size() < groups.size() + FOCUS_SPARE_LIMIT:
			var park_started: int = Time.get_ticks_usec() if profile_overlay else 0
			_park_focus_canvas(stale)
			if profile_overlay: owner._record_submission_performance_phase("overlay_park", park_started)
		else:
			layer.remove_child(stale)
			stale.queue_free()
	while _focus_spares.size() > FOCUS_SPARE_LIMIT:
		var surplus: Control = _focus_spares.pop_back()
		layer.remove_child(surplus)
		surplus.queue_free()
	for index: int in range(groups.size()):
		var canvas: Control
		var created: bool = index >= canvases.size()
		if not created:
			canvas = canvases[index]
		elif not _focus_spares.is_empty():
			var reuse_started: int = Time.get_ticks_usec() if profile_overlay else 0
			canvas = _focus_spares.pop_front()
			canvases.append(canvas)
			if profile_overlay: owner._record_submission_performance_phase("overlay_canvas_reuse", reuse_started)
		else:
			var create_started: int = Time.get_ticks_usec() if profile_overlay else 0
			# A room board's reserved opening-tile canvas, else a new one.
			canvas = _take_opening_canvas(layer, index, groups[index])
			canvases.append(canvas)
			if profile_overlay: owner._record_submission_performance_phase("overlay_canvas_create", create_started)
		_apply_alpha(canvas, owners[index], layer.presentation.get("isolated_enemy_actor_keys", []), bool(layer.presentation.get("reduced_motion", false)))
		# The team-outline unit canvases retain their original child indices.
		# Paint this tile's floor, paths and props before the original parent and
		# its bodies, while preserving painter order between different tiles.
		canvas.show_behind_parent = kind == "scene_tile"
		canvas.size = layer.size
		canvas.material = layer.material
		if not _set_plan_ops(layer, canvas, groups[index], created):
			_retained_plan_canvases[canvas] = true
		if created:
			# Existing slices already receive changed fields through the owner's
			# normal retained-state/asset binding path. Copy all bindings only once.
			for field: String in STATE_FIELDS:
				canvas.set(field, layer.get(field))
			# One record of the bindings a canvas holds: an opening-tile canvas copies
			# them when reserved, a parked focus spare when first created. The owner
			# replaces _retained_asset_bindings whenever a binding changes.
			var assets: Dictionary = owner._retained_asset_bindings
			if not is_same(canvas.get_meta(SLICE_ASSET_BINDINGS, {}), assets):
				for field: String in assets: canvas.set(field, layer.get(field))
				if kind == "overlays" and not owner._focus_submission_baseline:
					canvas.set_meta(SLICE_ASSET_BINDINGS, assets)
			# Only overlay spares consult the record again; live slices receive changes
			# through the owner's ordinary binding path.
			if kind != "overlays" and canvas.has_meta(SLICE_ASSET_BINDINGS): canvas.remove_meta(SLICE_ASSET_BINDINGS)
			for field: String in ["plate_visibility", "_status_plate_layout", "health_ghost_tracker", "status_pop_tracker", "_art_treatment", "_art_treatment_enabled"]:
				canvas.set(field, layer.get(field))
		for field: String in ["_render_layer_tile", "_render_layer_scene_effect_pass", "_hover_tile", "_controller_focus_tile", "_idle_elapsed", "_hud_health_rects_cache", "_hud_layout_entries_cache"]:
			canvas.set(field, layer.get(field))
		if created or not bool(canvas.get("_board_layout_cache_valid")):
			layer.call("_copy_resolved_board_layout_to", canvas)
	if profile_overlay: owner._record_submission_performance_phase("overlay_publish", started)
	if kind == "scene_tile" and is_instance_valid(owner) and owner._threat_floor != null:
		owner._threat_floor.place_floor(layer, canvases)
	_animated = animated
	_initialized = true
	layer.set("_slice_operations", [])
	# Empty parent canvases need one clearing submission after a previous plan.
	if repaint_parent: layer.queue_redraw()


# Leave the ordinal slot in place. CanvasItem clears its prior commands before
# the queued empty draw, or before drawing the replacement plan if reused in
# the same frame. The focus handler avoids renderer clears and visibility flips.
func _park_focus_canvas(canvas: Control) -> void:
	_apply_alpha(canvas, [], [])
	canvas._render_slice_ops = []
	canvas._tooltip_regions.clear()
	canvas._tile_tooltip_regions.clear()
	canvas.queue_redraw()
	_focus_spares.push_front(canvas)

func _discard_focus_spares(layer: Control) -> void:
	for canvas: Control in _focus_spares:
		layer.remove_child(canvas)
		canvas.queue_free()
	_focus_spares.clear()

# A room board has these tile owners already. Reserve the usual two unowned
# combat slices (static paint and animated props) with no paint or input until
# the first real combat submission computes their operations and bindings.
func prepare_opening_tile(layer: Control) -> bool:
	if not canvases.is_empty() or not _opening_canvases.is_empty(): return false
	var asset_bindings: Dictionary = layer._render_instrumentation_owner._retained_asset_bindings
	for index: int in range(OPENING_TILE_SLICE_COUNT):
		var canvas: Control = _new_canvas(layer)
		canvas.hide()
		for field: String in asset_bindings: canvas.set(field, layer.get(field))
		canvas.set_meta(SLICE_ASSET_BINDINGS, asset_bindings)
		layer.add_child(canvas)
		_opening_canvases.append(canvas)
	return true

func clear_opening_tile() -> void:
	for canvas: Control in _opening_canvases: canvas.queue_free()
	_opening_canvases.clear()

func _take_opening_canvas(layer: Control, index: int, operations: Array) -> Control:
	var canvas: Control
	if not _opening_canvases.is_empty():
		canvas = _opening_canvases.pop_front()
		# Match add_child's order even if the tile acquired other children idle.
		layer.move_child(canvas, -1)
	else:
		canvas = _new_canvas(layer)
	canvas.name = "RetainedSlice%d" % index
	canvas.set("_render_slice_ops", operations)
	if canvas.get_parent() == null: layer.add_child(canvas)
	canvas.show()
	return canvas

func _new_canvas(layer: Control) -> Control:
	var canvas: Control = layer.get_script().new()
	canvas.set("_is_dynamic_render_layer", true)
	canvas.set("_is_layer_slice_canvas", true)
	canvas.set("_render_layer_kind", layer.get("_render_layer_kind"))
	canvas.set("_render_instrumentation_owner", layer.get("_render_instrumentation_owner"))
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.focus_mode = Control.FOCUS_NONE
	canvas.connect("intent_callout_drawn", func(layout: Dictionary) -> void: layer.emit_signal("intent_callout_drawn", layout))
	return canvas


static func mechanic_keys(board: Control, method: String, tile: Vector2i = Vector2i(-1, -1)) -> Array[String]:
	var keys: Array[String]
	for enemy: Dictionary in board.combat_state.get("enemies", []):
		if int(enemy.get("hp", 0)) <= 0: continue
		if method == "_draw_slice_icefall" and not (enemy.get("icefall_tiles", []) as Array).has(tile): continue
		if method == "_draw_slice_meteor_mark":
			var found: bool = false
			for mark: Dictionary in board.BurrowView.marks(board.combat_state):
				if mark["tile"] == tile and int(mark["enemy_id"]) == int(enemy["id"]): found = true
			if not found: continue
		if method == "_draw_slice_wind" and int(enemy.get("id", -2)) != int(board.combat_state.get("wind", {}).get("source_id", -1)): continue
		keys.append("enemy_%d" % int(enemy.get("id", -1)))
	return keys

static func owner_keys(unit: Dictionary, board: Control = null) -> Array[String]:
	var keys: Array[String]
	var role: String = str(unit.get("role", ""))
	if board != null and role == board.WindView.GHOST_ROLE:
		var source_id: int = int(board.combat_state.get("wind", {}).get("source_id", -1))
		if source_id >= 0: keys.append("enemy_%d" % source_id)
	if role == "enemy_move_preview": keys.append("enemy_%d" % int(unit.get("id", -1)))
	if unit.has("threat_owner_key"): keys.append(str(unit["threat_owner_key"]))
	return keys

static func preview_tile_keys(board: Control, tile: Vector2i, field: String) -> Array[String]:
	var keys: Array[String]
	if bool(board.presentation.get("threat_isolation_hero_preview", false)): return keys
	for threat: Dictionary in board.presentation.get("enemy_threat_previews", []):
		var covered: bool = (threat.get(field, []) as Array).has(tile) if field != "projected_destination" else threat.get(field) == tile or threat.get("projected_player_force", {}).get("destination") == tile
		if covered: keys.append(str(threat.get("enemy_key", "")))
	return keys

static func threat_operations(board: Control, tile: Vector2i, polygon: PackedVector2Array, sources: Dictionary) -> void:
	preload("res://scripts/board_layer_slices.gd").threat_operations(board, tile, polygon, sources)
	var empty: Array[String]
	board.set("_threat_slice_keys", empty)

static func marked_keys(scene: Node, state: Dictionary, tile: Vector2i, rest: Dictionary = {}, shown: Dictionary = {}, movement_destination: bool = false) -> Array[String]:
	var keys: Array[String]
	if tile.x < 0: return keys
	var paint: Dictionary = shown
	if not shown.has(Threats.REST_KEY):
		paint = shown.merged({Threats.REST_KEY: rest})
	var targeting: bool = movement_destination or bool(paint.get("board_targeting", false)) or not paint.has(Red.FLOOR_KEY)
	var marker_rows: Array = Threats.marker_rows(paint)
	# Movement looks up live marks before connector-only floor paint is
	# filtered and before the Pass forecast adds its separate contact fills.
	var rows: Array = marker_rows if movement_destination else Threats.floor_coverage_rows(paint, Red.FLOOR_KEY, marker_rows)
	var covering: Array[Dictionary]
	var public: bool = Threats.announced_at(paint, tile)
	for row: Dictionary in rows:
		if not Threats.row_tiles(row, targeting).has(tile): continue
		covering.append(row)
		public = public or bool(row.get("area_announced", row.get("area_fixed", false)))
	var published: bool = Threats.published_at(state, paint, tile, public)
	# Calls without a board submission still observe the committed sight mask.
	if not public and not paint.has("umbra_visible_tiles"):
		published = scene._combat_engine.is_tile_visible_to_player(state, tile)
	for row: Dictionary in covering:
		var key: String = row["key"]
		if not keys.has(key) and (published or (key == Threats.RULE_KEY and row.get("hero_hit", false))):
			keys.append(key)
	if not published: return keys
	var board: Control = scene.board_view
	if is_instance_valid(board):
		var lob: Dictionary = Lob.floor_marks_for(board, state, rest if rest.has(Threats.LOB_AIM_KEY) else paint)
		for id: int in Threats.lob_owners(lob.get(tile, {})):
			var key: String = "enemy_%d" % id
			if not keys.has(key): keys.append(key)
	for enemy: Dictionary in state.get("enemies", []):
		if int(enemy.get("hp", 0)) <= 0: continue
		var covered: bool = preload("res://scripts/enemy_mechanics/icefall_view.gd").held_tiles(state, enemy).has(tile) \
			or preload("res://scripts/boss_area_marks.gd").tiles(state, enemy).has(tile)
		var key: String = "enemy_%d" % int(enemy["id"])
		if covered and not keys.has(key): keys.append(key)
	for mark: Dictionary in preload("res://scripts/enemy_mechanics/burrow_view.gd").marks(state):
		var key: String = "enemy_%d" % int(mark["enemy_id"])
		if mark["tile"] == tile and not keys.has(key): keys.append(key)
	return keys

func retire(layer: Control) -> void:
	_discard_focus_spares(layer)
	# Room redraws also call retire before the first combat plan exists. Keep the
	# hidden reservations until Begin or an explicit preparation cancellation.
	if not _initialized: return
	clear_opening_tile()
	for canvas: Control in canvases:
		layer.remove_child(canvas)
		canvas.queue_free()
	canvases.clear()
	_animated.clear()
	_initialized = false
	layer.set("_render_slice_ops", [])
	var owner: Control = layer.get("_render_instrumentation_owner")
	if is_instance_valid(owner): owner.call("_invalidate_retained_slice_list")
