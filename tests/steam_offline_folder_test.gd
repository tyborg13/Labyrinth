extends "res://tests/main_menu_resume_test.gd"

const SteamScript = preload("res://scripts/steam_service.gd")
const Carry = preload("res://scripts/steam_offline_carry.gd")
const SteamSuite = preload("res://tests/suites/steam_service_suite.gd")
const Demo = preload("res://scripts/demo_build.gd")

const FIRST_STEAM_ID := 76561198027392000
const FULL_APP_NAME := "Escape the Umbra"
const DEMO_ENV := "LABYRINTH_DEMO"
const CUSTOM_USER_DIR := "application/config/use_custom_user_dir"
const USER_DIR_NAME := "application/config/custom_user_dir_name"
const PROFILE_RUNS := 12
const LONGER_HISTORY := 63
const PROFILE_REVISION := 7
const NEWER_REVISION := 8
const CARRIED_SEED := 8101
const OTHER_SEED := 8102
const READ_ONLY_DIRECTORY := 0x16D # Unix mode 0555.
const SESSION_STAT := "play_v1_sessions"
const INTERRUPTED_SUFFIX := Carry.ARCHIVE_SUFFIX + "20000101T000000"
const INTERRUPTED_STAGE := Carry.STAGING_PREFIX + "test-interrupted"
const SAVE_RENAME_COUNT := 10
const BLOCKED_RUN_CUT := 4
const OFFLINE_MASTER_VOLUME := 0.25
const RELEASE_OFFLINE_CALLS := [
	"steamInitEx", "loggedOn", "getSteamID", "getAppID", "getPersonaName",
	"requestCurrentStats", "run_callbacks",
]

class SteamStub extends SteamSuite.FakeSteam:
	var calls: Array[String]
	var writes: Array[String]
	var init_status: int = 0

	func steamInitEx() -> Dictionary:
		calls.append("steamInitEx")
		return {"status": init_status}

	func loggedOn() -> bool:
		calls.append("loggedOn")
		return super.loggedOn()

	func getSteamID() -> String:
		calls.append("getSteamID")
		return super.getSteamID()

	func getAppID() -> int:
		calls.append("getAppID")
		return super.getAppID()

	func getPersonaName() -> String:
		calls.append("getPersonaName")
		return super.getPersonaName()

	func run_callbacks() -> void:
		calls.append("run_callbacks")

	func requestCurrentStats() -> bool:
		calls.append("requestCurrentStats")
		return super.requestCurrentStats()

	func getStatInt(stat_name: String) -> int:
		calls.append("getStatInt")
		return super.getStatInt(stat_name)

	func setStatInt(stat_name: String, value: int) -> bool:
		calls.append("setStatInt")
		writes.append(stat_name)
		return super.setStatInt(stat_name, value)

	func storeStats() -> bool:
		calls.append("storeStats")
		return super.storeStats()

	func isSteamRunningOnSteamDeck() -> bool:
		calls.append("isSteamRunningOnSteamDeck")
		return false

class ServiceHost extends SteamScript:
	var stub: SteamStub

	func _initialize_steam() -> void:
		_steam = stub
		_complete_steam_initialization(stub.steamInitEx())

var _serial: int = 0

