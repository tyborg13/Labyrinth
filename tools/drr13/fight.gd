extends "res://tools/drr09/fight.gd"

const REAR_ADJACENT := Vector2i(4, 2)
const TURN_FRONT := Vector2i(4, 5)
const TURN_REAR := Vector2i(3, 5)
const TURN_START_HOLD := 24
const TURN_END_HOLD := 36
const WALK_PLANT_LIMIT := 0.2
const BRACE_FRAMES := 48
const BRACE_PHASE := 0.52
const BOARD_CONTACT := {"claw": 0.55, "breath": 0.55, "faultline": 0.55, "brace": 0.55,
	"hit": 0.15, "death": 0.65, "walk": 0.34, "idle": 0.5}

var _require_fx: bool
var _fx_frames: int


func _fixture() -> Dictionary:
	_require_fx = not OS.get_cmdline_user_args().has("--baseline")
	if _take == "geometry" or OS.get_cmdline_user_args().has("--geometry"):
		return super._fixture()
	_wanted = {"rest_back": "rest", "rest_front": "rest", "walk_rear": "walk",
		"idle_rear": "idle", "idle_front": "idle", "stonewake": "claw", "turn": "idle"}.get(_take, _take)
	# drr-09 preloads the intent ID by take. Build it again after positioning
	# the hero so its committed direction and area both come from the rear.
	var intent: String = _intent
	_intent = ""
	var run: Dictionary = super._fixture()
	_intent = intent
	if run.is_empty():
		return {}
	var state: Dictionary = run["combat_state"]
	var hero: Dictionary = state["player"]
	hero["pos"] = REAR_ADJACENT
	if _take in ["walk_rear", "rest_back", "idle_rear", "breath", "stonewake"]:
		hero["pos"] = HERO_REAR
	elif _take in ["rest_front", "idle_front"]:
		hero["pos"] = HERO_FRONT
	elif _take == "turn":
		hero["pos"] = TURN_FRONT
		for entry: Dictionary in state["turn_queue"]:
			if int(entry.get("enemy_id", -1)) >= 0:
				entry["time"] = HELPERS_NEXT_TIME
	if not _intent.is_empty():
		var actor: Dictionary = _boss(state)
		Cases._seed_fuel(state, actor, _intent)
		Cases._declare(Combat.new(), state, actor, _intent, int(run["seed"]))
		if str(_boss(state)["intent"].get("id", "")) != _intent:
			return {}
	return run


