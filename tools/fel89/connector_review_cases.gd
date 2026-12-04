extends RefCounted

const Connectors = preload("res://scripts/board_threat_connectors.gd")
const Guardian = preload("res://scripts/guardian_combat_rules.gd")
const Isolation = preload("res://scripts/board_threat_isolation.gd")
const RailSlots = preload("res://scripts/turn_order_slots.gd")
const Lob = preload("res://scripts/enemy_mechanics/lob_view.gd")
const Wind = preload("res://scripts/forced_displacement_view.gd")
const Arc = preload("res://scripts/threat_connector_arc.gd")
const Bramble = preload("res://scripts/enemy_mechanics/bramble.gd")
const Areas = preload("res://scripts/boss_area_rules.gd")
const Stamps = preload("res://scripts/intent_threat_stamps.gd")
const Data = preload("res://scripts/game_data.gd")
const PassRed = preload("res://scripts/pass_forecast_red_tiles.gd")
const Threats = preload("res://scripts/threat_tiles.gd")
const PAINT_AREA_EPSILON := 0.001
const TILE_BOUNDARY_EPSILON := 0.00001

static func hidden_footprint(probe: SceneTree, enemy: Dictionary, label: String, exercise_overlap: bool = false) -> void:
	var board: Control = probe._board
	var cache: RefCounted = board._threat_connectors
	var key: String = "enemy_%d" % int(enemy["id"])
	var width: float = board._tile_width()
	var projection := Transform2D(Vector2(width * 0.5, width * 0.25), Vector2(-width * 0.5, width * 0.25), Vector2.ZERO)
	var inverse: Transform2D = projection.affine_inverse()
	var low := Vector2(enemy["pos"])
	var high: Vector2 = low + Vector2(board._resolved_unit_footprint(enemy))
	var diamond: PackedVector2Array = projection * PackedVector2Array([low, Vector2(high.x, low.y), high, Vector2(low.x, high.y)])
	var strict := Rect2(low, high - low).grow(-TILE_BOUNDARY_EPSILON)
	var inside_vertices: int = 0
	var overlapping_triangles: int = 0
	var checked_passes: int = 0
	for pass_sources: Dictionary in cache.air._sources:
		var batch: Node2D = pass_sources.get(key)
		if batch == null: continue
		checked_passes += 1
		for point: Vector2 in batch.points:
			if strict.has_point(inverse * point): inside_vertices += 1
		for i: int in range(0, batch.triangles.size(), 3):
			var triangle := PackedVector2Array([batch.points[batch.triangles[i]], batch.points[batch.triangles[i + 1]],
				batch.points[batch.triangles[i + 2]]])
			if _overlaps(triangle, diamond): overlapping_triangles += 1
	probe._expect(checked_passes == Connectors.PASS_COUNT, label + " exercises keyline, glow and core")
	probe._expect(inside_vertices == 0 and overlapping_triangles == 0, label + " submits no paint inside the projected hidden footprint")
	var uncut_overlaps: int = 0
	if exercise_overlap:
		for part: Dictionary in cache.parts_by_key[key]:
			var paint: Array = Connectors._paint(key, part["shapes"], part["alpha"], board._navigation_zoom)
			for commands: Array in paint:
				for command: Array in commands:
					if _overlaps(command[1], diamond): uncut_overlaps += 1
		probe._expect(uncut_overlaps > 0, label + " reproduces unclipped paint inside the footprint")
	print("FEL89 HIDDEN CLIP %s: passes=%d uncut_overlaps=%d painted_vertices_inside=%d overlapping_triangles=%d" %
		[label, checked_passes, uncut_overlaps, inside_vertices, overlapping_triangles])

static func _overlaps(polygon: PackedVector2Array, diamond: PackedVector2Array) -> bool:
	for piece: PackedVector2Array in Geometry2D.intersect_polygons(polygon, diamond):
		var twice_area: float = 0.0
		# Measure around the first vertex to avoid cancellation at board offsets.
		for i: int in range(1, piece.size() - 1):
			twice_area += (piece[i] - piece[0]).cross(piece[i + 1] - piece[0])
		if absf(twice_area) * 0.5 > PAINT_AREA_EPSILON: return true
	return false

