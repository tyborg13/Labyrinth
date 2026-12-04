extends RefCounted

const Store = preload("res://scripts/progression_store.gd")
const Rules = preload("res://scripts/achievement_rules.gd")
const SteamScript = preload("res://scripts/steam_service.gd")
const FakeStats = preload("res://tests/suites/steam_service_suite.gd").FakeSteam
const PROOF_UTC := "2026-12-02T10:00:00Z"
const PROFILE_PATH := "user://ach01a_steam_profile.json"
const QUEUE_PATH := "user://ach01a_steam_stats.json"
const SECOND_USEC := 1000000
const RETRY_WINDOW_SECONDS := 60

class SteamStub extends FakeStats:
	var unlocked := {"ACH_ESCAPE": true}
	var set_calls: Array[String]
	var get_calls: int = 0

	func getAchievement(api_name: String) -> Dictionary:
		get_calls += 1
		return {"ret": true, "achieved": unlocked.has(api_name)}

	func setAchievement(api_name: String) -> bool:
		set_calls.append(api_name)
		unlocked[api_name] = true
		return true

class TimedService extends SteamScript:
	var now_usec: int = 0
	var ledger_reads: int = 0

	func _store_clock_usec() -> int:
		return now_usec

	func _load_achievement_ledger() -> Dictionary:
		ledger_reads += 1
		return super._load_achievement_ledger()

	func advance(seconds: int) -> void:
		now_usec += seconds * SECOND_USEC
		_process(float(seconds))

static func run(check: Callable, tree: SceneTree) -> void:
	Store.set_storage_path(PROFILE_PATH)
	var profile := Store.default_data()
	profile[Rules.LEDGER_KEY] = {"ACH_ESCAPE": PROOF_UTC, "ACH_LEVEL_10": PROOF_UTC, "ACH_MASTERY": PROOF_UTC}
	check.call(Store.save_data(profile), "Steam ledger fixture saves")
	var steam := SteamStub.new()
	steam.auto_complete_stats_request = false
	var service := tree.root.get_node("SteamService")
	service._set_stats_queue_path_for_test(QUEUE_PATH)
	service._initialize_with_steam_for_test(steam, {"status": 0})
	service._sync_achievements()
	check.call(steam.get_calls == 0 and steam.set_calls.is_empty(), "Steam must wait for current stats callback")
	steam.user_stats_received.emit(steam.app_id, 1, steam.steam_id.to_int())
	check.call(steam.set_calls == ["ACH_LEVEL_10", "ACH_MASTERY"] and steam.store_calls == 1, "first Steam batch skips already unlocked")
	print("STEAM initial_batch set=%d store=%d already_unlocked_skipped=%s" % [steam.set_calls.size(), steam.store_calls, not steam.set_calls.has("ACH_ESCAPE")])
	steam.user_stats_stored.emit(steam.app_id, 1)
	service._sync_achievements()
	check.call(steam.set_calls.size() == 2 and steam.store_calls == 1, "Steam second sync is idempotent")
	print("STEAM repeated_sync new_set=%d new_store=%d" % [steam.set_calls.size() - 2, steam.store_calls - 1])

	profile[Rules.LEDGER_KEY]["ACH_GRAFT"] = PROOF_UTC
	steam.logged_on = false
	service._refresh_user_info()
	check.call(Store.save_data(profile), "Steam ledger grows")
	await tree.process_frame
	check.call(service._achievement_sync_requested, "a successful ledger growth commit requests a new Steam sync")
	service._sync_achievements()
	var unchanged: bool = Rules.ledger(Store.load_data()) == profile[Rules.LEDGER_KEY]
	check.call(steam.set_calls.size() == 2 and steam.store_calls == 1 and unchanged, "unavailable Steam leaves ledger unchanged")
	print("STEAM unavailable new_set=%d new_store=%d ledger_unchanged=%s" % [steam.set_calls.size() - 2, steam.store_calls - 1, unchanged])
	steam.logged_on = true
	service._refresh_user_info()
	service._last_store_usec = service._store_clock_usec() - SteamScript.MIN_STORE_INTERVAL_USEC
	service._sync_achievements()
	check.call(steam.set_calls.back() == "ACH_GRAFT" and steam.set_calls.size() == 3 and steam.store_calls == 2, "growing ledger sends one new batch")
	print("STEAM ledger_growth new_set=%d new_store=%d" % [steam.set_calls.size() - 2, steam.store_calls - 1])
	steam.user_stats_stored.emit(steam.app_id, 2)
	service._last_store_usec = service._store_clock_usec() - SteamScript.MIN_STORE_INTERVAL_USEC
	service._sync_achievements()
	check.call(steam.set_calls.size() == 3 and steam.store_calls == 3, "retry stores the volatile batch without setting it again")
	steam.user_stats_stored.emit(steam.app_id, 1)
	print("STEAM retry new_set=%d new_store=%d" % [steam.set_calls.size() - 3, steam.store_calls - 2])

	OS.set_environment("LABYRINTH_DEMO", "1")
	var before := steam.get_calls
	var demo_service := SteamScript.new()
	demo_service._set_stats_queue_path_for_test(QUEUE_PATH)
	demo_service._initialize_with_steam_for_test(steam, {"status": 0})
	steam.user_stats_received.emit(steam.app_id, 1, steam.steam_id.to_int())
	check.call(steam.get_calls == before and steam.set_calls.size() == 3, "demo never queries or sets Steam achievements")
	print("STEAM demo achievement_queries=%d" % [steam.get_calls - before])
	OS.unset_environment("LABYRINTH_DEMO")
	demo_service.free()
	service._steam = null
	service._initialized = false
	steam.free()
	await tree.process_frame
	_missing_callback(check)
	_rejected_stores(check)

