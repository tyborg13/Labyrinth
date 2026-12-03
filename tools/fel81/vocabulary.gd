extends RefCounted
## Evidence for the existing player-target and enemy-intent presentation paths.

const Fixture = preload("fixture.gd")
const Callouts = preload("res://scripts/intent_callouts.gd")
const STAB_INDEX := 3
const EMPTY_ADJACENT := Vector2i(3, 6)
const PILLAR := Vector2i(3, 4)
const BEHIND_PILLAR := Vector2i(3, 3)
const ADJACENT_ENEMY := Vector2i(4, 5)
const FAR_GROUND := Vector2i(3, 1)
const FAR_ENEMY := Vector2i(1, 2)
const LOST_TARGET := "illusion_81"
const PROBE_RANGED_REACH := 3
const FULL_ALPHA := 0.95
const SUPPORT_ENEMY := "briar_weaver"
const SUPPORT_INTENT := "root_mend"


static func capture(probe: SceneTree, base: Dictionary) -> bool:
	if not await probe._load(base, "sidestep_slash"): return false
	var scene: Control = probe.scene
	var dimmed: CardWidget = scene._hand_card_control(1)
	var playable: CardWidget = scene._hand_card_control(0)
	if not probe._check(not dimmed.get("_usable") and playable.get("_usable")
		and dimmed.is_visible_in_tree() and dimmed.modulate.a < playable.modulate.a,
		"out-of-range attack-only card is dimmed while the movement card remains usable"):
		return false
	if not await probe._capture("vocab_unplayable_card"): return false
	if not await _player_rejection(probe, 0, FAR_GROUND, "Too far", "move_too_far"): return false
	var close: Dictionary = base.duplicate(true)
	close["combat_state"]["enemies"][0]["pos"] = ADJACENT_ENEMY
	if not await probe._load(close, "sidestep_slash"): return false
	if not await _player_rejection(probe, STAB_INDEX, EMPTY_ADJACENT, "Not a valid target", "empty_attack_tile"): return false
	if not await _player_rejection(probe, STAB_INDEX, FAR_GROUND, "Out of range", "attack_out_of_range"): return false
	close["combat_state"]["grid"][PILLAR.y][PILLAR.x] = "pillar"
	if not await probe._load(close, "sidestep_slash"): return false
	if not await _player_rejection(probe, 0, PILLAR, "Blocked", "move_blocked"): return false
	if not await _player_rejection(probe, 1, BEHIND_PILLAR, "No line of sight", "attack_no_line_of_sight"): return false
	var occluded: Dictionary = close.duplicate(true)
	occluded["combat_state"]["umbra"]["stage"] = "heart"
	if not await probe._load(occluded, "sidestep_slash"): return false
	if not await _player_rejection(probe, 0, FAR_GROUND, "Can't see there", "cant_see_there"): return false
	var distant: Dictionary = base.duplicate(true)
	distant["combat_state"]["enemies"][0]["pos"] = FAR_ENEMY
	if not await probe._load(distant, "sidestep_slash"): return false
	if not await _cancelled_intent(probe): return false
	if not await probe._load(base, "sidestep_slash"): return false
	var melee := {"type": "melee", "range": 1}
	if not await _enemy_reason(probe, melee, LOST_TARGET, "no_target"): return false
	if not await _enemy_reason(probe, melee, "player", "out_of_range"): return false
	var blocked: Dictionary = base.duplicate(true)
	blocked["combat_state"]["grid"][PILLAR.y][PILLAR.x] = "pillar"
	blocked["combat_state"]["enemies"][0]["pos"] = BEHIND_PILLAR
	if not await probe._load(blocked, "sidestep_slash"): return false
	if not await _enemy_reason(probe, {"type": "ranged", "range": PROBE_RANGED_REACH}, "player", "no_line_of_sight"): return false
	if not await probe._load(base, "sidestep_slash"): return false
	if not await _held_redirect(probe): return false
	return await _support_target(probe, base)


static func _player_rejection(probe: SceneTree, index: int, tile: Vector2i, message: String, file: String) -> bool:
	var scene: Control = probe.scene
	if scene._selected_card_index != index: await scene._on_card_pressed(index)
	probe._hover(tile)
	await probe._settle()
	var border: Node2D = scene.board_view.get("_targeted_tile_highlight")
	if not probe._check(scene._selected_card_index == index and border != null and border.visible
		and border.get("tone") == "invalid", file + " displays the invalid tile border"): return false
	scene._on_board_tile_clicked(tile)
	var feedback: CanvasLayer = scene.get("_target_click_feedback")
	if not probe._check(feedback != null and feedback.reason_label.text == message, file + " is rejected with " + message):
		if feedback != null: printerr("FEL81 actual reason: ", feedback.reason_label.text)
		return false
	if not await probe._wait(func() -> bool: return feedback.reason_label.visible and feedback.reason_label.modulate.a >= FULL_ALPHA):
		return probe._check(false, file + " reason was never visible at full opacity")
	return await probe._capture("vocab_" + file)


