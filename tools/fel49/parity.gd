extends RefCounted
## Drives the same RunScene notice sources on both trees. The driver advances
## one 20 Hz frame at a time, including the release SceneTreeTimer.

const Notifications = preload("res://scripts/run_notification_queue.gd")
const Library = preload("res://scripts/grimoire_library.gd")
const Transition = preload("res://scripts/section_transition.gd")
const Sections = preload("res://tests/suites/section_transition_suite.gd")
const Store = preload("res://scripts/progression_store.gd")
const GEAR_NOTICE: String = "Unclaimed gear crumbles into dust."
const NEW_ROOM_NOTICE: String = "Added Spark Dart to your deck."
const WARD: String = "equipment:ward_kite"
const CRAWLER: String = "enemy:crawler"
const SECOND_ENTRY: String = "enemy:wick_shade"
const SLOW_FADE: float = 0.1
const HALF_SECOND: float = 0.5
const QUIET_WINDOW: float = 3.5
const COVERED_WAIT: float = 4.0
const GEAR_SETTLE_MSEC: int = 5000
const REWARD_NOTICE: String = "Found Cracked Lantern."

var _d: SceneTree
var _samples: Array[Dictionary]
var _tick: int = 0
var _gear_resolved: bool = false
var _requests_valid: bool = true

func _init(driver: SceneTree) -> void:
	_d = driver

func run() -> void:
	await _gear_victory()
	await _idle_block()
	await _opening_block()
	await _room_change()
	await _travel(false)
	await _continue_fight()
	await _debug_boss()
	await _travel(true)
	await _death()
	await _merge()
	await _dragon_reward(false)
	await _dragon_reward(true)

func _start(state: Dictionary) -> bool:
	_samples.clear()
	_tick = 0
	_requests_valid = true
	return await _d._boot(state)

func _request(ids: Array) -> void:
	# The release control knows the entries already. In release, appending a
	# discovery before trimming history can evict an ordinary line and change
	# queue identity, so deleting strings from its output cannot recover it.
	var added: Array = _d._scene.call("_unlock_grimoire_entries", ids)
	var expected_count: int = 0 if _d._baseline else ids.size()
	if added.size() != expected_count:
		print("FEL49 FIXTURE expected %d additions from %s, got %s" % [expected_count, ids, added])
		_requests_valid = false

func _sample(at: String = "") -> void:
	var visible: bool = _d._scene.log_overlay.is_visible_in_tree()
	var alpha: float = _d._opacity() if visible else 0.0
	var text: String = _d._text() if alpha > 0.0 else ""
	var section: Node = _d._scene.get("_section_transition")
	var cover: float = 0.0
	if is_instance_valid(section):
		for field: String in ["_black", "_arrival_shade"]:
			var layer: ColorRect = section.get(field)
			if is_instance_valid(layer) and layer.is_visible_in_tree():
				cover = 1.0 - (1.0 - cover) * (1.0 - layer.color.a * layer.modulate.a * layer.self_modulate.a)
	_samples.append({"t": _tick, "at": at, "text": text, "alpha": snappedf(alpha, 0.0001), "cover": snappedf(cover, 0.0001)})

func _step(seconds: float, section: Node = null) -> void:
	for step: int in range(roundi(seconds * _d.FPS)):
		await _d._advance(_d.TICK)
		if is_instance_valid(section) and section.active: section.advance(_d.TICK)
		_tick += 1
		_sample()

func _done(name: String, ready: bool = true) -> void:
	print("FEL49 TRACE " + JSON.stringify({"scenario": name, "ready": ready and _requests_valid, "samples": _samples}))
	_d._failed = _d._failed or not ready or not _requests_valid

func _gear_victory() -> void:
	const NAME: String = "gear_victory"
	var loot: Array = [{"id": "fel49_missed", "kind": "equipment", "equipment_id": "ward_kite", "pos": _d.WALK}]
	if not await _start(_d._battle([WARD, SECOND_ENTRY], loot)):
		_done(NAME, false)
		return
	_request([WARD])
	await _step(1.0)
	_request([SECOND_ENTRY])
	var won: Dictionary = _d._scene._combat_state.duplicate(true)
	for enemy: Dictionary in won["enemies"]: enemy["hp"] = 0
	_resolve_gear(won)
	_sample("gear resolution requests its notice")
	await _step(QUIET_WINDOW + QUIET_WINDOW)
	var deadline: int = Time.get_ticks_msec() + GEAR_SETTLE_MSEC
	while not _gear_resolved and Time.get_ticks_msec() < deadline: await _d.process_frame
	_done(NAME, _gear_resolved)

