extends "reason_driver.gd"

const CASES := [
	["budget", RANGED_CARD, "No Card Plays left"],
	["frozen", RANGED_CARD, "Frozen"],
	["shocked", RANGED_CARD, "Shocked: can't attack"],
	["shocked", "rallying_breath", ""],
	["immobilized", MOVE_CARD, "Immobilized: can't move"],
	["immobilized", "sidestep_slash", ""],
	["out_of_range", TARGET_CARD, "No target"],
	["umbra", TARGET_CARD, "No target"],
	["clear", "waning_pulse", "No effect"],
]

var appearances: int = 0
var invalid_requests: Array[String]

func _run() -> void:
	if await _start():
		_prepare_feedback()
		label.visibility_changed.connect(_on_label_visibility_changed)
		scene._sfx_bank.cue_requested.connect(_on_cue_requested)
		for sample: Array in CASES:
			await _probe_reason(sample[0], sample[1], sample[2])
		await _probe_input("mouse", CASES[0])
		await _probe_input("drag", CASES[0])
		await _probe_input("keyboard digit", CASES[2])
		await _probe_input("controller confirm", CASES[7])
		await _probe_blocked_input()
		await _probe_label_refan()
		await _probe_label_lifetime()
	await _finish()

func _probe_reason(condition: String, card: String, expected: String) -> void:
	await _load_reason(card, condition)
	var state: Dictionary = scene._combat_state
	var before: Dictionary = state.duplicate(true)
	var options: Dictionary = scene._card_play_options_for_index(0)
	var caches: Array = _preview_cache_hashes()
	var requests: int = invalid_requests.size()
	var actual: String = Resolver.resolve(scene._combat_engine, state, 0, scene._hand_rejection_preview)
	var playable: bool = bool(options.get("printed_playable", false))
	_check(actual == expected and playable == expected.is_empty(), "%s/%s reason and real playability" % [condition, card])
	_check(state == before and caches == _preview_cache_hashes() and requests == invalid_requests.size() and not label.visible,
		"%s/%s resolver left state, preview caches, sound and label untouched" % [condition, card])
	if condition == "umbra":
		var engine: RefCounted = scene._combat_engine
		var visible: Dictionary = state.duplicate(true)
		visible["umbra"]["stage"] = EngineRules.UMBRA_STAGE_CLEAR
		var prepared: Dictionary = engine.prepare_player_card(visible, 0)
		var action: Dictionary = engine.card_play_actions(card, prepared)[0]
		_check(not engine.is_enemy_visible_to_player(state, state["enemies"][0])
			and engine.valid_targets_for_player_action(prepared, action).has(ENEMY),
			"the hidden enemy is in rules reach but absent from the real hand preview")
	print("FEL85 CASE %s/%s reason=%s playable=%s" % [condition, card, var_to_str(actual), playable])

func _preview_cache_hashes() -> Array:
	return [hash(scene._card_preview_cache), hash(scene._card_play_options_cache),
		hash(scene._card_playability_cache), hash(scene._card_full_preview_summary_cache)]

func _probe_input(path: String, sample: Array) -> void:
	await _load_reason(sample[1], sample[0])
	var old_appearances: int = appearances
	var old_requests: int = invalid_requests.size()
	var initial_point: Vector2 = _card_point(0)
	_motion(initial_point)
	await _settle()
	_check(appearances == old_appearances and invalid_requests.size() == old_requests and not label.visible, path + " hover is silent")
	match path:
		"mouse": _mouse(0)
		"drag": _mouse(0, true)
		"keyboard digit": _key(KEY_1)
		"keyboard confirm", "controller confirm":
			if not _check(await _focus_first_card(), path + " hand focus"): return
			if path == "keyboard confirm": _key(KEY_ENTER)
			else: _joy(JOY_BUTTON_A)
	if not _check(label.visible and label.text == sample[2], path + " showed the exact label"): return
	var started: int = feedback.reason_started_usec
	if not _check(await _wait(_in_middle_hold), path + " reached label hold"): return
	_check(_matches_anchor(0) and is_equal_approx(label.modulate.a, 1.0), path + " label tracks the live card above the hand")
	_check(appearances == old_appearances + 1 and invalid_requests.size() == old_requests + 1
		and invalid_requests.back() == "played" and feedback.reason_started_usec == started
		and scene._selected_card_index == -1 and scene._drag_card_index == -1,
		path + " showed one label, played one invalid cue and selected no card")
	print("FEL85 INPUT %s labels=%d cues=%s selected=%d" %
		[path, appearances - old_appearances, invalid_requests.slice(old_requests), scene._selected_card_index])

