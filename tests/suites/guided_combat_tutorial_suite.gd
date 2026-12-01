extends RefCounted

const ContextualCombatTutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const ContextualCombatPrompt = preload("res://scripts/contextual_combat_prompt.gd")
const CombatEngine = preload("res://scripts/combat_engine.gd")
const GuidedCombatScenario = preload("res://scripts/guided_combat_scenario.gd")
const HandFanContainerScript = preload("res://scripts/hand_fan_container.gd")
const ProgressionStore = preload("res://scripts/progression_store.gd")
const RunEngine = preload("res://scripts/run_engine.gd")
const RunScene = preload("res://scripts/run_scene.gd")
const ReplayRunSceneHarness = preload("res://tests/fixtures/guided_tutorial_run_scene_harness.gd")
const SectionMapPanel = preload("res://scripts/section_map_panel.gd")
const SectionMapGraph = preload("res://scripts/section_map_graph.gd")
const TypedArrays = preload("res://scripts/typed_arrays.gd")
const PATH_TEST_SEED: int = 22017
const PATH_TEST_PANEL_SIZE: Vector2 = Vector2(1400, 800)
const PATH_TEST_FIELD_SIZE: Vector2 = Vector2(1344, 500)
const PATH_TEST_PAN: float = 80.0
const PATH_TEST_SCALE: Vector2 = Vector2(1.15, 1.15)
const PATH_TEST_ZOOM: float = 1.38

const PLAYER_TILE: Vector2i = Vector2i(2, 3)
const MOVE_TILE: Vector2i = Vector2i(3, 3)
const ENEMY_TILE: Vector2i = Vector2i(5, 3)
const OTHER_ENEMY_TILE: Vector2i = Vector2i(6, 4)
const WRONG_TILE: Vector2i = Vector2i(8, 7)
const INVALID_TILE: Vector2i = Vector2i(-1, -1)


class TutorialPromptStub:
	extends Control

	var configure_count: int = 0
	var clear_count: int = 0
	var blocked_messages: Array[String] = []
	var configured_phase_id: String = ""
	var configured_spotlights: Array = []
	var configured_definition: Dictionary = {}

	func configure(definition: Dictionary, spotlights: Array, _avoid_rects: Array, _reduced_motion: bool) -> void:
		configure_count += 1
		configured_phase_id = str(definition.get("id", ""))
		configured_spotlights = spotlights.duplicate()
		configured_definition = definition.duplicate(true)

	func update_geometry(spotlights: Array, _avoid_rects: Array) -> void:
		configured_spotlights = spotlights.duplicate()

	func clear_prompt() -> void:
		clear_count += 1
		configured_phase_id = ""

	func show_blocked(message: String) -> void:
		blocked_messages.append(message)

	func focus_primary_action() -> void:
		pass


class BoardNavigationStub:
	extends Node

	var navigable_tiles: Array[Vector2i] = []

	func controller_navigable_tiles(_include_visible_doors: bool = false, legal_targets: Variant = null) -> Array[Vector2i]:
		var result: Array[Vector2i]
		for tile: Vector2i in navigable_tiles:
			if legal_targets is Array and not (legal_targets as Array).has(tile): continue
			result.append(tile)
		return result


class BoardPresentationStub:
	extends Control

	var submission_count: int = 0
	var last_presentation: Dictionary = {}
	var rendered_bounds: Rect2 = Rect2(Vector2(100.0, 120.0), Vector2(1200.0, 720.0))
	# perf-159: run_scene marks focus-only stage refreshes on the board before submitting.
	var _stage_focus_refresh: bool = false
	# ptf-10: run_scene reads the board's plate visibility before submitting a stage view.
	var plate_visibility = preload("res://scripts/board_plate_visibility.gd").new()

	func rendered_visual_bounds() -> Rect2:
		return rendered_bounds

	func _board_redraw_baseline() -> bool:
		return false

	func set_combat_state(
		_next_state: Dictionary,
		_next_move_tiles: Array = [],
		_next_attack_tiles: Array = [],
		_next_selected_tile: Vector2i = INVALID_TILE,
		_next_status_label: String = "",
		_next_status_detail: String = "",
		_next_exit_tiles: Dictionary = {},
		_next_exit_icon_ids: Dictionary = {},
		next_presentation: Dictionary = {},
		_trust_same_reference_state: bool = false
	) -> void:
		submission_count += 1
		last_presentation = next_presentation.duplicate(true)

class PathBoardStub:
	extends Control
	const TILE_SIZE: Vector2 = Vector2(60, 30)
	# The run scene releases the board's plate aim when it leaves the tree.
	var plate_visibility = preload("res://scripts/board_plate_visibility.gd").new()
	func _tile_polygon(tile: Vector2i) -> PackedVector2Array:
		var rect := Rect2(Vector2(tile) * TILE_SIZE, TILE_SIZE)
		return PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)])


static func run(expect: Callable) -> void:
	_test_authored_scenario_kill_refund(expect)
	_test_returning_profile_rollout_eligibility(expect)
	_test_authored_scenario_preserves_equipment_pity(expect)
	_test_blocked_feedback_clears_only_on_phase_change(expect)
	_test_blocked_frame_clock(expect)
	_test_first_run_phase_derivation(expect)
	_test_authored_reload_phase_reconstruction(expect)
	_test_hard_gate_blocks_wrong_actions_without_mutation(expect)
	_test_action_only_advancement(expect)
	_test_intent_confirmation_pins_exact_enemy_evidence(expect)
	_test_intent_confirmation_owns_rendered_evidence(expect)
	_test_normal_card_preview_preserves_action_focus_color(expect)
	_test_forced_tutorial_blocks_skill_surfaces(expect)
	_test_controller_candidate_filtering(expect)
	_test_modal_suspension_and_resume(expect)
	_test_path_map_targets_and_surface_switching(expect)
	_test_pause_focus_memory_lifetime(expect)
	_test_pause_menu_cannot_bypass_optional_surface_gate(expect)
	_test_pre_battle_actions_cannot_bypass_visible_completion_gate(expect)
	_test_skip_replay_and_completion_absence(expect)


static func _test_returning_profile_rollout_eligibility(expect: Callable) -> void:
	var returning_profile: Dictionary = ProgressionStore.default_data()
	returning_profile["run_counter"] = 12
	returning_profile.erase(ContextualCombatTutorial.PROGRESSION_KEY)
	returning_profile[ContextualCombatTutorial.LEGACY_PROGRESSION_KEY] = {"movement": "completed"}
	returning_profile = ProgressionStore.normalized_data(returning_profile)
	var eligible_run: Dictionary = GuidedCombatScenario.mark_run_eligible({"progression": returning_profile})
	expect.call(
		bool(eligible_run.get(GuidedCombatScenario.RUN_ELIGIBILITY_KEY, false)),
		"A veteran profile without a terminal tutorial flag should receive the authored scenario once"
	)
	var interrupted_profile: Dictionary = ContextualCombatTutorial.complete_milestone(
		returning_profile,
		ContextualCombatTutorial.MILESTONE_MOVE
	)
	var replacement_profile: Dictionary = ProgressionStore.prepare_for_new_run(interrupted_profile)
	var replacement_run: Dictionary = RunEngine.new().create_new_run(90212, replacement_profile)
	replacement_run = GuidedCombatScenario.mark_run_eligible(replacement_run)
	expect.call(
		ContextualCombatTutorial.completed_steps(replacement_profile).is_empty()
		and bool(replacement_run.get(GuidedCombatScenario.RUN_ELIGIBILITY_KEY, false)),
		"A replacement run should restart an interrupted active tutorial and remain eligible for the authored scenario"
	)

	var completed_profile: Dictionary = ContextualCombatTutorial.complete_tutorial(returning_profile)
	var completed_run: Dictionary = GuidedCombatScenario.mark_run_eligible({"progression": completed_profile})
	expect.call(
		not bool(completed_run.get(GuidedCombatScenario.RUN_ELIGIBILITY_KEY, false)),
		"Completing the tutorial should keep later runs out of the authored scenario"
	)

	var dismissed_profile: Dictionary = ContextualCombatTutorial.dismiss_tutorial(returning_profile)
	var dismissed_run: Dictionary = GuidedCombatScenario.mark_run_eligible({"progression": dismissed_profile})
	expect.call(
		not bool(dismissed_run.get(GuidedCombatScenario.RUN_ELIGIBILITY_KEY, false)),
		"Skipping the tutorial should keep later runs out of the authored scenario"
	)