func _capture() -> Dictionary:
	var board: Control = _scene.get("board_view")
	if _take == "turn":
		return await _capture_turn(board)
	if _take in ["hit", "death"]:
		_key(KEY_1)
		await _frame()
		if int(_scene.get("_selected_card_index")) != 0:
			_fail("Quick Stab did not enter targeting through the viewport")
			return {}
		_click_tile(board, _boss(_scene.get("_combat_state"))["pos"])
	elif not _intent.is_empty():
		_key(int(Keys.physical_key(Keys.PASS)))
	var expected_view: String = "front" if _take in ["rest_front", "idle_front"] else "rear"
	var rows: Dictionary = {}
	var observed: Array[String]
	var count: int = 0
	var first: int = -1
	var final_frame: int = -1
	var deepest: float = -1.0
	var prior: Dictionary = {}
	var drift: float = 0.0
	for index: int in WAIT_FRAMES:
		if _take == "brace":
			if index >= BRACE_FRAMES:
				break
			_submit_brace(index)
		await _frame()
		var snap: Dictionary = _snapshot()
		var current: String = str(snap.get("clip", "none"))
		var facing: String = str(snap.get("facing", "none"))
		var tag: String = current + ":" + facing
		if not observed.has(tag):
			observed.append(tag)
		if current != _wanted or facing != expected_view:
			if count > 0:
				break
			continue
		if first < 0:
			first = _movie_frame()
			rows["preparation"] = _witness("preparation")
		count += 1
		final_frame = _movie_frame()
		var actor: Dictionary = ProofGeometry.unit(board, _dragon)
		var renderer: Node = _renderer()
		if _wanted == "walk" and _require_fx:
			var frame: Dictionary = ProofGeometry.frame(board, actor, renderer)
			var supports: int = 0
			for foot: String in frame["planted"]:
				if frame["planted"][foot]:
					supports += 1
			if supports < 3:
				_fail("rear walk lost its three-claw support")
				return {}
			drift = maxf(drift, ProofGeometry.sample_planted_soles(board, renderer, snap, _dragon, prior))
		_count_fx(renderer)
		if not rows.has("contact") and (_wanted == "rest" or float(snap["phase"]) >= BOARD_CONTACT.get(_wanted, 0.5)):
			rows["contact"] = _witness("contact")
		var bend: float = _bend()
		if bend > deepest:
			deepest = bend
			rows["deepest"] = _witness("deepest")
		rows["recovery"] = _witness("recovery", false)
		if _wanted == "rest" or (_wanted == "idle" and count == IDLE_FRAMES):
			break
	if first < 0 or not rows.has("contact") or (_wanted == "idle" and count != IDLE_FRAMES):
		_fail("Expected %s:%s with contact. Observed %s" % [_wanted, expected_view, observed])
		return {}
	if _wanted == "walk":
		print("DRR13 LIVE WALK rear frames=%d max_plant_drift_px=%.6f" % [count, drift])
		if drift > WALK_PLANT_LIMIT:
			_fail("rear crawl slipped in world space")
			return {}
	if _wanted == "idle" and not _check_fx(expected_view):
		return {}
	if _wanted == "rest" and not _dry:
		_save(_still_preparation, _take)
	_save_last_recovery()
	print("DRR13 FIGHT %s %s facing=%s frames=%d grit_frames=%d" %
		["DRY RUN" if _dry else "NATIVE", _take, expected_view, count, _fx_frames])
	var take: Dictionary = {"first_movie_frame": first, "frames": count if _dry else final_frame-first+1,
		"poses": rows, "observed": observed, "grit_frames": _fx_frames, "view": expected_view,
		"max_plant_drift_px": drift}
	if _wanted == "rest" and OS.get_cmdline_user_args().has("--size-feedback"):
		var tile_zero: Vector2 = board.call("_tile_center", Vector2i.ZERO)
		var tile_one: Vector2 = board.call("_tile_center", Vector2i.ONE)
		take["camera"] = [tile_zero.x, tile_zero.y, tile_one.x, tile_one.y]
		print("DRR13 REST CAMERA %s tile_zero=%s tile_one=%s" % [_take, tile_zero, tile_one])
	return take


func _submit_brace(index: int) -> void:
	# Current Stonewake is an aoe. Exercise the existing authored raise_terrain
	# presentation on the real board without altering the encounter's rules.
	var state: Dictionary = _scene.get("_combat_state")
	var key: String = "enemy_%d" % int(_boss(state)["id"])
	var progress: float = float(index) / float(BRACE_FRAMES-1)
	var phase: float = lerpf(0.0, 0.55, progress/BRACE_PHASE) if progress <= BRACE_PHASE else 		lerpf(0.55, 0.999, (progress-BRACE_PHASE)/(1.0-BRACE_PHASE))
	var actor: Dictionary = _boss(state)
	var DragonPresentation: Script = preload("res://scripts/dragon_presentation.gd")
	var action: String = DragonPresentation.clip({"action_type": "raise_terrain"}, actor)
	_scene.call("_render_board_state", state, {"tharokh_motion": {key: {
		"clip": "attack", "action": action, "direction": Vector2i.UP, "phase": phase}}})


func _capture_turn(board: Control) -> Dictionary:
	if _snapshot().get("facing") != "front":
		_fail("Turn setup did not start front")
		return {}
	var rows: Dictionary = {"preparation": _witness("preparation")}
	var first: int = _movie_frame()
	var count: int = 0
	for index: int in TURN_START_HOLD:
		await _frame()
		_count_fx(_renderer())
		count += 1
	for step: Vector2i in [TURN_REAR, TURN_FRONT]:
		var result: int = await _move_for_turn(board, step)
		if result < 0:
			return {}
		count += result
		if step == TURN_REAR:
			rows["contact"] = _witness("contact")
			rows["deepest"] = _witness("deepest")
		for index: int in TURN_END_HOLD:
			await _frame()
			_count_fx(_renderer())
			count += 1
	rows["recovery"] = _witness("recovery")
	print("DRR13 TURN front,rear,front PASS")
	return {"first_movie_frame": first, "frames": count if _dry else _movie_frame()-first+1,
		"poses": rows, "facings": ["front", "rear", "front"], "grit_frames": _fx_frames}


