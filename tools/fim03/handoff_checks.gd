extends RefCounted

const Run = preload("res://scripts/run_engine.gd")
const Fixture = preload("res://tools/fim03/fixture.gd")
const Victory = preload("res://scripts/post_combat_reward_sequence.gd")
const PromptPanel = preload("res://scripts/equip_prompt_panel.gd")
const RELIC: String = "iron_lung"
const ACQUISITION: String = "ward_kite"
const REWARD_CARD: String = "quick_stab"
const ALPHA_CHECK_STEPS: int = 10

var _session: SceneTree
var _scene: Control

func _init(session: SceneTree) -> void:
	_session = session
	_scene = session.scene

func run() -> void:
	await _reward(false)
	await _reward_card()
	await _treasure(false)
	await _victory(false)
	await _reward(true)
	await _treasure(true)
	await _victory(true)
	await _expired()
	await _interrupted()
	await _no_prompt()

func _install(mode: String, enqueue: bool = true) -> void:
	var base: Dictionary = Fixture.cleared_room()
	var state: Dictionary = _scene._run_engine._apply_collected_equipment_to_owned_state(
		base.duplicate(true), {"collected_equipment": [ACQUISITION]}) if enqueue else base.duplicate(true)
	state["mode"] = mode
	if mode == "reward":
		state["pending_reward"] = {
			"cards": [REWARD_CARD], "heal_amount": Run.REWARD_HEAL, "intro_pending": false}
	elif mode == "treasure":
		state["pending_relics"] = [RELIC]
	await _session.install(state)
	# A normal-motion fixture install leaves the startup dialogue fading.
	await _session.wait_for(func() -> bool: return not _scene._dialogue_overlay.visible,
		"fixture dialogue to finish closing")
	if enqueue:
		_scene._equip_prompt_queue.record(base, _scene._run_state, "fight")

func _reward(reduced: bool) -> void:
	_scene._settings["reduced_motion"] = reduced
	await _install("reward")
	var backdrop: ColorRect = _scene._relic_choice_backdrop
	var color: Color = backdrop.color
	_session.check(backdrop.is_visible_in_tree(), "reward owns the dim before closing")
	# Hold the gate until the fade checkpoints have been sampled. Loading
	# under contention can spend the entire fade inside the claim's refresh.
	_scene._animation_lock = true
	await _scene._commit_reward_heal("")
	var handoff: Node = _scene._equip_prompt_dim
	handoff.set_process(false)
	var fade_usec: int = roundi(handoff.CONTENT_FADE_SECONDS * 1000000.0)
	handoff._advance(handoff._started_usec + fade_usec / 2)
	var fading: bool = _session.check(handoff.active() and backdrop.is_visible_in_tree()
		and backdrop.color == color and _session.prompt() == null
		and is_equal_approx(_scene._relic_choice_title.modulate.a, 0.5),
		"reward content fades while its original backdrop holds")
	_scene._animation_lock = false
	handoff._advance(handoff._started_usec + fade_usec)
	var transferred: bool = await _check_open("reward", backdrop, color, reduced)
	if not reduced and fading and transferred:
		print("FIM04 NORMAL_HEAL PASS")

func _treasure(reduced: bool) -> void:
	_scene._settings["reduced_motion"] = reduced
	await _install("treasure")
	var backdrop: ColorRect = _scene._relic_choice_backdrop
	var color: Color = backdrop.color
	_session.check(backdrop.is_visible_in_tree(), "treasure owns the dim before closing")
	_scene._claim_relic_with_deferred(RELIC, "", Rect2())
	_session.check(backdrop.is_visible_in_tree() and not _scene._relic_choice_host.visible
		and _session.prompt() == null, "treasure hides the offers while leaving its dim through delivery")
	await _check_open("treasure", backdrop, color, reduced)

func _reward_card() -> void:
	await _install("reward")
	var backdrop: ColorRect = _scene._relic_choice_backdrop
	var color: Color = backdrop.color
	var card: Control = _scene._relic_choice_bar.find_child("RewardCardRow", true, false).get_child(0)
	_scene._on_reward_card_pressed(REWARD_CARD, card)
	await _session.process_frame
	_session.check(_scene._run_state["mode"] == "reward" and backdrop.is_visible_in_tree()
		and _session.prompt() == null, "reward flight starts on the existing reward surface")
	await _check_open("reward", backdrop, color, false, "card")

