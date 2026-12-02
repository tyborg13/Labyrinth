extends RefCounted

const Combat = preload("res://tools/pol79/combat.gd")
const Store = preload("res://scripts/progression_store.gd")
const Events = preload("res://scripts/event_rules.gd")
const EventFixture = preload("res://tests/suites/event_view_suite.gd")
const HEARTH_SPELL := "pale_spark"
const PURCHASE_BUDGET := 200
const DEFEAT_HP := 1
const HEARTH_RESULT_SECONDS := 0.50
const GEAR_PICKUP_TILE := Vector2i(5, 4)

static func run(t) -> void:
	await rewards(t)
	if t._failed: return
	await events(t)
	if t._failed: return
	await services(t)
	if t._failed: return
	await run_screens(t)
	if t._failed: return
	await endings(t)

static func rewards(t) -> void:
	t.begin("reward_gear", "Gear reward, acquired loadout", "Collect Ward Kite from the combat floor, finish the fight, leave its card reward, then open the Gear tab with Ward Kite in inventory.")
	var gear_run: Dictionary = Combat.gear_fixture(t)
	gear_run["combat_state"]["loot"][0]["pos"] = GEAR_PICKUP_TILE
	if not await t.resume(gear_run): return
	var scene: Control = t.scene
	scene._begin_player_movement_selection()
	scene._on_board_tile_clicked(GEAR_PICKUP_TILE)
	if not t.require_state(await t.wait_for(func() -> bool: return not scene._animation_lock and Combat.Gear.FIRST_ID in scene._combat_state.get("collected_equipment", [])), "Ward Kite pickup did not resolve."): return
	scene._begin_player_movement_selection()
	scene._on_board_tile_clicked(Combat.Gear.Witness.HERO)
	if not t.require_state(await t.wait_for(func() -> bool: return not scene._animation_lock and scene._combat_state["player"]["pos"] == Combat.Gear.Witness.HERO), "Could not return to the finisher tile."): return
	if not await Combat.play(t, "quick_stab", Combat.Gear.Witness.TICK) or not await Combat.reward_ready(t): return
	scene._on_skip_reward_pressed()
	if not t.require_state(await t.wait_for(func() -> bool: return t.mode() == "room" and not scene._animation_lock), "Card reward did not close."): return
	if t.shown(scene._large_map_scrim): scene._close_large_map()
	scene._on_loadout_button_pressed()
	await t.settle()
	if not await t.frame(t.shown(scene._upgrade_scrim) and scene._progression_overlay_mode == "equipment" and Combat.Gear.FIRST_ID in scene._run_state.get("equipment_inventory", [])): return

	t.begin("reward_relic", "Relic reward", "Complete the Guardian encounter through the existing reward fixture and resume its trophy offering.")
	if not await t.resume(t.run_fixture("guardian", {"guardian_case": "reward"})): return
	if not t.require_state(await t.wait_for(func() -> bool: return not t.scene._treasure_presentation_busy() and t.shown(t.scene._relic_choice_bar) and t.scene._relic_choice_bar.get_child_count() > 0), "Relic offer did not open."): return
	await t.settle()
	await t.frame(t.mode() == "treasure" and not t.scene._run_state.get("guardian_reward", {}).is_empty() and not t.scene._run_state.get("pending_relics", []).is_empty())

static func events(t) -> void:
	for pair: Array in [["weeping_statue", "Weeping Statue"], ["bloodletters_basin", "Bloodletter’s Basin"]]:
		var id: String = pair[0]
		t.begin("room_event_" + id, pair[1], "Resume the named authored event in the existing event-room fixture. RunScene presents its choices.")
		var state: Dictionary = EventFixture.fixture(id, false, t._run_engine.create_new_run(EventFixture.FIXTURE_SEED, t.profile))
		if not await t.resume(state): return
		var view: Control = t.scene._event_view
		if not await t.frame(t.shown(view) and Events.current_id(t.scene._run_state) == id and not view.choices.is_empty()): return

	t.begin("room_event_outcome", "Event outcome", "Choose the first available Bloodletter’s Basin action through the production event handler and wait for the result page.")
	var choice: String = Events.first_available_choice_id(t.scene._run_state)
	if not t.require_state(not choice.is_empty(), "The event has no available choice."): return
	t.scene._on_section_map_event(choice)
	if not t.require_state(await t.wait_for(func() -> bool:
		var view: Control = t.scene._event_view
		return t.shown(view.continue_button) and not is_instance_valid(view.result_beats) and not view._busy
	), "Event outcome and Continue did not finish presenting."): return
	await t.settle()
	await t.frame(t.scene._run_state.get("event_state", {}).get("page") == "result")