static func _cancelled_intent(probe: SceneTree) -> bool:
	var scene: Control = probe.scene
	var board: Control = scene.board_view
	var rest: Dictionary = board.presentation.get("threats_at_rest", {})
	var badges: Array = rest.get("badges", [])
	if not probe._check(badges.any(func(badge: Dictionary) -> bool: return badge.get("cancelled", false)),
		"unreachable enemy intent has a slashed badge"):
		printerr("FEL81 intent badges ", badges, " enemy intent ", scene._combat_state["enemies"][0]["intent"])
		return false
	return await probe._capture("vocab_cancelled_enemy_intent")


static func _enemy_reason(probe: SceneTree, action: Dictionary, target_key: String, expected: String) -> bool:
	var scene: Control = probe.scene
	var engine: RefCounted = scene._combat_engine
	var before: Dictionary = scene._combat_state
	# Recreate a planned attack against a still-present or already-lost target.
	# Exercise the production resolver, step classifier and real callout overlay.
	var context := {"action_index": 0, "attack_action_index": 0, "target_key": target_key}
	var callbacks: Array[Dictionary]
	var after: Dictionary = engine._enemy_attack_target(before.duplicate(true), 0, action, "", null, callbacks, context)
	var step: Dictionary = engine._enemy_action_step(before, after, 0, action, context)
	var steps: Array[Dictionary] = [step]
	var entries: Array[Dictionary] = Callouts.classify(engine, after, str(step.get("actor_key", "")), {}, steps)
	if not probe._check(step.get("no_action_reason") == expected and entries.size() == 1, "enemy resolver returned " + expected):
		printerr("FEL81 actual enemy step: ", step)
		return false
	return await _show_callout(probe, after, entries[0], "vocab_enemy_" + expected)


static func _held_redirect(probe: SceneTree) -> bool:
	var scene: Control = probe.scene
	var state: Dictionary = scene._combat_state
	var enemy: Dictionary = state["enemies"][0]
	var key: String = "enemy_%d" % int(enemy["id"])
	# The announcement comes from the previous position. Its held footprint
	# resolves on empty ground, so playback receives no damage step.
	var announcement := {"held": true, "actions": [{"type": "aoe"}], "positions": {"player": Fixture.FAR}}
	var steps: Array[Dictionary]
	var entries: Array[Dictionary] = Callouts.classify(scene._combat_engine, state, key, announcement, steps)
	if not probe._check(entries.size() == 1 and entries[0].get("text") == "Redirected", "held empty-ground attack is classified as Redirected"):
		return false
	return await _show_callout(probe, state, entries[0], "vocab_enemy_redirected")


static func _show_callout(probe: SceneTree, state: Dictionary, entry: Dictionary, file: String) -> bool:
	var scene: Control = probe.scene
	Callouts.play(scene, state, entry)
	var overlay: Control = Callouts.overlay(scene)
	if not probe._check(overlay != null and overlay.visible and overlay.entry.get("text") == entry["text"],
		"enemy callout shows " + str(entry["text"])): return false
	var captured: bool = await probe._capture(file)
	Callouts.cancel(scene)
	await probe.process_frame
	return captured


static func _support_target(probe: SceneTree, base: Dictionary) -> bool:
	var fixture: Dictionary = base.duplicate(true)
	var state: Dictionary = fixture["combat_state"]
	var enemy: Dictionary = state["enemies"][0]
	var definition: Dictionary = GameData.enemy_def(SUPPORT_ENEMY)
	var intent: Dictionary
	for authored: Dictionary in definition["intents"]:
		if authored.get("id") == SUPPORT_INTENT:
			intent = authored
			break
	enemy.merge({"type": SUPPORT_ENEMY, "hp": definition["max_hp"], "max_hp": definition["max_hp"], "intent": intent}, true)
	if not await probe._load(fixture, "sidestep_slash"): return false
	var scene: Control = probe.scene
	scene._set_show_all_enemy_intents(true)
	await probe._settle()
	var board: Control = scene.board_view
	var token: Dictionary = board._support_target_token_for_action(enemy, intent["actions"][0])
	if not probe._check(board.presentation.get("show_all_enemy_intents", false) and token.get("value") == "None" and token.get("tooltip") == "No valid support target.",
		"expanded Root Mend row identifies no support target"):
		printerr("FEL81 support token: ", token)
		return false
	return await probe._capture("vocab_no_support_target")
