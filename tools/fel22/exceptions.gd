extends "res://tools/fel22/census.gd"

const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Guided = preload("res://scripts/guided_combat_scenario.gd")
const TypedArrays = preload("res://scripts/typed_arrays.gd")
const CASES := ["victory", "warband", "tutorial", "auto"]
const FIXTURE := "02-s0-seed12-0-1_3-t7"
const Specials = preload("res://scripts/special_encounter_library.gd")
const LAST_PLAY_CAPACITY := 1

func _run() -> void:
	if not Fixtures.configure():
		_fail("could not configure exception fixtures")
		return
	var output: String = OS.get_environment("FEL22_OUTPUT")
	var rows: Dictionary = {}
	for kind: String in CASES:
		for baseline: bool in [true, false]:
			OS.set_environment("FEL22_BASELINE", "1" if baseline else "0")
			var take: Dictionary = await _exception(kind)
			if take.is_empty(): return
			rows["%s:%d" % [kind, int(baseline)]] = take
		var original: Dictionary = rows[kind + ":1"]
		var branch: Dictionary = rows[kind + ":0"]
		var passed: bool = not original["early"] and not branch["early"] and abs(int(original["boundary_frame"]) - int(branch["boundary_frame"])) <= 1 and original["witness"] == branch["witness"]
		_problems += int(not passed)
		print("FEL22 EXCEPTION %s %s release_frame=%d branch_frame=%d release=%s branch=%s" % [kind, "PASS" if passed else "FAIL", original["boundary_frame"], branch["boundary_frame"], original["witness"], branch["witness"]])
	DirAccess.make_dir_recursive_absolute(output)
	var file := FileAccess.open(output.path_join("exceptions.json"), FileAccess.WRITE)
	if file == null:
		_fail("cannot write exception proof")
		return
	file.store_string(JSON.stringify(rows, "\t") + "\n")
	print("FEL22 EXCEPTIONS DONE checks=%d failures=%d" % [CASES.size(), _problems])
	quit(int(_problems > 0))

func _exception(kind: String) -> Dictionary:
	if not await _session.resume(self, FIXTURE, SceneProbe): return _fail(_session.error)
	_scene = _session.scene
	_input.viewport = _session.viewport
	_input.scene = _scene
	_scene.trace = TimedTrace.new()
	var plan: Dictionary = Plans.CASES[FIXTURE.left(2)][0][0].duplicate()
	var problem: String = Plans.setup(_scene, plan)
	if not problem.is_empty(): return _fail(problem)
	var state: Dictionary = _scene._combat_state
	match kind:
		"victory":
			for enemy: Dictionary in state["enemies"]:
				if enemy["pos"] != plan["tile"]: enemy["hp"] = 0
			state["objective"] = {"type": CombatObjectiveRules.KILL_ALL}
		"warband":
			var leader_id: int = -1
			var leader_name: String = ""
			for enemy: Dictionary in state["enemies"]:
				if enemy["pos"] == plan["tile"]:
					enemy["is_leader"] = true
					leader_id = enemy["id"]
					leader_name = str(enemy.get("name", GameData.enemy_property(str(enemy.get("type", "")), "name", "")))
			var warband: Dictionary = Specials.definition("warband")
			state["objective"] = {"type": CombatObjectiveRules.KILL_LEADER, "leader_id": leader_id,
				"special_type": "warband", "leader_display_name": leader_name, "break_line": warband["break_line"],
				"command": warband["captain"]["command"], "keep_distance": warband["captain"]["keep_distance"]}
		"tutorial":
			_scene._progression[Tutorial.PROGRESSION_KEY] = Tutorial.default_state()
			_scene._run_state["progression"] = _scene._progression
			_scene._run_state[Guided.RUN_ELIGIBILITY_KEY] = true
			state = Guided.prepare_for_run(_scene._run_state, state)
			if not Guided.is_authored(state): return _fail("guided fixture did not install")
			state["player"]["pos"] = Guided.move_tile(state)
			plan = {"card": Guided.PREVIEW_CARD_ID, "tile": Guided.target_tile(state)}
		"auto":
			var hand: Array[String] = TypedArrays.strings(["patch_up"])
			state["deck"]["hand"] = hand
			state["cards_per_turn"] = LAST_PLAY_CAPACITY
			state["cards_played_this_turn"] = 0
			state["player_movement_remaining"] = 0
			plan = {"card": "patch_up"}
	_scene._run_state = _scene._run_engine.set_combat_state(_scene._run_state, state)
	_scene._sync_combat_state_from_run()
	if kind == "tutorial": _scene._guided_tutorial_set_phase(Tutorial.PHASE_SELECT_FIRST_CARD, false)
	_scene._refresh_ui()
	await _settle()
	var confirm: Dictionary = await _prepare(plan)
	var start: int = Engine.get_process_frames()
	if not _send(confirm): return _fail("exception confirm failed " + kind)
	var early: bool = false
	for frame: int in range(SETTLE_LIMIT_FRAMES):
		await RenderingServer.frame_post_draw
		early = early or _scene._hero_playback != null
		if kind == "auto" and _scene.round_starts > 0:
			var battle_start: int = _scene.closed_enemy_frame - start
			if not await _wait_for_quiet(): return _fail("auto-pass did not finish")
			await _session.release()
			return {"early": early, "boundary_frame": battle_start, "witness": "enemy round started after natural aftermath"}
		if kind != "auto" and not _scene._animation_lock:
			var boundary_frame: int = Engine.get_process_frames() - start
			var result: String = _scene._guided_tutorial_phase_id if kind == "tutorial" else str(_scene._run_state.get("mode", ""))
			if kind == "tutorial" and result != Tutorial.PHASE_FIRST_PLAY: return _fail("post-card lesson was not shown")
			if kind != "tutorial" and result not in ["reward", "room", "victory"]: return _fail("fight did not end")
			await _session.release()
			return {"early": early, "boundary_frame": boundary_frame, "witness": result}
	return _fail("exception never reached its endpoint " + kind)