static func services(t) -> void:
	t.begin("room_scavenger_browse", "Scavenger, Browse", "Follow the generated route fixture to the Scavenger and resume its normally opened Browse view.")
	var state: Dictionary = t.run_fixture("scavenger")
	state = t._run_engine.grant_magic_to_deck(state, HEARTH_SPELL)
	state["equipment_inventory"] = [Combat.Gear.FIRST_ID]
	state["held_embers"] = PURCHASE_BUDGET
	state["unbanked_embers"] = PURCHASE_BUDGET
	if not await t.resume(state): return
	var scene: Control = t.scene
	var shop: Control = scene._scavenger_shop_view
	if not t.require_state(await t.wait_for(func() -> bool: return t.shown(shop) and shop._entry_played_for_room and not shop._entry_tween.is_running()), "Scavenger Browse entry did not settle."): return
	if not await t.frame(not shop._pack_mode): return

	t.begin("room_scavenger_sell", "Scavenger, Sell", "Activate the live Sell mode button in the Scavenger.")
	if not t.press(shop._mode_sell): return
	await t.settle()
	if not await t.frame(t.shown(shop) and shop._pack_mode): return

	t.begin("room_scavenger_purge", "Scavenger, Purge", "Activate the Scavenger Purge button with an owned spell and enough Embers.")
	var purge := shop.find_child("ScavengerPurge", true, false) as Button
	if not t.press(purge): return
	await t.settle()
	if not await t.frame(t.shown(scene._magic_purge_overlay)): return

	t.begin("room_hearth_choices", "Ember Hearth choices", "Resume at a generated Ember Hearth and wait for the authored choice reveal, with an owned spell available for Purge.")
	state = t._run_engine.grant_magic_to_deck(t.run_fixture("campfire"), HEARTH_SPELL)
	if not await t.resume(state): return
	scene = t.scene
	var choice: PanelContainer
	for candidate: Control in scene._relic_choice_bar.get_children():
		if candidate.get_meta("choice_id", "") == "purge":
			choice = candidate as PanelContainer
			break
	if not t.require_state(choice != null, "Ember Hearth did not offer Purge."): return
	if not t.require_state(await t.wait_for(func() -> bool:
		for candidate: Control in scene._relic_choice_bar.get_children():
			if not candidate.get_meta("choice_revealed", false): return false
		return true
	), "Ember Hearth choices did not finish their reveal."): return
	if not await t.frame(t.mode() == "campfire" and t.shown(choice)): return

	t.begin("room_hearth_purge_result", "Ember Hearth, Purge result", "Choose Purge, select Pale Spark, and confirm. Sample the authored outcome beat before the room hands off to the map.")
	var before_count: int = scene._run_state.get("attuned_magic_cards", []).count(HEARTH_SPELL)
	var before_purges: int = int(scene._run_state.get("magic_purges_this_run", 0))
	var accept := InputEventAction.new()
	accept.action = &"ui_accept"
	accept.pressed = true
	scene._on_campfire_choice_gui_input(accept, "purge", choice, Color.WHITE)
	var modal: Control = scene._magic_purge_overlay
	if not t.require_state(t.shown(modal), "Hearth Purge overlay did not open."): return
	modal.select_card(HEARTH_SPELL)
	if not t.press(modal.find_child("ConfirmMagicPurge", true, false) as Button): return
	if not t.require_state(await t.wait_for(func() -> bool: return not is_instance_valid(scene._magic_purge_overlay) and scene._campfire_choice_action_pending), "Hearth Purge result motion did not begin."): return
	if not t.require_state(await t.wait_for(func() -> bool:
		for entry: Dictionary in scene.board_view.presentation.get("floating_texts", []):
			if str(entry.get("text", "")).begins_with("Purged "): return true
		return false
	), "Hearth Purge result text did not appear."): return
	await t.settle(HEARTH_RESULT_SECONDS)
	await t.frame(scene._run_state.get("attuned_magic_cards", []).count(HEARTH_SPELL) == before_count - 1 and int(scene._run_state.get("magic_purges_this_run", 0)) == before_purges + 1 and scene._campfire_choice_action_pending)

