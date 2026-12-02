extends SceneTree

const Analytics = preload("res://scripts/analytics_store.gd")
const Assets = preload("res://scripts/asset_loader.gd")
const Bosses = preload("res://scripts/dragon_boss_library.gd")
const DragonFixture = preload("res://tools/dragon_boss_inspection.gd")
const Fixture = preload("res://tests/helpers/opening_boon_fixture.gd")
const Menu = preload("res://scenes/main_menu.tscn")
const Persistence = preload("res://scripts/run_persistence.gd")
const Run = preload("res://scripts/run_engine.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")

const BASE_SEED: int = 81
const HEARTH := Vector2i(0, 2)
const BANK: int = 20
const EXCHANGE_HELD: int = 80
const STRENGTH_HELD: int = 280
const EXCHANGED_HELD: int = 330
const STRENGTH_COST: int = 40
const INITIAL_SHARDS: int = 3
const CLOUD_BANK: int = 91
const CLOUD_STRENGTH_HELD: int = 400
const CLOUD_REVISION: int = 11
const CLOUD_LEVEL: int = 3
const CLOUD_RANKS := {"reavers_edge": 2}
const UNREADABLE_PROFILE: String = "{unfinished profile"
const HANDOFF_TIMEOUT_MSEC: int = 30000
const TITLE_WARMUP_FRAMES: int = 3
const EXCHANGE: String = "moltshard_exchange"
const STRENGTH: String = "level_up"
const FIRST_DRAGON_DEPTH: int = 4
const LEGACY_PROFILE_SCHEMA: int = 5
const WALLET_EVENT_HP: int = 24
const UNDELIVERED_AWARD: String = "undelivered_moltshard_award_id"
const WALLET_DELIVERED_AWARD: String = "delivered_moltshard_award_id"
const AWARD_SCHEME: String = "moltshard_award_uses_run_id"
const LATER_AWARDS: int = 64
const RELEASE_RUN_ID: String = "emb01_release_run"
const CLONE_A_RUN_ID: String = "emb01_clone_a"
const CLONE_B_RUN_ID: String = "emb01_clone_b"
const TIMING_DRAGON_DEPTH: int = 24
const TIMING_SAMPLES: int = 50
const TIMING_WARMUP: int = 5
const TIMING_FIELD: String = "emb02_timing_sample"
const BANKED_AWARD: String = "emb02_round1_banked:first_boss_moltshard"
const ACK_TEST_SCRIPTS := [
	"res://tests/dragon_wallet_ack_test.gd",
	"res://tests/fixtures/dragon_exchange_run_scene.gd",
	"res://tests/deferred_skill_analytics_test.gd",
]