func _resolve_gear(won: Dictionary) -> void:
	await _d._scene.call("_animate_missed_equipment_resolution", won)
	_gear_resolved = true

func _idle_block() -> void:
	const NAME: String = "idle_block"
	if not await _start(_d._battle([WARD])):
		_done(NAME, false)
		return
	_request([WARD])
	await _step(HALF_SECOND)
	var played: bool = await _d._play("brace")
	_sample("idle Block committed")
	await _step(QUIET_WINDOW)
	_done(NAME, played and _d._scene.call("_log_text").contains("Gained 6 Block."))

func _opening_block() -> void:
	const NAME: String = "opening_block"
	var state: Dictionary = _d._pre_battle([WARD])
	if not await _start(state):
		_done(NAME, false)
		return
	var owner := Node.new()
	_d._scene.add_child(owner)
	Notifications.hold(_d._scene, owner)
	await _d._scene.call("_on_pre_battle_start_pressed")
	Notifications.release(_d._scene, owner)
	owner.queue_free()
	_sample("opening history released from the modal")
	_request([WARD])
	await _step(HALF_SECOND)
	# Use the same RunScene card commit and refresh as the idle Block case.
	var played: bool = await _d._play("brace")
	_sample("Block committed during the opening")
	await _step(QUIET_WINDOW * 3.0)
	_done(NAME, played)

func _room_change() -> void:
	const NAME: String = "room_notice_change"
	var state: Dictionary = _d._base_run(_d.SEED, [WARD])
	state["notice"] = GEAR_NOTICE
	if not await _start(state):
		_done(NAME, false)
		return
	_sample("live room notice")
	_request([WARD])
	await _step(1.0)
	_d._scene._run_state["notice"] = NEW_ROOM_NOTICE
	_d._scene.call("_refresh_ui")
	_sample("room notice changed")
	await _step(QUIET_WINDOW)
	_done(NAME)

func _travel(cancelled: bool) -> void:
	var name: String = "cancelled_fade" if cancelled else "slow_reveal"
	if not await _start(_d._battle([WARD])):
		_done(name, false)
		return
	_request([WARD])
	if not cancelled: await _step(HALF_SECOND)
	var scene: Node = _d._scene
	var transition: RefCounted = scene._room_entry
	var slide: Tween = scene._board_centering_tween
	if slide != null and slide.is_valid(): slide.kill()
	transition.cover(scene)
	_sample("room cover")
	await _step(COVERED_WAIT)
	scene.call("_reveal_room_entry", scene._encounter_preparation_generation, true)
	var tween: Tween = transition.get("_tween")
	var faded: bool = transition.phase == "room_in" and tween != null
	if faded: tween.set_speed_scale(SLOW_FADE)
	await _step(HALF_SECOND)
	if cancelled:
		transition.cancel()
		_sample("cancel room fade")
	await _step(QUIET_WINDOW + QUIET_WINDOW)
	_done(name, faded and scene._run_state.get("mode") == "combat")

func _continue_fight() -> void:
	const NAME: String = "continue_entered"
	_samples.clear()
	_tick = 0
	_requests_valid = true
	if not await _d._boot(_d._battle([CRAWLER]), true):
		_done(NAME, false)
		return
	_sample("combat checkpoint installed under loading cover")
	await _step(HALF_SECOND)
	_d._scene.process_mode = Node.PROCESS_MODE_INHERIT
	_sample("release loading cover")
	await _step(QUIET_WINDOW)
	var known: bool = CRAWLER in _d._scene._run_state[Library.UNLOCKED_KEY]
	var unread: bool = CRAWLER in _d._scene._run_state[Library.UNREAD_KEY]
	_done(NAME, known and unread == (not _d._baseline) and _d._scene.call("_log_text").contains("Entered Notice Proof."))

