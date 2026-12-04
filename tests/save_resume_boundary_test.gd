extends SceneTree

# Checkpoints use the live engine, including its additive presentation state.
const HeirloomFixture = preload("res://tests/helpers/heirloom_fixture.gd")
const OpeningBoonFixture = preload("res://tests/helpers/opening_boon_fixture.gd")
const Persistence = preload("res://scripts/run_persistence.gd")
const TerminalCrash = preload("res://tests/helpers/terminal_crash_fixture.gd")
const CombatEngine = preload("res://scripts/hero_facing_combat.gd")
const GameData = preload("res://scripts/game_data.gd")
const ParallelRuntime = preload("res://scripts/parallel_runtime.gd")
const PathUtils = preload("res://scripts/path_utils.gd")
const Daily = preload("res://scripts/daily_descent.gd")
const ProgressionStore = preload("res://scripts/progression_store.gd")
const RunEngine = preload("res://scripts/run_engine.gd")
const RunScene = preload("res://scripts/run_scene.gd")
const SectionMapGraph = preload("res://scripts/section_map_graph.gd")

const PROGRESSION_PATH: String = "user://save_resume_boundary_progression.json"
const UNWRITABLE_PROGRESSION_PATH: String = "user://save_resume_boundary_missing/progression.json"
const COMBAT_CONTINUATION_KEY: String = "pending_combat_checkpoints"

# Exercise the real travel/finish/load continuations without building the HUD.
# Seed values are the director's cancellation repro; only waits are controlled.
const TRAVEL_SOURCE_SEED: int = 1234
const TRAVEL_REPLACEMENT_SEED: int = 9999
const TRAVEL_WAIT_FRAMES: int = 360
const UPDATED_BANK: int = 19
const ABANDON_RUN_ID: String = "run_fixture_abandoned"
const EARLIER_RUN_ID: String = "run_fixture_earlier"
const DISK_RUN_ID: String = "run_fixture_disk"
const VICTORY_RUN_ID: String = "run_fixture_victory"
const DRAGON_RETRY_RUN_ID: String = "run_fixture_dragon_retry"
const REWARD_VIEWPORT := Vector2i(1920, 1080)
const REWARD_REFERENCE_FIT := Vector2(1920.0, 738.0)
const REWARD_LAYOUT_FRAMES: int = 4
const MAP_INTRO_SAVE_SEED: int = 81

class DepartureHost extends TerminalCrash.Host:
	func _ready() -> void: pass

class SnapshotDispatchHost extends "res://scripts/run_scene.gd":
	var observed_boundary: String = ""
	func _persist_run_state_snapshot(state: Dictionary, _hold: bool, boundary: String) -> Dictionary:
		observed_boundary = boundary
		return {"state": state, "saved": false}

class CancelledTravelHost extends "res://scripts/run_scene.gd":
	class SilentSfx extends RefCounted:
		func map_select() -> void: pass
		func baseline(_state: Dictionary) -> void: pass
	class SilentObjectiveHud extends PanelContainer:
		func opening_glyph_preparation_jobs(_state: Dictionary) -> Array[Dictionary]:
			var jobs: Array[Dictionary]
			return jobs
	var wait_at: String = "preparation"
	var persisted_boundaries: Array[String]
	var analytics_reasons: Array[String]
	var bootstrap_started: bool = false
	func _initial_ui_jobs() -> Array[Callable]:
		var jobs: Array[Callable]
		jobs.append(func() -> void: bootstrap_started = true)
		return jobs
	func _ready() -> void:
		set_process(false)
		board_view.hide()
		_combat_objective_hud = SilentObjectiveHud.new()
		add_child(_combat_objective_hud)
	func _exit_tree() -> void: pass
	func _treasure_presentation_busy() -> bool: return false
	func _guided_tutorial_hard_gate_active() -> bool: return false
	func _ensure_sfx_bank() -> void: _sfx_router = SilentSfx.new()
	func _hold_committed_run_state(state: Dictionary, _boundary: String = "") -> Dictionary: return state
	func _begin_map_travel_animation(_from: Vector2i, _to: Vector2i) -> bool: return wait_at == "map"
	func _map_travel_animation_seconds() -> float: return 0.0
	func _door_tile_for_destination(_coord: Vector2i) -> Vector2i:
		return Vector2i.ZERO if wait_at == "door" else Vector2i(-1, -1)
	func _play_door_opening_animation(_tile: Vector2i) -> void: await get_tree().process_frame
	func _reset_card_resolution() -> void: pass
	func _refresh_ui(_a: bool = false, _b: bool = false, _c: bool = false) -> void: pass
	func _sync_progression_from_run() -> void: pass
	func _sync_combat_state_from_run() -> void: pass
	func _release_committed_run_state() -> void: pass
	func _schedule_opening_hand_pool_preparation(_state: Dictionary) -> void: pass
	func _analytics_log_combat_transition(_previous: Dictionary, reason: String, _combat: Dictionary = {}) -> void:
		analytics_reasons.append(reason)
	func _persist_committed_boundary(boundary: String = "") -> bool:
		persisted_boundaries.append(boundary)
		return true

var _failures: Array[String] = []
var _combat_engine: CombatEngine = CombatEngine.new()
var _run_engine: RunEngine = RunEngine.new()
var _run_scene: Node
var _matrix_rows: Array[String] = []

func _initialize() -> void:
	var user_namespace: String = ParallelRuntime.apply_from_environment()
	ProgressionStore.set_storage_path(PROGRESSION_PATH)
	ProgressionStore.set_run_storage_path(ProgressionStore.DEFAULT_RUN_STORAGE_PATH)
	ProgressionStore.clear_saved_run()
	ProgressionStore.save_data(ProgressionStore.default_data())
	if OS.get_cmdline_user_args().has("--map-intro-only"):
		await _test_map_intro_save()
		_finish(user_namespace)
		return
	_run_scene = RunScene.new()
	_run_scene.set("_progression", ProgressionStore.default_data())
	_test_transactional_corrupt_recovery()
	_test_transactional_replacement_failure_recovery()
	_test_profile_transactional_recovery()
	_test_daily_upload_receipt_round_trip()
	_test_legacy_save_repair()
	_test_legacy_skill_equipment_and_boards()
	await _test_map_intro_save()
	var base_run: Dictionary = _normal_combat_run()
	if base_run.is_empty():
		_failures.append("Could not build deterministic normal combat run")
	else:
		_test_checkpoint_snapshot_ownership(base_run)
		_test_checkpoint_journal_ownership(base_run)
		_test_player_boundaries(base_run)
		_test_enemy_and_turn_boundaries(base_run)
		_test_room_and_reward_boundaries(base_run)
		_test_terminal_boundaries(base_run)
		_test_terminal_failure_recovery(base_run)
		_test_campfire_failure_preserves_run(base_run)
		_test_abandon_failure_preserves_settlement(base_run)
		_test_abandon_profile_failure(base_run)
		_test_live_defeat_with_blocked_checkpoint(base_run)
		_test_completion_ids_survive_revision_reconciliation(base_run)
	await _test_failed_terminal_profile_then_departure()
	await _test_confirmed_heirloom_departure(base_run)
	if not base_run.is_empty(): await _test_interrupted_win_receipts(base_run)
	await _test_cancelled_room_travel()
	await _test_cancelled_loading_preparation()
	if not base_run.is_empty(): await _test_reward_continue_board_fit(base_run)
	_run_scene.free()
	ProgressionStore.clear_saved_run()
	_finish(user_namespace)

func _test_daily_upload_receipt_round_trip() -> void:
	const PATH := "user://save_resume_daily_upload_receipt.json"
	const LEGACY_DATE := "2026-12-02"
	const UPLOADED_DATE := "2026-12-03"
	ProgressionStore.set_storage_path(PATH)
	var profile: Dictionary = ProgressionStore.default_data()
	profile[Daily.ATTEMPTS_KEY] = {
		LEGACY_DATE: {"status": "ended", "score": 0, "run_seconds": 30, "outcome": "defeat"},
		UPLOADED_DATE: {"status": "ended", "score": 310, "run_seconds": 2160, "outcome": "victory", "uploaded": true},
	}
	var legacy := FileAccess.open(PATH, FileAccess.WRITE)
	if legacy == null:
		_assert(false, "Could not write day-01a profile fixture")
	else:
		legacy.store_string(JSON.stringify(profile))
		legacy.close()
		var loaded := ProgressionStore.load_data()
		_assert(loaded[Daily.ATTEMPTS_KEY][LEGACY_DATE].get("uploaded") == false, "A day-01a attempt defaults to not uploaded")
		_assert(ProgressionStore.save_data(loaded), "Could not save daily upload receipts")
		var round_trip: Dictionary = ProgressionStore.load_data()[Daily.ATTEMPTS_KEY]
		_assert(round_trip == loaded[Daily.ATTEMPTS_KEY] and round_trip[UPLOADED_DATE]["uploaded"], "Daily attempts and the upload acknowledgment round-trip")
		ProgressionStore.save_data(profile)
		_assert(ProgressionStore.load_data()[Daily.ATTEMPTS_KEY][UPLOADED_DATE]["uploaded"], "A stale profile write preserves the upload acknowledgment")
	ProgressionStore.set_storage_path(PROGRESSION_PATH)

func _finish(user_namespace: String) -> void:
	print("SAVE NAMESPACE: %s" % user_namespace)
	print("SAVE PATH: %s" % ProjectSettings.globalize_path(ProgressionStore.DEFAULT_RUN_STORAGE_PATH))
	print("DEEP-COMPARE MATRIX: %s" % ", ".join(_matrix_rows))
	if _failures.is_empty():
		print("TEST RESULT: PASS — committed save/resume boundary matrix")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("TEST RESULT: FAIL — %d committed save/resume failure(s)" % _failures.size())
	quit(1)

func _test_map_intro_save() -> void:
	var failures_before: int = _failures.size()
	var profile: Dictionary = ProgressionStore.default_data()
	var state: Dictionary = _run_engine.create_new_run(MAP_INTRO_SAVE_SEED, profile)
	var key: String = RunEngine.MAP_INTRO_SECTIONS_KEY
	_assert(state.has(key) and state[key].get_typed_builtin() == TYPE_INT and state[key].is_empty(), "Fresh run has a typed, empty map intro history")
	state[key].append(0)
	var host: Control = load("res://scenes/run_scene.tscn").instantiate()
	host.request_staged_initial_ui()
	host.set("_run_state", state)
	host.set("_progression", profile)
	root.add_child(host)
	await process_frame
	_assert(await host._save_for_quit(), "Save & Quit persists the introduced section")
	host.free()
	var resumed: Dictionary = _run_engine.repair_loaded_run_state(ProgressionStore.load_saved_run())
	_assert(resumed[key] == [0] and resumed[key].get_typed_builtin() == TYPE_INT, "Continue retains the typed intro history")
	ProgressionStore.clear_saved_run()
	var legacy: Dictionary = _run_engine.create_new_run(MAP_INTRO_SAVE_SEED, profile)
	legacy.erase(key)
	_assert(ProgressionStore.save_run_state(legacy), "An old run without the intro field can be saved")
	var raw_save: Dictionary = ProgressionStore.load_saved_run()
	_assert(not raw_save.is_empty() and not raw_save.has(key), "The old save fixture is loaded directly from disk without the intro key")
	var old_save: Dictionary = _run_engine.repair_loaded_run_state(raw_save)
	var history: Array = old_save.get(key, [])
	_assert(history == [0] and history.get_typed_builtin() == TYPE_INT, "Continue treats the old save's active section as introduced. Got %s, typed builtin %d." % [str(history), history.get_typed_builtin()])
	if _failures.size() == failures_before: _matrix_rows.append("map_intro/fresh_save_quit_resume_legacy")
	ProgressionStore.clear_saved_run()

