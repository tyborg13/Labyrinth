extends "res://tests/pre_battle_fixture.gd"
## Capture matched RunScene witnesses, with a headless mode for live gait measurements.

const Combat = preload("res://scripts/combat_engine.gd")
const Cases = preload("res://tools/fx18/cases.gd")
const FixedPacing = preload("res://tools/fx15/native_capture.gd").FixedPacing
const Motion = preload("res://scripts/noctyrax_cutout/motion.gd")
const NOCTYRAX := "noctyrax"
const THAROKH := "tharokh"
const BOSS_ORIGIN := Vector2i(4, 3)
const VIEW_DELTAS := {"front_l": Vector2i.DOWN, "front_r": Vector2i.RIGHT,
	"rear_l": Vector2i.UP, "rear_r": Vector2i.LEFT}
const STRIKE_VIEW := "rear_l"
const WALK_VIEW := "rear_l"
const WALK_IMAGES := 8
const STRIKE_PHASE := 0.50
const WAIT_FRAMES := 600
const FPS := 60
const CAPTURES := "user://probes/drr23"
const PADDING := Vector2(128, 128)
const CYCLE_EPSILON := 0.002
const FLOAT_NOISE := 0.0001

var _scene: Node
var _board: Control
var _baseline: Dictionary
var _dry: bool
var _done: bool
var _enemy_type: String
var _images: Dictionary

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dry = args.has("--dry-run")
	_enemy_type = THAROKH if args.has("--reference") else NOCTYRAX
	if _dry != (DisplayServer.get_name() == "headless") or (not _dry and OS.get_environment("LABYRINTH_CEL_LOOK") != "all"):
		_finish_with_error("Use native.sh or its headless rehearsal.")
		return
	_setup()
	var fixture: String = _arg(args, "--fixture")
	var receipt: String = _arg(args, "--receipt")
	if fixture.is_empty() or receipt.is_empty():
		_finish_with_error("Supply the verified fixture directory and a receipt file.")
		return
	ProgressionStore.set_run_storage_path(fixture.path_join("current_run.save"))
	ProgressionStore.set_storage_path(fixture.path_join("progression.json"))
	_baseline = ProgressionStore.load_saved_run()
	var profile: Dictionary = ProgressionStore.load_data()
	ProgressionStore.set_run_storage_path("user://drr23-capture.save")
	ProgressionStore.set_storage_path("user://drr23-capture-profile.json")
	if _baseline.get("dragon_inspection", {}).get("id") != _enemy_type:
		_finish_with_error("Fixture dragon mismatch.")
		return
	for prompt: String in preload("res://scripts/contextual_combat_tutorial.gd").prompt_ids():
		profile = preload("res://scripts/contextual_combat_tutorial.gd").resolve_progression(profile, prompt)
	_baseline["progression"] = profile
	var preferences: Dictionary = Settings.default_settings()
	preferences["display_mode"] = Settings.DISPLAY_WINDOWED
	preferences["ui_scale"] = 1.0
	preferences["combat_speed"] = Settings.COMBAT_NORMAL
	preferences["reduced_motion"] = false
	Settings.save_settings(preferences)
	if not ProgressionStore.save_data(profile) or not ProgressionStore.save_run_state(_baseline):
		_finish_with_error("Could not mount the verified fixture in isolated storage.")
		return
	root.set_meta("labyrinth_resume_saved_run", true)
	_scene = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	if _dry:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	_scene.get("_combat_pacing").free()
	var pacing := FixedPacing.new()
	_scene.set("_combat_pacing", pacing)
	pacing.install(_scene)
	_viewport.add_child(_scene)
	_scene.call("_close_dialogue")
	_board = _scene.get("board_view")
	if not await _ready_to_capture():
		_finish_with_error("Could not open the encounter at 1920x1080/100% normal motion.")
		return
	var fixture_hash: String = _baseline["inspection_fixture"]["state_contract"]["run_state_sha256"]
	var result := {"fixture": fixture_hash, "size": [PROBE_VIEWPORT.x, PROBE_VIEWPORT.y],
		"ui_scale": 1.0, "reduced_motion": false, "states": {}, "walk": {}}
	var views: Array[String]
	views.assign(VIEW_DELTAS.keys() if _enemy_type == NOCTYRAX else ["front_l"])
	for view: String in views:
		var state: Dictionary = _state(view, false)
		if state.is_empty():
			_finish_with_error("No legal adjacent hero setup for " + view)
			return
		_submit(state, _enemy_type == NOCTYRAX)
		var actor: Dictionary = _visible_actor()
		var renderer: Node = _board.call("unit_cutout_renderer", actor)
		if renderer == null or not _view_matches(renderer, view):
			_finish_with_error("Rest facing mismatch for " + view)
			return
		if _enemy_type == NOCTYRAX:
			var hud: Rect2 = _board.call("enemy_intent_visual_global_rect", actor["key"])
			if not hud.has_area():
				_finish_with_error("Expanded Noctyrax HUD is missing at rest in " + view)
				return
			# Sample the unmodified idle clip at its rest phase. Keep normal
			# motion settings on for both the encounter and all action takes.
			renderer.set_process(false)
			renderer.set("_idle_seconds", 0.0)
			renderer.call("_apply_pose")
		result["states"][view] = _state_hash(state)
		await _save("rest_" + view)
		renderer.set_process(true)
	if _enemy_type == NOCTYRAX:
		var strike_hash: String = await _claw()
		if strike_hash.is_empty():
			_finish_with_error("Could not observe Noctyrax's resolved claw at contact.")
			return
		result["states"]["claw"] = strike_hash
		for view: String in views:
			for tiles: int in ([1, 2] if _dry else [1] if view == WALK_VIEW else []):
				var row: Dictionary = await _walk(view, tiles)
				if row.is_empty():
					_finish_with_error("Incomplete live walk %s %d" % [view, tiles])
					return
				result["walk"]["%s/%d" % [view, tiles]] = row
	if _failed:
		quit(1)
		return
	result["images"] = _images
	var file := FileAccess.open(receipt, FileAccess.WRITE)
	if file == null:
		_finish_with_error("Could not write the capture receipt.")
		return
	file.store_string(JSON.stringify(result, "\t", true, true))
	file.close()
	print("DRR23 CAPTURE %s dragon=%s images=%d walks=%d PASS" %
		["DRY" if _dry else "NATIVE", _enemy_type, _images.size(), result["walk"].size()])
	quit()

