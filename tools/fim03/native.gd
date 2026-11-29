extends "res://tools/fim03/session.gd"

const RealRun = preload("res://tools/fim03/real_run.gd")
const SHOT_SETTLE_SECONDS: float = 0.20
const MotionStrip = preload("res://tools/fim03/motion_strip.gd")
const DEFAULT_MOVIE_FPS: int = 30
const BEFORE_TRIGGER_SECONDS: float = 1.0
const PROMPT_READING_SECONDS: float = 2.0
const POINTER_TRAVEL_SECONDS: float = 0.3
const CARD_READING_SECONDS: float = 1.5
const BUTTON_HOLD_SECONDS: float = 0.5
const AFTER_CHOICE_SECONDS: float = 2.0
const CHARACTER_HOLD_SECONDS: float = 2.0

var case_id: String = OS.get_environment("FIM03_CASE")
var output_dir: String = OS.get_environment("FIM03_OUT")
var native: bool = DisplayServer.get_name() != "headless"

var movie_fps: int = maxi(DEFAULT_MOVIE_FPS, OS.get_environment("FIM03_CAPTURE_FPS").to_int())
var motion_strip: RefCounted
var real_run: RefCounted
var driver: RefCounted
const LAYOUT_FRAMES: int = RealRun.LAYOUT_FRAMES
var failed: bool:
	get: return real_run.failed

func _initialize() -> void:
	if case_id in ["a", "a-reduced"]:
		motion_strip = MotionStrip.new(self, native, output_dir)
		motion_strip.watch_open(case_id == "a", movie_fps)
	_run.call_deferred()

func _run() -> void:
	if not check(case_id in ["a", "a-reduced", "b", "c", "d", "e"], "native case must be a through e or a-reduced"):
		quit(1)
		return
	if not check(OS.get_environment("LABYRINTH_CEL_LOOK") == "all", "capture must use the cel look"):
		quit(1)
		return
	if native and not check(not output_dir.is_empty() and DirAccess.make_dir_recursive_absolute(output_dir) == OK, "output directory"):
		quit(1)
		return
	if case_id in ["a", "a-reduced"]:
		await _real_fight(case_id == "a-reduced")
	else:
		await start(false)
		if case_id == "c":
			await _shop()
		else:
			await _fight()
	if motion_strip != null: motion_strip.stop()
	print("FIM03 NATIVE %s %s %s" % [case_id, "render" if native else "dry-run", "PASS" if failures == 0 else "FAIL"])
	await finish()

func _real_fight(reduced: bool) -> void:
	real_run = RealRun.new(self)
	driver = real_run.driver
	var pickup: Dictionary = await real_run.play(reduced)
	if pickup.is_empty() or not await wait_for(func() -> bool: return prompt() != null, "real fight prompt"):
		return
	var id: String = pickup["equipment_id"]
	var slot: String = pickup["slot"]
	if not check(scene._equip_prompt_queue.peek(scene._run_state)["equipment_id"] == id, "real fight prompt shows the found gear"):
		return
	if not await wait_prompt_ready():
		return
	if reduced:
		await _finish_strip()
		return
	if not await _record_prompt(prompt().equip_button, "prompt", "prompt_tooltip") or not await _finish_strip():
		return
	if not await wait_prompt_closed():
		return
	if not check(prompt() == null and scene._run_state["equipped_equipment"][slot] == id, "Equip put the found gear on the hero"):
		return
	await still("equipped")
	await _hold(AFTER_CHOICE_SECONDS)
	# The normal travel map may now be visible. Dismiss it through input.
	if scene._large_map_scrim.visible:
		await key(KEY_ESCAPE)
	await _character(id, slot)
	await _hold(CHARACTER_HOLD_SECONDS)

func _fight() -> void:
	var ids: Array = {"b": [WEAPON], "d": [TRINKET], "e": [WARD_KITE, SECOND_SHIELD]}[case_id]
	if not await board_pickup(ids) or not await finish_fight():
		return
	if case_id == "d":
		await settle()
		if not check(prompt() == null and scene._run_state["equipped_equipment"]["trinket"] == TRINKET, "empty trinket slot should fill without a prompt"):
			return
		await still("auto_equipped")
		await _character(TRINKET, "trinket")
		return
	if not await wait_prompt_ready():
		return
	var current: Dictionary = scene._equip_prompt_queue.peek(scene._run_state)
	check(current["equipment_id"] == ids[0] and prompt().equip_button.has_focus(), "first comparison and default focus")
	await _settled_still("weapon_prompt" if case_id == "b" else "prompt")
	if case_id == "b":
		check(prompt().frame.size == Vector2(1380, 646), "weapon uses three scaled cards")
		await key(KEY_TAB)
		await _settled_still("keep_focus")
		await joy(JOY_BUTTON_B)
		await wait_prompt_closed()
		return
	var previous: Control = prompt()
	var previous_id: int = previous.get_instance_id()
	motion_strip = MotionStrip.new(self, native, output_dir)
	motion_strip.watch_handoff(previous)
	await click_control(previous.equip_button)
	if not await wait_prompt_ready(previous_id) or not await _finish_strip():
		return
	current = scene._equip_prompt_queue.peek(scene._run_state)
	check(current["equipment_id"] == ids[1] and current["replaced_equipment_id"] == ids[0], "second piece compares against the first equip")
	await _settled_still("second_prompt")
	await click_control(prompt().keep_button)
	await wait_prompt_closed()

