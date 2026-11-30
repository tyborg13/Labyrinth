extends "../drr07/fight.gd"
## Same saved encounter and viewport-only controls on both comparison sides.

const REAR_ADJACENT := Vector2i(4, 2)
const REAR_RANGED := Vector2i(4, 0)
const REAR_HUD_MIRROR_HERO := Vector2i(1, 3)
const TURN_FRONT := Vector2i(4, 5)
const TURN_REAR := Vector2i(3, 5)
const TURN_HOLD := 36
const FX_SEED := 15
const WALK_RIBBON_WITNESSES := [Vector2(943.5, 530.5), Vector2(924.5, 533.5)]
const BOARD_CONTACT := {"walk": 0.34, "claw": 0.55, "breath": 0.55,
	"charge": 0.55, "call": 0.55, "hit": 0.15, "death": 0.65, "idle": 0.5}

var _drr15_take: String
var _fx_frames: Dictionary = {}

func _initialize() -> void:
	_drr15_take = super._arg(OS.get_cmdline_user_args(), "--take")
	super._initialize()

func _arg(args: PackedStringArray, flag: String) -> String:
	var value: String = super._arg(args, flag)
	if flag == "--take":
		return {"idle_rear": "idle", "idle_front": "idle", "turn": "authored_claw",
			"hud_rear": "skybreak", "hud_rear_mirrored": "skybreak"}.get(value, value)
	return value

func _fixture() -> Dictionary:
	var run: Dictionary = super._fixture()
	if run.is_empty():
		return {}
	var state: Dictionary = run["combat_state"]
	var actor: Dictionary = _boss(state)
	var hero: Dictionary = state["player"]
	if _take != "rest_front" and _drr15_take != "idle_front":
		actor["pos"] = BOSS_ORIGIN
		hero["pos"] = REAR_ADJACENT
		if _take in ["rest_back", "storm_claw", "tempest_breath", "skybreak"]:
			hero["pos"] = HERO_REAR
			if _drr15_take == "hud_rear_mirrored":
				hero["pos"] = REAR_HUD_MIRROR_HERO
		elif _take == "walk_rear":
			# Keep a lane for the boss to approach from outside melee reach.
			actor["pos"] = Vector2i(4, 5)
			hero["pos"] = REAR_RANGED
		elif _drr15_take == "turn":
			hero["pos"] = TURN_FRONT
		state["enemies"] = [actor]
		state["traps"] = []
		state["terrain"] = []
		state["surfaces"] = {}
		state["umbra"]["stage"] = "clear"
		var intent: String = CASES[_take][1]
		if not intent.is_empty():
			Cases._seed_fuel(state, actor, intent)
			Cases._declare(Combat.new(), state, actor, intent, int(run["seed"]))
			if str(_boss(state)["intent"].get("id", "")) != intent:
				return {}
	if _drr15_take == "turn":
		for entry: Dictionary in state["turn_queue"]:
			if int(entry.get("enemy_id", -1)) >= 0:
				entry["time"] = HELPERS_NEXT_TIME
		var deck: Dictionary = state["deck"]
		deck["hand"] = []
		deck["draw"] = []
	return run

func _capture() -> Dictionary:
	var board: Control = _scene.get("board_view")
	if _drr15_take.begins_with("hud_rear"):
		return await _capture_hud_take(board)
	var fx: Node = _renderer().get("body_fx")
	if fx != null:
		fx.rng.seed = FX_SEED
		fx.reset_particles()
	if _drr15_take == "turn":
		return await _capture_turn(board)
	var wanted: String = CASES[_take][0]
	var expected: String = "front" if _drr15_take in ["rest_front", "idle_front"] else "rear"
	if _take in ["hit", "death"]:
		_key(KEY_1)
		await _frame()
		if int(_scene.get("_selected_card_index")) != 0:
			_fail("Quick Stab targeting did not start through the viewport")
			return {}
		_click_tile(board, _boss(_scene.get("_combat_state"))["pos"])
	elif not str(CASES[_take][1]).is_empty():
		_key(int(Keys.physical_key(Keys.PASS)))
	var first: int = -1
	var last: int = -1
	var count: int = 0
	var rows: Dictionary = {}
	var observed: Array[String]
	var deepest: float = -1.0
	var prior: Dictionary = {}
	var max_drift: float = 0.0
	var ribbon_frames: int = 0
	var supports: int = 0
	for index: int in WAIT_FRAMES:
		if _take == "authored_claw":
			if index > CLAW_PROOF_FRAMES:
				break
			_present_authored_claw(index)
		await _frame()
		var pose: Dictionary = _snapshot()
		var current: String = pose.get("clip", "")
		if current == "attack":
			current = pose.get("action", "")
		var view: String = pose.get("facing", "")
		var tag: String = current + ":" + view
		if not observed.has(tag):
			observed.append(tag)
		if current != wanted or view != expected:
			if count > 0:
				break
			continue
		count += 1
		last = _movie_frame()
		if first < 0:
			first = last
			rows["preparation"] = _witness("preparation")
		_count_fx(view)
		if wanted == "walk" and not OS.get_cmdline_user_args().has("--baseline"):
			var shown: Dictionary = board.get("presentation")
			if not (shown.get("path_tiles", []) as Array).is_empty():
				ribbon_frames += 1
			var plants: Dictionary = _planted(board, pose)
			for foot: String in plants:
				if prior.has(foot) and plants[foot]["phase"] >= prior[foot]["phase"]:
					var world: Vector2 = plants[foot]["world"]
					max_drift = maxf(max_drift, world.distance_to(prior[foot]["world"]))
					supports += 1
			prior = plants
		if not rows.has("contact") and (wanted == "rest" or float(pose["phase"]) >= BOARD_CONTACT[wanted]):
			rows["contact"] = _witness("contact")
		var bend: float = _bend()
		if bend > deepest:
			deepest = bend
			rows["deepest"] = _witness("deepest")
		rows["recovery"] = _witness("recovery", false)
		if wanted == "rest" or (wanted == "idle" and count == IDLE_FRAMES):
			break
	if first < 0 or not rows.has("contact") or (wanted == "idle" and count != IDLE_FRAMES):
		_fail("Expected %s:%s and a contact pose, observed %s" % [wanted, expected, observed])
		return {}
	if wanted == "walk" and not OS.get_cmdline_user_args().has("--baseline"):
		print("DRR15 LIVE WALK rear planted_samples=%d max_plant_drift_px=%.6f" % [supports, max_drift])
		if supports == 0 or max_drift > PLANT_LIMIT:
			_fail("Rear walk did not hold its planted supports")
			return {}
		if not _audit_walk_ribbon(board, count, ribbon_frames):
			return {}
	_save_last_recovery()
	if wanted == "rest" and not _dry:
		_save(_still_preparation, _take)
	if wanted == "idle" and not _fx_frames.has(expected):
		_fail("Expected production arc pixels during " + _drr15_take)
		return {}
	print("DRR15 FIGHT %s %s frames=%d facing=%s fx_frames=%d" % [
		"DRY RUN" if _dry else "NATIVE", _drr15_take, count, expected, _fx_frames.get(expected, 0)])
	return {"first_movie_frame": first, "frames": count if _dry else last-first+1, "poses": rows,
		"observed": observed, "fx_frames": _fx_frames}

