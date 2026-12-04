extends "res://tools/fel89/threat_floor_census.gd"
## Runs zones/sockets, live tint inventory, or cache checks in separate logs.

const Style = preload("res://scripts/threat_zone_style.gd")
const REDRAW_COUNT := 3
const TEST_ALPHA := 0.5
const ZOOM_MULTIPLIER := 1.15
const TEST_PAN := Vector2(16.0, 8.0)
const TWEEN_SAMPLE_FRACTION := 0.5

func _run() -> void:
	Runtime.apply_from_environment()
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	root.size = WINDOW
	_board = Board.new()
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_board)
	_engine = Combat.new()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = args[0] if not args.is_empty() else "coverage"
	match mode:
		"coverage": await _coverage()
		"tints": _tints()
		"cache": await _cache()
		_: _expect(false, "Unknown proof case " + mode)
	print("FEL89B %s: %s (%d failures)" % [mode.to_upper(), "PASS" if _failures == 0 else "FAIL", _failures])
	quit(int(_failures != 0))

func _coverage() -> void:
	var overlaps: int = 0
	var mixed_tiles: int = 0
	var due: int = 0
	var later: int = 0
	for file: String in Ref.FILES:
		var data: Dictionary = Ref.read(file)
		var state: Dictionary = _state(data)
		var shown: Dictionary = _census_presentation(file, data, state)
		_send(state, shown)
		var cache: RefCounted = _board._threat_floor
		var order: Array[int]
		var zone_keys: Array[String]
		var covered: Dictionary
		var earlier: Dictionary
		for group: Dictionary in cache.groups:
			var members: Dictionary = group["tiles"]
			var key: String = group["key"]
			var intersects: bool = members.keys().any(func(tile: Vector2i) -> bool: return covered.has(tile))
			_expect(group["keyline"] == intersects, "Only a group overlapping a previous group gets a keyline")
			_expect(order.is_empty() or order.back() >= members.size(), "Largest group paints first")
			if intersects: overlaps += 1
			for tile: Vector2i in cache._by_key[key]:
				var stamp: Polygon2D = cache._by_key[key][tile]
				_expect(stamp.get_parent() == cache.slots[tile] and stamp.get_parent().get_parent() == _board._scene_render_layers_by_tile[tile],
					"Every fragment is clipped and placed in its receiving floor tile")
				_expect(stamp.get_parent().get_meta("surface_boundary", false), "The slot is after the tile surface and before props")
				var prior: int = earlier.get(tile, -1)
				_expect(stamp.get_index() > prior, "In-tile draw order follows the sorted groups")
				earlier[tile] = stamp.get_index()
				if members.has(tile): continue
				_expect(stamp.material.get_shader_parameter("keyline") == intersects
					and not stamp.material.get_shader_parameter("inside_zone"), "Spill fragments carry the exterior keyline and glow")
			covered.merge(members)
			order.append(members.size())
			zone_keys.append(key)
		for tile: Vector2i in cache.sockets:
			var slot: Node2D = cache.slots[tile]
			var input: Array = cache.sockets[tile]
			var socket: Polygon2D = slot.get_node("RuleSocket")
			var icon: Sprite2D = slot.get_node("RuleSocketIcon")
			var is_due: bool = file != CRAGHIDE_FILE
			_expect(input[2] == is_due and socket.get_index() > int(earlier.get(tile, -1)), "Socket uses receipt timing and follows all zone paint")
			_expect(is_equal_approx(icon.self_modulate.a, 1.0 if is_due else Style.ICON_NOT_DUE_ALPHA)
				and is_equal_approx(socket.material.get_shader_parameter("ring_alpha"), Style.SOCKET_RING_ALPHA * (1.0 if is_due else Style.SOCKET_NOT_DUE_ALPHA)),
				"Socket ring and original icon use the designated due factors")
			due += int(is_due)
			later += int(not is_due)
			if covered.has(tile): mixed_tiles += 1
			if not is_due: _expect(not _board._floor_threat_coverage["rule_region"].has(tile), "The faint locked mark leaves Pass coverage alone")
		print("FEL89B BOARD %s order=%s tiles=%s sockets=%d" % [file, zone_keys, order, cache.sockets.size()])
		if file == Ref.FILES[0]: _check_isolation_tween(state, shown, zone_keys)
		if order.size() > 1:
			var socket_snapshot: Dictionary = cache.sockets.duplicate(true)
			var isolated: Dictionary = shown.duplicate(false)
			isolated["isolated_enemy_actor_keys"] = [zone_keys[0]]
			_send(state, isolated)
			for key: String in cache._by_key:
				for stamp: Polygon2D in cache._by_key[key].values():
					_expect(is_equal_approx(stamp.self_modulate.a, 1.0 if key == zone_keys[0] else Style.DIM_ALPHA), "Reduced motion immediately isolates the chosen source")
			_expect(cache.sockets == socket_snapshot, "Isolation leaves every rule socket unchanged")
			_send(state, shown)
			for key: String in cache._by_key:
				for stamp: Polygon2D in cache._by_key[key].values():
					_expect(is_equal_approx(stamp.self_modulate.a, 1.0), "Leaving hover restores each group")
	_expect(overlaps > 0 and mixed_tiles > 0 and due > 0 and later > 0, "The census covers all required paint cases")
	print("FEL89B ZONES overlapping_groups=%d mixed_tiles=%d due_sockets=%d later_sockets=%d" % [overlaps, mixed_tiles, due, later])