func _test_checkpoint_snapshot_ownership(base_run: Dictionary) -> void:
	var source: Dictionary = base_run.duplicate(true)
	var combat: Dictionary = (source["combat_state"] as Dictionary).duplicate(true)
	_run_scene.set("_run_state", source)
	_run_scene.set("_combat_state", combat)
	var source_bytes: PackedByteArray = var_to_bytes(source)
	var combat_bytes: PackedByteArray = var_to_bytes(combat)
	var committed: Dictionary = _run_scene.call("_committed_run_state")
	var expected: Dictionary = _run_engine.set_combat_state(source.duplicate(true), combat)
	_assert(var_to_bytes(committed) == var_to_bytes(expected), "Committed snapshot must retain binary field order and contents")
	(committed["combat_state"] as Dictionary)["ownership_fixture"] = {"items": [1]}
	(committed["progression"] as Dictionary)["ownership_fixture"] = {"items": [2]}
	_assert(var_to_bytes(source) == source_bytes and var_to_bytes(combat) == combat_bytes, "Mutating a committed snapshot must not mutate either live input")
	var checkpoint: Dictionary = _run_scene.call("_run_state_for_combat_checkpoint", source, combat)
	_assert(var_to_bytes(source) == source_bytes and var_to_bytes(combat) == combat_bytes, "Checkpoint analytics staging must not mutate either input")
	(checkpoint["combat_state"] as Dictionary)["ownership_fixture"] = {"items": [3]}
	(checkpoint["progression"] as Dictionary)["ownership_fixture"] = {"items": [4]}
	_assert(var_to_bytes(source) == source_bytes and var_to_bytes(combat) == combat_bytes, "Prepared checkpoint must detach retained and replacement fields")
	var continuations: Array = [{"boundary": "ownership_fixture", "state": combat}]
	source[COMBAT_CONTINUATION_KEY] = [{"state": {"discarded": [1, 2]}}]
	source_bytes = var_to_bytes(source)
	var queued: Dictionary = _run_scene.call("_run_state_with_combat_checkpoints", source, continuations)
	var expected_queued: Dictionary = source.duplicate(true)
	expected_queued.erase(COMBAT_CONTINUATION_KEY)
	expected_queued[COMBAT_CONTINUATION_KEY] = continuations.duplicate(true)
	_assert(var_to_bytes(queued) == var_to_bytes(expected_queued), "Replacing continuations must preserve exact binary field order")
	queued[COMBAT_CONTINUATION_KEY][0]["state"]["ownership_fixture"] = true
	(queued["progression"] as Dictionary)["ownership_fixture"] = true
	_assert(var_to_bytes(source) == source_bytes and var_to_bytes(combat) == combat_bytes, "Queued continuation and retained run fields must own nested data")
	source.erase(COMBAT_CONTINUATION_KEY)
	_assert(bool(_run_scene.call("_persist_committed_boundary", "snapshot_ownership")), "Owned committed snapshot must be accepted by the existing queue")
	_assert(ProgressionStore._run_writer.busy(), "Ownership fixture must exercise a pending snapshot before its write")
	var pending_expected: Dictionary = _run_scene.call("_committed_run_state")
	(source["progression"] as Dictionary)["ownership_fixture"] = {"items": [-1]}
	(combat["player"] as Dictionary)["hp"] = 1
	_assert(var_to_bytes(ProgressionStore.load_saved_run()) == var_to_bytes(pending_expected), "Live mutations after transfer must not change queued save bytes")
	var dispatch_host := SnapshotDispatchHost.new()
	dispatch_host.set("_run_state", base_run.duplicate(true))
	dispatch_host.set("_combat_state", (base_run["combat_state"] as Dictionary).duplicate(true))
	_assert(not bool(dispatch_host.call("_persist_committed_boundary", "snapshot_dispatch_failure")), "Snapshot dispatch overrides must retain failure injection")
	_assert(dispatch_host.observed_boundary == "snapshot_dispatch_failure", "Committed boundaries must still dispatch through the snapshot helper")
	_assert((dispatch_host.get("_owned_boundary_snapshot") as Dictionary).is_empty(), "Failed dispatch must release the invocation-owned snapshot scope")
	dispatch_host.free()
	_run_scene.set("_run_state", {})
	_run_scene.set("_combat_state", {})
	_matrix_rows.append("snapshot/ownership_and_bytes")

func _test_checkpoint_journal_ownership(base_run: Dictionary) -> void:
	var source: Dictionary = base_run.duplicate(true)
	var payload: Dictionary = {"known": [{"room": Vector2i(1, 2), "tags": ["start"]}]}
	SectionMapGraph.record_event(source, "journal_ownership", payload)
	var before: PackedByteArray = var_to_bytes(source)
	var first: Dictionary = SectionMapGraph.checkpoint_copy(source)
	var second: Dictionary = SectionMapGraph.checkpoint_copy(first)
	_assert(var_to_bytes(first) == before and var_to_bytes(second) == before, "Journal sharing must preserve exact serialized bytes and key order")
	_assert(is_same(first["map_events"], second["map_events"]), "Successive checkpoints must share the committed journal")
	_assert(_journal_is_read_only(first["map_events"]), "Every shared journal container must reject mutation, including nested payload arrays")
	payload["known"][0]["tags"].append("changed")
	_assert(var_to_bytes(first) == before, "Mutable source payload aliases must not change a committed journal")
	var prefix: Array = first["map_events"]
	var prefix_bytes: PackedByteArray = var_to_bytes(prefix)
	var staged_payload: Dictionary = {"entry": "staged", "nested": [{"value": 1}]}
	SectionMapGraph.record_event(first, "section_entered", staged_payload)
	first["map_events"].back()["payload"]["entry"] = "annotated"
	_assert(var_to_bytes(prefix) == prefix_bytes, "Appending and annotating a staged tail must preserve every prior checkpoint")
	_assert(is_same(prefix[0], first["map_events"][0]), "Appending must retain the immutable prefix records")
	var committed: Dictionary = SectionMapGraph.checkpoint_copy(first)
	var committed_bytes: PackedByteArray = var_to_bytes(committed)
	staged_payload["nested"][0]["value"] = 2
	_assert(var_to_bytes(committed) == committed_bytes and committed["map_events"].back()["payload"]["entry"] == "annotated", "Commit must detach the staged annotated tail")
	_assert(_journal_is_read_only(committed["map_events"]), "Newly committed tail must be recursively guarded")
	_run_scene.set("_run_state", committed)
	_run_scene.set("_combat_state", committed["combat_state"])
	var combat_checkpoint: Dictionary = _run_scene.call("_run_state_for_combat_checkpoint", committed, committed["combat_state"])
	_assert(is_same(combat_checkpoint["map_events"], committed["map_events"]), "Combat preparation and analytics staging must retain the guarded journal")
	var expected: Dictionary = _run_engine.set_combat_state(committed.duplicate(true), committed["combat_state"])
	_assert(var_to_bytes(_run_scene.call("_committed_run_state")) == var_to_bytes(expected), "Combat checkpoint journal restoration must retain binary field order")
	var finish_source: Dictionary = SectionMapGraph.checkpoint_copy(committed)
	finish_source["omens"] = [{"id": "hunted", "fights_left": 1}]
	var finished_combat: Dictionary = (committed["combat_state"] as Dictionary).duplicate(true)
	for enemy: Dictionary in finished_combat.get("enemies", []):
		enemy["hp"] = 0
	var finish_expected: Dictionary = _run_engine.finish_combat(finish_source.duplicate(true), finished_combat)
	var finish_actual: Dictionary = _run_scene.call("_combat_checkpoint_with_shared_map_events", finish_source, finished_combat, true)
	_assert(var_to_bytes(finish_actual) == var_to_bytes(finish_expected), "Combat completion must preserve exact bytes, including newly appended omen events")
	_assert(is_same(finish_actual["map_events"][0], committed["map_events"][0]), "Combat completion must share the committed prefix")
	_assert(finish_actual["map_events"].back()["type"] == "omen_expired" and int(finish_actual["map_event_revision"]) == int(finish_source["map_event_revision"]) + 1, "Combat completion must retain the staged tail and its next revision")
	var persisted: Dictionary = _run_scene.call("_persist_run_state_snapshot", committed, true, "journal_ownership")
	var returned: Dictionary = persisted["state"]
	var saved_bytes: PackedByteArray = var_to_bytes(returned)
	SectionMapGraph.record_event(returned, "after_queue", {"new": true})
	(returned["progression"] as Dictionary)["journal_ownership"] = true
	_assert(var_to_bytes(ProgressionStore.load_saved_run()) == saved_bytes, "Public persistence return mutations must not alter queued journal or mutable fields")
	var held: Dictionary = _run_scene.get("_committed_run_state_override")
	_assert(var_to_bytes(held) == saved_bytes, "Held checkpoint must remain independent of public return mutations")
	_assert(_journal_is_read_only(held["map_events"]), "Held checkpoint must retain the immutable journal guard")
	_run_scene.call("_release_committed_run_state")
	_run_scene.set("_run_state", {})
	_run_scene.set("_combat_state", {})
	_matrix_rows.append("journal/immutable_prefix_staged_tail_and_queue_bytes")

func _journal_is_read_only(value: Variant) -> bool:
	if value is Dictionary:
		if not value.is_read_only(): return false
		for child: Variant in value.values():
			if not _journal_is_read_only(child): return false
	elif value is Array:
		if not value.is_read_only(): return false
		for child: Variant in value:
			if not _journal_is_read_only(child): return false
	return true

func _test_transactional_corrupt_recovery() -> void:
	var valid: Dictionary = _run_engine.create_new_run(88001, ProgressionStore.default_data())
	var backup_path: String = "%s.backup" % ProgressionStore.DEFAULT_RUN_STORAGE_PATH
	var backup: FileAccess = FileAccess.open(backup_path, FileAccess.WRITE)
	_assert(backup != null, "Corrupt recovery should create a backup fixture")
	if backup == null:
		return
	backup.store_var(valid, false)
	backup.close()
	var current: FileAccess = FileAccess.open(ProgressionStore.DEFAULT_RUN_STORAGE_PATH, FileAccess.WRITE)
	_assert(current != null, "Corrupt recovery should create a current fixture")
	if current == null:
		return
	current.store_var("not a run dictionary", false)
	current.close()
	_assert(ProgressionStore.load_saved_run() == valid, "Invalid current save should recover the last complete backup without rollback past it")
	ProgressionStore.clear_saved_run()
	_assert(not FileAccess.file_exists(backup_path), "Clearing a save should remove transactional backup artifacts")
	_matrix_rows.append("corrupt/current→backup")