static func raking_flame(probe: SceneTree, state: Dictionary) -> void:
	state["enemies"].resize(1)
	var reaver: Dictionary = state["enemies"][0]
	reaver["pos"] = Vector2i(4, 4)
	var target := Vector2i(7, 4)
	state["player"]["pos"] = target
	reaver["intent"] = Guardian.commit(probe._engine, state, 0, _intent("ashen_reaver", "raking_flame"))
	var announced: Array[Vector2i] = Areas.announced_tiles(reaver, probe._engine, state)
	probe._expect(not announced.is_empty(), "Raking Flame announces its authored area")
	var shown: Dictionary = {"visible_enemy_ids": [], Threats.REST_KEY: {"hero_tile": target,
		"threats": [{"key": "enemy_1", "tiles": announced, "area_announced": true}]}}
	probe._send(state, shown)
	await probe._settle()
	hidden_footprint(probe, reaver, "raking_flame_4_4_to_7_4", true)

static func aiming(probe: SceneTree, state: Dictionary) -> void:
	var hero: Vector2i = state["player"]["pos"]
	var attack_tile := Vector2i(6, 1)
	var attack_alpha := 0.30
	var current: Dictionary = {"key": "enemy_2", "tiles": [attack_tile], "alpha": attack_alpha}
	var rest: Dictionary = {"hero_tile": hero, "threats": [current]}
	var pass_marks: Dictionary = {"hero_red_contacts": {hero: {"enemy_2": true}}}
	var shown: Dictionary = {Threats.REST_KEY: rest, PassRed.FLOOR_KEY: PassRed.floor_override(rest, rest, pass_marks)}
	var counts: Array[int]
	for aimed: bool in [true, false, true]:
		shown["board_targeting"] = aimed
		probe._send(state, shown)
		var coverage: Dictionary = probe._board._floor_threat_coverage
		var parts: Array = probe._board._threat_connectors.parts_by_key.get("enemy_2", [])
		probe._expect(coverage["owners"][hero].has("enemy_2") and coverage["contours"][hero].has("enemy_2") != aimed,
			"The Pass contact keeps its original aim/release floor treatment")
		probe._expect(parts.size() == 1 and parts[0]["tiles"] == [attack_tile] and is_equal_approx(parts[0]["alpha"], attack_alpha),
			"Only the current shot has a connector throughout aim, release and re-aim")
		counts.append(parts.size())

	# An actual attack can overlap the old contact. It keeps its own alpha.
	current["tiles"] = [hero]
	shown[PassRed.FLOOR_KEY] = PassRed.floor_override(rest, rest, pass_marks)
	shown["board_targeting"] = false
	probe._send(state, shown)
	var parts: Array = probe._board._threat_connectors.parts_by_key.get("enemy_2", [])
	probe._expect(parts.size() == 1 and is_equal_approx(parts[0]["alpha"], attack_alpha),
		"A real attack on the hero keeps its own connector alpha when it overlaps a Pass contact")
	rest["threats"] = []
	shown[PassRed.FLOOR_KEY] = PassRed.floor_override(rest, rest, pass_marks)
	probe._send(state, shown)
	var fill_only: int = probe._board._threat_connectors.parts_by_key.size()
	probe._expect(fill_only == 0, "A Pass contact on its own has no connector on release")
	print("FEL89 S1 aim/release/re-aim parts=%s surface_only_parts=%d" % [str(counts), fill_only])

