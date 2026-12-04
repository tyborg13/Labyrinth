extends RefCounted

const Store = preload("res://scripts/progression_store.gd")
const Rules = preload("res://scripts/achievement_rules.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Run = preload("res://scripts/run_engine.gd")
const RunSceneScript = preload("res://scripts/run_scene.gd")
const PROFILE_PATH := "user://ach01a_save.json"
const CHECKPOINT_PATH := "user://ach01a_save.checkpoint"
const EARLIER_UTC := "2025-01-02T03:04:05Z"
const LATER_UTC := "2026-02-03T04:05:06Z"
const FIXTURE_LEVEL := 9
const HISTORY_ROWS := 20000
const WITHDRAWAL_SEED := 75101
const WITHDRAWAL_EMBERS := 37

class WithdrawalHost extends RunSceneScript:
	func _refresh_choice_result_ui() -> void:
		pass

static func run(check: Callable, tree: SceneTree, args: PackedStringArray) -> void:
	Store.set_storage_path(PROFILE_PATH)
	Store.set_run_storage_path(CHECKPOINT_PATH)
	var profile := Store.default_data()
	profile["level"] = FIXTURE_LEVEL
	check.call(Store.save_data(profile), "initial wallet profile")
	var commit: Dictionary = {}
	var passthrough := func(_before: Dictionary, after: Dictionary) -> Dictionary: return after
	var derive := Store.run_wallet_profile_fields.bind("ach01a-wallet", 1, "level_up", "proof", Store.next_level_cost(profile), Store.next_level_cost(profile), "", passthrough, commit)
	check.call(Store.save_profile_fields({}, "", derive), "actual wallet profile field commit")
	var earned := Rules.ledger(Store.load_data())
	var timestamp := str(earned.get("ACH_LEVEL_10", ""))
	var utc_format := RegEx.create_from_string("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}Z$")
	check.call(utc_format.search(timestamp) != null, "round-trip UTC timestamp")
	var checkpoint_profile := Store.take_heirloom(Store.leave_heirloom(profile, "duelist_rapier"), "duelist_rapier")
	check.call(Store.save_run_state({"progression": checkpoint_profile}), "run-first event checkpoint")
	check.call(Rules.ledger(Store.load_data()).has("ACH_HEIRLOOM"), "checkpoint event is already in the standalone profile")
	var synced := profile.duplicate(true)
	synced[Rules.LEDGER_KEY] = {"ACH_LEVEL_10": EARLIER_UTC, "ACH_ESCAPE": LATER_UTC}
	Store.merge_synced_profile(synced, Store.load_data(), {})
	check.call(Store.save_data(synced), "synced profile merge")
	check.call(Store.save_data(profile), "stale whole-profile save")
	var result := Rules.ledger(Store.load_data())
	var expected := {"ACH_LEVEL_10": EARLIER_UTC, "ACH_ESCAPE": LATER_UTC, "ACH_HEIRLOOM": Rules.ledger(checkpoint_profile)["ACH_HEIRLOOM"]}
	check.call(result == expected, "save/load/merge keep the union and earliest UTC")
	check.call(Store.save_profile_fields({Rules.LEDGER_KEY: {"ACH_LEVEL_10": LATER_UTC}}), "stale field ledger save")
	check.call(Rules.ledger(Store.load_data()) == expected, "field write never removes or postpones earned achievements")
	var backup := Store.load_data()
	await tree.process_frame
	check.call(Analytics.flush_pending_events(), "settle queued award receipts before corrupting the fixture")
	write_raw(PROFILE_PATH + ".backup", backup)
	var damaged := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	damaged.store_string("{")
	damaged.close()
	var recovered := Rules.ledger(Store.load_data()) == expected
	check.call(recovered, "profile backup preserves all ledger entries")
	print("SAVE ledger UTC=%s union=%d earliest=%s checkpoint_carry=%s backup=%s" % [utc_format.search(timestamp) != null, result.size(), result.get("ACH_LEVEL_10"), result.has("ACH_HEIRLOOM"), recovered])
	await tree.process_frame
	var live_rows := Analytics.load_all_events().filter(func(row: Dictionary) -> bool:
		return row.get("event_type") == Rules.EVENT_TYPE and row["payload"] == {"api_name": "ACH_HEIRLOOM", "retroactive": false})
	check.call(live_rows.size() == 1, "live achievement analytics appends exactly once")
	print("ANALYTICS live_heirloom_rows=%d" % live_rows.size())
	if args.size() != 1:
		check.call(false, "pass the production-format patch-14 progression.json as the only argument")
		return
	_patch14(check, args[0])
	await tree.process_frame
	check.call(Analytics.flush_pending_events(), "settle patch-14 receipts")
	_recovered_copies(check)
	_withdrawal(check)
	await _analytics_replay(check, tree)

static func write_raw(path: String, profile: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(profile, "\t"))
	file.close()

static func _patch14(check: Callable, source_path: String) -> void:
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source_path))
	check.call(not source.has(Rules.MIGRATED_KEY) and source.has("skill_ids"), "source uses patch-14 profile schema")
	var path := "user://ach01a_patch14.json"
	write_raw(path, source)
	Store.set_storage_path(path)
	var expected := Store.normalized_data(source)
	var loaded := Store.load_data()
	var disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var achievements := Rules.ledger(loaded)
	var marker := bool(loaded.get(Rules.MIGRATED_KEY, false))
	var untouched := _without_achievements(disk) == _without_achievements(source) and _without_achievements(loaded) == expected
	check.call(marker and achievements.has("ACH_ESCAPE") and untouched, "patch-14 migration adds only achievement fields and receipts")
	check.call(Store.load_data() == loaded, "patch-14 migration persists once")
	print("SAVE patch14 marker=%s earned=%d unrelated_fields_unchanged=%s" % [marker, achievements.size(), untouched])

