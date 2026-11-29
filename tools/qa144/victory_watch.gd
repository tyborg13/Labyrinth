extends RefCounted

const Store = preload("res://scripts/progression_store.gd")

var _scene_id: int
var _fight: Dictionary = {}
var _last_rail: Dictionary = {}
var _last_board: Dictionary = {}
var _last_outcome: String = ""
var _writer_completed: int
var _job: RefCounted
var _job_result: Dictionary = {}
var _last_droplets: Dictionary = {}
var _last_write_end: int

func attach(scene: Node) -> void:
	_scene_id = scene.get_instance_id() if is_instance_valid(scene) else 0
	_fight = {}
	_last_rail = {}
	_last_board = {}
	_last_outcome = ""
	_last_droplets = {}
	var writer: RefCounted = Store._run_writer
	_last_write_end = writer.last_worker_started_usec + writer.last_worker_usec
	_writer_completed = writer.completed
	_job = null
	_job_result = {}

static func disk_state(path: String) -> Dictionary:
	# The public reader flushes the pending queue. Read the live file the
	# same way it is encoded, without joining or dispatching the worker.
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null: return {}
	var size := file.get_length()
	if size < 4: return {}
	var length := file.get_32()
	if length < 4 or length > size - 4: return {}
	var state: Variant = bytes_to_var(file.get_buffer(length))
	return state if state is Dictionary else {}

static func won_state(scene: Node, state: Dictionary) -> Dictionary:
	if state.is_empty(): return {}
	var room: Dictionary = scene._run_engine.room_metadata(state, state.get("current_room", Vector2i.ZERO))
	var reward: Dictionary = (state.get("pending_reward", {}) as Dictionary).duplicate(false)
	reward.erase("board_state")
	var skill_outbox: Array[String]
	for receipt: Dictionary in Store.progression_analytics_outbox(state.get("progression", {})):
		if receipt.get("event_type") == "skill_triggered": skill_outbox.append(str(receipt.get("idempotency_key")))
	return {"mode": state.get("mode"), "room": str(state.get("current_room")), "run": state.get("run_index"),
		"seed": str(state.get("seed")), "cleared": bool(room.get("cleared", false)),
		"combat_empty": (state.get("combat_state", {}) as Dictionary).is_empty(), "reward": reward,
		"pending_relics": state.get("pending_relics", []), "guardian_reward": state.get("guardian_reward", {}),
		"pending_escape": not (state.get("pending_escape", {}) as Dictionary).is_empty(), "skill_outbox": skill_outbox}

static func rail(scene: Node) -> Dictionary:
	var result: Dictionary = {}
	for index: int in range(scene._turn_order_rendered_entries.size()):
		var entry: Dictionary = scene._turn_order_rendered_entries[index]
		var key: String = str(entry.get("actor_key", ""))
		if index >= scene._turn_order_bar.get_child_count(): break
		var slot: Control = scene._turn_order_bar.get_child(index) as Control
		if slot == null: continue
		if not result.has(key): result[key] = []
		result[key].append({"position": slot.position, "removal": slot.get_meta("turn_order_removal_style", "")})
	return result

func _begin(hunt: SceneTree, scene: Node, run: Dictionary, now: int) -> void:
	_fight = {"context": hunt._context(), "run": run.get("run_index"), "decision": hunt.decision,
		"room": str(run.get("current_room")), "opened_us": now, "victory_us": 0, "victory_frame": -1,
		"death_us": 0, "death_frame": -1, "last_logical_death_us": 0, "last_logical_death_frame": -1,
		"victims": {}, "rail_reference": {}, "rail_reflow": false, "portrait_removal": false,
		"writes": [], "first_won_write": {}, "disk_at_ready": {}, "splits": [], "win_proven": false,
		"last_enemy_action": {}, "motion_reduced": scene._reduced_motion_enabled(), "rigs_after_death": {}}
	_last_board = {}
	_last_outcome = ""
	_last_rail = {}
	_last_droplets = {}

func sample(hunt: SceneTree) -> void:
	var scene: Node = hunt.scene
	if scene.get_instance_id() != _scene_id: attach(scene)
	var run: Dictionary = scene._run_state
	var mode: String = str(run.get("mode"))
	var board: Control = scene.board_view
	var now: int = Time.get_ticks_usec()
	if mode == "combat" and (_fight.is_empty() or _fight["room"] != str(run.get("current_room")) or _fight["run"] != run.get("run_index")):
		_begin(hunt, scene, run, now)
	if _fight.is_empty(): return
	if _fight["room"] != str(run.get("current_room")) or _fight["run"] != run.get("run_index"):
		_finish(hunt)
		return
	var frame: int = Engine.get_process_frames()
	var victory: bool = scene._post_combat_victory_overlay.visible
	var catalog: Dictionary = board.combat_state
	var playback: Variant = scene.get("_settled_playback_combat_state")
	var settled: Dictionary = playback if playback is Dictionary else {}
	var held: Dictionary = scene._committed_run_state_override
	var board_changed: bool = not is_same(_last_board, catalog)
	if board_changed:
		_last_board = catalog
		_record_droplets(catalog, hunt.decision, frame)
		if not catalog.is_empty(): _last_outcome = scene._combat_engine.combat_outcome(catalog)
	var won_held: bool = _room_won(scene, held)
	var terminal: bool = won_held or _last_outcome == "victory"
	if not terminal and not settled.is_empty():
		terminal = scene._combat_engine.combat_outcome(settled) == "victory"
	if mode in ["reward", "treasure", "room"] and _room_won(scene, run):
		terminal = true
		_fight["win_proven"] = true
	if victory or won_held: _fight["win_proven"] = true
	if scene._animation_lock or board_changed:
		_read_presentation(hunt, scene, board, terminal, victory, frame, now)
	if victory and not _fight["victory_us"]:
		_fight["victory_us"] = now
		_fight["victory_frame"] = frame
		_fight["decision"] = hunt.decision
	_sample_write(hunt, scene)
	if _fight["win_proven"] and not scene._animation_lock and mode != "combat":
		_finish(hunt)
	elif not _fight["win_proven"] and not scene._animation_lock and mode != "combat":
		_fight = {}