func _ready_to_capture() -> bool:
	for index: int in WAIT_FRAMES:
		await process_frame
		if not bool(_scene.call("initial_presentation_is_ready")) or bool(_scene.get("_animation_lock")) or _visible_actor().is_empty():
			continue
		return _scene.get_viewport_rect().size == Vector2(PROBE_VIEWPORT) 			and not bool(_scene.call("_reduced_motion_enabled"))
	return false

func _state(view: String, walking: bool) -> Dictionary:
	var state: Dictionary = _baseline["combat_state"].duplicate(true)
	var actor: Dictionary = _dragon(state)
	var direction: Vector2i = VIEW_DELTAS[view]
	var origin: Vector2i = BOSS_ORIGIN if _enemy_type == NOCTYRAX else actor["pos"]
	actor["pos"] = origin
	var hero_direction: Vector2i = -direction if walking else direction
	var hero_delta: Vector2i = hero_direction * (2 if hero_direction.x > 0 or hero_direction.y > 0 else 1)
	var hero_tile: Vector2i = origin + hero_delta
	var grid: Array = state["grid"]
	if not _board.call("_tile_in_grid", grid, hero_tile):
		return {}
	state["player"]["pos"] = hero_tile
	state.get("umbra", {})["stage"] = "clear"
	return state

