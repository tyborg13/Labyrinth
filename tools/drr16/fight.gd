extends SceneTree

const Combat = preload("res://scripts/combat_engine.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Progression = preload("res://scripts/progression_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Keys = preload("res://scripts/key_bindings.gd")
const Cases = preload("res://tools/fx18/cases.gd")
const FixedPacing = preload("res://tools/fx15/native_capture.gd").FixedPacing
const VaeloryxMotion = preload("res://scripts/vaeloryx_cutout/motion.gd")
const SIZE := Vector2i(1920, 1080)
const FPS: int = 60
const IDLE_FRAMES: int = 4 * FPS
const WAIT_FRAMES: int = 10 * FPS
const BOSS_ORIGIN := Vector2i(4, 3)
const HERO_FRONT := Vector2i(4, 7)
const HERO_REAR_ADJACENT := Vector2i(4, 2)
const HERO_REAR := Vector2i(4, 1)
const TURN_REAR := Vector2i(3, 5)
const TURN_FRONT := Vector2i(4, 5)
const TURN_HOLD := 60
const FX_SEED := 16
const DEATH_HP: int = 1
const ENEMY_NEXT_TIME: int = 1
const HELPERS_NEXT_TIME: int = 100
const PLANT_LIMIT: float = 0.2
const CASES: Dictionary = {
	"idle_rear": ["idle", ""], "turn": ["idle", ""],
	"rest_front": ["rest", ""], "rest_back": ["rest", ""],
	"walk_rear": ["walk", "razor_dive"],
	"dive": ["dive", "razor_dive"], "gale": ["gale", "hollow_gale"], "pull": ["pull", "skyhook"],
	"guard": ["guard", ""], "hit": ["hit", ""], "death": ["death", ""],
}
# These phases select proof witnesses. They do not drive playback.
const CONTACT: Dictionary = {
	"walk": 0.34, "dive": 0.42, "gale": 0.50, "pull": 0.50,
	"guard": 0.30, "hit": 0.15, "death": 0.65,
}
const GUARD_PROOF_FRAMES: int = 29
const OUTPUT: String = "user://probes/drr16_fight"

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
var _fx_frames: Dictionary
var _saved_images: Dictionary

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
	if not _dry and (DisplayServer.get_name() == "headless" or Engine.get_write_movie_path().is_empty()):
		_fail("native.sh provides the renderer and recording clock")
		return
	if _dry:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Progression.set_run_storage_path(fixture_dir.path_join("current_run.save"))
	Progression.set_storage_path(fixture_dir.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr16-capture.save")
	Progression.set_storage_path("user://drr16-capture-profile.json")
	if _base.get("dragon_inspection", {}).get("id") != "vaeloryx":
		_fail("capture needs the verified depth-4 Vaeloryx encounter")
		return
	_initial_hash = str(_base.get("inspection_fixture", {}).get("state_contract", {}).get("run_state_sha256", ""))
	var run: Dictionary = _fixture()
	_scenario_hash = JSON.stringify(run.get("combat_state", {}), "", true, true).sha256_text()
	if run.is_empty() or not await _mount(run):
		_fail("failed to open the depth-4 encounter")
		return
	var take: Dictionary = await _capture()
	if take.is_empty():
		return
	take["initial_run_sha256"] = _initial_hash
	take["combat_state_sha256"] = _scenario_hash
	take["size"] = [SIZE.x, SIZE.y]
	take["ui_scale"] = 1.0
	take["fps"] = FPS
	take["images"] = _saved_images
	var file := FileAccess.open(result, FileAccess.WRITE)
	if file == null:
		_fail("could not write take metadata")
		return
	file.store_string(JSON.stringify(take, "\t"))
	file.close()
	print("DRR16 FIGHT %s %s PASS frames=%d" % ["DRY RUN" if _dry else "NATIVE", _take, int(take["frames"])])
	quit()

func _fixture() -> Dictionary:
	var run: Dictionary = _base.duplicate(true)
	var state: Dictionary = run["combat_state"]
	var actor: Dictionary = _boss(state)
	var hero: Dictionary = state["player"]
	actor["pos"] = BOSS_ORIGIN
	hero["pos"] = HERO_REAR
	if _take in ["dive", "guard", "hit", "death"]:
		hero["pos"] = HERO_REAR_ADJACENT
	elif _take == "rest_front":
		hero["pos"] = HERO_FRONT
	elif _take == "turn":
		hero["pos"] = TURN_FRONT
	# Proof-only setup to isolate beats inside the same encounter layout.
	state["enemies"] = [actor]
	state["traps"] = []
	state["terrain"] = []
	state["surfaces"] = {}
	state["umbra"]["stage"] = "clear"
	var boss_id: int = int(actor["id"])
	for entry: Dictionary in state["turn_queue"]:
		if int(entry.get("enemy_id", -1)) >= 0:
			entry["time"] = ENEMY_NEXT_TIME if int(entry["enemy_id"]) == boss_id and _take != "turn" else HELPERS_NEXT_TIME
	var intent_id: String = CASES[_take][1]
	if not intent_id.is_empty():
		var combat := Combat.new()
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
	var fx: Node = _renderer().get("body_fx")
	if fx != null:
		fx.rng.seed = FX_SEED
		fx.reset_particles()
	if _take == "turn":
		return await _capture_turn(_scene.get("board_view"))
	if _take in ["hit", "death"]:
		_key(KEY_1)
		await _frame()
		if int(_scene.get("_selected_card_index")) != 0:
			_fail("Quick Stab did not enter targeting through the viewport")
			return {}
		var board: Control = _scene.get("board_view")
		var tile: Vector2i = _boss(_scene.get("_combat_state"))["pos"]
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
	var phases: Array[String]
	var walk_phases: Array[float]
	var planted: Dictionary = {}
	var max_drift: float = 0.0
	var support_samples: int = 0
	var walk_witness: Array[Dictionary]
	for index: int in WAIT_FRAMES:
		if _take == "guard" and index <= GUARD_PROOF_FRAMES:
			_present_guard(index)
		elif _take == "guard" and index == GUARD_PROOF_FRAMES + 1:
			_scene.call("_render_board_state", _scene.get("_combat_state"), {}, true)
		await _frame()
		var pose: Dictionary = _snapshot()
		var current: String = str(pose.get("clip", "none"))
		if current == "attack":
			current = str(pose.get("action", ""))
		if not phases.has(current):
			phases.append(current)
		if current != wanted:
			if start >= 0 and rows.has("contact"):
				break
			continue
		var facing: String = str(pose["facing"])
		if facing != ("front" if _take == "rest_front" else "rear"):
			continue
		_count_fx(facing)
		if start < 0:
			start = maxi(0, Engine.get_frames_drawn() - _movie_start - 1)
			rows["preparation"] = _witness("preparation")
		count += 1
		last_movie_frame = maxi(start, Engine.get_frames_drawn() - _movie_start - 1)
		travel_per_cycle = maxf(travel_per_cycle, float(pose.get("travel_per_cycle", 0.0)))
		last_phase = float(pose["phase"])
		if wanted == "walk":
			walk_phases.append(last_phase)
			var support: Dictionary = {} if OS.get_cmdline_user_args().has("--baseline") else _rear_support(last_phase)
			var board: Control = _scene.get("board_view")
			walk_witness.append({"phase": last_phase, "mirrored": pose.get("mirrored"),
				"root": str(board.presentation.get("unit_world_positions", {})),
				"support": str(support)})
			if not support.is_empty():
				if support.size() < 2:
					_fail("rear walk lost its two-claw support")
					return {}
				for foot: String in support:
					if planted.has(foot) and float(support[foot]["phase"]) >= float(planted[foot]["phase"]):
						max_drift = maxf(max_drift, (support[foot]["world"] as Vector2).distance_to(planted[foot]["world"]))
				planted = support
				support_samples += 1
		if wanted != "rest" and not rows.has("contact") and last_phase >= float(CONTACT.get(wanted, 0.5)):
			rows["contact"] = _witness("contact")
		var bend: float = _bend()
		if bend > greatest_bend:
			greatest_bend = bend
			rows["deepest"] = _witness("deepest")
		rows["recovery"] = _witness("recovery", false)
		if wanted == "rest" or (wanted == "idle" and count >= IDLE_FRAMES):
			break
	if start == -1 or count <= 0:
		_fail("did not observe " + wanted + " for " + _take + " (saw " + str(phases) + ")")
		return {}
	if wanted != "rest" and not rows.has("contact"):
		_fail("clip ended before its contact sample: " + _take + " phase " + str(last_phase))
		return {}
	_save_last_recovery()
	if wanted == "rest":
		_save(_still_preparation, _take)
	var movie_frames: int = count if _dry else last_movie_frame - start + 1
	var result: Dictionary = {"first_movie_frame": start, "frames": movie_frames, "poses": rows,
		"observed": phases, "max_travel_per_cycle": travel_per_cycle}
	if wanted == "idle" and (count != IDLE_FRAMES or not _fx_frames.has("rear")):
		_fail("Expected four seconds of rear idle with gusts")
		return {}
	result["fx_frames"] = _fx_frames
	if wanted == "walk":
		if support_samples == 0 and not OS.get_cmdline_user_args().has("--baseline"):
			_fail("No rear planted supports sampled")
			return {}
		if support_samples > 0:
			print("DRR16 LIVE WALK support_samples=%d max_plant_drift=%.6f travel_per_cycle=%.6f stride=%.6f" %
				[support_samples, max_drift, travel_per_cycle, travel_per_cycle * 0.64])
			if max_drift > PLANT_LIMIT:
				_fail("planted claws slid during the live walk")
				return {}
		result["walk_phase_samples"] = walk_phases
		result["walk_witness"] = walk_witness
		result["rear_walk_support_samples"] = support_samples
		result["rear_walk_support_drift_px"] = max_drift
		result["rear_walk_support_pass"] = max_drift <= PLANT_LIMIT
	return result

func _present_guard(frame: int) -> void:
	# The released Eye of the Storm resolves retreat and attacks. The board
	# witness submits the existing utility presentation without a combat result.
	var state: Dictionary = _scene.get("_combat_state")
	var actor: Dictionary = _boss(state)
	var key: String = "enemy_%d" % int(actor["id"])
	var heading: Vector2i = state["player"]["pos"] - actor["pos"]
	var motion: Dictionary = {"clip": "attack", "action": "guard", "authored_phase": true,
		"phase": minf(float(frame) / GUARD_PROOF_FRAMES, 0.999), "direction": heading}
	_scene.call("_render_board_state", state, {"vaeloryx_motion": {key: motion}}, true)

func _rear_support(walk_phase: float) -> Dictionary:
	var renderer: Node = _renderer()
	var rig: Node2D = (renderer.get("rigs") as Dictionary)["rear"]
	var layout: Dictionary = rig.get("layout")
	if not layout.has("front_height_ratio"):
		return {}
	var board: Control = _scene.get("board_view")
	var body := Rect2()
	for unit: Dictionary in board.call("_visible_units"):
		if unit["type"] == "vaeloryx" and unit.get("role") == "enemy":
			var roots: Dictionary = board.presentation.get("unit_world_positions", {})
			var center: Vector2 = roots.get(unit["key"], board.call("_unit_center", unit))
			body = board.call("_unit_draw_rect_for_center", unit, center)
			break
	var supports: Dictionary = {}
	var bones: Dictionary = rig.get("bones")
	for foot: String in layout["landmarks"]["floor_contacts"]:
		# Contact and cycle phase depend on the gait phase alone. The live
		# bones below already include the renderer's per-cycle travel.
		var sampler: Script = VaeloryxMotion
		var step: Dictionary = sampler.call("walk_foot_state", walk_phase, foot, layout, "rear")
		if not bool(step["contact"]):
			continue
		var sole: Array = layout["landmarks"]["sole_" + foot]
		var bind: Array = layout["joints"][foot]["position"]
		var offset := Vector2(float(sole[0]) - float(bind[0]), float(sole[1]) - float(bind[1]))
		var canvas: Vector2 = (bones[foot] as Bone2D).global_transform * offset
		var world: Vector2 = body.position + (canvas - Vector2(128, 128)) * body.size / Vector2(255, 255)
		supports[foot] = {"world": world, "phase": step["cycle_phase"]}
	return supports

var _still_preparation: Image
var _last_recovery: Image

func _witness(label: String, save: bool = true) -> Dictionary:
	var board: Control = _scene.get("board_view")
	var actor: Dictionary = {}
	for unit: Dictionary in board.call("_visible_units"):
		if unit["type"] == "vaeloryx" and unit.get("role") == "enemy":
			actor = unit
			break
	if actor.is_empty():
		return {}
	var logical: Rect2 = board.call("_unit_draw_rect", actor)
	var xform: Transform2D = board.get_global_transform_with_canvas()
	var actor_area: Rect2 = _screen_rect(logical, xform)
	var crop: Rect2 = actor_area
	var picture: Image
	if not _dry:
		picture = _surface.get_texture().get_image()
		if label == "preparation":
			_still_preparation = picture
		if not save:
			_last_recovery = picture
	if save:
		_save(picture, label)
	var tile: Vector2i = actor["pos"]
	var footprint: Vector2i = board.call("_resolved_unit_footprint", actor)
	var corners: Array[Vector2i]
	corners.assign([tile, tile + Vector2i(footprint.x - 1, 0),
		tile + footprint - Vector2i.ONE, tile + Vector2i(0, footprint.y - 1)])
	var diamond: Array[Array]
	for index: int in range(corners.size()):
		var cell: PackedVector2Array = board.call("_tile_polygon", corners[index])
		var point: Vector2 = xform * cell[index]
		diamond.append([point.x, point.y])
		if _take in ["rest_front", "rest_back"]:
			crop = crop.expand(point)
	var center: Vector2 = xform * Vector2(board.call("_unit_center", actor))
	var neutral: Rect2 = board.call("_unit_draw_rect_for_texture", actor, Vector2.ZERO, board.call("_unit_hud_anchor_texture", actor))
	var art_scale: float = float(board.call("_unit_art_scale", actor)) * logical.size.x / neutral.size.x
	return {"image": label + ".png", "rect": _rect_values(crop), "body_rect": _rect_values(actor_area),
		"diamond": diamond, "center": [center.x, center.y], "art_scale": art_scale}

func _screen_rect(logical: Rect2, xform: Transform2D) -> Rect2:
	var corner: Vector2 = xform * logical.position
	return Rect2(corner, xform * logical.end - corner)

func _rect_values(rect: Rect2) -> Array:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]

func _save_last_recovery() -> void:
	_save(_last_recovery, "recovery")

func _save(picture: Image, label: String) -> void:
	var filename: String = label + ".png"
	var dimensions: Vector2i = _surface.size if _dry else picture.get_size() if picture != null else Vector2i.ZERO
	if dimensions != SIZE:
		_fail("unexpected size for witness " + label)
		return
	if not _dry:
		DirAccess.make_dir_recursive_absolute(OUTPUT)
		if picture.save_png(OUTPUT.path_join(filename)) != OK:
			_fail("could not save 1920x1080 witness " + label)
			return
	_saved_images[filename] = [dimensions.x, dimensions.y]

func _renderer() -> Node:
	var board: Control = _scene.get("board_view")
	for unit: Dictionary in board.call("_visible_units"):
		if unit["type"] == "vaeloryx" and unit.get("role") == "enemy":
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
		if actor["type"] == "vaeloryx":
			return actor
	return {}

func _arg(args: PackedStringArray, flag: String) -> String:
	var index: int = args.find(flag)
	return args[index + 1] if index >= 0 and index + 1 < args.size() else ""

func _fail(message: String) -> void:
	push_error("DRR16 FIGHT FAIL: " + message)
	quit(1)

func _capture_turn(board: Control) -> Dictionary:
	if _snapshot().get("facing") != "front":
		_fail("Turn did not start front")
		return {}
	var first: int = _movie_frame()
	var frames: int = 0
	var rows: Dictionary = {"preparation": _witness("preparation")}
	for index: int in TURN_HOLD:
		await _frame()
		_count_fx("front")
		frames += 1
	for target: Vector2i in [TURN_REAR, TURN_FRONT]:
		var facing: String = "rear" if target == TURN_REAR else "front"
		_click_tile(board, _scene.get("_combat_state")["player"]["pos"])
		await _frame()
		frames += 1
		_click_tile(board, target)
		var arrived: bool = false
		for index: int in WAIT_FRAMES:
			await _frame()
			frames += 1
			if _scene.get("_combat_state")["player"]["pos"] == target and _snapshot().get("facing") == facing and not _scene.get("_animation_lock"):
				arrived = true
				break
		if not arrived:
			_fail("Viewport movement did not reach %s facing %s" % [target, facing])
			return {}
		for index: int in TURN_HOLD:
			await _frame()
			_count_fx(facing)
			frames += 1
		if facing == "rear":
			rows["contact"] = _witness("contact")
			rows["deepest"] = _witness("deepest")
	rows["recovery"] = _witness("recovery")
	if not _fx_frames.has("front") or not _fx_frames.has("rear"):
		_fail("Turn did not present gusts on both paintings")
		return {}
	print("DRR16 TURN front,rear,front PASS fx=%s" % str(_fx_frames))
	return {"first_movie_frame": first, "frames": frames if _dry else _movie_frame()-first+1,
		"poses": rows, "observed": ["idle:front", "idle:rear", "idle:front"], "fx_frames": _fx_frames}

func _click_tile(board: Control, tile: Vector2i) -> void:
	_click(board.get_global_transform_with_canvas() * Vector2(board.call("_tile_center", tile)))

func _movie_frame() -> int:
	return maxi(0, Engine.get_frames_drawn() - _movie_start - 1)

func _count_fx(view: String) -> void:
	var renderer: Node = _renderer()
	var fx: Node = renderer.get("body_fx") if renderer != null else null
	if fx != null and not (fx.get("_cells") as Dictionary).is_empty():
		_fx_frames[view] = int(_fx_frames.get(view, 0)) + 1