static func _without_achievements(profile: Dictionary) -> Dictionary:
	var stripped := profile.duplicate()
	stripped.erase(Rules.LEDGER_KEY)
	stripped.erase(Rules.MIGRATED_KEY)
	stripped.erase(Rules.RECEIPTS_KEY)
	stripped.erase(Rules.LOGGED_KEY)
	return stripped

static func _recovered_copies(check: Callable) -> void:
	var path := "user://ach01a_profile_copies.json"
	Store.set_storage_path(path)
	var live := Store.default_data()
	live[Rules.LEDGER_KEY] = {"ACH_ESCAPE": LATER_UTC}
	var backup := Store.default_data()
	backup[Rules.LEDGER_KEY] = {"ACH_ESCAPE": EARLIER_UTC, "ACH_GRAFT": LATER_UTC}
	write_raw(path, live)
	write_raw(path + ".backup", backup)
	check.call(Store.save_profile_fields({"embers": 7}), "an unrelated field save can rotate both readable copies")
	var expected: Dictionary = backup[Rules.LEDGER_KEY]
	var disk := Store.load_data()
	check.call(Rules.ledger(disk) == expected and disk["embers"] == 7, "backup entries and the earliest timestamps survive rotation")
	print("PROFILE COPIES union=%d earliest=%s" % [Rules.ledger(disk).size(), Rules.ledger(disk).get("ACH_ESCAPE")])

	write_raw(path, {})
	backup.erase(Rules.MIGRATED_KEY)
	backup["level"] = 10
	write_raw(path + ".backup", backup)
	disk = Store.load_data()
	expected = expected.duplicate()
	expected["ACH_LEVEL_10"] = Rules.ledger(disk).get("ACH_LEVEL_10")
	check.call(disk["level"] == 10 and expected["ACH_LEVEL_10"] != null and disk[Rules.MIGRATED_KEY], "the chosen backup supplies level evidence")
	check.call(Rules.ledger(disk) == expected and Rules.ledger(Store._read_existing_profile(path)) == expected, "the migrated backup union is durable")
	print("PROFILE EMPTY LIVE level=%d level_award=%s union=%d" % [disk["level"], Rules.ledger(disk).has("ACH_LEVEL_10"), Rules.ledger(disk).size()])

