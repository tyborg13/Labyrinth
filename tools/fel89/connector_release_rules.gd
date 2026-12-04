extends SceneTree
## Run unchanged against release and the task project, then diff the JSONL.

const Areas = preload("res://scripts/boss_area_rules.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Fixtures = preload("res://tests/suites/boss_area_rules_suite.gd")
const Store = preload("res://scripts/progression_store.gd")
const Ground = preload("res://scripts/board_surface_rules.gd")
const STAMP_FIELDS := ["area_targeting", "area_source_id", "area_announcement_origin", "area_planned_origin", "area_origin_basis"]
const PRESENTATION_FIELDS := ["area_declaring_intent_id", "burrow_declaring_intent_id", "lob_declaring_intent_id", "icefall_declaring_intent_id"]
const OFFSET := Vector2i.DOWN
const BOSS_ORIGIN := Vector2i(5, 3)
const ORIGINAL_HERO := Vector2i(7, 5)

var _engine := Combat.new()
var _out: FileAccess
var _fixture_checks: int
var _fixture_failures: Array[String]
var _held_turns: int
var _saves: int
var _save_combats: int
var _save_held_turns: int

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "--terminals":
		_out = FileAccess.open(args[1], FileAccess.WRITE)
		_terminal_boards()
		_out.close()
		quit()
		return
	if args.size() != 3:
		push_error("Expected output JSONL, fixture root and tracked save list")
		quit(2)
		return
	_out = FileAccess.open(args[0], FileAccess.WRITE)
	_review_vyraketh()
	_authored_cases()
	Fixtures.run(_fixture_expect)
	_row("existing_area_suite", {"checks": _fixture_checks, "failures": _fixture_failures})
	for relative: String in FileAccess.get_file_as_string(args[2]).split("\n", false):
		_saved_combat(relative, args[1].path_join(relative))
	_out.close()
	print("FEL89 C2 RULES WITNESS: held_turns=%d existing_area_checks=%d existing_area_failures=%d saves=%d combat_snapshots=%d saved_held_turns=%d" %
		[_held_turns, _fixture_checks, _fixture_failures.size(), _saves, _save_combats, _save_held_turns])
	for failure: String in _fixture_failures: print("FEL89 C2 existing assertion failed: " + failure)
	quit()

func _terminal_boards() -> void:
	for kind: String in ["survive", "defeat", "snare", "kill_all", "kill_leader", "boss", "active"]:
		var state: Dictionary = Fixtures.fixture("burrow_grub")
		var enemy: Dictionary = state["enemies"][0]
		enemy["burrowed"] = true
		enemy["erupt_tile"] = state["player"]["pos"]
		enemy["intent"] = {"id": "burrow", "actions": [{"type": "erupt", PRESENTATION_FIELDS[0]: "burrow"}]}
		enemy["upheaval_pending"] = {PRESENTATION_FIELDS[0]: "thornwall", "marks": []}
		for field: String in PRESENTATION_FIELDS.slice(1): enemy[field] = "presentation_fixture"
		match kind:
			"survive": state["objective"] = {"type": "survive", "target_clock": 0}
			"defeat": state["player"]["hp"] = 0
			"snare":
				state["objective"] = {"type": "reach_exit", "special_type": "umbral_snare",
					"exits": [{"target_tile": state["player"]["pos"]}]}
			"kill_all": enemy["hp"] = 0
			"kill_leader":
				var leader: Dictionary = enemy.duplicate(true)
				leader["id"] = 2
				leader["hp"] = 0
				state["enemies"].append(leader)
				state["objective"] = {"type": "kill_leader", "leader_id": 2}
			"boss": state["room_type"] = "boss"
		var outcome: String = _engine.combat_outcome(state)
		var board: Dictionary = _engine.post_combat_board_state(state)
		for unit: Dictionary in board["enemies"]:
			for field: String in PRESENTATION_FIELDS.slice(1): unit.erase(field)
			for action: Dictionary in unit["intent"]["actions"]: action.erase(PRESENTATION_FIELDS[0])
			unit["upheaval_pending"].erase(PRESENTATION_FIELDS[0])
		_row(kind, {"outcome": outcome, "board": board})
		print("FEL89 E6 %s outcome=%s erupt_tile=%s" % [kind, outcome, str(board["enemies"][0].get("erupt_tile"))])
	print("FEL89 E6 TERMINAL WITNESS: 7 complete board records")

func _review_vyraketh() -> void:
	var state: Dictionary = Fixtures.fixture("vyraketh")
	state["player"]["pos"] = ORIGINAL_HERO
	var enemy: Dictionary = state["enemies"][0]
	enemy["pos"] = BOSS_ORIGIN
	var intent: Dictionary = _engine._intent_by_id(_engine.GameData.enemy_def("vyraketh")["intents"], "cinder_maw").duplicate(true)
	enemy["intent"] = Areas.freeze(_engine, state, enemy, intent)
	intent["id"] = "cinderfall"
	var held: Dictionary = intent["actions"][2]
	_legacy_metadata(held)
	Areas.migrate_combat(state)
	enemy["pos"] += OFFSET
	var struck: Array[Vector2i] = Areas.strike_tiles(_engine, state, held)
	var shown: Array[Vector2i] = Areas.shown(held)
	for tile: Vector2i in struck:
		if shown.has(tile): continue
		state["player"]["pos"] = tile
		break
	var after: Dictionary = _engine._resolve_enemy_action(state.duplicate(true), 0, held.duplicate(true))
	_row("review_vyraketh_cinderfall_with_cinder_maw", {"kind": held.get("area_targeting"), "shown": shown, "struck": struck,
		"damage": int(state["player"]["hp"]) - int(after["player"]["hp"]), "after": _gameplay(after)})
	_held_turns += 1

func _authored_cases() -> void:
	for type: String in Areas.MOVES:
		for move: String in Areas.MOVES[type]:
			var source: Dictionary = Fixtures.fixture(type)
			_seed_burst_fuel(source, move)
			Fixtures.declare(_engine, source, move)
			for legacy: String in ["declared_tiles", "held_no_metadata"]:
				var state: Dictionary = source.duplicate(true)
				for action: Dictionary in state["enemies"][0]["intent"]["actions"]:
					if not Areas.held(action): continue
					_legacy_metadata(action)
					if legacy == "declared_tiles":
						action["declared_tiles"] = Areas.shown(action)
						action.erase(Areas.FIELD)
				Areas.migrate_combat(state)
				state["enemies"][0]["pos"] += OFFSET
				_turn("%s/%s/%s" % [type, move, legacy], state, 0)

func _seed_burst_fuel(state: Dictionary, move: String) -> void:
	var fuel := Vector2i(3, 4)
	if move == "crownfire":
		state["enemies"][0]["cinder_tiles"] = _engine._vector2i_values([fuel])
		Ground.place(state, fuel, "fire", {"actor_kind": "enemy", "actor_id": 1})
	elif move == "faultline":
		state["terrain"].append({"id": "proof_stone", "kind": "crag_outcrop", "owner_kind": "enemy",
			"owner_id": 1, "pos": fuel, "hp": 4})

func _legacy_metadata(action: Dictionary) -> void:
	for field: String in STAMP_FIELDS: action.erase(field)
	action.erase(PRESENTATION_FIELDS[0])

func _saved_combat(relative: String, path: String) -> void:
	_saves += 1
	var run: Dictionary = Store._load_run_dictionary(path)
	var checkpoints: Array = run.get("pending_combat_checkpoints", [])
	_row(relative, {"loaded": not run.is_empty(), "mode": run.get("mode"), "checkpoints": checkpoints.size()})
	_saved_state(relative + "/active", run.get("combat_state"))
	for i: int in checkpoints.size():
		if checkpoints[i] is Dictionary: _saved_state("%s/checkpoint_%d" % [relative, i], checkpoints[i].get("state"))

func _saved_state(label: String, value: Variant) -> void:
	if not value is Dictionary or not value.has("grid"): return
	var state: Dictionary = value
	_save_combats += 1
	var held: int = 0
	for i: int in state.get("enemies", []).size():
		var enemy: Dictionary = state["enemies"][i]
		if int(enemy.get("hp", 0)) <= 0: continue
		if not _held_warning(enemy): continue
		_turn("%s/enemy_%d" % [label, int(enemy["id"])], state, i)
		held += 1
	_save_held_turns += held
	_row(label, {"held": held, "enemies": state.get("enemies", []).size()})

func _held_warning(enemy: Dictionary) -> bool:
	return Areas.has_held(enemy.get("intent", {})) or enemy.has("erupt_tile") or not enemy.get("upheaval_pending", {}).is_empty() \
		or not enemy.get("lob_tiles", []).is_empty() or not enemy.get("icefall_tiles", []).is_empty()

func _turn(label: String, state: Dictionary, index: int) -> void:
	var held: Array[Dictionary]
	for action: Dictionary in state["enemies"][index].get("intent", {}).get("actions", []):
		if Areas.held(action):
			held.append({"type": action["type"], "kind": action.get("area_targeting"), "tiles": Areas.strike_tiles(_engine, state, action)})
	var turn: Dictionary = _engine.resolve_enemy_turn_with_steps(state.duplicate(true), index)
	var steps: Array[Dictionary]
	for step: Dictionary in turn["steps"]:
		if not step.has("tiles") and not step.has("player_damage") and not step.has("target_losses"): continue
		var result: Dictionary
		for key: String in ["kind", "action_type", "tiles", "player_damage", "target_losses", "status_changes", "area_targeting"]:
			if step.has(key): result[key] = step[key]
		steps.append(result)
	_row(label, {"held": held, "steps": steps, "after": _gameplay(turn["state"])})
	_held_turns += 1

func _gameplay(state: Dictionary) -> Dictionary:
	var result: Dictionary
	for key: String in ["player", "enemies", "illusions", "summons", "terrain", "surfaces", "traps"]:
		if state.has(key): result[key] = state[key].duplicate(true)
	for enemy: Dictionary in result.get("enemies", []):
		enemy.erase("intent")
		for field: String in PRESENTATION_FIELDS: enemy.erase(field)
		if enemy.get("upheaval_pending") is Dictionary: enemy["upheaval_pending"].erase(PRESENTATION_FIELDS[0])
	return result

func _fixture_expect(ok: bool, label: String) -> void:
	_fixture_checks += 1
	if not ok: _fixture_failures.append(label)

func _row(label: String, value: Dictionary) -> void:
	_out.store_line(JSON.stringify([label, value]))
