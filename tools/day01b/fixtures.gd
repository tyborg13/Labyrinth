extends RefCounted

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Daily = preload("res://scripts/daily_descent.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Boards = preload("res://scripts/steam_leaderboards.gd")
const EngineScript = preload("res://scripts/run_engine.gd")
const DATE := "2026-12-03"
const MOCK_SECONDS_TO_MIDNIGHT := 7 * 3600 + 59 * 60
const OWN_ID := 23
const STEAM_ID := "42"
const RUN_SECONDS := 2160
const SCORE := 310
const TOTAL_ENTRIES := 418
const NAMES := ["Ashwick", "Morrow", "Teodor V", "kestrel", "Brannagh", "OldLantern", "nyx_ward", "Halloran", "Pell", "Quietfoot"]
const SCORES := [742, 690, 655, 610, 540, 515, 480, 455, 410, 395]
const MINUTES := [52, 47, 61, 44, 58, 39, 66, 50, 41, 57]

class SteamClock extends RefCounted:
	var seconds: int

	func getServerRealTime() -> int:
		return seconds

class BoardFixture extends Node:
	signal persona_changed(steam_id: int, persona: String)
	signal upload_finished(date: String)
	var include_rank: bool = true
	var result_status: String = "ready"
	var requested_scopes: Array[bool]

	func retry_pending() -> void: pass

	func submit_entry(_date: String, _entry: Dictionary) -> void: pass

	func skip_queued_upload(_date: String) -> void: pass

	func read_board(_date: String, friends: bool, completed: Callable, own_completed: Callable = Callable()) -> void:
		requested_scopes.append(friends)
		var rows: Array[Dictionary]
		var own: Dictionary = {"rank": OWN_ID, "steam_id": OWN_ID, "name": "Profile Reaver", "score": SCORE, "seconds": RUN_SECONDS, "self": true}
		if result_status == "ready":
			for index: int in range(2 if friends else NAMES.size()):
				rows.append({"rank": index + 1, "steam_id": index + 1, "name": NAMES[index],
					"score": SCORES[index], "seconds": MINUTES[index] * 60, "self": false})
			if not include_rank: own = {}
			if friends and not own.is_empty(): rows.append(own)
		else:
			own = {}
		if own_completed.is_valid(): own_completed.call_deferred(own, TOTAL_ENTRIES if include_rank else 0)
		completed.call_deferred({"status": "ready" if result_status == "empty" else result_status,
			"rows": rows, "own": own, "count": TOTAL_ENTRIES if include_rank else 0})

static func set_steam_clock(online: bool, server_time: int, notify: bool = false) -> void:
	var service := Daily.steam_service()
	var clock := SteamClock.new()
	clock.seconds = server_time
	service.set_process(false)
	service.set("_initialized", true)
	service.set("_steam", clock)
	service.set("_steam_id", STEAM_ID)
	service.set("_logged_on", online)
	if notify: service.steam_status_changed.emit(online)

static func use_account_folder(account_folder: bool) -> void:
	var service := Daily.steam_service()
	service.set("_steam_id", STEAM_ID)
	var path: String = service.steam_user_dir_name() if account_folder else Runtime.current_namespace()
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", path)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://"))

static func reset_steam() -> void:
	use_account_folder(false)
	var service := Daily.steam_service()
	service.set("_steam", null)
	service.set("_steam_id", "")
	service.set("_initialized", false)
	service.set("_logged_on", false)

static func install_storage(label: String) -> void:
	Store.set_storage_path("user://%s-profile.json" % label)
	Store.set_run_storage_path("user://%s-run.save" % label)
	Store.clear_saved_run()
	Settings.set_storage_path("user://%s-settings.json" % label)
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	Settings.save_settings(settings)

static func install_panel_state(status: String) -> bool:
	# Independent save paths also let the real store preserve attempt receipts.
	install_storage("day01b-" + status)
	var profile: Dictionary = Store.default_data()
	if status in ["progress", "ended", "practice"]:
		Daily.start_attempt(profile, DATE)
	if status in ["ended", "practice"]:
		profile[Daily.ATTEMPTS_KEY][DATE] = {"status": "ended", "score": SCORE,
			"run_seconds": RUN_SECONDS, "outcome": "victory", "uploaded": true, "board": Daily.board_name(DATE)}
	if not Store.save_data(profile): return false
	if status in ["progress", "practice", "offline_progress"]:
		var state: Dictionary = EngineScript.new().create_daily_run(Daily.recipe(DATE), profile, status != "progress")
		return Store.save_run_state(state)
	return true

static func board_fixture(tree: SceneTree) -> BoardFixture:
	var stub := BoardFixture.new()
	stub.name = Boards.SERVICE_NAME
	tree.root.add_child(stub)
	return stub

static func timestamp(seconds_remaining: int = MOCK_SECONDS_TO_MIDNIGHT) -> int:
	return Daily.date_timestamp(DATE) + Daily.DAY_SECONDS - seconds_remaining
