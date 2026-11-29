extends "res://tools/fim03/session.gd"

const EmptySlot = preload("res://tools/fim03/empty_slot.gd")
const MotionChecks = preload("res://tools/fim03/motion_checks.gd")
const HandoffChecks = preload("res://tools/fim03/handoff_checks.gd")
const CardWidget = preload("res://scripts/card_widget.gd")
const Deck = preload("res://scripts/run_deck.gd")
const OneCard := "ember_pendant"
const TwoCards := "bone_dice"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if OS.get_cmdline_user_args().has("--handoff-only"):
		await start(false)
		await HandoffChecks.new(self).run()
		await finish()
		return
	await start(true)
	if check(EmptySlot.verify(), "empty slot rules"):
		print("FIM03 EMPTY_SLOT auto_equipped=true panel=false PASS")
	if await board_pickup([WARD_KITE, SECOND_SHIELD]) and await finish_fight():
		if await wait_prompt_ready():
			await _check_order_and_equip()
	var shop: Control = await prepare_shop()
	var bought_id: String = await buy_shop_gear(shop) if shop != null else ""
	var shop_open: bool = not bought_id.is_empty()
	if shop_open and await wait_prompt_ready():
		await _check_input_and_keep(shop, bought_id)
	var event_open: bool = await _check_event()
	if shop_open and event_open and failures == 0:
		print("FIM03 OPEN fight=after_rewards scavenger=after_effect event=after_outcome PASS")
	await _check_layouts()
	await _check_abandoned_prompt()
	_check_analytics()
	await _check_equip_save()
	await _check_shop_leave()
	await MotionChecks.new(self).run()
	await HandoffChecks.new(self).run()
	print("FIM03 %s" % ("PASS" if failures == 0 else "FAIL"))
	await finish()

func _check_order_and_equip() -> void:
	var first: Dictionary = scene._equip_prompt_queue.peek(scene._run_state)
	var same_before: Dictionary = scene._run_state.duplicate(true)
	if not check(first["equipment_id"] == WARD_KITE and first["replaced_equipment_id"] == "splintered_shield", "first comparison"):
		return
	if not check(_layout(Vector2(1160, 716), [2, 2], 250, 16), "live dual card geometry"):
		return
	var first_id: int = prompt().get_instance_id()
	await key(KEY_ENTER)
	var from_prompt: Dictionary = scene._run_state.duplicate(true)
	Store.flush_pending_run_saves()
	var prompt_save: Dictionary = _loadout(Store.load_saved_run())
	check(scene._run_engine.loadout_unread_ids(Store.load_saved_run(), "equipment") == [SECOND_SHIELD],
		"equipping the first pickup clears only its unread entry")
	if not await wait_prompt_ready(first_id):
		return
	var second: Dictionary = scene._equip_prompt_queue.peek(scene._run_state)
	if check(second["equipment_id"] == SECOND_SHIELD and second["replaced_equipment_id"] == WARD_KITE, "second comparison rebuilt from first equip"):
		print("FIM03 ORDER pieces=2 second_compares_to_first=true PASS")
	await joy(JOY_BUTTON_B)
	await wait_prompt_closed()
	# Compare transaction fields even though the Gear tab acknowledges every
	# unread entry when explicitly opened. Save parity is tested separately.
	await install(same_before)
	if await _drag_ward_kite():
		check(_loadout(from_prompt) == _loadout(scene._run_state)
			and prompt_save == _loadout(Store.load_saved_run()) and prompt_save == _loadout(from_prompt),
			"prompt and real slot drop have the same loadout and card state")

