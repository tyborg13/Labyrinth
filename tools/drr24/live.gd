extends "res://tools/drr19/live.gd"
## Matched live placement receipts and actual RunScene travel.

const Actor = preload("res://scripts/actor_presentation.gd")
const Bosses = preload("res://scripts/dragon_boss_library.gd")
const Facing = preload("res://scripts/enemy_cutout_facing.gd")
const Fit = preload("fit.gd")
const DIRECTIONS := [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]
const TEST_ROUTE_ORIGIN := Vector2i(3, 3)
const TEST_HERO_TILE := Vector2i(6, 6)

var _walk_finished := false

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var fixture: String = _arg(args, "--fixture")
	var destination: String = _arg(args, "--take-result")
	if fixture.is_empty() or destination.is_empty() or DisplayServer.get_name() != "headless":
		_fail("expected headless runner, fixture directory and receipt path")
		return
	_dry = true
	_take = "idle_front"
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Progression.set_run_storage_path(fixture.path_join("current_run.save"))
	Progression.set_storage_path(fixture.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr24-live.save")
	Progression.set_storage_path("user://drr24-profile.json")
	if _base.get("dragon_inspection", {}).get("id") != "vyraketh" or not await _mount(_fixture()):
		_fail("could not mount Vyraketh fight")
		return
	var board: Control = _scene.get("board_view")
	var state: Dictionary = _scene.get("_combat_state").duplicate(true)
	var fight: Dictionary = await _fight(board, state, false)
	if fight.size() != DIRECTIONS.size():
		_fail("incomplete fight samples")
		return
	var hero: Dictionary = _unit(board, "player")
	var density: Dictionary = {}
	var hero_texture: Texture2D = board.call("_unit_hud_anchor_texture", hero)
	if hero_texture == null:
		_fail("missing prepared hero rest texture")
		return
	var hero_image: Image = hero_texture.get_image()
	for kind: String in Bosses.ELEMENTAL_BOSS_IDS + [Bosses.SHADOW_BOSS_ID, "player"]:
		density[kind] = board.call("source_pixel_scale_for_type", kind)
	var hero_height: float = hero_image.get_used_rect().size.y * float(density["player"])
	var hero_rect: Dictionary = _placement(board, hero)
	var placement: Dictionary = _roster(board, state)
	if placement.is_empty():
		_fail("incomplete placement samples")
		return
	var walk: Dictionary = await _measure_walks(board, state)
	if walk.size() != 8:
		_fail("missing one or more walk approaches")
		return
	var fit: Dictionary = {}
	if args.has("--fit"):
		_scene.call("_render_board_state", state, {})
		fit = Fit.run(board, _scene, state, int(_base["seed"]), {})
	var file := FileAccess.open(destination, FileAccess.WRITE)
	if file == null:
		_fail("could not write live proof receipt")
		return
	file.store_string(JSON.stringify({
		"fight": fight, "size": [SIZE.x, SIZE.y], "ui_scale": 1.0,
		"fixture": _base["inspection_fixture"]["state_contract"]["run_state_sha256"],
		"placement": placement, "profiles": _without_vyraketh(Actor.PROFILES),
		"contacts": _without_vyraketh(Actor.GROUND_CONTACT), "cache": _shadow_inventory(board),
		"hero": hero_rect, "hero_height": hero_height, "density": density, "walk": walk, "fit": fit,
	}, "\t", true, true))
	file.close()
	var fit_ok: bool = not args.has("--fit") or (fit.size() == Bosses.ELEMENTAL_BOSS_COUNT and not fit.values().any(
		func(row: Dictionary) -> bool: return not row["ok"]))
	print("DRR24 LIVE views=%d routes=%d fit_depths=%d fit=%s" %
		[fight.size(), walk.size(), fit.size(), "PASS" if fit_ok else "FAIL"])
	quit(int(not fit_ok))

func _unit(board: Control, kind: String) -> Dictionary:
	for unit: Dictionary in board.call("_visible_units"):
		if unit["type"] == kind:
			return unit
	return {}

func _placement(board: Control, unit: Dictionary) -> Dictionary:
	var row: Dictionary = super._placement(board, unit)
	var center: Vector2 = board.call("_unit_center", unit)
	var transform: Transform2D = board.get_global_transform_with_canvas()
	row["health"] = _rect_values(transform * Rect2(board.call("_unit_health_bar_rect", unit, center)))
	row["clearance"] = _rect_values(transform * Rect2(board.call("_enemy_hud_actor_clear_rect", unit, center)))
	row["shadow"] = _shadow(board, unit, false)
	return row

func _shadow_inventory(board: Control) -> Dictionary:
	var result: Dictionary = super._shadow_inventory(board)
	result.erase(FRONT_REST)
	return result

func _measure_walks(board: Control, initial: Dictionary) -> Dictionary:
	var results: Dictionary = {}
	for delta: Vector2i in DIRECTIONS:
		var view: Dictionary = Facing.direction_for_delta(delta)
		var label: String = "%s_%s" % [view["facing"], "r" if view["mirrored"] else "l"]
		for length: int in [1, 2]:
			var state: Dictionary = initial.duplicate(true)
			var enemy: Dictionary = _boss(state)
			enemy["pos"] = TEST_ROUTE_ORIGIN
			state["enemies"] = [enemy]
			state["player"]["pos"] = TEST_HERO_TILE
			state["traps"] = []
			state["terrain"] = []
			state["surfaces"] = {}
			_scene.set("_combat_state", state)
			_scene.call("_render_board_state", state, {})
			var actor: Dictionary = _unit(board, "vyraketh")
			var path: Array[Vector2i]
			for tile: int in range(length + 1):
				path.append(TEST_ROUTE_ORIGIN + tile * delta)
			_walk_finished = false
			_play_walk(state, actor["key"], path)
			var drift: float = 0.0
			var samples: int = 0
			var last_center := Vector2.INF
			var prior: Dictionary = {}
			var per_cycle: float = 0.0
			var min_support: int = 4
			for tick: int in WAIT_FRAMES:
				await _frame()
				var pose: Dictionary = _snapshot()
				if pose.get("clip") == "walk":
					if pose["facing"] != view["facing"] or pose["mirrored"] != view["mirrored"]:
						return {}
					var body: Dictionary = _unit(board, "vyraketh")
					var center: Vector2 = board.call("_unit_center", body)
					if center != last_center:
						last_center = center
						samples += 1
						per_cycle = float(pose["travel_per_cycle"])
						var stance: Dictionary = _walk_support(pose["facing"], pose["phase"])
						min_support = mini(min_support, stance.size())
						var current: Dictionary = {}
						for foot: String in stance:
							var sample: Dictionary = stance[foot]
							var point: Vector2 = sample["world"]
							var first: Vector2 = point
							if prior.has(foot) and sample["phase"] >= prior[foot]["phase"]:
								first = prior[foot]["first"]
							drift = maxf(drift, first.distance_to(point))
							current[foot] = {"first": first, "phase": sample["phase"]}
						prior = current
				if _walk_finished:
					break
			if samples == 0 or not _walk_finished:
				return {}
			var tile_distance: float = (Vector2(board.call("_tile_center", delta)) - Vector2(board.call("_tile_center", Vector2i.ZERO))).length()
			var cycles: float = tile_distance / float(board.call("source_pixel_scale_for_type", "vyraketh")) / per_cycle
			results["%s_%d" % [label, length]] = {
				"drift": drift, "samples": samples, "cycles": cycles, "supports": min_support,
				"arrival": last_center.distance_to(board.call("world_position_for_unit_origin", actor, path[-1])),
			}
	return results

func _play_walk(state: Dictionary, actor_key: String, path: Array[Vector2i]) -> void:
	await _scene.call("_animate_actor_along_path", state, actor_key, path, {})
	_walk_finished = true