func _walk(view: String, tiles: int) -> Dictionary:
	var state: Dictionary = _state(view, true)
	if state.is_empty():
		return {}
	var boss: Dictionary = _dragon(state)
	var key: String = "enemy_%d" % boss["id"]
	var origin: Vector2i = boss["pos"]
	var direction: Vector2i = VIEW_DELTAS[view]
	var path: Array[Vector2i]
	for index: int in range(tiles + 1):
		var tile: Vector2i = origin + direction * index
		if not Combat.new()._enemy_can_occupy_anchor(state, boss, tile, {}):
			printerr("Illegal rehearsal walk origin: ", tile)
			return {}
		path.append(tile)
	_submit(state)
	var actor: Dictionary = _visible_actor()
	var start: Vector2 = _board.call("world_position_for_unit_origin", actor, path[0])
	var finish: Vector2 = _board.call("world_position_for_unit_origin", actor, path[-1])
	var screen_xform: Transform2D = _board.get_global_transform_with_canvas()
	var planted: Dictionary = {}
	var drift: float = 0.0
	var cycles: float = 0.0
	var last_position := Vector2.INF
	var last_phase: float = 0.0
	var samples: int = 0
	var images: int = 0
	var last_progress: float = 0.0
	var capture_strip: bool = view == WALK_VIEW and tiles == 1
	_done = false
	_play_walk(state, key, path)
	for index: int in WAIT_FRAMES:
		await process_frame
		var positions: Dictionary = _board.presentation.get("unit_world_positions", {})
		if not positions.has(key):
			if _done: break
			continue
		var center: Vector2 = positions[key]
		if center == last_position:
			if _done: break
			continue
		last_position = center
		var renderer: Node = _board.call("unit_cutout_renderer", actor)
		var snapshot: Dictionary = renderer.call("snapshot")
		if snapshot["clip"] != "walk" or not _view_matches(renderer, view):
			return {}
		var progress: float = start.distance_to(center) / start.distance_to(finish)
		last_progress = progress
		var phase: float = snapshot["phase"]
		var travel: float = snapshot["travel_per_cycle"]
		var rect: Rect2 = _board.call("_unit_draw_rect_for_center", actor, center)
		var scale: float = rect.size.x / 255.0
		cycles = start.distance_to(finish) / (travel * scale)
		drift = maxf(drift, _support_drift(renderer, phase, rect, screen_xform, planted))
		last_phase = phase
		samples += 1
		if capture_strip and progress + FLOAT_NOISE >= float(images + 1) / WALK_IMAGES:
			await _save("walk_%02d" % images)
			images += 1
		if _done: break
	if samples < 2 or not _done or absf(last_progress - 1.0) > CYCLE_EPSILON 		or absf(cycles / tiles - roundf(cycles / tiles)) > CYCLE_EPSILON 		or minf(last_phase, 1.0 - last_phase) > CYCLE_EPSILON or (capture_strip and images != WALK_IMAGES):
		printerr("Walk sample mismatch: ", {"samples": samples, "images": images, "cycles": cycles,
			"progress": last_progress, "phase": last_phase, "done": _done})
		return {}
	return {"max_drift": drift, "cycles": roundi(cycles), "samples": samples, "state": _state_hash(state)}

func _play_walk(state: Dictionary, key: String, path: Array[Vector2i]) -> void:
	await _scene.call("_animate_actor_along_path", state, key, path, {"umbra_action_visible_actor_keys": [key]})
	_done = true

func _support_drift(renderer: Node, phase: float, rect: Rect2, to_screen: Transform2D, planted: Dictionary) -> float:
	var facing: String = renderer.get("facing")
	var rig: Node2D = renderer.get("rigs")[facing]
	var layout: Dictionary = rig.get("layout")
	var drift: float = 0.0
	for leg: String in Motion.LIMBS:
		var foot: String = "claw_" + leg
		var step: Dictionary = Motion.walk_foot_state(phase, foot, layout, facing)
		if not bool(step["contact"]):
			planted.erase(foot)
			continue
		var sole: Array = layout["landmarks"]["sole_" + leg]
		var bind: Array = layout["joints"][foot]["position"]
		var offset := Vector2(float(sole[0]) - float(bind[0]), float(sole[1]) - float(bind[1]))
		var claw: Bone2D = rig.get("bones")[foot]
		var canvas: Vector2 = claw.global_transform * offset
		var point: Vector2 = to_screen * (rect.position + (canvas - PADDING) * rect.size / 255.0)
		var cycle_phase: float = step["cycle_phase"]
		var previous: Dictionary = planted.get(foot, {})
		if previous.is_empty() or cycle_phase + FLOAT_NOISE < float(previous["phase"]):
			previous = {"point": point}
		drift = maxf(drift, point.distance_to(previous["point"]))
		previous["phase"] = cycle_phase
		planted[foot] = previous
	return drift