func _check_isolation_tween(state: Dictionary, shown: Dictionary, keys: Array[String]) -> void:
	var next: Dictionary = shown.merged({"reduced_motion": false}, true)
	_send(state, next)
	var cache: RefCounted = _board._threat_floor
	var initial: int = cache.rebuilds
	next = next.merged({"isolated_enemy_actor_keys": [keys[0]]}, true)
	_send(state, next)
	var dimmed: String = keys[1]
	var reference: WeakRef = cache._tweens.get(dimmed)
	var tween: Tween = reference.get_ref() if reference != null else null
	_expect(tween != null, "Full motion uses the retained isolation tween")
	if tween == null: return
	tween.custom_step(Style.ISOLATION_SECONDS * TWEEN_SAMPLE_FRACTION)
	var halfway: float = cache._alpha[dimmed]
	_expect(halfway > Style.DIM_ALPHA and halfway < 1.0, "Isolation samples an intermediate alpha")
	tween.custom_step(Style.ISOLATION_SECONDS)
	_expect(is_equal_approx(cache._alpha[dimmed], Style.DIM_ALPHA) and cache.rebuilds == initial,
		"Isolation reaches the existing dim alpha without rebuilding")
	print("FEL89B FADE seconds=%.2f halfway=%.3f final=%.2f rebuilds=%d" %
		[Style.ISOLATION_SECONDS, halfway, cache._alpha[dimmed], cache.rebuilds - initial])
	_send(state, shown)

func _tints() -> void:
	var count: int = 0
	for rule: Dictionary in Rules.data()["rules"]:
		var id: String = rule["id"]
		_expect(Style.RULE_TINTS.has(id) and preload("res://scripts/action_icon_library.gd").icon_texture(rule["icon"]) != null,
			"A live rule needs an explicit tint entry and the existing icon")
		print("FEL89B TINT %s #%s" % [id, Style.rule_tint(id).to_html(false)])
		count += 1
	_expect(count == Style.RULE_TINTS.size() and Style.rule_tint("future_rule") == Palette.BATTLEFIELD_RULE,
		"The live tint table is exhaustive and can fall back for new ids")
	print("FEL89B LIVE RULE TINTS count=%d" % count)

func _cache() -> void:
	var data: Dictionary = Ref.read(Ref.FILES[0])
	var state: Dictionary = _state(data)
	var shown: Dictionary = _presentation(data, state)
	_send(state, shown)
	var cache: RefCounted = _board._threat_floor
	var initial: int = cache.rebuilds
	var overlay: Control = _board._overlay_render_layer
	for frame: int in REDRAW_COUNT:
		_board._queue_render_layer_redraw(overlay)
		for tile: Vector2i in cache.slots: _board._queue_scene_paint_redraw(tile)
		await process_frame
	var redraws: int = cache.rebuilds - initial
	_expect(initial == 1 and redraws == 0, "Three unchanged redraws reuse all zone/socket geometry")
	var changed: Dictionary = shown.duplicate(true)
	changed[PassRed.FLOOR_KEY][0]["alpha"] = TEST_ALPHA
	_send(state, changed)
	var alpha: int = cache.rebuilds - initial - redraws
	_expect(alpha == 1, "An alpha change rebuilds once")
	var old: int = cache.rebuilds
	changed[PassRed.FLOOR_KEY][0]["tiles"].pop_back()
	_send(state, changed)
	var membership: int = cache.rebuilds - old
	_expect(membership == 1, "A membership change rebuilds once")
	old = cache.rebuilds
	_board.set_navigation_zoom(_board._navigation_zoom * ZOOM_MULTIPLIER)
	var zoom: int = cache.rebuilds - old
	_expect(zoom == 1, "A zoom change rebuilds once")
	old = cache.rebuilds
	_board._navigation_pan += TEST_PAN
	_board._navigation_transform_changed(false)
	var pan: int = cache.rebuilds - old
	_expect(pan == 0, "Panning moves the same floor-local geometry")
	old = cache.rebuilds
	data = Ref.read(CRAGHIDE_FILE)
	state = _state(data)
	shown = _census_presentation(CRAGHIDE_FILE, data, state)
	_send(state, shown)
	var room_change: int = cache.rebuilds - old
	old = cache.rebuilds
	_send(state, _presentation(data, state))
	var due: int = cache.rebuilds - old
	_expect(room_change == 1 and due == 1, "The room change and due-only rule transition rebuild once each")
	print("FEL89B CACHE initial=%d unchanged_%d=%d alpha=%d tiles=%d zoom=%d pan=%d room=%d due=%d" %
		[initial, REDRAW_COUNT, redraws, alpha, membership, zoom, pan, room_change, due])

func _send(state: Dictionary, shown: Dictionary) -> void:
	_board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, shown)