func _probe_blocked_input() -> void:
	await _load(_reason_run(RANGED_CARD, "budget"))
	var old_appearances: int = appearances
	var old_requests: int = invalid_requests.size()
	scene._animation_lock = true
	_mouse(0)
	_mouse(0, true)
	_key(KEY_1)
	_check(appearances == old_appearances and invalid_requests.size() == old_requests,
		"animation lock showed no reason and played no invalid cue")
	scene._animation_lock = false
	scene._combat_state["current_actor"] = {"kind": "enemy", "id": 0}
	_mouse(0)
	_mouse(0, true)
	_key(KEY_1)
	# Release keeps its invalid cue outside the player's turn; only the label is new.
	_check(appearances == old_appearances, "enemy turn showed no reason")
	print("FEL85 BLOCKED labels=%d cues=%d" % [appearances - old_appearances, invalid_requests.size() - old_requests])

func _probe_label_refan() -> void:
	var hand: Array = FULL_HAND.duplicate()
	hand[0] = "rallying_breath"
	hand[1] = "quick_stab"
	await _load(_run_with_hand(hand))
	var uid: int = _card(1).hand_uid
	_key(KEY_2)
	if not _check(label.visible and label.text == "No target", "re-fan probe rejected the second card"): return
	var started: int = feedback.reason_started_usec
	_key(KEY_1)
	_key(KEY_1)
	if not _check(await _wait(_surviving_card_moves_to_first_slot.bind(uid)), "a real play slid the rejected card to slot 0"): return
	if not _check(await _wait(_in_middle_hold), "re-fanning kept the label visible into hold"): return
	_check(feedback.reason_started_usec == started and _matches_anchor(0), "the same label follows its hand copy through the re-fan")
	print("FEL85 REFAN uid=%d shifted_from=1 shifted_to=0 anchored=%s" % [uid, _matches_anchor(0)])

func _surviving_card_moves_to_first_slot(uid: int) -> bool:
	return _card(0) != null and _card(0).hand_uid == uid

func _probe_label_lifetime() -> void:
	await _load_reason("quick_stab", "budget")
	_mouse(0)
	if not _check(await _wait(_in_middle_hold), "lifetime probe reached hold"): return
	var raised: Vector2 = label.position
	_motion(PARKED_POINTER, _card_point(0))
	await _settle()
	if not _check(await _wait(_lowered_label.bind(raised.y)), "the same label follows its card down from hover"): return
	var old_start: int = feedback.reason_started_usec
	var last: int = scene.hand_box.get_child_count() - 1
	_key((KEY_1 + last) as Key)
	if not _check(label.visible and feedback.reason_started_usec > old_start, "a second attempt replaces the active label"): return
	if not _check(await _wait(_in_middle_hold) and _matches_anchor(last), "the replacement follows the other copy"): return
	HandInstances.remove_at(scene._combat_state["deck"], last)
	scene._mark_combat_preview_state_changed()
	scene._refresh_hand_panel()
	feedback._update_labels()
	_check(not label.visible and _card(0).card_id == "quick_stab", "removed copy hides the label while an identical card remains")
	print("FEL85 LIFETIME hover-follow=true replacement=true visible_after_removal=", label.visible)

func _lowered_label(raised_y: float) -> bool:
	return label.visible and label.position.y > raised_y and _matches_anchor(0)

func _on_label_visibility_changed() -> void:
	if label.visible: appearances += 1

func _on_cue_requested(id: String, result: String) -> void:
	if id == "card.invalid": invalid_requests.append(result)