func _drag_ward_kite() -> bool:
	scene._open_character_overlay("equipment")
	await settle()
	var pack: Control = scene._equipment_inventory_tiles.get(WARD_KITE)
	var target: Control = scene._equipment_slot_panels.get("offhand")
	if not check(pack != null and target != null, "Ward-Kite Pack tile and Offhand target for drag"):
		return false
	var origin: Rect2 = pack.get_global_rect()
	scene._begin_equipment_overlay_drag(WARD_KITE, origin, pack, origin.get_center())
	await scene._release_equipment_overlay_drag(target.get_global_rect().get_center())
	scene._close_card_upgrade_overlay()
	return Store.flush_pending_run_saves()

func _check_equip_save() -> void:
	var base: Dictionary = Fixture.cleared_room()
	var checkpoint: Dictionary = scene._run_engine._apply_collected_equipment_to_owned_state(
		base.duplicate(true), {"collected_equipment": [WARD_KITE]})
	await install(checkpoint)
	if not check(scene._persist_committed_boundary("fim03_equip_parity") and Store.flush_pending_run_saves(),
		"write the common starting checkpoint"):
		return
	checkpoint = Store.load_saved_run()
	await install(checkpoint)
	if not check(scene._run_engine.loadout_unread_ids(scene._run_state, "equipment") == [WARD_KITE], "parity starts with unread Ward-Kite"):
		return
	scene._equip_prompt_queue.record(base, scene._run_state, "fight")
	if not await wait_prompt_ready():
		return
	await key(KEY_ENTER)
	if not check(Store.flush_pending_run_saves(), "prompt Equip save flushes"):
		return
	var prompt_save: Dictionary = _saved_run_for_comparison()
	await install(checkpoint)
	if not await _drag_ward_kite():
		return
	var drag_save: Dictionary = _saved_run_for_comparison()
	if prompt_save != drag_save:
		print("FIM03 save parity differing fields: ", prompt_save.keys().filter(
			func(field: Variant) -> bool: return prompt_save[field] != drag_save.get(field)))
	if check(not prompt_save.is_empty() and prompt_save == drag_save
		and prompt_save[Run.UNREAD_LOADOUT_EQUIPMENT_KEY].is_empty(),
		"saved runs match including the Gear unread list"):
		print("FIM03 EQUIP state_equal_to_drag=true PASS")

func _saved_run_for_comparison() -> Dictionary:
	var saved: Dictionary = Store.load_saved_run()
	# The UI paths take different wall time. Compare the rest of the saved run.
	if saved.has("run_stats"):
		saved["run_stats"].erase("run_seconds")
	return saved

func _check_shop_leave() -> void:
	var shop: Control = await prepare_shop()
	if shop == null:
		return
	var id: String = await begin_shop_purchase(shop)
	if id.is_empty():
		return
	if not check(is_instance_valid(shop.find_child("MerchantAcquisition_" + id, true, false)) and prompt() == null,
		"Leave is tested during the visible purchase effect"):
		return
	await click_control(shop.find_child("ScavengerLeaveButton", true, false))
	if not await wait_for(func() -> bool: return prompt() != null, "purchase prompt after Leave"):
		return
	var compare: Dictionary = scene._equip_prompt_queue.peek(scene._run_state)
	if check(not shop.visible and scene._run_state["mode"] == "room"
		and compare["equipment_id"] == id and compare["source"] == "scavenger",
		"the purchased gear opens its prompt in the room after Leave"):
		print("FIM03 SHOP_LEAVE prompt_after_leave=true PASS")
	if not await wait_prompt_ready():
		return
	await key(KEY_ESCAPE)
	await wait_prompt_closed()
	check(scene._run_engine.loadout_unread_ids(scene._run_state, "equipment").has(id)
		and scene._run_engine.loadout_asset_is_new(scene._run_state, "equipment", id),
		"Keep after Leave preserves the unread and NEW Gear entries")

func _loadout(state: Dictionary) -> Dictionary:
	var keys: Array = ["equipped_equipment", "equipment_inventory", "collected_equipment", "equipment_grafts",
		"deck_cards", Deck.ADDITION_ORDER_KEY, Deck.ITEM_SLOT_ORDER_KEY, Deck.COPY_ORDER_KEY,
		Run.NEW_LOADOUT_EQUIPMENT_KEY, "notice"]
	var result: Dictionary = {}
	for field: String in keys:
		if state.has(field): result[field] = state[field]
	return result

