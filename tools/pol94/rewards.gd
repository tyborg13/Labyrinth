extends RefCounted

const Combat = preload("res://tools/pol79/combat.gd")
const Rite = preload("res://tools/pol94/rite.gd")
const GEAR_PICKUP_TILE := Vector2i(5, 4)

static func card(t, check_departure: bool) -> void:
	var state: Dictionary = Combat.gear_fixture(t)
	state["combat_state"]["loot"] = []
	if not await t.resume(state): return
	var scene: Control = t.scene
	t.begin("reward_combat", "Combat before reward", "Inspect live board HUD before the census finisher.")
	if not await sample(t, true): return
	if not await Combat.play(t, "quick_stab", Combat.Gear.Witness.TICK): return
	t.begin("reward_reveal", "Card reward reveal", "Sample the census banner while its fade-in tween is running.")
	var prior_hud := {}
	if not t.require_state(await t.wait_for(func() -> bool:
		var board: Control = scene.board_view
		if not board.presentation.get("death_animation_units", []).is_empty():
			prior_hud["death_fade"] = t.shown(board._hud_render_layer)
		if scene._ember_count_override >= 0:
			prior_hud["ember_pickup"] = t.shown(board._hud_render_layer)
		return revealing(t)
	), "Expected a visible banner mid-reveal."): return
	if not t.require_state(prior_hud.get("death_fade", false) and prior_hud.get("ember_pickup", false),
			"Expected the board HUD throughout the death fade and Ember pickup."): return
	var intro_checkpoint: Dictionary = scene._run_state.duplicate(true)
	t.checks["before_reveal_hud"] = prior_hud
	t.checks["banner_alpha"] = scene._relic_choice_banner.modulate.a
	if not await sample(t, t.expect_visible_hud): return
	t.begin("reward_cards", "Card reward", "Finish the reward_cards route from tools/pol79/tour.gd.")
	if not await Combat.reward_ready(t): return
	await t.settle()
	var widget: CardWidget = Rite.find_card(scene._relic_choice_bar)
	if not Rite.check_face(t, widget): return
	if not await sample(t, t.expect_visible_hud): return
	if not t.expect_visible_hud:
		t.begin("rite_reward_hover", "Rite reward hover", "Hover the Rite offered in the middle card slot.")
		t.pointer(widget.get_global_rect().get_center())
		await t.process_frame
		if scene._card_focus_tooltip_stack._follow_target != widget: widget.mouse_entered.emit()
		if not await Rite.hover(t): return
		t.pointer(t.POINTER_REST)
	scene._on_skip_reward_pressed()
	if not t.require_state(await t.wait_for(func() -> bool: return t.mode() == "room" and not scene._animation_lock), "Card reward did not close."): return
	await t.settle()
	t.begin("reward_board_return", "Board after card reward", "Skip the cards and return to the board.")
	if not await sample(t, true): return
	if check_departure: await resume_reveal(t, intro_checkpoint)

static func revealing(t) -> bool:
	var banner: Control = t.scene._relic_choice_banner
	return t.shown(banner) and banner.modulate.a > 0.0 and banner.modulate.a < 0.99

static func resume_reveal(t, checkpoint: Dictionary) -> void:
	t.begin("reward_saved_mid_reveal", "Save & Quit during reveal", "Continue a reward checkpoint and save during its banner fade.")
	if not await t.resume(checkpoint): return
	if not t.require_state(await t.wait_for(revealing.bind(t)), "Continue did not replay the saved reveal."): return
	var scene: Control = t.scene
	var cards: Array = scene._run_state["pending_reward"]["cards"]
	if not t.require_state(await scene._save_for_quit(), "Could not save during the banner fade."): return
	var saved: Dictionary = ProgressionStore.load_saved_run()
	var reward: Dictionary = saved.get("pending_reward", {})
	t.checks["intro_pending"] = reward.get("intro_pending", false)
	t.checks["saved_cards"] = reward.get("cards", [])
	if not t.require_state(t.checks["intro_pending"] and t.checks["saved_cards"] == cards, "Saved reveal lost its offer or marker."): return
	if not await sample(t, t.expect_visible_hud): return
	t.begin("reward_continued", "Continue after Save & Quit", "Continue the saved reward and let the unchanged offer settle.")
	if not await t.resume(saved) or not await Combat.reward_ready(t): return
	await t.settle()
	if not t.require_state(t.scene._run_state["pending_reward"]["cards"] == cards, "Continue changed the card offer."): return
	await sample(t, t.expect_visible_hud)