var _engine := Run.new()
var _profile_path: String
var _run_path: String
var _fixture_count: int = 0
var _checks: int = 0
var _failures: Array[String]

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	OS.set_environment("LABYRINTH_DEMO", "0")
	Settings.set_storage_path("user://emb01_settings.json")
	var settings := Settings.load_settings()
	settings["reduced_motion"] = true
	Settings.save_settings(settings)
	var args := OS.get_cmdline_user_args()
	if args.has("--profile-write-timing"):
		_time_profile_field_write()
	if args.is_empty() or args.has("--emb02-cases"):
		await _check_evicted_release_award()
		await _check_stale_full_profile()
		for other_build: bool in [false, true]:
			_check_unrelated_backup(other_build)
		await _check_selected_backup()
	if args.is_empty() or args.has("--emb02-live-paths"):
		_check_writes_without_live_run()
		await _check_live_replacement()
	if args.is_empty() or args.has("--emb02-round1"):
		await _check_title_replacement_legacy_award()
		await _check_guard_preserves_other_award()
		await _check_field_delivery_preserves_other_award()
	var round3_only: bool = args.has("--round3-cases")
	if args.is_empty() or not ("--emb02-cases" in args or "--emb02-live-paths" in args or "--emb02-round1" in args or "--profile-write-timing" in args):
		await _check_emb01_cases(args, round3_only)
	var steam: Node = root.get_node_or_null("SteamService")
	if steam != null: steam.free()
	Assets._audio_cache.clear()
	for failure: String in _failures: push_error(failure)
	print("EMB01 CHECK %s checks=%d failures=%d" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func _check_emb01_cases(args: PackedStringArray, round3_only: bool) -> void:
	if round3_only or args.is_empty():
		await _check_torn_departure_award()
		await _check_release_reward_replay()
		await _check_release_pending_award()
		await _check_synced_pending_departure()
	if not round3_only and not args.has("--baseline-cases") and not args.has("--round1-cases"):
		await _check_delivered_award_eviction(EXCHANGE)
		await _check_delivered_award_eviction(STRENGTH)
		await _check_cloned_awards()
		await _check_legacy_award()
	if not round3_only and not args.has("--baseline-cases") and not args.has("--round2-cases"):
		await _check_pending_dragon_award(EXCHANGE)
		await _check_pending_dragon_award(STRENGTH)
		await _check_torn(STRENGTH, true)
		for path: String in ACK_TEST_SCRIPTS:
			var script := load(path) as GDScript
			_expect(script != null and script.can_instantiate(), "%s inherits the acknowledgement entry point" % path)
	if not round3_only and not args.has("--round1-cases") and not args.has("--round2-cases"):
		await _check_normal(EXCHANGE)
		await _check_normal(STRENGTH)
		await _check_cloud()
		if not args.has("--baseline-cases"):
			await _check_cloud_strength()
			await _check_torn(EXCHANGE)
			await _check_unreadable(EXCHANGE)
			await _check_unreadable(STRENGTH)
			await _check_embrace()
			await _check_abandonment()

func _fixture(campfire: bool, held: int, level: int = 1, shards: int = INITIAL_SHARDS) -> Dictionary:
	_fixture_count += 1
	_profile_path = "user://emb01_%d.json" % _fixture_count
	_run_path = "user://emb01_%d.save" % _fixture_count
	Store.set_storage_path(_profile_path)
	Store.set_run_storage_path(_run_path)
	Analytics.set_storage_dir("user://emb01_analytics_%d" % _fixture_count)
	var profile: Dictionary = Store.set_embers(Fixture.unlocked_profile(), BANK)
	profile["moltshards"] = shards
	profile["level"] = level
	var run: Dictionary = _engine.set_held_embers(_engine.create_new_run(BASE_SEED, profile, false), held)
	if campfire:
		var room: Dictionary = _engine.room_metadata(run, HEARTH)
		_expect(room.get("type") == "campfire", "skl-01 seed has a real Hearth at the fixture coordinate")
		room["revealed"] = true
		room["visited"] = true
		room["cleared"] = true
		run["rooms"]["%d,%d" % [HEARTH.x, HEARTH.y]] = room
		run["current_room"] = HEARTH
		run["current_room_layout"] = _engine._display_layout_for_room(BASE_SEED, room, Vector2i(1, 0))
		run["mode"] = "campfire"
	_expect(Store.save_data(profile) and Store.save_run_state(run), "profile and real run fixture save")
	return run

func _continue(replace: bool = false) -> Node:
	var menu: Node = current_scene
	if not is_instance_valid(menu):
		menu = Menu.instantiate()
		root.add_child(menu)
		current_scene = menu
		for frame: int in TITLE_WARMUP_FRAMES: await process_frame
	_expect(menu.has_method("_prepare_new_game") and not menu.continue_button.disabled, "the title has a resumable checkpoint")
	if replace:
		menu.start_button.pressed.emit()
		menu.replacement_confirm_button.pressed.emit()
		if is_instance_valid(menu.get("_new_descent_panel")): menu.call("_on_depth_begin", 0)
	else:
		menu.continue_button.pressed.emit()
	var cover: Node = current_scene
	if not _expect(cover != null and cover != menu and cover.has_signal("finished"), "Continue starts the title loading cover"):
		await _dispose(menu)
		return null
	var handoff: Dictionary = {"destination": null}
	cover.finished.connect(func(destination: Node) -> void: handoff["destination"] = destination)
	var deadline: int = Time.get_ticks_msec() + HANDOFF_TIMEOUT_MSEC
	while handoff["destination"] == null and is_instance_valid(cover) and Time.get_ticks_msec() < deadline:
		await process_frame
	var scene: Node = handoff["destination"]
	_expect(is_instance_valid(scene) and scene == current_scene, "Continue installs the real run scene")
	return scene

func _save_and_quit(scene: Node) -> bool:
	scene.call("_open_menu_overlay")
	var button: Button
	for child: Node in (scene.get("_menu_dialog") as Control).find_children("*", "Button", true, false):
		if child.text == "Save and Quit": button = child
	if not _expect(button != null and button.is_visible_in_tree() and not button.disabled, "Save and Quit is available in the real run menu"):
		return false
	button.pressed.emit()
	var deadline: int = Time.get_ticks_msec() + HANDOFF_TIMEOUT_MSEC
	while (not is_instance_valid(current_scene) or not current_scene.has_method("_prepare_new_game")) and Time.get_ticks_msec() < deadline:
		await process_frame
	for frame: int in TITLE_WARMUP_FRAMES: await process_frame
	return _expect(not is_instance_valid(scene) and is_instance_valid(current_scene) and current_scene.has_method("_prepare_new_game"), "Save and Quit returns to the real title")

func _dispose(scene: Node) -> void:
	if not is_instance_valid(scene): return
	if scene.has_method("initial_presentation_revealed"): Persistence.flush(scene)
	if scene == current_scene: current_scene = null
	scene.queue_free()
	await process_frame

func _transact(scene: Node, kind: String) -> void:
	if kind == EXCHANGE:
		await scene.call("_exchange_moltshard_at_entrance")
	else:
		scene.call("_open_level_up_overlay", "campfire")

func _check_normal(kind: String) -> void:
	var is_strength: bool = kind == STRENGTH
	var held: int = STRENGTH_HELD if is_strength else EXCHANGE_HELD
	var expected_held: int = STRENGTH_HELD - STRENGTH_COST if is_strength else EXCHANGED_HELD
	var run := _fixture(is_strength, held)
	var scene := await _continue()
	if scene == null: return
	_expect_balances(scene.get("_run_state"), BANK, held, kind + " before")
	await _transact(scene, kind)
	_expect_balances(scene.get("_run_state"), BANK, expected_held, kind + " after")
	_expect_transaction(run, kind, held, expected_held, 1, {}, int(run["progression"]["progression_revision"]) + 1)
	if is_strength:
		_expect(scene.get("_run_state")["mode"] == "room", "Draw Strength consumes the Hearth choice")
	if await _save_and_quit(scene):
		scene = await _continue()
		if scene == null: return
		_expect_balances(scene.get("_run_state"), BANK, expected_held, kind + " Save and Quit then Continue")
		_expect_transaction(run, kind, held, expected_held, 1, {}, int(run["progression"]["progression_revision"]) + 1)
	await _dispose(scene)

func _check_cloud() -> void:
	var run := _fixture(false, EXCHANGE_HELD)
	var scene := await _continue()
	if scene == null: return
	var cloud := Store.set_embers(Store.load_data(), CLOUD_BANK)
	cloud["level"] = CLOUD_LEVEL
	cloud["skill_ranks"] = CLOUD_RANKS
	cloud["progression_revision"] = CLOUD_REVISION
	cloud["cloud_fixture_marker"] = "keep"
	_expect(Store.save_data(cloud), "install newer cloud profile after reveal")
	await _transact(scene, EXCHANGE)
	_expect_balances(scene.get("_run_state"), CLOUD_BANK, EXCHANGED_HELD, "cloud exchange")
	_expect_transaction(run, EXCHANGE, EXCHANGE_HELD, EXCHANGED_HELD, CLOUD_LEVEL, CLOUD_RANKS, CLOUD_REVISION + 1)
	_expect(Store.load_data().get("cloud_fixture_marker") == "keep", "cloud exchange preserves unrelated profile fields")
	await _dispose(scene)

func _check_cloud_strength() -> void:
	var run := _fixture(true, CLOUD_STRENGTH_HELD)
	var scene := await _continue()
	if scene == null: return
	var cloud := Store.set_embers(Store.load_data(), CLOUD_BANK)
	cloud["level"] = CLOUD_LEVEL
	cloud["skill_ranks"] = CLOUD_RANKS
	cloud["progression_revision"] = CLOUD_REVISION
	_expect(Store.save_data(cloud), "install newer profile with a different Draw Strength cost")
	var disk := FileAccess.get_file_as_bytes(_profile_path)
	var checkpoint := FileAccess.get_file_as_bytes(_run_path)
	await _transact(scene, STRENGTH)
	_expect_balances(scene.get("_run_state"), CLOUD_BANK, CLOUD_STRENGTH_HELD, "cloud Draw Strength stale quote")
	_expect(FileAccess.get_file_as_bytes(_profile_path) == disk and FileAccess.get_file_as_bytes(_run_path) == checkpoint and _wallet_events(STRENGTH).is_empty(), "a changed cloud quote leaves both files and analytics untouched")
	_expect(scene.get("_run_state")["progression"]["level"] == CLOUD_LEVEL and scene.get("_run_state")["mode"] == "campfire", "live Hearth keeps the newer level and refreshes the quote")
	var new_cost: int = Store.next_level_cost(cloud)
	_expect(new_cost != STRENGTH_COST and new_cost <= CLOUD_STRENGTH_HELD, "the new price differs and the fixture can afford it")
	scene.call("_close_card_upgrade_overlay")
	await _transact(scene, STRENGTH)
	_expect_balances(scene.get("_run_state"), CLOUD_BANK, CLOUD_STRENGTH_HELD - new_cost, "cloud Draw Strength refreshed quote")
	_expect_transaction(run, STRENGTH, CLOUD_STRENGTH_HELD, CLOUD_STRENGTH_HELD - new_cost, CLOUD_LEVEL, CLOUD_RANKS, CLOUD_REVISION + 1)
	await _dispose(scene)

func _check_pending_dragon_award(kind: String) -> void:
	var is_strength: bool = kind == STRENGTH
	_fixture(is_strength, STRENGTH_HELD if is_strength else EXCHANGE_HELD, 1, 0)
	var scene := await _continue()
	if scene == null: return
	var at_wallet: Dictionary = scene.get("_run_state").duplicate(true)
	var checkpoint := _resolve_dragon(scene, at_wallet, true)
	var run_id := Store.completion_run_id(at_wallet) if at_wallet.has(AWARD_SCHEME) else Run.legacy_result_id(at_wallet)
	var award_id: String = "%s:first_boss_moltshard" % run_id
	var awarded: Dictionary = checkpoint.get("progression", {})
	_expect(Store.has_moltshard_award(awarded, award_id) and Store.moltshard_count(awarded) == 1 and checkpoint.get(Run.SKILL_STATE_KEY, {}).get("moltshard_awarded", false), "checkpoint holds the first dragon award and its run marker")
	_expect(checkpoint.get(UNDELIVERED_AWARD) == award_id, "failed reward profile write leaves the award explicitly undelivered")
	_expect(not Store.has_moltshard_award(Store.load_data(), award_id) and Store.moltshard_count(Store.load_data()) == 0, "blocked profile writes leave the award absent from disk")
	var before_held: int = _stage_wallet_return(scene, at_wallet, checkpoint)
	var obstruction: String = _run_path + ".tmp"
	if is_strength: _expect(DirAccess.make_dir_absolute(obstruction) == OK, "tear the wallet checkpoint after its award delivery reaches the profile")
	await _transact(scene, kind)
	var expected_held: int = before_held - STRENGTH_COST if is_strength else before_held + Store.MOLT_EXCHANGE_EMBERS
	var expected_shards: int = 1 if is_strength else 0
	_expect_balances(scene.get("_run_state"), BANK, expected_held, kind + " after unpersisted dragon award")
	_check_award(award_id, expected_shards, scene, kind + " commit")
	if is_strength:
		var profile := Store.load_data()
		var torn := Store.load_saved_run()
		var receipt := Store.latest_run_wallet_receipt(profile, Run.legacy_result_id(at_wallet))
		_expect(receipt.get(WALLET_DELIVERED_AWARD) == award_id and torn.get(UNDELIVERED_AWARD) == award_id, "torn wallet receipt confirms delivery while the old checkpoint is still pending")
		profile[Store.MOLTSHARD_AWARD_IDS_KEY] = []
		_expect(not _engine.apply_run_wallet_receipt(torn, profile).has(UNDELIVERED_AWARD), "torn wallet receipt confirms delivery without the capped award ledger")
		_expect(DirAccess.remove_absolute(obstruction) == OK, "restore checkpoint writes before replaying the delivered award")
	else:
		_expect(not Store.load_saved_run().has(UNDELIVERED_AWARD), "wallet commit clears the delivered marker in its checkpoint")
		await _transact(scene, kind)
		_expect_balances(scene.get("_run_state"), BANK, expected_held, "repeat exchange cannot restore a spent dragon award")
		_expect(_wallet_events(kind).size() == 1, "repeat exchange emits no second trade")
	await _dispose(scene)
	scene = await _continue()
	if scene == null: return
	_expect_balances(scene.get("_run_state"), BANK, expected_held, kind + " Continue with dragon award")
	_check_award(award_id, expected_shards, scene, kind + " Continue")
	_expect(not Store.load_saved_run().has(UNDELIVERED_AWARD), "Continue durably acknowledges the delivered award")
	await _dispose(scene)

func _resolve_dragon(scene: Node, at_wallet: Dictionary, block_profile: bool = false) -> Dictionary:
	var encounter := _dragon_encounter(at_wallet, scene.get("_combat_engine"))
	return _finish_dragon(scene, encounter, block_profile)

func _dragon_encounter(run: Dictionary, combat: RefCounted) -> Dictionary:
	var boss_id: String = Bosses.boss_id_for_depth(BASE_SEED, FIRST_DRAGON_DEPTH)
	var before: Dictionary = _engine.create_new_run(BASE_SEED, run["progression"])
	before["analytics"] = run.get("analytics", {})
	if not run.has(AWARD_SCHEME): before.erase(AWARD_SCHEME)
	return DragonFixture.build(_engine, combat, before, {"dragon_id": boss_id, "dragon_depth": FIRST_DRAGON_DEPTH})

func _finish_dragon(scene: Node, encounter: Dictionary, block_profile: bool = false) -> Dictionary:
	var combat: RefCounted = scene.get("_combat_engine")
	var boss_id: String = Bosses.boss_id_for_depth(BASE_SEED, FIRST_DRAGON_DEPTH)
	var board: Dictionary = encounter["combat_state"]
	for index: int in board["enemies"].size():
		var enemy: Dictionary = board["enemies"][index]
		if enemy["type"] == boss_id:
			board = combat._damage_enemy(board, index, int(enemy["hp"]) + 1, true, true)
			break
	var obstruction: String = _profile_path + ".tmp"
	if block_profile:
		_expect(DirAccess.make_dir_absolute(obstruction) == OK, "block both the dragon award and its profile acknowledgement")
	var reward: Dictionary = scene.call("_run_state_for_combat_checkpoint", encounter, board)
	scene.set("_run_state", reward)
	_expect(scene.call("_commit_dragon_reward_continue"), "the production dragon reward acknowledgement saves the run")
	if block_profile:
		_expect(DirAccess.remove_absolute(obstruction) == OK, "restore profile writes before traveling to the wallet choice")
	return Store.load_saved_run()

func _install_synced_profile(profile: Dictionary) -> void:
	var file := FileAccess.open(_profile_path, FileAccess.WRITE)
	if not _expect(file != null, "install the simulated cloud profile outside the local save API"): return
	file.store_string(JSON.stringify(profile))
	file.close()

func _check_torn_departure_award() -> void:
	_fixture(true, STRENGTH_HELD, 1, 0)
	var scene := await _continue()
	if scene == null: return
	var at_wallet: Dictionary = scene.get("_run_state").duplicate(true)
	var checkpoint := _resolve_dragon(scene, at_wallet, true)
	_stage_wallet_return(scene, at_wallet, checkpoint)
	var award: String = checkpoint.get(UNDELIVERED_AWARD, "")
	var obstruction: String = _run_path + ".tmp"
	_expect(DirAccess.make_dir_absolute(obstruction) == OK, "tear Save and Quit after its profile write")
	await scene.call("_on_save_and_quit_pressed")
	var disk := Store.load_data()
	_expect(current_scene == scene and Store.has_moltshard_award(disk, award) and Store.load_saved_run().get(UNDELIVERED_AWARD) == award, "torn departure leaves the delivered award and stale pending marker")
	await _dispose(scene)
	Store._run_writer.discard_pending()
	_expect(DirAccess.remove_absolute(obstruction) == OK, "restore checkpoint writes after losing the interrupted process's queue")
	for index: int in LATER_AWARDS:
		disk = Store.add_moltshard_for_award(disk, "emb01_departure_sync_%d" % index)
	_install_synced_profile(disk)
	scene = await _continue()
	if scene == null: return
	await _transact(scene, STRENGTH)
	print("EMB01 torn departure shards=%d gain_rows=%d" % [Store.moltshard_count(Store.load_data()), _award_events().size()])
	_expect(Store.moltshard_count(Store.load_data()) == LATER_AWARDS + 1 and Store.has_moltshard_award(Store.load_data(), award) and _award_events().size() == 1, "torn departure never regrants after 64 later awards")
	await _dispose(scene)

func _release_fixture() -> Dictionary:
	var run := _fixture(true, STRENGTH_HELD, 1, 0)
	run.erase(AWARD_SCHEME)
	run["analytics"] = {"run_id": RELEASE_RUN_ID}
	return run

func _profile_with_gain(profile: Dictionary, run: Dictionary, award: String) -> Dictionary:
	var awarded := Store.add_moltshard_for_award(profile, award)
	return Store.queue_progression_analytics_event(awarded, "progression_moltshard_gained", "progression_moltshard_gained|" + award,
		run["analytics"], {"source": "first_boss_victory", "amount": 1, "moltshards_before": 0, "moltshards_after": 1})

func _stage_release_award(run: Dictionary, profile: Dictionary) -> String:
	var award := Store.first_boss_moltshard_award_id(run)
	run["progression"] = _profile_with_gain(profile, run, award)
	run[Run.SKILL_STATE_KEY]["moltshard_awarded"] = true
	return award

func _check_evicted_release_award() -> void:
	var run := _release_fixture()
	var profile := Store.load_data()
	var award := _stage_release_award(run, profile)
	_expect(Analytics.new().write_events_durable(Store.progression_analytics_outbox(run["progression"])), "the spent legacy award has a durable gain row")
	for index: int in LATER_AWARDS:
		profile = Store.add_moltshard_for_award(profile, "emb02_later_award_%d" % index)
	_install_synced_profile(profile)
	_expect(Store.save_run_state(run), "save the release checkpoint whose spent award ID was evicted")
	var scene := await _continue()
	if scene == null: return
	await _transact(scene, STRENGTH)
	var disk := Store.load_data()
	_expect(not Store.has_moltshard_award(disk, award) and Store.moltshard_count(disk) == LATER_AWARDS and _award_events().size() == 1,
		"finding 1: Continue and Draw Strength do not regrant an evicted release award")
	await _dispose(scene)

func _check_stale_full_profile() -> void:
	var run := _release_fixture()
	var stale := Store.load_data()
	var award := _stage_release_award(run, stale)
	_expect(Store.save_run_state(run), "save the release checkpoint with the only copy of the award")
	var scene := await _continue()
	if scene == null: return
	_expect(Store.moltshard_count(Store.load_data()) == 1, "Continue delivers the legacy award before the stale save")
	_expect(Store.save_data(stale), "a stale whole-profile writer succeeds")
	var disk := Store.load_data()
	_expect(Store.has_moltshard_award(disk, award) and Store.moltshard_count(disk) == 1,
		"finding 2: a stale whole-profile save preserves both the delivered ID and its shard")
	await _dispose(scene)

func _check_unrelated_backup(other_build: bool) -> void:
	var live := _fixture(true, STRENGTH_HELD, 1, 0)
	var backup := live.duplicate(true)
	backup["analytics"] = {"run_id": "emb02_unrelated_backup"}
	if other_build: backup["build_kind"] = "demo"
	var award := Store.first_boss_moltshard_award_id(backup)
	backup[UNDELIVERED_AWARD] = award
	var progression := _profile_with_gain(Store.load_data(), backup, award)
	backup["progression"] = Store.queue_progression_analytics_event(progression, "combat_ended",
		"combat_ended|emb02_backup_win", backup["analytics"], {"outcome": "victory"})
	_expect(Store._save_run_state_at(_run_path + ".backup", backup), "save unrelated backup with both kinds of receipt")
	_expect(Store.save_profile_fields({TIMING_FIELD: 0}), "a field write without a live run succeeds")
	_expect(Store.clear_saved_run(), "checkpoint cleanup preserves the win receipt")
	var disk := Store.load_data()
	_expect(_profile_has_receipt(disk, "combat_ended|emb02_backup_win"), "cleanup still carries combat win receipts")
	_expect(not Store.has_moltshard_award(disk, award) and Store.moltshard_count(disk) == 0,
		"finding 3: cleanup never credits an unrelated backup (other build = %s)" % other_build)

func _check_selected_backup() -> void:
	var backup := _release_fixture()
	var disk := Store.load_data()
	var award := _stage_release_award(backup, disk)
	disk["progression_revision"] = CLOUD_REVISION
	_install_synced_profile(disk)
	var incompatible := backup.duplicate(true)
	incompatible["build_kind"] = "demo"
	incompatible["progression"] = disk
	_expect(Store.save_run_state(incompatible) and Store._save_run_state_at(_run_path + ".backup", backup),
		"save a demo live checkpoint and a compatible backup holding the legacy award")
	var obstruction: String = _profile_path + ".tmp"
	_expect(DirAccess.make_dir_absolute(obstruction) == OK, "block award delivery through Continue")
	var scene := await _continue()
	_expect(DirAccess.remove_absolute(obstruction) == OK, "restore profile writes after Continue loaded the backup")
	if scene == null: return
	_expect(scene.get("_run_state").get(UNDELIVERED_AWARD) == award, "Continue marks the selected backup's legacy award in memory")
	# Continue promotes its backup. Simulate the incompatible live file being
	# restored by sync before the next profile write from the installed run.
	_expect(Store.save_run_state(incompatible) and Store._save_run_state_at(_run_path + ".backup", backup), "restore the conflicting files after Continue")
	scene.call("_persist_grimoire_progression_from_run")
	disk = Store.load_data()
	_expect(Store.has_moltshard_award(disk, award) and Store.moltshard_count(disk) == 1 and
		_profile_has_receipt(disk, Store.moltshard_gain_key(award)) and not scene.get("_run_state").has(UNDELIVERED_AWARD),
		"finding 4: the next profile field write delivers the award and gain from the selected backup in memory")
	await _dispose(scene)

func _check_writes_without_live_run() -> void:
	var run := _release_fixture()
	var profile := Store.load_data()
	var award := _stage_release_award(run, profile)
	run[UNDELIVERED_AWARD] = award
	_expect(Store.save_run_state(run), "save a marked checkpoint before title-only profile writes")
	_expect(Store.save_profile_fields({TIMING_FIELD: 0}), "standalone field write succeeds")
	_expect(Store.moltshard_count(Store.load_data()) == 0, "standalone field write carries nothing from a marked checkpoint")
	_expect(Store.save_data(profile), "standalone whole-profile write succeeds")
	var disk := Store.load_data()
	_expect(not Store.has_moltshard_award(disk, award) and not _profile_has_receipt(disk, Store.moltshard_gain_key(award)) and Store.moltshard_count(disk) == 0,
		"standalone whole-profile write carries nothing from a marked checkpoint")

func _check_live_replacement() -> void:
	var run := _release_fixture()
	var profile := Store.load_data()
	var award := _stage_release_award(run, profile)
	_expect(Store.save_run_state(run), "save a release checkpoint before replacing it from the live scene")
	var obstruction: String = _profile_path + ".tmp"
	_expect(DirAccess.make_dir_absolute(obstruction) == OK, "block profile repair until after Continue")
	var scene := await _continue()
	_expect(DirAccess.remove_absolute(obstruction) == OK, "restore writes before New Run")
	if scene == null: return
	_expect(scene.get("_run_state").get(UNDELIVERED_AWARD) == award and Store.clear_saved_run(),
		"remove the checkpoint while the live run retains its pending award")
	scene.call("_start_run")
	var installed := Store.load_saved_run()
	_expect(not installed.is_empty() and Store.completion_run_id(installed) != RELEASE_RUN_ID and not installed.has(UNDELIVERED_AWARD),
		"New Run installs a different checkpoint after delivering the departing run's award")
	_check_award(award, 1, scene, "New Run with an in-memory award")
	await _dispose(scene)

func _check_title_replacement_legacy_award() -> void:
	var run := _release_fixture()
	var disk := Store.load_data()
	var award := _stage_release_award(run, disk)
	disk["progression_revision"] = CLOUD_REVISION
	_install_synced_profile(disk)
	_expect(Store.save_run_state(run), "only the release checkpoint has the gain before title New Run")
	var scene := await _continue(true)
	if scene == null: return
	disk = Store.load_data()
	_expect(Store.completion_run_id(Store.load_saved_run()) != RELEASE_RUN_ID, "title New Run replaced the release checkpoint")
	_expect(Store.has_moltshard_award(disk, award) and Store.moltshard_count(disk) == 1 and _award_events().size() == 1,
		"round 1 finding 1: title New Run saves the legacy shard together with its one gain row")
	await _dispose(scene)

func _check_guard_preserves_other_award() -> void:
	var run := _release_fixture()
	var disk := Store.load_data()
	var earlier := _profile_with_gain(disk, run, BANKED_AWARD)
	_expect(Store.save_data(earlier) and Analytics.new().write_events_durable(Store.progression_analytics_outbox(earlier)),
		"the previous award was banked and its gain was appended")
	var award := _stage_release_award(run, Store.acknowledge_progression_analytics_event(earlier, Store.moltshard_gain_key(BANKED_AWARD)))
	for index: int in LATER_AWARDS:
		disk = Store.add_moltshard_for_award(disk, "emb02_round1_synced_%d" % index)
	run["progression"]["progression_revision"] = int(disk["progression_revision"]) + 1
	_install_synced_profile(disk)
	_expect(Store.save_run_state(run), "the newer release checkpoint retains both the banked and current awards")
	var scene := await _continue()
	if scene == null: return
	disk = Store.load_data()
	_expect(Store.has_moltshard_award(disk, BANKED_AWARD) and Store.moltshard_count(disk) == LATER_AWARDS + 1 and
		not Store.has_moltshard_award(disk, award) and not _profile_has_receipt(disk, Store.moltshard_gain_key(award)) and _award_events().size() == 1,
		"round 1 finding 2: the cap guard keeps the earlier banked shard and suppresses only the current legacy award")
	await _dispose(scene)

func _check_field_delivery_preserves_other_award() -> void:
	var run := _release_fixture()
	var older := Store.load_data()
	var banked := Store.add_moltshard_for_award(older, BANKED_AWARD)
	var award := _stage_release_award(run, banked)
	_expect(Store.save_data(banked) and Store.save_run_state(run), "checkpoint keeps a banked shard and a pending award")
	var obstruction: String = _profile_path + ".tmp"
	_expect(DirAccess.make_dir_absolute(obstruction) == OK, "block profile repair through Continue")
	var scene := await _continue()
	_expect(DirAccess.remove_absolute(obstruction) == OK, "restore writes before the Grimoire field save")
	if scene == null: return
	_install_synced_profile(older)
	scene.call("_persist_grimoire_progression_from_run")
	var checkpoint: Dictionary = Store.load_saved_run().get("progression", {})
	_expect(Store.has_moltshard_award(checkpoint, BANKED_AWARD) and Store.has_moltshard_award(checkpoint, award) and Store.moltshard_count(checkpoint) == 2,
		"round 1 finding 3: the checkpoint following a field-write acknowledgement keeps both shards")
	if await _save_and_quit(scene):
		var disk := Store.load_data()
		_expect(Store.has_moltshard_award(disk, BANKED_AWARD) and Store.has_moltshard_award(disk, award) and Store.moltshard_count(disk) == 2 and _award_events().size() == 1,
			"round 1 finding 3: Save and Quit preserves both shards and one gain for the pending award")
	await _dispose(current_scene)

func _profile_has_receipt(profile: Dictionary, key: String) -> bool:
	return Store.progression_analytics_outbox(profile).any(func(entry: Dictionary) -> bool: return entry["idempotency_key"] == key)

func _time_profile_field_write() -> void:
	var run := _fixture(false, STRENGTH_HELD, 1, 0)
	run = _engine.create_new_run(BASE_SEED, run["progression"])
	var combat := preload("res://scripts/combat_engine.gd").new()
	var late := DragonFixture.build(_engine, combat, run, {"dragon_id": Bosses.SHADOW_BOSS_ID, "dragon_depth": TIMING_DRAGON_DEPTH})
	if not _expect(Store.save_run_state(late), "save the late-run fixture before measuring writes"): return
	var checkpoint_bytes := FileAccess.get_size(_run_path)
	var samples: Array[int]
	for index: int in range(-TIMING_WARMUP, TIMING_SAMPLES):
		var started := Time.get_ticks_usec()
		var saved := Store.save_profile_fields({TIMING_FIELD: index})
		var elapsed := Time.get_ticks_usec() - started
		if not _expect(saved, "profile timing sample %d writes durably" % index): return
		if index >= 0: samples.append(elapsed)
	samples.sort()
	var median := (samples[TIMING_SAMPLES / 2 - 1] + samples[TIMING_SAMPLES / 2]) / 2.0
	var p95 := samples[ceili(TIMING_SAMPLES * 0.95) - 1]
	print("EMB02 PROFILE WRITE checkpoint_bytes=%d samples=%d median_ms=%.3f p95_ms=%.3f" %
		[checkpoint_bytes, TIMING_SAMPLES, median / 1000.0, p95 / 1000.0])

func _check_release_reward_replay() -> void:
	var run := _release_fixture()
	var combat := preload("res://scripts/combat_engine.gd").new()
	var fight := _dragon_encounter(run, combat)
	var award := "%s:first_boss_moltshard" % Run.legacy_result_id(run)
	_expect(Store.save_data(_profile_with_gain(Store.load_data(), run, award)) and Store.save_run_state(fight), "release reward wrote its legacy award before its fight checkpoint")
	var scene := await _continue()
	if scene == null: return
	_finish_dragon(scene, scene.get("_run_state"))
	print("EMB01 release reward replay shards=%d gain_rows=%d" % [Store.moltshard_count(Store.load_data()), _award_events().size()])
	_expect(Store.moltshard_count(Store.load_data()) == 1 and _award_events().size() == 1, "release combat replay with a saved random id deduplicates the legacy grant and event")
	await _dispose(scene)

func _check_release_pending_award() -> void:
	var run := _release_fixture()
	var award := "%s:first_boss_moltshard" % Run.legacy_result_id(run)
	run["progression"] = _profile_with_gain(Store.load_data(), run, award)
	run[Run.SKILL_STATE_KEY]["moltshard_awarded"] = true
	_expect(Store.save_run_state(run), "unmarked release checkpoint owns the only copy of its award")
	var obstruction: String = _profile_path + ".tmp"
	_expect(DirAccess.make_dir_absolute(obstruction) == OK, "block release profile repair through Continue")
	var scene := await _continue()
	_expect(DirAccess.remove_absolute(obstruction) == OK, "restore the profile before Draw Strength")
	if scene == null: return
	await _transact(scene, STRENGTH)
	print("EMB01 release pending wallet shards=%d gain_rows=%d" % [Store.moltshard_count(Store.load_data()), _award_events().size()])
	_check_award(award, 1, scene, "release pending wallet")
	await _dispose(scene)

func _check_synced_pending_departure() -> void:
	var run := _release_fixture()
	var disk := Store.load_data()
	var award := "%s:first_boss_moltshard" % Run.legacy_result_id(run)
	run["progression"] = _profile_with_gain(disk, run, award)
	run[Run.SKILL_STATE_KEY]["moltshard_awarded"] = true
	run[UNDELIVERED_AWARD] = award
	_expect(Store.save_run_state(run), "checkpoint the only pending shard and gain event")
	disk["progression_revision"] = CLOUD_REVISION
	_install_synced_profile(disk)
	var obstruction: String = _profile_path + ".tmp"
	_expect(DirAccess.make_dir_absolute(obstruction) == OK, "block repair of the synced profile until departure")
	var scene := await _continue()
	_expect(DirAccess.remove_absolute(obstruction) == OK, "restore profile writes for Save and Quit")
	if scene == null: return
	if not await _save_and_quit(scene):
		await _dispose(scene)
		return
	_expect(Store.moltshard_count(Store.load_data()) == 1 and not Store.load_saved_run().has(UNDELIVERED_AWARD), "Save and Quit delivers the pending award over newer disk progression")
	scene = await _continue()
	if scene == null: return
	scene.call("_on_abandon_run_pressed")
	for frame: int in TITLE_WARMUP_FRAMES: await process_frame
	print("EMB01 synced departure then Abandon shards=%d gain_rows=%d" % [Store.moltshard_count(Store.load_data()), _award_events().size()])
	_expect(not Store.has_saved_run() and Store.has_moltshard_award(Store.load_data(), award) and Store.moltshard_count(Store.load_data()) == 1 and _award_events().size() == 1, "Abandon retains the saved award and one gain row")
	await _dispose(current_scene)

func _stage_wallet_return(scene: Node, at_wallet: Dictionary, checkpoint: Dictionary) -> int:
	# Stage the return trip while retaining the reward checkpoint's progression.
	at_wallet["progression"] = checkpoint["progression"]
	at_wallet[Run.SKILL_STATE_KEY] = checkpoint.get(Run.SKILL_STATE_KEY, {})
	if checkpoint.has(UNDELIVERED_AWARD): at_wallet[UNDELIVERED_AWARD] = checkpoint[UNDELIVERED_AWARD]
	var before_held: int = _engine.held_embers(checkpoint)
	at_wallet = _engine.set_held_embers(at_wallet, before_held)
	scene.set("_run_state", at_wallet)
	_expect(Store.save_run_state(at_wallet), "checkpoint the return trip without rewriting the profile")
	return before_held

func _check_delivered_award_eviction(kind: String) -> void:
	var is_strength: bool = kind == STRENGTH
	_fixture(is_strength, STRENGTH_HELD if is_strength else EXCHANGE_HELD, 1, 0)
	var scene := await _continue()
	if scene == null: return
	var at_wallet: Dictionary = scene.get("_run_state").duplicate(true)
	var checkpoint := _resolve_dragon(scene, at_wallet)
	var disk := Store.load_data()
	var awards: Array = disk[Store.MOLTSHARD_AWARD_IDS_KEY]
	if not _expect(awards.size() == 1 and Store.moltshard_count(disk) == 1 and not checkpoint.has(UNDELIVERED_AWARD), "successful reward delivers one shard and clears the checkpoint marker"):
		await _dispose(scene)
		return
	var award_id: String = awards[0]
	var before_held: int = _stage_wallet_return(scene, at_wallet, checkpoint)
	for index: int in LATER_AWARDS:
		disk = Store.add_moltshard_for_award(disk, "emb01_synced_award_%d" % index)
	_expect(Store.has_moltshard_award(disk, award_id) and Store.save_data(disk), "later awards on the synced profile retain the delivered id")
	var expected_shards: int = Store.moltshard_count(disk) - (0 if is_strength else 1)
	await _transact(scene, kind)
	var expected_held: int = before_held - STRENGTH_COST if is_strength else before_held + Store.MOLT_EXCHANGE_EMBERS
	_expect_balances(scene.get("_run_state"), BANK, expected_held, kind + " after award eviction")
	disk = Store.load_data()
	print("EMB01 %s after award eviction shards=%d expected=%d" % [kind, Store.moltshard_count(disk), expected_shards])
	_expect(Store.moltshard_count(disk) == expected_shards and Store.has_moltshard_award(disk, award_id), "%s never regrants the delivered award" % kind)
	_expect(_award_events().size() == 1, "%s emits no second award analytics row after eviction" % kind)
	await _dispose(scene)

func _check_cloned_awards() -> void:
	var clone := _fixture(true, STRENGTH_HELD, 1, 0)
	clone["analytics"] = {"run_id": CLONE_A_RUN_ID}
	_expect(Store.save_run_state(clone), "save clone A with its own run id")
	var scene := await _continue()
	if scene == null: return
	var at_wallet: Dictionary = scene.get("_run_state").duplicate(true)
	var disk_before_award := Store.load_data()
	_resolve_dragon(scene, at_wallet)
	var disk_with_a := Store.load_data()
	_expect(Store.moltshard_count(disk_with_a) == 1, "clone A delivered its award before B")
	await _dispose(scene)
	clone["analytics"] = {"run_id": CLONE_B_RUN_ID}
	_install_synced_profile(disk_before_award)
	_expect(Store.save_run_state(clone), "boot clone B from the same profile, seed and counter")
	scene = await _continue()
	if scene == null: return
	at_wallet = scene.get("_run_state").duplicate(true)
	var checkpoint := _resolve_dragon(scene, at_wallet, true)
	_stage_wallet_return(scene, at_wallet, checkpoint)
	_install_synced_profile(disk_with_a)
	await _transact(scene, STRENGTH)
	var disk := Store.load_data()
	print("EMB01 cloned awards shards=%d rows=%d" % [Store.moltshard_count(disk), _award_events().size()])
	_expect(Store.moltshard_count(disk) == 2 and Store.moltshard_count(scene.get("_run_state")["progression"]) == 2, "both cloned runs earn their own shard")
	for run_id: String in [CLONE_A_RUN_ID, CLONE_B_RUN_ID]:
		_expect(Store.has_moltshard_award(disk, "%s:first_boss_moltshard" % run_id), "%s owns a distinct award id" % run_id)
	_expect(_award_events().size() == 2, "both cloned awards have their own analytics row")
	await _dispose(scene)

func _check_legacy_award() -> void:
	var run := _fixture(true, STRENGTH_HELD, 1, 0)
	run.erase(AWARD_SCHEME)
	var award_id: String = "%s:first_boss_moltshard" % Run.legacy_result_id(run)
	var profile := Store.add_moltshard_for_award(Store.load_data(), award_id)
	run["progression"] = profile
	run[Run.SKILL_STATE_KEY]["moltshard_awarded"] = true
	# The profile write won, but the wallet checkpoint has not confirmed it yet.
	run[UNDELIVERED_AWARD] = award_id
	_expect(Store.completion_run_id(run).is_empty() and Store.save_data(profile) and Store.save_run_state(run), "legacy checkpoint has no saved unique id and its old award is already on disk")
	var scene := await _continue()
	if scene == null: return
	var at_wallet: Dictionary = scene.get("_run_state").duplicate(true)
	var checkpoint := _resolve_dragon(scene, at_wallet)
	_expect(Store.moltshard_count(checkpoint["progression"]) == 1, "an analytics id minted on Continue does not replace the legacy award identity")
	_stage_wallet_return(scene, at_wallet, checkpoint)
	await _transact(scene, STRENGTH)
	var disk := Store.load_data()
	_expect(Store.moltshard_count(disk) == 1 and Store.has_moltshard_award(disk, award_id), "legacy award still deduplicates after Continue mints an analytics id")
	_expect(not Store.load_saved_run().has(UNDELIVERED_AWARD) and _wallet_events(STRENGTH).size() == 1, "legacy pending marker clears with a durable wallet result")
	await _dispose(scene)

func _award_events() -> Array[Dictionary]:
	return Analytics.load_all_events().filter(func(event: Dictionary) -> bool: return event.get("event_type") == "progression_moltshard_gained")

func _check_award(award_id: String, shards: int, scene: Node, label: String) -> void:
	var disk := Store.load_data()
	var active: Dictionary = scene.get("_run_state")["progression"]
	_expect(Store.moltshard_count(disk) == shards and Store.moltshard_count(active) == shards, "%s retains the exact shard count on disk and in the run" % label)
	_expect(disk[Store.MOLTSHARD_AWARD_IDS_KEY].count(award_id) == 1 and active[Store.MOLTSHARD_AWARD_IDS_KEY].count(award_id) == 1, "%s absorbs the first-dragon receipt exactly once" % label)
	var award_key: String = "progression_moltshard_gained|" + award_id
	var events := Analytics.load_all_events().filter(func(event: Dictionary) -> bool: return event.get("idempotency_key") == award_key)
	_expect(events.size() == 1, "%s keeps exactly one award analytics row" % label)

func _check_torn(kind: String, legacy_profile: bool = false) -> void:
	var is_strength: bool = kind == STRENGTH
	var held: int = STRENGTH_HELD if is_strength else EXCHANGE_HELD
	var expected_held: int = STRENGTH_HELD - STRENGTH_COST if is_strength else EXCHANGED_HELD
	var run := _fixture(is_strength, held)
	var scene := await _continue()
	if scene == null: return
	if legacy_profile:
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_profile_path))
		raw["progression_schema"] = LEGACY_PROFILE_SCHEMA
		var file := FileAccess.open(_profile_path, FileAccess.WRITE)
		if not _expect(file != null, "install pre-schema-6 profile after Continue"):
			await _dispose(scene)
			return
		file.store_string(JSON.stringify(raw))
		file.close()
	var original: PackedByteArray = FileAccess.get_file_as_bytes(_run_path)
	var obstruction: String = ProjectSettings.globalize_path(_run_path + ".tmp")
	if not _expect(DirAccess.make_dir_absolute(obstruction) == OK, "obstruct the run write after the profile receipt"):
		await _dispose(scene)
		return
	var analytics_dir: String = Analytics.storage_dir()
	var blocked_dir: String = analytics_dir.path_join("blocked")
	if is_strength:
		var blocker := FileAccess.open(blocked_dir, FileAccess.WRITE)
		if _expect(blocker != null, "obstruct analytics delivery for torn Draw Strength"):
			blocker.close()
			Analytics.set_storage_dir(blocked_dir)
	await _transact(scene, kind)
	await _dispose(scene)
	_expect(FileAccess.get_file_as_bytes(_run_path) == original, "torn %s leaves the prior checkpoint byte-for-byte" % kind)
	_expect_balances(Store.load_saved_run(), BANK, held, kind + " torn checkpoint")
	if is_strength:
		var disk := Store.load_data()
		var receipt := Store.latest_run_wallet_receipt(disk, Run.legacy_result_id(run))
		var outbox := Store.progression_analytics_outbox(disk)
		_expect(outbox.size() == 1 and outbox[0]["payload"].get("transaction_id") == receipt.get("id") and receipt.get("balance") == expected_held, "the durable profile contains both the wallet receipt and its undelivered event")
		if legacy_profile:
			var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_profile_path))
			var events: Array = raw.get(Store.PROGRESSION_ANALYTICS_OUTBOX_KEY, [])
			_expect(events.size() == 1 and events[0]["context"]["player_hp"] == WALLET_EVENT_HP, "the raw wallet receipt records 24 HP before any reload")
		_expect(DirAccess.remove_absolute(blocked_dir) == OK, "restore the obstructed analytics directory")
		Analytics.set_storage_dir(analytics_dir)
	else:
		_expect_transaction(run, kind, held, expected_held, 1, {}, int(run["progression"]["progression_revision"]) + 1)
	_expect(DirAccess.remove_absolute(obstruction) == OK, "restore checkpoint writes")
	for attempt: int in [1, 2]:
		scene = await _continue()
		if scene == null: return
		var resumed: Dictionary = scene.get("_run_state")
		_expect_balances(resumed, BANK, expected_held, "%s torn Continue %d" % [kind, attempt])
		_expect(int(resumed.get("wallet_transaction_sequence", 0)) == 1 and resumed["mode"] == "room", "Continue applies the receipt and consumes the transaction once")
		_expect_transaction(run, kind, held, expected_held, 1, {}, int(run["progression"]["progression_revision"]) + 1)
		if legacy_profile:
			var events := _wallet_events(kind)
			var hp: int = int(events[0]["player_hp"]) if events.size() == 1 else -1
			print("EMB01 legacy wallet Continue %d event_hp=%d" % [attempt, hp])
			_expect(hp == WALLET_EVENT_HP, "Continue appends the recorded 24 HP without a second unit conversion")
		if not await _save_and_quit(scene):
			await _dispose(scene)
			return
	await _dispose(current_scene)