func _character(item_id: String, slot: String) -> void:
	await click_control(scene.loadout_button)
	if await wait_for(func() -> bool: return scene._upgrade_scrim.visible, "Character screen"):
		check(scene._run_state["equipped_equipment"][slot] == item_id and scene._equipment_slot_panels.has(slot), "Character shows the worn gear")
		await _settled_still("character")

func _shop() -> void:
	var shop: Control = await prepare_shop()
	if shop == null:
		return
	var item: String = await buy_shop_gear(shop)
	if item.is_empty():
		return
	if not await wait_prompt_ready() or not await _record_prompt(prompt().keep_button, "shop_prompt", "shop_tooltip"):
		return
	if not await wait_prompt_closed():
		return
	check(prompt() == null and shop.visible and scene._run_state["equipment_inventory"].has(item), "Keep returns to the shop with the gear in the Pack")
	await _settled_still("shop_return")
	await _hold(AFTER_CHOICE_SECONDS)

func before_shop_buy() -> void:
	await _hold(BEFORE_TRIGGER_SECONDS)

func _record_prompt(button: Control, panel_shot: String, tooltip_shot: String) -> bool:
	await still(panel_shot)
	await _hold(PROMPT_READING_SECONDS)
	var card: Control = _first_new_card()
	if not check(card != null, "first NEW column card is present"):
		return false
	await _move_pointer_to(card)
	await _hold(CARD_READING_SECONDS)
	var stack: Control = scene._card_focus_tooltip_stack
	if not check(stack.visible and stack.get("_follow_target") == card, "NEW column card hovered with its tooltip open"):
		return false
	if native and not check(root.get_node("CursorFeedback").glyph_for_test().is_visible_in_tree(), "drawn cursor visible over the NEW card"):
		return false
	await still(tooltip_shot)
	await _move_pointer_to(button)
	await _hold(BUTTON_HOLD_SECONDS)
	await click_control(button)
	return true

func _first_new_card() -> Control:
	var panel: Control = prompt()
	for node: Node in panel._new_column.get_children():
		if node.has_node("CardScaleFrame"):
			return node.get_node("CardScaleFrame").get_child(0)
	return null

func _finish_strip() -> bool:
	if not await wait_for(motion_strip.done, "motion strip frames"):
		return false
	return motion_strip.write()

func _move_pointer_to(control: Control) -> void:
	var from: Vector2 = pointer_position
	var to: Vector2 = control.get_global_transform_with_canvas() * (control.size * 0.5)
	var count: int = roundi(POINTER_TRAVEL_SECONDS * movie_fps)
	for frame: int in range(1, count + 1):
		await pointer(from.lerp(to, float(frame) / count))

func _hold(seconds: float) -> void:
	await frames(roundi(seconds * movie_fps))

# CAP09 combat reads this SceneTree adapter.
func require(condition: bool, detail: String) -> bool:
	return real_run.require(condition, detail)

func frames(count: int) -> void:
	for _frame: int in range(count):
		await process_frame

func until(predicate: Callable, detail: String, limit: int = RealRun.ACTION_TIMEOUT_FRAMES) -> bool:
	return await real_run.until(predicate, detail, limit)

func click_named(parent: Node, node_name: String) -> void:
	await real_run.click_named(parent, node_name)

func battle() -> Dictionary:
	return real_run.battle()

func hand() -> Array:
	return real_run.hand()

func mode() -> String:
	return real_run.mode()

func combat_ready() -> bool:
	return real_run.combat_ready()

func _settled_still(name: String) -> void:
	await create_timer(SHOT_SETTLE_SECONDS).timeout
	await still(name)

func still(name: String) -> void:
	if not native:
		await process_frame
		return
	await RenderingServer.frame_post_draw
	var shot: Image = root.get_texture().get_image()
	var path: String = output_dir.path_join(name + ".png")
	if check(shot != null and shot.get_size() == Fixture.SIZE and shot.save_png(path) == OK, "capture " + name):
		print(path)