func _victory(reduced: bool) -> void:
	_scene._settings["reduced_motion"] = reduced
	await _install("room")
	_scene._animation_lock = true
	var overlay: Control = _scene._post_combat_victory_overlay
	# The live build only contains the victory label. Supply a backdrop to
	# exercise the closing hook for a victory surface that actually dims.
	var backdrop: ColorRect = _scene._relic_choice_backdrop.duplicate(0) as ColorRect
	backdrop.show()
	overlay.add_child(backdrop)
	overlay.move_child(backdrop, 0)
	var color: Color = backdrop.color
	await Victory.play_victory(overlay, reduced, _scene._equip_prompt_dim.begin_victory.bind(_scene, overlay))
	_session.check(not overlay.visible and _scene._equip_prompt_dim._victory_dim.is_visible_in_tree()
		and _session.prompt() == null, "victory dim survives the label closing while a gate is held")
	_scene._animation_lock = false
	await _check_open("victory", backdrop, color, reduced)
	overlay.remove_child(backdrop)
	backdrop.queue_free()

func _check_open(source: String, original: ColorRect, start: Color, reduced: bool = false, claim: String = "") -> bool:
	if not await _session.wait_for(func() -> bool: return _session.prompt() != null, source + " prompt"):
		return false
	var prompt: ColorRect = _session.prompt()
	var retained: ColorRect = prompt._source_backdrop
	var end: Color = prompt._backdrop_color
	var transferred: bool = prompt.get_meta("dim_source") == source and prompt._opening_backdrop == start \
		and not _scene._equip_prompt_dim.active() and not original.is_visible_in_tree() and retained != null
	if not _session.check(transferred, source + " transfers the dim before clearing its overlay"):
		await _session.wait_prompt_ready()
		await _session.key(KEY_ESCAPE)
		await _session.wait_prompt_closed()
		return false
	prompt.set_process(false)
	# One 255 ms hitch on the first frame after the hand-over may move the HUD band by at most 30% of its fade.
	var band_before: float = prompt._outside_backdrop_color.a
	prompt._handoff_frame = -1
	prompt._started_usec -= 255000
	prompt._process(0.0)
	var hitch_share: float = (prompt._outside_backdrop_color.a - band_before) / maxf(prompt._backdrop_color.a, 0.0001)
	if _session.check(hitch_share <= 0.30, source + " band moves at most 30% on a 255 ms hitch"):
		print("FIM04 HITCH source=%s reduced=%s band_step_share=%.3f PASS" % [source, reduced, hitch_share])
	prompt._advance_motion(0.0)
	var band: bool = _check_band(prompt, retained, original, source, reduced)
	var minimum: float = retained.color.a
	var monotonic: bool = true
	for step: int in range(1, ALPHA_CHECK_STEPS + 1):
		var previous: float = retained.color.a
		prompt._advance_motion(prompt._open_seconds() * (float(step) / float(ALPHA_CHECK_STEPS)))
		monotonic = monotonic and retained.color.a >= previous
		minimum = minf(minimum, retained.color.a)
	var dimmed: bool = _session.check(minimum >= start.a and monotonic and retained.color == end and prompt.input_live(),
		source + " hands off the source color and stays at least as dark through input-live")
	if dimmed:
		if reduced and source == "reward":
			print("FIM03 HANDOFF REDUCED source=%s backdrop_start=%.2f backdrop_end=%.2f input_live@0.15 PASS" % [source, start.a, end.a])
		elif claim == "card":
			print("FIM03 HANDOFF REWARD_CARD backdrop_start=%.2f backdrop_end=%.2f PASS" % [start.a, end.a])
		elif not reduced:
			print("FIM03 HANDOFF source=%s backdrop_start=%.2f backdrop_end=%.2f PASS" % [source, start.a, end.a])
	await _session.key(KEY_ESCAPE)
	await _session.wait_prompt_closed()
	return band and dimmed