static func rail_retirement(probe: SceneTree, state: Dictionary, shown: Dictionary) -> void:
	var host: Node = probe._hover_fixture
	host._combat_state = state
	host._turn_order_hovered_enemy_key = "enemy_2"
	host._turn_order_bar = Control.new()
	host.add_child(host._turn_order_bar)
	var slot := Control.new()
	slot.set_meta("turn_order_actor_key", "enemy:enemy_2")
	host._turn_order_bar.add_child(slot)
	var initial: Dictionary = shown.merged({"isolated_enemy_actor_keys": Isolation.resolve(host, state, Vector2i(-1, -1), {})}, true)
	probe._send(state, initial)
	var core: Dictionary = probe._board._threat_connectors.air._sources[Connectors.CORE]
	probe._expect(core["enemy_3"].modulate.a == 0.0, "The initial living rail source isolates the other Spitter")

	var dead: Dictionary = state.duplicate(true)
	dead["enemies"][1]["hp"] = 0
	host._combat_state = dead
	var keys: Array[String] = Isolation.resolve(host, dead, Vector2i(-1, -1), {})
	probe._send(dead, shown.merged({"isolated_enemy_actor_keys": keys}, true))
	var dead_alpha: float = core["enemy_3"].modulate.a
	probe._expect(keys.is_empty() and dead_alpha == 0.0, "A dead rail key leaves the surviving connector at rest")
	RailSlots.retire_defeated_interactions(host, host._turn_order_bar)
	probe._expect(host._turn_order_hovered_enemy_key.is_empty(), "Disabling the defeated rail entry clears its focus key")

	var concealed: Dictionary = state.duplicate(true)
	concealed["umbra"] = {"stage": "deep"}
	concealed["player"]["pos"] = Vector2i(7, 5)
	host._combat_state = concealed
	host._turn_order_hovered_enemy_key = "enemy_2"
	var visible: Array[int] = probe._engine.visible_enemy_ids(concealed)
	probe._expect(not visible.has(2) and visible.has(3), "Only the rail source is concealed among the two Spitters")
	keys = Isolation.resolve(host, concealed, Vector2i(-1, -1), {})
	probe._send(concealed, shown.merged({"visible_enemy_ids": visible, "isolated_enemy_actor_keys": keys}, true))
	var concealed_alpha: float = core["enemy_3"].modulate.a
	probe._expect(keys.is_empty() and concealed_alpha == 0.0, "A concealed rail key leaves the surviving connector at rest")
	var public_tile := Vector2i(1, 1)
	var warning: Dictionary = {"threats": [{"key": "enemy_2", "tiles": [public_tile], "area_announced": true}]}
	var reverse: Array[String] = Isolation.resolve(host, concealed, public_tile, warning)
	probe._expect(reverse == ["enemy_2"], "Reverse hover still selects the concealed enemy's public warning")
	var no_entries: Array[Dictionary]
	RailSlots.reconcile(host, no_entries)
	probe._expect(host._turn_order_hovered_enemy_key.is_empty(), "Removing the rail entry clears its focus key")
	host._turn_order_bar.queue_free()
	host._turn_order_bar = null
	print("FEL89 S2 surviving alpha after death=%.1f after concealment=%.1f public reverse=%s" %
		[dead_alpha, concealed_alpha, str(reverse)])

static func held_warnings(probe: SceneTree, state: Dictionary) -> void:
	var source: Dictionary = state["enemies"][1]
	var held: Array[Vector2i]
	held.assign([Vector2i(6, 1), Vector2i(6, 2), Vector2i(6, 3)])
	source["type"] = "slag_mortar"
	source["intent"] = {}
	source["lob_tiles"] = held
	source["lob_center"] = held[1]
	probe._send(state, {})
	var covered: Dictionary = Lob.floor_marks(probe._board)
	var parts: Array = probe._board._threat_connectors.parts_by_key.get("enemy_2", [])
	probe._expect(covered.size() == 3 and _single_shot(parts, held), "A held Lob Slag has one shot arc with the intent ID missing")
	source["intent"] = {"id": "crushing_rush"}
	probe._send(state, {})
	parts = probe._board._threat_connectors.parts_by_key.get("enemy_2", [])
	probe._expect(_single_shot(parts, held), "A changed intent does not reclassify a held Lob Slag")
	var lob_count: int = parts.size()

	source["type"] = "hoarfrost_seer"
	source.erase("lob_tiles")
	source["icefall_tiles"] = held
	probe._send(state, {})
	parts = probe._board._threat_connectors.parts_by_key.get("enemy_2", [])
	probe._expect(_single_shot(parts, held), "Held Icefall takes its own travel kind")
	var icefall_count: int = parts.size()
	source.erase("icefall_tiles")
	source["type"] = "burrow_grub"
	source["burrowed"] = true
	source["erupt_tile"] = held[1]
	probe._send(state, {})
	parts = probe._board._threat_connectors.parts_by_key.get("enemy_2", [])
	probe._expect(parts.size() == 1 and parts[0]["kind"] == "leap" and parts[0]["tiles"] == [held[1]],
		"The held emergence mark takes its own travel kind")
	print("FEL89 S3 held lob shot_parts=%d icefall shot_parts=%d burrow leap_parts=%d" %
		[lob_count, icefall_count, parts.size()])

