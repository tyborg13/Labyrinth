extends SceneTree

const Combat = preload("res://scripts/combat_engine.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Progression = preload("res://scripts/progression_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Keys = preload("res://scripts/key_bindings.gd")
const Cases = preload("res://tools/fx18/cases.gd")
const FixedPacing = preload("res://tools/fx15/native_capture.gd").FixedPacing
const SIZE := Vector2i(1920, 1080)
const FPS: int = 60
const IDLE_FRAMES: int = 4 * FPS
const WAIT_FRAMES: int = 10 * FPS
const BOSS_ORIGIN := Vector2i(4, 3)
const HERO_FRONT := Vector2i(4, 7)
const HERO_SPELL := Vector2i(4, 6)
const SHATTERSTORM_ARMOR: int = 2
const HERO_REAR := Vector2i(4, 1)
const HERO_ADJACENT := Vector2i(4, 5)
const DEATH_HP: int = 1
const ENEMY_NEXT_TIME: int = 1
const HELPERS_NEXT_TIME: int = 100
const CASES: Dictionary = {
	"roar": ["roar", ""], "idle": ["idle", ""],
	"rest_front": ["rest", ""], "rest_back": ["rest", ""],
	"walk_front": ["walk", "rime_talon"], "walk_rear": ["walk", "rime_talon"],
	"talon": ["talon", "rime_talon"], "lance": ["lance", "whiteout_lance"],
	"storm": ["storm", "shatterstorm"], "mantle": ["mantle", "crystal_mantle"],
	"hit": ["hit", ""], "death": ["death", ""],
}
# These phases select proof witnesses. They do not drive playback.
const CONTACT: Dictionary = {
	"roar": 0.27, "walk": 0.34, "talon": 0.50, "lance": 0.65,
	"storm": 0.50, "mantle": 0.30, "hit": 0.15, "death": 0.65,
}
const OUTPUT: String = "user://probes/drr01_fight"
const STRIDE_PHASE_TOLERANCE: float = 0.0001
const PLANTED_PIXEL_LIMIT: float = 2.0

var _base: Dictionary
var _profile: Dictionary
var _surface: SubViewport
var _container: SubViewportContainer
var _scene: Control
var _dry: bool
var _take: String
var _movie_start: int
var _initial_hash: String
var _scenario_hash: String
var _stride_finished: bool
var _frame_proof: Script

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_movie_start = Engine.get_frames_drawn()
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dry = args.has("--dry-run")
	_take = _arg(args, "--take")
	var fixture_dir: String = _arg(args, "--fixture")
	var result: String = _arg(args, "--take-result")
	if not CASES.has(_take) or fixture_dir.is_empty() or result.is_empty():
		_fail("supply --take, --fixture and --take-result")
		return
	var stills_path: String = _arg(args, "--stills-script")
	if not _dry and (DisplayServer.get_name() == "headless" or (stills_path.is_empty() and Engine.get_write_movie_path().is_empty())):
		_fail("native.sh provides the renderer and recording clock")
		return
	if _dry:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Progression.set_run_storage_path(fixture_dir.path_join("current_run.save"))
	Progression.set_storage_path(fixture_dir.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr01-capture.save")
	Progression.set_storage_path("user://drr01-capture-profile.json")
	if _base.get("dragon_inspection", {}).get("id") != "iskaldra":
		_fail("capture needs the verified depth-4 Iskaldra encounter")
		return
	_initial_hash = str(_base.get("inspection_fixture", {}).get("state_contract", {}).get("run_state_sha256", ""))
	var run: Dictionary = _fixture()
	_scenario_hash = JSON.stringify(run.get("combat_state", {}), "", true, true).sha256_text()
	if run.is_empty() or not await _mount(run):
		_fail("failed to open the depth-4 encounter")
		return
	var frame_proof_path: String = _arg(args, "--frame-proof-script")
	if not frame_proof_path.is_empty():
		_frame_proof = load(frame_proof_path)
		if _frame_proof == null:
			_fail("could not load frame proof " + frame_proof_path)
			return
	var proof_path: String = _arg(args, "--geometry-script")
	var take: Dictionary
	if not stills_path.is_empty():
		var stills: Script = load(stills_path)
		if stills == null:
			_fail("could not load stills proof " + stills_path)
			return
		take = await stills.new().run(self, args)
		if take.is_empty():
			_fail("stills proof did not capture all option views")
			return
	elif not proof_path.is_empty():
		var proof: Script = load(proof_path)
		if proof == null:
			_fail("could not load geometry proof " + proof_path)
			return
		take = proof.new().run(self, args)
	else:
		take = await _check_strides() if args.has("--stride-check") else await _capture()
	if take.is_empty():
		return
	var rest_proof_path: String = _arg(args, "--rest-proof-script")
	if not rest_proof_path.is_empty():
		var rest_proof: Script = load(rest_proof_path)
		var native: Dictionary = {} if rest_proof == null else await rest_proof.new().run(self, args)
		if native.is_empty():
			_fail("rest contact proof did not produce paired frames")
			return
		take["contact_proof"] = native
	take["initial_run_sha256"] = _initial_hash
	take["combat_state_sha256"] = _scenario_hash
	take["size"] = [SIZE.x, SIZE.y]
	take["ui_scale"] = 1.0
	take["fps"] = FPS
	var file := FileAccess.open(result, FileAccess.WRITE)
	if file == null:
		_fail("could not write take metadata")
		return
	file.store_string(JSON.stringify(take, "\t"))
	file.close()
	print("DRR01 FIGHT %s %s PASS frames=%d" % ["DRY RUN" if _dry else "NATIVE", _take, int(take["frames"])])
	quit()

func _check_strides() -> Dictionary:
	if not _dry or _take not in ["walk_front", "walk_rear"]:
		_fail("stride check requires a headless front or rear walk take")
		return {}
	var board: Control = _scene.get("board_view")
	var initial: Dictionary = _scene.get("_combat_state")
	var direction: Vector2i = Vector2i.UP if _take == "walk_rear" else Vector2i.DOWN
	var rows: Array[Dictionary]
	_scene.get("_combat_pacing").enemies_active = true
	for tiles: int in [1, 2]:
		var state: Dictionary = initial.duplicate(true)
		var boss: Dictionary = _boss(state)
		var actor_key: String = "enemy_%d" % int(boss["id"])
		var origin: Vector2i = BOSS_ORIGIN - direction if direction == Vector2i.UP and tiles == 2 else BOSS_ORIGIN
		boss["pos"] = origin
		var path: Array[Vector2i]
		for index: int in range(tiles + 1):
			path.append(origin + direction * index)
		_scene.call("_render_board_state", state, {})
		var start: Vector2 = board.call("world_position_for_unit_origin", boss, path[0])
		var step: Vector2 = Vector2(board.call("world_position_for_unit_origin", boss, path[1])) - start
		_stride_finished = false
		_drive_stride(state, actor_key, path)
		var prior: Dictionary = {}
		var completed: int = 0
		var sampled: int = 0
		var slide: float = 0.0
		var phase_error: float = 0.0
		var previous_phase: float = 0.0
		var live_frames: Array[Dictionary]
		for index: int in WAIT_FRAMES:
			await _frame()
			var renderer: Node = _renderer()
			var snapshot: Dictionary = renderer.call("snapshot")
			if snapshot["clip"] == "walk":
				var phase: float = float(snapshot["phase"])
				var root_position: Vector2 = board.presentation["unit_world_positions"][actor_key]
				var traveled: float = (root_position - start).dot(step) / step.length_squared()
				if phase < previous_phase - STRIDE_PHASE_TOLERANCE:
					completed += 1
				phase_error = maxf(phase_error, absf(traveled - float(completed) - phase))
				slide = maxf(slide, _sample_planted_soles(board, renderer, snapshot, boss, prior))
				if _frame_proof != null:
					live_frames.append(_frame_proof.frame(board, _frame_proof.unit(board, str(boss["type"])), renderer))
				previous_phase = phase
				sampled += 1
			if _stride_finished: break
		if not _stride_finished or sampled == 0 or completed + 1 != tiles or absf(previous_phase - 1.0) > STRIDE_PHASE_TOLERANCE:
			_fail("expected %d complete strides, saw %d plus phase %.6f" % [tiles, completed, previous_phase])
			return {}
		var end_pose: Dictionary = _snapshot()
		var stride_end: Dictionary = _bone_transforms(_renderer())
		boss["pos"] = path[-1]
		_scene.call("_render_board_state", state, {})
		var idle: Dictionary = _snapshot()
		var idle_bind: Dictionary = _bone_transforms(_renderer())
		var same_facing: bool = idle["facing"] == end_pose["facing"] and idle["mirrored"] == end_pose["mirrored"]
		var handoff: bool = idle["clip"] == "idle" and idle["phase"] == 0.0 and same_facing
		for joint: String in stride_end:
			handoff = handoff and (stride_end[joint] as Transform2D).is_equal_approx(idle_bind[joint])
		if phase_error > STRIDE_PHASE_TOLERANCE or slide > PLANTED_PIXEL_LIMIT or not handoff:
			_fail("stride phase, planted sole or idle handoff failed: %f / %f / %s" % [phase_error, slide, str(handoff)])
			return {}
		print("DRR01 STRIDE %s tiles=%d strides=%d samples=%d max_plant_slide_px=%.6f phase_error=%.6f idle_bind=PASS" %
			[_take, tiles, completed + 1, sampled, slide, phase_error])
		var row: Dictionary = {"tiles": tiles, "strides": completed + 1, "samples": sampled,
			"plant_slide_px": slide, "phase_error": phase_error}
		if _frame_proof != null:
			row["live_frames"] = live_frames
		rows.append(row)
	return {"frames": int(rows[0]["samples"]) + int(rows[1]["samples"]), "strides": rows}

func _drive_stride(state: Dictionary, actor_key: String, path: Array[Vector2i]) -> void:
	await _scene.call("_animate_actor_along_path", state, actor_key, path, {})
	_stride_finished = true

func _sample_planted_soles(board: Control, renderer: Node, snapshot: Dictionary, boss: Dictionary, prior: Dictionary) -> float:
	var rig: Node2D = renderer.rigs[snapshot["facing"]]
	var layout: Dictionary = rig.layout
	var phase: float = float(snapshot["phase"])
	var unit: Dictionary = {"type": "iskaldra", "role": "enemy", "id": boss["id"], "pos": boss["pos"], "key": "enemy_%d" % int(boss["id"])}
	var center: Vector2 = board.call("_unit_center", unit)
	var draw_rect: Rect2 = board.call("_unit_texture_draw_rect", unit, center)
	var maximum: float = 0.0
	var motion: Script = renderer.get_script().get_script_constant_map()["Motion"]
	for side: String in ["near", "far"]:
		var foot_name: String = "foot_" + side
		var state: Dictionary = motion.walk_foot_state(phase, foot_name, layout, snapshot["facing"], snapshot["travel_per_cycle"])
		var shoe: Bone2D = rig.bones[foot_name]
		var sole: Array = layout["landmarks"]["sole_" + side]
		var anchor := Vector2(float(sole[0]), float(sole[1]))
		var canvas_sole: Vector2 = shoe.global_transform * (anchor - motion.point(layout, foot_name))
		var screen: Vector2 = board.get_global_transform_with_canvas() * (draw_rect.position + canvas_sole * draw_rect.size / 512.0)
		var previous: Dictionary = prior.get(side, {})
		if state["contact"] and not previous.is_empty() and previous["contact"] and float(state["cycle_phase"]) >= float(previous["phase"]):
			maximum = maxf(maximum, screen.distance_to(previous["point"]))
		prior[side] = {"point": screen, "contact": state["contact"], "phase": state["cycle_phase"]}
	return maximum

func _bone_transforms(renderer: Node) -> Dictionary:
	var rig: Node2D = renderer.rigs[renderer.facing]
	var transforms: Dictionary = {}
	for joint: String in rig.bones:
		transforms[joint] = (rig.bones[joint] as Bone2D).transform
	return transforms

func _fixture() -> Dictionary:
	var run: Dictionary = _base.duplicate(true)
	# The opening and four-second idle start from the exact inspected state.
	if _take in ["roar", "idle"]:
		return run
	var state: Dictionary = run["combat_state"]
	var actor: Dictionary = _boss(state)
	var hero: Dictionary = state["player"]
	actor["pos"] = BOSS_ORIGIN
	hero["pos"] = HERO_REAR if _take in ["rest_back", "walk_rear"] else HERO_FRONT
	if _take in ["lance", "mantle"]:
		hero["pos"] = HERO_SPELL
	if _take in ["talon", "storm", "hit", "death"]:
		hero["pos"] = HERO_ADJACENT
	# Proof-only setup to isolate beats inside the same encounter layout.
	state["enemies"] = [actor]
	state["traps"] = []
	state["terrain"] = []
	state["surfaces"] = {}
	state["umbra"]["stage"] = "clear"
	var boss_id: int = int(actor["id"])
	for entry: Dictionary in state["turn_queue"]:
		if int(entry.get("enemy_id", -1)) >= 0:
			entry["time"] = ENEMY_NEXT_TIME if int(entry["enemy_id"]) == boss_id else HELPERS_NEXT_TIME
	var intent_id: String = CASES[_take][1]
	if not intent_id.is_empty():
		var combat := Combat.new()
		if _take == "storm":
			actor["frost_armor"] = SHATTERSTORM_ARMOR
		Cases._seed_fuel(state, actor, intent_id)
		Cases._declare(combat, state, actor, intent_id, int(run["seed"]))
		actor = _boss(state)
		if str(actor["intent"].get("id", "")) != intent_id:
			return {}
	if _take in ["hit", "death"]:
		if _take == "death":
			actor["hp"] = DEATH_HP
		var deck: Dictionary = state["deck"]
		deck["hand"] = ["quick_stab"]
		deck["draw"] = []
		deck["discard"] = []
	return run

func _mount(run: Dictionary) -> bool:
	var preferences: Dictionary = Settings.default_settings()
	preferences["ui_scale"] = 1.0
	preferences["display_mode"] = Settings.DISPLAY_WINDOWED
	preferences["combat_speed"] = Settings.COMBAT_NORMAL
	preferences["reduced_motion"] = _take in ["rest_front", "rest_back"]
	Settings.save_settings(preferences)
	for prompt: String in Tutorial.prompt_ids():
		_profile = Tutorial.resolve_progression(_profile, prompt)
	run["progression"] = _profile.duplicate(true)
	if not Progression.save_data(_profile) or not Progression.save_run_state(run):
		return false
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_factor = 1.0
	root.set_meta("labyrinth_resume_saved_run", true)
	_container = SubViewportContainer.new()
	_container.size = Vector2(SIZE)
	root.add_child(_container)
	_surface = SubViewport.new()
	_surface.size = SIZE
	_surface.disable_3d = true
	_surface.msaa_2d = root.msaa_2d
	_surface.render_target_update_mode = SubViewport.UPDATE_DISABLED if _dry else SubViewport.UPDATE_ALWAYS
	_container.add_child(_surface)
	_scene = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	if _dry:
		# Use the project's headless simulation of the 60 Hz MovieWriter clock.
		# CPU-heavy frames otherwise skip the same pose that native capture keeps.
		_scene.get("_combat_pacing").free()
		var pacing := FixedPacing.new()
		_scene.set("_combat_pacing", pacing)
		pacing.install(_scene)
	_surface.add_child(_scene)
	_scene.call("_close_dialogue")
	for index: int in WAIT_FRAMES:
		await _frame()
		if bool(_scene.call("initial_presentation_is_ready")) and not bool(_scene.get("_animation_lock")) and not _snapshot().is_empty():
			for settle: int in 12:
				await _frame()
			return true
	return false

func _capture() -> Dictionary:
	var wanted: String = CASES[_take][0]
	if _take == "roar":
		_scene.call("_present_opening_hand_after_combat_entry")
	elif _take in ["hit", "death"]:
		_key(KEY_1)
		await _frame()
		if int(_scene.get("_selected_card_index")) != 0:
			_fail("Quick Stab did not enter targeting through the viewport")
			return {}
		var board: Control = _scene.get("board_view")
		var tile: Vector2i = _boss(_scene.get("_combat_state"))["pos"]
		tile.y += 1
		var point: Vector2 = board.get_global_transform_with_canvas() * Vector2(board.call("_tile_center", tile))
		_click(point)
	elif not str(CASES[_take][1]).is_empty():
		var binding: int = int(Keys.physical_key(Keys.PASS))
		_key(binding)
	var rows: Dictionary = {}
	var start: int = -1
	var count: int = 0
	var last_movie_frame: int = -1
	var travel_per_cycle: float = 0.0
	var greatest_bend: float = -1.0
	var last_phase: float = 0.0
	var rest_frames: int = maxi(1, OS.get_environment("DRR01_REST_HOLD_FRAMES").to_int())
	var phases: Array[String] = []
	var walk_phases: Array[float]
	var live_frames: Array[Dictionary]
	for index: int in WAIT_FRAMES:
		await _frame()
		var pose: Dictionary = _snapshot()
		var current: String = str(pose.get("clip", "none"))
		if not phases.has(current):
			phases.append(current)
		if current != wanted:
			if start >= 0 and rows.has("contact"):
				break
			continue
		var facing: String = str(pose["facing"])
		if (_take == "walk_rear" or _take == "rest_back") and facing != "rear":
			continue
		if _take in ["walk_front", "rest_front"] and facing != "front":
			continue
		if start < 0:
			start = maxi(0, Engine.get_frames_drawn() - _movie_start - 1)
			rows["preparation"] = _witness("preparation")
		count += 1
		last_movie_frame = maxi(start, Engine.get_frames_drawn() - _movie_start - 1)
		travel_per_cycle = maxf(travel_per_cycle, float(pose.get("travel_per_cycle", 0.0)))
		last_phase = float(pose["phase"])
		if _frame_proof != null:
			var board: Control = _scene.get("board_view")
			var dragon: String = str(_base["dragon_inspection"]["id"])
			var current_actor: Dictionary = _frame_proof.unit(board, dragon)
			if current_actor.is_empty():
				_fail("frame proof did not find the animated actor")
				return {}
			live_frames.append(_frame_proof.frame(board, current_actor, _renderer()))
		if wanted == "walk":
			walk_phases.append(last_phase)
		if not rows.has("contact") and last_phase >= float(CONTACT.get(wanted, 0.5)):
			rows["contact"] = _witness("contact")
		var bend: float = _bend()
		if bend > greatest_bend:
			greatest_bend = bend
			rows["deepest"] = _witness("deepest")
		rows["recovery"] = _witness("recovery", false)
		if (wanted == "rest" and count >= rest_frames) or (wanted == "idle" and count >= IDLE_FRAMES):
			break
	if start == -1 or count <= 0:
		_fail("did not observe " + wanted + " for " + _take + " (saw " + str(phases) + ")")
		return {}
	if wanted != "rest" and not rows.has("contact"):
		_fail("clip ended before its contact sample: " + _take + " phase " + str(last_phase))
		return {}
	_save_last_recovery()
	if wanted == "rest" and not _dry:
		_save(_still_preparation, _take)
	var movie_frames: int = count if _dry else last_movie_frame - start + 1
	var result: Dictionary = {"first_movie_frame": start, "frames": movie_frames, "poses": rows,
		"observed": phases, "max_travel_per_cycle": travel_per_cycle}
	if _frame_proof != null:
		result["live_frames"] = live_frames
	if wanted == "walk":
		result["walk_phase_samples"] = walk_phases
	return result

var _still_preparation: Image
var _last_recovery: Image

func _witness(label: String, save: bool = true) -> Dictionary:
	var board: Control = _scene.get("board_view")
	var actor: Dictionary = {}
	for unit: Dictionary in board.call("_visible_units"):
		if unit["type"] == "iskaldra":
			actor = unit
			break
	if actor.is_empty():
		return {}
	var logical: Rect2 = board.call("_unit_draw_rect", actor)
	var xform: Transform2D = board.get_global_transform_with_canvas()
	var corner: Vector2 = xform * logical.position
	var end: Vector2 = xform * logical.end
	var area := Rect2(corner, end - corner)
	var picture: Image
	if not _dry:
		picture = _surface.get_texture().get_image()
		if label == "preparation":
			_still_preparation = picture
		if save:
			_save(picture, label)
		else:
			_last_recovery = picture
	return {"image": label + ".png", "rect": [area.position.x, area.position.y, area.size.x, area.size.y]}

func _save_last_recovery() -> void:
	if not _dry and _last_recovery != null:
		_save(_last_recovery, "recovery")

func _save(picture: Image, label: String) -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	if picture == null or picture.get_size() != SIZE or picture.save_png(OUTPUT.path_join(label + ".png")) != OK:
		_fail("could not save 1920x1080 witness " + label)

func _renderer() -> Node:
	var board: Control = _scene.get("board_view")
	for unit: Dictionary in board.call("_visible_units"):
		if unit["type"] == "iskaldra":
			return board.call("unit_cutout_renderer", unit)
	return null

func _snapshot() -> Dictionary:
	var renderer: Node = _renderer()
	return renderer.call("snapshot") if renderer != null else {}

func _bend() -> float:
	var renderer: Node = _renderer()
	var rigs: Dictionary = renderer.get("rigs")
	var rig: Node = rigs[renderer.get("facing")]
	var bones: Dictionary = rig.get("bones")
	var magnitude: float = 0.0
	for bone: Bone2D in bones.values():
		magnitude += absf(bone.rotation)
	return magnitude

func _key(keycode: int) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode as Key
		event.physical_keycode = event.keycode
		event.pressed = pressed
		_surface.push_input(event, true)

func _click(point: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	_surface.push_input(move, true)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		_surface.push_input(event, true)

func _frame() -> void:
	await process_frame
	if not _dry:
		await RenderingServer.frame_post_draw

func _boss(state: Dictionary) -> Dictionary:
	for actor: Dictionary in state["enemies"]:
		if actor["type"] == "iskaldra":
			return actor
	return {}

func _arg(args: PackedStringArray, flag: String) -> String:
	var index: int = args.find(flag)
	return args[index + 1] if index >= 0 and index + 1 < args.size() else ""

func _fail(message: String) -> void:
	push_error("DRR01 FIGHT FAIL: " + message)
	quit(1)