func _check_unreadable(kind: String) -> void:
	var is_strength: bool = kind == STRENGTH
	var held: int = STRENGTH_HELD if is_strength else EXCHANGE_HELD
	_fixture(is_strength, held)
	var scene := await _continue()
	if scene == null: return
	var backup: String = _profile_path + ".backup"
	_expect(not FileAccess.file_exists(backup) or DirAccess.remove_absolute(backup) == OK, "remove any readable profile backup")
	var file := FileAccess.open(_profile_path, FileAccess.WRITE)
	if not _expect(file != null, "install unreadable cloud profile fixture"):
		await _dispose(scene)
		return
	file.store_string(UNREADABLE_PROFILE)
	file.close()
	var checkpoint := FileAccess.get_file_as_bytes(_run_path)
	await _transact(scene, kind)
	var active: Dictionary = scene.get("_run_state")
	_expect(FileAccess.get_file_as_string(_profile_path) == UNREADABLE_PROFILE and FileAccess.get_file_as_bytes(_run_path) == checkpoint, "%s changes neither file when the profile cannot be read" % kind)
	_expect(_engine.held_embers(active) == held and int(active.get("wallet_transaction_sequence", 0)) == 0 and _wallet_events(kind).is_empty(), "%s changes neither active wallet nor transaction log on failure" % kind)
	await process_frame
	var failures := Analytics.load_all_events().filter(func(event: Dictionary) -> bool: return event.get("event_type") == "save_failed")
	_expect(failures.size() == 1 and failures[0]["payload"].get("kind") == "profile", "%s reports the rejected profile write" % kind)
	await _dispose(scene)