func _check_band(prompt: ColorRect, retained: ColorRect, original: ColorRect, source: String, reduced: bool) -> bool:
	var overlay: Control = original.get_parent()
	var original_rect: Rect2 = original.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, original.size)
	var retained_rect: Rect2 = retained.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, retained.size)
	var hud: Rect2 = _scene.top_bar.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, _scene.top_bar.size)
	var full: float = prompt._backdrop_color.a
	var duration: float = PromptPanel.REDUCED_OPEN_SECONDS if reduced else PromptPanel.OPEN_BACKDROP_SECONDS
	var good: bool = retained_rect == original_rect and not retained_rect.intersects(hud) \
		and retained.get_parent() == overlay.get_parent() and retained.get_index() + 1 == overlay.get_index() \
		and retained.z_index == overlay.z_index + original.z_index \
		and prompt.color.a == 0.0 and prompt._outside_backdrop_color.a == 0.0
	prompt._apply_motion(duration * 0.5)
	good = good and is_equal_approx(prompt._outside_backdrop_color.a, full * (0.5 if reduced else sin(PI * 0.25)))
	prompt._apply_motion(duration)
	good = good and is_equal_approx(prompt._outside_backdrop_color.a, full)
	# The caller also samples the original region's full reveal from frame zero.
	prompt._apply_motion(0.0)
	if _session.check(good, source + " preserves its dim bounds and layer while the HUD band fades in"):
		print("FIM04 HUD_BAND source=%s start_alpha=0 end_alpha=%.2f%s duration=%.2f PASS" % [
			source, full, " reduced=true" if reduced else "", duration])
		return true
	return false

func _expired() -> void:
	_scene._settings["reduced_motion"] = false
	await _install("reward")
	_scene._animation_lock = true
	await _scene._commit_reward_heal("")
	var handoff: Node = _scene._equip_prompt_dim
	handoff.set_process(false)
	handoff._advance(handoff._started_usec + roundi(handoff.CONTENT_FADE_SECONDS * 1000000.0))
	handoff._advance(handoff._closed_usec + handoff.MAX_HANDOFF_USEC - 1)
	_session.check(_scene._relic_choice_backdrop.visible and _session.prompt() == null, "dim held during brief gate")
	handoff._advance(handoff._closed_usec + handoff.MAX_HANDOFF_USEC)
	_scene._animation_lock = false
	if not await _session.wait_for(func() -> bool: return _session.prompt() != null, "prompt after dim times out"):
		return
	var prompt: ColorRect = _session.prompt()
	if _session.check(not handoff.active() and not _scene._relic_choice_backdrop.visible
		and prompt._opening_backdrop.a == 0.0 and prompt.get_meta("dim_source") == "",
		"expired bridge returns to the standard open"):
		print("FIM03 HANDOFF EXPIRED backdrop_start=0.00 PASS")
	await _session.wait_prompt_ready()
	await _session.key(KEY_ESCAPE)
	await _session.wait_prompt_closed()

func _interrupted() -> void:
	await _install("reward")
	await _scene._commit_reward_heal("")
	_scene._open_menu_overlay()
	await _session.settle()
	if not _session.check(_scene._menu_scrim.visible and not _scene._equip_prompt_dim.active()
		and not _scene._relic_choice_backdrop.visible and _session.prompt() == null,
		"intervening menu releases the selection dim"):
		return
	_scene._close_menu_overlay()
	if not await _session.wait_for(func() -> bool: return _session.prompt() != null, "prompt after another modal"):
		return
	if _session.check(_session.prompt()._opening_backdrop.a == 0.0, "prompt opens fresh after the intervening menu"):
		print("FIM03 HANDOFF INTERRUPTED backdrop_start=0.00 PASS")
	await _session.wait_prompt_ready()
	await _session.key(KEY_ESCAPE)
	await _session.wait_prompt_closed()

func _no_prompt() -> void:
	await _install("reward", false)
	await _scene._commit_reward_heal("")
	if _session.check(not _scene._relic_choice_backdrop.visible and not _scene._equip_prompt_dim.active(),
			"reward without pending gear clears immediately"):
		print("FIM03 HANDOFF NO_PROMPT reward_close=unchanged PASS")
