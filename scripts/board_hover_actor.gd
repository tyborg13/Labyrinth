extends RefCounted

# Rest-badge focus needs only identity. Resolving/copying a complete threat plan
# a second time on the same hover did no presentation work. Keep the original
# alive/visibility/footprint tests and first-match ordering exactly.
static func key_at_tile(scene: Object, state: Dictionary, tile: Vector2i, fallback: String = "") -> String:
	var rail_key: String = ""
	for enemy: Dictionary in state.get("enemies", []):
		if int(enemy.get("hp", 0)) <= 0: continue
		if not scene._combat_engine.is_enemy_visible_to_player(state, enemy): continue
		if tile.x >= 0 and scene._enemy_footprint_tiles(enemy).has(tile): return scene._enemy_key(enemy)
		if not fallback.is_empty() and scene._enemy_key(enemy) == fallback: rail_key = fallback
	return rail_key

static func rail_focus_valid(scene: Object, state: Dictionary, key: String) -> bool:
	return not key.is_empty() and key_at_tile(scene, state, Vector2i(-1, -1), key) == key

static func set_rail_focus(scene: Object, tile: Vector2i, key: String, show_light: bool, input: String) -> bool:
	var inputs: Dictionary = scene._turn_order_hover_inputs
	var lane: String = _rail_lane(input)
	var target: Array = [tile, key, show_light, input]
	var previous: Array = inputs.get(lane, [])
	if previous.slice(0, target.size()) == target:
		# A real enter for the same portrait takes over exit tracking without
		# changing the precedence of the already-published pointer lane.
		inputs[lane] = target
		return false
	scene._turn_order_hover_over_board = false
	# Dictionary insertion order gives the most recent active input precedence.
	inputs.erase(lane)
	inputs[lane] = target
	return _apply_rail_focus(scene)

static func release_rail_focus(scene: Object, tile: Vector2i, key: String, input: String) -> bool:
	var inputs: Dictionary = scene._turn_order_hover_inputs
	var lane: String = _rail_lane(input)
	var target: Array = inputs.get(lane, [])
	if target.is_empty() or target[0] != tile or target[1] != key or target[3] != input: return false
	inputs.erase(lane)
	return prune_rail_focus(scene, func(active_key: String, _input: String) -> bool:
		return rail_focus_valid(scene, scene._combat_state, active_key))

static func transfer_rail_focus(scene: Object, previous_id: int, replacement_id: int, entry: Array) -> void:
	var inputs: Dictionary = scene._turn_order_hover_inputs
	var focus: Array = inputs.get("focus", [])
	if focus.is_empty() or focus[3] != "%d:focus" % previous_id: return
	inputs["focus"] = [entry[0], entry[1], entry[2], "%d:focus" % replacement_id]

# Keep the pointer lane's insertion order during a layout handoff. A
# replacement under a stationary pointer is the same input, not a new event.
static func stage_rail_pointer(scene: Object, replacement: Control) -> bool:
	var inputs: Dictionary = scene._turn_order_hover_inputs
	var previous: Array = inputs.get("pointer", [])
	if replacement == null:
		return inputs.erase("pointer")
	var entry: Array = replacement.get_meta("rail_hover_entry")
	var target: Array = [entry[0], entry[1], entry[2], "%d:pointer" % replacement.get_instance_id()]
	if previous.slice(0, target.size()) == target: return false
	target.append(replacement.get_meta("turn_order_key"))
	scene._turn_order_hover_over_board = false
	if previous.is_empty() and inputs.has("focus"):
		# Layout supplies a missing pointer lane without superseding the
		# player's most recent controller focus.
		var focus: Array = inputs["focus"]
		inputs.erase("focus")
		inputs["pointer"] = target
		inputs["focus"] = focus
	else:
		inputs["pointer"] = target
	return true

static func rail_position_turn_key(scene: Object) -> String:
	var pointer: Array = scene._turn_order_hover_inputs.get("pointer", [])
	return pointer[4] if pointer.size() > 4 else ""

static func clear_rail_focus(scene: Object) -> bool:
	scene._turn_order_hover_inputs.clear()
	return set_board_hover_active(scene, false)

static func set_board_hover_active(scene: Object, active: bool) -> bool:
	scene._turn_order_hover_over_board = active
	return _apply_rail_focus(scene)

static func prune_rail_focus(scene: Object, keep: Callable) -> bool:
	var inputs: Dictionary = scene._turn_order_hover_inputs
	for lane: String in inputs.keys():
		var target: Array = inputs[lane]
		if not keep.call(target[1], target[3]): inputs.erase(lane)
	return _apply_rail_focus(scene)

static func _rail_lane(input: String) -> String:
	return "focus" if input.ends_with(":focus") else "pointer"

static func _apply_rail_focus(scene: Object) -> bool:
	var inputs: Dictionary = scene._turn_order_hover_inputs
	var invalid := Vector2i(-1, -1)
	var target: Array = [invalid, "", true]
	if not inputs.is_empty() and not scene._turn_order_hover_over_board:
		target = inputs[inputs.keys().back()]
	var tile: Vector2i = target[0]
	var key: String = target[1]
	var show_light: bool = target[2]
	var changed: bool = scene._turn_order_hovered_enemy_key != key or scene._turn_order_hover_tile != tile \
		or scene._turn_order_hover_shows_light != show_light or (not key.is_empty() and scene._hovered_board_tile != tile)
	if not changed: return false
	if not key.is_empty() or scene._hovered_board_tile == scene._turn_order_hover_tile:
		scene._hovered_board_tile = tile
	scene._turn_order_hovered_enemy_key = key
	scene._turn_order_hover_shows_light = show_light
	scene._turn_order_hover_tile = tile
	return true