func _check_input_and_keep(shop: Control, bought_id: String) -> void:
	var panel: Control = prompt()
	var initial: bool = panel.equip_button.has_focus()
	var leave: Control = shop.find_child("ScavengerLeaveButton", true, false) as Control
	await click_control(leave)
	var outside: bool = prompt() == panel and shop.visible
	await key(KEY_TAB)
	var tab: bool = panel.keep_button.has_focus()
	await key(KEY_LEFT)
	var keyboard: bool = panel.equip_button.has_focus()
	await joy(JOY_BUTTON_DPAD_RIGHT)
	var controller: bool = panel.keep_button.has_focus()
	await key(KEY_ESCAPE)
	await wait_prompt_closed()
	var closed: bool = prompt() == null and shop.visible
	if check(initial and outside and tab and keyboard and controller and closed, "focus and contained input"):
		print("FIM03 INPUT focus=equip escape=keep tab=moves PASS")
	var focus: Control = root.gui_get_focus_owner()
	check(focus != null and shop.is_ancestor_of(focus) and focus == shop_focus_before_prompt,
		"closing shop prompt restores its prior focus owner")
	if check(scene._run_state["equipment_inventory"].has(bought_id) and scene._run_engine.loadout_asset_is_new(scene._run_state, "equipment", bought_id)
		and scene._run_engine.loadout_unread_ids(scene._run_state, "equipment").has(bought_id), "Keep preserves Pack, unread and NEW"):
		print("FIM03 KEEP pack_new=true PASS")
	Store.flush_pending_run_saves()
	var saved: Dictionary = Store.load_saved_run()
	await install(saved)
	check(prompt() == null and scene._run_engine.loadout_asset_is_new(scene._run_state, "equipment", bought_id), "Continue retains Pack and NEW with no prompt")

func _check_event() -> bool:
	await install(Fixture.event())
	if not await wait_for(func() -> bool: return scene._event_view.visible, "event"):
		return false
	scene._on_section_map_event(Fixture.EVENT_CHOICE)
	await settle()
	if not check(scene._run_state.get("event_state", {}).get("page") == "result" and prompt() == null, "event result must cover the prompt"):
		return false
	scene._on_section_map_event("continue")
	if not await wait_prompt_ready():
		return false
	var comparison: Dictionary = scene._equip_prompt_queue.peek(scene._run_state)
	var result: bool = check(not scene._event_view.visible and comparison["source"] == "event", "event prompt attribution and close boundary")
	await joy(JOY_BUTTON_A)
	await wait_prompt_closed()
	return result

func _check_layouts() -> void:
	var first: bool = await _prepare_layout("", WEAPON)
	var weapon: bool = first and _layout(Vector2(1380, 646), [3, 3], 200, 13)
	var second: bool = await _prepare_layout(OneCard, TwoCards)
	var one_to_two: bool = second and _layout(Vector2(1160, 716), [1, 2], 250, 16)
	var third: bool = await _prepare_layout(TwoCards, OneCard)
	var two_to_one: bool = third and _layout(Vector2(1160, 716), [2, 1], 250, 16)
	if check(weapon and one_to_two and two_to_one, "weapon and asymmetric trinket geometry"):
		print("FIM03 LAYOUT two_card w=1160 h=716 weapon w=1380 h=646 trinket_1v2 PASS")

func _prepare_layout(worn: String, incoming: String) -> bool:
	var base: Dictionary = Fixture.cleared_room()
	var engine := Run.new()
	if not worn.is_empty():
		base = engine._apply_collected_equipment_to_owned_state(base, {"collected_equipment": [worn]})
	var after: Dictionary = engine._apply_collected_equipment_to_owned_state(base.duplicate(true), {"collected_equipment": [incoming]})
	await install(after)
	scene._equip_prompt_queue.record(base, after, "fight")
	scene._equip_prompt_queue.try_open(scene)
	return await wait_prompt_ready()