func _debug_boss() -> void:
	const NAME: String = "debug_boss"
	var state: Dictionary = _d._engine.create_debug_boss_run(_d._base_run()["progression"])
	var id: String = "enemy:%s" % state["combat_state"]["enemies"][0]["type"]
	if not _d._baseline: _d._forget(state, [id])
	var profile: Dictionary = _d._base_run(_d.SEED, [id])
	if not await _start(profile):
		_done(NAME, false)
		return
	# The stock debug factory seeds the encountered entries as known. Install
	# its real snapshot with one missing receipt through the debug load path.
	_d._scene.call("_load_run_state", state)
	await _d.process_frame
	_d._scene.call("_close_dialogue")
	await _d.process_frame
	_d._scene.call("_close_large_map")
	await _d.process_frame
	_sample("debug boss installed")
	await _step(QUIET_WINDOW * 2.0)
	var unread: bool = id in _d._scene._run_state[Library.UNREAD_KEY]
	_done(NAME, unread == (not _d._baseline) and _d._scene._run_state.get("debug_boss_run", false) and id in _d._scene._run_state[Library.UNLOCKED_KEY])

func _death() -> void:
	const NAME: String = "death_before_slot"
	if not await _start(_d._battle([WARD])):
		_done(NAME, false)
		return
	var scene: Node = _d._scene
	scene.call("_show_combat_log_message", GEAR_NOTICE)
	_request([WARD])
	_sample("discovery waiting behind an explicit notice")
	await _step(HALF_SECOND)
	scene._run_state["mode"] = "defeat"
	# Activate the actual terminal recap surface. The fixture bypasses death
	# VFX and settlement, which are unrelated to whether the layer retires work.
	scene._run_end_recap.show()
	_sample("death recap visible")
	await _step(QUIET_WINDOW)
	scene._run_end_recap.hide()
	await _step(HALF_SECOND)
	var unread: bool = _d._baseline or WARD in scene._run_state[Library.UNREAD_KEY]
	_done(NAME, unread)

func _merge() -> void:
	const NAME: String = "waiting_merge"
	if not await _start(_d._battle([WARD, SECOND_ENTRY])):
		_done(NAME, false)
		return
	_d._scene.call("_show_combat_log_message", GEAR_NOTICE)
	_request([WARD])
	await _step(HALF_SECOND)
	_request([SECOND_ENTRY])
	_sample("second discovery received")
	await _step(QUIET_WINDOW + QUIET_WINDOW)
	_done(NAME)

func _dragon_reward(fail_save: bool) -> void:
	var name: String = "destination_save_failure" if fail_save else "dragon_reward_continue"
	var state: Dictionary = Sections.fixture()
	var profile: Dictionary = _d._base_run(_d.SEED, _d.ROOM_DISCOVERIES)["progression"]
	for field: String in [Library.UNLOCKED_KEY, Library.UNREAD_KEY]:
		state[field] = profile[field].duplicate()
		state["progression"][field] = profile[field].duplicate()
	state["notice"] = REWARD_NOTICE
	var source_room: Vector2i = state["current_room"]
	if not await _start(state):
		_done(name, false)
		return
	_request(_d.ROOM_DISCOVERIES)
	_sample("entries received on the cleared dragon reward")
	var scene: Node = _d._scene
	var button: Button = scene.find_child("DragonRewardContinue", true, false) as Button
	if button == null:
		_done(name, false)
		return
	button.pressed.emit()
	var section: Node = scene.get("_section_transition")
	if not is_instance_valid(section):
		_done(name, false)
		return
	section.set_process(false)
	_sample("Continue starts the section cover")
	var claimed: Dictionary = Store.load_saved_run()
	if claimed.get("current_room") != source_room or not claimed.has(Transition.CLAIMED_REWARD_KEY):
		_done(name, false)
		return
	var blocked: String = ProjectSettings.globalize_path(_d.RUN_PATH + ".tmp")
	if fail_save and DirAccess.make_dir_absolute(blocked) != OK:
		_done(name, false)
		return
	await _step(QUIET_WINDOW, section)
	# The store flushes pending writes on read. Verify the rejected boundary
	# while the failure is still in place, before teardown unblocks disk I/O.
	var saved_room: Variant = Store.load_saved_run().get("current_room")
	var blocker_removed: bool = not fail_save or DirAccess.remove_absolute(blocked) == OK
	var current_room: Vector2i = scene._run_state["current_room"]
	var reached: bool = current_room == saved_room and (saved_room == source_room) == fail_save
	var retry_visible: bool = _d._visible() and _d._text() == Transition.SAVE_FAILURE_NOTICE
	var finished: bool = not is_instance_valid(scene.get("_section_transition"))
	var ready: bool = blocker_removed and reached and retry_visible == fail_save and finished
	if not ready:
		print("FEL49 FIXTURE %s source=%s current=%s saved=%s retry_visible=%s finished=%s blocker_removed=%s" % [name, source_room, current_room, saved_room, retry_visible, finished, blocker_removed])
	_done(name, ready)