static func relic(t) -> void:
	t.begin("reward_relic", "Relic reward", "Resume the census Guardian trophy fixture.")
	if not await t.resume(t.run_fixture("guardian", {"guardian_case": "reward"})): return
	var scene: Control = t.scene
	if not t.require_state(await t.wait_for(func() -> bool: return not scene._treasure_presentation_busy() and t.shown(scene._relic_choice_backdrop)), "Relic offer did not open."): return
	await sample(t, t.expect_visible_hud)

static func gear(t) -> void:
	t.begin("reward_gear", "New gear comparison", "Collect the census Ward Kite and let its equipped comparison open.")
	var state: Dictionary = Combat.gear_fixture(t)
	state["combat_state"]["loot"][0]["pos"] = GEAR_PICKUP_TILE
	if not await t.resume(state): return
	var scene: Control = t.scene
	scene._begin_player_movement_selection()
	scene._on_board_tile_clicked(GEAR_PICKUP_TILE)
	if not t.require_state(await t.wait_for(func() -> bool:
		return not scene._animation_lock and Combat.Gear.FIRST_ID in scene._combat_state.get("collected_equipment", [])
	), "Ward Kite pickup did not resolve."): return
	scene._begin_player_movement_selection()
	scene._on_board_tile_clicked(Combat.Gear.Witness.HERO)
	if not t.require_state(await t.wait_for(func() -> bool:
		return not scene._animation_lock and scene._combat_state["player"]["pos"] == Combat.Gear.Witness.HERO
	), "Could not return to the finisher tile."): return
	if not await Combat.play(t, "quick_stab", Combat.Gear.Witness.TICK) or not await Combat.reward_ready(t): return
	scene._on_skip_reward_pressed()
	if not t.require_state(await t.wait_for(func() -> bool:
		return t.shown(scene._equip_prompt) and not scene._equip_prompt.keep_button.disabled
	), "Expected the post-fight New Gear prompt."): return
	t.checks["gear_prompt"] = str(t.viewport.get_path_to(scene._equip_prompt))
	if not await sample(t, t.expect_visible_hud): return
	scene._equip_prompt.chosen.emit("keep")
	if not t.require_state(await t.wait_for(func() -> bool: return not t.shown(scene._equip_prompt)), "Gear prompt did not close."): return
	t.begin("reward_gear_loadout", "Gear collection", "Open the Gear tab as in the census after the acquisition prompt.")
	if t.shown(scene._large_map_scrim): scene._close_large_map()
	scene._on_loadout_button_pressed()
	await t.settle()
	if not t.require_state(t.shown(scene._upgrade_scrim) and scene._progression_overlay_mode == "equipment", "Gear tab did not open."): return
	await sample(t, true)

static func sample(t, hud_expected: bool) -> bool:
	var board: Control = t.scene.board_view
	var hud: Control = board._hud_render_layer
	var entries: Array[Dictionary]
	_collect(hud, board, entries)
	var shown: Array = entries.filter(func(entry: Dictionary) -> bool: return entry["visible"])
	t.checks.merge({
		"mode": t.mode(), "selection_dim": t.shown(t.scene._relic_choice_backdrop),
		"hud_path": str(t.viewport.get_path_to(hud)), "hud_visible": t.shown(hud),
		"visible_paint_regions": shown, "hero_block": board.combat_state.get("player", {}).get("block", 0),
		"board_world_visible": t.shown(board._dynamic_render_layer),
	})
	return await t.frame(t.shown(hud) == hud_expected and t.shown(board._dynamic_render_layer))

static func _collect(node: Control, board: Control, entries: Array[Dictionary]) -> void:
	for entry: Dictionary in node._tooltip_regions:
		var rect: Rect2 = node.get_global_transform_with_canvas() * (entry["rect"] as Rect2)
		entries.append({"node": str(board.get_path_to(node)), "visible": node.is_visible_in_tree(),
			"rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y], "tooltip": entry["tooltip"]})
	for child: Node in node.get_children():
		if child is Control and child.get_script() == board.get_script():
			_collect(child, board, entries)
