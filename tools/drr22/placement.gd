extends "../drr17/live.gd"
## Paired live geometry from the same verified RunScene save.

const Geometry = preload("res://tools/drr05/geometry.gd")
const Support = preload("res://scripts/vaeloryx_cutout/front_support.gd")
const StepDirections := {
	"front_l": Vector2i.DOWN, "front_r": Vector2i.RIGHT,
	"rear_l": Vector2i.UP, "rear_r": Vector2i.LEFT,
}
const TileCounts := [1, 2]
const CycleTolerance := 0.001
var _walk_done: bool

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_dry = true
	_take = "drr22"
	var fixture_dir := _arg(args, "--fixture")
	var result := _arg(args, "--take-result")
	if fixture_dir.is_empty() or result.is_empty() or DisplayServer.get_name() != "headless":
		_fail("supply --fixture and --take-result to the headless probe")
		return
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Progression.set_run_storage_path(fixture_dir.path_join("current_run.save"))
	Progression.set_storage_path(fixture_dir.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr22-placement.save")
	Progression.set_storage_path("user://drr22-placement-profile.json")
	if _base.get("dragon_inspection", {}).get("id") != "vaeloryx" or not await _mount(_base.duplicate(true)):
		_fail("could not mount the verified encounter")
		return
	var board: Control = _scene.get("board_view")
	var state: Dictionary = _scene.get("_combat_state").duplicate(true)
	var receipt := {"size": [SIZE.x, SIZE.y], "ui_scale": 1.0, "fight": {}, "walk": {},
		"fixture": _base["inspection_fixture"]["state_contract"]["run_state_sha256"]}
	if args.has("--fit"):
		var bounds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_arg(args, "--bounds")))
		receipt["fit"] = await preload("fit.gd").measure(self, board, state, bounds)
	else:
		var fight: Dictionary = await _fight(board, state, false)
		if fight.size() != VIEW_OFFSETS.size():
			_fail("incomplete fight geometry")
			return
		receipt["fight"] = fight
		receipt["placement"] = _roster(board, state, args.has("--base"))
		receipt["profiles"] = _without_vaeloryx(ActorPresentation.PROFILES)
		receipt["contacts"] = _without_vaeloryx(ActorPresentation.GROUND_CONTACT)
		receipt["cache"] = _shadow_inventory(board)
	if not args.has("--fit"):
		for view: String in VIEW_OFFSETS:
			var actor := _submit(board, state, _boss(state), view)
			var hero: Dictionary = Geometry.unit(board, "player")
			receipt["fight"][view]["art_scale"] = float(board.call("_unit_art_scale", actor)) * ActorPresentation.facing_scale_ratio("vaeloryx", view.get_slice("_", 0))
			receipt["fight"][view]["hero_body"] = _painted_rect(board, hero)
			receipt["fight"][view]["footprint"] = Geometry.pair(board.get_global_transform_with_canvas() * Vector2(board.call("_unit_center", actor)))
			for tiles: int in TileCounts:
				var take: Dictionary = await _walk(board, state, view, tiles)
				if take.is_empty():
					_fail("incomplete walk %s %d" % [view, tiles])
					return
				receipt["walk"]["%s_%d" % [view, tiles]] = take
	var file := FileAccess.open(result, FileAccess.WRITE)
	if file == null:
		_fail("could not write placement receipt")
		return
	file.store_string(JSON.stringify(receipt, "\t", true, true))
	file.close()
	print("DRR22 LIVE receipt=" + result)
	quit()

func _placement(board: Control, unit: Dictionary) -> Dictionary:
	var row: Dictionary = super._placement(board, unit)
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var center: Vector2 = board.call("_unit_center", unit)
	row["hud"] = _rect_values(transform * Rect2(board.call("_unit_health_bar_rect", unit, center)))
	row["clearance"] = _rect_values(transform * Rect2(board.call("_enemy_hud_actor_clear_rect", unit, center)))
	row["shadow"] = _shadow(board, unit, false)
	var contact = board.get("_unit_ground_contact")
	var renderer: Node = board.call("unit_cutout_renderer", unit)
	var facing: String = renderer.get("facing") if is_instance_valid(renderer) else "front"
	var mirrored: bool = renderer.get("mirrored") if is_instance_valid(renderer) else false
	if contact != null and ActorPresentation.GROUND_CONTACT.has(unit["type"]):
		var body: Rect2 = board.call("_unit_draw_rect_for_center", unit, center)
		var mesh: ArrayMesh = contact.mesh_for(unit["type"], facing, body.size)
		if mesh != null:
			row["contact"] = [str(transform * contact.root_transform(center, mirrored)), var_to_str(mesh.surface_get_arrays(0)).sha256_text()]
	return row