func _audit_walk_ribbon(board: Control, frames: int, ribbon_frames: int) -> bool:
	# Replay the floor decal alone at the exact round-one witness points.
	var path: Array[Vector2i]
	path.assign([Vector2i(4, 5), Vector2i(4, 4)])
	var commands: Array = board.call("_capture_unclipped_path", path, Color("b78cff"), true)
	var from_screen: Transform2D = board.get_global_transform_with_canvas().affine_inverse()
	var hits: int = 0
	for pixel: Vector2 in WALK_RIBBON_WITNESSES:
		for command: Dictionary in commands:
			if not command.has("polygon") or command["color"].b <= command["color"].r:
				continue
			if Geometry2D.is_point_in_polygon(from_screen * pixel, command["polygon"]):
				hits += 1
				break
	var ok: bool = hits == WALK_RIBBON_WITNESSES.size() and ribbon_frames > 0
	print("DRR15 WALK RIBBON original_witnesses=%d/%d rear_ribbon_frames=%d/%d %s" % [
		hits, WALK_RIBBON_WITNESSES.size(), ribbon_frames, frames, "PASS" if ok else "FAIL"])
	if not ok:
		_fail("Rear resolving walk did not show the movement ribbon")
	return ok

func _boss_unit(board: Control) -> Dictionary:
	for unit: Dictionary in board.call("_visible_units"):
		if unit["type"] == "zekarion":
			return unit
	return {}

func _hover_boss(board: Control, actor: Dictionary) -> void:
	var origin: Vector2 = board.call("_tile_center", actor["pos"])
	var point: Vector2 = board.get_global_transform_with_canvas() * origin
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	_surface.push_input(event, true)

func _capture_hud_take(board: Control) -> Dictionary:
	var actor: Dictionary = _boss_unit(board)
	var first: int = _movie_frame()
	_hover_boss(board, actor)
	for frame: int in TURN_HOLD:
		await _frame()
	var hud: Rect2 = board.call("enemy_intent_visual_global_rect", actor["key"])
	var mirrored: bool = _drr15_take.ends_with("_mirrored")
	if not hud.has_area() or _renderer().get("facing") != "rear" or _renderer().get("mirrored") != mirrored:
		_fail("Viewport hover did not expose Skybreak over the rear")
		return {}
	var poses: Dictionary = {}
	for label: String in ["preparation", "contact", "deepest", "recovery"]:
		poses[label] = _witness(label)
	print("DRR15 FIGHT SKYBREAK HUD rear reflected=%s PASS" % str(mirrored))
	return {"first_movie_frame": first, "frames": TURN_HOLD if _dry else _movie_frame() - first + 1,
		"poses": poses, "observed": ["idle:rear"], "fx_frames": {}}

func _planted(board: Control, snap: Dictionary) -> Dictionary:
	var renderer: Node = _renderer()
	var rig: Node2D = renderer.rigs["rear"]
	var actor: Dictionary = {}
	for unit: Dictionary in board.call("_visible_units"):
		if unit["type"] == "zekarion":
			actor = unit
			break
	var rect: Rect2 = board.call("_unit_texture_draw_rect", actor, board.call("_unit_center", actor))
	var output: Dictionary = {}
	for foot: String in ZekarionMotion.FEET:
		var state: Dictionary = ZekarionMotion.walk_foot_state(snap["phase"], foot, rig.layout, "rear", snap["travel_per_cycle"])
		if not state["contact"]:
			continue
		var sole: Array = rig.layout["landmarks"]["sole_" + foot]
		var bind: Array = rig.layout["joints"][foot]["position"]
		var bone: Bone2D = rig.bones[foot]
		var canvas: Vector2 = bone.global_transform * (Vector2(sole[0], sole[1]) - Vector2(bind[0], bind[1]))
		output[foot] = {"phase": state["cycle_phase"], "world": rect.position + canvas * rect.size / Vector2(512, 512)}
	return output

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
		_fail("Turn did not present arcs on both paintings")
		return {}
	print("DRR15 TURN front,rear,front PASS fx=%s" % str(_fx_frames))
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

func _fail(message: String) -> void:
	push_error("DRR15 FIGHT FAIL " + _drr15_take + " " + message)
	quit(1)