func _initialize() -> void:
	await process_frame
	var runner_namespace := ParallelRuntime.current_namespace()
	_assert(not runner_namespace.is_empty(), "The runner isolates all fixture folders")
	if runner_namespace.is_empty():
		quit(1)
		return
	var previous_demo: String = OS.get_environment(DEMO_ENV)
	var had_demo: bool = OS.has_environment(DEMO_ENV)
	OS.unset_environment(DEMO_ENV)
	_test_no_account(runner_namespace)
	ParallelRuntime._namespace = ""
	_test_offline_queue(false)
	_test_offline_queue(true)
	_test_empty_account()
	await _test_default_wins_and_continues()
	_test_profile_ranking()
	_test_copy_failure_and_retry()
	_test_interrupted_carry()
	_test_blocked_recovery()
	_test_failed_journal_publish()
	_test_settings_backup_only()
	_test_demo()
	ParallelRuntime._namespace = runner_namespace
	_use_default(runner_namespace)
	if had_demo: OS.set_environment(DEMO_ENV, previous_demo)
	else: OS.unset_environment(DEMO_ENV)
	AssetLoader._audio_cache.clear()
	for failure: String in _failures:
		push_error(failure)
	print("STEAM OFFLINE FOLDER TEST RESULT: %s (%d failures)" % ["PASS" if _failures.is_empty() else "FAIL", _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func _test_no_account(runner_namespace: String) -> void:
	var stub := _stub()
	var default_dir := _use_default(runner_namespace)
	var service := _launch(stub)
	_assert(ProjectSettings.globalize_path("user://") == default_dir and service.is_steam_active(), "The runner namespace takes precedence over active Steam")
	_stop(service)
	ParallelRuntime._namespace = ""
	stub.init_status = 1
	default_dir = _use_default(FULL_APP_NAME)
	service = _launch(stub)
	_assert(ProjectSettings.globalize_path("user://") == default_dir and not service.is_steam_active() and service._play == null, "Failed Steam initialization keeps the default directory")
	_stop(service)
	stub.init_status = 0
	stub.steam_id = "0"
	service = _launch(stub)
	_assert(ProjectSettings.globalize_path("user://") == default_dir and not service.is_steam_active(), "A zero Steam ID does not select an account")
	_stop(service)
	stub.free()
	ParallelRuntime._namespace = runner_namespace

func _test_offline_queue(reconnect_in_place: bool) -> void:
	var stub := _stub()
	stub.logged_on = false
	var default_dir := _use_default(FULL_APP_NAME)
	var service := _launch(stub)
	var account_dir := ProjectSettings.globalize_path("user://")
	_assert(account_dir.trim_suffix("/") == default_dir.path_join("steam").path_join(stub.steam_id), "Offline startup picks the real account directory")
	_assert(not service.is_steam_active(), "An offline account still fails the online Steam gate")
	var queue_file := ProjectSettings.globalize_path(service._stats_queue_path())
	var session_file := ProjectSettings.globalize_path(service._play_marker_path())
	service.record_play_signal("menu_loaded")
	service._process(0.0)
	service._flush_play_on_idle()
	_assert(stub.calls == RELEASE_OFFLINE_CALLS, "Offline Steam method calls match codex/release")
	_assert(_queued_delta(queue_file, SESSION_STAT) == 1 and FileAccess.file_exists(session_file), "The offline queue and session are durable in the account folder")
	_assert(not FileAccess.file_exists(default_dir.path_join(queue_file.get_file())) and not FileAccess.file_exists(default_dir.path_join(session_file.get_file())) and not FileAccess.file_exists(default_dir.path_join(Carry.MARKER)), "An ordinary offline launch writes no default-folder queue, session or carry marker")
	stub.logged_on = true
	if reconnect_in_place:
		service._refresh_user_info()
		service._refresh_user_info()
	else:
		_stop(service)
		_use_default(FULL_APP_NAME)
		service = _launch(stub)
	_assert(service.is_steam_active(), "The account comes online")
	_assert(stub.writes.count(SESSION_STAT) == 1 and stub.stats.get(SESSION_STAT) == 1, "The queued delta reaches Steam exactly once")
	_assert(service.store_pending_stats().get("reason") == "submitted", "The queued delta can be submitted")
	stub.user_stats_stored.emit(stub.app_id, 1)
	_assert(stub.store_calls == 1 and _queued_delta(queue_file, SESSION_STAT) == 0, "Store acknowledgement clears the queued delta")
	var acknowledged_writes: int = stub.writes.count(SESSION_STAT)
	_stop(service)
	if not reconnect_in_place:
		_use_default(FULL_APP_NAME)
		service = _launch(stub)
		_assert(stub.writes.count(SESSION_STAT) == acknowledged_writes and stub.stats.get(SESSION_STAT) == 1, "A later logged-on launch does not replay the acknowledged delta")
		_stop(service)
	stub.free()

func _test_empty_account() -> void:
	var stub := _stub()
	var name := "sto-01 empty account"
	var default_dir := _use_default(name)
	_fixture_profile(default_dir, PROFILE_RUNS, PROFILE_REVISION)
	# A backup-only profile still belongs to this account.
	_assert(DirAccess.rename_absolute(default_dir.path_join(Carry.PROFILE), default_dir.path_join(Carry.PROFILE + Carry.BACKUP)) == OK, "Backup-only profile fixture")
	for file: String in [Carry.RUN, Carry.RUN + Carry.BACKUP, Carry.PREFERENCES, Carry.PREFERENCES + Carry.BACKUP]:
		_write(default_dir.path_join(file), file)
	var originals := _snapshot(default_dir)
	var account_dir := _switch(stub)
	_assert(_snapshot(account_dir) == originals, "An empty account receives every available save and backup")
	_assert(_marker_matches(default_dir, stub.steam_id, "default", originals.keys()), "The carry marker records all copied files and the account ID")
	var after := _snapshot(default_dir)
	after.erase(Carry.MARKER)
	_assert(after == originals, "Only the marker changes in the default folder")
	_write(account_dir.path_join(Carry.PREFERENCES), "new account settings")
	var settled := _snapshot(account_dir)
	after = _snapshot(default_dir)
	_use_default(name)
	_switch(stub)
	_assert(_snapshot(account_dir) == settled and _snapshot(default_dir) == after, "A second launch leaves both folders alone")
	stub.free()

func _test_default_wins_and_continues() -> void:
	var stub := _stub()
	var default_dir := _use_default("sto-01 more offline descents")
	var account_dir := _account_dir(stub)
	var default_profile := _fixture_profile(default_dir, LONGER_HISTORY, PROFILE_REVISION)
	var account_profile := _fixture_profile(account_dir, PROFILE_RUNS, NEWER_REVISION)
	_fixture_checkpoint(default_dir, default_profile, CARRIED_SEED)
	_fixture_checkpoint(account_dir, account_profile, OTHER_SEED)
	_write(account_dir.path_join(Carry.RUN + Carry.BACKUP), "previous account run backup")
	_write(default_dir.path_join(Carry.PREFERENCES), "offline settings")
	_write(account_dir.path_join(Carry.PREFERENCES), JSON.stringify(Settings.default_settings()))
	var originals := _snapshot(account_dir)
	_switch(stub)
	_assert(_marker_matches(default_dir, stub.steam_id, "default", [Carry.PROFILE, Carry.RUN]), "A longer lifetime Chronicle wins over a higher revision without replacing account settings")
	var archives := _snapshot(account_dir)
	for file: String in [Carry.PROFILE, Carry.RUN, Carry.RUN + Carry.BACKUP]:
		_assert(_has_archive(archives, file, originals[file]), "The account original is archived with a UTC suffix: " + file)
	_assert(archives.get(Carry.PREFERENCES) == originals[Carry.PREFERENCES] and not archives.has(Carry.RUN + Carry.BACKUP), "Account settings stay and the losing checkpoint backup cannot be resumed")
	var scene := await _continue_through_cover()
	if scene != null:
		_assert(scene.get("_run_state").get("seed") == CARRIED_SEED, "Title Continue loads the carried checkpoint")
		await _free_continued_scene(scene)
	stub.free()

func _test_profile_ranking() -> void:
	_test_ranking_case(LONGER_HISTORY, PROFILE_REVISION, NEWER_REVISION, "account")
	_test_ranking_case(PROFILE_RUNS, PROFILE_REVISION, PROFILE_REVISION, "account")
	_test_ranking_case(PROFILE_RUNS, NEWER_REVISION, PROFILE_REVISION, "account")
	_test_ranking_case(PROFILE_RUNS, PROFILE_REVISION, NEWER_REVISION, "default")

func _test_ranking_case(account_runs: int, account_revision: int, default_revision: int, kept: String) -> void:
	var stub := _stub()
	var default_dir := _use_default("sto-01 ranking %s" % stub.steam_id)
	var account_dir := _account_dir(stub)
	_fixture_profile(default_dir, PROFILE_RUNS, default_revision)
	_fixture_profile(account_dir, account_runs, account_revision)
	_write(default_dir.path_join(Carry.PREFERENCES), "offline settings")
	_write(account_dir.path_join(Carry.RUN), "losing or winning account run")
	var originals := _snapshot(account_dir)
	_switch(stub)
	var copied := [Carry.PROFILE, Carry.PREFERENCES] if kept == "default" else []
	_assert(_marker_matches(default_dir, stub.steam_id, kept, copied), "The Chronicle and revision comparison records the expected winner")
	if kept == "account":
		_assert(_snapshot(account_dir) == originals, "An account win leaves every account file untouched")
	else:
		_assert(FileAccess.get_file_as_string(account_dir.path_join(Carry.PREFERENCES)) == "offline settings" and not FileAccess.file_exists(account_dir.path_join(Carry.RUN)), "A newer offline revision carries missing preferences and leaves no unrelated Continue")
	stub.free()

func _test_copy_failure_and_retry() -> void:
	var stub := _stub()
	var name := "sto-01 rollback"
	var default_dir := _use_default(name)
	var account_dir := _account_dir(stub)
	_fixture_profile(default_dir, LONGER_HISTORY, PROFILE_REVISION)
	_fixture_profile(account_dir, PROFILE_RUNS, NEWER_REVISION, Carry.PROFILE + Carry.BACKUP)
	_write(default_dir.path_join(Carry.RUN), "offline run")
	_write(account_dir.path_join(Carry.RUN), "existing account run")
	_write(default_dir.path_join(Carry.PREFERENCES), "offline settings")
	var blocked_file := account_dir.path_join(Carry.PROFILE)
	var originals := _snapshot(account_dir)
	if OS.get_name() in ["macOS", "Linux"]:
		var permissions := FileAccess.get_unix_permissions(account_dir)
		_assert(FileAccess.set_unix_permissions(account_dir, READ_ONLY_DIRECTORY) == OK, "The account folder can be made read-only")
		_switch(stub)
		_assert(not FileAccess.file_exists(default_dir.path_join(Carry.MARKER)) and _snapshot(account_dir) == originals, "A read-only account prevents copying and leaves both saves alone")
		_assert(FileAccess.set_unix_permissions(account_dir, permissions) == OK, "The account folder can be made writable again")
		_use_default(name)
	# A directory in just this destination slot denies installation on every
	# supported filesystem, after the preceding files have been replaced.
	_assert(DirAccess.make_dir_absolute(blocked_file) == OK, "One account file can be blocked")
	_switch(stub)
	_assert(not FileAccess.file_exists(default_dir.path_join(Carry.MARKER)) and _snapshot(account_dir) == originals and DirAccess.dir_exists_absolute(blocked_file), "A failed install restores renamed files and creates no marker")
	_assert(DirAccess.remove_absolute(blocked_file) == OK, "The write obstruction can be cleared")
	_use_default(name)
	_switch(stub)
	_assert(_marker_matches(default_dir, stub.steam_id, "default", [Carry.PROFILE, Carry.RUN, Carry.PREFERENCES]), "The next launch retries a failed carry")
	_assert(FileAccess.get_file_as_string(account_dir.path_join(Carry.RUN)) == "offline run", "The retry installs the previously blocked carry")
	stub.free()

func _test_interrupted_carry() -> void:
	var baseline_stub := _stub()
	var baseline_default := _use_default("sto-01 uninterrupted carry")
	var baseline_account := _account_dir(baseline_stub)
	var copied := _interrupted_fixture(baseline_default, baseline_account)
	_switch(baseline_stub)
	var expected := _normalized_archives(baseline_account)
	_assert(_marker_matches(baseline_default, baseline_stub.steam_id, "default", copied.keys()) and _carry_artifacts_absent(baseline_account), "The uninterrupted reference commits and cleans up")
	baseline_stub.free()

	# Zero is the cut immediately after publishing the journal. The last
	# cut is after the live profile install and before publishing the marker.
	for cut: int in range(SAVE_RENAME_COUNT + 1):
		var stub := _stub()
		var default_dir := _use_default("sto-01 interrupted after rename %d" % cut)
		var account_dir := _account_dir(stub)
		var originals := _interrupted_fixture(default_dir, account_dir)
		_cut_carry(default_dir, account_dir, cut)
		_switch(stub)
		_assert(_normalized_archives(account_dir) == expected and _snapshot(account_dir).size() == expected.size(), "Cut %d converges to the uninterrupted account bytes and archive set" % cut)
		_assert(_marker_matches(default_dir, stub.steam_id, "default", copied.keys()) and _carry_artifacts_absent(account_dir), "Cut %d commits the marker and removes recovery state" % cut)
		var default_after := _snapshot(default_dir)
		default_after.erase(Carry.MARKER)
		_assert(default_after == originals, "Cut %d leaves the default files intact" % cut)
		stub.free()
	print("STEAM OFFLINE CARRY CUT MATRIX: %d journal and save-rename boundaries" % (SAVE_RENAME_COUNT + 1))

func _test_blocked_recovery() -> void:
	var stub := _stub()
	var default_name := "sto-01 blocked carry recovery"
	var default_dir := _use_default(default_name)
	var account_dir := _account_dir(stub)
	var copied := _interrupted_fixture(default_dir, account_dir)
	var original_profile_digest := FileAccess.get_sha256(account_dir.path_join(Carry.PROFILE))
	_cut_carry(default_dir, account_dir, BLOCKED_RUN_CUT)
	_assert(FileAccess.file_exists(account_dir.path_join(Carry.RUN + INTERRUPTED_SUFFIX)), "The cut leaves a run archive to restore")
	var conflict := account_dir.path_join(Carry.RUN)
	_write(conflict, "account run changed independently after the cut")
	var conflict_digest := FileAccess.get_sha256(conflict)
	var journal_path := account_dir.path_join(Carry.JOURNAL)
	var journal_digest := FileAccess.get_sha256(journal_path)
	var extra_stage := account_dir.path_join(Carry.STAGING_PREFIX + "test-orphan")
	_assert(DirAccess.make_dir_absolute(extra_stage) == OK, "The interruption can leave an additional staging folder")
	_write(extra_stage.path_join(Carry.RUN), "unused staging copy")
	_switch(stub)
	_assert(not FileAccess.file_exists(default_dir.path_join(Carry.MARKER)) and FileAccess.get_sha256(journal_path) == journal_digest, "A non-matching file blocks rollback and retains the journal")
	_assert(FileAccess.get_sha256(conflict) == conflict_digest and FileAccess.get_sha256(account_dir.path_join(Carry.PROFILE)) == original_profile_digest, "Rollback preserves both the obstruction and the unmatched profile the cut never reached")
	_assert(DirAccess.remove_absolute(conflict) == OK, "The conflicting run can be removed from the fixture")
	_use_default(default_name)
	_switch(stub)
	_assert(_marker_matches(default_dir, stub.steam_id, "default", copied.keys()) and _carry_artifacts_absent(account_dir), "The launch after clearing the obstruction carries normally and clears all staging folders")
	_assert(_has_archive(_snapshot(account_dir), Carry.PROFILE, original_profile_digest), "The account profile survives into the final archive")
	stub.free()

func _test_failed_journal_publish() -> void:
	var stub := _stub()
	var default_dir := _use_default("sto-01 blocked carry journal")
	var account_dir := _account_dir(stub)
	_interrupted_fixture(default_dir, account_dir)
	var originals := _snapshot(account_dir)
	_assert(DirAccess.make_dir_absolute(account_dir.path_join(Carry.JOURNAL)) == OK, "The journal destination can be blocked")
	_switch(stub)
	_assert(_snapshot(account_dir) == originals and not FileAccess.file_exists(default_dir.path_join(Carry.MARKER)), "Failure to publish the journal precedes every save rename")
	stub.free()

func _test_settings_backup_only() -> void:
	var stub := _stub()
	var default_dir := _use_default("sto-01 settings backup only")
	var account_dir := _account_dir(stub)
	var copied := _interrupted_fixture(default_dir, account_dir)
	var backup_name := Carry.PREFERENCES + Carry.BACKUP
	var account_backup := account_dir.path_join(backup_name)
	_write(account_backup, JSON.stringify(Settings.default_settings()))
	var backup_digest := FileAccess.get_sha256(account_backup)
	_switch(stub)
	var files := _snapshot(account_dir)
	_assert(Settings.load_settings().get("master_volume") == OFFLINE_MASTER_VOLUME, "A settings backup alone does not prevent the carried live settings from loading")
	_assert(files.get(backup_name) == copied[backup_name] and _has_archive(files, backup_name, backup_digest), "The default settings backup installs and the account backup is archived")
	_assert(_marker_matches(default_dir, stub.steam_id, "default", copied.keys()), "The marker includes the live settings and their backup")
	stub.free()

func _interrupted_fixture(default_dir: String, account_dir: String) -> Dictionary:
	for file: String in [Carry.PROFILE, Carry.PROFILE + Carry.BACKUP]:
		_fixture_profile(default_dir, LONGER_HISTORY, PROFILE_REVISION, file)
		_fixture_profile(account_dir, PROFILE_RUNS, NEWER_REVISION, file)
	for file: String in [Carry.RUN, Carry.RUN + Carry.BACKUP]:
		_write(default_dir.path_join(file), "default checkpoint " + file)
		_write(account_dir.path_join(file), "account checkpoint " + file)
	_write(default_dir.path_join(Carry.PREFERENCES), JSON.stringify({"master_volume": OFFLINE_MASTER_VOLUME}))
	_write(default_dir.path_join(Carry.PREFERENCES + Carry.BACKUP), JSON.stringify({"reduced_motion": true}))
	return _snapshot(default_dir)

func _cut_carry(default_dir: String, account_dir: String, cut: int) -> void:
	var account := DirAccess.open(account_dir)
	var stage := account_dir.path_join(INTERRUPTED_STAGE)
	var candidates: Array[String]
	candidates.assign(Carry.INSTALL_ORDER)
	var journal := {"archive_suffix": INTERRUPTED_SUFFIX, "candidates": candidates, "digests": {}}
	var failure := Carry._prepare_install(default_dir, account, stage, {}, journal)
	_assert(failure.is_empty(), "The cut fixture publishes a real journal: " + failure)
	if not failure.is_empty(): return
	var moves: Array[PackedStringArray]
	for file: String in candidates:
		if account.file_exists(file):
			moves.append(PackedStringArray([file, file + INTERRUPTED_SUFFIX]))
		moves.append(PackedStringArray([stage.path_join(file), file]))
	_assert(moves.size() == SAVE_RENAME_COUNT, "The fixture has one cut for every save rename")
	for offset: int in cut:
		var move := moves[offset]
		_assert(account.rename(move[0], move[1]) == OK, "The interruption fixture reaches rename %d" % (offset + 1))

func _normalized_archives(path: String) -> Dictionary:
	var source := _snapshot(path)
	var files: Dictionary = {}
	var stamp := RegEx.create_from_string("[0-9]{8}T[0-9]{6}$")
	for name: String in source:
		var key := stamp.sub(name, "") if name.contains(Carry.ARCHIVE_SUFFIX) else name
		files[key] = source[name]
	return files

func _carry_artifacts_absent(path: String) -> bool:
	var account := DirAccess.open(path)
	account.include_hidden = true
	return not account.file_exists(Carry.JOURNAL) and not Array(account.get_directories()).any(
		func(folder: String) -> bool: return folder.begins_with(Carry.STAGING_PREFIX)
	)

func _test_demo() -> void:
	var stub := _stub()
	stub.logged_on = false
	var full_dir := _use_default(FULL_APP_NAME)
	_fixture_profile(full_dir, LONGER_HISTORY, NEWER_REVISION)
	var full_account := _account_dir(stub)
	_fixture_profile(full_account, LONGER_HISTORY, NEWER_REVISION)
	var full_before := _snapshot(full_dir)
	var full_account_before := _snapshot(full_account)
	OS.set_environment(DEMO_ENV, "1")
	var demo_dir := _use_default(Demo.DEMO_APP_NAME)
	_fixture_profile(demo_dir, PROFILE_RUNS, PROFILE_REVISION)
	var demo_before := _snapshot(demo_dir)
	var service := _launch(stub)
	var demo_account := ProjectSettings.globalize_path("user://")
	_assert(demo_account.trim_suffix("/") == demo_dir.path_join("steam").path_join(stub.steam_id), "The offline demo uses its own Steam account path")
	_assert(FileAccess.get_sha256(demo_account.path_join(Carry.PROFILE)) == demo_before[Carry.PROFILE] and _marker_matches(demo_dir, stub.steam_id, "default", [Carry.PROFILE]), "The demo carries only its own profile")
	_assert(_snapshot(full_dir) == full_before and _snapshot(full_account) == full_account_before, "The demo leaves both full-game folders untouched")
	_stop(service)
	stub.free()
	OS.unset_environment(DEMO_ENV)

func _stub() -> SteamStub:
	var stub := SteamStub.new()
	stub.steam_id = str(FIRST_STEAM_ID + _serial)
	_serial += 1
	return stub

func _launch(stub: SteamStub) -> ServiceHost:
	var service := ServiceHost.new()
	service.stub = stub
	root.add_child(service)
	service.set_process(false)
	return service

func _stop(service: ServiceHost) -> void:
	root.remove_child(service)
	service.free()

func _switch(stub: SteamStub) -> String:
	var service := ServiceHost.new()
	service.stub = stub
	service._initialize_steam()
	service._apply_steam_user_directory()
	service.free()
	return ProjectSettings.globalize_path("user://")

func _use_default(name: String) -> String:
	ProjectSettings.set_setting(CUSTOM_USER_DIR, true)
	ProjectSettings.set_setting(USER_DIR_NAME, name)
	var path := ProjectSettings.globalize_path("user://")
	DirAccess.make_dir_recursive_absolute(path)
	return path

func _account_dir(stub: SteamStub) -> String:
	var previous: String = ProjectSettings.get_setting(USER_DIR_NAME)
	var path := _use_default(SteamScript.steam_user_dir_prefix().path_join(stub.steam_id))
	_use_default(previous)
	return path

func _fixture_profile(path: String, runs: int, revision: int, file: String = Carry.PROFILE) -> Dictionary:
	var profile := ProgressionStore.default_data()
	profile[ProgressionStore.CHRONICLE_TOTALS_KEY] = {"runs": runs}
	profile["progression_revision"] = revision
	_write(path.path_join(file), JSON.stringify(profile))
	return profile

func _fixture_checkpoint(path: String, profile: Dictionary, seed: int) -> void:
	var checkpoint := _valid_combat_run(profile)
	checkpoint["seed"] = seed
	var file := FileAccess.open(path.path_join(Carry.RUN), FileAccess.WRITE)
	_assert(file != null, "The checkpoint fixture can be written")
	if file != null:
		file.store_var(checkpoint)
		file.close()

func _write(path: String, body: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_assert(file != null, "The fixture can be written: " + path)
	if file != null:
		file.store_string(body)
		file.close()

func _snapshot(path: String) -> Dictionary:
	var files: Dictionary = {}
	for name: String in DirAccess.get_files_at(path):
		files[name] = FileAccess.get_sha256(path.path_join(name))
	return files

func _queued_delta(path: String, stat: String) -> int:
	var queue: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not queue is Dictionary: return 0
	var total: int = queue.get("deltas", {}).get(stat, 0)
	for batch: Dictionary in queue.get("play_batches", []):
		total += int(batch.get("deltas", {}).get(stat, 0))
	return total

func _marker_matches(path: String, steam_id: String, kept: String, copied: Array) -> bool:
	var marker_path := path.path_join(Carry.MARKER)
	if not FileAccess.file_exists(marker_path): return false
	var marker: Variant = JSON.parse_string(FileAccess.get_file_as_string(marker_path))
	if not marker is Dictionary or marker.get("steam_id") != steam_id or marker.get("kept") != kept: return false
	var names: Array = marker.get("files", [])
	var utc := RegEx.create_from_string("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}Z$")
	return names.size() == copied.size() and names.all(func(name: String) -> bool: return name in copied) and utc.search(marker.get("carried_at_utc", "")) != null

func _has_archive(files: Dictionary, name: String, digest: String) -> bool:
	var stamp := RegEx.create_from_string("^\\d{8}T\\d{6}$")
	var prefix := name + Carry.ARCHIVE_SUFFIX
	for file: String in files:
		if file.begins_with(prefix) and stamp.search(file.trim_prefix(prefix)) != null and files[file] == digest:
			return true
	return false