static func _withdrawal(check: Callable) -> void:
	var path := "user://ach01a_withdrawal.json"
	Store.set_storage_path(path)
	Store.set_run_storage_path("user://ach01a_withdrawal.save")
	var profile := Store.default_data()
	profile[Store.CHRONICLE_TOTALS_KEY]["runs"] = 9
	var engine := Run.new()
	var state := engine.set_held_embers(engine.create_new_run(WITHDRAWAL_SEED, profile), WITHDRAWAL_EMBERS)
	state["mode"] = "campfire"
	check.call(Store.save_data(profile) and Store.save_run_state(state), "write the nine-descent Ember Hearth fixture")
	var host := WithdrawalHost.new()
	host.set("_run_state", state)
	host.set("_progression", profile)
	var blocked := ProjectSettings.globalize_path(path + ".tmp")
	check.call(DirAccess.make_dir_absolute(blocked) == OK, "block the profile write after the checkpoint")
	host._on_campfire_embrace_pressed()
	var failed := Store.load_data()
	check.call(Rules.ledger(failed) == Rules.ledger(profile) and Store.chronicle_totals(failed)["runs"] == 9, "failed settlement cannot award descent ten")
	check.call(Store.load_saved_run().get("mode") == "campfire", "failed settlement restores the campfire checkpoint")
	print("WITHDRAWAL failed descents=%d award=%s" % [Store.chronicle_totals(failed)["runs"], Rules.ledger(failed).has("ACH_DESCENTS_10")])
	check.call(DirAccess.remove_absolute(blocked) == OK, "unblock the profile retry")
	host._on_campfire_embrace_pressed()
	var settled := Store.load_data()
	check.call(Store.chronicle_totals(settled)["runs"] == 10 and Rules.ledger(settled).has("ACH_DESCENTS_10"), "successful settlement writes the count and the award")
	print("WITHDRAWAL settled descents=%d award=%s" % [Store.chronicle_totals(settled)["runs"], Rules.ledger(settled).has("ACH_DESCENTS_10")])
	host.free()

static func _analytics_replay(check: Callable, tree: SceneTree) -> void:
	# Let the separate, deliberately failed withdrawal write its diagnostic
	# before counting reads in the achievement-only fixture.
	await tree.process_frame
	var original := Analytics.storage_dir()
	Analytics.set_storage_dir("user://ach01a_history_proof")
	var directory := ProjectSettings.globalize_path(Analytics.storage_dir())
	DirAccess.make_dir_recursive_absolute(directory)
	var history := FileAccess.open(directory.path_join("events-2025-01-01.jsonl"), FileAccess.WRITE)
	for index: int in range(HISTORY_ROWS):
		history.store_line(JSON.stringify({"event_id": "old-%d" % index, "event_type": "run_started"}))
	history.close()
	var path := "user://ach01a_history_profile.json"
	Store.set_storage_path(path)
	var profile := Store.take_heirloom(Store.leave_heirloom(Store.default_data(), "duelist_rapier"), "duelist_rapier")
	Analytics._history_opens_for_test = 0
	check.call(Store.save_data(profile), "commit one new award on a profile with a large JSONL history")
	await tree.process_frame
	check.call(Analytics.flush_pending_events(), "await the deferred award append")
	var reads := Analytics._history_opens_for_test
	Analytics._history_opens_for_test = -1
	var rows := _achievement_rows()
	check.call(reads == 0 and rows == 1, "a committed award writes one row without reading analytics history")
	print("ANALYTICS history_rows=%d history_opens=%d award_rows=%d" % [HISTORY_ROWS, reads, rows])
	check.call(Store.load_data().get(Rules.LOGGED_KEY, {}).get("ACH_HEIRLOOM", false), "logged flag follows the durable append")

	Analytics.set_storage_dir("user://ach01a_crash_replay")
	path = "user://ach01a_crash_profile.json"
	Store.set_storage_path(path)
	# Raw persistence reproduces the process stopping immediately after the ledger
	# commit, before the deferred notification can run.
	write_raw(path, profile)
	Store.replay_achievement_analytics(Store.load_data(), {})
	check.call(Analytics.flush_pending_events() and _achievement_rows() == 1, "launch replays a commit with no append")
	check.call(Store.load_data()[Rules.LOGGED_KEY].has("ACH_HEIRLOOM"), "launch acknowledges the replay")
	write_raw(path, profile)
	Store.replay_achievement_analytics(Store.load_data(), {})
	check.call(Analytics.flush_pending_events() and _achievement_rows() == 1, "a crash after the append also replays exactly once")
	print("ANALYTICS crash_replay_rows=%d acknowledged=%s" % [_achievement_rows(), Store.load_data()[Rules.LOGGED_KEY].get("ACH_HEIRLOOM", false)])
	Analytics.set_storage_dir(original)

static func _achievement_rows() -> int:
	return Analytics.load_all_events().filter(func(row: Dictionary) -> bool:
		return row.get("event_type") == Rules.EVENT_TYPE).size()
