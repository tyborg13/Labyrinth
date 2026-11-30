extends RefCounted
## Rehearse the production room fitter and collect upper origins for caption playback.

const Actor = preload("res://scripts/actor_presentation.gd")
const Bosses = preload("res://scripts/dragon_boss_library.gd")
const Framing = preload("res://scripts/board_framing.gd")
const Room = preload("res://scripts/room_generator.gd")
const Geometry = preload("res://tools/drr05/geometry.gd")
const CaptionScrim = preload("res://scripts/action_caption_scrim.gd")
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const FRAME := Rect2(0, 0, 1920, 1080)
const ENEMY := "vyraketh"
const EPSILON := 0.001

static func run(board: Control, scene: Control, initial: Dictionary, seed: int, cases: Dictionary, only_depth: int = 0) -> Dictionary:
	var generator := Room.new()
	var encounter_presentation: Dictionary = board.presentation.duplicate(false)
	var banner: Control = scene.get("action_banner")
	var overlay: Control = scene.get("_boss_health_overlay")
	if not is_instance_valid(banner) or not is_instance_valid(overlay) or not overlay.is_visible_in_tree():
		return {}
	var bar: Rect2 = overlay.get_global_rect()
	var caption_bottom: float = banner.get_global_rect().end.y + CaptionScrim.VERTICAL_PADDING
	var result: Dictionary = {}
	for gate: int in range(1, Bosses.ELEMENTAL_BOSS_COUNT + 1):
		var depth: int = gate * Bosses.DEPTHS_PER_SEQUENCE
		if only_depth > 0 and depth != only_depth:
			continue
		var label: String = "%s_depth%d" % [ENEMY, depth]
		var record := {"worst_top": INF, "bar_bottom": bar.end.y, "tiles": 0,
			"bar_failures": 0, "viewport_failures": 0, "layouts": {}, "caption_origins": {}}
		var caption_cases: Dictionary = {}
		# Include the verified save at its own depth. Depth 4 is also
		# the native witness room used by the launcher.
		if depth == int(initial.get("room_depth", Bosses.DEPTHS_PER_SEQUENCE)):
			_scan(board, initial, encounter_presentation, "fixture", record, caption_cases, caption_bottom)
		for mask: int in range(1 << DIRECTIONS.size()):
			var connections: Array[Dictionary]
			for index: int in DIRECTIONS.size():
				if mask & (1 << index):
					connections.append({"door_dir": DIRECTIONS[index]})
			var room := {"type": "boss", "boss_id": ENEMY, "element": "fire",
				"depth": depth, "coord": Vector2i(depth, 0), "connections": connections}
			for direction: Vector2i in DIRECTIONS:
				var layout: Dictionary = generator.generate_room(seed, room, direction)
				var state: Dictionary = initial.duplicate(true)
				for key: String in ["grid", "moss", "terrain", "traps", "loot"]:
					state[key] = layout[key]
				state["room_coord"] = room["coord"]
				state["room_depth"] = depth
				state["player"]["pos"] = layout["player_start"]
				for index: int in state["enemies"].size():
					if index < layout["enemies"].size():
						state["enemies"][index]["pos"] = layout["enemies"][index]["pos"]
				var variant: String = "%02d/%d" % [mask, DIRECTIONS.find(direction)]
				_scan(board, state, encounter_presentation, variant, record, caption_cases, caption_bottom)
		var ok: bool = int(record["bar_failures"]) == 0 and int(record["tiles"]) > 0 and FRAME.encloses(bar)
		record["ok"] = ok and int(record["viewport_failures"]) == 0
		print("DRR24 FIT BAR encounter=%s worst_top=%.3f bar_bottom=%.3f %s" %
			[label, record["worst_top"], bar.end.y, "PASS" if ok else "FAIL"])
		print("DRR24 FIT COVERAGE encounter=%s tested_origins=%d viewport_failures=%d caption_origins=%s" %
			[label, record["tiles"], record["viewport_failures"], record["caption_origins"].keys()])
		result[label] = record
		cases[label] = caption_cases
	return result

static func _scan(board: Control, state: Dictionary, presentation: Dictionary, variant: String,
		record: Dictionary, cases: Dictionary, caption_bottom: float) -> void:
	board.call("set_combat_state", state, [], [], Vector2i(-1, -1), "", "", {}, {}, presentation)
	board.call("reset_navigation")
	var unit: Dictionary = Geometry.unit(board, ENEMY)
	if unit.is_empty():
		return
	var xf: Transform2D = board.get_global_transform_with_canvas()
	var origin: Vector2 = xf * Vector2(board.call("_board_origin"))
	var width: float = board.call("_tile_width")
	record["layouts"][variant] = {"origin": Geometry.pair(origin), "tile_width": width}
	var scale_px: float = board.call("source_pixel_scale_for_type", ENEMY)
	var envelope: Rect2 = Actor.body_envelope(ENEMY)
	var grid: Array = state["grid"]
	for y: int in grid.size():
		for x: int in grid[y].size():
			var tile := Vector2i(x, y)
			if not Framing._fits(grid, tile, Vector2i(2, 2)):
				continue
			record["tiles"] += 1
			var center: Vector2 = board.call("world_position_for_unit_origin", unit, tile)
			var body: Rect2 = xf * Rect2(center + envelope.position * scale_px, envelope.size * scale_px)
			record["worst_top"] = minf(record["worst_top"], body.position.y)
			if body.position.y < float(record["bar_bottom"]) - EPSILON:
				record["bar_failures"] += 1
				if record["bar_failures"] == 1:
					print("DRR24 FIT BAR WITNESS tile=%s variant=%s overlap=%.3f" %
						[tile, variant, float(record["bar_bottom"]) - body.position.y])
			if not FRAME.grow(EPSILON).encloses(body):
				record["viewport_failures"] += 1
			if body.position.y < caption_bottom:
				var tile_key: String = "%d,%d" % [x, y]
				record["caption_origins"][tile_key] = true
				var projection_key: String = "%s|%.5f,%.5f|%.5f" % [tile_key, origin.x, origin.y, width]
				if not cases.has(projection_key):
					cases[projection_key] = {"tile": tile, "state": state, "variant": variant}