func _check_embrace() -> void:
	_fixture(true, EXCHANGED_HELD)
	var scene := await _continue()
	if scene == null: return
	_expect_balances(scene.get("_run_state"), BANK, EXCHANGED_HELD, "before Embrace")
	scene.call("_on_campfire_embrace_pressed")
	print("EMB01 Embrace bank=%d mode=%s" % [Store.load_data()["embers"], scene.get("_run_state")["mode"]])
	_expect(Store.load_data()["embers"] == EXCHANGED_HELD and scene.get("_run_state")["mode"] == "embrace", "Embrace banks the held total and settles the run")
	var settled := FileAccess.get_file_as_bytes(_profile_path)
	scene.call("_on_campfire_embrace_pressed")
	_expect(FileAccess.get_file_as_bytes(_profile_path) == settled and not Store.has_saved_run(), "repeat Embrace cannot bank again or reopen the run")
	await _dispose(scene)

func _check_abandonment() -> void:
	_fixture(false, EXCHANGE_HELD)
	var scene := await _continue()
	if scene == null: return
	await _transact(scene, EXCHANGE)
	scene.call("_on_abandon_run_pressed")
	for frame: int in TITLE_WARMUP_FRAMES: await process_frame
	var disk := Store.load_data()
	_expect(disk["embers"] == 0 and Store.recovery_marker(disk).get("amount") == EXCHANGED_HELD and not Store.has_saved_run(), "abandonment clears the wallet and records the exchanged held Embers for recovery")
	await _dispose(current_scene)