static func _new_retry_fixture(label: String) -> Dictionary:
	Store.set_storage_path("user://ach01a_steam_%s.json" % label)
	var profile := Store.default_data()
	profile[Rules.LEDGER_KEY] = {"ACH_LEVEL_10": PROOF_UTC}
	Store.save_data(profile)
	var steam := SteamStub.new()
	steam.auto_complete_stats_request = false
	var service := TimedService.new()
	service._set_stats_queue_path_for_test("user://ach01a_stats_%s.json" % label)
	service._initialize_with_steam_for_test(steam, {"status": 0})
	return {"steam": steam, "service": service, "profile": profile}

static func _missing_callback(check: Callable) -> void:
	var fixture := _new_retry_fixture("timeout")
	var steam: SteamStub = fixture["steam"]
	var service: TimedService = fixture["service"]
	var stat := "perf_v1_linux_steamdeck_frame_samples"
	service.accumulate_int_stats({stat: 7})
	steam.user_stats_received.emit(steam.app_id, 1, steam.steam_id.to_int())
	check.call(steam.store_calls == 1 and service._stats_store_in_flight, "first store accepted without a callback")
	fixture["profile"][Rules.LEDGER_KEY]["ACH_HEIRLOOM"] = PROOF_UTC
	check.call(Store.save_data(fixture["profile"]), "second award survives while the first store is in flight")
	service.request_achievement_sync()
	service.advance(29)
	check.call(service._stats_store_in_flight and steam.store_calls == 1, "store stays in flight before 30 seconds")
	service.advance(1)
	var timed_out: bool = not service._stats_store_in_flight and service.last_stats_status().get("reason") == "store_callback_timeout"
	check.call(timed_out and service.pending_stat_targets_for_test().has(stat), "at 30 seconds both queues become retryable")
	service.advance(30)
	check.call(steam.store_calls == 2 and steam.set_calls.has("ACH_HEIRLOOM") and steam.stats.get(stat) == 7, "the next allowed store contains the second achievement and the retained stat")
	steam.user_stats_stored.emit(steam.app_id, 1)
	check.call(service.pending_stat_targets_for_test().is_empty(), "retry callback confirms stats too")
	print("STEAM missing_callback clears_at_30s=%s second_award=%s stores=%d" % [timed_out, steam.set_calls.has("ACH_HEIRLOOM"), steam.store_calls])
	service.free()
	steam.free()

static func _rejected_stores(check: Callable) -> void:
	var fixture := _new_retry_fixture("rejection")
	var steam: SteamStub = fixture["steam"]
	var service: TimedService = fixture["service"]
	steam.store_succeeds = false
	steam.user_stats_received.emit(steam.app_id, 1, steam.steam_id.to_int())
	fixture["profile"][Rules.LEDGER_KEY]["ACH_GRAFT"] = PROOF_UTC
	check.call(Store.save_data(fixture["profile"]), "queue a second achievement during rejection")
	service.request_achievement_sync()
	for _tick: int in range(RETRY_WINDOW_SECONDS): service.advance(1)
	var stores := steam.store_calls
	var reads := service.ledger_reads
	check.call(stores == 2 and reads == 2, "each rejected attempt reads the ledger once, at most twice in 60 seconds")
	steam.store_succeeds = true
	service.advance(RETRY_WINDOW_SECONDS)
	check.call(steam.store_calls == 3 and service._stats_store_in_flight and steam.set_calls == ["ACH_LEVEL_10", "ACH_GRAFT"], "the next accepted store submits both pending achievements")
	steam.user_stats_stored.emit(steam.app_id, 1)
	print("STEAM rejected_60s stores=%d ledger_reads=%d next_store_accepted=%s" % [stores, reads, service.last_stats_status().get("ok", false)])
	service.free()
	steam.free()