static func _test_authored_scenario_kill_refund(expect: Callable) -> void:
	var combat := CombatEngine.new()
	var base_state: Dictionary = combat.create_combat(90210, {
		"name": "Authored Tutorial",
		"coord": Vector2i(1, 0),
		"type": "combat",
		"grid": _simple_grid(),
		"player_start": PLAYER_TILE,
		"enemies": [{"id": 1, "type": "crawler", "pos": ENEMY_TILE, "hp": 14, "max_hp": 14}],
		"traps": [], "terrain": [], "loot": [],
	}, {
		"hp": 24, "max_hp": 24,
		"deck_cards": ["quick_stab", "brace", "pale_spark"],
		"relics": [], "hand_size": 3,
	})
	var unmarked_run: Dictionary = {"progression": _active_progression()}
	expect.call(
		GuidedCombatScenario.prepare_for_run(unmarked_run, base_state) == base_state,
		"Low-level combat generation should stay ordinary until the real New Run entry point opts in"
	)
	var run_state: Dictionary = GuidedCombatScenario.mark_run_eligible(unmarked_run)
	var state: Dictionary = GuidedCombatScenario.prepare_for_run(run_state, base_state)
	expect.call(GuidedCombatScenario.is_authored(state), "A fresh active profile should receive the deterministic authored combat state")
	var player_tile: Vector2i = (state.get("player", {}) as Dictionary).get("pos", INVALID_TILE)
	var move_tile: Vector2i = GuidedCombatScenario.move_tile(state)
	var target_tile: Vector2i = GuidedCombatScenario.target_tile(state)
	expect.call(
		absi(player_tile.x - move_tile.x) + absi(player_tile.y - move_tile.y) == 1
		and absi(move_tile.x - target_tile.x) + absi(move_tile.y - target_tile.y) == 1,
		"The authored movement rail should end adjacent to its exact kill target"
	)
	var hand: Array = (state.get("deck", {}) as Dictionary).get("hand", []) as Array
	expect.call(
		hand.slice(0, 3) == [GuidedCombatScenario.PREVIEW_CARD_ID, GuidedCombatScenario.KILL_CARD_ID, GuidedCombatScenario.REFUND_CARD_ID],
		"The authored opening hand should deterministically stage Pale Spark, Quick Stab, then Brace"
	)
	var actual_cards: Array = hand.duplicate()
	actual_cards.append_array(state["deck"]["draw"])
	var starter_cards: Array = preload("res://scripts/game_data.gd").starting_deck()
	actual_cards.sort()
	starter_cards.sort()
	expect.call(actual_cards == starter_cards, "Tutorial hand and draw preserve every real starter copy with no injected cards")
	var support_intent: Dictionary = _enemy_for_id(state, GuidedCombatScenario.SUPPORT_ENEMY_ID)["intent"]
	expect.call(support_intent == preload("res://scripts/game_data.gd").enemy_def("crawler")["intents"][0], "Tutorial Skitter Strike uses production Move 2 and Melee 5")
	var target_before: Dictionary = _enemy_for_id(state, GuidedCombatScenario.TARGET_ENEMY_ID)
	expect.call(int(target_before.get("hp", 0)) == 9, "The authored target has the exact 9 Health needed by the scripted two-card kill")

	state = combat.apply_player_movement(state, move_tile)
	expect.call((state.get("player", {}) as Dictionary).get("pos", INVALID_TILE) == move_tile, "The authored move should resolve through the normal movement pool")
	state = _resolve_test_card(combat, state, GuidedCombatScenario.PREVIEW_CARD_ID, target_tile)
	expect.call(
		int(_enemy_for_id(state, GuidedCombatScenario.TARGET_ENEMY_ID).get("hp", 0)) == 6
		and combat.cards_remaining_this_turn(state) == 1,
		"Pale Spark should deal 3 and visibly spend the first of two card plays"
	)
	state = _resolve_test_card(combat, state, GuidedCombatScenario.KILL_CARD_ID, target_tile)
	expect.call(
		int(_enemy_for_id(state, GuidedCombatScenario.TARGET_ENEMY_ID).get("hp", 0)) == 0,
		"Quick Stab should deal the exact remaining 6 damage and kill the authored target"
	)
	expect.call(
		int(state.get("death_bonus_card_plays_this_turn", 0)) == 1
		and combat.cards_remaining_this_turn(state) == 1,
		"The real enemy-death mechanic should refund one play after the second base play is spent"
	)
	state = _resolve_test_card(combat, state, GuidedCombatScenario.REFUND_CARD_ID, INVALID_TILE)
	expect.call(
		combat.cards_remaining_this_turn(state) == 0
		and int((state.get("player", {}) as Dictionary).get("block", 0)) == 6,
		"Brace should spend the refunded play through normal card resolution and grant its real 6 Block"
	)
	var support_before: Dictionary = _enemy_for_id(state, GuidedCombatScenario.SUPPORT_ENEMY_ID)
	var support_actions: Array = (support_before.get("intent", {}) as Dictionary).get("actions", []) as Array
	expect.call(
		support_actions.size() == 2
		and str((support_actions[0] as Dictionary).get("type", "")) == "move_toward"
		and str((support_actions[1] as Dictionary).get("type", "")) == "melee",
		"The inspected support crawler should visibly promise the same move-and-attack sequence used after Pass"
	)
	var scheduled_state: Dictionary = combat.finish_player_activation(state)
	var scheduled_order: Array[Dictionary] = combat.current_turn_order(scheduled_state, 2)
	expect.call(
		scheduled_order.size() >= 2
		and str(scheduled_order[0].get("kind", "")) == "enemy"
		and int(scheduled_order[0].get("enemy_id", -1)) == GuidedCombatScenario.SUPPORT_ENEMY_ID
		and int(scheduled_order[0].get("time", -1)) == GuidedCombatScenario.SUPPORT_FIRST_ACTIVATION_TIME
		and str(scheduled_order[1].get("kind", "")) == "player"
		and int(scheduled_order[1].get("time", -1)) == 15,
		"The support crawler should act before the player's clock-15 return without relying on exact-tie policy"
	)
	var phase_result: Dictionary = combat.advance_to_next_player_turn_with_steps(scheduled_state)
	var after_enemy_turn: Dictionary = phase_result.get("state", {}) as Dictionary
	var player_after_enemy: Dictionary = after_enemy_turn.get("player", {}) as Dictionary
	var support_attack_used_block: bool = false
	for step_var: Variant in phase_result.get("steps", []):
		if typeof(step_var) != TYPE_DICTIONARY:
			continue
		var step: Dictionary = step_var as Dictionary
		if (
			str(step.get("kind", "")) == "melee"
			and str(step.get("actor_key", "")) == "enemy_%d" % GuidedCombatScenario.SUPPORT_ENEMY_ID
			and int(step.get("block_loss", 0)) == 5
		):
			support_attack_used_block = true
	expect.call(
		support_attack_used_block
		and int(player_after_enemy.get("hp", 0)) == int((state.get("player", {}) as Dictionary).get("hp", 0))
		and int(player_after_enemy.get("block", 0)) == 0,
		"Passing lets the inspected crawler consume 5 Block. Health stays unchanged and any remaining Block clears on the next turn"
	)
	expect.call(str(combat.combat_outcome(state)).is_empty(), "A support crawler should remain alive for the free-play handoff")

	var dismissed_run: Dictionary = GuidedCombatScenario.mark_run_eligible({
		"progression": ContextualCombatTutorial.dismiss_tutorial(_active_progression()),
	})
	expect.call(
		GuidedCombatScenario.prepare_for_run(dismissed_run, base_state) == base_state,
		"Dismissed tutorials should leave normal generated combat untouched"
	)


static func _test_authored_scenario_preserves_equipment_pity(expect: Callable) -> void:
	var engine := RunEngine.new()
	var progression: Dictionary = ProgressionStore.prepare_for_new_run(ProgressionStore.default_data())
	var eligible_run: Dictionary = engine.create_new_run(90211, progression)
	# A checkpoint from before the opening reserve still keeps the original lesson.
	eligible_run.erase(RunEngine.FIRST_COMBAT_WON_KEY)
	eligible_run["equipment_drop_misses"] = RunEngine.EQUIPMENT_DROP_PITY_MISSES
	eligible_run = GuidedCombatScenario.mark_run_eligible(eligible_run)
	var combat_coord := Vector2i(999, 999)
	for candidate: Vector2i in engine.available_moves(eligible_run):
		if str(engine.room_metadata(eligible_run, candidate).get("type", "")) == "combat":
			combat_coord = candidate
			break
	expect.call(combat_coord != Vector2i(999, 999), "The first-run fixture should expose an eligible combat room")
	var authored_run: Dictionary = engine.move_to_room(eligible_run, combat_coord)
	var authored_combat: Dictionary = authored_run.get("combat_state", {}) as Dictionary
	expect.call(GuidedCombatScenario.is_authored(authored_combat), "The equipment-pity fixture should enter the authored tutorial")
	expect.call(
		int(authored_run.get("equipment_drop_misses", -1)) == RunEngine.EQUIPMENT_DROP_PITY_MISSES,
		"Replacing a forced equipment roll with the teaching room must preserve equipment pity"
	)
	expect.call(
		not _combat_loot_has_kind(authored_combat, "equipment"),
		"The deterministic teaching room should remain free of random equipment clutter"
	)

	var ordinary_run: Dictionary = engine.create_new_run(90211, ContextualCombatTutorial.dismiss_tutorial(progression))
	ordinary_run["equipment_drop_misses"] = RunEngine.EQUIPMENT_DROP_PITY_MISSES
	var ordinary_combat_run: Dictionary = engine.move_to_room(ordinary_run, combat_coord)
	expect.call(
		int(ordinary_combat_run.get("equipment_drop_misses", -1)) == 0,
		"The same forced roll in ordinary combat should still reset equipment pity"
	)
	expect.call(
		_combat_loot_has_kind(ordinary_combat_run.get("combat_state", {}) as Dictionary, "equipment"),
		"Ordinary combat should still present the forced equipment drop"
	)


