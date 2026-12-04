extends SceneTree

const Boards = preload("res://scripts/steam_leaderboards.gd")
const Daily = preload("res://scripts/daily_descent.gd")
const Store = preload("res://scripts/progression_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const TEST_SCORE := 0
const TEST_RUN_SECONDS := 60
const WAIT_SECONDS := 40.0

var _read: Dictionary
var _uploaded: bool

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--approve-dev-board-write"):
		_fail("The developer leaderboard upload requires --approve-dev-board-write")
		return
	if DisplayServer.get_name() == "headless" or not Daily.steam_active():
		_fail("Start the Steam client and run this probe with the native renderer and Steam enabled")
		return
	var date: String = Daily.today_utc()
	var steam: Object = Daily.active_steam()
	var steam_time: int = int(steam.call("getServerRealTime")) if steam.has_method("getServerRealTime") else 0
	if steam_time <= 0 or date != Time.get_date_string_from_unix_time(steam_time):
		_fail("Daily date does not match Steam UTC server time")
		return
	var board_name: String = Boards.board_name(date)
	if not board_name.begins_with("dev_daily_") or Daily.recipe(date).is_empty():
		_fail("This probe requires a DEV BUILD and a date with a daily recipe")
		return
	Store.set_storage_path("user://day01b-live-steam-proof-profile.json")
	Analytics.set_storage_dir("user://day01b-live-steam-proof-analytics")
	var profile: Dictionary = Store.default_data()
	Daily.start_attempt(profile, date)
	Daily.end_attempt(profile, {Daily.DATE_KEY: date}, "defeat", TEST_SCORE, TEST_RUN_SECONDS)
	if not Store.save_data(profile):
		_fail("Could not create the isolated upload receipt")
		return
	var boards := Boards.for_tree(self)
	if boards == null:
		_fail("Could not start the leaderboard transport")
		return
	boards.upload_finished.connect(func(finished_date: String) -> void: _uploaded = finished_date == date)
	boards.submit(date)
	var timeout := create_timer(WAIT_SECONDS)
	while not _uploaded and timeout.time_left > 0:
		await process_frame
	var attempt: Dictionary = Store.load_data().get(Daily.ATTEMPTS_KEY, {}).get(date, {})
	if not _uploaded or not attempt.get("uploaded", false):
		_fail("Steam did not acknowledge the dev score within the proof timeout")
		return
	boards.read_board(date, false, func(result: Dictionary) -> void: _read = result)
	timeout = create_timer(WAIT_SECONDS)
	while _read.is_empty() and timeout.time_left > 0:
		await process_frame
	var own: Dictionary = _read.get("own", {})
	if _read.get("status") != "ready" or own.is_empty() or int(own["score"]) < TEST_SCORE or int(own["rank"]) <= 0:
		_fail("Steam did not return the user's dev leaderboard entry")
		return
	print("DAY01B STEAM LIVE: PASS %s score=%d rank=%d entries=%d" % [board_name, own["score"], own["rank"], _read["count"]])
	quit()

func _fail(message: String) -> void:
	printerr("DAY01B STEAM LIVE: FAIL — ", message)
	quit(1)
