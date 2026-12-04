extends Node
## GodotSteam gives each leaderboard operation one callback slot. A single
## queue keeps lookups, uploads and the two global reads from replacing a
## pending callback, even when the menu closes or changes tabs mid-request.

signal persona_changed(steam_id: int, persona: String)
signal upload_finished(date: String)

const Daily = preload("res://scripts/daily_descent.gd")
const Demo = preload("res://scripts/demo_build.gd")
const Store = preload("res://scripts/progression_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const SERVICE_NAME := "DailyLeaderboards"
const TOP_COUNT := 10
const SORT_DESCENDING := 2
const DISPLAY_NUMERIC := 1
const GLOBAL := 0
const AROUND_USER := 1
const FRIENDS := 2
const CALLBACK_TIMEOUT_MSEC := 15000
const DOWNLOAD_OK := "Leaderboard entries successfully retrieved"

var _reads: Array[Dictionary]
var _queue: Array[Dictionary]
var _job: Dictionary = {}
var _handles: Dictionary = {}
var _uploads: Dictionary = {}
var _attempted: Dictionary = {}
var _confirmed: Dictionary = {}
var _stage: StringName
var _deadline: int
var _handle: int
var _owner: int
var _scan_running: bool
var _ack_in_flight: Dictionary = {}
var _steam: Object
var _analytics: Analytics

static func for_tree(tree: SceneTree) -> Node:
	var service: Node = tree.root.get_node_or_null(SERVICE_NAME)
	if service != null: return service
	if Demo.is_demo(): return null
	var steam_service := Daily.steam_service()
	if steam_service == null or not steam_service.is_steam_available(): return null
	service = new()
	service.name = SERVICE_NAME
	tree.root.add_child(service)
	return service

static func submit_finished(scene: Node, state: Dictionary) -> void:
	if not Daily.active(state) or bool(state.get(Daily.PRACTICE_KEY, false)) or not scene.is_inside_tree(): return
	var tree := scene.get_tree()
	var date: String = state[Daily.DATE_KEY]
	var service := tree.root.get_node_or_null(SERVICE_NAME)
	if service != null:
		service.submit(date)
	elif Daily.steam_active():
		_submit_after_attachment.call_deferred(tree, date)

static func _submit_after_attachment(tree: SceneTree, date: String) -> void:
	var service := for_tree(tree)
	if service != null: service.submit(date)

static func board_name(date: String) -> String:
	return Daily.board_name(date)

func _board_name(date: String) -> String:
	return board_name(date)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	var steam_service := Daily.steam_service()
	if steam_service != null:
		steam_service.steam_status_changed.connect(_on_steam_status_changed)
	_on_steam_status_changed(Daily.steam_active())

func _on_steam_status_changed(active: bool) -> void:
	if not active:
		if not _job.is_empty(): _fail()
		return
	var steam: Object = _active_steam()
	if _steam != steam:
		_steam = steam
		_connect_callback(&"leaderboard_find_result", _on_found)
		_connect_callback(&"leaderboard_scores_downloaded", _on_downloaded)
		_connect_callback(&"leaderboard_score_uploaded", _on_uploaded)
		_connect_callback(&"persona_state_change", _on_persona_changed)
	retry_pending.call_deferred()

func _active_steam() -> Object:
	return Daily.active_steam()

func _user_id() -> int:
	var service := get_node_or_null("/root/SteamService")
	return str(service.call("steam_id")).to_int() if service != null else 0

func _connect_callback(signal_name: StringName, callback: Callable) -> void:
	if _steam != null and _steam.has_signal(signal_name) and not _steam.is_connected(signal_name, callback):
		_steam.connect(signal_name, callback)

func _can_call(method: StringName) -> bool:
	return _steam != null and _active_steam() == _steam and _steam.has_method(method)

func read_board(date: String, friends: bool, completed: Callable, own_completed: Callable = Callable()) -> void:
	_reads.append({"date": date, "board": _board_name(date), "kind": "read",
		"friends": friends, "completed": completed, "own_completed": own_completed, "owner": _user_id()})
	_pump.call_deferred()

func _load_profile() -> Dictionary:
	return Store.load_data()

func submit(date: String) -> void:
	if not _can_call(&"uploadLeaderboardScore"): return
	var entry: Dictionary = _load_profile().get(Daily.ATTEMPTS_KEY, {}).get(date, {})
	submit_entry(date, entry)

func submit_entry(date: String, entry: Dictionary, retry: bool = false) -> void:
	if not _can_call(&"uploadLeaderboardScore"): return
	if entry.get("status") != "ended" or bool(entry.get("uploaded", false)): return
	var board: String = Daily.receipt_board(date, entry)
	if board != _board_name(date): return
	var owner: int = _user_id()
	var key: String = "%d|%s" % [owner, board]
	if _uploads.has(key): return
	if _confirmed.has(key):
		_persist_acknowledgment(_confirmed[key])
		return
	if not retry and _attempted.has(key): return
	var deck: int = Daily.deck_index(Daily.recipe(date))
	if deck < 0: return
	if _analytics == null:
		_analytics = Analytics.new()
		_analytics.deferred_writes = true
	_uploads[key] = true
	_attempted[key] = true
	_queue.append({"date": date, "board": board, "kind": "upload", "owner": owner, "key": key, "retry": retry,
		"score": int(entry["score"]), "seconds": int(entry["run_seconds"]), "deck": deck})
	_pump.call_deferred()

func retry_pending() -> void:
	if _scan_running or not _can_call(&"uploadLeaderboardScore"): return
	_scan_running = true
	var today: int = Daily.date_timestamp(Daily.today_utc())
	var earliest: int = today - (Daily.ATTEMPT_LIMIT - 1) * Daily.DAY_SECONDS
	var entries: Dictionary = _load_profile().get(Daily.ATTEMPTS_KEY, {})
	for date: String in entries:
		var timestamp: int = Daily.date_timestamp(date)
		if timestamp >= earliest and timestamp <= today:
			submit_entry(date, entries[date], true)
	_scan_running = false

func skip_queued_upload(date: String) -> void:
	var key: String = "%d|%s" % [_user_id(), _board_name(date)]
	for index: int in range(_queue.size() - 1, -1, -1):
		if _queue[index]["key"] == key:
			_queue.remove_at(index)
			_uploads.erase(key)

func _pump() -> void:
	if not _job.is_empty(): return
	while not _reads.is_empty():
		var read: Dictionary = _reads.pop_front()
		if (read["completed"] as Callable).is_valid():
			_job = read
			break
	if _job.is_empty():
		if _queue.is_empty(): return
		_job = _queue.pop_front()
	_owner = int(_job["owner"])
	if _owner != _user_id() or not _can_call(&"findOrCreateLeaderboard"):
		_fail()
		return
	var board: String = _job["board"]
	_handle = int(_handles.get(board, 0))
	if _handle != 0:
		_start_request()
	else:
		_wait_for(&"find")
		_steam.call("findOrCreateLeaderboard", board, SORT_DESCENDING, DISPLAY_NUMERIC)

func _wait_for(stage: StringName) -> void:
	_stage = stage
	_deadline = Time.get_ticks_msec() + CALLBACK_TIMEOUT_MSEC
	set_process(true)

func _process(_delta: float) -> void:
	if _owner != _user_id() or _active_steam() != _steam or Time.get_ticks_msec() >= _deadline:
		_fail()

func _on_found(handle: int, found: int) -> void:
	if _stage != &"find" or _owner != _user_id(): return
	if found == 0 or handle == 0:
		_fail()
		return
	var board: String = _job["board"]
	if _can_call(&"getLeaderboardName") and str(_steam.call("getLeaderboardName", handle)) != board: return
	_handles[board] = handle
	_handle = handle
	_start_request()

func _start_request() -> void:
	if _job["kind"] == "upload":
		if not _can_call(&"uploadLeaderboardScore"):
			_fail()
			return
		_wait_for(&"upload")
		_steam.call("uploadLeaderboardScore", _job["score"], true,
			PackedInt32Array([_job["seconds"], _job["deck"]]), _handle)
	elif _job["friends"]:
		_download(&"top", 1, TOP_COUNT, FRIENDS)
	else:
		_download(&"own", 0, 0, AROUND_USER)

func _download(stage: StringName, first: int, last: int, scope: int) -> void:
	if not _can_call(&"downloadLeaderboardEntries"):
		_fail()
		return
	_wait_for(stage)
	_steam.call("downloadLeaderboardEntries", first, last, scope, _handle)

func _on_downloaded(message: String, handle: int, entries: Array) -> void:
	if _stage not in [&"top", &"own"] or _owner != _user_id(): return
	if message != DOWNLOAD_OK or handle == 0:
		_fail()
		return
	if handle != _handle: return
	var rows: Array[Dictionary]
	var own: Dictionary = {}
	for entry: Dictionary in entries:
		var row := _row(entry)
		if row["self"]: own = row
		if rows.size() < TOP_COUNT: rows.append(row)
	var count: int = int(_steam.call("getLeaderboardEntryCount", _handle)) if _can_call(&"getLeaderboardEntryCount") else 0
	if _stage == &"own":
		_job["own"] = own
		_notify_own_read(own, count)
		_download(&"top", 1, TOP_COUNT, GLOBAL)
		return
	if not _job["friends"]: own = _job.get("own", {})
	_finish_read({"status": "ready", "rows": rows, "own": own, "count": count})

func _notify_own_read(own: Dictionary, count: int) -> void:
	var completed: Callable = _job["own_completed"]
	_job["own_completed"] = Callable()
	if completed.is_valid(): completed.call(own, count)

func _row(entry: Dictionary) -> Dictionary:
	var id: int = int(entry.get("steam_id", 0))
	var own: bool = id == _owner
	var details: Variant = entry.get("details", [])
	var persona: String = ""
	if id != 0:
		if own and _can_call(&"getPersonaName"):
			persona = str(_steam.call("getPersonaName"))
		elif _can_call(&"requestUserInformation") and not bool(_steam.call("requestUserInformation", id, true)):
			persona = _persona(id)
	return {"steam_id": id, "self": own, "rank": int(entry.get("global_rank", 0)),
		"name": persona, "score": int(entry.get("score", 0)),
		"seconds": int(details[0]) if not details.is_empty() else 0}

func _persona(id: int) -> String:
	if not _can_call(&"getFriendPersonaName"): return ""
	var persona: String = str(_steam.call("getFriendPersonaName", id))
	return "" if persona == "[unknown]" else persona

func _on_persona_changed(id: int, _flags: int) -> void:
	var persona: String = _persona(id)
	if persona.is_empty(): return
	for row: Dictionary in _job.get("rows", []):
		if row["steam_id"] == id: row["name"] = persona
	persona_changed.emit(id, persona)

func _on_uploaded(success: bool, handle: int, _result: Dictionary) -> void:
	if _stage != &"upload" or _owner != _user_id() or (handle != 0 and handle != _handle): return
	_finish_upload(success and handle == _handle)

func _fail() -> void:
	if _job["kind"] == "upload":
		_finish_upload(false)
	else:
		_notify_own_read({}, 0)
		_finish_read({"status": "failed"})

func _finish_read(board: Dictionary) -> void:
	var completed: Callable = _job["completed"]
	_advance()
	if completed.is_valid(): completed.call(board)

func _finish_upload(success: bool) -> void:
	var job: Dictionary = _job
	var key: String = job["key"]
	_uploads.erase(key)
	if success: _confirmed[key] = job
	var result: String = ("retry_ok" if job["retry"] else "ok") if success else "failed"
	if _owner == _user_id() and _analytics != null:
		_analytics.write_event("daily_leaderboard_upload", {}, {"date": job["date"], "score": job["score"], "result": result})
		_poll_analytics()
	_advance()
	if success: _persist_acknowledgment(job)

func _poll_analytics() -> void:
	await get_tree().process_frame
	Analytics.poll_pending_events()

static func _acknowledgment_fields(profile: Dictionary, job: Dictionary) -> Dictionary:
	var attempts: Dictionary = profile.get(Daily.ATTEMPTS_KEY, {})
	var date: String = job["date"]
	var entry: Dictionary = attempts.get(date, {})
	if entry.get("status") != "ended" or Daily.receipt_board(date, entry) != job["board"] or int(entry.get("score", -1)) != job["score"] or int(entry.get("run_seconds", -1)) != job["seconds"]:
		return {}
	entry["uploaded"] = true
	return {Daily.ATTEMPTS_KEY: attempts}

func _persist_acknowledgment(job: Dictionary) -> void:
	var key: String = job["key"]
	if _ack_in_flight.has(key) or int(job["owner"]) != _user_id() or job["board"] != _board_name(job["date"]): return
	_ack_in_flight[key] = true
	if await Store.save_profile_fields_in_tree(get_tree(), _acknowledgment_fields.bind(job)):
		_confirmed.erase(key)
		upload_finished.emit(job["date"])
	_ack_in_flight.erase(key)

func _advance() -> void:
	set_process(false)
	_job = {}
	_stage = &""
	_pump.call_deferred()