static func _test_blocked_feedback_clears_only_on_phase_change(expect: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var prompt: Control = ContextualCombatPrompt.new()
	tree.root.add_child(prompt)
	var cancel_definition: Dictionary = ContextualCombatTutorial.phase_definition(ContextualCombatTutorial.PHASE_CANCEL_CARD)
	var target_definition: Dictionary = ContextualCombatTutorial.phase_definition(ContextualCombatTutorial.PHASE_SELECT_TARGET)
	prompt.call("configure", cancel_definition, [Rect2(Vector2(100.0, 100.0), Vector2(80.0, 80.0))], [], false)
	prompt.call("show_blocked", "Use Cancel first.")
	var blocked_until: int = int(prompt.get("_blocked_until_msec"))
	var feedback: Label = prompt.get("_feedback") as Label
	expect.call(blocked_until > 0, "Blocked input should begin a visible error-accent window")
	expect.call(feedback.visible and feedback.text == "Use Cancel first.", "Blocked input should explain the rejected action")

	prompt.call("update_geometry", [Rect2(Vector2(110.0, 100.0), Vector2(80.0, 80.0))], [])
	expect.call(
		int(prompt.get("_blocked_until_msec")) == blocked_until and feedback.visible and feedback.text == "Use Cancel first.",
		"Same-phase geometry refreshes should preserve both blocked accent and explanation"
	)
	prompt.call("configure", cancel_definition, [Rect2(Vector2(120.0, 100.0), Vector2(80.0, 80.0))], [], false)
	expect.call(
		int(prompt.get("_blocked_until_msec")) == blocked_until and feedback.visible and feedback.text == "Use Cancel first.",
		"Same-phase presentation refreshes should preserve both blocked accent and explanation"
	)

	prompt.call("configure", target_definition, [Rect2(Vector2(300.0, 220.0), Vector2(80.0, 80.0))], [], false)
	expect.call(
		int(prompt.get("_blocked_until_msec")) == 0 and not feedback.visible,
		"A successful transition to a new tutorial phase should clear the prior error accent and explanation immediately"
	)
	prompt.free()


# Proof-only frame defaults: production receives these deltas through _process.
const PROMPT_FRAME_SECONDS: float = 1.0 / 60.0
const PROMPT_STALL_MSEC: int = 950

static func _test_blocked_frame_clock(expect: Callable) -> void:
	preload("res://tests/suites/contextual_combat_prompt_clock_suite.gd").run(expect)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var clock = preload("res://tests/helpers/presentation_test_clock.gd")
	for reduced: bool in [false, true]:
		var prompt: Control = clock.mutated_script(ContextualCombatPrompt).new()
		tree.root.add_child(prompt)
		prompt.set_process(false)
		prompt.configure(ContextualCombatTutorial.phase_definition(ContextualCombatTutorial.PHASE_CANCEL_CARD), [], [], reduced)
		prompt.show_blocked("Use Cancel first.")
		var feedback: Label = prompt.get("_feedback")
		# Reproduce the reported native stall exactly. No frame has been drawn.
		OS.delay_msec(PROMPT_STALL_MSEC)
		prompt._process(PROMPT_FRAME_SECONDS)
		expect.call(feedback.visible, "Blocked explanation survives a 950 ms stall before its first draw")
		expect.call(is_zero_approx(float(prompt.get("_presentation_seconds"))), "Undrawn prompt consumes no presentation delta")
		# Dummy renderer does not emit draw; supply the actual production signals.
		prompt.draw.emit()
		feedback.draw.emit()
		for frame: int in range(1, 54):
			prompt._process(PROMPT_FRAME_SECONDS)
			expect.call(feedback.visible == (frame < 53), "Blocked explanation keeps the old steady-60-fps hide frame 54 (submitted=%d reduced=%s)" % [frame + 1, reduced])
			if frame == 48: expect.call(feedback.visible, "Stalled explanation remains visible for at least 0.8 s of later frames")
		prompt.show_blocked("Use Cancel first.")
		# Even a previously drawn parent cannot consume a new, undrawn message.
		for _frame: int in range(10):
			prompt._process(0.95)
			expect.call(feedback.visible and not bool(prompt.get("_blocked_has_drawn")), "Repeated blocked input waits for its own first draw")
		feedback.draw.emit()
		var before: float = float(prompt.get("_presentation_seconds"))
		prompt._process(0.95)
		expect.call(is_equal_approx(float(prompt.get("_presentation_seconds")) - before, 0.1) and feedback.visible, "Prompt pulse and feedback cap each drawn-frame delta at 0.1 s")
		prompt.free()
	print("BLOCKED PROMPT FRAME CLOCK: 950ms stall / first draw / 800ms visible / 54-frame cadence / 100ms cap / reduced motion checked")

static func _test_first_run_phase_derivation(expect: Callable) -> void:
	var scene: Node = _combat_fixture()
	scene.call("_guided_tutorial_reconcile_phase")
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_SELECT_PLAYER,
		"A fresh first-run combat should begin by selecting the player"
	)

	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_CHOOSE_MOVE)
	scene.set("_player_movement_selected", false)
	scene.call("_guided_tutorial_reconcile_phase")
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_SELECT_PLAYER,
		"Reloading without a transient movement selection should safely return to selecting the player"
	)

	var progression: Dictionary = scene.get("_progression") as Dictionary
	progression = ContextualCombatTutorial.complete_milestone(progression, ContextualCombatTutorial.MILESTONE_MOVE)
	scene.set("_progression", progression)
	scene.set("_guided_tutorial_phase_id", "")
	scene.call("_guided_tutorial_reconcile_phase")
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_INSPECT_ENEMY,
		"A resumed run should derive the first incomplete lesson from committed milestones"
	)

	for milestone_id: String in [
		ContextualCombatTutorial.MILESTONE_INTENT,
		ContextualCombatTutorial.MILESTONE_PLAYS,
		ContextualCombatTutorial.MILESTONE_CANCEL,
		ContextualCombatTutorial.MILESTONE_FIRST_CARD,
		ContextualCombatTutorial.MILESTONE_FIRST_PLAY,
		ContextualCombatTutorial.MILESTONE_KILL_CARD,
		ContextualCombatTutorial.MILESTONE_KILL_REFUND,
		ContextualCombatTutorial.MILESTONE_REFUND_CARD,
		ContextualCombatTutorial.MILESTONE_CLOCK,
		ContextualCombatTutorial.MILESTONE_PASS,
		ContextualCombatTutorial.MILESTONE_CORE,
	]:
		progression = ContextualCombatTutorial.complete_milestone(progression, milestone_id)
	scene.set("_progression", progression)
	scene.set("_guided_tutorial_phase_id", "")
	scene.call("_guided_tutorial_reconcile_phase")
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")).is_empty(),
		"After the combat lesson, the guide should wait quietly for a real reward decision"
	)

	var reward_run_state: Dictionary = scene.get("_run_state") as Dictionary
	reward_run_state["mode"] = "reward"
	reward_run_state["pending_reward"] = {"cards": ["quick_stab"], "heal_amount": 0}
	scene.set("_run_state", reward_run_state)
	scene.call("_guided_tutorial_reconcile_phase")
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_CHOOSE_REWARD,
		"The reward lesson should appear only when the reward decision exists"
	)

	progression = ContextualCombatTutorial.complete_milestone(progression, ContextualCombatTutorial.MILESTONE_REWARD)
	scene.set("_progression", progression)
	scene.set("_guided_tutorial_phase_id", "")
	var room_run_state: Dictionary = scene.get("_run_state") as Dictionary
	room_run_state["mode"] = "room"
	scene.set("_run_state", room_run_state)
	scene.set("_exit_destinations_by_tile", {Vector2i(1, 3): Vector2i(0, 1)})
	scene.call("_guided_tutorial_reconcile_phase")
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_CHOOSE_PATH,
		"The path lesson should derive when an actual doorway choice is available"
	)

	progression = ContextualCombatTutorial.complete_milestone(progression, ContextualCombatTutorial.MILESTONE_PATH)
	scene.set("_progression", progression)
	scene.set("_guided_tutorial_phase_id", "")
	scene.call("_guided_tutorial_reconcile_phase")
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_COMPLETE,
		"Completing every demonstrated action should derive the explicit final acknowledgement"
	)
	scene.free()


static func _test_hard_gate_blocks_wrong_actions_without_mutation(expect: Callable) -> void:
	var scene: Node = _combat_fixture()
	var prompt := TutorialPromptStub.new()
	scene.add_child(prompt)
	scene.set("_contextual_combat_prompt", prompt)
	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_SELECT_PLAYER)

	expect.call(bool(scene.call("_guided_tutorial_hard_gate_active")), "A visible active guide phase should hard-gate gameplay input")
	expect.call(bool(scene.call("_guided_tutorial_board_tile_allowed", PLAYER_TILE)), "The spotlighted player tile should remain actionable")
	expect.call(not bool(scene.call("_guided_tutorial_board_tile_allowed", WRONG_TILE)), "An unrelated board tile should be rejected by the hard gate")
	expect.call(not bool(scene.call("_guided_tutorial_card_allowed", 0)), "Cards should remain gated during the movement lesson")

	var run_before: Dictionary = (scene.get("_run_state") as Dictionary).duplicate(true)
	var combat_before: Dictionary = (scene.get("_combat_state") as Dictionary).duplicate(true)
	var phase_before: String = str(scene.get("_guided_tutorial_phase_id"))
	scene.call("_on_board_tile_clicked", WRONG_TILE)
	scene.call("_on_card_pressed", 0)
	expect.call((scene.get("_run_state") as Dictionary) == run_before, "A blocked tile or card should not mutate run state")
	expect.call((scene.get("_combat_state") as Dictionary) == combat_before, "A blocked tile or card should not mutate combat state")
	expect.call(int(scene.get("_selected_card_index")) == -1, "A blocked card should not create a transient selection")
	expect.call(not bool(scene.get("_player_movement_selected")), "A blocked tile should not create a movement selection")
	expect.call(str(scene.get("_guided_tutorial_phase_id")) == phase_before, "Wrong input should never advance the guide")
	expect.call(prompt.blocked_messages.size() == 2, "Each blocked action should produce immediate contextual feedback")
	scene.free()


