extends RefCounted

const Cases = preload("res://tools/fel71/cases.gd")
const Round2 = preload("res://tools/fel71/round2_cases.gd")
const Progression = preload("res://scripts/progression_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const QUEUE: String = "pending_combat_checkpoints"
const BLOCKED_PATH: String = "user://fel71_round3_blocked_profile"
const EARNED_EMBERS: int = 8
const WAIT_MSEC: int = 8000
const REPLACEMENT_SEED: int = 86
const LABELS := ["frostbite_retry", "frostbite_last_door_retry", "reward_reveal_reset",
	"lethal_card_reset", "burst_cleanup_reset", "final_pose_draw", "continue_consumes_queue"]

class RunProbe extends "res://scripts/run_scene.gd":
	var fail_first_finish: bool = false
	var initial_finish_mode: String = ""
	var first_write_failed: bool = false
	var hold_burst_feedback: bool = false
	var burst_feedback_paused: bool = false
	var stale_render: bool = false
	var watched_generation: int = -1
	var watch_saves: bool = false
	var writes: Array[String]

	func _persist_run_state_snapshot(state: Dictionary, hold_for_animation: bool, boundary: String) -> Dictionary:
		if watch_saves: writes.append(boundary)
		if not fail_first_finish or boundary != "player_activation_finished":
			return super._persist_run_state_snapshot(state, hold_for_animation, boundary)
		fail_first_finish = false
		initial_finish_mode = str(state["mode"])
		Progression.set_storage_path(BLOCKED_PATH)
		if initial_finish_mode == "room":
			# Last Door produces a room checkpoint and has no profile write.
			Progression.set_run_storage_path(BLOCKED_PATH)
		var result: Dictionary = super._persist_run_state_snapshot(state, hold_for_animation, boundary)
		if initial_finish_mode == "room": Progression.set_run_storage_path(Round2.RUN_PATH)
		Progression.set_storage_path(Round2.PROFILE_PATH)
		first_write_failed = not result.get("saved", true)
		return result

	func _animate_enemy_loss_feedback_between_states(
		before: Dictionary, after: Dictionary, element: String = "none", overlap_with_next_action: bool = false
	) -> void:
		if hold_burst_feedback:
			hold_burst_feedback = false
			burst_feedback_paused = true
			await get_tree().process_frame
			return
		await super._animate_enemy_loss_feedback_between_states(before, after, element, overlap_with_next_action)

	func _render_board_state(state: Dictionary, presentation: Dictionary, stable: bool = false) -> void:
		if watched_generation == _run_load_generation and int(state.get("player", {}).get("hp", 1)) <= 0:
			stale_render = true
		super._render_board_state(state, presentation, stable)

static func run(probe: SceneTree, label: String) -> bool:
	Progression.clear_saved_run()
	Progression.save_data(Progression.default_data())
	var scene: Node = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	scene.set_script(RunProbe)
	probe.root.add_child(scene)
	probe.current_scene = scene
	await probe.process_frame
	var ok: bool = false
	match label:
		"frostbite_retry", "frostbite_last_door_retry":
			ok = await _frostbite_retry(probe, scene, label == "frostbite_last_door_retry")
		"reward_reveal_reset": ok = await _reward_reveal_reset(probe, scene)
		"lethal_card_reset": ok = await _lethal_card_reset(probe, scene)
		"burst_cleanup_reset": ok = await _burst_cleanup_reset(probe, scene)
		"final_pose_draw": ok = await _final_pose_draw(probe, scene)
		"continue_consumes_queue": ok = await _continue_consumes_queue(probe, scene)
	print("FEL71 %s %s" % [label, "PASS" if ok else "FAIL"])
	await probe._release(scene)
	return ok

static func _frostbite_retry(probe: SceneTree, scene: Node, last_door: bool) -> bool:
	var fixture: Dictionary = Cases.build("room_frostbite")
	fixture["state"]["room_embers"] = EARNED_EMBERS
	if last_door: fixture["label"] = "last_door"
	Cases.install(scene, fixture)
	await probe.process_frame
	await probe.process_frame
	scene._run_state = scene._run_engine.set_held_embers(scene._run_state, Round2.HELD_EMBERS)
	var run_id: String = Progression.completion_run_id(scene._run_state)
	var blocker: String = ProjectSettings.globalize_path(BLOCKED_PATH)
	if DirAccess.make_dir_recursive_absolute(blocker) != OK: return false
	scene.fail_first_finish = true
	await scene._on_pass_turn_pressed()
	Progression.flush_pending_run_saves()
	DirAccess.remove_absolute(blocker)
	var recap: Control = scene._run_end_recap
	var profile: Dictionary = Progression.load_data()
	var loss: int = int(recap.recap_model().get("ember_amount", 0))
	var marker: int = int(Progression.recovery_marker(profile).get("amount", 0))
	var completed: bool = Progression.completion_run_id(scene._run_state) == run_id and Progression.has_completed_run(profile, scene._run_state)
	var mode: String = str(scene._run_state.get("mode"))
	scene._refresh_ui()
	var once: bool = Progression.load_data() == profile
	print("ROUND3 FROSTBITE last_door=%s first=%s failed=%s mode=%s loss=%d recovery=%d completed=%s once=%s" % [
		last_door, scene.initial_finish_mode, scene.first_write_failed, mode, loss, marker, completed, once])
	if last_door:
		return scene.first_write_failed and scene.initial_finish_mode == "room" and mode == "room" \
			and scene._run_state["current_room"] == Cases.RETREAT_ROOM and int(scene._run_state["player_hp"]) > 0 \
			and not recap.visible and loss == 0 and marker == 0 and not completed and once
	var expected: int = Round2.HELD_EMBERS + EARNED_EMBERS
	return scene.first_write_failed and scene.initial_finish_mode == "defeat" and mode == "defeat" \
		and recap.visible and loss == expected and marker == expected and completed and once

static func _replacement_combat(scene: Node) -> Dictionary:
	var fixture: Dictionary = Cases.build("melee")
	var run: Dictionary = scene._run_engine.create_new_run(REPLACEMENT_SEED, Progression.default_data())
	run["mode"] = "combat"
	run["current_room"] = Cases.ENEMY_ROOM
	run["current_room_layout"] = fixture["layout"]
	run["combat_state"] = fixture["state"]
	run["player_hp"] = fixture["hp"]
	return run

static func _reward(scene: Node, seed: int) -> Dictionary:
	var run: Dictionary = _replacement_combat(scene)
	run["seed"] = seed
	var battle: Dictionary = run["combat_state"].duplicate(true)
	for enemy: Dictionary in battle["enemies"]: enemy["hp"] = 0
	var reward: Dictionary = scene._run_engine.finish_combat(run, battle)
	reward["pending_reward"]["intro_pending"] = true
	return reward

static func _reveal(scene: Node, done: Dictionary) -> void:
	await scene._play_loaded_reward_intro()
	done["finished"] = true

static func _reward_reveal_reset(probe: SceneTree, scene: Node) -> bool:
	Cases.install(scene, Cases.build("melee"), true)
	scene._load_run_state(_reward(scene, REPLACEMENT_SEED - 1))
	var done: Dictionary = {"finished": false}
	_reveal(scene, done)
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	while not scene._frame_sliced_ui_refresh_active and not done["finished"] and Time.get_ticks_msec() < deadline:
		await probe.process_frame
	if not scene._frame_sliced_ui_refresh_active: return false
	scene._load_run_state(_reward(scene, REPLACEMENT_SEED))
	scene._reward_intro_in_progress = true
	scene._animation_lock = true
	if not Progression.save_run_state(scene._run_state): return false
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(Round2.RUN_PATH)
	scene.watch_saves = true
	while not done["finished"] and Time.get_ticks_msec() < deadline: await probe.process_frame
	Progression.flush_pending_run_saves()
	var pending: bool = scene._reward_intro_pending()
	var locked: bool = scene._animation_lock
	var same_save: bool = FileAccess.get_file_as_bytes(Round2.RUN_PATH) == bytes
	print("ROUND3 REWARD finished=%s pending=%s locked=%s same_save=%s writes=%s" % [
		done["finished"], pending, locked, same_save, scene.writes])
	return done["finished"] and pending and locked and same_save and scene.writes.is_empty()

static func _lethal_card_reset(probe: SceneTree, scene: Node) -> bool:
	Analytics.set_storage_dir("user://fel71_round3_card_analytics")
	Analytics.clear_storage()
	var fixture: Dictionary = Cases.build("health_cost")
	Cases.install(scene, fixture)
	await probe.process_frame
	await probe.process_frame
	Cases.start(scene, fixture)
	if not await Round2._wait_for_fall(probe, scene): return false
	var had_receipt: bool = scene._pending_card_play_analytics.is_valid()
	scene._load_run_state(_replacement_combat(scene))
	await probe.process_frame
	var hand: Array = scene._combat_state.get("deck", {}).get("hand", [])
	var all_visible: bool = not hand.is_empty()
	for index: int in range(hand.size()):
		var card: Control = scene._hand_card_control(index)
		all_visible = all_visible and is_instance_valid(card) and card.is_visible_in_tree()
	var slot: int = scene._animating_hand_card_index
	await scene._save_for_quit()
	var plays: Array = Analytics.load_all_events().filter(func(event: Dictionary) -> bool: return event.get("event_type") == "card_played")
	print("ROUND3 CARD receipt=%s hand=%d visible=%s slot=%d quit_card_plays=%d" % [
		had_receipt, hand.size(), all_visible, slot, plays.size()])
	return had_receipt and all_visible and slot == -1 and plays.is_empty()

static func _play_burst(scene: Node, before: Dictionary, resolved: Dictionary, done: Dictionary) -> void:
	await scene._animate_enemy_phase_steps(before, [], resolved)
	done["finished"] = true

static func _burst_cleanup_reset(probe: SceneTree, scene: Node) -> bool:
	var fixture: Dictionary = Cases.build("enemy_death_burst")
	var engine := Cases.EngineScript.new()
	var resolved: Dictionary = engine._damage_enemy(fixture["state"].duplicate(true), 0, Cases.ENEMY_HP)
	if resolved["player"]["hp"] != 0 or resolved.get("death_burst_events", []).is_empty(): return false
	Cases.install(scene, fixture)
	await probe.process_frame
	var done: Dictionary = {"finished": false}
	scene.hold_burst_feedback = true
	_play_burst(scene, scene._combat_state.duplicate(true), resolved, done)
	if not scene.burst_feedback_paused: return false
	scene._load_run_state(_replacement_combat(scene))
	scene.watched_generation = scene._run_load_generation
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	var started_fall: bool = false
	while not done["finished"] and Time.get_ticks_msec() < deadline:
		await probe.process_frame
		started_fall = started_fall or scene._hero_defeat.active()
	print("ROUND3 BURST finished=%s stale_render=%s started_fall=%s" % [done["finished"], scene.stale_render, started_fall])
	return done["finished"] and not scene.stale_render and not started_fall

static func _final_pose_draw(probe: SceneTree, scene: Node) -> bool:
	var fixture: Dictionary = Cases.build("room_frostbite")
	Cases.install(scene, fixture)
	await probe.process_frame
	await probe.process_frame
	Cases.start(scene, fixture)
	if not await Round2._wait_for_fall(probe, scene, 0.50): return false
	probe.process_frame.disconnect(probe._headless_draw_boundary)
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	while float(scene.board_view.protagonist_animation_snapshot().get("phase", -1.0)) < 1.0 and Time.get_ticks_msec() < deadline:
		await probe.process_frame
	for sample: int in range(3): await probe.process_frame
	var before_draw: int = scene._hero_defeat._final_pose
	var pose: Dictionary = scene.board_view.protagonist_animation_snapshot()
	var draw_usec: int = Time.get_ticks_usec()
	RenderingServer.frame_post_draw.emit()
	var hold_usec: int = scene._hero_defeat._final_pose
	probe.process_frame.connect(probe._headless_draw_boundary)
	# Some implementations account for the draw receipt on the next frame.
	if hold_usec < 0:
		await probe.process_frame
		hold_usec = scene._hero_defeat._final_pose
	print("ROUND3 DRAW before_draw=%s final_draw=%s after_draw=%s" % [
		before_draw >= 0, pose.get("clip") == "death" and pose.get("phase") == 1.0,
		hold_usec >= draw_usec])
	return before_draw < 0 and pose.get("clip") == "death" and pose.get("phase") == 1.0 and hold_usec >= draw_usec

static func _continue_consumes_queue(probe: SceneTree, scene: Node) -> bool:
	Cases.install(scene, Cases.build("melee"))
	await probe.process_frame
	var first: Dictionary = {"boundary": "fel71_consumed", "state": scene._combat_state.duplicate(true)}
	var next: Dictionary = {"boundary": "fel71_remaining", "state": scene._combat_state.duplicate(true)}
	var queue: Array = [first, next]
	scene._run_state[QUEUE] = queue
	if not scene._consume_next_pending_combat_checkpoint(): return false
	var consumed_in_place: bool = queue.size() == 1 and is_same(queue[0], next)
	var persisted_tail: bool = Progression.load_saved_run().get(QUEUE, []) == [next]
	print("ROUND3 QUEUE consumed_in_place=%s persisted_tail=%s" % [consumed_in_place, persisted_tail])
	return consumed_in_place and persisted_tail
