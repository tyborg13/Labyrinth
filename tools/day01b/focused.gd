extends SceneTree

const Fixtures = preload("res://tools/day01b/fixtures.gd")
const Daily = preload("res://scripts/daily_descent.gd")
const Store = preload("res://scripts/progression_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const FakeSteam = preload("res://tools/day01b/fake_steam.gd")
const InitialGraph = preload("res://scripts/initial_run_graph.gd")
const Disk = preload("res://scripts/persistence_disk_worker.gd")
const Preparation = preload("res://scripts/run_initial_preparation.gd")
const Score = preload("res://scripts/run_score_rules.gd")
const Chronicle = preload("res://tests/suites/chronicle_suite.gd")
const SETTLE_FRAMES := 8
const DEMO_SETTING := "LABYRINTH_DEMO"
const MENU_SIZE := Vector2i(1920, 1080)
const COMPACT_LAYOUT_SIZE := Vector2i(1280, 690)
const NORMAL_RUN_SEED := 728
const RUN_SCENE := "res://scenes/run_scene.tscn"
const PRE_EPOCH_DATE := "2026-11-30"
const ABANDON_ROOMS := 2
const EXISTING_BOARD_SCORE := 70
const EXISTING_BOARD_SECONDS := 600

class RunDepartureWitness extends "res://scripts/run_scene.gd":
	var departure: String
	var prepared_graph_used: bool

	func _commit_new_run(request: Dictionary, graph: Dictionary) -> bool:
		prepared_graph_used = not graph.is_empty()
		return super(request, graph)

	func _change_scene_to_file(path: String) -> void:
		departure = path

class TransitionWitness extends "res://scripts/main_menu.gd":
	var destination: String
	var launch_seed: Variant
	func _change_scene_to_file(path: String, prepare_run: Callable = Callable(), typed_seed: Variant = null) -> void:
		destination = path
		launch_seed = typed_seed
		prepare_run.call()

class TestBoards extends "res://scripts/steam_leaderboards.gd":
	var fake := FakeSteam.new()
	var release_mode: bool
	var profile_loads: int
	var skipped_upload_dates: Array[String]

	func skip_queued_upload(date: String) -> void:
		skipped_upload_dates.append(date)
		super(date)

	func _active_steam() -> Object: return fake if Daily.steam_active() else null
	func _board_name(date: String) -> String: return Daily.board_name(date, not release_mode)
	func _load_profile() -> Dictionary:
		profile_loads += 1
		return super()
	func _user_id() -> int: return FakeSteam.ACCOUNT

var _online: bool = true:
	set(value):
		_online = value
		Fixtures.set_steam_clock(value, _now)
var _now: int = Fixtures.timestamp():
	set(value):
		_now = value
		Fixtures.set_steam_clock(_online, value)
var _failures: Array[String]
var _checks: int
var _boards: TestBoards

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	OS.set_environment("SteamDeck", "1")
	Fixtures.use_account_folder(true)
	Fixtures.set_steam_clock(_online, _now)
	Daily.utc_time_override = func() -> int: return _now
	var suite: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	match suite:
		"panel":
			await _panel_states()
			await _menu_actions()
			await _pre_epoch()
			await _review_panel()
			await _review_own_row_write()
		"uploads":
			await _uploads()
			await _spent_attempt_without_save(true)
			await _spent_attempt_without_save(false)
			await _review_reconnects()
			await _review_namespaces_and_scan()
			await _review_pending_local_result()
			await _review_mismatched_terminal_board()
		"chronicle": await Chronicle.run(_check)
		_:
			_check(false, "Expected panel, uploads, or chronicle")
	for failure: String in _failures: printerr("FAIL: ", failure)
	print("DAY01B %s: %s (%d checks, %d failures)" % [suite, "PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	Daily.utc_time_override = Callable()
	Fixtures.reset_steam()
	quit(0 if _failures.is_empty() else 1)

func _panel_states() -> void:
	var stub := Fixtures.board_fixture(self)
	root.content_scale_size = MENU_SIZE
	var viewport := SubViewport.new()
	viewport.size = MENU_SIZE
	root.add_child(viewport)
	for data: Array in [
		["notplayed", true, "Begin Descent", "One scored attempt today · Next descent in 7 h"],
		["progress", true, "Continue", "Your scored attempt is in progress · Next descent in 7 h"],
		["ended", true, "Practice", "Your score 310 · Rank 23 of 418 · Next descent in 7 h"],
		["practice", true, "Continue", "Your score 310 · Rank 23 of 418 · Next descent in 7 h"],
		["offline", false, "Practice", "Steam is offline, so today is practice only"],
		["offline_progress", false, "Continue", "Steam is offline, so today is practice only"],
	]:
		var status: String = data[0]
		_online = data[1]
		stub.include_rank = status in ["ended", "practice"]
		_check(Fixtures.install_panel_state(status), "Prepare panel fixture " + status)
		var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
		viewport.add_child(menu)
		await process_frame
		var slab: Button = menu.daily_descent_button
		_check(slab.get_index() == menu.start_button.get_index() + 1 and menu.chronicle_button.get_index() == slab.get_index() + 1, "Daily slab sits between New Game and Chronicle")
		_check(slab.size.y == 66 and slab.get_parent().get_theme_constant("separation") == 12, "Seven-slab layout uses 66/12")
		_check(menu.profile_block.visible and menu.profile_block.position.y > menu.menu_column.get_rect().end.y, "Seven slabs clear the profile")
		slab.pressed.emit()
		var panel: Control = menu.get_node_or_null("DailyDescentPanel")
		if panel != null:
			if _online: _check(panel._rows.get_child(0).text == "Reading today's scores…", "Loading message before callback")
			await process_frame
			_check(panel._title.text == "3 December", "English UTC date")
			_check(panel._subline.get_parsed_text() == data[3] and panel._primary.text == data[2], "State copy and action " + status)
			_check(panel.get_viewport().gui_get_focus_owner() == panel._primary, "Primary initially focused")
			_check(panel._global.visible == _online and panel._friends.visible == _online, "Offline hides the tabs")
			_check(panel._rows.get_child_count() == (12 if stub.include_rank else (10 if _online else 1)), "Board row count " + status)
			if status == "notplayed": _countdown_subline(panel)
			if status == "ended": await _board_states(panel, stub)
			if status == "offline":
				var back := InputEventJoypadButton.new()
				back.button_index = JOY_BUTTON_B
				back.pressed = true
				menu._input(back)
			else:
				var escape := InputEventKey.new()
				escape.keycode = KEY_ESCAPE
				escape.pressed = true
				menu._input(escape)
			_check(menu.get_node_or_null("DailyDescentPanel") == null and slab.has_focus(), "Back restores title slab focus")
			print("PANEL %s: %s | %s" % [status, data[2], data[3]])
		else:
			_check(false, "Panel opened")
		menu.queue_free()
		await process_frame
	OS.set_environment(DEMO_SETTING, "1")
	var demo: Control = load("res://scenes/main_menu.tscn").instantiate()
	viewport.add_child(demo)
	await process_frame
	_check(not demo.daily_descent_button.visible and demo.start_button.size.y == 78 and demo.menu_column.get_theme_constant("separation") == 14, "Demo hides Daily and preserves six-slab geometry")
	demo.start_button.grab_focus()
	for button: Button in [demo.chronicle_button, demo.grimoire_button, demo.settings_button, demo.quit_button]:
		await _press_key(viewport, KEY_DOWN)
		_check(button.has_focus(), "Demo keyboard order reaches " + button.text)
	print("DEMO MENU: Daily hidden, 78 px slabs, 14 px separation")
	OS.unset_environment(DEMO_SETTING)
	demo.queue_free()
	viewport.queue_free()
	stub.queue_free()
	await process_frame

func _countdown_subline(panel: Control) -> void:
	for fixture: Array in [[Fixtures.MOCK_SECONDS_TO_MIDNIGHT, "7 h"], [59 * 60, "59 min"], [30, "1 min"]]:
		_now = Fixtures.timestamp(fixture[0])
		panel.refresh()
		_check(panel._subline.get_parsed_text().ends_with("Next descent in " + fixture[1]), "Subline countdown updates to " + fixture[1])
	_now = Fixtures.timestamp()
	panel.refresh()
	print("COUNTDOWN: 7 h 59 min -> 7 h | 59 min -> 59 min | 30 s -> 1 min")

func _menu_actions() -> void:
	_online = true
	var stub := Fixtures.board_fixture(self)
	_check(Fixtures.install_panel_state("progress"), "Prepare matching saved daily")
	var viewport := SubViewport.new()
	viewport.size = MENU_SIZE
	root.add_child(viewport)
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	menu.set_script(TransitionWitness)
	viewport.add_child(menu)
	await _settle()
	menu.continue_button.grab_focus()
	for button: Button in [menu.start_button, menu.daily_descent_button, menu.chronicle_button]:
		await _press_key(viewport, KEY_DOWN)
		_check(button.has_focus(), "Real keyboard focus reaches " + button.text)
	viewport.size = COMPACT_LAYOUT_SIZE
	await _settle()
	_check(menu.daily_descent_button.size.y == 64 and menu.menu_column.get_theme_constant("separation") == 12, "Compact seven-slab layout uses 64/12")
	viewport.size = MENU_SIZE
	await _settle()
	menu.daily_descent_button.pressed.emit()
	var panel: Control = menu.get_node("DailyDescentPanel")
	await _press_key(viewport, KEY_UP)
	_check(panel._friends.has_focus(), "Primary goes up to Friends")
	await _press_key(viewport, KEY_LEFT)
	_check(panel._global.has_focus(), "Tabs navigate left and right")
	await _press_key(viewport, KEY_DOWN)
	_check(panel._back.has_focus(), "Global goes down to Back")
	await _press_key(viewport, KEY_RIGHT)
	_check(panel._primary.has_focus(), "Back goes right to the primary")
	await _press_key(viewport, KEY_ENTER)
	_check(menu.destination == RUN_SCENE and bool(root.get_meta("labyrinth_resume_saved_run", false)), "Continue uses the real menu resume intent")
	_check(not menu.replacement_panel.visible and not root.has_meta(Daily.MENU_REQUEST), "Today's daily skips replacement confirmation")
	if root.has_meta("labyrinth_resume_saved_run"): root.remove_meta("labyrinth_resume_saved_run")
	menu.destination = ""
	_check(Fixtures.install_panel_state("notplayed"), "Prepare different saved run")
	var state: Dictionary = Fixtures.EngineScript.new().create_new_run(NORMAL_RUN_SEED, Store.default_data())
	_check(Store.save_run_state(state), "Write normal replacement fixture")
	menu.daily_descent_button.pressed.emit()
	panel = menu.get_node("DailyDescentPanel")
	await _settle()
	panel._primary.pressed.emit()
	_check(menu.replacement_panel.visible and not panel.visible and menu.destination.is_empty(), "Begin uses the existing replacement confirmation")
	await _press_key(viewport, KEY_ESCAPE)
	_check(panel.visible and panel._primary.has_focus() and not menu.replacement_panel.visible, "Escape returns from replacement confirmation")
	panel._primary.pressed.emit()
	menu.replacement_confirm_button.pressed.emit()
	_check(menu.destination == RUN_SCENE and (root.get_meta(Daily.MENU_REQUEST, {}) as Dictionary).get("date") == Fixtures.DATE, "Confirmation hands daily intent to the real run transition")
	if root.has_meta(Daily.MENU_REQUEST): root.remove_meta(Daily.MENU_REQUEST)
	print("MENU INPUT: Continue → New Game → Daily Descent → Chronicle; daily Continue and replacement intent verified")
	viewport.queue_free()
	stub.queue_free()
	await _settle()

func _pre_epoch() -> void:
	_online = false
	_now = Daily.date_timestamp(PRE_EPOCH_DATE)
	_check(Fixtures.install_panel_state("notplayed"), "Prepare pre-epoch menu")
	var boards := Fixtures.board_fixture(self)
	var viewport := SubViewport.new()
	viewport.size = MENU_SIZE
	root.add_child(viewport)
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	viewport.add_child(menu)
	await _settle()
	_check(not menu.daily_descent_button.visible and menu.start_button.size.y == 78 and menu.menu_column.get_theme_constant("separation") == 14, "Pre-epoch menu uses the six-slab layout")
	menu._open_daily_descent()
	_check(menu.get_node_or_null("DailyDescentPanel") == null, "Pre-epoch opener cannot attach an empty panel")
	menu._on_settings_button_pressed()
	_now = Fixtures.timestamp()
	menu._on_settings_back_button_pressed()
	await _settle()
	_check(menu.daily_descent_button.visible and menu.start_button.size.y == 66 and menu.menu_column.get_theme_constant("separation") == 12, "Closing Settings at a valid date restores the daily slab")
	menu.daily_descent_button.pressed.emit()
	var panel: Control = menu.get_node("DailyDescentPanel")
	_now = Daily.date_timestamp(PRE_EPOCH_DATE)
	_check(not panel.refresh() and not panel.visible, "An open panel hides immediately when the recipe becomes unavailable")
	await _settle()
	_check(menu.get_node_or_null("DailyDescentPanel") == null and menu.start_button.has_focus(), "Pre-epoch refresh closes the panel and restores menu focus")
	_check(not menu.daily_descent_button.visible and menu.start_button.size.y == 78, "Returning from the daily panel recalculates visibility and sizing")
	print("PRE-EPOCH: six slabs at 78/14; valid date restored the slab; invalid open panel closed to menu focus")
	_now = Fixtures.timestamp()
	viewport.queue_free()
	boards.queue_free()
	await _settle()

func _review_panel() -> void:
	_now = Fixtures.timestamp()
	_online = false
	Fixtures.use_account_folder(false)
	Fixtures.install_storage("day01b-review-generic")
	var viewport := SubViewport.new()
	viewport.size = MENU_SIZE
	root.add_child(viewport)
	var stub := Fixtures.board_fixture(self)
	stub.include_rank = false
	var menu: Control = _mount_witness(viewport)
	await _settle()
	menu.daily_descent_button.pressed.emit()
	var panel: Control = menu.get_node("DailyDescentPanel")
	Fixtures.set_steam_clock(true, _now, true)
	_check(Daily.steam_active() and not Daily.steam_service().uses_steam_account_dir(), "Reconnect left the generic folder in use")
	_check(panel._primary.text == "Practice" and panel._subline.get_parsed_text() == "Steam is offline, so today is practice only", "Reconnect on the generic folder is practice only")
	panel._primary.pressed.emit()
	var selection: Dictionary = root.get_meta(Daily.MENU_REQUEST, {})
	_check(bool(selection.get("practice", false)) and not selection.get("can_score", true), "Generic-folder press carries practice eligibility")
	root.remove_meta(Daily.MENU_REQUEST)
	menu.queue_free()
	await _settle()
	print("FOLDER GUARD: offline launch then reconnect on generic folder stayed practice")

	Fixtures.use_account_folder(true)
	_online = true
	Fixtures.set_steam_clock(true, 0)
	Fixtures.install_storage("day01b-review-zero-time")
	menu = _mount_witness(viewport)
	await _settle()
	menu.daily_descent_button.pressed.emit()
	panel = menu.get_node("DailyDescentPanel")
	_check(Daily.today_utc() == Fixtures.DATE and panel._primary.text == "Practice", "Server time zero uses local UTC for practice")
	_check(panel._subline.get_parsed_text() == "Steam is offline, so today is practice only", "Zero server time uses the offline copy")
	panel.cancel()
	menu.queue_free()
	await _settle()
	print("CLOCK GUARD: server time 0 selected local-date practice")

	_now = Daily.date_timestamp(Fixtures.DATE) - 1
	Fixtures.install_storage("day01b-review-midnight")
	_check(Store.save_data(Store.default_data()), "Install the midnight fixture profile")
	stub.result_status = "failed"
	menu = _mount_witness(viewport)
	await _settle()
	menu.daily_descent_button.pressed.emit()
	panel = menu.get_node("DailyDescentPanel")
	_check(panel._primary.disabled and panel._primary.text == "Begin Descent", "Begin is disabled with its approved copy while the own read is pending")
	panel._primary.pressed.emit()
	_check(menu.destination.is_empty(), "Even a forced press cannot bypass the pending own read")
	await _settle()
	_check(not panel._primary.disabled and panel._primary.text == "Begin Descent", "Failed board read restores local-record eligibility")
	_now += 1
	panel._primary.pressed.emit()
	_check(menu.destination.is_empty() and panel._date == Fixtures.DATE and panel._primary.has_focus(), "Midnight press refreshes the date and keeps focus without starting")
	await _settle()
	panel._primary.pressed.emit()
	selection = root.get_meta(Daily.MENU_REQUEST, {})
	if root.has_meta(Daily.MENU_REQUEST): root.remove_meta(Daily.MENU_REQUEST)
	var launch_date: String = Time.get_date_string_from_unix_time(_now)
	var seed: int = Daily.recipe(launch_date)["seed"]
	_check(selection.get("date") == launch_date and selection.get("can_score", false) and menu.launch_seed == seed,
		"Second press captures the new date, eligibility and graph seed")
	menu.queue_free()
	stub.queue_free()
	await _settle()
	if not selection.is_empty(): await _review_prepared_graph(selection)
	print("MIDNIGHT: first press refreshed without starting; second press froze the new date and seed")
	print("BOARD FALLBACK: failed own read enabled Begin from the local record")

	_now = Fixtures.timestamp()
	_online = true
	Fixtures.install_storage("day01b-review-board-recovery")
	_check(not FileAccess.file_exists(Store._storage_path), "Board authority proof starts without a profile file")
	_install_test_boards()
	_boards.fake.seed_own_score(Daily.board_name(Fixtures.DATE), Fixtures.SCORE, Fixtures.RUN_SECONDS)
	menu = _mount_witness(viewport)
	await _settle()
	menu.daily_descent_button.pressed.emit()
	panel = menu.get_node("DailyDescentPanel")
	await _settle()
	var attempt: Dictionary = _entry()
	_check(attempt.get("outcome") == "board" and attempt.get("score") == Fixtures.SCORE
		and attempt.get("run_seconds") == Fixtures.RUN_SECONDS and attempt.get("uploaded", false), "Board own row reconstructs the spent receipt on disk")
	_check(panel._primary.text == "Practice" and panel._subline.get_parsed_text().begins_with("Your score 310"), "Restored board receipt displays the ended state")
	_check(_boards.fake.uploads.is_empty(), "Board authority never re-uploads the recovered entry")
	_check(_boards.skipped_upload_dates == [Fixtures.DATE], "A new board receipt is promoted once before canceling its queued upload")
	print("BOARD AUTHORITY: absent profile recovered score=310 seconds=2160 outcome=board uploaded=true; no upload")
	viewport.queue_free()
	_boards.queue_free()
	await _settle()

func _review_own_row_write() -> void:
	_now = Fixtures.timestamp()
	_online = true
	Fixtures.install_storage("day01b-own-row-write")
	var profile: Dictionary = Store.default_data()
	Daily.start_attempt(profile, Fixtures.DATE)
	var saved: Dictionary = Fixtures.EngineScript.new().create_daily_run(Daily.recipe(Fixtures.DATE), profile, false)
	_check(Store.save_data(profile) and Store.save_run_state(saved), "Install a started attempt with its resumable checkpoint")
	_install_test_boards()
	_boards.fake.seed_own_score(Daily.board_name(Fixtures.DATE), Fixtures.SCORE, Fixtures.RUN_SECONDS)
	_boards.fake.hold_own_callback = true
	var viewport := SubViewport.new()
	viewport.size = MENU_SIZE
	root.add_child(viewport)
	var menu := _mount_witness(viewport)
	await _settle()
	menu.daily_descent_button.pressed.emit()
	var panel: Control = menu.get_node("DailyDescentPanel")
	await _settle()
	_check(_entry().get("status") == "started" and _boards.fake.held_own_board != 0, "The requested own row is held while the attempt remains started")
	var release := Semaphore.new()
	var blocker := Disk.submit(func() -> bool:
		release.wait()
		return true)
	_boards.fake.deliver_held_own_row()
	_check(panel._attempt().get("status") == "ended" and panel._attempt().get("score") == Fixtures.SCORE,
		"The panel updates its receipt while the disk worker is held")
	_check(_entry().get("status") == "started" and _boards.skipped_upload_dates.is_empty(),
		"The own-row callback returned before the write or cancellation")
	release.post()
	await blocker.wait_in_tree(self)
	await _settle()
	var recovered: Dictionary = _entry()
	_check(recovered.get("outcome") == "board" and recovered.get("score") == Fixtures.SCORE
		and recovered.get("run_seconds") == Fixtures.RUN_SECONDS and recovered.get("uploaded", false),
		"The worker settles the started receipt after the FIFO frees")
	_check(_boards.fake.uploads.is_empty() and _boards.skipped_upload_dates == [Fixtures.DATE],
		"Only the durable board write can cancel, and the recovery sends no score")
	print("STARTED RECEIPT: own-row callback returned with the disk FIFO held; board result persisted after release with no upload")
	viewport.queue_free()
	_boards.queue_free()
	await _settle()

func _mount_witness(viewport: Viewport) -> Control:
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	menu.set_script(TransitionWitness)
	viewport.add_child(menu)
	return menu

func _review_prepared_graph(selection: Dictionary) -> void:
	# Use the same run-side preparation and graph job as a loading cover. Move
	# both sources after the press to prove reservation uses the captured intent.
	_now += Daily.DAY_SECONDS
	_online = false
	var host: Node = load(RUN_SCENE).instantiate()
	host.set_script(RunDepartureWitness)
	host.request_staged_initial_ui()
	root.add_child(host)
	root.set_meta(Daily.MENU_REQUEST, selection)
	var request: Dictionary = host._prepare_initial_run_state()
	if not request.has("graph_modifiers"):
		_check(false, "Frozen selection must stage the graph inputs")
		host.queue_free()
		await _settle()
		return
	var present := func() -> Signal: return process_frame
	var active := func() -> bool: return is_instance_valid(host)
	var job := InitialGraph.start_for(root, request["seed"], request["depth"], present, request["graph_modifiers"])
	host.adopt_initial_run_graph(job)
	_check(await Preparation._finish_new_run(host, request, present, active), "Prepared graph commits through the normal boot path")
	_check(host.prepared_graph_used and not job.pending and not job.cancellation.is_cancelled(), "Daily uses the prepared worker graph")
	var date: String = selection["date"]
	_check(host._run_state.get(Daily.DATE_KEY) == date and not host._run_state.get(Daily.PRACTICE_KEY, true)
		and Store.load_data().get(Daily.ATTEMPTS_KEY, {}).get(date, {}).get("status") == "started",
		"Clock and connectivity changes during load cannot change the sampled reservation")
	var reference: Dictionary = Fixtures.EngineScript.new().create_daily_run(Daily.recipe(date), Store.default_data(), false)
	_check(host._run_state["map_sections"] == reference["map_sections"], "Prepared graph preserves the recipe's synchronous layout")
	print("PREPARED DAILY: worker graph used; layout, frozen seed/date and scored reservation match")
	host.queue_free()
	await _settle()

func _press_key(viewport: Viewport, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	viewport.push_input(event, true)
	await process_frame
	event.pressed = false
	viewport.push_input(event, true)
	await process_frame

func _board_states(panel: Control, stub: Node) -> void:
	panel._friends.pressed.emit()
	await process_frame
	_check(stub.requested_scopes.back() and panel._friends.engaged() and not panel._global.engaged(), "Friends tab retains its selected look")
	_check(panel._rows.get_child_count() == 3 and panel._rows.get_child(2).position.y == 60, "Friends includes the highlighted own row at 30 px pitch")
	print("PANEL friends: 3 rows; own row in the list at y 60")
	stub.include_rank = false
	panel._global.pressed.emit()
	await process_frame
	_check(panel._subline.get_parsed_text() == "Your score 310 · Next descent in 7 h", "Ended without known rank")
	print("PANEL ended, rank unknown: Your score 310 · Next descent in 7 h")
	stub.result_status = "empty"
	panel._friends.pressed.emit()
	await process_frame
	_check(panel._rows.get_child(0).text == "No friends have a score today.", "Empty Friends message")
	panel._global.pressed.emit()
	await process_frame
	_check(panel._rows.get_child(0).text == "No scores yet today.", "Empty Global message")
	stub.result_status = "failed"
	panel._friends.pressed.emit()
	await process_frame
	_check(panel._rows.get_child(0).text == "Scores couldn't be read.", "Board failure message")
	stub.result_status = "ready"

func _uploads() -> void:
	Fixtures.install_storage("day01b-upload-proof")
	Analytics.set_storage_dir("user://day01b-upload-proof-analytics")
	_install_test_boards()
	_check(Store.save_data(Store.default_data()), "Create isolated profile")
	_online = false
	var host: Node = load("res://scenes/run_scene.tscn").instantiate()
	host.set_script(RunDepartureWitness)
	root.set_meta(Daily.MENU_REQUEST, Daily.sample())
	root.add_child(host)
	_check(host.has_installed_run() and host._run_state.get(Daily.PRACTICE_KEY, false) and _entry().is_empty(), "Menu entry starts offline practice with no attempt")
	print("OFFLINE START: practice=true, daily entry absent")
	_online = true
	for outcome: String in ["victory", "defeat", "abandoned"]:
		_now += Daily.DAY_SECONDS
		_check(host.start_daily() and not host._run_state.get(Daily.PRACTICE_KEY, true), "First online start reserves a scored attempt")
		_boards.fake.fail_next_upload = outcome == "defeat"
		var before: int = _boards.fake.uploads.size()
		if outcome == "abandoned":
			var earned: int = _seed_abandon_score(host)
			_check(Store.save_run_state(host._run_state), "Save the scored daily before starting New Game")
			host._start_run()
			_check(not Daily.active(host._run_state) and _entry().get("score") == earned and _entry().get("run_seconds") == Fixtures.RUN_SECONDS, "New Game settles the saved daily with its real result")
			print("REPLACEMENT PATH: New Game over a resumable daily settled abandoned score=%d seconds=%d" % [_entry()["score"], _entry()["run_seconds"]])
		else: _end_run(host, outcome)
		_check(_entry().get("status") == "ended" and _entry().get("outcome") == outcome and not _entry().get("uploaded", true), "Attempt committed before callback " + outcome)
		_check(not _boards._uploads.is_empty(), "The run end queued the upload without a manual retry")
		_boards.submit(Daily.today_utc())
		await _settle()
		_check(_boards.fake.uploads.size() == before + 1, "One upload in flight for " + outcome)
		var submission: Dictionary = _boards.fake.uploads.back() if not _boards.fake.uploads.is_empty() else {}
		_check(submission.get("board") == Fixtures.Boards.board_name(Daily.today_utc()) and submission.get("score") == _entry().get("score"), "Board name and exact score")
		_check(submission.get("details") == PackedInt32Array([_entry()["run_seconds"], Daily.deck_index(Daily.recipe(Daily.today_utc()))]), "Upload details contain seconds and deck index")
		print("UPLOAD %s: score=%s details=%s uploaded=%s" % [outcome, submission.get("score"), submission.get("details"), _entry().get("uploaded")])
		if outcome == "defeat":
			_check(submission.get("score") == 0 and not _entry().get("uploaded", true), "Zero score is submitted; failure leaves it pending")
			_boards.submit(Daily.today_utc())
			await _settle()
			_check(_boards.fake.uploads.size() == before + 1, "Repeated terminal hooks cannot retry a failed upload")
			_boards.retry_pending()
			await _settle()
			_check(_boards.fake.uploads.size() == before + 2 and _entry().get("uploaded", false), "Failed upload retries once and acknowledges success")
			print("UPLOAD RETRY: failure stayed pending, retry acknowledged")
		else:
			_check(_entry().get("uploaded", false), "Successful callback acknowledged")
		before = _boards.fake.uploads.size()
		_check(host.start_daily() and host._run_state.get(Daily.PRACTICE_KEY, false), "Ended date replays as practice")
		_end_run(host, "defeat")
		_boards.retry_pending()
		await _settle()
		_check(_boards.fake.uploads.size() == before, "Practice and retry scan leave completed uploads alone")
	print("PRACTICE: no upload on three terminal replays")
	await _check_reads()
	_now += Daily.DAY_SECONDS
	_check(host.start_daily(), "Install a scored daily for explicit Abandon")
	var earned: int = _seed_abandon_score(host)
	host._on_abandon_run_pressed()
	_check(host.departure == "res://scenes/main_menu.tscn" and not Store.has_saved_run() and _entry().get("outcome") == "abandoned" and _entry().get("score") == earned, "Abandon settles the real score before returning to the title")
	await _settle()
	_check(_entry().get("uploaded", false), "Explicit Abandon submits the settled attempt")
	print("ABANDON PATH: Abandon Run settled abandoned score=%d before returning to the title" % earned)
	var events: Array[Dictionary] = Analytics.load_all_events().filter(func(row: Dictionary) -> bool: return row["event_type"] == "daily_leaderboard_upload")
	var results: Array = events.map(func(row: Dictionary) -> String: return row["payload"]["result"])
	_check(results == ["ok", "failed", "retry_ok", "ok", "ok"], "Additive analytics result sequence")
	print("UPLOAD ANALYTICS: ", results)
	host.queue_free()
	_boards.queue_free()
	await process_frame

func _seed_abandon_score(host: Node) -> int:
	host._run_state["run_stats"]["rooms_explored"] = ABANDON_ROOMS
	host._run_state["run_stats"]["run_seconds"] = Fixtures.RUN_SECONDS
	return int(Score.score(host._run_state, "abandoned")["total"])

func _spent_attempt_without_save(online: bool) -> void:
	_now = Fixtures.timestamp()
	_online = online
	var mode: String = "online" if online else "offline"
	var label: String = "day01b-spent-" + mode
	Fixtures.install_storage(label)
	Analytics.set_storage_dir("user://%s-analytics" % label)
	var profile: Dictionary = Store.default_data()
	_check(Daily.start_attempt(profile, Daily.today_utc()) and Store.save_data(profile) and not Store.has_saved_run(), "Persist a started reservation without its checkpoint")
	var viewport := SubViewport.new()
	viewport.size = MENU_SIZE
	root.add_child(viewport)
	if online: _install_test_boards()
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	viewport.add_child(menu)
	await _settle()
	menu.daily_descent_button.pressed.emit()
	var panel: Control = menu.get_node("DailyDescentPanel")
	_check(_entry() == {"status": "ended", "outcome": "abandoned", "score": 0, "run_seconds": 0, "uploaded": false, "board": Daily.board_name(Fixtures.DATE)}, "Opening the panel durably settles the missing save at zero")
	_check(panel._subline.get_parsed_text() == "Your score 0 · Next descent in 7 h" and panel._primary.text == "Practice" and panel._note.text == "Today's score is in. Further descents today are practice.", "Spent attempt renders the ended state")
	if online:
		_check(_boards._uploads.size() == 1, "Online settlement queues one upload")
		panel.cancel()
		menu.daily_descent_button.pressed.emit()
		_check(_boards._uploads.size() == 1, "Reopening during upload reuses its pending submission")
		await _settle()
		menu.get_node("DailyDescentPanel").cancel()
		menu.daily_descent_button.pressed.emit()
		await _settle()
		_check(_boards.fake.uploads.size() == 1 and _entry().get("uploaded", false), "Reopening after callback does not submit again")
		print("MISSING SAVE PATH online: panel settled abandoned score=0 seconds=0; one upload across reopen")
	else:
		var offline_boards := root.get_node_or_null(Fixtures.Boards.SERVICE_NAME)
		_check(offline_boards == null or offline_boards._uploads.is_empty(), "Offline settlement queues no Steam upload")
		if offline_boards != null: offline_boards.queue_free()
		menu.queue_free()
		await _settle()
		_online = true
		_install_test_boards()
		menu = load("res://scenes/main_menu.tscn").instantiate()
		viewport.add_child(menu)
		await _settle()
		_check(not is_instance_valid(menu.get_node_or_null("DailyDescentPanel")) and _boards.fake.uploads.size() == 1 and _entry().get("uploaded", false), "Next online title launch retries before opening the panel")
		var events: Array[Dictionary] = Analytics.load_all_events().filter(func(row: Dictionary) -> bool: return row["event_type"] == "daily_leaderboard_upload")
		_check(events.size() == 1 and events[0]["payload"]["result"] == "retry_ok", "Launch upload is recorded as a successful retry")
		print("MISSING SAVE PATH offline: panel settled abandoned score=0 seconds=0 locally; next online title launch uploaded")
	viewport.queue_free()
	_boards.queue_free()
	await _settle()

func _install_test_boards() -> void:
	_boards = TestBoards.new()
	_boards.name = Fixtures.Boards.SERVICE_NAME
	root.add_child(_boards)

func _review_reconnects() -> void:
	_now = Fixtures.timestamp()
	_online = true
	Fixtures.install_storage("day01b-review-reconnect")
	Analytics.set_storage_dir("user://day01b-review-reconnect-analytics")
	_check(Store.save_data(Store.default_data()), "Save the reconnect fixture profile")
	_install_test_boards()
	await _settle()
	var host: Node = load(RUN_SCENE).instantiate()
	root.set_meta(Daily.MENU_REQUEST, Daily.sample())
	root.add_child(host)
	_go_offline()
	_end_run(host, "defeat")
	_check(not _entry().get("uploaded", true) and _boards.fake.uploads.is_empty(), "Run ended offline without submitting")
	_go_online()
	await _settle()
	_check(_boards.fake.uploads.size() == 1 and _entry().get("uploaded", false), "Reconnect in RunScene scans after the initial scan")
	_go_offline()
	host.queue_free()
	await _settle()
	_now += 2 * Daily.DAY_SECONDS
	var yesterday: String = Time.get_date_string_from_unix_time(_now - Daily.DAY_SECONDS)
	var today: String = Daily.today_utc()
	# Model a later lost checkpoint with yesterday's reservation. Retain a
	# distinct pending terminal entry to prove the title reconnect scan too.
	var profile: Dictionary = Store.load_data()
	_check(Daily.start_attempt(profile, yesterday) and Daily.start_attempt(profile, today), "Reserve fixtures for the missing date and the title reconnect")
	Daily.end_attempt(profile, {Daily.DATE_KEY: today}, "abandoned", 5, 60)
	_check(Store.save_data(profile) and Store.clear_saved_run(), "Install stranded and pending receipts without a checkpoint")
	var viewport := SubViewport.new()
	viewport.size = MENU_SIZE
	root.add_child(viewport)
	var menu: Control = _mount_witness(viewport)
	await _settle()
	_go_online()
	await _settle()
	_check(_boards.fake.uploads.size() == 2 and _entry().get("uploaded", false), "Title reconnect submits the second pending attempt once")
	menu.daily_descent_button.pressed.emit()
	await _settle()
	var prior: Dictionary = Store.load_data()[Daily.ATTEMPTS_KEY][yesterday]
	_check(prior.get("outcome") == "abandoned" and prior.get("score") == 0 and prior.get("uploaded", false), "Opening today's panel settles and uploads yesterday's stranded reservation")
	_check(_boards.fake.uploads.size() == 3, "Yesterday's abandoned reservation submits once")
	print("RECONNECTS: RunScene and title each retried one new pending upload")
	print("YESTERDAY: missing checkpoint settled abandoned at zero on its stored board")
	viewport.queue_free()
	_boards.queue_free()
	await _settle()

func _go_offline() -> void:
	_online = false
	Fixtures.set_steam_clock(false, _now, true)

func _go_online() -> void:
	_online = true
	Fixtures.set_steam_clock(true, _now, true)

func _review_namespaces_and_scan() -> void:
	_online = true
	_now = Fixtures.timestamp() + 59 * Daily.DAY_SECONDS
	Fixtures.install_storage("day01b-review-namespaces")
	Analytics.set_storage_dir("user://day01b-review-namespaces-analytics")
	var profile: Dictionary = Store.default_data()
	var release_date: String = Time.get_date_string_from_unix_time(_now - Daily.DAY_SECONDS)
	var dev_date: String = Daily.today_utc()
	var legacy_date: String = Time.get_date_string_from_unix_time(_now - 2 * Daily.DAY_SECONDS)
	for offset: int in range(60):
		var date: String = Time.get_date_string_from_unix_time(_now - offset * Daily.DAY_SECONDS)
		var board: String = Daily.board_name(date, date == dev_date)
		Daily.start_attempt(profile, date, board)
		if date == legacy_date: (profile[Daily.ATTEMPTS_KEY][date] as Dictionary).erase("board")
		Daily.end_attempt(profile, {Daily.DATE_KEY: date, Daily.BOARD_KEY: board}, "defeat", 10, 120)
		var entry: Dictionary = profile[Daily.ATTEMPTS_KEY][date]
		entry["uploaded"] = date not in [release_date, dev_date, legacy_date]
	_check(Store.save_data(profile), "Persist all 60 dated receipts")
	_go_offline()
	_install_test_boards()
	_boards.release_mode = true
	_go_online()
	var read_results: Array[Dictionary]
	var record := func(board: Dictionary) -> void: read_results.append(board)
	var request_after_scan := func() -> void:
		_check(_boards._queue.size() == 2, "The pending uploads were queued before the panel read")
		_boards.read_board(release_date, false, record)
	request_after_scan.call_deferred()
	await _settle()
	await _settle()
	_check(_boards.profile_loads == 1, "A scan with 60 attempts loads the profile exactly once")
	_check(read_results.size() == 1 and _boards.fake.operations[0] == "read", "The first panel read reaches Steam before queued uploads")
	_check(_boards.fake.uploads.size() == 2 and _boards.fake.uploads.all(func(upload: Dictionary) -> bool: return str(upload["board"]).begins_with("daily_")), "Release uploads its own and the legacy result only")
	_check(not _entry().get("uploaded", true), "Release cannot acknowledge the dev receipt")
	print("SCAN: 60 receipts, %d profile load; first Steam operation was a read" % _boards.profile_loads)
	_boards.release_mode = false
	profile = Store.load_data()
	profile[Daily.ATTEMPTS_KEY][release_date]["uploaded"] = false
	# Recreate the same release result as pending on disk to test the other
	# direction without reusing the original acknowledged profile.
	Store.set_storage_path("user://day01b-review-dev-profile.json")
	_check(Store.save_data(profile), "Prepare simultaneous pending dev and release receipts")
	_go_offline()
	_go_online()
	await _settle()
	_check(_boards.fake.uploads.size() == 3 and _boards.fake.uploads.back()["board"] == Daily.board_name(dev_date, true), "Dev uploads its own receipt and skips release")
	_check(_entry().get("uploaded", false) and not Store.load_data()[Daily.ATTEMPTS_KEY][release_date].get("uploaded", true), "Acknowledgment is scoped to the stored board")
	print("BOARD NAMESPACES: release sent release and legacy; dev sent dev only; foreign receipts remained pending")
	await _review_deferred_ack()
	_boards.queue_free()
	await _settle()

func _review_deferred_ack() -> void:
	_now += Daily.DAY_SECONDS
	var date: String = Daily.today_utc()
	var profile: Dictionary = Store.load_data()
	_check(Daily.start_attempt(profile, date), "Reserve the deferred write fixture")
	Daily.end_attempt(profile, {Daily.DATE_KEY: date}, "defeat", 0, 60)
	_check(Store.save_data(profile), "Install the pending receipt for the deferred write")
	_boards.fake.hold_upload_callback = true
	_boards.submit(date)
	await _settle()
	var release := Semaphore.new()
	var blocker := Disk.submit(func() -> bool:
		release.wait()
		return true)
	_boards.fake.leaderboard_score_uploaded.emit(true, _boards._handle, {})
	_check(_boards._ack_in_flight.size() == 1 and not _entry().get("uploaded", true),
		"Steam callback returned with receipt write queued behind a held disk transaction")
	release.post()
	await blocker.wait_in_tree(self)
	await _settle()
	_check(_entry().get("uploaded", false), "Worker acknowledgment committed after the blocker released")
	print("ACKNOWLEDGMENT: Steam callback returned with the disk worker held; receipt committed after release")

func _review_pending_local_result() -> void:
	_now = Fixtures.timestamp()
	_online = true
	Fixtures.install_storage("day01b-local-result-precedence")
	Analytics.set_storage_dir("user://day01b-local-result-precedence-analytics")
	var date: String = Daily.today_utc()
	var board: String = Daily.board_name(date)
	var profile: Dictionary = Store.default_data()
	Daily.start_attempt(profile, date, board)
	Daily.end_attempt(profile, {Daily.DATE_KEY: date, Daily.BOARD_KEY: board}, "victory", Fixtures.SCORE, Fixtures.RUN_SECONDS)
	_check(Store.save_data(profile), "Persist local score 310 awaiting upload")
	_install_test_boards()
	_boards.fake.seed_own_score(board, EXISTING_BOARD_SCORE, EXISTING_BOARD_SECONDS)
	_boards.fake.hold_upload_callback = true
	var viewport := SubViewport.new()
	viewport.size = MENU_SIZE
	root.add_child(viewport)
	var menu := _mount_witness(viewport)
	menu.daily_descent_button.pressed.emit()
	var panel: Control = menu.get_node("DailyDescentPanel")
	await _settle()
	var pending: Dictionary = _entry()
	_check(panel._subline.get_parsed_text().begins_with("Your score 310") and pending.get("score") == Fixtures.SCORE
		and pending.get("run_seconds") == Fixtures.RUN_SECONDS and pending.get("outcome") == "victory"
		and not pending.get("uploaded", true), "The lower board row cannot replace the pending local result")
	_check(_boards.fake.operations.front() == "read" and _boards.skipped_upload_dates.is_empty(),
		"The own-row read ran before the upload and could not cancel it")
	_check(_boards.fake.uploads.size() == 1 and _boards.fake.uploads[0].get("score") == Fixtures.SCORE,
		"The original score 310 submits once")
	_boards.fake.leaderboard_score_uploaded.emit(true, _boards._handle, {})
	await _settle()
	panel.cancel()
	menu.daily_descent_button.pressed.emit()
	await _settle()
	_check(_entry().get("uploaded", false) and _entry().get("score") == Fixtures.SCORE and _boards.fake.uploads.size() == 1,
		"The successful upload preserves the local result when reopened")
	print("LOCAL RESULT: board 70 left pending local 310 intact; 310 uploaded once")
	viewport.queue_free()
	_boards.queue_free()
	await _settle()

func _review_mismatched_terminal_board() -> void:
	_now = Fixtures.timestamp()
	_online = true
	Fixtures.install_storage("day01b-terminal-board-mismatch")
	Analytics.set_storage_dir("user://day01b-terminal-board-mismatch-analytics")
	var date: String = Daily.today_utc()
	var release_board: String = Daily.board_name(date, false)
	var dev_board: String = Daily.board_name(date, true)
	var profile: Dictionary = Store.default_data()
	Daily.start_attempt(profile, date, release_board)
	_check(Store.save_data(profile), "Save the started release receipt")
	var receipt: Dictionary = _entry()
	var terminal: Dictionary = Fixtures.EngineScript.new().create_daily_run(Daily.recipe(date), Store.default_data(), false)
	terminal["mode"] = "defeat"
	terminal[Daily.BOARD_KEY] = dev_board
	terminal["run_stats"]["rooms_explored"] = ABANDON_ROOMS
	var dev_score: int = int(Score.score(terminal, "defeat")["total"])
	_check(dev_score > 0 and Store.save_run_state(terminal), "Save a terminal dev checkpoint with a nonzero score")
	var checkpoint: Dictionary = Store.read_resumable_checkpoint(false, true)
	_check(checkpoint["status"] == Store.RunFile.TERMINAL and checkpoint.get("state", {}).get(Daily.BOARD_KEY) == dev_board,
		"The production settlement reader selects the terminal dev checkpoint")
	_install_test_boards()
	_boards.release_mode = true
	var viewport := SubViewport.new()
	viewport.size = MENU_SIZE
	root.add_child(viewport)
	var menu := _mount_witness(viewport)
	menu.daily_descent_button.pressed.emit()
	await _settle()
	_check(is_instance_valid(menu.get_node_or_null("DailyDescentPanel")) and _entry() == receipt,
		"Terminal settlement leaves the same-date release receipt started")
	_boards.retry_pending()
	await _settle()
	_check(_boards.fake.uploads.is_empty(), "Release retry cannot submit the dev terminal result")
	print("TERMINAL BOARD: dev checkpoint score=%d left the same-date release receipt started; zero release submissions" % dev_score)
	viewport.queue_free()
	_boards.queue_free()
	await _settle()

func _check_reads() -> void:
	var captured: Array[Dictionary]
	_boards.read_board(Daily.today_utc(), false, func(board: Dictionary) -> void: captured.append(board))
	await _settle()
	_check(captured.size() == 1 and captured[0].get("own", {}).get("rank") == 23 and captured[0].get("count") == 23, "Global top and own rank arrive together")
	_check(captured.size() == 1 and captured[0].get("rows", [{}])[0].get("name") == "", "Score arrives while persona is pending")
	var received: Array[String]
	_boards.persona_changed.connect(func(_id: int, persona: String) -> void: received.append(persona))
	_boards.fake.names[FakeSteam.PERSONA_ID] = "Ashwick"
	_boards.fake.persona_state_change.emit(FakeSteam.PERSONA_ID, 1)
	_check(received == ["Ashwick"], "Delayed persona resolved asynchronously")
	_boards.read_board(Daily.today_utc(), true, func(board: Dictionary) -> void: captured.append(board))
	await _settle()
	_check(captured.size() == 2 and captured[1].get("rows", []).size() == 2, "Friends includes self")
	_check(_boards.fake.reads == [Vector3i(0, 0, 1), Vector3i(1, 10, 0), Vector3i(1, 10, 2)], "Exact Steam download scopes and ranges")
	print("READS: AroundUser 0–0 first, Global 1–10, Friends 1–10, asynchronous persona")

func _entry() -> Dictionary:
	return Store.load_data().get(Daily.ATTEMPTS_KEY, {}).get(Daily.today_utc(), {})

func _end_run(host: Node, outcome: String) -> void:
	host._run_state["mode"] = outcome
	host._run_state["run_stats"]["run_seconds"] = Fixtures.RUN_SECONDS
	host._process_terminal_wallet()

func _settle() -> void:
	for frame: int in range(SETTLE_FRAMES):
		await process_frame

func _check(ok: bool, message: String) -> void:
	_checks += 1
	if not ok: _failures.append(message)