static func _test_authored_reload_phase_reconstruction(expect: Callable) -> void:
	var scene: Node = _combat_fixture()
	var progression: Dictionary = scene.get("_progression") as Dictionary
	for milestone_id: String in [
		ContextualCombatTutorial.MILESTONE_MOVE,
		ContextualCombatTutorial.MILESTONE_INTENT,
		ContextualCombatTutorial.MILESTONE_PLAYS,
		ContextualCombatTutorial.MILESTONE_CANCEL,
		ContextualCombatTutorial.MILESTONE_FIRST_CARD,
	]:
		progression = ContextualCombatTutorial.complete_milestone(progression, milestone_id)
	scene.set("_progression", progression)
	scene.set("_guided_tutorial_phase_id", "")
	scene.call("_guided_tutorial_reconcile_phase")
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_FIRST_PLAY,
		"Reload after Pale Spark should reconstruct the real one-play acknowledgement"
	)
	progression = ContextualCombatTutorial.complete_milestone(progression, ContextualCombatTutorial.MILESTONE_FIRST_PLAY)
	scene.set("_progression", progression)
	scene.set("_guided_tutorial_phase_id", "")
	scene.call("_guided_tutorial_reconcile_phase")
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_SELECT_KILL_CARD,
		"Reload after reading the first spend should return to the prescribed Quick Stab"
	)
	progression = ContextualCombatTutorial.complete_milestone(progression, ContextualCombatTutorial.MILESTONE_KILL_CARD)
	scene.set("_progression", progression)
	scene.set("_guided_tutorial_phase_id", "")
	scene.call("_guided_tutorial_reconcile_phase")
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_KILL_REFUND,
		"Reload after the scripted kill should preserve the refund explanation"
	)
	progression = ContextualCombatTutorial.complete_milestone(progression, ContextualCombatTutorial.MILESTONE_KILL_REFUND)
	scene.set("_progression", progression)
	scene.set("_guided_tutorial_phase_id", "")
	scene.call("_guided_tutorial_reconcile_phase")
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_SELECT_REFUND_CARD,
		"Reload after reading the refund should return to the prescribed Brace play"
	)
	progression = ContextualCombatTutorial.complete_milestone(progression, ContextualCombatTutorial.MILESTONE_REFUND_CARD)
	scene.set("_progression", progression)
	scene.set("_guided_tutorial_phase_id", "")
	scene.call("_guided_tutorial_reconcile_phase")
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_TURN_CLOCK,
		"Reload after spending the refund should continue at the Turn Clock"
	)
	scene.free()


static func _test_action_only_advancement(expect: Callable) -> void:
	var scene: Node = _combat_fixture()
	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_INSPECT_ENEMY)
	var display_only_progression: Dictionary = scene.get("_progression") as Dictionary
	expect.call(
		not ContextualCombatTutorial.has_completed(display_only_progression, ContextualCombatTutorial.MILESTONE_INTENT),
		"Displaying an instruction should not persist its milestone"
	)

	var non_gameplay_run_state: Dictionary = scene.get("_run_state") as Dictionary
	non_gameplay_run_state["mode"] = "test_fixture"
	scene.set("_run_state", non_gameplay_run_state)
	scene.call("_on_board_tile_hovered", ENEMY_TILE)
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_CONFIRM_INTENT,
		"Inspecting the highlighted enemy should reach a stable acknowledgement instead of auto-dismissal"
	)
	expect.call(
		not ContextualCombatTutorial.has_completed(scene.get("_progression") as Dictionary, ContextualCombatTutorial.MILESTONE_INTENT),
		"Hovering an enemy should not count as reading the intent until the player acknowledges it"
	)

	var revision_before: int = int((scene.get("_progression") as Dictionary).get("progression_revision", 0))
	scene.call("_on_contextual_combat_prompt_completed", ContextualCombatTutorial.PHASE_TURN_CLOCK)
	expect.call(
		int((scene.get("_progression") as Dictionary).get("progression_revision", 0)) == revision_before,
		"A stale prompt completion signal should not advance another phase"
	)

	# Keep the integration hook focused on profile state; committed run-state
	# checkpoint behavior has its own save-boundary coverage.
	scene.set("_run_state", {})
	scene.call("_on_contextual_combat_prompt_completed", ContextualCombatTutorial.PHASE_CONFIRM_INTENT)
	expect.call(
		ContextualCombatTutorial.has_completed(scene.get("_progression") as Dictionary, ContextualCombatTutorial.MILESTONE_INTENT),
		"The explicit acknowledgement action should commit the enemy-intent milestone"
	)
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_CARD_PLAYS,
		"Acknowledging enemy intent should first explain the two-play counter"
	)
	scene.free()


static func _test_intent_confirmation_pins_exact_enemy_evidence(expect: Callable) -> void:
	var scene: Node = _combat_fixture()
	var combat_state: Dictionary = (scene.get("_combat_state") as Dictionary).duplicate(true)
	var enemies: Array = (combat_state.get("enemies", []) as Array).duplicate(true)
	enemies.append({"id": 2, "type": "crawler", "pos": OTHER_ENEMY_TILE, "hp": 12, "max_hp": 12})
	combat_state["enemies"] = enemies
	scene.set("_combat_state", combat_state)
	scene.set("_preview_combat_state", combat_state.duplicate(true))
	var fixture_run_state: Dictionary = (scene.get("_run_state") as Dictionary).duplicate(true)
	fixture_run_state["mode"] = "test_fixture"
	fixture_run_state["combat_state"] = combat_state.duplicate(true)
	scene.set("_run_state", fixture_run_state)
	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_INSPECT_ENEMY)

	scene.call("_on_board_tile_hovered", ENEMY_TILE)
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_CONFIRM_INTENT,
		"Inspecting one enemy should enter the explicit intent-confirmation phase"
	)
	expect.call(
		scene.get("_guided_tutorial_intent_enemy_tile") == ENEMY_TILE,
		"Intent confirmation should pin the exact enemy tile that supplied the evidence"
	)
	var progression_revision: int = int((scene.get("_progression") as Dictionary).get("progression_revision", 0))

	scene.call("_on_board_tile_hovered", INVALID_TILE)
	expect.call(scene.get("_hovered_board_tile") == ENEMY_TILE, "Leaving the board should preserve the pinned enemy-intent evidence")
	scene.call("_on_board_tile_hovered", OTHER_ENEMY_TILE)
	expect.call(scene.get("_hovered_board_tile") == ENEMY_TILE, "Hovering another enemy should not replace the pinned intent evidence")
	expect.call(
		scene.get("_guided_tutorial_intent_enemy_tile") == ENEMY_TILE,
		"Invalid or competing hover input should not change the pinned tutorial enemy"
	)
	var allowed_tiles: Array[Vector2i] = scene.call("_guided_tutorial_allowed_board_tiles") as Array[Vector2i]
	expect.call(allowed_tiles == _tiles([ENEMY_TILE]), "The hard gate should retain only the enemy whose intent is awaiting confirmation")
	expect.call(
		int((scene.get("_progression") as Dictionary).get("progression_revision", 0)) == progression_revision
		and not ContextualCombatTutorial.has_completed(scene.get("_progression") as Dictionary, ContextualCombatTutorial.MILESTONE_INTENT),
		"Hovering away from pinned evidence should neither persist nor complete the intent lesson"
	)

	scene.set("_run_state", {})
	scene.call("_on_contextual_combat_prompt_completed", ContextualCombatTutorial.PHASE_CONFIRM_INTENT)
	expect.call(
		ContextualCombatTutorial.has_completed(scene.get("_progression") as Dictionary, ContextualCombatTutorial.MILESTONE_INTENT),
		"Only Continue should commit the pinned enemy-intent lesson"
	)
	expect.call(
		str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_CARD_PLAYS,
		"Continue should advance from pinned intent to the two-play explanation"
	)
	expect.call(scene.get("_guided_tutorial_intent_enemy_tile") == INVALID_TILE, "Leaving intent confirmation should clear its pinned enemy tile")
	expect.call(scene.get("_hovered_board_tile") == INVALID_TILE, "Continue should clear the tutorial-owned enemy hover evidence")
	scene.call("_on_board_tile_hovered", OTHER_ENEMY_TILE)
	expect.call(scene.get("_hovered_board_tile") == OTHER_ENEMY_TILE, "After confirmation, normal hover evidence should no longer be pinned")
	scene.free()

	var dismiss_scene: Node = _combat_fixture()
	dismiss_scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_CONFIRM_INTENT)
	dismiss_scene.set("_guided_tutorial_intent_enemy_tile", ENEMY_TILE)
	dismiss_scene.set("_hovered_board_tile", ENEMY_TILE)
	dismiss_scene.set("_run_state", {})
	dismiss_scene.call("_guided_tutorial_dismiss")
	expect.call(
		dismiss_scene.get("_guided_tutorial_intent_enemy_tile") == INVALID_TILE
		and dismiss_scene.get("_hovered_board_tile") == INVALID_TILE,
		"Dismissing from intent confirmation should clear both pinned and tutorial-owned hover evidence"
	)
	dismiss_scene.free()

	var restart_scene: Node = ReplayRunSceneHarness.new()
	restart_scene.set("_progression", _active_progression())
	restart_scene.set("_run_state", {})
	restart_scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_CONFIRM_INTENT)
	restart_scene.set("_guided_tutorial_intent_enemy_tile", ENEMY_TILE)
	restart_scene.set("_hovered_board_tile", ENEMY_TILE)
	restart_scene.call("_guided_tutorial_restart")
	expect.call(
		restart_scene.get("_guided_tutorial_intent_enemy_tile") == INVALID_TILE
		and restart_scene.get("_hovered_board_tile") == INVALID_TILE,
		"Restarting from intent confirmation should clear both pinned and tutorial-owned hover evidence"
	)
	restart_scene.free()


