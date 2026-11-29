extends RefCounted

const Objectives = preload("res://scripts/combat_objective_rules.gd")
const Visibility = preload("res://scripts/board_plate_visibility.gd")
const TRAILING_CASE := "trailing_pointer"
const VICTORY_CASE := "victory_exit"
const CRAWLER_TILE := Vector2i(5, 4)
const AIM_WARMUP_FRAMES := 3

static func run(probe: SceneTree) -> Dictionary:
	return {
		TRAILING_CASE: await _trailing_pointer(probe),
		VICTORY_CASE: await _victory_exit(probe),
	}

static func _trailing_pointer(probe: SceneTree) -> bool:
	var plan: Dictionary = {
		"id": "brace", "card": "brace", "enemies": "5:4,4:5",
		"target": probe.HERO_TILE, "keys": ["player"],
		"options": {"enemy_hp": probe.LETHAL_CRAWLER_HP, "umbra_stage": "clear"},
	}
	if not await probe._mount(plan) or not await probe._prepare(plan):
		return await _fixture_failed(probe, TRAILING_CASE, "Brace preview unavailable")
	probe._confirm(plan)
	if not await probe._until(func() -> bool: return not probe._scene._animation_lock):
		return await _fixture_failed(probe, TRAILING_CASE, "Brace did not hand back input")

	probe._scene._on_card_pressed(0)
	for frame: int in AIM_WARMUP_FRAMES:
		await RenderingServer.frame_post_draw
	var trailing: bool = probe._scene._hero_playback != null
	var aim: Array = probe._board.presentation.get("plate_aim_actor_keys", [])
	var confirm_alpha: float = probe._plates.opacity("enemy_1")
	var enemy_hp: int = _crawler_hp(probe._board.combat_state)
	if not trailing or not aim.has("enemy_1") or confirm_alpha <= 0.0 or enemy_hp != probe.LETHAL_CRAWLER_HP:
		return await _fixture_failed(probe, TRAILING_CASE, "Quick Stab did not aim at a live Crawler during Brace's trailing beats")

	var point: Vector2 = probe._input_driver.point_at_tile(CRAWLER_TILE)
	probe._input_driver.button(point, true)
	probe._input_driver.button(point, false)
	probe._move_pointer(probe.OUTSIDE_BOARD)
	var committed: bool = probe._scene._animation_lock and probe._plates._committed_aim_keys.has("enemy_1")
	var minimum: float = confirm_alpha
	var landed: bool = false
	var deadline: int = probe._deadline(probe.PLAY_TIMEOUT_SECONDS)
	while Time.get_ticks_msec() < deadline:
		await RenderingServer.frame_post_draw
		if _crawler_hp(probe._board.combat_state) > 0:
			minimum = minf(minimum, probe._plates.opacity("enemy_1"))
		else:
			landed = true
		if not probe._scene._animation_lock: break
	var cleared: bool = probe._check_released(TRAILING_CASE)
	var passed: bool = committed and landed and minimum > 0.0 and not probe._scene._animation_lock and cleared
	print("FEL41 TRAILING_POINTER trailing=%s committed=%s confirm_alpha=%.3f min_alpha_until_hit=%.3f hit=%s %s" % [
		trailing, committed, confirm_alpha, minimum, landed, probe._verdict(passed)])
	await probe._unmount()
	return passed

static func _crawler_hp(state: Dictionary) -> int:
	for enemy: Dictionary in state.get("enemies", []):
		if int(enemy["id"]) == 1: return int(enemy["hp"])
	return 0

static func _victory_exit(probe: SceneTree) -> bool:
	var plan: Dictionary = {
		"id": VICTORY_CASE, "card": "shadow_step", "enemies": "6:4", "keys": ["player"],
		"options": {"scenario": "reach_exit", "umbra_stage": "clear"},
	}
	if not await probe._mount(plan) or not await probe._prepare(plan):
		return await _fixture_failed(probe, VICTORY_CASE, "Reach the Exit preview unavailable")
	var reachable: Array = probe._scene._active_card_preview().get("target_tiles", [])
	for tile: Vector2i in Objectives.exit_target_tiles(probe._scene._combat_state["objective"]):
		if reachable.has(tile):
			plan["target"] = tile
			break
	if not plan.has("target"):
		return await _fixture_failed(probe, VICTORY_CASE, "No exit in Shadow Step range")

	var overlay: Control = probe._scene._post_combat_victory_overlay
	var minimum: float = probe._plates.opacity("player")
	var saw_banner: bool = false
	var visible_through_fade: bool = true
	var cleared: bool = false
	var release_hold: float = -1.0
	var released_at: float = -1.0
	var elapsed: float = 0.0
	var fade_delay: float = -1.0
	var alpha: float = minimum
	var deadline: int = probe._deadline(probe.PLAY_TIMEOUT_SECONDS)
	probe._confirm(plan)
	while Time.get_ticks_msec() < deadline:
		await RenderingServer.frame_post_draw
		elapsed += probe.root.get_process_delta_time()
		alpha = probe._plates.opacity("player")
		visible_through_fade = visible_through_fade and probe._board.is_visible_in_tree()
		if overlay.visible:
			saw_banner = true
		elif saw_banner and released_at < 0.0:
			released_at = elapsed
			release_hold = float(probe._plates._entries.get("player", {}).get("hold", 0.0))
			cleared = probe._check_released(VICTORY_CASE)
		if released_at < 0.0:
			minimum = minf(minimum, alpha)
		else:
			if fade_delay < 0.0 and alpha < 1.0: fade_delay = elapsed - released_at
			if is_zero_approx(alpha): break
	var tolerance: float = probe.FRAME_TOLERANCE + probe.SAMPLE_PRECISION
	var reached_exit: bool = probe._scene._run_state["mode"] == "reward" and probe._board.combat_state.get("player", {}).get("pos") == plan["target"]
	var passed: bool = cleared and reached_exit and visible_through_fade and is_equal_approx(minimum, 1.0) and is_zero_approx(alpha)
	passed = passed and absf(release_hold - Visibility.CHANGE_HOLD) <= tolerance and absf(fade_delay - Visibility.CHANGE_HOLD) <= tolerance
	print("FEL41 VICTORY_EXIT min_alpha_through_banner=%.3f release_hold_s=%.3f fade_after_s=%.3f final_alpha=%.3f board_visible=%s %s" % [
		minimum, release_hold, fade_delay, alpha, visible_through_fade, probe._verdict(passed)])
	await probe._unmount()
	return passed

static func _fixture_failed(probe: SceneTree, id: String, reason: String) -> bool:
	printerr("FEL41 FIXTURE case=%s %s FAIL" % [id, reason])
	if is_instance_valid(probe._viewport): await probe._unmount()
	return false