static func run_screens(t) -> void:
	t.begin("run_character_gear", "Character, Gear", "From a cleared-room checkpoint, open Character from the run pause menu.")
	if not await t.resume(t._run_engine.create_new_run(t.SEED, t.profile)): return
	var scene: Control = t.scene
	if scene._dialogue_active: scene._close_dialogue()
	if t.shown(scene._large_map_scrim): scene._close_large_map()
	scene._on_menu_button_pressed()
	if not t.press(t.button_text(scene._menu_dialog, "Character")): return
	await t.settle()
	var deck_grid: Control = scene._upgrade_dialog.find_child("CharacterDeckGrid", true, false) as Control
	if not await t.frame(t.shown(scene._upgrade_scrim) and scene._progression_overlay_mode == "equipment" and t.shown(deck_grid) and deck_grid.get_child_count() > 0): return

	for tab: String in ["Magic", "Skills"]:
		t.begin("run_character_" + tab.to_lower(), "Character, " + tab, "Activate the " + tab + " tab from the live Character overlay.")
		if not t.press(t.button_text(scene._upgrade_dialog, tab)): return
		await t.settle()
		if not await t.frame(t.shown(scene._upgrade_scrim) and scene._progression_overlay_mode == tab.to_lower()): return

	t.begin("run_deck", "Deck view, draw pile", "Use the in-combat draw-pile control’s production entry point to open the card grid. The full deck is also visible in Character Gear.")
	if not await t.resume(Combat.fixture(t)): return
	scene = t.scene
	scene._open_pile_view("draw")
	await t.settle()
	if not await t.frame(t.shown(scene._pile_scrim) and scene._active_pile_kind == "draw" and not scene._cards_for_pile("draw").is_empty()): return
	scene._close_pile_view()

	t.begin("run_grimoire", "Run Grimoire", "Open Grimoire using the in-run toolbar handler.")
	scene._on_grimoire_button_pressed()
	await t.settle()
	if not await t.frame(t.shown(scene._grimoire_scrim)): return
	scene._close_grimoire_overlay()
	await t.settle()

	t.begin("run_pause", "Pause overlay", "Open the run menu with the production pause-button handler.")
	scene._on_menu_button_pressed()
	await t.settle()
	if not await t.frame(t.shown(scene._menu_scrim) and t.shown(scene._menu_dialog)): return

	t.begin("run_settings", "Settings in a run", "Activate the pause menu's Settings button.")
	if not t.press(t.button_text(scene._menu_dialog, "Settings")): return
	await t.settle()
	await t.frame(t.shown(scene._settings_panel) and not scene._menu_dialog.visible)

static func endings(t) -> void:
	t.begin("end_escape", "Escape recap", "Resume the final-dragon fixture, finish Noctyrax with Quick Stab, continue from the boss reward, and finish the heirloom prompt if offered.")
	var state: Dictionary = t.run_fixture("dragon", {
		"dragon_id": "noctyrax", "dragon_depth": t.RunEngine.MAX_DEPTH,
		"dragon_case": "encounter", "hand": "quick_stab", "umbra_stage": "clear"
	})
	var battle: Dictionary = state["combat_state"]
	var boss: Dictionary = battle["enemies"][0]
	var tile: Vector2i = boss["pos"]
	var footprint: Vector2i = boss.get("footprint", Vector2i.ONE)
	var player_tile: Vector2i = tile + Vector2i.DOWN * footprint.y
	battle["player"]["pos"] = player_tile
	battle["grid"][player_tile.y][player_tile.x] = "stone"
	boss["hp"] = 1
	boss["block"] = 0
	if not await t.resume(state) or not await Combat.play(t, "quick_stab", player_tile - Vector2i.DOWN): return
	if not await Combat.reward_ready(t): return
	t.scene._on_dragon_reward_continue()
	if not await finish_recap(t, "victory"): return

	t.begin("end_defeat", "Defeat recap", "Resume at 1 Health with no Defiance, then PASS into a lethal Crawler Skitter Strike and finish the heirloom prompt if offered.")
	state = Combat.gear_fixture(t)
	battle = state["combat_state"]
	state["player_hp"] = DEFEAT_HP
	battle["player"]["hp"] = DEFEAT_HP
	battle["player"]["block"] = 0
	battle[t.RunEngine.DEFIANCE_REMAINING_KEY] = 0
	Combat.Gear.Witness._intent(battle["enemies"][0], Combat.CRAWLER_ACTION)
	if not await t.resume(state): return
	var scheduled: Dictionary = t._combat_engine.finish_player_activation(t.scene._combat_state)
	var forecast: Dictionary = t._combat_engine.advance_to_next_player_turn_with_steps(scheduled)
	if not t.require_state(t._combat_engine.combat_outcome(forecast["state"]) == "defeat", "The defeat fixture PASS forecast was not lethal."): return
	t.scene._on_pass_turn_pressed()
	if not await finish_recap(t, "defeat"): return

	t.begin("end_chronicle", "Chronicle row from this defeat", "Open Chronicle from the defeat recap and verify the first stored row belongs to that run.")
	var run_id: String = preload("res://scripts/chronicle_rules.gd").record_id(t.scene._run_state)
	var recap: Control = t.scene._run_end_recap
	if not t.press(recap._chronicle_button): return
	await t.settle()
	var records: Array[Dictionary] = Store.chronicle_records(Store.load_data())
	await t.frame(t.shown(recap._chronicle) and not records.is_empty() and records[0].get("run_id") == run_id and records[0].get("outcome") == "defeat")

static func finish_recap(t, outcome: String) -> bool:
	var recap: Control = t.scene._run_end_recap
	if not t.require_state(await t.wait_for(func() -> bool: return t.shown(recap) or t.shown(t.scene.find_child("LeaveNothing", true, false))), "Terminal recap or heirloom choice did not open."): return false
	var leave := t.scene.find_child("LeaveNothing", true, false) as Button
	if t.shown(leave):
		if not t.press(leave): return false
	if not t.require_state(await t.wait_for(func() -> bool: return t.shown(recap) and recap._title.modulate.a >= 0.99), "Recap title did not reveal."): return false
	await t.settle(recap.presentation_duration())
	return await t.frame(t.mode() == outcome and t.shown(recap))
