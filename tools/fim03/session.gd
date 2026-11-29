extends SceneTree
## Shared scene driver for the headless and renderer proofs.

const Fixture = preload("res://tools/fim03/fixture.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Recent = preload("res://scripts/recent_event_store.gd")
const Scene = preload("res://scenes/run_scene.tscn")
const Run = preload("res://scripts/run_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const WAIT_MSEC: int = 20000
const HEADLESS_SPEED: float = 4.0
const BOARD_SETTLE_SECONDS: float = 0.35
const OUTPUT: String = "user://fim03"
const WARD_KITE: String = "ward_kite"
const SECOND_SHIELD: String = "chain_guard"
const WEAPON: String = "iron_cleaver"
const TRINKET: String = Data.UMBRA_REWARD_EQUIPMENT_ID

var scene: Node
var failures: int = 0
var shop_focus_before_prompt: Control
var pointer_position := Vector2.ZERO

func start(reduced: bool, from_title: bool = false) -> void:
	Runtime.apply_from_environment()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	Store.set_storage_path(OUTPUT + "/progression.json")
	Store.set_run_storage_path(OUTPUT + "/run.save")
	Analytics.set_storage_dir(OUTPUT + "/analytics")
	Settings.set_storage_path(OUTPUT + "/settings.json")
	Recent.set_storage_path(OUTPUT + "/recent_events.json")
	Store.save_data(Fixture.state()["progression"])
	var settings: Dictionary = Settings.default_settings()
	settings.merge({"ui_scale": 1.0, "display_mode": Settings.DISPLAY_WINDOWED, "reduced_motion": reduced}, true)
	Settings.save_settings(settings)
	root.mode = Window.MODE_WINDOWED
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.gui_embed_subwindows = true
	root.content_scale_size = Fixture.SIZE
	root.size = Fixture.SIZE
	if DisplayServer.get_name() == "headless":
		Engine.time_scale = HEADLESS_SPEED
		process_frame.connect(_signal_headless_draw)
	root.notify_mouse_entered()
	if from_title:
		change_scene_to_file("res://scenes/main_menu.tscn")
		return
	scene = Scene.instantiate()
	root.add_child(scene)
	await wait_for(scene.initial_presentation_is_ready, "initial presentation")

func _signal_headless_draw() -> void:
	RenderingServer.frame_post_draw.emit()

func check(ok: bool, message: String) -> bool:
	if not ok:
		failures += 1
		push_error("FIM03 " + message)
	return ok

func wait_for(predicate: Callable, description: String) -> bool:
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	if not predicate.call():
		print("FIM03 wait context mode=%s animation=%s ember_override=%s controller_modal=%s dialogue_visible=%s victory_visible=%s pending=%s" % [
			scene._run_state.get("mode"), scene._animation_lock, scene._ember_count_override,
			scene._controller_modal_visible(), scene._visible_control(scene._dialogue_overlay),
			scene._visible_control(scene._post_combat_victory_overlay), scene._equip_prompt_queue._pending])
	return check(bool(predicate.call()), "timed out waiting for " + description)

func settle() -> void:
	await process_frame
	await process_frame
	await process_frame

func install(state: Dictionary) -> void:
	scene._load_run_state(state)
	scene._close_dialogue()
	scene._section_map_presented_key = "%s:room" % str(scene._run_state["current_room"])
	scene._close_large_map()
	await settle()

func prompt() -> Control:
	return scene._equip_prompt

func wait_prompt_ready(previous_id: int = 0) -> bool:
	return await wait_for(func() -> bool:
		var active: Control = prompt()
		return active != null and active.get_instance_id() != previous_id and active.input_live(), "equip prompt ready")

func wait_prompt_closed() -> bool:
	return await wait_for(func() -> bool: return prompt() == null, "equip prompt closed")

func key(keycode: Key) -> void:
	key_input(keycode, true)
	key_input(keycode, false)
	await process_frame

func key_input(keycode: Key, pressed: bool, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = pressed
	event.echo = echo
	root.push_input(event, true)

func joy(button: JoyButton) -> void:
	joy_input(button, true)
	joy_input(button, false)
	await process_frame

func joy_input(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	root.push_input(event, true)

func pointer(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	motion.relative = point - pointer_position
	pointer_position = point
	root.push_input(motion, true)
	await process_frame

func click(point: Vector2) -> void:
	await pointer(point)
	mouse_button(point, true)
	mouse_button(point, false)
	await process_frame

func mouse_button(point: Vector2, pressed: bool, double_click: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.double_click = double_click
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	root.push_input(event, true)

func click_control(control: Control) -> void:
	await click(control.get_global_rect().get_center())

func click_tile(tile: Vector2i) -> void:
	var board: Control = scene.board_view
	var point: Vector2 = board.get_global_transform_with_canvas() * board.world_position_for_tile(tile)
	await click(point)

func board_pickup(ids: Array) -> bool:
	await install(Fixture.fight(ids))
	if not await wait_for(func() -> bool:
		return not scene._animation_lock and not scene._visible_control(scene._dialogue_overlay) 			and scene._hand_layout_pending_revision < 0 and scene._hand_card_control(0) != null,
		"the first fight"):
		return false
	await create_timer(BOARD_SETTLE_SECONDS).timeout
	await still("combat")
	for tile: Vector2i in [Fixture.FIRST_PICKUP, Fixture.SECOND_PICKUP]:
		var from: Vector2i = scene._combat_state["player"]["pos"]
		await click_tile(from)
		if not scene._player_movement_selected:
			var hovered: Control = root.gui_get_hovered_control()
			print("FIM03 movement input coords=%s hovered=%s board_pick=%s board_visual=%s player_turn=%s pool=%s mode=%s drag_start=%s movement_ready=%s" % [
				scene._board_global_position_for_tile(from), hovered.get_path() if hovered != null else "<none>",
				scene.board_view.tile_at_global_position(scene._board_global_position_for_tile(from)), scene.board_view.visible,
				scene._combat_engine.is_player_turn(scene._combat_state), scene._combat_state.get("player_movement_remaining"),
				scene._run_state.get("mode"), scene.board_view._left_drag_start_tile,
				scene._combat_engine.player_movement_targets(scene._combat_state)])
		if not check(scene._player_movement_selected and scene._player_movement_target_tiles.has(tile),
			"movement selection at %s to %s (%s)" % [from, tile, scene._player_movement_target_tiles]):
			return false
		await click_tile(tile)
		if not await wait_for(func() -> bool: return not scene._animation_lock and scene._combat_state.get("player", {}).get("pos") == tile, "the player to reach %s" % tile):
			return false
	if not check(scene._combat_state.get("collected_equipment", []) == ids, "loot collected in movement order"):
		return false
	check(prompt() == null, "prompt appeared during combat")
	await still("picked_up")
	return true

func finish_fight() -> bool:
	await key(KEY_1)
	var position: Vector2i = scene._combat_state["player"]["pos"]
	await click_tile(position)
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	var saw_victory: bool = false
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if not check(prompt() == null, "prompt appeared before reward selection"):
			return false
		if not saw_victory and scene._post_combat_victory_overlay.visible:
			saw_victory = true
			await still("victory")
		if scene._run_state.get("mode") == "reward" and not scene._animation_lock:
			break
	if not check(saw_victory and scene._run_state.get("mode") == "reward", "expected the live victory beat and reward screen"):
		return false
	return await close_rewards()

func close_rewards() -> bool:
	if not await wait_for(func() -> bool:
		return scene._run_state.get("mode") == "reward" and not scene._animation_lock \
			and not scene._reward_reveal_pending and not scene._reward_intro_pending(),
		"settled reward controls"):
		return false
	await settle()
	await still("rewards")
	var skip: Button = scene._relic_choice_bar.find_child("RewardRecoverButton", true, false) as Button
	if not check(skip != null and skip.is_visible_in_tree() and not skip.disabled, "reward skip is absent"):
		return false
	# The reward row can still fit itself after the reveal. Aim again until the
	# viewport confirms the control is under the pointer, then press it once.
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	while Time.get_ticks_msec() < deadline:
		await pointer(skip.get_global_rect().get_center())
		var hovered: Control = root.gui_get_hovered_control()
		if hovered == skip or (hovered != null and skip.is_ancestor_of(hovered)):
			await click(pointer_position)
			return await wait_for(func() -> bool: return scene._run_state.get("mode") == "room" and not scene._animation_lock, "return to the room")
	return check(false, "reward skip never became clickable in the viewport")

func prepare_shop() -> Control:
	var state: Dictionary = Fixture.shop()
	if not check(not state.is_empty(), "seed has no Scavenger in section one"):
		return null
	await install(state)
	var shop: Control = scene._scavenger_shop_view
	if not await wait_for(func() -> bool: return shop.visible and not scene._dialogue_active, "Scavenger presentation"):
		return null
	return shop

func begin_shop_purchase(shop: Control) -> String:
	var item_id: String = ""
	var stock: Array = scene._run_engine.merchant_offer_ids(scene._run_state, Run.MERCHANT_SCAVENGER)
	for id: String in stock:
		var slot: String = Data.equipment_slot(id)
		if not slot.is_empty() and not str(scene._run_state["equipped_equipment"].get(slot, "")).is_empty():
			item_id = id
			break
	var item: Control = shop._offer_sources.get("buy:" + item_id) as Control
	if not check(is_instance_valid(item), "no Scavenger gear with an occupied slot"):
		return ""
	await click_control(item)
	var buy: Control = shop.find_child("ScavengerTradeActionButton", true, false) as Control
	if not check(buy != null and buy.is_visible_in_tree(), "Scavenger purchase button is absent"):
		return ""
	await still("shop")
	await before_shop_buy()
	await click_control(buy)
	var effect_name: String = "MerchantAcquisition_" + item_id
	var effect: Node = shop.find_child(effect_name, true, false)
	if not check(is_instance_valid(effect) and prompt() == null, "prompt must wait for the purchase acquisition effect"):
		return ""
	await still("purchase")
	return item_id

func before_shop_buy() -> void:
	pass

func buy_shop_gear(shop: Control) -> String:
	var item_id: String = await begin_shop_purchase(shop)
	if item_id.is_empty():
		return ""
	var effect_name: String = "MerchantAcquisition_" + item_id
	shop_focus_before_prompt = root.gui_get_focus_owner()
	if not await wait_for(func() -> bool: return prompt() != null, "prompt over the Scavenger"):
		return ""
	check(not is_instance_valid(shop.find_child(effect_name, true, false)) and shop.visible, "Scavenger prompt opened before its effect ended")
	return item_id

func still(_name: String) -> void:
	await process_frame

func finish() -> void:
	Store.flush_pending_run_saves()
	Analytics.flush_pending_events()
	if Engine.get_write_movie_path().is_empty() and is_instance_valid(scene):
		scene.queue_free()
		await settle()
	# Keep the live game attached through the last recorded frame.
	preload("res://scripts/presentation_clock.gd").release_shutdown_callables()
	quit(0 if failures == 0 else 1)