static func _room_won(scene: Node, state: Dictionary) -> bool:
	if str(state.get("mode")) not in ["reward", "treasure", "room"]: return false
	return bool(scene._run_engine.room_metadata(state, state.get("current_room", Vector2i.ZERO)).get("cleared", false))

func _read_presentation(hunt: SceneTree, scene: Node, board: Control, terminal: bool, victory: bool, frame: int, now: int) -> void:
	var deaths: Array = board.presentation.get("death_animation_units", [])
	var current_rail: Dictionary = rail(scene)
	if terminal and _fight["last_logical_death_us"] == 0 and _last_outcome == "victory":
		_fight["last_logical_death_us"] = now
		_fight["last_logical_death_frame"] = frame
	var step: Dictionary = scene._hero_facing.enemy_step
	if terminal and not step.is_empty() and not victory:
		_fight["last_enemy_action"] = {"kind": step.get("kind"), "label": step.get("label"),
			"actor": step.get("actor_key"), "meteorfall": step.get("trigger") == "meteor_marks"}
	if terminal and not deaths.is_empty() and not victory:
		if _fight["death_us"] == 0:
			_fight["rail_reference"] = _last_rail.duplicate(true)
			_fight["rail_at_first_death"] = current_rail.duplicate(true)
		_fight["death_us"] = now
		_fight["death_frame"] = frame
		for unit: Dictionary in deaths:
			_fight["victims"][str(unit["key"])] = str(unit["type"])
	if _fight["death_us"] and not victory and not _fight["victory_us"]:
		var reference: Dictionary = _fight["rail_reference"]
		if not reference.is_empty() and reference.keys() != current_rail.keys(): _fight["rail_reflow"] = true
		for key: String in _fight["victims"]:
			var previous: Array = _fight["rail_reference"].get(key, [])
			var current: Array = current_rail.get(key, [])
			for slot: Dictionary in current:
				if not str(slot["removal"]).is_empty(): _fight["portrait_removal"] = true
			if not previous.is_empty() and previous != current: _fight["rail_reflow"] = true
	if terminal:
		_fight["action"] = _action(hunt)
		_fight["rigs_after_death"] = {"crawler_keys": board._crawler_renderers.keys(), "prepared": _prepared_rigs(board)}
	_last_rail = current_rail

func _record_droplets(state: Dictionary, decision: int, frame: int) -> void:
	for unit: Dictionary in state.get("enemies", []):
		if unit.get("type") != "cinder_droplet": continue
		var id: int = int(unit.get("id", -1))
		if _last_droplets.has(id): continue
		_last_droplets[id] = true
		_fight["splits"].append({"decision": decision, "frame": frame, "droplet": id})


static func _prepared_rigs(board: Control) -> int:
	var count: int = 0
	for child: Node in board.get_children():
		if String(child.name).begins_with("CrawlerCutout_"): count += 1
	return count

static func _action(hunt: SceneTree) -> Dictionary:
	var action: Dictionary = hunt._last_action.duplicate(false)
	action.erase("control")
	action.erase("object")
	return action

func _sample_write(hunt: SceneTree, scene: Node) -> void:
	var writer: RefCounted = Store._run_writer
	var active: RefCounted = writer._active
	if active != _job and _job != null:
		_job_result = _job.result(false)
	_job = active
	var end_us: int = writer.last_worker_started_usec + writer.last_worker_usec
	var saved: bool = writer.completed > _writer_completed
	if active != null:
		var result: Dictionary = active.result(false)
		if not result.is_empty(): _job_result = result
	if not _job_result.is_empty():
		var end_observed: int = int(_job_result["started_usec"]) + int(_job_result["elapsed_usec"])
		if end_observed >= end_us:
			end_us = end_observed
			saved = _job_result["succeeded"]
	_writer_completed = writer.completed
	if end_us <= _last_write_end: return
	_last_write_end = end_us
	var state: Dictionary = disk_state(hunt.output.path_join("run.save"))
	var disk: Dictionary = won_state(scene, state)
	var won: bool = disk.get("room") == _fight["room"] and disk.get("run") == _fight["run"] and disk.get("cleared", false) and disk.get("combat_empty", false)
	if won or not saved or not _fight["first_won_write"].is_empty():
		var write := {"completed": writer.completed, "end_us": end_us, "observed_us": Time.get_ticks_usec(),
			"saved": saved, "disk": disk, "writer_pending": writer._pending.size(),
			"newer_job_in_flight": active != null and active.has_started() and active.result(false).is_empty()}
		_fight["writes"].append(write)
		if won and saved and _fight["first_won_write"].is_empty(): _fight["first_won_write"] = write

func _finish(hunt: SceneTree) -> void:
	if _fight["win_proven"]:
		var scene: Node = hunt.scene
		_fight["disk_at_ready"] = won_state(scene, disk_state(hunt.output.path_join("run.save")))
		_fight["ready_us"] = Time.get_ticks_usec()
		_fight["decision"] = (_fight.get("action", {}) as Dictionary).get("decision", hunt.decision)
		_fight["motion_reduced"] = scene._reduced_motion_enabled()
		hunt._emit("qa144_victory", _fight)
	_fight = {}
