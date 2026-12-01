extends "../drr16/fight.gd"
## Real gameplay canvas, with a held rest and matched travel witnesses.

const Geometry = preload("res://tools/drr05/geometry.gd")
const Renderer = preload("res://scripts/vaeloryx_cutout/renderer.gd")
const Offsets := {"front_l": Vector2i(0, 2), "front_r": Vector2i(2, 0),
	"rear_l": Vector2i(0, -1), "rear_r": Vector2i(-1, 0)}
const Directions := {"front_l": Vector2i.DOWN, "front_r": Vector2i.RIGHT,
	"rear_l": Vector2i.UP, "rear_r": Vector2i.LEFT}
const WalkFrames: int = 8
const StrikePhase: float = VaeloryxMotion.CONTACT
const FarForeAnkle := "claw_fore_far"
const CaptureDirectory := "user://probes/drr27_native"

var _dragon: String
var _strike_done: bool
var _rear_walk_foot: Array[Dictionary]

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_dry = args.has("--dry-run")
	_take = "drr22"
	var view := _arg(args, "--view")
	var fixture := _arg(args, "--fixture")
	var receipt := _arg(args, "--take-result")
	if not Offsets.has(view) or fixture.is_empty() or receipt.is_empty() or _dry != (DisplayServer.get_name() == "headless"):
		_fail("supply a view, verified fixture and receipt path")
		return
	if _dry:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Progression.set_run_storage_path(fixture.path_join("current_run.save"))
	Progression.set_storage_path(fixture.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr27-native.save")
	Progression.set_storage_path("user://drr27-native-profile.json")
	_dragon = str(_base.get("dragon_inspection", {}).get("id", ""))
	if _dragon not in ["vaeloryx", "noctyrax", "zekarion"]:
		_fail("fixture must contain Vaeloryx, Noctyrax or Zekarion")
		return
	var run := _base.duplicate(true)
	var state: Dictionary = run["combat_state"]
	var boss := _boss(state)
	var origin: Vector2i = boss["pos"]
	state["player"]["pos"] = origin + Offsets[view]
	state["umbra"]["stage"] = "clear"
	if _dragon == "vaeloryx":
		for entry: Dictionary in state["turn_queue"]:
			var id: int = entry.get("enemy_id", -1)
			if id >= 0:
				entry["time"] = ENEMY_NEXT_TIME if id == boss["id"] else HELPERS_NEXT_TIME
		var combat := Combat.new()
		Cases._declare(combat, state, boss, "razor_dive", int(run["seed"]))
		var intent: Dictionary = _boss(state)["intent"]
		if intent["id"] != "razor_dive":
			_fail("Razor Dive was not declared")
			return
		# The swept area's planner needs only one orientation. For the
		# matched witnesses, hold the normal action's art heading on each
		# requested axis while preserving its real geometry and outcome.
		for action: Dictionary in intent["actions"]:
			if action.get("committed_shape") == "swept_path":
				action["declared_direction"] = Directions[view]
	var state_hash := JSON.stringify(state, "", true, true).sha256_text()
	if not await _mount(run):
		_fail("could not mount " + _dragon)
		return
	var board: Control = _scene.get("board_view")
	var live: Dictionary = _scene.get("_combat_state").duplicate(true)
	var renderer := _renderer()
	var fx: Node = renderer.get("body_fx") if "body_fx" in renderer else null
	if fx != null:
		fx.rng.seed = FX_SEED
		fx.reset_particles()
	if _dragon == "vaeloryx" and not _matches(view):
		_fail("adjacent hero did not select " + view)
		return
	renderer.set_process(false)
	var rig: Node2D = renderer.rigs[renderer.get("facing")]
	rig.apply_pose("rest", 0.0)
	(renderer.get("viewport") as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	await _frame()
	var rest_receipt: Dictionary = _pose_and_rect(board)
	if not _shot("rest"):
		return
	if _dragon == "vaeloryx":
		var walk_ok: bool = await _walk_strip(board, live, view)
		if not walk_ok:
			_fail("incomplete walk strip")
			return
		_scene.set("_combat_state", live)
		_scene.call("_render_board_state", live, {}, true)
		renderer.set_process(true)
		await _frame()
		var strike_ok: bool = await _strike(live, view)
		if not strike_ok:
			_fail("Razor Dive did not reach contact in " + view)
			return
	var file := FileAccess.open(receipt, FileAccess.WRITE)
	if file == null:
		_fail("could not write native witness receipt")
		return
	file.store_string(JSON.stringify({"dragon": _dragon, "view": view, "state": state_hash,
		"rest": rest_receipt, "images": _saved_images, "rear_walk_foot": _rear_walk_foot}, "\t", true, true))
	file.close()
	print("DRR27 CAPTURE %s dragon=%s view=%s images=%d PASS" % ["DRY RUN" if _dry else "NATIVE", _dragon, view, _saved_images.size()])
	quit()

func _boss(state: Dictionary) -> Dictionary:
	for actor: Dictionary in state["enemies"]:
		if actor["type"] == _dragon:
			return actor
	return {}

func _renderer() -> Node:
	var board: Control = _scene.get("board_view")
	var actor := Geometry.unit(board, _dragon)
	return board.call("unit_cutout_renderer", actor) if not actor.is_empty() else null

func _matches(view: String) -> bool:
	var renderer := _renderer()
	return is_instance_valid(renderer) and renderer.get("facing") == view.get_slice("_", 0) and renderer.get("mirrored") == view.ends_with("_r")

func _pose_and_rect(board: Control) -> Dictionary:
	var actor := Geometry.unit(board, _dragon)
	var body: Rect2 = board.get_global_transform_with_canvas() * Rect2(board.call("_unit_draw_rect", actor))
	return {"facing": _renderer().get("facing"), "mirrored": _renderer().get("mirrored"),
		"hero": str(board.combat_state["player"]["pos"]), "body": _rect_values(body)}

func _walk_strip(board: Control, initial: Dictionary, view: String) -> bool:
	var state := initial.duplicate(true)
	var boss := _boss(state)
	var direction: Vector2i = Directions[view]
	var destination: Vector2i = boss["pos"]
	var origin: Vector2i = destination - direction
	var hero: Vector2i = state["player"]["pos"]
	var occupied: Dictionary = {}
	for enemy: Dictionary in state["enemies"]:
		if enemy["id"] != boss["id"]:
			for cell: Vector2i in Combat.new()._enemy_footprint_tiles(enemy):
				occupied[cell] = true
	if not Combat.new()._enemy_can_occupy_anchor(state, boss, origin, occupied, hero):
		return false
	boss["pos"] = origin
	var key := "enemy_%d" % boss["id"]
	var from: Vector2 = board.call("world_position_for_unit_origin", boss, origin)
	var to: Vector2 = board.call("world_position_for_unit_origin", boss, destination)
	var source := (to - from) / float(board.call("vaeloryx_source_pixel_scale"))
	var draw_tile: Vector2i = board.call("draw_tile_for_unit_origin", boss, destination)
	_scene.set("_combat_state", state)
	for index: int in WalkFrames:
		# Use the production walk sampler at the same resolved tile fractions
		# on both checkouts, independent of display-frame scheduling.
		var fraction: float = float(index + 1) / WalkFrames
		var presentation: Dictionary = _scene.call("_movement_actor_frame_presentation", {}, key,
			from.lerp(to, fraction), draw_tile, destination)
		presentation["vaeloryx_motion"] = {key: Renderer.walk_motion(direction, 0.0, fraction, source)}
		_scene.call("_render_board_state", state, presentation, true)
		await _frame()
		if not _matches(view) or _snapshot().get("clip") != "walk" or not _shot("walk_%02d" % (index + 1)):
			return false
		if view.begins_with("rear"):
			var witness := _far_fore_foot(board, key)
			if witness.is_empty():
				return false
			_rear_walk_foot.append(witness)
	if view.begins_with("rear"):
		print("DRR27 FOOT WALK WITNESS view=%s frames=%d" % [view, _rear_walk_foot.size()])
	return true

func _far_fore_foot(board: Control, key: String) -> Dictionary:
	var unit: Dictionary = board.call("_units_by_key", board.call("_visible_units")).get(key, {})
	if unit.is_empty():
		return {}
	var renderer: Node = board.call("unit_cutout_renderer", unit)
	var rig: Node2D = renderer.rigs["rear"]
	var ankle: Bone2D = rig.bones[FarForeAnkle]
	var draw: Rect2 = board.call("_unit_texture_draw_rect", unit, board.call("_unit_center", unit))
	var canvas: Vector2 = Vector2(renderer.viewport.size)
	var to_screen: Transform2D = board.get_global_transform_with_canvas()
	var point: Vector2 = to_screen * (draw.position + ankle.global_position * draw.size / canvas)
	if not Rect2(Vector2.ZERO, Vector2(SIZE)).has_point(point):
		return {}
	return {"center": Geometry.pair(point), "phase": renderer.snapshot()["phase"],
		"bones": Geometry.bones(rig, true)}

func _strike(state: Dictionary, view: String) -> bool:
	var boss: Dictionary = _boss(state)
	var index: int = state["enemies"].find(boss)
	var resolved: Dictionary = Combat.new().resolve_enemy_turn_with_steps(state.duplicate(true), index, true, false)
	var steps: Array = resolved["steps"]
	if not steps.any(func(step: Dictionary) -> bool: return step.get("kind") in ["melee", "aoe"]):
		print("DRR27 STRIKE resolver steps=", steps.map(func(step: Dictionary) -> String: return str(step.get("kind", ""))))
		return false
	_scene.set("_animation_lock", true)
	_strike_done = false
	_play_steps(state.duplicate(true), steps, resolved["state"])
	var saved: bool = false
	var clips: Dictionary = {}
	for frame: int in WAIT_FRAMES:
		await _frame()
		var pose := _snapshot()
		var clip: String = str(pose.get("clip", ""))
		clips[clip] = maxf(float(clips.get(clip, 0.0)), float(pose.get("phase", 0.0)))
		if not saved and pose.get("clip") == "dive" and float(pose["phase"]) >= StrikePhase:
			if not _matches(view):
				print("DRR27 STRIKE expected=", view, " pose=", pose)
				return false
			saved = _shot("razor_dive")
		if _strike_done:
			if not saved:
				print("DRR27 STRIKE missing contact view=", view, " phases=", clips)
			return saved
	print("DRR27 STRIKE playback wait expired view=", view, " phases=", clips,
		" step=", _scene.get("_hero_facing").enemy_step.get("kind", ""))
	return saved

func _play_steps(state: Dictionary, steps: Array, resolved: Dictionary) -> void:
	await _scene.call("_animate_enemy_phase_steps", state, steps, resolved)
	_scene.set("_animation_lock", false)
	_strike_done = true

func _shot(label: String) -> bool:
	var filename := label + ".png"
	if _surface.size != SIZE:
		_fail("capture SubViewport is not 1920x1080")
		return false
	if not _dry:
		var image: Image = _surface.get_texture().get_image()
		if image == null or image.get_size() != SIZE or DirAccess.make_dir_recursive_absolute(CaptureDirectory) != OK or image.save_png(CaptureDirectory.path_join(filename)) != OK:
			_fail("could not save exact-size witness " + filename)
			return false
	_saved_images[filename] = [SIZE.x, SIZE.y]
	return true