static func _test_intent_confirmation_owns_rendered_evidence(expect: Callable) -> void:
	var scene: Node = _combat_fixture(ReplayRunSceneHarness.new())
	var board := BoardPresentationStub.new()
	scene.add_child(board)
	scene.set("board_view", board)
	var prompt := TutorialPromptStub.new()
	scene.add_child(prompt)
	scene.set("_contextual_combat_prompt", prompt)

	var combat_state: Dictionary = (scene.get("_combat_state") as Dictionary).duplicate(true)
	var enemies: Array = (combat_state.get("enemies", []) as Array).duplicate(true)
	enemies.append({"id": 2, "type": "crawler", "pos": OTHER_ENEMY_TILE, "hp": 12, "max_hp": 12})
	combat_state["enemies"] = enemies
	scene.set("_combat_state", combat_state)
	scene.set("_preview_combat_state", combat_state.duplicate(true))
	var run_state: Dictionary = (scene.get("_run_state") as Dictionary).duplicate(true)
	run_state["combat_state"] = combat_state.duplicate(true)
	scene.set("_run_state", run_state)
	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_CONFIRM_INTENT)
	scene.set("_guided_tutorial_intent_enemy_tile", ENEMY_TILE)
	scene.set("_hovered_board_tile", OTHER_ENEMY_TILE)
	scene.set("_show_all_enemy_intents", true)

	scene.call("_refresh_stage_view")
	var threats: Array = board.last_presentation.get("enemy_threat_previews", []) as Array
	var pinned_enemy_key: String = str(scene.call("_enemy_key", enemies[0] as Dictionary))
	expect.call(board.submission_count == 1, "The intent evidence fixture should submit a real board presentation")
	expect.call(
		threats.size() == 1 and str((threats[0] as Dictionary).get("enemy_key", "")) == pinned_enemy_key,
		"Intent confirmation should render only the pinned enemy even when Show All Intents was already enabled"
	)
	expect.call(not bool(board.last_presentation.get("show_all_enemy_intents", true)), "Pinned intent confirmation should temporarily suppress the global show-all presentation")

	var intent_toggle := Button.new()
	intent_toggle.toggle_mode = true
	intent_toggle.set_pressed_no_signal(true)
	scene.add_child(intent_toggle)
	scene.set("_enemy_intent_toggle_button", intent_toggle)
	scene.call("_on_enemy_intent_toggle_toggled", false)
	expect.call(bool(scene.get("_show_all_enemy_intents")) and intent_toggle.button_pressed, "The intent button should not alter global intent state during confirmation")
	var keyboard_toggle := InputEventKey.new()
	keyboard_toggle.pressed = true
	keyboard_toggle.keycode = KEY_I
	expect.call(bool(scene.call("_is_enemy_intent_shortcut_event", keyboard_toggle)), "The keyboard fixture should exercise the same I-key intent-toggle command")
	expect.call(bool(scene.call("_guided_tutorial_hard_gate_active")), "The keyboard intent-toggle command should remain under the confirmation hard gate")
	scene.call("_refresh_stage_view")
	threats = board.last_presentation.get("enemy_threat_previews", []) as Array
	expect.call(
		threats.size() == 1 and str((threats[0] as Dictionary).get("enemy_key", "")) == pinned_enemy_key,
		"Rejected button or keyboard toggle commands must leave only the pinned enemy rendered"
	)
	scene.free()

	var keyboard_scene: Node = _attached_combat_fixture()
	expect.call(keyboard_scene != null, "The focused integration runner should provide a live viewport for keyboard dispatch")
	if keyboard_scene != null:
		var keyboard_prompt := TutorialPromptStub.new()
		keyboard_scene.add_child(keyboard_prompt)
		keyboard_scene.set("_contextual_combat_prompt", keyboard_prompt)
		keyboard_scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_CONFIRM_INTENT)
		keyboard_scene.set("_guided_tutorial_intent_enemy_tile", ENEMY_TILE)
		keyboard_scene.set("_hovered_board_tile", ENEMY_TILE)
		keyboard_scene.set("_show_all_enemy_intents", true)
		keyboard_scene.call("_input", keyboard_toggle)
		expect.call(bool(keyboard_scene.get("_show_all_enemy_intents")), "The I-key should not alter global intent state during confirmation")
		expect.call(
			str(keyboard_scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_CONFIRM_INTENT
			and keyboard_scene.get("_guided_tutorial_intent_enemy_tile") == ENEMY_TILE,
			"The I-key should preserve the exact pinned confirmation evidence"
		)
		expect.call(keyboard_prompt.blocked_messages.size() == 1, "The rejected I-key should provide immediate tutorial feedback")
		keyboard_scene.free()


static func _test_normal_card_preview_preserves_action_focus_color(expect: Callable) -> void:
	var scene: Node = _combat_fixture(ReplayRunSceneHarness.new())
	var board := BoardPresentationStub.new()
	scene.add_child(board)
	scene.set("board_view", board)

	var combat_state: Dictionary = (scene.get("_combat_state") as Dictionary).duplicate(true)
	var deck: Dictionary = (combat_state.get("deck", {}) as Dictionary).duplicate(true)
	deck["hand"] = [GuidedCombatScenario.KILL_CARD_ID]
	combat_state["deck"] = deck
	scene.set("_combat_state", combat_state)
	scene.set("_preview_combat_state", combat_state.duplicate(true))
	var run_state: Dictionary = (scene.get("_run_state") as Dictionary).duplicate(true)
	run_state["combat_state"] = combat_state.duplicate(true)
	scene.set("_run_state", run_state)
	scene.set("_guided_tutorial_phase_id", "")
	scene.set("_selected_card_index", 0)
	scene.set("_pending_actions", [{"type": "melee", "damage": 11, "range": 1}])
	scene.set("_pending_action_index", 0)
	scene.set("_pending_target_tiles", _tiles([ENEMY_TILE]))
	scene.set("_hovered_board_tile", INVALID_TILE)
	scene.set("_turn_order_hovered_enemy_key", "")

	scene.call("_refresh_stage_view")
	expect.call(board.submission_count == 1, "The normal card-preview fixture should submit a real board presentation")
	expect.call(
		board.last_presentation.get("focus_actor_color", Color.TRANSPARENT) == Color("f08c53"),
		"A normal attack preview should retain its action-specific actor-focus color when no turn-order enemy is hovered"
	)
	scene.free()


static func _test_forced_tutorial_blocks_skill_surfaces(expect: Callable) -> void:
	var scene: Node = _combat_fixture()
	var prompt := TutorialPromptStub.new()
	scene.add_child(prompt)
	scene.set("_contextual_combat_prompt", prompt)
	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_CORE_COMPLETE)

	var skill_scrim := ColorRect.new()
	skill_scrim.visible = false
	scene.add_child(skill_scrim)
	scene.set("_skill_status_scrim", skill_scrim)
	var skill_popover := PanelContainer.new()
	skill_popover.visible = false
	skill_scrim.add_child(skill_popover)
	scene.set("_skill_status_popover", skill_popover)
	scene.set("_skill_status_selected_id", "rehearsed_escape")
	var hand_box: Control = HandFanContainerScript.new()
	scene.add_child(hand_box)
	scene.set("hand_box", hand_box)

	var combat_state: Dictionary = (scene.get("_combat_state") as Dictionary).duplicate(true)
	combat_state["skill_ids"] = ["rehearsed_escape"]
	var deck: Dictionary = (combat_state.get("deck", {}) as Dictionary).duplicate(true)
	deck["hand"] = ["field_suture"]
	combat_state["deck"] = deck
	scene.set("_combat_state", combat_state)
	scene.set("_preview_combat_state", combat_state.duplicate(true))
	var run_state: Dictionary = (scene.get("_run_state") as Dictionary).duplicate(true)
	run_state["combat_state"] = combat_state.duplicate(true)
	scene.set("_run_state", run_state)
	expect.call(str(scene.call("_skill_hud_status", "rehearsed_escape")) == "READY", "The fixture should offer a genuinely ready manual ability")
	expect.call(not bool(scene.call("_combat_skill_is_activatable", "rehearsed_escape")), "A forced tutorial phase should make even a ready manual ability unavailable")

	var combat_before: Dictionary = combat_state.duplicate(true)
	var run_before: Dictionary = run_state.duplicate(true)
	var phase_before: String = str(scene.get("_guided_tutorial_phase_id"))
	scene.call("_toggle_skill_status_popover")
	expect.call(not skill_scrim.visible and not skill_popover.visible, "The Abilities popover should not open during a forced tutorial action")
	scene.call("_on_skill_status_action_pressed")
	scene.call("_on_combat_skill_pressed", "rehearsed_escape")
	expect.call((scene.get("_combat_state") as Dictionary) == combat_before, "Blocked manual ability input should not mutate committed combat state")
	expect.call((scene.get("_run_state") as Dictionary) == run_before, "Blocked manual ability input should not mutate the run checkpoint")
	expect.call(str(scene.get("_combat_skill_card_selection_zone")).is_empty(), "Blocked abilities should not open a follow-up card-selection surface")
	expect.call(not bool(((scene.get("_combat_state") as Dictionary).get("skill_flags", {}) as Dictionary).get("burn_preserve_armed", false)), "Blocked Rehearsed Escape should not become armed")
	expect.call(str(scene.get("_guided_tutorial_phase_id")) == phase_before, "Blocked ability input should preserve the exact tutorial phase")
	expect.call(not skill_scrim.visible and not skill_popover.visible, "Direct manual activation should also leave the Abilities popover closed")
	expect.call(prompt.blocked_messages.size() >= 2, "Popover and direct ability attempts should each provide tutorial-blocked feedback")
	scene.free()