func _claw() -> String:
	var state: Dictionary = _state(STRIKE_VIEW, false)
	if state.is_empty():
		return ""
	var actor: Dictionary = _dragon(state)
	var index: int = state["enemies"].find(actor)
	var combat := Combat.new()
	if index != 0:
		return ""
	Cases._declare(combat, state, actor, "void_claw", int(_baseline["seed"]))
	var resolved: Dictionary = combat.resolve_enemy_turn_with_steps(state.duplicate(true), index, false)
	var steps: Array[Dictionary]
	for step: Dictionary in resolved["steps"]:
		if step.get("kind") == "melee" and step.get("actor_key") == "enemy_%d" % actor["id"]:
			steps.append(step)
	if steps.is_empty():
		printerr("No resolved melee step in ", (resolved["steps"] as Array).map(func(step: Dictionary) -> Array: return [step.get("kind"), step.get("actor_key")]))
		return ""
	var receipt: String = _state_hash(state)
	_submit(state)
	_done = false
	_play_claw(state, steps)
	var captured: bool = false
	for frame: int in WAIT_FRAMES:
		await process_frame
		var renderer: Node = _board.call("unit_cutout_renderer", _visible_actor())
		var pose: Dictionary = renderer.call("snapshot")
		if not captured and pose["clip"] == "claw" and float(pose["phase"]) >= STRIKE_PHASE:
			if not _view_matches(renderer, STRIKE_VIEW):
				printerr("Claw facing mismatch ", pose)
				return ""
			await _save("claw")
			captured = true
		if _done:
			return receipt if captured else ""
	return ""

func _play_claw(state: Dictionary, steps: Array[Dictionary]) -> void:
	await _scene.call("_animate_enemy_phase_steps", state, steps)
	_done = true

func _submit(state: Dictionary, expand_intent: bool = false) -> void:
	_scene.set("_combat_state", state)
	var presentation: Dictionary = {}
	if expand_intent:
		presentation["expanded_enemy_actor_keys"] = ["enemy_%d" % _dragon(state)["id"]]
	_scene.call("_render_board_state", state, presentation)

func _visible_actor() -> Dictionary:
	for unit: Dictionary in _board.call("_visible_units"):
		if unit["type"] == _enemy_type:
			return unit
	return {}

func _dragon(state: Dictionary) -> Dictionary:
	for enemy: Dictionary in state["enemies"]:
		if enemy["type"] == _enemy_type:
			return enemy
	return {}

func _view_matches(renderer: Node, view: String) -> bool:
	return renderer.get("facing") == view.get_slice("_", 0) and bool(renderer.get("mirrored")) == view.ends_with("_r")

func _state_hash(state: Dictionary) -> String:
	return JSON.stringify(state, "", true, true).sha256_text()

func _save(name: String) -> void:
	if _dry:
		_images[name] = [PROBE_VIEWPORT.x, PROBE_VIEWPORT.y]
		return
	await RenderingServer.frame_post_draw
	var image: Image = _viewport.get_texture().get_image()
	if image == null or image.get_size() != PROBE_VIEWPORT:
		_fail("Wrong size for " + name)
		return
	if DirAccess.make_dir_recursive_absolute(CAPTURES) != OK or image.save_png(CAPTURES.path_join(name + ".png")) != OK:
		_fail("Could not save " + name)
		return
	_images[name] = [image.get_width(), image.get_height()]

func _arg(args: PackedStringArray, flag: String) -> String:
	var index: int = args.find(flag)
	return args[index + 1] if index >= 0 and index + 1 < args.size() else ""

func _finish_with_error(message: String) -> void:
	_fail(message)
	quit(1)