func _layout(panel_size: Vector2, counts: Array, width: float, gap: float) -> bool:
	var panel: Control = prompt()
	var frame: Control = panel.frame
	if frame.size != panel_size or frame.position != Vector2((1920 - panel_size.x) * 0.5, 544 - panel_size.y * 0.5):
		return false
	var columns: Array = [[], []]
	var content: Control = panel.equip_button.get_parent()
	for child: Node in content.get_children():
		if child.has_node("CardScaleFrame"): columns[0].append(child)
	for child: Node in panel._new_column.get_children():
		if child.has_node("CardScaleFrame"): columns[1].append(child)
	var left_edges: Array = [32.0, panel_size.x * 0.5 + 32.0]
	for col: int in columns.size():
		if columns[col].size() != counts[col]:
			return false
		for index: int in columns[col].size():
			var slot: Control = columns[col][index]
			var scaler: Control = slot.get_node("CardScaleFrame")
			var card: CardWidget = scaler.get_child(0) as CardWidget
			if card == null or not is_equal_approx(card.size.x * scaler.scale.x, width):
				return false
			if not is_equal_approx(slot.position.x, left_edges[col] + index * (width + gap)):
				return false
			if slot.position.y + slot.size.y >= panel.equip_button.position.y or not card.has_meta("card_keyword_hover"):
				return false
	return true

func _check_abandoned_prompt() -> void:
	if not check(prompt() != null, "a prompt must be active at the save boundary"):
		return
	if not check(scene._persist_committed_boundary("fim03_waiting_prompt") and Store.flush_pending_run_saves(),
		"save while an unresolved prompt is waiting"):
		return
	await install(Store.load_saved_run())
	if check(prompt() == null and not scene._equip_prompt_queue.has_pending()
		and scene._run_state["equipment_inventory"].has(OneCard)
		and scene._run_engine.loadout_asset_is_new(scene._run_state, "equipment", OneCard),
		"Continue forgets the pending decision and retains the NEW gear"):
		print("FIM03 CONTINUE pending_prompt=false pack_new=true PASS")

func _check_analytics() -> void:
	Analytics.flush_pending_events()
	var rows: Array[Dictionary] = Analytics.load_all_events()
	var prompt_rows: Array = rows.filter(func(row: Dictionary) -> bool: return row["event_type"] == "equip_prompt")
	var swaps: Array = rows.filter(func(row: Dictionary) -> bool: return row["event_type"] == "equipment_equipped")
	var expected: Array = [["fight", "equip", WARD_KITE, "offhand", "splintered_shield"],
		["fight", "keep", SECOND_SHIELD, "offhand", WARD_KITE], ["scavenger", "keep"], ["event", "equip"]]
	var valid: bool = prompt_rows.size() == expected.size() and swaps.size() == 3
	for index: int in mini(expected.size(), prompt_rows.size()):
		var payload: Dictionary = prompt_rows[index]["payload"]
		var observed: Array = [payload.get("source"), payload.get("choice"), payload.get("equipment_id"), payload.get("slot"), payload.get("replaced_equipment_id")]
		valid = valid and observed.slice(0, expected[index].size()) == expected[index]
		valid = valid and observed.slice(2).all(func(field: Variant) -> bool: return field is String and not field.is_empty())
	if swaps.size() == 3:
		var via: Array = swaps.map(func(row: Dictionary) -> String: return str(row["payload"].get("via", "")))
		valid = valid and via == ["prompt", "character_screen", "prompt"]
	if check(valid, "analytics payloads and exact-once choice records"):
		print("FIM03 ANALYTICS equip_prompt=4 equipment_equipped=3 PASS")