static func _test_controller_candidate_filtering(expect: Callable) -> void:
	var scene: Node = _combat_fixture()
	var board := BoardNavigationStub.new()
	board.navigable_tiles = _tiles([PLAYER_TILE, MOVE_TILE, WRONG_TILE])
	scene.add_child(board)
	scene.set("board_view", board)

	var grimoire := Button.new()
	var loadout := Button.new()
	var menu := Button.new()
	for button: Button in [grimoire, loadout, menu]:
		button.visible = true
		button.disabled = false
		scene.add_child(button)
	scene.set("grimoire_button", grimoire)
	scene.set("loadout_button", loadout)
	scene.set("menu_button", menu)
	# kb-03 includes piles and turn-order slots in ordinary header navigation.
	for property: String in ["draw_pile", "discard_pile", "burn_pile"]:
		var pile := PanelContainer.new()
		scene.add_child(pile)
		scene.set(property, pile)
	var turn_order := Control.new()
	scene.add_child(turn_order)
	scene.set("_turn_order_bar", turn_order)
	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_CHOOSE_MOVE)
	scene.set("_player_movement_selected", true)
	scene.set("_player_movement_target_tiles", _tiles([MOVE_TILE]))

	var guided_board_tiles: Array[Vector2i] = scene.call("_controller_board_tiles") as Array[Vector2i]
	expect.call(guided_board_tiles == _tiles([MOVE_TILE]), "Controller board navigation should expose only the highlighted movement candidate")
	var guided_header: Array[Control] = scene.call("_controller_header_focus_controls") as Array[Control]
	expect.call(guided_header == _controls([menu]), "Controller header navigation should retain Menu while filtering unrelated utilities")

	var host: Control = scene.get("_contextual_combat_prompt_host") as Control
	host.visible = false
	# qa-54 (92112b075): releasing the guide preserves the pointer action's
	# offered targets. Unselected board inspection exposes the ordinary floor.
	var movement_board_tiles: Array[Vector2i] = scene.call("_controller_board_tiles") as Array[Vector2i]
	expect.call(movement_board_tiles == _tiles([MOVE_TILE]), "After the guide releases its gate, selected movement still offers only pointer-accepted targets")
	scene.set("_player_movement_selected", false)
	var normal_board_tiles: Array[Vector2i] = scene.call("_controller_board_tiles") as Array[Vector2i]
	expect.call(normal_board_tiles.has(WRONG_TILE), "Normal controller board candidates should return after the guide releases its gate")
	var normal_header: Array[Control] = scene.call("_controller_header_focus_controls") as Array[Control]
	expect.call(normal_header.has(grimoire) and normal_header.has(loadout) and normal_header.has(menu), "Normal header navigation should return after the guide releases its gate")
	scene.free()


static func _test_modal_suspension_and_resume(expect: Callable) -> void:
	var scene: Node = _combat_fixture()
	var prompt := TutorialPromptStub.new()
	scene.add_child(prompt)
	scene.set("_contextual_combat_prompt", prompt)
	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_CORE_COMPLETE)
	var menu := ColorRect.new()
	menu.visible = false
	scene.add_child(menu)
	scene.set("_menu_scrim", menu)

	scene.call("_refresh_contextual_combat_tutorial")
	var host: Control = scene.get("_contextual_combat_prompt_host") as Control
	expect.call(host.visible and prompt.configured_phase_id == ContextualCombatTutorial.PHASE_CORE_COMPLETE, "The active guide should render before a modal opens")

	menu.visible = true
	scene.call("_refresh_contextual_combat_tutorial")
	expect.call(not host.visible and prompt.clear_count > 0, "Opening a modal should suspend and clear the guide presentation")
	expect.call(str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_CORE_COMPLETE, "Modal suspension should preserve the exact pending guide phase")
	expect.call(not bool(scene.call("_guided_tutorial_hard_gate_active")), "A suspended guide should not gate modal input")

	menu.visible = false
	scene.call("_refresh_contextual_combat_tutorial")
	expect.call(host.visible and prompt.configure_count == 2, "Closing the modal should resume the same guide phase")
	expect.call(not ContextualCombatTutorial.has_completed(scene.get("_progression") as Dictionary, ContextualCombatTutorial.MILESTONE_CORE), "Suspending and resuming must not falsely complete a lesson")
	scene.free()


static func _test_path_map_targets_and_surface_switching(expect: Callable) -> void:
	var scene: Node = _attached_combat_fixture()
	if scene == null: return
	scene.set("use_real_tutorial_refresh", true)
	var state: Dictionary = RunEngine.new().create_new_run(PATH_TEST_SEED, ProgressionStore.default_data())
	# A real first run opens this section's map (and plays its intro) at the first waypoint, before the path lesson.
	state[RunEngine.MAP_INTRO_SECTIONS_KEY] = TypedArrays.integers([SectionMapGraph.active_section(state)])
	var destinations: Array[Vector2i] = RunEngine.new().available_moves(state)
	expect.call(not destinations.is_empty(), "Path fixture should have generated destinations")
	if destinations.is_empty():
		scene.free()
		return
	scene.set("_run_state", state)
	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_CHOOSE_PATH)
	scene.set("_guided_tutorial_started_logged", true)
	# Keep another genuinely reachable room outside the lesson's door mapping.
	scene.set("_exit_destinations_by_tile", {PLAYER_TILE: destinations[0]})
	var prompt := TutorialPromptStub.new()
	scene.add_child(prompt)
	scene.set("_contextual_combat_prompt", prompt)
	var board := PathBoardStub.new()
	scene.add_child(board)
	scene.set("board_view", board)
	var scrim := RunScene.LargeMapBackdrop.new()
	scrim.room_title = Label.new()
	scrim.add_child(scrim.room_title)
	scene.add_child(scrim)
	scene.set("_large_map_scrim", scrim)
	var panel := SectionMapPanel.new()
	panel.size = PATH_TEST_PANEL_SIZE
	panel.room_action_filter = Callable(scene, "_guided_tutorial_map_room_allowed")
	scrim.add_child(panel)
	scene.set("_large_map_view", panel)
	panel.target_geometry_changed.connect(Callable(scene, "_refresh_guided_tutorial_path_geometry"))
	panel.set_run_state(state)
	panel.get("_field").size = PATH_TEST_FIELD_SIZE
	panel.call("_layout_nodes")
	scene.call("_refresh_contextual_combat_tutorial")
	expect.call(not bool(scene.call("_contextual_combat_tutorial_suppressed")) and bool(scene.call("_guided_tutorial_hard_gate_active")), "The path lesson should remain visible and gated over the open map")
	_assert_path_map_rects(scene, panel, prompt, expect)
	expect.call((scene.call("_guided_tutorial_allowed_board_tiles") as Array).is_empty(), "The open map must not permit the board's hidden doors")
	expect.call(panel.can_activate_room(destinations[0]), "The mapped destination should remain actionable")
	expect.call(not panel.can_activate_room(state["current_room"]), "The current room must not become a travel target")
	if destinations.size() > 1:
		expect.call(not panel.can_activate_room(destinations[1]), "Even another reachable room must be rejected if no lesson door leads to it")
		var before: Dictionary = (scene.get("_run_state") as Dictionary).duplicate(true)
		scene.call("_on_large_map_room_selected", destinations[1])
		expect.call(scrim.visible and scene.get("_run_state") == before, "Rejecting an unmapped room should preserve the open map and run")
	panel.call("_toggle_scout")
	expect.call(not panel.scout_targeting, "The map's Scout action must not bypass the travel gate")
	var before_scout: Dictionary = (scene.get("_run_state") as Dictionary).duplicate(true)
	scene.call("_on_section_map_scout", destinations[0])
	expect.call(scene.get("_run_state") == before_scout, "The scene must also reject a direct Scout request during the path lesson")
	var initial_rects: Array = prompt.configured_spotlights.duplicate()
	panel.scroll_to(PATH_TEST_PAN)
	_assert_path_map_rects(scene, panel, prompt, expect)
	expect.call(prompt.configured_spotlights != initial_rects, "Path borders should follow the scrolling map")
	scene.get("_contextual_combat_prompt_host").visible = false
	panel.scroll_to(0.0)
	expect.call(scene.get("_contextual_combat_prompt_host").visible, "A late map layout should resume a prompt that initially had no room rects")
	panel.scale = PATH_TEST_SCALE
	panel.get("_field").size = PATH_TEST_FIELD_SIZE / PATH_TEST_SCALE
	panel.call("_layout_nodes")
	scene.call("_refresh_guided_tutorial_live_geometry")
	_assert_path_map_rects(scene, panel, prompt, expect)
	panel.focus_controller_on_current(scene.call("_guided_tutorial_path_destinations"))
	expect.call(panel.get_viewport().gui_get_focus_owner() == panel.node_buttons[destinations[0]], "Controller focus must start on a highlighted room")
	expect.call(prompt.configured_definition.get("pointer_text") == "Select a glowing room on the map to travel there.", "The open-map lesson should use the exact approved copy")
	# Closing and reopening through production methods must switch synchronously.
	scene.call("_close_large_map")
	expect.call(prompt.configured_spotlights == [scene.call("_guided_tutorial_tile_global_rect", PLAYER_TILE)], "Closing the map should restore the physical-door border immediately")
	expect.call((scene.call("_guided_tutorial_allowed_board_tiles") as Array) == [PLAYER_TILE], "Closed-map gating should preserve the physical-door action")
	expect.call(prompt.configured_definition.get("pointer_text") == "Select a glowing doorway. The map previews where each route leads.", "Closing the map should restore the existing doorway copy immediately")
	scene.call("_open_large_map")
	_assert_path_map_rects(scene, panel, prompt, expect)
	expect.call(prompt.configured_definition.get("pointer_text") == "Select a glowing room on the map to travel there.", "Reopening should restore map copy in the same call")
	# The exception belongs only to this lesson.
	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_CORE_COMPLETE)
	expect.call(bool(scene.call("_contextual_combat_tutorial_suppressed")), "The map should continue suppressing other lessons")
	expect.call(bool(scene.call("_guided_tutorial_map_room_allowed", destinations[0], true)), "Ordinary map scouting should return after the path restriction ends")
	# Existing saves can still present the zoomable legacy map through the same
	# large-map panel. Its rectangles must stay in that map's camera space too.
	var legacy_state: Dictionary = RunEngine.new().create_new_run(PATH_TEST_SEED, ProgressionStore.default_data(), false)
	var legacy_destinations: Array[Vector2i] = RunEngine.new().available_moves(legacy_state)
	expect.call(not legacy_destinations.is_empty(), "The legacy path fixture should offer a destination")
	if not legacy_destinations.is_empty():
		scene.set("_run_state", legacy_state)
		scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_CHOOSE_PATH)
		scene.set("_exit_destinations_by_tile", {PLAYER_TILE: legacy_destinations[0]})
		panel.set_run_state(legacy_state)
		var legacy: Control = panel.get("_legacy")
		legacy.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		legacy.size = PATH_TEST_PANEL_SIZE
		scene.call("_refresh_contextual_combat_tutorial")
		var legacy_rects: Dictionary = panel.selectable_room_global_rects(_tiles([legacy_destinations[0]]))
		expect.call(legacy_rects.size() == 1 and prompt.configured_spotlights == [(legacy_rects.values()[0] as Rect2).grow(8.0)], "Legacy maps should expose and highlight their selectable destination")
		legacy.call("set_camera_zoom", PATH_TEST_ZOOM)
		var zoomed_rects: Dictionary = panel.selectable_room_global_rects(_tiles([legacy_destinations[0]]))
		expect.call(not zoomed_rects.is_empty() and legacy_rects != zoomed_rects, "Legacy room rectangles should follow camera zoom")
		expect.call(prompt.configured_spotlights == [(zoomed_rects.values()[0] as Rect2).grow(8.0)], "Legacy zoom should update the border on the same frame")
		legacy.call("pan_camera", Vector2(-PATH_TEST_PAN, 0))
		var panned_rects: Dictionary = panel.selectable_room_global_rects(_tiles([legacy_destinations[0]]))
		expect.call(not panned_rects.is_empty() and panned_rects != zoomed_rects, "Legacy room rectangles should follow camera pan")
		panel.focus_controller_on_current(_tiles([legacy_destinations[0]]))
		expect.call(legacy.get("_hover_coord") == legacy_destinations[0], "Legacy controller focus should start on the highlighted destination")
	scene.free()