func _move_for_turn(board: Control, target: Vector2i) -> int:
	var state: Dictionary = _scene.get("_combat_state")
	var start_scale: float = float(_snapshot().get("board_scale", 1.0))
	var drift_frames: int = 0
	var previous_scale: float = start_scale
	var switch_step: float = 0.0
	var previous_facing: String = _snapshot().get("facing", "")
	_click_tile(board, state["player"]["pos"])
	await _frame()
	_click_tile(board, target)
	var wanted: String = "rear" if target == TURN_REAR else "front"
	for index: int in WAIT_FRAMES:
		await _frame()
		state = _scene.get("_combat_state")
		var snapshot: Dictionary = _snapshot()
		if OS.get_cmdline_user_args().has("--size-feedback"):
			var scale: float = snapshot["board_scale"]
			var rear: float = _renderer().get_script().get_script_constant_map()["REAR_BOARD_SCALE"]
			if snapshot["facing"] != previous_facing:
				switch_step = absf(scale - previous_scale)
			elif not is_equal_approx(scale, previous_scale) or (scale > 1.0 and scale < rear):
				drift_frames += 1
			previous_scale = scale
			previous_facing = snapshot["facing"]
		if state["player"]["pos"] == target and _snapshot().get("facing") == wanted and 				not bool(_scene.get("_animation_lock")):
			if OS.get_cmdline_user_args().has("--size-feedback"):
				var rear: float = _renderer().get_script().get_script_constant_map()["REAR_BOARD_SCALE"]
				var target_scale: float = rear if wanted == "rear" else 1.0
				var passed: bool = drift_frames == 0 and is_equal_approx(previous_scale, target_scale) \
					and is_equal_approx(switch_step, absf(target_scale - start_scale))
				print("DRR13 TURN SIZE %s from=%.6f to=%.6f drift_frames=%d facing_switch_step=%.6f %s" %
					[wanted, start_scale, previous_scale, drift_frames, switch_step, "PASS" if passed else "FAIL"])
				if not passed:
					_fail("The size changed while the facing held, or missed the facing switch")
					return -1
			return index+2
	_fail("Viewport movement did not reach %s facing %s" % [target, wanted])
	return -1


func _click_tile(board: Control, tile: Vector2i) -> void:
	_click(board.get_global_transform_with_canvas() * Vector2(board.call("_tile_center", tile)))


func _movie_frame() -> int:
	return maxi(0, Engine.get_frames_drawn() - _movie_start - 1)


func _count_fx(renderer: Node) -> void:
	var fx: Node2D = renderer.get("body_fx") if is_instance_valid(renderer) else null
	if is_instance_valid(fx) and not (fx.get("_cells") as Dictionary).is_empty():
		_fx_frames += 1


func _check_fx(view: String) -> bool:
	if not _require_fx:
		return true
	var renderer: Node = _renderer()
	var fx: Node2D = renderer.get("body_fx")
	if not is_instance_valid(fx) or _fx_frames == 0 or not (fx.get("frames") as Dictionary).has(view):
		_fail("No live grit on " + view)
		return false
	return true


func _witness(label: String, save: bool = true) -> Dictionary:
	# drr-01's _witness finds Iskaldra by name, so other dragons got no stills.
	var board: Control = _scene.get("board_view")
	var actor: Dictionary = ProofGeometry.unit(board, _dragon)
	if actor.is_empty():
		_fail("No " + _dragon + " on the board to witness " + label)
		return {}
	var row: Dictionary = ProofGeometry.witness(board, actor)
	row["image"] = label + ".png"
	if not _dry:
		var picture: Image = _surface.get_texture().get_image()
		if label == "preparation":
			_still_preparation = picture
		if save:
			_save(picture, label)
		else:
			_last_recovery = picture
	return row


func _save(picture: Image, label: String) -> void:
	const DESTINATION := "user://probes/drr13_fight"
	DirAccess.make_dir_recursive_absolute(DESTINATION)
	if picture == null or picture.get_size() != SIZE or picture.save_png(DESTINATION.path_join(label + ".png")) != OK:
		_fail("Could not save the 1920x1080 frame " + label)


func _fail(message: String) -> void:
	push_error("DRR13 FIGHT FAIL " + _take + " " + message)
	quit(1)
