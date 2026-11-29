extends "res://tools/drr01/fight.gd"

const ProofGeometry = preload("geometry.gd")
const REST_MOVIE_FRAMES := FPS
const LANDING_TOLERANCE := 0.001
const HELD_DRAGONS := ["iskaldra", "vyraketh", "zekarion", "vaeloryx"]
const INTENTS := {
	"tharokh": {"claw": "worldspine_claw", "breath": "bedrock_breath",
		"faultline": "faultline", "stonewake": "stonewake"},
	"noctyrax": {"claw": "void_claw", "breath": "starless_breath",
		"eclipse": "last_eclipse", "coil": "night_coil"},
}
var _dragon: String
var _intent: String
var _wanted: String
var _saved_image: Image


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dry = args.has("--dry-run")
	_dragon = _arg(args, "--dragon")
	_take = _arg(args, "--take")
	var fixture: String = _arg(args, "--fixture")
	var result: String = _arg(args, "--take-result")
	var known: bool = INTENTS.has(_dragon) or (_take == "held" and _dragon in HELD_DRAGONS)
	if not known or fixture.is_empty() or result.is_empty():
		_fail("Supply --dragon, --take, --fixture and --take-result")
		return
	_wanted = {"rest_front": "rest", "walk_front": "walk", "walk_rear": "walk",
		"stonewake": "claw", "held": "idle", "geometry": "rest"}.get(_take, _take)
	var intent_key: String = "claw" if _wanted == "walk" else _take
	_intent = INTENTS.get(_dragon, {}).get(intent_key, "")
	if _dry:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	elif DisplayServer.get_name() == "headless" or Engine.get_write_movie_path().is_empty():
		_fail("Use the native launcher for renderer and audio capture")
		return
	Progression.set_run_storage_path(fixture.path_join("current_run.save"))
	Progression.set_storage_path(fixture.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr09-capture.save")
	Progression.set_storage_path("user://drr09-capture-profile.json")
	_initial_hash = str(_base.get("inspection_fixture", {}).get("state_contract", {}).get("run_state_sha256", ""))
	if _base.get("dragon_inspection", {}).get("id") != _dragon or _initial_hash.is_empty():
		_fail("Missing verified encounter for " + _dragon)
		return
	if _take == "geometry":
		_take = "rest_front"
	var run: Dictionary = _fixture()
	if run.is_empty() or not await _mount(run):
		_fail("Encounter mount failed or the dragon is absent")
		return
	var take: Dictionary
	if args.has("--geometry"):
		take = ProofGeometry.geometry(self, _dragon)
	elif args.has("--stride-check"):
		take = await _check_strides()
	else:
		take = await _capture()
	if take.is_empty():
		_fail("No take for " + _dragon + " " + _take)
		return
	var rest_proof: String = _arg(args, "--rest-proof-script")
	if not rest_proof.is_empty():
		var proof: Script = load(rest_proof)
		var contact_proof: Dictionary = await proof.new().run(self, args, ProofGeometry.PAWS)
		if contact_proof.is_empty():
			_fail("Missing paired contact frames")
			return
		take["contact_proof"] = contact_proof
	take["dragon"] = _dragon
	take["initial_run_sha256"] = _initial_hash
	take["combat_state_sha256"] = JSON.stringify(run["combat_state"], "", true, true).sha256_text()
	take["size"] = [SIZE.x, SIZE.y]
	take["ui_scale"] = 1.0
	take["fps"] = FPS
	var file := FileAccess.open(result, FileAccess.WRITE)
	if file == null:
		_fail("Could not write " + result)
		return
	file.store_string(JSON.stringify(take))
	print("DRR09 FIGHT %s %s %s PASS frames=%d" % [_dragon, "DRY RUN" if _dry else "NATIVE",
		_arg(args, "--take"), int(take["frames"])])
	quit()


func _fixture() -> Dictionary:
	var run: Dictionary = _base.duplicate(true)
	var state: Dictionary = run["combat_state"]
	var actor: Dictionary = _boss(state)
	if actor.is_empty():
		return {}
	if _take == "roar":
		return run
	actor["pos"] = BOSS_ORIGIN
	var hero: Dictionary = state["player"]
	hero["pos"] = HERO_FRONT
	if _take == "walk_rear":
		hero["pos"] = HERO_REAR
	elif _take in ["breath", "eclipse", "stonewake"]:
		hero["pos"] = HERO_SPELL
	elif _take in ["claw", "faultline", "coil", "hit", "death"]:
		hero["pos"] = HERO_ADJACENT
	state["enemies"] = [actor]
	state["traps"] = []
	state["terrain"] = []
	state["surfaces"] = {}
	state["umbra"]["stage"] = "clear"
	for entry: Dictionary in state["turn_queue"]:
		var id: int = int(entry.get("enemy_id", -1))
		if id >= 0:
			entry["time"] = ENEMY_NEXT_TIME if id == int(actor["id"]) else HELPERS_NEXT_TIME
	if not _intent.is_empty():
		Cases._seed_fuel(state, actor, _intent)
		Cases._declare(Combat.new(), state, actor, _intent, int(run["seed"]))
		if str(_boss(state)["intent"].get("id", "")) != _intent:
			return {}
	if _take in ["hit", "death"]:
		if _take == "death":
			actor["hp"] = DEATH_HP
		state["deck"]["hand"] = ["quick_stab"]
		state["deck"]["draw"] = []
		state["deck"]["discard"] = []
	return run


func _capture() -> Dictionary:
	var board: Control = _scene.get("board_view")
	if _take == "held":
		return await ProofGeometry.held(self, board, _dragon)
	if _take == "roar":
		_scene.call("_present_opening_hand_after_combat_entry")
	elif _take in ["hit", "death"]:
		_key(KEY_1)
		await _frame()
		if int(_scene.get("_selected_card_index")) != 0:
			_fail("Quick Stab did not enter targeting")
			return {}
		var tile: Vector2i = _boss(_scene.get("_combat_state"))["pos"] + Vector2i.DOWN
		_click(board.get_global_transform_with_canvas() * Vector2(board.call("_tile_center", tile)))
	elif not _intent.is_empty():
		_key(int(Keys.physical_key(Keys.PASS)))

	var live: Array[Dictionary]
	var observed: Array[String]
	var preparation: Dictionary
	var first_frame: int = -1
	var last_frame: int = -1
	for index: int in WAIT_FRAMES:
		await _frame()
		var renderer: Node = _renderer()
		var pose: Dictionary = renderer.call("snapshot") if renderer != null else {}
		var current: String = str(pose.get("clip", "none"))
		if not observed.has(current):
			observed.append(current)
		if current != _wanted or pose.get("facing") != "front":
			if not live.is_empty():
				break
			continue
		var actor: Dictionary = ProofGeometry.unit(board, _dragon)
		if live.is_empty():
			first_frame = maxi(0, Engine.get_frames_drawn() - _movie_start - 1)
			preparation = ProofGeometry.witness(board, actor)
			if not _dry:
				_saved_image = _surface.get_texture().get_image()
				_save(_saved_image, "preparation")
		live.append(ProofGeometry.frame(board, actor, renderer))
		last_frame = maxi(first_frame, Engine.get_frames_drawn() - _movie_start - 1)
		if _wanted == "rest" and live.size() >= (1 if _dry else REST_MOVIE_FRAMES):
			break
		if _wanted == "idle" and live.size() >= IDLE_FRAMES:
			break
	if live.is_empty() or (_take == "idle" and live.size() != IDLE_FRAMES):
		_fail("Expected " + _wanted + ". Observed " + str(observed))
		return {}
	if _take == "rest_front":
		if live[0]["view"] != "front":
			_fail("Rest did not face front")
			return {}
		if not _dry:
			_save(_saved_image, _take)
	return {"first_movie_frame": first_frame, "frames": live.size() if _dry else last_frame - first_frame + 1,
		"poses": {"preparation": preparation}, "observed": observed, "live_frames": live}


func _check_strides() -> Dictionary:
	if not _dry or _take not in ["walk_front", "walk_rear"]:
		return {}
	var board: Control = _scene.get("board_view")
	var direction: Vector2i = Vector2i.UP if _take == "walk_rear" else Vector2i.DOWN
	var initial: Dictionary = _scene.get("_combat_state")
	_scene.get("_combat_pacing").enemies_active = true
	var rows: Array[Dictionary]
	var frames: int = 0
	for tiles: int in [1, 2]:
		var state: Dictionary = initial.duplicate(true)
		var actor: Dictionary = _boss(state)
		var id: String = "enemy_%d" % int(actor["id"])
		var start: Vector2i = BOSS_ORIGIN + Vector2i.DOWN if tiles == 2 and direction == Vector2i.UP else BOSS_ORIGIN
		actor["pos"] = start
		var path: Array[Vector2i]
		for step: int in range(tiles + 1):
			path.append(start + step * direction)
		_scene.call("_render_board_state", state, {})
		_stride_finished = false
		_drive_stride(state, id, path)
		var slide: float = 0.0
		var prior: Dictionary = {}
		var live: Array[Dictionary]
		for index: int in WAIT_FRAMES:
			await _frame()
			var renderer: Node = _renderer()
			var sample: Dictionary = renderer.call("snapshot")
			if sample["clip"] == "walk":
				slide = maxf(slide, ProofGeometry.sample_planted_soles(board, renderer, sample, _dragon, prior))
				live.append(ProofGeometry.frame(board, ProofGeometry.unit(board, _dragon), renderer))
			if _stride_finished:
				break
		if not _stride_finished or live.is_empty():
			_fail("Resolved walk did not complete")
			return {}
		var renderer: Node = _renderer()
		var end_pose: Dictionary = renderer.call("snapshot")
		var ending: Dictionary = _bone_transforms(renderer)
		actor["pos"] = path[-1]
		_scene.call("_render_board_state", state, {})
		var idle: Dictionary = _snapshot()
		var bind: Dictionary = _bone_transforms(_renderer())
		var handoff: bool = idle["clip"] == "idle" and idle["phase"] == 0.0 and idle["facing"] == end_pose["facing"]
		for joint: String in ending:
			var a: Transform2D = ending[joint]
			var b: Transform2D = bind.get(joint, Transform2D.IDENTITY)
			handoff = handoff and a.origin.distance_to(b.origin) <= LANDING_TOLERANCE
			handoff = handoff and a.x.distance_to(b.x) <= LANDING_TOLERANCE and a.y.distance_to(b.y) <= LANDING_TOLERANCE
		var view: String = str(end_pose["facing"])
		var verdict: String = "PASS" if slide <= LANDING_TOLERANCE and handoff else "FAIL"
		print("DRR09 STRIDE %s %s tiles=%d max_plant_slide_px=%.6f idle_bind=%s %s" %
			[_dragon, view, tiles, slide, "PASS" if handoff else "FAIL", verdict])
		rows.append({"tiles": tiles, "view": view, "max_plant_slide_px": slide,
			"idle_bind": handoff, "verdict": verdict, "live_frames": live})
		frames += live.size()
	return {"frames": frames, "strides": rows}


func _renderer() -> Node:
	var board: Control = _scene.get("board_view")
	var actor: Dictionary = ProofGeometry.unit(board, _dragon)
	return null if actor.is_empty() else board.call("unit_cutout_renderer", actor)


func _boss(state: Dictionary) -> Dictionary:
	for actor: Dictionary in state["enemies"]:
		if actor["type"] == _dragon:
			return actor
	return {}


func _save(picture: Image, label: String) -> void:
	const DESTINATION := "user://probes/drr09"
	DirAccess.make_dir_recursive_absolute(DESTINATION)
	if picture == null or picture.get_size() != SIZE or picture.save_png(DESTINATION.path_join(label + ".png")) != OK:
		_fail("Could not save the 1920x1080 frame " + label)


func _fail(message: String) -> void:
	push_error("DRR09 FIGHT FAIL " + _dragon + " " + _take + " " + message)
	quit(1)