static func _assert_path_map_rects(scene: Node, panel: Control, prompt: TutorialPromptStub, expect: Callable) -> void:
	var destinations: Array[Vector2i] = scene.call("_guided_tutorial_path_destinations")
	var rooms: Dictionary = panel.call("selectable_room_global_rects", destinations)
	var expected: Array = []
	for coord: Vector2i in destinations:
		var button: Control = panel.get("node_buttons")[coord]
		var native_rect: Rect2 = button.get_global_rect().intersection(panel.get("_field").get_global_rect()).intersection(panel.get_global_rect())
		if native_rect.has_area():
			expect.call(rooms.get(coord) == native_rect, "The map must expose its actual visible native room rect")
			expected.append(native_rect.grow(8.0))
	expect.call(not expected.is_empty() and prompt.configured_spotlights == expected, "Each path border should match a selectable map-room rect with the existing 8 px padding")


static func _test_pause_focus_memory_lifetime(expect: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	for focus_case: String in ["missing", "freed", "present"]:
		var scene: Node = _combat_fixture(ReplayRunSceneHarness.new())
		scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_CORE_COMPLETE)
		var shell := Control.new()
		tree.root.add_child(shell)
		var launch := Button.new()
		shell.add_child(launch)
		var menu := ColorRect.new()
		menu.visible = false
		shell.add_child(menu)
		scene.set("_menu_scrim", menu)
		var dialog := PanelContainer.new()
		menu.add_child(dialog)
		scene.set("_menu_dialog", dialog)
		var action := Button.new()
		dialog.add_child(action)
		var settings := PanelContainer.new()
		settings.visible = false
		menu.add_child(settings)
		scene.set("_settings_panel", settings)
		if focus_case != "missing":
			var focus: Node = preload("res://scripts/modal_menu_focus.gd").new()
			focus.configure(scene, menu, dialog, settings)
			scene.set("_menu_focus", focus)
			if focus_case == "freed": focus.free()
		launch.grab_focus()
		var run_before: Dictionary = (scene.get("_run_state") as Dictionary).duplicate(true)
		var combat_before: Dictionary = (scene.get("_combat_state") as Dictionary).duplicate(true)
		var progression_before: Dictionary = (scene.get("_progression") as Dictionary).duplicate(true)
		scene.call("_open_menu_overlay")
		expect.call(menu.visible and dialog.visible, "Pause opens with %s focus memory" % focus_case)
		action.grab_focus()
		scene.call("_open_menu_overlay")
		scene.call("_close_menu_overlay")
		expect.call(not menu.visible, "Pause closes with %s focus memory" % focus_case)
		if focus_case == "present":
			expect.call(tree.root.gui_get_focus_owner() == launch, "Repeated pause open preserves the original return focus")
		expect.call(
			scene.get("_run_state") == run_before
			and scene.get("_combat_state") == combat_before
			and scene.get("_progression") == progression_before
			and scene.get("_guided_tutorial_phase_id") == ContextualCombatTutorial.PHASE_CORE_COMPLETE,
			"Pause focus lifetime preserves run, combat and progression with %s focus memory" % focus_case
		)
		scene.free()
		shell.free()
	print("GUIDED PAUSE FOCUS LIFETIME: missing / freed / present / repeated open / state preserved")


static func _test_pause_menu_cannot_bypass_optional_surface_gate(expect: Callable) -> void:
	var scene: Node = _combat_fixture(ReplayRunSceneHarness.new())
	scene.set("use_real_tutorial_refresh", true)
	var prompt := TutorialPromptStub.new()
	scene.add_child(prompt)
	scene.set("_contextual_combat_prompt", prompt)
	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_CORE_COMPLETE)

	var menu := ColorRect.new()
	menu.visible = false
	scene.add_child(menu)
	scene.set("_menu_scrim", menu)
	var menu_dialog := PanelContainer.new()
	menu.add_child(menu_dialog)
	scene.set("_menu_dialog", menu_dialog)
	var grimoire := ColorRect.new()
	grimoire.visible = false
	scene.add_child(grimoire)
	scene.set("_grimoire_scrim", grimoire)
	var character := ColorRect.new()
	character.visible = false
	scene.add_child(character)
	scene.set("_upgrade_scrim", character)

	scene.call("_refresh_contextual_combat_tutorial")
	var host: Control = scene.get("_contextual_combat_prompt_host") as Control
	expect.call(host.visible and prompt.configured_phase_id == ContextualCombatTutorial.PHASE_CORE_COMPLETE, "The exact guided prompt should be visible before pausing")
	var phase_before: String = str(scene.get("_guided_tutorial_phase_id"))
	var progression_before: Dictionary = (scene.get("_progression") as Dictionary).duplicate(true)

	scene.call("_open_menu_overlay")
	scene.call("_refresh_contextual_combat_tutorial")
	expect.call(menu.visible and not host.visible, "The pause menu should temporarily suspend the guided prompt")
	scene.call("_on_character_pressed")
	expect.call(not menu.visible, "A blocked Character request from pause should close the menu")
	expect.call(not character.visible, "A blocked Character request should not open its overlay")
	expect.call(host.visible and prompt.configured_phase_id == phase_before, "Closing pause after blocked Character should resume the exact prompt")
	expect.call(str(scene.get("_guided_tutorial_phase_id")) == phase_before, "Blocked Character navigation should not change the tutorial phase")

	scene.call("_open_menu_overlay")
	scene.call("_refresh_contextual_combat_tutorial")
	expect.call(menu.visible and not host.visible, "The guide should suspend again when pause is reopened")
	scene.call("_on_grimoire_button_pressed")
	expect.call(not menu.visible, "A blocked Grimoire request from pause should close the menu")
	expect.call(not grimoire.visible, "A blocked Grimoire request should not open its overlay")
	expect.call(host.visible and prompt.configured_phase_id == phase_before, "Closing pause after blocked Grimoire should resume the exact prompt")
	expect.call(str(scene.get("_guided_tutorial_phase_id")) == phase_before, "Blocked Grimoire navigation should not change the tutorial phase")
	expect.call((scene.get("_progression") as Dictionary) == progression_before, "Blocked pause-menu detours should not advance or persist tutorial progress")
	expect.call(
		prompt.blocked_messages.size() == 2
		and prompt.blocked_messages[0].contains("character")
		and prompt.blocked_messages[1].contains("Grimoire"),
		"Each blocked pause-menu destination should explain why the guided action still has priority"
	)
	scene.free()