static func _single_shot(parts: Array, held: Array[Vector2i]) -> bool:
	return parts.size() == 1 and parts[0]["kind"] == "shot" and parts[0]["tiles"] == held

class WindHost extends Control:
	const MOVE_STEP_FRAMES := 5
	const MOVE_FRAME_SECONDS := 0.02
	var _combat_engine: RefCounted
	var board_view: Control
	var sample: Callable

	func _reduced_motion_enabled() -> bool:
		return true

	func _play_timed_animation_frames(count: int, _seconds: float, render: Callable) -> void:
		render.call(count)
		await get_tree().process_frame

	func _render_board_state(state: Dictionary, shown: Dictionary) -> void:
		shown["reduced_motion"] = true
		sample.call(state, shown)

static func reduced_wind(probe: SceneTree, state: Dictionary) -> void:
	var source: Dictionary = state["enemies"][1]
	source["type"] = "slag_mortar"
	source["lob_tiles"] = [Vector2i(6, 1), Vector2i(6, 2), Vector2i(6, 3)]
	source["lob_center"] = Vector2i(6, 2)
	source["intent"] = _intent("slag_mortar", "slag_lands")
	var settled: Dictionary = state.duplicate(true)
	var landing: Vector2i = source["pos"] + Vector2i.RIGHT
	settled["enemies"][1]["pos"] = landing
	var board: Control = probe._board
	probe._send(state, {"reduced_motion": true})
	var core: Dictionary = board._threat_connectors.air._sources[Connectors.CORE]
	var original: PackedVector2Array = core["enemy_2"].points.duplicate()
	var host := WindHost.new()
	host._combat_engine = probe._engine
	host.board_view = board
	host.sample = func(before: Dictionary, shown: Dictionary) -> void:
		probe._send(before, shown)
		probe._expect(shown["unit_world_positions"]["enemy_2"].is_equal_approx(board.world_position_for_tile(landing)),
			"The reduced Wind sample snaps the Mortar's body to its landing")
		probe._expect(core["enemy_2"].modulate.a == 0.0, "The snapped body cannot display a stale connector")
	probe.root.add_child(host)
	var actors: Array[Dictionary]
	actors.append({"kind": "enemy", "id": source["id"], "unit": source})
	await Wind.animate(host, state, settled, actors)
	var moving_alpha: float = core["enemy_2"].modulate.a
	probe._send(settled, {"reduced_motion": true, "show_all_enemy_intents": true})
	probe._expect(core["enemy_2"].modulate.a == 1.0 and core["enemy_2"].points != original,
		"The settled Wind sample restores the newly projected connector")
	print("FEL89 S4 reduced Wind snap alpha=%.1f settled alpha=%.1f settled origin=%s" %
		[moving_alpha, core["enemy_2"].modulate.a, str(landing)])
	host.queue_free()

static func dash_rhythm(probe: SceneTree) -> void:
	var width := 184.0
	var target := Vector2(4.0 * width * 0.5, 4.0 * width * 0.25)
	var shapes: Array[Dictionary] = Arc.build(Vector2.ZERO, target, 1.0, width * 0.5, 1.0, false)
	probe._check_dash_lengths(shapes, 1.0)
	var last_gap: float = shapes[-2]["arc_from"] - shapes[-3]["arc_to"]
	var last_length: float = shapes[-2]["arc_to"] - shapes[-2]["arc_from"]
	var head_gap: float = shapes[-1]["arc_from"] - shapes[-2]["arc_to"]
	print("FEL89 S5 four-tile axis last_gap=%.2fpx last_length=%.2fpx head_gap=%.2fpx" % [last_gap, last_length, head_gap])

