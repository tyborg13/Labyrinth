extends SceneTree

const Cases = preload("res://tools/fel71/cases.gd")
const ParallelRuntime = preload("res://scripts/parallel_runtime.gd")
const Progression = preload("res://scripts/progression_store.gd")
const RewardSequence = preload("res://scripts/post_combat_reward_sequence.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Checks = ["victory_hold", "victory_step_race", "sliced_refresh", "reveal_tween", "reveal_scene_exit", "burst_reset", "continue_queue"]
const RUN_PATH: String = "user://fel73_run.save"
const BLOCKED_PATH: String = "user://fel73_blocked/fel73_run.save"
const VIEWPORT_SIZE := Vector2i(1920, 1080)
const WAIT_MS: int = 8000
const QUEUE: String = "pending_combat_checkpoints"
const INTRO_BOUNDARY: String = "reward_intro_complete"
const REMAINING_SLICE_BUDGET_USEC: int = 1_000_000

class RunProbe extends "res://scripts/run_scene.gd":
	var interrupt_slice: bool = false
	var slice_departure_started: bool = false
	var departure_finished: bool = false
	var checkpoint_failed: bool = false
	var intro_writes: int = 0
	var hold_feedback: bool = false
	var feedback_paused: bool = false
	var watched_generation: int = -1
	var stale_render: bool = false

	func _play_post_combat_victory(board: Dictionary, reward: Dictionary = {}, run_generation: int = -1) -> bool:
		# Keep the sliced-refresh fixture cold so the choices job builds the row.
		if interrupt_slice: return true
		return await super._play_post_combat_victory(board, reward, run_generation)

	func _refresh_ui_navigation(handoff_entries: Variant = null) -> void:
		super._refresh_ui_navigation(handoff_entries)
		if interrupt_slice and _frame_sliced_ui_refresh_active:
			interrupt_slice = false
			_runtime_ui_slice_budget_usec = 0
			get_tree().process_frame.connect(_depart_between_slices, CONNECT_ONE_SHOT)

	func _depart_between_slices() -> void:
		# Navigation has returned to the loop, which has yielded before choices.
		_runtime_ui_slice_budget_usec = REMAINING_SLICE_BUDGET_USEC
		var bar: Control = _relic_choice_bar
		slice_departure_started = _frame_sliced_ui_refresh_active \
			and bar.find_child("RewardCardRow", true, false) == null \
			and bar.find_child("RewardSecondaryActions", true, false) == null
		print("SLICED REFRESH suspended_before_choices=%s" % slice_departure_started)
		if slice_departure_started:
			_on_save_and_quit_pressed()

	func _on_save_and_quit_pressed() -> void:
		await super._on_save_and_quit_pressed()
		departure_finished = true

	func _save_for_quit() -> bool:
		Progression.set_run_storage_path(BLOCKED_PATH)
		var saved: bool = await super._save_for_quit()
		Progression.set_run_storage_path(RUN_PATH)
		# Give the suspended slice time to return to its caller before recovery.
		if slice_departure_started: await get_tree().process_frame
		checkpoint_failed = not saved
		return saved

	func _persist_run_state_snapshot(state: Dictionary, hold_for_animation: bool, boundary: String) -> Dictionary:
		if boundary == INTRO_BOUNDARY:
			intro_writes += 1
		return super._persist_run_state_snapshot(state, hold_for_animation, boundary)

	func _animate_floating_text_presentation(state: Dictionary, presentation: Dictionary,
			elapsed: float = 0.0, overlap: bool = false, companion: Dictionary = {}, contact: Callable = Callable()) -> void:
		if hold_feedback:
			hold_feedback = false
			feedback_paused = true
			await get_tree().process_frame
			return
		await super._animate_floating_text_presentation(state, presentation, elapsed, overlap, companion, contact)

	func _render_board_state(state: Dictionary, presentation: Dictionary, stable: bool = false) -> void:
		if watched_generation == _run_load_generation and int(state.get("player", {}).get("hp", 1)) <= 0:
			stale_render = true
		super._render_board_state(state, presentation, stable)

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE
	Progression.set_storage_path("user://fel73_progression.json")
	Progression.set_run_storage_path(RUN_PATH)
	Settings.set_storage_path("user://fel73_settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	Settings.save_settings(settings)
	process_frame.connect(_simulate_draw)
	_run.call_deferred()

func _simulate_draw() -> void:
	RenderingServer.frame_post_draw.emit()

func _run() -> void:
	# A file in the parent slot makes the real checkpoint writer fail.
	var blocker := FileAccess.open(BLOCKED_PATH.get_base_dir(), FileAccess.WRITE)
	if blocker == null:
		print("FEL73 fixture setup failed")
		quit(1)
		return
	blocker.close()
	var selected := PackedStringArray(Checks)
	var args := OS.get_cmdline_user_args()
	var case_index: int = args.find("--case")
	if case_index >= 0 and case_index + 1 < args.size():
		selected = args[case_index + 1].split(",")
	var passed: int = 0
	for label: String in selected:
		if not Checks.has(label):
			print("FEL73 unknown case %s" % label)
			continue
		Progression.clear_saved_run()
		Progression.save_data(Progression.default_data())
		var instance: Node = load("res://scenes/run_scene.tscn").instantiate()
		instance.set_script(RunProbe)
		var scene: RunProbe = instance as RunProbe
		root.add_child(scene)
		current_scene = scene
		await process_frame
		var ok: bool
		match label:
			"burst_reset": ok = await _burst_reset(scene)
			"continue_queue": ok = await _continue_queue(scene)
			"reveal_scene_exit": ok = await _reveal_scene_exit(scene)
			_: ok = await _reward_departure(scene, label)
		print("FEL73 %s %s" % [label, "PASS" if ok else "FAIL"])
		passed += int(ok)
		current_scene = null
		if is_instance_valid(scene): scene.queue_free()
		await process_frame
	print("FEL73 CHECKS: %d/%d" % [passed, selected.size()])
	quit(0 if passed == selected.size() else 1)

func _reward_fixture(scene: RunProbe, reduced: bool = false) -> Dictionary:
	Cases.install(scene, Cases.build("melee"), reduced)
	var battle: Dictionary = scene._combat_state.duplicate(true)
	for enemy: Dictionary in battle["enemies"]:
		enemy["hp"] = 0
	return scene._run_engine.finish_combat(scene._run_state, battle)

func _depart_on_victory_layout_frame(scene: RunProbe, race: Dictionary) -> void:
	if not scene._post_combat_victory_overlay.visible or race["started"]: return
	race["started"] = true
	scene._on_save_and_quit_pressed()

func _reward_departure(scene: RunProbe, label: String) -> bool:
	var reward: Dictionary = _reward_fixture(scene, label in ["victory_hold", "victory_step_race"])
	if reward.get("mode") != "reward" or (reward["pending_reward"]["cards"] as Array).is_empty():
		return false
	var race: Dictionary = {"started": false, "completions": []}
	var trigger: Callable = _depart_on_victory_layout_frame.bind(scene, race)
	if label == "victory_step_race":
		var observe: Callable = func(completed: bool) -> void: race["completions"].append(completed)
		scene._post_combat_victory_overlay.connect(RewardSequence.VICTORY_STEP_FINISHED, observe)
		# The test listener is connected before play_victory waits on this signal.
		process_frame.connect(trigger)
	scene.interrupt_slice = label == "sliced_refresh"
	scene._load_run_state(reward)
	var deadline: int = Time.get_ticks_msec() + WAIT_MS
	if label == "victory_hold":
		while not scene._post_combat_victory_overlay.visible and Time.get_ticks_msec() < deadline:
			await process_frame
		# Advance past the layout wait into the reduced-motion hold.
		await process_frame
		await process_frame
		if not scene._post_combat_victory_overlay.visible or not scene._reward_intro_in_progress: return false
		scene._on_save_and_quit_pressed()
	elif label == "reveal_tween":
		if not await _wait_for_reveal(scene, deadline): return false
		scene._on_save_and_quit_pressed()
	while not scene.departure_finished and Time.get_ticks_msec() < deadline:
		await process_frame
	while scene._reward_intro_in_progress and Time.get_ticks_msec() < deadline:
		await process_frame
	var settled: bool = _reward_settled(scene, (reward["pending_reward"]["cards"] as Array).size())
	var durable: bool = Progression.load_saved_run().get("pending_reward", {}).get("intro_pending", true) == false
	var claim: Dictionary = {"done": false}
	if settled:
		var row: Node = scene._relic_choice_bar.find_child("RewardCardRow", true, false)
		var widget: Control = row.get_child(0).find_child("CardWidget", true, false)
		_claim(scene, widget, claim)
		while not claim["done"] and Time.get_ticks_msec() < deadline:
			await process_frame
	var usable: bool = claim["done"] and scene._run_state.get("mode") != "reward"
	print("REWARD %s checkpoint_failed=%s recovered=%s settled=%s durable=%s intro_writes=%d claimed=%s" % [
		label, scene.checkpoint_failed, scene.departure_finished and not scene._leaving_tree,
		settled, durable, scene.intro_writes, usable])
	if label == "victory_step_race":
		process_frame.disconnect(trigger)
		print("VICTORY STEP RACE started=%s completions=%s" % [race["started"], race["completions"]])
		if not race["started"] or race["completions"] != [false]: return false
	if label == "sliced_refresh" and not scene.slice_departure_started: return false
	return scene.checkpoint_failed and scene.departure_finished and not scene._leaving_tree \
		and settled and durable and scene.intro_writes == 1 and usable

func _wait_for_reveal(scene: RunProbe, deadline: int) -> bool:
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var alpha: float = scene._relic_choice_banner.modulate.a
		if scene._reward_reveal_pending and not scene._frame_sliced_ui_refresh_active and alpha > 0.0 and alpha < 1.0:
			return true
	return false

func _reveal_frame_observers() -> int:
	var count: int = 0
	for connection: Dictionary in process_frame.get_connections():
		var callback: Callable = connection["callable"]
		if callback.get_object() == RewardSequence: count += 1
	return count

func _reveal_scene_exit(scene: RunProbe) -> bool:
	scene._load_run_state(_reward_fixture(scene))
	if not await _wait_for_reveal(scene, Time.get_ticks_msec() + WAIT_MS): return false
	var before: int = _reveal_frame_observers()
	current_scene = null
	scene.free()
	await process_frame
	await process_frame
	var after: int = _reveal_frame_observers()
	print("REVEAL SCENE EXIT freed=%s observers_before=%d observers_after=%d" % [not is_instance_valid(scene), before, after])
	return not is_instance_valid(scene) and before == 1 and after == 0

func _claim(scene: RunProbe, widget: Control, claim: Dictionary) -> void:
	await scene._on_reward_card_pressed(widget.get("card_id"), widget)
	claim["done"] = true

func _reward_settled(scene: RunProbe, expected_cards: int) -> bool:
	if scene._run_state.get("mode") != "reward" or scene._reward_intro_pending() or scene._animation_lock \
			or scene._reward_reveal_pending or scene._reward_intro_suppressed or scene._reward_intro_in_progress \
			or scene._post_combat_victory_overlay.visible:
		return false
	for control: Control in [scene._relic_choice_banner, scene._relic_choice_title]:
		if not control.is_visible_in_tree() or control.modulate != Color.WHITE or control.scale != Vector2.ONE: return false
	var row: Node = scene._relic_choice_bar.find_child("RewardCardRow", true, false)
	var actions: Control = scene._relic_choice_bar.find_child("RewardSecondaryActions", true, false)
	if row == null or row.get_child_count() != expected_cards: return false
	if actions == null or not actions.is_visible_in_tree() or actions.modulate != Color.WHITE: return false
	for slot: Control in row.get_children():
		var widget: Control = slot.find_child("CardWidget", true, false)
		var back: Control = slot.find_child(RewardSequence.CARD_BACK_NAME, true, false)
		if not widget.is_visible_in_tree() or widget.mouse_filter == Control.MOUSE_FILTER_IGNORE \
				or widget.focus_mode == Control.FOCUS_NONE or (back != null and back.visible):
			return false
	return true

func _burst_reset(scene: RunProbe) -> bool:
	var ok: bool = true
	for route: String in ["cascade", "wind"]:
		var fixture: Dictionary = Cases.build("enemy_death_burst")
		Cases.install(scene, fixture)
		await process_frame
		var before: Dictionary = scene._combat_state.duplicate(true)
		var battle := Cases.EngineScript.new()
		var after: Dictionary = battle._damage_enemy(before.duplicate(true), 0, Cases.ENEMY_HP)
		var events: Array = after.get("death_burst_events", [])
		if events.is_empty() or int(after["player"]["hp"]) != 0: return false
		scene.hold_feedback = true
		scene.feedback_paused = false
		scene.stale_render = false
		var playback: Dictionary = {"done": false}
		_play_burst(scene, before, after, route, playback)
		if not scene.feedback_paused: return false
		Cases.install(scene, Cases.build("melee"))
		scene.watched_generation = scene._run_load_generation
		var deadline: int = Time.get_ticks_msec() + WAIT_MS
		var fall: bool = false
		while not playback["done"] and Time.get_ticks_msec() < deadline:
			await process_frame
			fall = fall or scene._hero_defeat.active()
		print("BURST %s finished=%s stale_render=%s fall=%s" % [route, playback["done"], scene.stale_render, fall])
		ok = ok and playback["done"] and not scene.stale_render and not fall
	return ok

func _play_burst(scene: RunProbe, state: Dictionary, after: Dictionary, route: String, playback: Dictionary) -> void:
	if route == "cascade":
		await preload("res://scripts/enemy_mechanics/deferred_death_view.gd").animate(scene, state, {
			"action_type": "death_burst", "cascade": after["death_burst_events"][0],
			"en02_state_after": after,
		})
	else:
		await preload("res://scripts/enemy_mechanics/wind_view.gd").animate(scene, state, {
			"en02_mechanic": "wind_call", "en02_state_after": after,
			"kind": "status", "actor_key": "player", "tile": state["player"]["pos"],
		})
	playback["done"] = true

func _continue_queue(scene: RunProbe) -> bool:
	Cases.install(scene, Cases.build("melee"))
	await process_frame
	var saved: Dictionary = scene._run_state.duplicate(true)
	var checkpoints: Array
	for boundary: String in ["fel73_first", "fel73_second", "fel73_third"]:
		checkpoints.append({"boundary": boundary, "state": scene._combat_state.duplicate(true)})
	saved[QUEUE] = checkpoints
	if not Progression.save_run_state(saved): return false
	var owned: Array = Progression.load_saved_run()[QUEUE]
	var expected: Array = owned.duplicate(false)
	scene._run_state[QUEUE] = owned
	var same_queue: bool = true
	var saved_tail: bool = true
	for remaining: int in range(owned.size() - 1, -1, -1):
		if not scene._consume_next_pending_combat_checkpoint(): return false
		var tail: Array = scene._run_state.get(QUEUE, [])
		var same_entries: bool = tail.size() == remaining
		for index: int in range(tail.size()):
			same_entries = same_entries and is_same(tail[index], expected[expected.size() - remaining + index])
		same_queue = same_queue and same_entries and owned.size() == remaining \
			and (is_same(tail, owned) if remaining > 0 else not scene._run_state.has(QUEUE))
		# Mutating the live tail before encoding must leave the queued save intact.
		if not tail.is_empty(): tail[0]["state"]["fel73_memory_only"] = true
		saved_tail = saved_tail and Progression.flush_pending_run_saves() \
			and Progression.load_saved_run().get(QUEUE, []) == checkpoints.slice(checkpoints.size() - remaining)
		if not tail.is_empty(): tail[0]["state"].erase("fel73_memory_only")
	print("CONTINUE same_queue=%s saved_tail=%s" % [same_queue, saved_tail])
	return same_queue and saved_tail