static func _test_pre_battle_actions_cannot_bypass_visible_completion_gate(expect: Callable) -> void:
	var scene: Node = _combat_fixture(ReplayRunSceneHarness.new())
	scene.set("use_real_tutorial_refresh", true)
	var prompt := TutorialPromptStub.new()
	scene.add_child(prompt)
	scene.set("_contextual_combat_prompt", prompt)
	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_COMPLETE)
	var host: Control = scene.get("_contextual_combat_prompt_host") as Control

	var pre_battle := ColorRect.new()
	pre_battle.visible = true
	scene.add_child(pre_battle)
	scene.set("_pre_battle_scrim", pre_battle)
	var board := BoardPresentationStub.new()
	scene.add_child(board)
	scene.set("board_view", board)
	var character := ColorRect.new()
	character.visible = false
	scene.add_child(character)
	scene.set("_upgrade_scrim", character)
	var run_state: Dictionary = (scene.get("_run_state") as Dictionary).duplicate(true)
	run_state["mode"] = "pre_battle"
	scene.set("_run_state", run_state)

	scene.call("_refresh_contextual_combat_tutorial")
	expect.call(
		host.visible and prompt.configured_phase_id == ContextualCombatTutorial.PHASE_COMPLETE,
		"The final acknowledgement should remain visible above the pre-battle dossier"
	)
	expect.call(prompt.configured_spotlights.is_empty(), "The final acknowledgement should fully dim the underlying pre-battle dossier")
	expect.call(bool(scene.call("_guided_tutorial_hard_gate_active")), "The visible final acknowledgement should hard-gate pre-battle actions")
	var progression_before: Dictionary = (scene.get("_progression") as Dictionary).duplicate(true)
	var run_before: Dictionary = (scene.get("_run_state") as Dictionary).duplicate(true)
	scene.call("_on_pre_battle_equip_pressed")
	expect.call(pre_battle.visible, "Blocked pre-battle Equip should preserve the current pre-battle decision")
	expect.call(not character.visible, "Blocked pre-battle Equip should not open the Character overlay")
	expect.call(str(scene.get("_progression_overlay_mode")).is_empty(), "Blocked pre-battle Equip should not select an underlying Character tab")
	scene.call("_on_pre_battle_start_pressed")
	expect.call(pre_battle.visible and not bool(scene.get("_pre_battle_start_pending")), "Blocked pre-battle Start should leave the dossier open without staging combat")
	expect.call(str(scene.get("_guided_tutorial_phase_id")) == ContextualCombatTutorial.PHASE_COMPLETE, "Blocked pre-battle actions should preserve the pending completion phase")
	expect.call((scene.get("_progression") as Dictionary) == progression_before, "Blocked pre-battle actions should not mutate tutorial progression")
	expect.call((scene.get("_run_state") as Dictionary) == run_before, "Blocked pre-battle actions should not mutate the run checkpoint")
	expect.call(
		prompt.blocked_messages.size() == 2
		and prompt.blocked_messages[0].contains("Begin")
		and prompt.blocked_messages[1].contains("Begin"),
		"Blocked Equip and Start should both direct the player to the visible Begin acknowledgement"
	)
	scene.free()


static func _test_skip_replay_and_completion_absence(expect: Callable) -> void:
	var scene: Node = _combat_fixture()
	var prompt := TutorialPromptStub.new()
	scene.add_child(prompt)
	scene.set("_contextual_combat_prompt", prompt)
	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_SELECT_PLAYER)
	scene.set("_run_state", {})

	scene.call("_on_contextual_combat_prompt_skipped", ContextualCombatTutorial.PHASE_TURN_CLOCK)
	expect.call(ContextualCombatTutorial.is_active(scene.get("_progression") as Dictionary), "A stale Skip signal should not dismiss the active guide")
	scene.call("_on_contextual_combat_prompt_skipped", ContextualCombatTutorial.PHASE_SELECT_PLAYER)
	expect.call(
		str(ContextualCombatTutorial.state_from_progression(scene.get("_progression") as Dictionary).get("status", "")) == ContextualCombatTutorial.STATUS_DISMISSED,
		"Skipping the current guide phase should durably dismiss onboarding"
	)
	expect.call(str(scene.get("_guided_tutorial_phase_id")).is_empty(), "Skipping should remove the active phase immediately")
	expect.call(not bool(scene.call("_guided_tutorial_hard_gate_active")), "A skipped guide should not leave a stale input gate")

	var replay_scene: Node = ReplayRunSceneHarness.new()
	var dismissed_progression: Dictionary = scene.get("_progression") as Dictionary
	var dismissed_revision: int = int(dismissed_progression.get("progression_revision", 0))
	replay_scene.set("_progression", dismissed_progression)
	replay_scene.set("_run_state", {})
	replay_scene.call("_guided_tutorial_restart")
	var replayed: Dictionary = replay_scene.get("_progression") as Dictionary
	expect.call(ContextualCombatTutorial.is_active(replayed), "The real RunScene replay handler should reactivate a dismissed guide")
	expect.call(ContextualCombatTutorial.completed_steps(replayed).is_empty(), "The real RunScene replay handler should clear only tutorial progress")
	expect.call(int(replayed.get("progression_revision", 0)) == dismissed_revision + 1, "The real replay handler should persist one revisioned reset")
	expect.call(int(replay_scene.get("tutorial_refresh_count")) == 2, "Replay should rebuild both normal HUD and guide presentation once")
	replay_scene.free()
	scene.set("_progression", replayed)

	var progression: Dictionary = scene.get("_progression") as Dictionary
	for milestone_id: String in ContextualCombatTutorial.milestone_ids():
		progression = ContextualCombatTutorial.complete_milestone(progression, milestone_id)
	scene.set("_progression", progression)
	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_COMPLETE)
	var host: Control = scene.get("_contextual_combat_prompt_host") as Control
	host.visible = true
	scene.call("_on_contextual_combat_prompt_completed", ContextualCombatTutorial.PHASE_COMPLETE)
	expect.call(ContextualCombatTutorial.is_completed(scene.get("_progression") as Dictionary), "The final acknowledgement should complete the guide")
	expect.call(not host.visible, "Completion should remove the guide presentation")
	expect.call(not bool(scene.call("_guided_tutorial_hard_gate_active")), "Completion should remove every tutorial input restriction")

	scene.set("_guided_tutorial_phase_id", ContextualCombatTutorial.PHASE_SELECT_PLAYER)
	scene.call("_guided_tutorial_reconcile_phase")
	expect.call(str(scene.get("_guided_tutorial_phase_id")).is_empty(), "Completed profiles should never resurrect a stale tutorial phase")
	scene.free()


static func _combat_fixture(scene_override: Node = null) -> Node:
	var scene: Node = scene_override if scene_override != null else RunScene.new()
	var progression: Dictionary = _active_progression()
	var combat_state: Dictionary = {
		"current_actor": {"kind": "player", "key": "player"},
		"player": {"pos": PLAYER_TILE, "hp": 24, "max_hp": 24},
		"enemies": [{"id": GuidedCombatScenario.TARGET_ENEMY_ID, "type": "crawler", "pos": ENEMY_TILE, "hp": 17, "max_hp": 17}],
		"deck": {"hand": [], "draw": ["quick_stab"], "discard": [], "burned": [], "consumed": []},
		"cards_per_turn": 2,
		"cards_played_this_turn": 0,
		GuidedCombatScenario.STATE_KEY: {
			"version": GuidedCombatScenario.VERSION,
			"player_tile": PLAYER_TILE,
			"move_tile": MOVE_TILE,
			"target_tile": ENEMY_TILE,
			"support_tile": ENEMY_TILE,
			"target_enemy_id": GuidedCombatScenario.TARGET_ENEMY_ID,
			"support_enemy_id": GuidedCombatScenario.TARGET_ENEMY_ID,
			"preview_card_id": GuidedCombatScenario.PREVIEW_CARD_ID,
			"kill_card_id": GuidedCombatScenario.KILL_CARD_ID,
			"refund_card_id": GuidedCombatScenario.REFUND_CARD_ID,
		},
	}
	scene.set("_progression", progression)
	scene.set("_combat_state", combat_state)
	scene.set("_preview_combat_state", combat_state.duplicate(true))
	scene.set("_run_state", {"mode": "combat", "combat_state": combat_state.duplicate(true), "progression": progression.duplicate(true)})
	var host := Control.new()
	host.visible = true
	scene.add_child(host)
	scene.set("_contextual_combat_prompt_host", host)
	return scene


static func _resolve_test_card(combat: RefCounted, source_state: Dictionary, card_id: String, target_tile: Vector2i) -> Dictionary:
	var hand: Array = (source_state.get("deck", {}) as Dictionary).get("hand", []) as Array
	var hand_index: int = hand.find(card_id)
	if hand_index < 0:
		return source_state.duplicate(true)
	var state: Dictionary = combat.call("prepare_player_card", source_state, hand_index, "play")
	for action_var: Variant in combat.call("card_play_actions", card_id, state) as Array:
		if typeof(action_var) != TYPE_DICTIONARY:
			continue
		var action: Dictionary = action_var as Dictionary
		if bool(combat.call("player_action_needs_target", action)):
			state = combat.call("apply_player_action", state, action, target_tile)
		else:
			state = combat.call("apply_player_action", state, action)
	return combat.call("finish_player_card", state, hand_index, 1, {"play_mode": "play"}) as Dictionary


static func _enemy_for_id(state: Dictionary, enemy_id: int) -> Dictionary:
	for enemy_var: Variant in state.get("enemies", []):
		if typeof(enemy_var) == TYPE_DICTIONARY and int((enemy_var as Dictionary).get("id", -1)) == enemy_id:
			return enemy_var as Dictionary
	return {}


static func _combat_loot_has_kind(state: Dictionary, kind: String) -> bool:
	for loot_var: Variant in state.get("loot", []):
		if typeof(loot_var) == TYPE_DICTIONARY and str((loot_var as Dictionary).get("kind", "")) == kind:
			return true
	return false


static func _simple_grid() -> Array:
	var grid: Array = []
	for y: int in range(9):
		var row: Array = []
		for x: int in range(10):
			row.append("wall" if x == 0 or y == 0 or x == 9 or y == 8 else "stone")
		grid.append(row)
	return grid


static func _attached_combat_fixture() -> Node:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null or not tree.root.is_inside_tree():
		return null
	# Attach the test harness after a plain Control has entered the tree. This
	# supplies a real Viewport for _input without running RunScene's unrelated
	# packed-scene _ready setup.
	var shell := Control.new()
	tree.root.add_child(shell)
	shell.set_script(ReplayRunSceneHarness)
	return _combat_fixture(shell)


static func _active_progression() -> Dictionary:
	return {
		"run_counter": 0,
		"progression_revision": 0,
		ContextualCombatTutorial.PROGRESSION_KEY: ContextualCombatTutorial.default_state(),
	}


static func _tiles(values: Array) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for value: Variant in values:
		if typeof(value) == TYPE_VECTOR2I:
			result.append(value as Vector2i)
	return result


static func _controls(values: Array) -> Array[Control]:
	var result: Array[Control] = []
	for value: Variant in values:
		if value is Control:
			result.append(value as Control)
	return result