static func pending_wall(probe: SceneTree, state: Dictionary) -> void:
	var weaver: Dictionary = state["enemies"][0]
	weaver["type"] = "briar_weaver"
	weaver["footprint"] = Vector2i.ONE
	weaver["pos"] = Vector2i(4, 4)
	weaver["intent"] = _intent("briar_weaver", "thornwall")
	var ally: Dictionary = state["enemies"][1]
	ally["pos"] = Vector2i(4, 3)
	ally["hp"] = 1
	state["player"]["pos"] = Vector2i(7, 4)
	state = Bramble.resolve(probe._engine, state, 0, weaver["intent"]["actions"][0])
	state["turn"] = int(state.get("turn", 1)) + 1
	weaver = state["enemies"][0]
	weaver["intent"] = _intent("briar_weaver", "root_mend")
	var pending: Array[Vector2i] = Areas.pending_wall_tiles(state, weaver)
	var floor: Array[Dictionary]
	var rest: Array[Dictionary]
	Stamps.append_visible(probe._engine, state, weaver, weaver["intent"], {"key": "enemy_1", "alpha": 1.0, "plan": {}}, true, false, true, rest, floor)
	var shown: Dictionary = {PassRed.FLOOR_KEY: floor, Threats.REST_KEY: {"hero_tile": state["player"]["pos"], "threats": rest}}
	probe._send(state, shown)
	var parts: Array = probe._board._threat_connectors.parts_by_key.get("enemy_1", [])
	probe._expect(Bramble.presentation_intent(state, weaver, weaver["intent"])["id"] == "root_mend",
		"The wounded ally keeps Root Mend as the current intent")
	probe._expect(not pending.is_empty() and parts.size() == 1 and parts[0]["kind"] == "shot" and parts[0]["tiles"] == pending,
		"The pending Thornwall keeps its own shot connector while Root Mend is active")
	print("FEL89 PENDING THORNWALL: current=root_mend tiles=%d shot_parts=%d" % [pending.size(), parts.size()])

static func slide(probe: SceneTree, state: Dictionary, shown: Dictionary) -> void:
	shown = shown.duplicate(true)
	shown["reduced_motion"] = false
	shown["show_all_enemy_intents"] = true
	probe._send(state, shown)
	var board: Control = probe._board
	var cache: RefCounted = board._threat_connectors
	var core: Dictionary = cache.air._sources[Connectors.CORE]
	var original: PackedVector2Array = core["enemy_2"].points.duplicate()
	shown["forced_slide_actors"] = ["enemy_2"]
	shown["unit_world_positions"] = {"enemy_2": board.world_position_for_tile(state["enemies"][1]["pos"]) + Vector2.RIGHT}
	probe._send(state, shown)
	probe._expect(core["enemy_2"].modulate.a == 0.0 and core["enemy_3"].modulate.a == 1.0,
		"The sliding source disappears immediately and the other arc stays visible")
	var settled: Dictionary = state.duplicate(true)
	settled["enemies"][1]["pos"] += Vector2i.RIGHT
	shown["forced_resting_actors"] = ["enemy_2"]
	shown.erase("unit_world_positions")
	probe._send(settled, shown)
	probe._expect(core["enemy_2"].modulate.a == 1.0 and core["enemy_2"].points != original,
		"The settled source restores immediately with newly projected geometry")
	shown.erase("forced_slide_actors")
	shown.erase("forced_resting_actors")
	shown["forced_hud_tiles"] = {"enemy_2": settled["enemies"][1]["pos"] + Vector2i.RIGHT}
	shown["unit_world_positions"] = {"enemy_2": board.world_position_for_tile(settled["enemies"][1]["pos"]) + Vector2.RIGHT}
	probe._send(settled, shown)
	probe._expect(core["enemy_2"].modulate.a == 0.0, "Wind's short slide also hides the moving source")
	shown.erase("forced_hud_tiles")
	shown.erase("unit_world_positions")
	probe._send(settled, shown)
	probe._expect(core["enemy_2"].modulate.a == 1.0, "Wind's settled source restores")

	print("FEL89 SLIDE: moving alpha=0, settled alpha=%.1f, settled origin=%s" %
		[core["enemy_2"].modulate.a, cache._groups["enemy_2"]["position"]])

static func _intent(enemy_type: String, intent_id: String) -> Dictionary:
	for intent: Dictionary in Data.enemy_def(enemy_type)["intents"]:
		if intent["id"] == intent_id: return intent.duplicate(true)
	return {}