func _roster(board: Control, state: Dictionary, baseline: bool) -> Dictionary:
	var rows: Dictionary = super._roster(board, state, baseline)
	for view: String in VIEW_OFFSETS:
		_submit(board, state, _boss(state), view)
		var hero: Dictionary = Geometry.unit(board, "player")
		if not rows["enemies"].has("player"):
			rows["enemies"]["player"] = {}
		rows["enemies"]["player"][view] = _placement(board, hero)
	return rows

func _painted_rect(board: Control, unit: Dictionary) -> Array:
	var body: Rect2 = board.call("_unit_draw_rect", unit)
	var texture: Texture2D = board.call("_unit_hud_anchor_texture", unit)
	var paint := Rect2(texture.get_image().get_used_rect())
	var scale: Vector2 = body.size / Vector2(texture.get_size())
	return _rect_values(board.get_global_transform_with_canvas() * Rect2(body.position + paint.position * scale, paint.size * scale))

func _walk(board: Control, initial: Dictionary, view: String, tiles: int) -> Dictionary:
	var state: Dictionary = initial.duplicate(true)
	var enemy: Dictionary = _boss(state)
	state["enemies"] = [enemy]
	state["umbra"]["stage"] = "clear"
	var direction: Vector2i = StepDirections[view]
	var origin: Vector2i = enemy["pos"]
	var path: Array[Vector2i]
	for index: int in range(tiles + 1):
		path.append(origin + direction * index)
		if not Combat.new()._enemy_can_occupy_anchor(state, enemy, path[index], {}):
			return {}
	# Keep the hero beside the route, clear of the swept footprint.
	state["player"]["pos"] = origin + (Vector2i(0, 2) if direction.x != 0 else Vector2i(2, 0))
	_scene.set("_combat_state", state)
	_scene.call("_render_board_state", state, {}, true)
	var actor_key := "enemy_%d" % enemy["id"]
	_walk_done = false
	_scene.set("_animation_lock", true)
	_play_walk(state, actor_key, path)
	var planted: Dictionary = {}
	var previous: float = -1.0
	var drift: float = 0.0
	var stance_samples: int = 0
	var segment_ends: int = 0
	for frame: int in WAIT_FRAMES:
		await _frame()
		var motion: Dictionary = board.presentation.get("vaeloryx_motion", {}).get(actor_key, {})
		if motion.is_empty():
			if _walk_done:
				break
			continue
		var phase: float = motion["phase"]
		if phase == previous:
			continue
		if phase < previous:
			planted.clear()
		previous = phase
		var actor: Dictionary = board.call("_units_by_key", board.call("_visible_units")).get(actor_key, {})
		if actor.is_empty() or not _facing_matches(board, actor, view):
			return {}
		var renderer: Node = board.call("unit_cutout_renderer", actor)
		var transform: Transform2D = board.get_global_transform_with_canvas()
		# The submitted draw rectangle includes render-time pixel alignment.
		var draw: Rect2 = board.call("_unit_texture_draw_rect", actor, board.call("_unit_center", actor))
		var canvas_size := Vector2(renderer.get("viewport").size)
		var rig: Node2D = renderer.rigs[renderer.facing]
		for foot: String in Support.FEET:
			var step: Dictionary = VaeloryxMotion.walk_foot_state(fposmod(phase, 1.0), foot, rig.layout, renderer.facing)
			if not step["contact"]:
				planted.erase(foot)
				continue
			var sole: Array = rig.layout["landmarks"]["sole_" + foot]
			var offset := Vector2(sole[0], sole[1]) - Support.point(rig.layout, foot)
			var canvas: Vector2 = (rig.bones[foot] as Bone2D).to_global(offset)
			var world: Vector2 = transform * (draw.position + canvas * draw.size / canvas_size)
			var stance_start: float = phase - float(step["cycle_phase"])
			if planted.has(foot) and absf(stance_start - float(planted[foot]["start"])) <= CycleTolerance:
				drift = maxf(drift, world.distance_to(planted[foot]["world"]))
				stance_samples += 1
			else:
				planted[foot] = {"start": stance_start, "world": world}
		var center: Vector2 = board.presentation.get("unit_world_positions", {}).get(actor_key, Vector2.INF)
		if segment_ends < tiles and center.distance_to(board.call("world_position_for_unit_origin", actor, path[segment_ends + 1])) < CycleTolerance:
			if absf(phase - roundf(phase)) > CycleTolerance:
				return {}
			segment_ends += 1
	_scene.set("_animation_lock", false)
	if not _walk_done or stance_samples == 0 or segment_ends != tiles:
		print("DRR22 WALK TRACE ", view, " ", tiles, " done=", _walk_done, " stance=", stance_samples, " ends=", segment_ends)
		return {}
	return {"drift": drift, "stance_samples": stance_samples, "whole_segments": segment_ends}

func _play_walk(state: Dictionary, actor_key: String, path: Array[Vector2i]) -> void:
	await _scene.call("_animate_actor_along_path", state, actor_key, path, {})
	_walk_done = true