func _expect_balances(state: Dictionary, bank: int, held: int, label: String) -> void:
	var disk := Store.load_data()
	var actual: int = _engine.held_embers(state)
	print("EMB01 %s held=%d bank=%d level=%d ranks=%s rev=%d" % [label, actual, disk["embers"], disk["level"], disk["skill_ranks"], disk["progression_revision"]])
	_expect(int(disk["embers"]) == bank and actual == held, "%s expected held=%d bank=%d" % [label, held, bank])

func _expect_transaction(run: Dictionary, kind: String, before: int, after: int, level: int, ranks: Dictionary, revision: int) -> void:
	var disk := Store.load_data()
	var is_strength: bool = kind == STRENGTH
	var shard_count: int = INITIAL_SHARDS if is_strength else INITIAL_SHARDS - 1
	var expected_level: int = level + 1 if is_strength else level
	_expect(int(disk["level"]) == expected_level and disk["skill_ranks"] == ranks and int(disk["moltshards"]) == shard_count and int(disk["progression_revision"]) == revision, "%s changes only its permanent progression fields" % kind)
	_expect(Store.unspent_skill_points(disk) == expected_level - 1 - ranks.values().reduce(func(total: int, rank: int) -> int: return total + rank, 0), "%s preserves spent points and grants the intended free point count" % kind)
	var receipt := Store.latest_run_wallet_receipt(disk, Run.legacy_result_id(run))
	_expect(int(receipt.get("balance", -1)) == after and int(receipt.get("sequence", 0)) == 1 and int(receipt.get("revision", -1)) == revision, "%s receipt records held balance, sequence and revision" % kind)
	_expect(Store.progression_analytics_outbox(disk).is_empty(), "%s analytics outbox is acknowledged" % kind)
	var events := _wallet_events(kind)
	if _expect(events.size() == 1, "%s analytics event is durable exactly once" % kind):
		var payload: Dictionary = events[0]["payload"]
		_expect(payload.get("held_embers_before") == before and payload.get("held_embers_after") == after and payload.get("transaction_id") == receipt.get("id"), "%s analytics uses the held balance and receipt identity" % kind)
		if is_strength:
			_expect(payload.get("cost") == before - after and payload.get("level_before") == level and payload.get("level_after") == expected_level, "Draw Strength logs its existing cost and level delta")

func _wallet_events(kind: String) -> Array[Dictionary]:
	return Analytics.load_all_events().filter(func(event: Dictionary) -> bool: return event.get("event_type") == "progression_%s" % kind)

func _expect(ok: bool, message: String) -> bool:
	_checks += 1
	if not ok: _failures.append(message)
	return ok