func _test_transactional_replacement_failure_recovery() -> void:
	var blocked_run_path: String = "user://save_resume_blocked_live"
	var blocked_live_path: String = ProjectSettings.globalize_path(blocked_run_path)
	var blocked_backup_path: String = "%s.backup" % blocked_run_path
	ProgressionStore.set_run_storage_path(blocked_run_path)
	DirAccess.remove_absolute(blocked_live_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(blocked_backup_path))
	DirAccess.make_dir_recursive_absolute(blocked_live_path)
	var valid_backup: Dictionary = _run_engine.create_new_run(88009, ProgressionStore.default_data())
	var backup: FileAccess = FileAccess.open(blocked_backup_path, FileAccess.WRITE)
	_assert(backup != null, "Replacement failure should create a valid recovery backup")
	if backup != null:
		backup.store_var(valid_backup, false)
		backup.close()
	var replacement: Dictionary = _run_engine.create_new_run(88010, ProgressionStore.default_data())
	_assert(not ProgressionStore.save_run_state(replacement), "A directory occupying the live path should force replacement failure")
	_assert(ProgressionStore.load_saved_run() == valid_backup, "Failed replacement must keep the only valid backup loadable")
	DirAccess.remove_absolute(blocked_live_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(blocked_backup_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("%s.tmp" % blocked_run_path))
	ProgressionStore.set_run_storage_path(ProgressionStore.DEFAULT_RUN_STORAGE_PATH)
	ProgressionStore.clear_saved_run()
	_matrix_rows.append("transaction/replacement_failure_backup")

func _test_profile_transactional_recovery() -> void:
	var profile_backup_path: String = "%s.backup" % PROGRESSION_PATH
	var expected: Dictionary = ProgressionStore.default_data()
	expected["embers"] = 37
	var backup: FileAccess = FileAccess.open(profile_backup_path, FileAccess.WRITE)
	_assert(backup != null, "Profile recovery should create a valid backup fixture")
	if backup == null:
		return
	backup.store_string(JSON.stringify(expected))
	backup.close()
	var current: FileAccess = FileAccess.open(PROGRESSION_PATH, FileAccess.WRITE)
	_assert(current != null, "Profile recovery should create a corrupt current fixture")
	if current == null:
		return
	current.store_string("not valid profile json")
	current.close()
	_assert(int(ProgressionStore.load_data().get("embers", -1)) == 37, "Invalid current progression should recover the last complete profile backup")

	var blocked_profile_path: String = "user://save_resume_blocked_profile"
	var blocked_live_path: String = ProjectSettings.globalize_path(blocked_profile_path)
	var blocked_backup_path: String = "%s.backup" % blocked_profile_path
	ProgressionStore.set_storage_path(blocked_profile_path)
	DirAccess.remove_absolute(blocked_live_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(blocked_backup_path))
	DirAccess.make_dir_recursive_absolute(blocked_live_path)
	var valid_backup: Dictionary = ProgressionStore.default_data()
	valid_backup["embers"] = 91
	backup = FileAccess.open(blocked_backup_path, FileAccess.WRITE)
	_assert(backup != null, "Profile replacement failure should create a valid recovery backup")
	if backup != null:
		backup.store_string(JSON.stringify(valid_backup))
		backup.close()
	var replacement: Dictionary = ProgressionStore.default_data()
	replacement["embers"] = 12
	_assert(not ProgressionStore.save_data(replacement), "A directory occupying the live profile path should force replacement failure")
	_assert(int(ProgressionStore.load_data().get("embers", -1)) == 91, "Failed profile replacement must keep the only valid backup loadable")
	DirAccess.remove_absolute(blocked_live_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(blocked_backup_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("%s.tmp" % blocked_profile_path))
	ProgressionStore.set_storage_path(PROGRESSION_PATH)
	_assert(ProgressionStore.save_data(expected), "Profile recovery fixture should restore the normal transactional path")
	_assert(not FileAccess.file_exists(profile_backup_path) and not FileAccess.file_exists("%s.tmp" % PROGRESSION_PATH), "Successful profile saves should clean transactional artifacts")
	_matrix_rows.append("profile/corrupt_and_replacement_recovery")

func _test_legacy_save_repair() -> void:
	var legacy: Dictionary = _run_engine.create_new_run(88002, ProgressionStore.default_data())
	var legacy_reward_card: String = _encoded_legacy_id([97, 115, 104, 108, 105, 110, 101, 95, 116, 101, 109, 112, 111])
	var legacy_equipment_card: String = _encoded_legacy_id([97, 115, 104, 119, 101, 97, 118, 101, 95, 103, 117, 97, 114, 100])
	var legacy_equipment: String = _encoded_legacy_id([97, 115, 104, 119, 101, 97, 118, 101, 95, 109, 97, 105, 108])
	var legacy_relic: String = _encoded_legacy_id([97, 115, 104, 101, 110, 95, 98, 117, 99, 107, 108, 101, 114])
	var legacy_intent_a: String = _encoded_legacy_id([97, 115, 104, 95, 98, 111, 108, 116])
	var legacy_intent_b: String = _encoded_legacy_id([97, 115, 104, 102, 97, 108, 108])
	var legacy_floor: String = _encoded_legacy_id([97, 115, 104])
	legacy.erase(RunEngine.RUN_CONTENT_SCHEMA_KEY)
	legacy.erase("held_embers")
	legacy["unbanked_embers"] = 17
	legacy.erase("equipment_drop_misses")
	legacy["reward_cards"] = [legacy_reward_card]
	legacy["attuned_magic_cards"] = [legacy_reward_card]
	legacy["magic_inventory"] = []
	var equipped: Dictionary = (legacy.get("equipped_equipment", {}) as Dictionary).duplicate(true)
	equipped["armor"] = legacy_equipment
	legacy["equipped_equipment"] = equipped
	legacy["equipment_inventory"] = [legacy_equipment]
	legacy["collected_equipment"] = [legacy_equipment]
	legacy["unread_loadout_equipment"] = [legacy_equipment]
	legacy["new_loadout_equipment"] = [legacy_equipment]
	legacy["unread_loadout_magic"] = [legacy_reward_card]
	legacy["new_loadout_magic"] = [legacy_reward_card]
	legacy["relics"] = [legacy_relic]
	legacy["pending_reward"] = {"cards": [legacy_reward_card, legacy_equipment_card]}
	legacy["pending_relics"] = [legacy_relic]
	legacy["skill_state"] = {
		"pending_card": legacy_reward_card,
		"pending_relic": legacy_relic,
		"reserved_merchant": {"kind": "blacksmith", "item_id": legacy_equipment},
	}
	var embedded_progression: Dictionary = (legacy.get("progression", {}) as Dictionary).duplicate(true)
	embedded_progression["grimoire_unlocked"] = ["magick:%s" % legacy_reward_card, "equipment:%s" % legacy_equipment]
	embedded_progression["grimoire_unread"] = ["magick:%s" % legacy_reward_card]
	legacy["progression"] = embedded_progression
	var rooms: Dictionary = (legacy.get("rooms", {}) as Dictionary).duplicate(true)
	var merchant_room_key: Variant = rooms.keys()[0]
	var merchant_room: Dictionary = (rooms.get(merchant_room_key, {}) as Dictionary).duplicate(true)
	merchant_room["merchant_stock"] = [legacy_equipment, legacy_reward_card]
	merchant_room["merchant_sold_items"] = [legacy_equipment]
	merchant_room["merchant_purchased_items"] = [legacy_reward_card]
	rooms[merchant_room_key] = merchant_room
	legacy["rooms"] = rooms
	var layout: Dictionary = (legacy.get("current_room_layout", {}) as Dictionary).duplicate(true)
	var layout_grid: Array = (layout.get("grid", []) as Array).duplicate(true)
	var layout_row: Array = (layout_grid[1] as Array).duplicate()
	layout_row[1] = legacy_floor
	layout_grid[1] = layout_row
	layout["grid"] = layout_grid
	layout["theme"] = legacy_floor
	layout["loot"] = [{
		"id": "loot_equipment_%s_1_1" % legacy_equipment,
		"kind": "equipment",
		"equipment_id": legacy_equipment,
		"pos": Vector2i(1, 1),
	}]
	legacy["current_room_layout"] = layout
	var legacy_combat_state: Dictionary = {
		"grid": layout_grid.duplicate(true),
		"deck": {
			"hand": [legacy_equipment_card],
			"draw": [legacy_equipment_card],
			"discard": [legacy_equipment_card],
			"burned": [legacy_equipment_card],
			"consumed": [legacy_equipment_card],
		},
		"loot": layout.get("loot", []).duplicate(true),
		"collected_equipment": [legacy_equipment],
		"missed_equipment": [legacy_equipment],
		"relics": [legacy_relic],
		"skill_ids": [],
	}
	legacy["combat_state"] = legacy_combat_state
	# Pending combat continuations are only meaningful in combat. Keep the legacy
	# migration fixture internally consistent so repair preserves and migrates the
	# authored checkpoint instead of correctly discarding it as stale room data.
	legacy["mode"] = "combat"
	legacy["pending_combat_checkpoints"] = [{
		"state": {
			"grid": layout_grid.duplicate(true),
			"deck": {
				"hand": [legacy_reward_card, legacy_equipment_card],
				"draw": [legacy_equipment_card],
				"discard": [legacy_reward_card],
				"burned": [legacy_equipment_card],
				"consumed": [legacy_reward_card],
			},
			"loot": layout.get("loot", []).duplicate(true),
			"skill_flags": {"migration_probe_card_id": legacy_reward_card},
		}
	}]
	legacy["compatibility_probe"] = {
		legacy_reward_card: [legacy_intent_a, legacy_intent_b],
		"notice": "Recovered %s." % legacy_relic,
	}
	var file: FileAccess = FileAccess.open(ProgressionStore.DEFAULT_RUN_STORAGE_PATH, FileAccess.WRITE)
	_assert(file != null, "Legacy fixture should open the production-format save path")
	if file == null:
		return
	file.store_var(legacy, false)
	file.close()
	var loaded: Dictionary = ProgressionStore.load_saved_run()
	var repaired: Dictionary = _run_engine.repair_loaded_run_state(loaded)
	_assert(int(repaired.get(RunEngine.RUN_CONTENT_SCHEMA_KEY, 0)) == RunEngine.RUN_CONTENT_SCHEMA, "Legacy saves should be stamped with the current run-content schema")
	_assert(int(repaired.get("held_embers", -1)) == 17, "Legacy unbanked embers should migrate into held embers")
	_assert(repaired.has("equipment_drop_misses"), "Legacy saves should receive current equipment defaults")
	_assert((repaired.get("reward_cards", []) as Array).has("cinderline_tempo"), "Legacy reward cards should migrate to their current content id")
	_assert((repaired.get("deck_cards", []) as Array).has("cinderline_tempo") and (repaired.get("deck_cards", []) as Array).has("cinderweave_guard"), "Legacy loadouts should rebuild a valid current deck")
	_assert(str((repaired.get("equipped_equipment", {}) as Dictionary).get("armor", "")) == "cinderweave_mail", "Legacy equipped gear should migrate to its current content id")
	_assert((repaired.get("relics", []) as Array).has("iron_buckler"), "Legacy relics should migrate to their current content id")
	var repaired_skill_state: Dictionary = repaired.get("skill_state", {}) as Dictionary
	_assert(str(repaired_skill_state.get("pending_card", "")) == "cinderline_tempo" and str(repaired_skill_state.get("pending_relic", "")) == "iron_buckler", "Legacy deferred rewards should survive content-id migration")
	_assert(str((repaired_skill_state.get("reserved_merchant", {}) as Dictionary).get("item_id", "")) == "cinderweave_mail", "Legacy reserved merchant stock should survive content-id migration")
	var compatibility_probe: Dictionary = repaired.get("compatibility_probe", {}) as Dictionary
	_assert(compatibility_probe.has("cinderline_tempo") and compatibility_probe.get("cinderline_tempo", []) == ["dust_bolt", "cinderfall"], "Legacy ids should migrate recursively through dictionary keys and nested arrays")
	var repaired_layout: Dictionary = repaired.get("current_room_layout", {}) as Dictionary
	var repaired_layout_grid: Array = repaired_layout.get("grid", []) as Array
	_assert(str(repaired_layout.get("theme", "")) == "stone" and str((repaired_layout_grid[1] as Array)[1]) == "stone", "Legacy floor themes and grid cells should migrate to valid stone terrain")
	var repaired_combat: Dictionary = repaired.get("combat_state", {}) as Dictionary
	_assert(str((((repaired_combat.get("grid", []) as Array)[1] as Array)[1])) == "stone", "Legacy combat grids should migrate to valid stone terrain")
	var repaired_combat_deck: Dictionary = repaired_combat.get("deck", {}) as Dictionary
	_assert((repaired_combat_deck.get("hand", []) as Array).has("cinderweave_guard") and (repaired_combat_deck.get("draw", []) as Array).has("cinderweave_guard"), "Legacy combat hand and draw piles should migrate their card ids")
	var repaired_loot: Dictionary = ((repaired_layout.get("loot", []) as Array)[0] as Dictionary)
	_assert(str(repaired_loot.get("id", "")) == "loot_equipment_cinderweave_mail_1_1" and str(repaired_loot.get("equipment_id", "")) == "cinderweave_mail", "Composite equipment loot ids should preserve their canonical prefix and coordinates")
	var repaired_progression: Dictionary = repaired.get("progression", {}) as Dictionary
	_assert((repaired_progression.get("grimoire_unlocked", []) as Array).has("magick:cinderline_tempo") and (repaired_progression.get("grimoire_unlocked", []) as Array).has("equipment:cinderweave_mail"), "Prefixed discovery ids should migrate without losing their namespace")
	_assert((repaired_progression.get("grimoire_unread", []) as Array).has("magick:cinderline_tempo"), "Unread discovery ids should migrate without losing their namespace")
	var repaired_rooms: Dictionary = repaired.get("rooms", {}) as Dictionary
	var repaired_merchant_room: Dictionary = repaired_rooms.get(merchant_room_key, {}) as Dictionary
	_assert((repaired_merchant_room.get("merchant_stock", []) as Array).has("cinderweave_mail") and (repaired_merchant_room.get("merchant_stock", []) as Array).has("cinderline_tempo"), "Merchant stock should migrate every renamed content id")
	var repaired_checkpoint: Dictionary = (((repaired.get("pending_combat_checkpoints", []) as Array)[0] as Dictionary).get("state", {}) as Dictionary)
	_assert(not repaired_checkpoint.has("skill_flags"), "Pending combat checkpoints discard retired skill flags")
	var repaired_checkpoint_deck: Dictionary = repaired_checkpoint.get("deck", {}) as Dictionary
	_assert((repaired_checkpoint_deck.get("hand", []) as Array).has("cinderline_tempo") and (repaired_checkpoint_deck.get("hand", []) as Array).has("cinderweave_guard"), "Pending combat checkpoint hands should migrate every renamed card id")
	_assert(str((((repaired_checkpoint.get("grid", []) as Array)[1] as Array)[1])) == "stone", "Pending combat checkpoint grids should migrate to valid stone terrain")
	var repaired_checkpoint_loot: Dictionary = ((repaired_checkpoint.get("loot", []) as Array)[0] as Dictionary)
	_assert(str(repaired_checkpoint_loot.get("id", "")) == "loot_equipment_cinderweave_mail_1_1" and str(repaired_checkpoint_loot.get("equipment_id", "")) == "cinderweave_mail", "Pending combat checkpoint loot should migrate composite and direct equipment ids")
	var legacy_pattern := RegEx.new()
	var legacy_prefix: String = _encoded_legacy_id([97, 115, 104])
	_assert(legacy_pattern.compile("(?i)(?<![[:alnum:]])%s[[:alnum:]_-]*" % legacy_prefix) == OK, "Legacy vocabulary scan should compile")
	# Current catalogs deliberately include ash-named content (Tithe of Ash,
	# the Ashen Reaver and its relic). Exempt only exact serialized catalog
	# IDs, never legacy IDs or surrounding prose.
	var vocabulary_scan: String = var_to_str(repaired)
	for catalog_id: String in preload("res://scripts/renamed_content_vocabulary.gd").catalog_ids():
		for current_id: String in [catalog_id, "omen:" + catalog_id]:
			vocabulary_scan = vocabulary_scan.replace(var_to_str(current_id), "")
	_assert(legacy_pattern.search(vocabulary_scan) == null, "Repaired run state should contain no retired vocabulary tokens outside current catalog IDs")
	_matrix_rows.append("legacy/repair")

func _encoded_legacy_id(values: Array) -> String:
	var bytes := PackedByteArray()
	for value: Variant in values:
		bytes.append(int(value))
	return bytes.get_string_from_ascii()

func _test_legacy_skill_equipment_and_boards() -> void:
	var legacy: Dictionary = _run_engine.create_new_run(MAP_INTRO_SAVE_SEED, ProgressionStore.default_data())
	legacy["progression"].erase("skill_ranks")
	legacy["progression"]["progression_schema"] = 7
	legacy["progression"]["skill_ids"] = ["open_arsenal"]
	legacy["equipped_equipment"]["trinket"] = "stitcher_apron"
	legacy["equipment_inventory"] = []
	legacy["collected_equipment"] = ["stitcher_apron"]
	var board: Dictionary = {"skill_ids": ["measured_breath"], "skill_flags": {"used:quick_wits": true}, "banked_plays": 1, "banked_play_active": 1, "banked_play_spent_this_activation": 1, "last_card_used_banked_play": true, "turn_flags": {"skill_turn:old": true, "cards_finished": 1}}
	var target := Vector2i(4, 1)
	board["objective"] = {"type": "reach_exit", "exits": [{"target_tile": target, "door_tile": Vector2i(4, 0), "direction": Vector2i.UP, "coord": Vector2i(0, -1)}]}
	legacy["mode"] = "reward"
	for key: String in ["guardian_reward", "pending_reward", "pending_escape"]:
		legacy[key] = {"board_state": board.duplicate(true)}
	legacy["pending_reward"]["cards"] = ["rime_shard"]
	legacy["pending_escape"]["target_tile"] = target
	_assert(ProgressionStore.save_run_state(legacy), "Legacy Open Arsenal run fixture saves")
	var repaired: Dictionary = _run_engine.repair_loaded_run_state(ProgressionStore.load_saved_run())
	_assert(repaired["equipped_equipment"]["trinket"] == "" and repaired["equipment_inventory"].count("stitcher_apron") == 1, "Open Arsenal migration stows the off-slot armor and leaves the trinket slot empty")
	_assert(not repaired["equipment_inventory"].has("bone_dice") and not repaired["collected_equipment"].has("bone_dice"), "Open Arsenal migration does not recreate the sold trinket")
	for field: String in RunEngine.RETIRED_COMBAT_SKILL_FIELDS: board.erase(field)
	board["turn_flags"].erase("skill_turn:old")
	for key: String in ["guardian_reward", "pending_reward", "pending_escape"]:
		var saved_board: Dictionary = repaired.get(key, {}).get("board_state", {})
		_assert(saved_board.get("objective") == board["objective"] and saved_board.get("turn_flags") == board["turn_flags"] and not _run_engine._has_retired_combat_skills(saved_board), "Resume scrubs retired skill state from %s board" % key)
	_assert(ProgressionStore.save_run_state(repaired), "Repaired skill save persists")
	var reloaded: Dictionary = _run_engine.repair_loaded_run_state(ProgressionStore.load_saved_run())
	_assert(reloaded["equipped_equipment"]["trinket"] == "" and reloaded["equipment_inventory"].count("stitcher_apron") == 1, "Open Arsenal repair stays idempotent after reload")
	_matrix_rows.append("legacy_skill_equipment_and_saved_boards")

func _test_player_boundaries(base_run: Dictionary) -> void:
	var full_combat: Dictionary = _player_fixture(base_run, "quick_stab")
	var target: Vector2i = _first_target(full_combat, {"type": "melee", "damage": GameData.fixed_point_amount(9), "range": 1})
	var full_resolved: Dictionary = _combat_engine.apply_player_action(full_combat, {"type": "melee", "damage": GameData.fixed_point_amount(9), "range": 1}, target)
	full_resolved = _combat_engine.finish_player_card(full_resolved, 0)
	_assert_combat_resume("player/full_card", base_run, full_resolved)

	var attack_combat: Dictionary = _player_fixture(base_run, "guarded_step")
	target = _first_target(attack_combat, {"type": "melee", "damage": GameData.fixed_point_amount(2), "range": 1})
	var attack_resolved: Dictionary = _combat_engine.apply_player_action(attack_combat, {"type": "melee", "damage": GameData.fixed_point_amount(2), "range": 1}, target)
	attack_resolved = _combat_engine.finish_player_card(attack_resolved, 0)
	_assert_combat_resume("player/basic_attack", base_run, attack_resolved)

	var move_combat: Dictionary = _player_fixture(base_run, "quick_stab")
	var move_action: Dictionary = {"type": "move", "range": 2}
	var move_target: Vector2i = _first_target(move_combat, move_action)
	var move_resolved: Dictionary = _combat_engine.apply_player_action(move_combat, move_action, move_target)
	move_resolved = _combat_engine.finish_player_card(move_resolved, 0)
	_assert_combat_resume("player/basic_move", base_run, move_resolved)

	var compound_combat: Dictionary = _player_fixture(base_run, "patch_up")
	var compound_player: Dictionary = (compound_combat.get("player", {}) as Dictionary).duplicate(true)
	compound_player["hp"] = maxi(1, int(compound_player.get("max_hp", 1)) - GameData.fixed_point_amount(5))
	compound_combat["player"] = compound_player
	var compound_resolved: Dictionary = _combat_engine.apply_player_action(compound_combat, {"type": "heal", "amount": GameData.fixed_point_amount(3)})
	compound_resolved = _combat_engine.apply_player_action(compound_resolved, {"type": "block", "amount": GameData.fixed_point_amount(2)})
	compound_resolved = _combat_engine.finish_player_card(compound_resolved, 0)
	_assert_combat_resume("player/compound_card", base_run, compound_resolved)

	var pickup_combat: Dictionary = _player_fixture(base_run, "guarded_step")
	move_target = _first_target(pickup_combat, move_action)
	pickup_combat["loot"] = [{"kind": "equipment", "equipment_id": "iron_cleaver", "pos": move_target}]
	var pickup_resolved: Dictionary = _combat_engine.apply_player_action(pickup_combat, move_action, move_target)
	pickup_resolved = _combat_engine.finish_player_card(pickup_resolved, 0)
	_assert(bool(((pickup_resolved.get("loot", []) as Array)[0] as Dictionary).get("claimed", false)), "Pickup fixture should claim floor loot")
	_assert_combat_resume("player/pickup", base_run, pickup_resolved)

func _test_enemy_and_turn_boundaries(base_run: Dictionary) -> void:
	var combat_state: Dictionary = _player_fixture(base_run, "quick_stab")
	var player: Dictionary = (combat_state.get("player", {}) as Dictionary).duplicate(true)
	player["hp"] = maxi(int(player.get("hp", 1)), GameData.fixed_point_amount(100))
	player["max_hp"] = maxi(int(player.get("max_hp", 1)), player["hp"])
	combat_state["player"] = player
	var enemies: Array = (combat_state.get("enemies", []) as Array).duplicate(true)
	var first_enemy: Dictionary = (enemies[0] as Dictionary).duplicate(true)
	first_enemy["intent"] = {
		"id": "save_resume_combo",
		"name": "Save Resume Combo",
		"time": 4,
		"actions": [
			{"type": "block", "amount": 2},
			{"type": "block", "amount": 3}
		]
	}
	first_enemy["shocked"] = 0
	first_enemy["immobilized"] = 0
	enemies[0] = first_enemy
	combat_state["enemies"] = enemies
	var scheduled: Dictionary = _combat_engine.finish_player_activation(combat_state)
	_assert(not _combat_engine.is_player_turn(scheduled), "A committed pass must not default an empty actor to another player activation")
	var phase: Dictionary = _combat_engine.advance_to_next_player_turn_with_steps(scheduled)
	var commit_checkpoints: Array = _run_scene.call("_combat_commit_checkpoints", phase.get("steps", [])) as Array
	var final_run_state: Dictionary = _run_scene.call("_run_state_for_combat_checkpoint", base_run, phase.get("state", {}) as Dictionary) as Dictionary
	var compact_scheduled_run_state: Dictionary = _run_scene.call(
		"_run_state_with_combat_checkpoints",
		_run_scene.call("_run_state_for_combat_checkpoint", base_run, scheduled),
		[_run_scene.call("_enemy_phase_continuation_checkpoint")]
	) as Dictionary
	var compact_checkpoints: Array = compact_scheduled_run_state.get(COMBAT_CONTINUATION_KEY, []) as Array
	_assert(compact_checkpoints.size() == 1, "The live enemy-turn boundary should persist exactly one compact continuation marker")
	if compact_checkpoints.size() == 1:
		var compact_marker: Dictionary = compact_checkpoints[0] as Dictionary
		_assert(bool(compact_marker.get("resume_enemy_phase", false)), "The compact enemy-turn marker should request deterministic phase replay")
		_assert(not compact_marker.has("state"), "The compact enemy-turn marker should not serialize per-action combat snapshots")
	_assert_run_resume("turn/compact_enemy_phase_marker", compact_scheduled_run_state)
	_assert_playable_continuation("resume/compact_enemy_phase_replay", compact_scheduled_run_state, final_run_state)
	var malformed_scheduled: Dictionary = scheduled.duplicate(true)
	var malformed_queue: Array = (malformed_scheduled.get("turn_queue", []) as Array).duplicate(true)
	malformed_queue.push_front({
		"kind": "removed_actor_kind",
		"time": int(malformed_scheduled.get("initiative_clock", 0)) - 1,
		"seq": -1,
	})
	malformed_scheduled["turn_queue"] = malformed_queue
	malformed_scheduled["current_actor"] = {"kind": "transition"}
	var malformed_expected_phase: Dictionary = _combat_engine.advance_to_next_player_turn_with_steps(malformed_scheduled)
	var malformed_expected_run: Dictionary = _run_scene.call(
		"_run_state_for_combat_checkpoint",
		base_run,
		malformed_expected_phase.get("state", {}) as Dictionary
	) as Dictionary
	var malformed_marker_run: Dictionary = _run_scene.call(
		"_run_state_with_combat_checkpoints",
		_run_scene.call("_run_state_for_combat_checkpoint", base_run, malformed_scheduled),
		[_run_scene.call("_enemy_phase_continuation_checkpoint")]
	) as Dictionary
	_assert_playable_continuation(
		"resume/malformed_actor_progress",
		malformed_marker_run,
		malformed_expected_run
	)
	var stalled_scheduled: Dictionary = scheduled.duplicate(true)
	var stalled_player: Dictionary = (stalled_scheduled.get("player", {}) as Dictionary).duplicate(true)
	stalled_player["hp"] = 1000000000
	stalled_player["max_hp"] = 1000000000
	stalled_scheduled["player"] = stalled_player
	var stalled_enemy_id: int = int(((stalled_scheduled.get("enemies", []) as Array)[0] as Dictionary).get("id", -1))
	var stalled_queue: Array = []
	for malformed_index: int in range(101):
		stalled_queue.append({
			"kind": "enemy",
			"enemy_id": stalled_enemy_id,
			"time": int(stalled_scheduled.get("initiative_clock", 0)) - 1000 + malformed_index,
			"seq": malformed_index,
		})
	stalled_queue.append_array(stalled_scheduled.get("turn_queue", []) as Array)
	stalled_scheduled["turn_queue"] = stalled_queue
	stalled_scheduled["current_actor"] = {"kind": "transition"}
	var stalled_marker_run: Dictionary = _run_scene.call(
		"_run_state_with_combat_checkpoints",
		_run_scene.call("_run_state_for_combat_checkpoint", base_run, stalled_scheduled),
		[_run_scene.call("_enemy_phase_continuation_checkpoint")]
	) as Dictionary
	_run_scene.set("_run_state", stalled_marker_run)
	_run_scene.set("_combat_state", stalled_scheduled)
	var consumed_safety_slices: int = 0
	while consumed_safety_slices < 100 and bool(_run_scene.call("_consume_next_pending_combat_checkpoint")):
		consumed_safety_slices += 1
	_assert(consumed_safety_slices == 100, "Safety-bound fixture should consume exactly 100 malformed actors before recovery")
	_assert(bool(_run_scene.call("_has_pending_combat_checkpoints")), "Safety-bound fixture should still own a continuation marker before deterministic recovery")
	_run_scene.call("_recover_stalled_enemy_phase_continuation")
	var recovered_stalled_run: Dictionary = _run_scene.call("_committed_run_state") as Dictionary
	var recovered_stalled_combat: Dictionary = recovered_stalled_run.get("combat_state", {}) as Dictionary
	_assert(not recovered_stalled_run.has(COMBAT_CONTINUATION_KEY), "Safety recovery must clear the exhausted continuation marker")
	_assert(_combat_engine.is_player_turn(recovered_stalled_combat), "Safety recovery must surface a playable player activation instead of a transition soft lock")
	_matrix_rows.append("resume/safety_bound_recovery")
	var scheduled_run_state: Dictionary = _combat_checkpoint_run_state(base_run, scheduled, commit_checkpoints)
	_assert_run_resume("turn/pass_activation", scheduled_run_state)
	_assert_playable_continuation("resume/pass_activation", scheduled_run_state, final_run_state)
	var legacy_scheduled: Dictionary = scheduled.duplicate(true)
	legacy_scheduled["current_actor"] = {}
	var legacy_scheduled_run: Dictionary = _run_scene.call("_run_state_for_combat_checkpoint", base_run, legacy_scheduled) as Dictionary
	_assert_legacy_empty_actor_continuation(legacy_scheduled_run, final_run_state)
	var enemy_actions: int = 0
	var saw_player_turn_start: bool = false
	var checkpoint_index: int = 0
	for checkpoint_var: Variant in commit_checkpoints:
		var checkpoint_entry: Dictionary = checkpoint_var as Dictionary
		var boundary: String = str(checkpoint_entry.get("boundary", "checkpoint"))
		var checkpoint: Dictionary = (checkpoint_entry.get("state", {}) as Dictionary).duplicate(true)
		if boundary == "enemy_action":
			enemy_actions += 1
		if boundary == "player_turn_start":
			saw_player_turn_start = true
		var checkpoint_run_state: Dictionary = _combat_checkpoint_run_state(
			base_run,
			checkpoint,
			_remaining_checkpoints(commit_checkpoints, checkpoint_index + 1)
		)
		_assert_run_resume("enemy/%02d_%s" % [checkpoint_index, boundary], checkpoint_run_state)
		_assert_playable_continuation("resume/%02d_%s" % [checkpoint_index, boundary], checkpoint_run_state, final_run_state)
		checkpoint_index += 1
	_assert(enemy_actions >= 2, "Enemy phase matrix should include every action in a compound enemy intent")
	_assert(saw_player_turn_start, "Enemy phase matrix should include the next player turn/draw checkpoint")
	_assert_combat_resume("turn/round_complete", base_run, phase.get("state", {}) as Dictionary)

func _test_room_and_reward_boundaries(base_run: Dictionary) -> void:
	var completed_combat: Dictionary = (base_run.get("combat_state", {}) as Dictionary).duplicate(true)
	var enemies: Array = (completed_combat.get("enemies", []) as Array).duplicate(true)
	for index: int in range(enemies.size()):
		var enemy: Dictionary = (enemies[index] as Dictionary).duplicate(true)
		enemy["hp"] = 0
		enemies[index] = enemy
	completed_combat["enemies"] = enemies
	var reward_run: Dictionary = _run_engine.finish_combat(base_run, completed_combat)
	_assert(str(reward_run.get("mode", "")) == "reward", "Normal room completion should create a reward state")
	_assert_run_resume("room/combat_complete", reward_run)
	var reward_cards: Array = ((reward_run.get("pending_reward", {}) as Dictionary).get("cards", []) as Array)
	_assert(not reward_cards.is_empty(), "Reward boundary fixture should offer cards")
	if not reward_cards.is_empty():
		var claimed: Dictionary = _run_engine.claim_card_reward(reward_run, str(reward_cards[0]))
		_assert_run_resume("reward/card_pickup", claimed)

	var new_run: Dictionary = _run_engine.create_new_run(88003, ProgressionStore.default_data())
	var moves: Array[Vector2i] = _run_engine.available_moves(new_run)
	_assert(not moves.is_empty(), "Room mutation fixture should expose a legal move")
	if not moves.is_empty():
		var moved: Dictionary = _run_engine.move_to_pre_battle(new_run, moves[0])
		_assert_run_resume("room/move_commit", moved)

func _test_reward_continue_board_fit(base_run: Dictionary) -> void:
	var combat: Dictionary = base_run["combat_state"].duplicate(true)
	for enemy: Dictionary in combat["enemies"]:
		enemy["hp"] = 0
	var reward: Dictionary = _run_engine.finish_combat(base_run, combat)
	ProgressionStore.save_run_state(reward)
	SettingsStore.save_settings(SettingsStore.default_settings().merged({"ui_scale": 1.0}, true))
	var viewport := SubViewport.new()
	viewport.size = REWARD_VIEWPORT
	root.add_child(viewport)
	var scene := (load("res://scenes/run_scene.tscn") as PackedScene).instantiate() as Control
	root.set_meta("labyrinth_resume_saved_run", true)
	viewport.add_child(scene)
	for frame: int in range(REWARD_LAYOUT_FRAMES):
		await process_frame
	var board: Control = scene.get("board_view")
	var fit: Rect2 = board.get("presentation").get("board_fit_rect", Rect2())
	var restored: Dictionary = scene.get("_run_state")
	_assert(restored.get("mode") == "reward" and fit.size.is_equal_approx(REWARD_REFERENCE_FIT),
		"Continue should restore the live post-combat reward fit, got %s" % fit.size)
	viewport.queue_free()
	await process_frame

func _test_interrupted_win_receipts(base_run: Dictionary) -> void:
	const Analytics = TerminalCrash.Analytics
	const Round1 = preload("res://tools/qa147/round1.gd")
	const RECEIPT_DIRECTORY := "user://save_resume_won_receipts"
	const REASON := "card_play"
	const NEWER_PROFILE_REVISION := 1
	var previous_directory := Analytics.storage_dir()
	Analytics.set_storage_dir(RECEIPT_DIRECTORY)
	Analytics.clear_storage()
	for cut: String in ["save_quit_at_victory", "kill_after_write"]:
		var run_id := "run_fixture_won_" + cut
		var combat_id := run_id + "_c001"
		var state := base_run.duplicate(true)
		var profile := ProgressionStore.default_data()
		state["progression"] = profile
		state["analytics"] = {"run_id": run_id, "combat_counter": 1}
		var won_combat: Dictionary = state["combat_state"].duplicate(true)
		won_combat["analytics"] = {"combat_id": combat_id}
		for enemy: Dictionary in won_combat["enemies"]: enemy["hp"] = 0
		_assert(ProgressionStore.save_data(profile), cut + " should reset the profile")
		var instance: Node = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
		instance.set_script(DepartureHost)
		var host := instance as DepartureHost
		host._progression = profile
		host._run_state = state
		root.add_child(host)
		# First VICTORY still presents combat while departure owns the held reward.
		var reward := host._run_state_for_combat_checkpoint(state, won_combat, REASON)
		host._hold_committed_run_state(reward, "player_card")
		var saved := ProgressionStore.load_saved_run()
		var expected: Array[String]
		expected.assign([Analytics.combat_ended_key(combat_id), Analytics.reward_offered_key(combat_id)])
		var staged := ProgressionStore.progression_analytics_outbox(saved.get("progression", {}))
		_assert(saved.get("mode") == "reward" and saved.get("pending_reward", {}).get("intro_pending", false)
			and staged.map(func(row: Dictionary) -> String: return row["idempotency_key"]) == expected,
			cut + " should stage both receipts in the first reward checkpoint")
		_assert(Analytics._read_all_events().all(func(row: Dictionary) -> bool: return row.get("combat_id") != combat_id),
			cut + " should interrupt before the first live append")
		if cut == "save_quit_at_victory":
			await host._save_for_quit()
			saved = ProgressionStore.load_saved_run()
		host.free()
		# Without the live transition, title startup can only use the disk snapshot.
		if cut == "kill_after_write":
			var newer_profile := ProgressionStore.load_data()
			newer_profile["progression_revision"] = int(saved["progression"]["progression_revision"]) + NEWER_PROFILE_REVISION
			_assert(ProgressionStore.save_data(newer_profile), "Direct Continue should have a newer profile")
			var viewport := SubViewport.new()
			viewport.size = REWARD_VIEWPORT
			root.add_child(viewport)
			root.set_meta("labyrinth_resume_saved_run", true)
			var resumed := (load("res://scenes/run_scene.tscn") as PackedScene).instantiate() as RunScene
			viewport.add_child(resumed)
			for frame: int in range(REWARD_LAYOUT_FRAMES): await process_frame
			_assert(resumed._run_state.get("mode") == "reward" and Analytics.has_durable_rows(expected),
				"Direct Continue should recover both receipts even when a newer profile supplies progression")
			viewport.queue_free()
			await process_frame
		for attempt: int in range(2):
			Persistence.replay_run_closing_receipts(ProgressionStore.load_data(), saved)
		var records := Analytics.load_all_events().filter(func(row: Dictionary) -> bool:
			return row.get("combat_id") == combat_id and row["event_type"] in ["combat_ended", "reward_offered"]
		)
		var keys := records.map(func(row: Dictionary) -> String: return row.get("idempotency_key", ""))
		_assert(keys == expected and records.all(func(row: Dictionary) -> bool: return row["payload"]["reason"] == REASON),
			cut + " should retain one combat end followed by one reward offer")
		print("WON CHECKPOINT RECEIPTS: ", cut, " ", records.map(func(row: Dictionary) -> String: return row["event_type"]))
		ProgressionStore.clear_saved_run()
	Analytics.clear_storage()
	Analytics.set_storage_dir(previous_directory)
	for finding: String in Round1.FINDINGS:
		var result := await Round1.exercise(self, finding)
		_assert(result["passed"], "Interrupted win should retain both receipts for " + finding)
		print("WON RECEIPT DELIVERY: " + JSON.stringify(result))
	_matrix_rows.append("reward/interrupted_win_receipts")

func _test_terminal_boundaries(base_run: Dictionary) -> void:
	var defeat_combat: Dictionary = (base_run.get("combat_state", {}) as Dictionary).duplicate(true)
	var defeated_player: Dictionary = (defeat_combat.get("player", {}) as Dictionary).duplicate(true)
	defeated_player["hp"] = 0
	defeat_combat["player"] = defeated_player
	var defeat_run: Dictionary = _run_engine.finish_combat(base_run, defeat_combat)
	defeat_run["held_embers"] = 23
	defeat_run["unbanked_embers"] = 23
	defeat_run["run_stats"] = {
		"enemies_killed": 7,
		"damage_dealt": 620,
		"damage_received": 140
	}
	var baseline_record: Dictionary = ProgressionStore.record_run_result(
		ProgressionStore.default_data(),
		"save-boundary:baseline",
		{
			"enemies_killed": 2,
			"damage_dealt": 300,
			"damage_received": 80,
			"depth": 0,
			"rooms_cleared": 0,
			"bosses_defeated": 0
		}
	)
	var baseline_progression: Dictionary = (baseline_record.get("data", {}) as Dictionary).duplicate(true)
	_run_scene.set("_progression", baseline_progression)
	_run_scene.set("_defeat_loss_processed", false)
	_run_scene.set("_run_state", defeat_run)
	_run_scene.set("_combat_state", {})
	ProgressionStore.clear_saved_run()
	_assert(bool(_run_scene.call("_persist_committed_boundary", "terminal_defeat")), "Defeat should finalize progression at the committed boundary")
	preload("res://tests/helpers/terminal_boundary_fixture.gd").finish_prompt(_run_scene, _assert)
	_assert(not ProgressionStore.has_saved_run(), "Committed defeat should not leave an older resumable combat")
	var committed_defeat: Dictionary = ProgressionStore.load_data()
	_assert(int(ProgressionStore.recovery_marker(committed_defeat).get("amount", 0)) == 23, "Committed defeat should persist the recovery marker before clearing the run")
	var defeat_result_id: String = RunEngine.run_result_id(defeat_run)
	var committed_result: Dictionary = ProgressionStore.run_result_for_id(committed_defeat, defeat_result_id)
	var committed_new_bests: Array = committed_result.get("new_bests", []) as Array
	_assert(not committed_result.is_empty(), "Terminal checkpoint finalization should durably record the run result before clearing the run")
	_assert(committed_new_bests.has("enemies_killed") and committed_new_bests.has("damage_dealt") and not committed_new_bests.has("damage_received"), "Terminal checkpoint finalization should persist strict eligible NEW BEST decisions")
	var committed_result_count: int = ProgressionStore.completed_run_results(committed_defeat).size()
	_run_scene.set("_progression", committed_defeat)
	_run_scene.set("_defeat_loss_processed", false)
	_assert(bool(_run_scene.call("_persist_run_state_snapshot", defeat_run, false, "terminal_defeat_reload_retry").get("saved", false)), "A reloaded terminal checkpoint should finalize successfully")
	var replayed_defeat: Dictionary = ProgressionStore.load_data()
	_assert(ProgressionStore.completed_run_results(replayed_defeat).size() == committed_result_count, "Reloading and retrying a terminal checkpoint must not duplicate its run-result ledger entry")
	_assert(ProgressionStore.run_result_for_id(replayed_defeat, defeat_result_id) == committed_result, "Reloading and retrying a terminal checkpoint must preserve the original NEW BEST decision")
	_matrix_rows.append("terminal/defeat")
	_matrix_rows.append("terminal/result_idempotence")

	var victory_run: Dictionary = _run_engine.create_debug_boss_run(ProgressionStore.default_data())
	victory_run["held_embers"] = 44
	victory_run["unbanked_embers"] = 44
	var victory_combat: Dictionary = (victory_run.get("combat_state", {}) as Dictionary).duplicate(true)
	var victory_enemies: Array = (victory_combat.get("enemies", []) as Array).duplicate(true)
	for index: int in range(victory_enemies.size()):
		var enemy: Dictionary = (victory_enemies[index] as Dictionary).duplicate(true)
		enemy["hp"] = 0
		victory_enemies[index] = enemy
	victory_combat["enemies"] = victory_enemies
	victory_run = _run_engine.finish_combat(victory_run, victory_combat)
	var dragon_reward := victory_run.duplicate(true)
	# A boss kill now enters its durable dragon reward; terminal persistence
	# begins only after the original Continue action completes that reward.
	victory_run = _run_engine.continue_dragon_reward(victory_run)
	_assert(str(victory_run.get("mode", "")) == "victory", "Victory persistence fixture must cross the dragon reward boundary")
	victory_run["debug_boss_run"] = false
	victory_run["analytics"] = {"run_id": VICTORY_RUN_ID}
	var expected_banked_embers: int = _run_engine.held_embers(victory_run)
	_run_scene.set("_progression", ProgressionStore.default_data())
	_run_scene.set("_victory_carry_processed", false)
	_run_scene.set("_run_state", victory_run)
	_run_scene.set("_combat_state", {})
	ProgressionStore.clear_saved_run()
	_assert(bool(_run_scene.call("_persist_committed_boundary", "terminal_victory")), "Victory should finalize progression at the committed boundary")
	_assert(not ProgressionStore.has_saved_run(), "Committed victory should not leave an older resumable combat")
	_assert(int(ProgressionStore.load_data().get("embers", -1)) == expected_banked_embers, "Committed victory should bank held embers before clearing the run")
	_matrix_rows.append("terminal/victory")
	var newer_profile := ProgressionStore.set_embers(ProgressionStore.load_data(), UPDATED_BANK)
	_assert(ProgressionStore.save_data(newer_profile), "A later wallet write should succeed")
	var before_retry := ProgressionStore.load_data()
	_run_scene.set("_victory_carry_processed", false)
	_assert(bool(_run_scene.call("_persist_run_state_snapshot", victory_run, false, "terminal_victory_reload_retry").get("saved", false)), "A replay can finish publishing the terminal checkpoint")
	_assert(ProgressionStore.load_data() == before_retry, "Replaying a completed victory must preserve the entire newer profile and cannot bank its held Embers again")
	_matrix_rows.append("terminal/wallet_idempotence")
	_test_dragon_checkpoint_failure(dragon_reward)

func _test_dragon_checkpoint_failure(reward: Dictionary) -> void:
	reward["debug_boss_run"] = false
	reward["analytics"] = {"run_id": DRAGON_RETRY_RUN_ID}
	var profile := ProgressionStore.default_data()
	_assert(ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(reward), "Final reward failure fixture should save")
	var blocker := ProjectSettings.globalize_path(ProgressionStore._run_storage_path + ".tmp")
	_assert(DirAccess.make_dir_absolute(blocker) == OK, "Block the victory checkpoint after the profile write")
	var host := TerminalCrash.Host.new()
	host.set("_run_state", reward)
	host.set("_progression", profile)
	_assert(bool(host.call("_commit_dragon_reward_continue")), "A durable victory wallet must finish the scene's dragon reward even when its checkpoint write fails")
	var settled := ProgressionStore.load_data()
	_assert(int(settled["embers"]) == _run_engine.held_embers(reward), "Victory must bank before the injected checkpoint failure")
	_assert(DirAccess.remove_absolute(blocker) == OK, "Unblock the checkpoint before the later progress write")
	host.call("_persist_grimoire_progression_from_run")
	_assert(ProgressionStore.load_data() == settled, "A later scene save cannot undo the durable victory settlement")
	host.free()
	ProgressionStore.clear_saved_run()
	_matrix_rows.append("terminal/victory_checkpoint_io_failure")

func _test_terminal_failure_recovery(base_run: Dictionary) -> void:
	var terminal_cases: Array = [
		{"mode": "defeat", "held": 31},
		{"mode": "victory", "held": 47}
	]
	for case_var: Variant in terminal_cases:
		var case: Dictionary = case_var as Dictionary
		var mode: String = str(case.get("mode", ""))
		var held: int = int(case.get("held", 0))
		var terminal_run: Dictionary = _terminal_run_state(base_run, mode, held)
		ProgressionStore.set_storage_path(PROGRESSION_PATH)
		_assert(ProgressionStore.save_data(ProgressionStore.default_data()), "%s failure fixture should reset progression" % mode)
		ProgressionStore.clear_saved_run()
		ProgressionStore.set_storage_path(UNWRITABLE_PROGRESSION_PATH)
		_run_scene.call("_release_committed_run_state")
		_run_scene.set("_progression", ProgressionStore.default_data())
		_run_scene.set("_victory_carry_processed", false)
		_run_scene.set("_defeat_loss_processed", false)
		_run_scene.set("_run_state", terminal_run.duplicate(true))
		_run_scene.set("_combat_state", {})
		var failure_result: Dictionary = _run_scene.call("_persist_run_state_snapshot", terminal_run, true, "terminal_%s_forced_failure" % mode) as Dictionary
		_assert(not bool(failure_result.get("saved", true)), "%s should report an unwritable progression path" % mode)
		var fallback: Dictionary = ProgressionStore.load_saved_run()
		_assert(fallback == terminal_run, "%s failure fallback must preserve the unprocessed terminal snapshot" % mode)
		_assert(_run_engine.held_embers(fallback) == held, "%s failure fallback must preserve held embers" % mode)
		var held_terminal_override: Dictionary = _run_scene.call("_committed_run_state") as Dictionary
		_assert(str(held_terminal_override.get("mode", "")) == mode and _run_engine.held_embers(held_terminal_override) == held, "%s animation keeps the wallet unprocessed until its profile commits" % mode)
		_run_scene.set("_run_state", base_run.duplicate(true))
		_run_scene.set("_combat_state", (base_run.get("combat_state", {}) as Dictionary).duplicate(true))
		_run_scene.call("_save_run_progress")
		_assert(ProgressionStore.load_saved_run() == terminal_run, "%s animation-time Save & Quit must not overwrite the unprocessed fallback" % mode)
		_run_scene.call("_release_committed_run_state")

		ProgressionStore.set_storage_path(PROGRESSION_PATH)
		_recreate_run_scene_from_saved(fallback)
		if mode == "victory":
			_run_scene.call("_process_victory_carry")
		else:
			_run_scene.call("_process_defeat_loss")
		_assert(bool(_run_scene.call("_persist_committed_boundary", "terminal_%s_retry" % mode)), "%s should finalize after storage recovers" % mode)
		preload("res://tests/helpers/terminal_boundary_fixture.gd").finish_prompt(_run_scene, _assert)
		_assert(not ProgressionStore.has_saved_run(), "%s retry should clear the resumable fallback only after durable progression" % mode)
		var recovered_progression: Dictionary = ProgressionStore.load_data()
		if mode == "victory":
			_assert(int(recovered_progression.get("embers", -1)) == held, "Victory retry should bank held embers exactly once")
		else:
			_assert(int(ProgressionStore.recovery_marker(recovered_progression).get("amount", -1)) == held, "Defeat retry should preserve the recovery marker exactly once")
		_matrix_rows.append("terminal/%s_io_retry" % mode)
	ProgressionStore.set_storage_path(PROGRESSION_PATH)

func _test_campfire_failure_preserves_run(base_run: Dictionary) -> void:
	var campfire_run: Dictionary = base_run.duplicate(true)
	campfire_run["held_embers"] = 37
	campfire_run["unbanked_embers"] = 37
	ProgressionStore.set_storage_path(PROGRESSION_PATH)
	ProgressionStore.clear_saved_run()
	_assert(ProgressionStore.save_run_state(campfire_run), "Campfire failure fixture should write a resumable run")
	ProgressionStore.set_storage_path(UNWRITABLE_PROGRESSION_PATH)
	_run_scene.call("_release_committed_run_state")
	var profile_before := ProgressionStore.default_data()
	_run_scene.set("_progression", profile_before.duplicate(true))
	_run_scene.set("_run_state", campfire_run.duplicate(true))
	_run_scene.set("_combat_state", (campfire_run.get("combat_state", {}) as Dictionary).duplicate(true))
	_run_scene.call("_on_campfire_embrace_pressed")
	_assert(ProgressionStore.load_saved_run() == campfire_run, "Failed Campfire Embrace must retain the exact resumable run")
	_assert(_run_scene.get("_progression") == profile_before, "Failed Campfire Embrace must preserve the whole live profile")
	ProgressionStore.set_storage_path(PROGRESSION_PATH)
	ProgressionStore.clear_saved_run()
	_matrix_rows.append("campfire/embrace_io_failure")

func _test_abandon_failure_preserves_settlement(base_run: Dictionary) -> void:
	var state := _run_engine.set_held_embers(base_run, TerminalCrash.HELD)
	state["analytics"] = {"run_id": ABANDON_RUN_ID}
	var profile := ProgressionStore.default_data()
	state["progression"] = profile
	_assert(ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(state), "Abandon failure fixture should save")
	var blocker := ProjectSettings.globalize_path(ProgressionStore._run_storage_path + ".tmp")
	_assert(DirAccess.make_dir_absolute(blocker) == OK, "Abandon fixture should block the terminal checkpoint")
	var host := TerminalCrash.Host.new()
	host.set("_run_state", state)
	host.set("_combat_state", state.get("combat_state", {}))
	host.set("_progression", profile)
	host.call("_on_abandon_run_pressed")
	var settled := ProgressionStore.load_data()
	_assert(int(ProgressionStore.recovery_marker(settled).get("amount", 0)) == TerminalCrash.HELD, "Abandon fixture must settle before the injected I/O failure")
	_assert(DirAccess.remove_absolute(blocker) == OK, "Unblock the checkpoint before the Grimoire save")
	host.call("_persist_grimoire_progression_from_run")
	var later := ProgressionStore.load_data()
	_assert(later == settled, "3 — a later Grimoire save cannot undo the durable Abandon settlement")
	_assert(ProgressionStore.read_resumable_checkpoint().get("state", {}).is_empty(), "3 — Abandon cannot become resumable after another profile write")
	host.free()
	ProgressionStore.clear_saved_run()

func _test_abandon_profile_failure(base_run: Dictionary) -> void:
	var analytics := TerminalCrash.Analytics
	analytics.set_storage_dir("user://abandon_profile_failure_analytics")
	const RETRY_CASES := [false, true]
	for retry: bool in RETRY_CASES:
		analytics.clear_storage()
		var profile := ProgressionStore.default_data()
		var state := _run_engine.set_held_embers(base_run, TerminalCrash.HELD)
		state["analytics"] = {"run_id": ABANDON_RUN_ID}
		state["progression"] = profile
		_assert(ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(state), "Abandon profile fixture should save")
		var before := ProgressionStore.load_data()
		var blocker := ProjectSettings.globalize_path(ProgressionStore._storage_path + ".tmp")
		_assert(DirAccess.make_dir_absolute(blocker) == OK, "Abandon fixture should block progression.json.tmp")
		var host := TerminalCrash.Host.new()
		host.set("_run_state", state)
		host.set("_combat_state", state.get("combat_state", {}))
		host.set("_progression", profile)
		host.get("_analytics_store").deferred_writes = true
		host.call("_on_abandon_run_pressed")
		_assert(ProgressionStore.load_data() == before, "Failed Abandon must preserve the profile")
		var fallback := ProgressionStore.load_saved_run()
		_assert(fallback.get(Persistence.PENDING_ABANDON_RECEIPT, {}).get("idempotency_key") == "run_ended|" + ABANDON_RUN_ID,
			"1 — the resumable checkpoint keeps a provisional Abandon receipt")
		_assert(_closing_records(ABANDON_RUN_ID).is_empty(), "1 — failed Abandon emits no ending")
		Persistence.replay_run_closing_receipts(ProgressionStore.load_data(), ProgressionStore.load_saved_run())
		_assert(_closing_records(ABANDON_RUN_ID).is_empty(), "1 — title replay cannot publish an unsettled Abandon")
		_assert(DirAccess.remove_absolute(blocker) == OK, "Unblock progression.json.tmp")
		if retry:
			host._on_abandon_run_pressed()
			Persistence.replay_run_closing_receipts(ProgressionStore.load_data(), ProgressionStore.load_saved_run())
		else:
			_commit_test_defeat(host, state)
		host.free()
		var expected := "abandoned" if retry else "defeat"
		var records := _closing_records(ABANDON_RUN_ID).filter(func(event: Dictionary) -> bool: return event["event_type"] == "run_ended")
		print("ABANDON PROFILE FAILURE: retry=", retry, " run_ended=", records.map(func(event: Dictionary) -> String: return event["payload"]["outcome"]))
		_assert(records.size() == 1 and records[0]["idempotency_key"] == "run_ended|" + ABANDON_RUN_ID
			and records[0]["payload"]["outcome"] == expected, "1 — the settled ending owns the run key")
		ProgressionStore.clear_saved_run()
	analytics.set_storage_dir(analytics.DEFAULT_STORAGE_DIR)
	_matrix_rows.append("terminal/abandon_profile_io_retry")

func _closing_records(run_id: String) -> Array:
	return TerminalCrash.Analytics._read_all_events().filter(func(event: Dictionary) -> bool:
		return event["run_id"] == run_id and event["event_type"] in ["combat_ended", "run_ended"])

func _commit_test_defeat(host: TerminalCrash.Host, state: Dictionary) -> void:
	var combat: Dictionary = state["combat_state"].duplicate(true)
	combat["player"]["hp"] = 0
	combat["analytics"] = {"combat_id": state["analytics"]["run_id"] + "_c001"}
	var terminal := host._run_state_for_combat_checkpoint(state, combat)
	host._run_state = host._hold_committed_run_state(terminal, "enemy_round_complete")
	host._analytics_log_combat_transition(state, "enemy_round", combat)

func _test_live_defeat_with_blocked_checkpoint(base_run: Dictionary) -> void:
	var profile := OpeningBoonFixture.unlocked_profile()
	var state := HeirloomFixture.equip(_run_engine.set_held_embers(base_run, TerminalCrash.HELD))
	state["heirloom_end"] = {"done": false}
	const RUN_ID := "run_fixture_blocked_defeat"
	state["analytics"] = {"run_id": RUN_ID}
	state["progression"] = profile.duplicate(true)
	_assert(ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(state), "3 — save the active eligible heirloom run")
	var blocker := ProjectSettings.globalize_path(ProgressionStore._run_storage_path + ".tmp")
	_assert(DirAccess.make_dir_absolute(blocker) == OK, "3 — block the terminal checkpoint")
	var host := TerminalCrash.Host.new()
	host._run_state = state
	host._progression = profile
	_commit_test_defeat(host, state)
	host._replay_committed_defeat_analytics()
	var types := _closing_records(RUN_ID).map(func(event: Dictionary) -> String: return event["event_type"])
	print("LIVE DEFEAT WITH BLOCKED CHECKPOINT: ", types)
	_assert(types == ["combat_ended", "run_ended"], "3 — both live defeat rows append once despite checkpoint failure")
	_assert(not ProgressionStore.has_completed_run(ProgressionStore.load_data(), state), "3 — live analytics must preserve wallet settlement ordering")
	_assert(DirAccess.remove_absolute(blocker) == OK, "3 — unblock the checkpoint")
	host.free()
	ProgressionStore.clear_saved_run()

func _test_confirmed_heirloom_departure(base_run: Dictionary) -> void:
	const Rules = preload("res://scripts/opening_boon_rules.gd")
	const RUN_ID := "run_fixture_confirmed_heirloom"
	var profile := OpeningBoonFixture.unlocked_profile()
	for blocked_on_departure: bool in [false, true]:
		_assert(ProgressionStore.save_data(profile), "2 — reset the heirloom profile")
		var terminal := HeirloomFixture.equip(_terminal_run_state(base_run, "defeat", TerminalCrash.HELD))
		terminal["analytics"] = {"run_id": RUN_ID}
		terminal["heirloom_end"] = {"done": false}
		terminal["progression"] = profile.duplicate(true)
		var instance: Node = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
		instance.set_script(DepartureHost)
		var host := instance as DepartureHost
		host._run_state = terminal
		host._progression = profile.duplicate(true)
		root.add_child(host)
		host._run_state = host._persist_run_state_snapshot(terminal, false, "terminal_defeat")["state"]
		var item := Rules.heirloom_pieces(host._run_state)[0]
		var blocker := ProjectSettings.globalize_path(PROGRESSION_PATH + ".tmp")
		_assert(DirAccess.make_dir_absolute(blocker) == OK, "2 — block the heirloom profile save")
		var chosen := Rules.leave_heirloom(host._run_state, item)
		chosen["heirloom_end"]["done"] = true
		_assert(host._opening_boon_flow._commit(host, chosen, "heirloom_confirmed"), "2 — commit the choice to the checkpoint")
		_assert(ProgressionStore.heirloom(ProgressionStore.load_saved_run()["progression"]) == item
			and ProgressionStore.heirloom(ProgressionStore.load_data()).is_empty(), "2 — only the checkpoint holds the choice")
		if not blocked_on_departure: _assert(DirAccess.remove_absolute(blocker) == OK, "2 — restore the profile path for departure")
		await Persistence.save_for_departure(host)
		var saved_choice := ProgressionStore.heirloom(ProgressionStore.load_data())
		var checkpoint_choice := ProgressionStore.heirloom(ProgressionStore.load_saved_run().get("progression", {}))
		print("CONFIRMED HEIRLOOM DEPARTURE: profile=", saved_choice, " checkpoint=", checkpoint_choice)
		if blocked_on_departure:
			_assert(checkpoint_choice == item, "2 — blocked departure retains the confirmed choice")
			_assert(DirAccess.remove_absolute(blocker) == OK, "2 — unblock the profile before cleanup")
		else:
			_assert(saved_choice == item, "2 — departure settles the confirmed heirloom from the checkpoint")
		host.free()
		ProgressionStore.clear_saved_run()

func _test_completion_ids_survive_revision_reconciliation(base_run: Dictionary) -> void:
	var earlier := base_run.duplicate(true)
	earlier["analytics"] = {"run_id": EARLIER_RUN_ID}
	var disk_run := base_run.duplicate(true)
	disk_run["analytics"] = {"run_id": DISK_RUN_ID}
	disk_run["run_index"] = int(earlier["run_index"]) + 1
	var profile := ProgressionStore.default_data()
	var state := base_run.duplicate(true)
	state["progression"] = ProgressionStore.record_run_completion(profile, earlier)
	var disk := ProgressionStore.record_run_completion(profile, disk_run)
	const HIGHER_REVISION := 2
	for disk_wins: bool in [true, false]:
		state["progression"]["progression_revision"] = 0 if disk_wins else HIGHER_REVISION
		disk["progression_revision"] = HIGHER_REVISION if disk_wins else 0
		var reconciled := _run_engine.reconcile_progression_revision(state, disk)
		var chosen: Dictionary = reconciled["progression"]
		_assert(int(chosen["progression_revision"]) == HIGHER_REVISION, "Revision winner should still supply ordinary progression")
		_assert(ProgressionStore.has_completed_run(chosen, earlier) and ProgressionStore.has_completed_run(chosen, disk_run), "6 — both completion IDs survive revision selection (disk wins: %s)" % disk_wins)
		_assert(ProgressionStore.save_data(chosen) and ProgressionStore.save_run_state(earlier), "Save the reconciled profile and restore the earlier checkpoint")
		_assert(ProgressionStore.read_resumable_checkpoint().get("state", {}).is_empty(), "6 — restoring an earlier completion after reconciliation must not enable Continue (disk wins: %s)" % disk_wins)
	ProgressionStore.clear_saved_run()

func _test_failed_terminal_profile_then_departure() -> void:
	await process_frame
	for ending: String in ["dragon", "abandon"]:
		var profile := OpeningBoonFixture.unlocked_profile() if ending == "dragon" else ProgressionStore.default_data()
		var active := _run_engine.create_new_run(TRAVEL_SOURCE_SEED, profile)
		if ending == "dragon":
			active = _run_engine.create_debug_boss_run(profile)
			var combat: Dictionary = active["combat_state"].duplicate(true)
			for enemy: Dictionary in combat["enemies"]: enemy["hp"] = 0
			active = HeirloomFixture.equip(_run_engine.finish_combat(active, combat))
			active["debug_boss_run"] = false
			active["heirloom_end"] = {"done": false}
		active = _run_engine.set_held_embers(active, TerminalCrash.HELD)
		active["analytics"] = {"run_id": "run_fixture_failed_" + ending}
		_assert(ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(active), "1 — write the " + ending + " fixture")
		var instance: Node = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
		instance.set_script(DepartureHost)
		var host := instance as DepartureHost
		host._run_state = active
		host._progression = profile.duplicate(true)
		root.add_child(host)
		var blocker := ProjectSettings.globalize_path(PROGRESSION_PATH + ".tmp")
		_assert(DirAccess.make_dir_absolute(blocker) == OK, "1 — block the profile save")
		if ending == "dragon":
			_assert(not host._commit_dragon_reward_continue(), "1 — a failed dragon profile write reports failure")
		else:
			host._on_abandon_run_pressed()
			_assert(not str(host._run_state.get("notice", "")).is_empty(), "1 — a failed Abandon reports failure")
		_assert(host._progression == profile and not host._victory_carry_processed and not host._defeat_loss_processed, "1 — failed " + ending + " preserves in-memory profile and wallet flags")
		_assert(DirAccess.remove_absolute(blocker) == OK, "1 — restore profile writes before Save & Quit")
		await Persistence.save_for_departure(host)
		_assert(not ProgressionStore.has_completed_run(ProgressionStore.load_data(), active), "1 — Save & Quit cannot publish the failed " + ending + " receipt")
		var saved: Dictionary = ProgressionStore.read_resumable_checkpoint().get("state", {})
		var expected_mode := "victory" if ending == "dragon" else "room"
		_assert(saved.get("mode", "") == expected_mode and _run_engine.held_embers(saved) == TerminalCrash.HELD, "1 — Save & Quit retains the heirloom fallback or active Abandon run and all its held Embers")
		host.free()
		ProgressionStore.clear_saved_run()

func _terminal_run_state(base_run: Dictionary, mode: String, held: int) -> Dictionary:
	var terminal_run: Dictionary
	var combat_state: Dictionary
	if mode == "victory":
		terminal_run = _run_engine.create_debug_boss_run(ProgressionStore.default_data())
		combat_state = (terminal_run.get("combat_state", {}) as Dictionary).duplicate(true)
		var enemies: Array = (combat_state.get("enemies", []) as Array).duplicate(true)
		for index: int in range(enemies.size()):
			var enemy: Dictionary = (enemies[index] as Dictionary).duplicate(true)
			enemy["hp"] = 0
			enemies[index] = enemy
		combat_state["enemies"] = enemies
		terminal_run = _run_engine.finish_combat(terminal_run, combat_state)
		terminal_run = _run_engine.continue_dragon_reward(terminal_run)
		_assert(str(terminal_run.get("mode", "")) == "victory", "Victory recovery fixture must start after dragon reward Continue")
		terminal_run["debug_boss_run"] = false
	else:
		combat_state = (base_run.get("combat_state", {}) as Dictionary).duplicate(true)
		var player: Dictionary = (combat_state.get("player", {}) as Dictionary).duplicate(true)
		player["hp"] = 0
		combat_state["player"] = player
		terminal_run = _run_engine.finish_combat(base_run, combat_state)
	terminal_run["held_embers"] = held
	terminal_run["unbanked_embers"] = held
	return terminal_run

func _normal_combat_run() -> Dictionary:
	for seed: int in range(88100, 88140):
		var run_state: Dictionary = _run_engine.create_new_run(seed, ProgressionStore.default_data())
		for coord: Vector2i in _run_engine.available_moves(run_state):
			var moved: Dictionary = _run_engine.move_to_room(run_state, coord)
			if str(moved.get("mode", "")) == "combat" and not (moved.get("combat_state", {}) as Dictionary).is_empty():
				moved["debug_boss_run"] = false
				# Start ordinary checkpoint comparisons from the same canonical state
				# as Continue. Legacy surface repair is tested separately above;
				# comparing unnormalized v4 input to resumed v5 is not divergence.
				return _run_engine.repair_loaded_run_state(moved)
	return {}

func _player_fixture(base_run: Dictionary, card_id: String) -> Dictionary:
	var state: Dictionary = (base_run.get("combat_state", {}) as Dictionary).duplicate(true)
	var player: Dictionary = (state.get("player", {}) as Dictionary).duplicate(true)
	var player_pos: Vector2i = player.get("pos", Vector2i.ZERO)
	var enemy_pos: Vector2i = _adjacent_passable_tile(state, player_pos)
	var enemies: Array = state.get("enemies", []) as Array
	var enemy: Dictionary = (enemies[0] as Dictionary).duplicate(true) if not enemies.is_empty() else {"id": 1, "type": "crawler"}
	enemy["type"] = "crawler"
	enemy["pos"] = enemy_pos
	enemy["hp"] = GameData.fixed_point_amount(100)
	enemy["max_hp"] = GameData.fixed_point_amount(100)
	enemy["block"] = 0
	enemy["stoneskin"] = 0
	state["enemies"] = [enemy]
	state["turn_queue"] = [{
		"kind": "enemy",
		"enemy_id": int(enemy.get("id", 1)),
		"time": int(state.get("initiative_clock", 0)) + 1,
		"seq": int(state.get("activation_seq", 0)) + 1
	}]
	state["activation_seq"] = int(state.get("activation_seq", 0)) + 2
	state["terrain"] = []
	state["traps"] = []
	state["illusions"] = []
	state["loot"] = []
	state["current_actor"] = {"kind": "player", "actor_key": "player", "key": "player", "time": int(state.get("initiative_clock", 0)), "seq": 0}
	state["cards_played_this_turn"] = 0
	state["death_bonus_card_plays_this_turn"] = 0
	state["card_play_bonus_this_turn"] = 0
	state["player_turn_time_spent"] = 0
	state["player_turn_restrictions"] = {"frozen": false, "shocked": false, "immobilized": false}
	var deck: Dictionary = (state.get("deck", {}) as Dictionary).duplicate(true)
	deck["hand"] = [card_id]
	deck["draw"] = ["quick_stab", "guarded_step", "patch_up", "sidestep_slash"]
	deck["discard"] = []
	deck["burned"] = []
	deck["consumed"] = []
	state["deck"] = deck
	return state

func _adjacent_passable_tile(state: Dictionary, origin: Vector2i) -> Vector2i:
	var grid: Array = state.get("grid", []) as Array
	for direction: Vector2i in PathUtils.DIRS_4:
		var candidate: Vector2i = origin + direction
		if PathUtils.is_passable(grid, candidate):
			return candidate
	_failures.append("Combat fixture needs an adjacent passable tile")
	return origin

func _first_target(state: Dictionary, action: Dictionary) -> Vector2i:
	var targets: Array[Vector2i] = _combat_engine.valid_targets_for_player_action(state, action)
	_assert(not targets.is_empty(), "Boundary fixture needs a legal target for %s" % str(action.get("type", "action")))
	return targets[0] if not targets.is_empty() else Vector2i(-1, -1)

func _combat_checkpoint_run_state(base_run: Dictionary, combat_state: Dictionary, remaining_checkpoints: Array) -> Dictionary:
	var run_state: Dictionary = _run_scene.call("_run_state_for_combat_checkpoint", base_run, combat_state) as Dictionary
	return _run_scene.call("_run_state_with_combat_checkpoints", run_state, remaining_checkpoints) as Dictionary

func _remaining_checkpoints(checkpoints: Array, start_index: int) -> Array:
	var remaining: Array = []
	for index: int in range(start_index, checkpoints.size()):
		remaining.append((checkpoints[index] as Dictionary).duplicate(true))
	return remaining

func _assert_playable_continuation(label: String, saved_run: Dictionary, expected_final_run: Dictionary) -> void:
	ProgressionStore.clear_saved_run()
	_assert(ProgressionStore.save_run_state(saved_run), "%s should seed the exact committed checkpoint" % label)
	_recreate_run_scene_from_saved(ProgressionStore.load_saved_run())
	var safety: int = 0
	while safety < 100 and bool(_run_scene.call("_consume_next_pending_combat_checkpoint")):
		safety += 1
	_run_scene.call("_release_committed_run_state")
	_assert(safety < 100, "%s continuation should be bounded" % label)
	var resumed: Dictionary = _run_scene.call("_committed_run_state") as Dictionary
	_assert(not resumed.has(COMBAT_CONTINUATION_KEY), "%s should consume its continuation cursor" % label)
	_assert(resumed == expected_final_run, "%s should continue to the exact final state without divergence" % label)
	var final_combat: Dictionary = (resumed.get("combat_state", {}) as Dictionary)
	if str(resumed.get("mode", "")) == "combat":
		_assert(_combat_engine.is_player_turn(final_combat), "%s should resume at a playable player activation" % label)
	if resumed == expected_final_run:
		_matrix_rows.append(label)

func _assert_legacy_empty_actor_continuation(saved_run: Dictionary, expected_final_run: Dictionary) -> void:
	ProgressionStore.clear_saved_run()
	_assert(ProgressionStore.save_run_state(saved_run), "Legacy empty-actor transition should seed a production-format save")
	_recreate_run_scene_from_saved(ProgressionStore.load_saved_run())
	_assert(bool(_run_scene.call("_repair_legacy_empty_actor_transition")), "Legacy empty-actor transition should rebuild a deterministic continuation cursor")
	var repaired_save: Dictionary = ProgressionStore.load_saved_run()
	var repaired_combat: Dictionary = (repaired_save.get("combat_state", {}) as Dictionary)
	_assert(str((repaired_combat.get("current_actor", {}) as Dictionary).get("kind", "")) == "transition", "Legacy repair should persist an explicit transition actor")
	_assert(repaired_save.has(COMBAT_CONTINUATION_KEY), "Legacy repair should persist the rebuilt continuation before consuming it")
	var safety: int = 0
	while safety < 100 and bool(_run_scene.call("_consume_next_pending_combat_checkpoint")):
		safety += 1
	_run_scene.call("_release_committed_run_state")
	var resumed: Dictionary = _run_scene.call("_committed_run_state") as Dictionary
	_assert(resumed == expected_final_run, "Legacy empty-actor Continue should reach the exact final state without an extra player activation")
	if resumed == expected_final_run:
		_matrix_rows.append("legacy/empty_actor_transition_resume")

func _recreate_run_scene_from_saved(saved_run: Dictionary) -> void:
	if _run_scene != null:
		_run_scene.free()
	_run_scene = RunScene.new()
	var repaired: Dictionary = _run_engine.repair_loaded_run_state(saved_run)
	_run_scene.set("_progression", ProgressionStore.load_data())
	_run_scene.set("_run_state", repaired)
	_run_scene.set("_combat_state", (repaired.get("combat_state", {}) as Dictionary).duplicate(true))
	_run_scene.set("_victory_carry_processed", false)
	_run_scene.set("_defeat_loss_processed", false)
	_run_scene.call("_sync_progression_from_run")

func _assert_combat_resume(label: String, base_run: Dictionary, combat_state: Dictionary) -> void:
	_run_scene.call("_release_committed_run_state")
	_run_scene.set("_run_state", base_run.duplicate(true))
	_run_scene.set("_combat_state", combat_state.duplicate(true))
	_assert_saved_resume(label)

func _assert_run_resume(label: String, run_state: Dictionary) -> void:
	_run_scene.call("_release_committed_run_state")
	_run_scene.set("_run_state", run_state.duplicate(true))
	_run_scene.set("_combat_state", (run_state.get("combat_state", {}) as Dictionary).duplicate(true))
	_assert_saved_resume(label)

func _assert_saved_resume(label: String) -> void:
	ProgressionStore.clear_saved_run()
	var saved: bool = bool(_run_scene.call("_persist_committed_boundary", label))
	_assert(saved, "%s should write a committed save" % label)
	var expected: Dictionary = (_run_scene.call("_committed_run_state") as Dictionary).duplicate(true)
	var loaded: Dictionary = ProgressionStore.load_saved_run()
	_assert(loaded == expected, "%s should round-trip every authoritative field exactly" % label)
	var expected_resume: Dictionary = _run_engine.repair_loaded_run_state(expected)
	var resumed: Dictionary = _run_engine.repair_loaded_run_state(loaded)
	_assert(resumed == expected_resume, "%s should reconstruct the exact repaired resume state" % label)
	if loaded == expected and resumed == expected_resume:
		_matrix_rows.append(label)

func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)

func _test_cancelled_room_travel() -> void:
	for escape: bool in [false, true]:
		for wait_at: String in ["preparation", "door", "map"]:
			for cancelled: bool in [true, false]:
				await _assert_room_travel_load(escape, wait_at, cancelled)
	_matrix_rows.append("room/travel_load_cancellation_and_live_controls")

func _assert_room_travel_load(escape: bool, wait_at: String, cancelled: bool) -> void:
	var host: Node = load("res://scenes/run_scene.tscn").instantiate()
	host.set_script(CancelledTravelHost)
	host.wait_at = wait_at
	root.add_child(host)
	await process_frame
	host._run_state = _run_engine.create_new_run(TRAVEL_SOURCE_SEED, ProgressionStore.default_data())
	var target: Vector2i = _run_engine.available_moves(host._run_state)[0]
	if escape:
		host._run_state["mode"] = RunEngine.MODE_ESCAPE
		host._run_state["pending_escape"] = {"destination": target, "door_tile": host._door_tile_for_destination(target)}
	var label: String = "%s/%s/%s" % ["escape" if escape else "room", wait_at, "cancelled" if cancelled else "live"]
	var completion: Dictionary = {"done": false, "committed": false}
	_drive_room_travel(host, target, escape, completion)
	_assert(not completion["done"], label + ": travel must reach a real suspension")
	var expected: Dictionary = {}
	var window: Node = host.get_node("MaquetteRoomPreparation")
	var window_generation: int = window.generation
	if cancelled:
		host._load_run_state(_run_engine.create_new_run(TRAVEL_REPLACEMENT_SEED, ProgressionStore.default_data()))
		expected = host._run_state.duplicate(true)
		host.persisted_boundaries.clear()
		host.analytics_reasons.clear()
	for frame: int in range(TRAVEL_WAIT_FRAMES):
		if completion["done"]: break
		await process_frame
	_assert(completion["done"], label + ": continuation must finish or abort promptly")
	if cancelled:
		_assert(host._run_state == expected, label + ": cancelled travel must preserve loaded seed 9999 and its complete state")
		_assert(host.persisted_boundaries.is_empty(), label + ": cancelled travel must not persist its old room")
		_assert(host.analytics_reasons.is_empty(), label + ": cancelled travel must not emit old-room analytics")
		_assert(window.generation == window_generation, label + ": stale finish must not restart preparation in the new generation")
		if escape: _assert(not completion["committed"], label + ": cancelled escape must report false")
	else:
		_assert(host._run_state["seed"] == TRAVEL_SOURCE_SEED and host._run_state["current_room"] == target, label + ": live travel must still commit")
		_assert(host.persisted_boundaries.has("reach_exit_room_move_analytics" if escape else "room_move_analytics"), label + ": live travel must persist its ordinary boundary")
		_assert(host.analytics_reasons.has("reach_exit_room_move" if escape else "room_move"), label + ": live travel must emit its ordinary analytics")
		if escape: _assert(completion["committed"], label + ": live escape must report true")
	host.free()
	await process_frame

func _drive_room_travel(host: Node, target: Vector2i, escape: bool, completion: Dictionary) -> void:
	if escape: completion["committed"] = await host._continue_pending_escape_after_reward()
	else: await host._on_map_view_room_selected(target)
	completion["done"] = true

func _test_cancelled_loading_preparation() -> void:
	var pending: Dictionary = _normal_combat_run()
	pending["mode"] = RunEngine.MODE_PRE_BATTLE
	pending["pre_battle_pending"] = true
	pending["pre_battle_travel_dir"] = Vector2i.ZERO
	pending["combat_state"] = {}
	_assert(ProgressionStore.save_run_state(pending), "Loading cancellation needs a saved room")
	var host: Node = load("res://scenes/run_scene.tscn").instantiate()
	host.set_script(CancelledTravelHost)
	root.add_child(host)
	await process_frame
	host._run_state = _run_engine.create_new_run(TRAVEL_SOURCE_SEED, ProgressionStore.default_data())
	root.set_meta("labyrinth_resume_saved_run", true)
	var observation: Dictionary = {"invalidated": false, "expected": {}}
	await host.get_script().prepare_initial_ui_for(host, _replace_during_preparation.bind(host, observation), _bootstrap_not_started.bind(host))
	_assert(observation["invalidated"], "Loading regression must cross a preparation await")
	_assert(not host.bootstrap_started, "Cancelled loading preparation must not enter the old UI/run bootstrap")
	_assert(host._run_state == observation["expected"], "Cancelled loading preparation must preserve the newly loaded run")
	_assert(host.persisted_boundaries.is_empty() and host.analytics_reasons.is_empty(), "Cancelled loading preparation must not persist or emit analytics")
	root.remove_meta("labyrinth_resume_saved_run")
	host.free()
	await process_frame
	_matrix_rows.append("room/loading_preparation_load_cancellation")

func _replace_during_preparation(host: Node, observation: Dictionary) -> void:
	if not observation["invalidated"]:
		host._load_run_state(_run_engine.create_new_run(TRAVEL_REPLACEMENT_SEED, ProgressionStore.default_data()))
		observation["expected"] = host._run_state.duplicate(true)
		observation["invalidated"] = true
		host.persisted_boundaries.clear()
		host.analytics_reasons.clear()
	await process_frame

func _bootstrap_not_started(host: Node) -> bool:
	return not host.bootstrap_started
