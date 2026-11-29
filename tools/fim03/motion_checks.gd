extends RefCounted
## Deterministic checkpoints for the authored curves, then live unscaled-clock
## and departure checks on the same scene and input path used by the core proof.

const Fixture = preload("res://tools/fim03/fixture.gd")
const PanelScript = preload("res://scripts/equip_prompt_panel.gd")
const RuntimeClock = preload("res://scripts/presentation_clock.gd")
const Store = preload("res://scripts/progression_store.gd")
const First := "ward_kite"
const Second := "chain_guard"
const NativeSize := Vector2(1920, 1080)
const TimingAllowance: float = 0.28

var tree: SceneTree

func _init(owner: SceneTree) -> void:
	tree = owner

func run() -> void:
	await _normal()
	await _chain()
	await _shop_effect_chain()
	await _reduced()
	await _timescale()
	await _departure()
	await _double_click(false)
	await _double_click(true)
	await _held_accept(false)
	await _held_accept(true)
	await _hover_gate()

func _open(reduced: bool, ids: Array) -> Control:
	var base: Dictionary = Fixture.cleared_room()
	var scene: Node = tree.scene
	var current: Dictionary = scene._run_engine._apply_collected_equipment_to_owned_state(
		base.duplicate(true), {"collected_equipment": ids})
	await tree.install(current)
	scene._settings["reduced_motion"] = reduced
	scene._equip_prompt_queue.record(base, scene._run_state, "fight")
	scene._equip_prompt_queue.try_open(scene)
	var panel: Control = tree.prompt()
	tree.check(panel != null, "motion fixture opened the prompt")
	return panel

func _normal() -> void:
	var panel: Control = await _open(false, [First])
	if panel == null: return
	panel.set_process(false)
	var full: float = tree.scene._upgrade_scrim.color.a
	var good: bool = _pose(panel, 0.0, 0.0, 0.0, 0.96, 14.0)
	good = _pose(panel, 0.08, full * sin(PI * 0.08 / 0.50), 0.0, 0.96, 14.0) and good
	good = _pose(panel, 0.16, full * sin(PI * 0.16 / 0.50), 1.0 - pow(1.0 - 0.08 / 0.30, 3.0),
		lerpf(0.96, 1.0, 1.0 - pow(1.0 - 0.08 / 0.30, 3.0)), 14.0) and good
	good = _pose(panel, 0.25, full, 1.0 - pow(1.0 - 0.17 / 0.30, 3.0),
		lerpf(0.96, 1.0, 1.0 - pow(1.0 - 0.17 / 0.30, 3.0)), 14.0 * pow(0.7, 3.0)) and good
	good = _pose(panel, 0.38, full, 1.0, 1.0, 14.0 * pow(1.0 - 0.22 / 0.30, 3.0)) and good
	panel._advance_motion(0.459)
	await tree.key(KEY_ENTER)
	await tree.joy(JOY_BUTTON_A)
	await tree.click_control(panel.equip_button)
	good = good and not panel.input_live() and not panel.equip_button.has_focus() \
		and tree.scene._run_state["equipped_equipment"]["offhand"] == "splintered_shield"
	good = _pose(panel, 0.46, full, 1.0, 1.0, 0.0) and good
	if tree.check(good and panel.input_live() and panel.equip_button.has_focus(), "normal open curves and delayed focus/input"):
		print("FIM03 OPEN backdrop_a@0.00/0.25 panel_a@0.08/0.38 scale@0.08/0.38 rise@0.16/0.46 input_live@0.46 PASS")
	panel.select("equip")
	panel.set_process(false)
	var committed: bool = tree.scene._run_state["equipped_equipment"]["offhand"] == First
	var close_ok: bool = _pose(panel, 0.0, full, 1.0, 1.0, 0.0)
	close_ok = _pose(panel, 0.09, full * cos(PI * 0.09 / 0.40), 0.875, 0.9975, 0.0) and close_ok
	close_ok = _pose(panel, 0.18, full * cos(PI * 0.18 / 0.40), 0.0, 0.98, 0.0) and close_ok
	close_ok = close_ok and tree.prompt() == panel and not panel.input_live()
	panel._advance_motion(0.20)
	if tree.check(close_ok and committed and tree.prompt() == null and is_zero_approx(panel.color.a), "choice commits before the close finishes"):
		print("FIM03 CLOSE panel_a@0.00/0.18 scale@0.00/0.18 backdrop_a@0.00/0.20 commit@0.00 PASS")

func _chain() -> void:
	var old: Control = await _open(false, [First, Second])
	if old == null: return
	old.set_process(false)
	old._advance_motion(0.46)
	old.select("equip")
	old.set_process(false)
	var smallest: float = old.color.a
	for seconds: float in [0.0, 0.045, 0.09, 0.135, 0.179]:
		old._advance_motion(seconds)
		smallest = minf(smallest, old.color.a)
	old._advance_motion(0.18)
	var next: Control = tree.prompt()
	if not tree.check(next != null and next != old, "successor installed at the first close boundary"):
		return
	next.set_process(false)
	for seconds: float in [0.0, 0.08, 0.16, 0.30, 0.46]:
		next._advance_motion(seconds)
		smallest = minf(smallest, next.color.a)
	var full: float = tree.scene._upgrade_scrim.color.a
	var replacement: Dictionary = tree.scene._equip_prompt_queue.peek(tree.scene._run_state)
	if tree.check(is_equal_approx(smallest, full) and replacement["replaced_equipment_id"] == First
		and next.input_live(), "steady backdrop and fresh comparison through handoff"):
		print("FIM03 CHAIN backdrop_min=%.2f PASS" % smallest)

func _shop_effect_chain() -> void:
	var shop: Control = await tree.prepare_shop()
	if shop == null: return
	var previous_scale: float = Engine.time_scale
	Engine.time_scale = 0.25
	await _shop_effect_chain_at_slow_speed(shop)
	Engine.time_scale = previous_scale

func _shop_effect_chain_at_slow_speed(shop: Control) -> void:
	var first: String = await tree.begin_shop_purchase(shop)
	var second: String = await tree.begin_shop_purchase(shop)
	if first.is_empty() or second.is_empty(): return
	var first_effect: Node = shop.find_child("MerchantAcquisition_" + first, true, false)
	var second_effect: Node = shop.find_child("MerchantAcquisition_" + second, true, false)
	if not tree.check(first_effect != null and second_effect != null and tree.prompt() == null,
		"both purchase effects are still playing"):
		return
	first_effect.queue_free()
	if not await tree.wait_for(func() -> bool: return tree.prompt() != null, "first shop prompt"):
		return
	var panel: Control = tree.prompt()
	panel.set_process(false)
	panel._advance_motion(0.46)
	panel.select("keep")
	panel.set_process(false)
	panel._advance_motion(0.18)
	var full: float = tree.scene._upgrade_scrim.color.a
	var held: bool = tree.prompt() == panel and is_zero_approx(panel.frame.modulate.a) and is_equal_approx(panel.color.a, full)
	second_effect.queue_free()
	var panel_id: int = panel.get_instance_id()
	if not await tree.wait_for(func() -> bool:
		return tree.prompt() != null and tree.prompt().get_instance_id() != panel_id, "successor opens after its purchase effect"):
		return
	var comparison: Dictionary = tree.scene._equip_prompt_queue.peek(tree.scene._run_state)
	if tree.check(held and comparison["equipment_id"] == second and is_equal_approx(tree.prompt().color.a, full),
		"the shop scrim stays up until the next purchase completes"):
		print("FIM03 SHOP_CHAIN backdrop_min=%.2f after_purchase_effect=true PASS" % full)

func _reduced() -> void:
	var panel: Control = await _open(true, [First])
	if panel == null: return
	panel.set_process(false)
	var full: float = tree.scene._upgrade_scrim.color.a
	var good: bool = _pose(panel, 0.0, 0.0, 0.0, 1.0, 0.0)
	good = _pose(panel, 0.075, full * 0.5, 0.5, 1.0, 0.0) and good
	good = good and not panel.input_live()
	good = _pose(panel, 0.15, full, 1.0, 1.0, 0.0) and good
	good = good and panel.input_live() and panel.equip_button.has_focus()
	panel.select("keep")
	panel.set_process(false)
	good = _pose(panel, 0.06, full * 0.5, 0.5, 1.0, 0.0) and good
	panel._advance_motion(0.12)
	if tree.check(good and is_zero_approx(panel.color.a) and tree.prompt() == null, "reduced motion fades only"):
		print("FIM03 REDUCED open=0.15 close=0.12 scale=none rise=none input_live@0.15 PASS")

func _timescale() -> void:
	var previous_scale: float = Engine.time_scale
	var durations: Array[Vector2]
	for speed: float in [0.25, 4.0]:
		var panel: Control = await _open(false, [First])
		if panel == null: break
		Engine.time_scale = speed
		if not await tree.wait_prompt_ready(): break
		var opened: float = panel.motion_elapsed
		var close_started: int = RuntimeClock.ticks_usec(false)
		panel.select("keep")
		if not await tree.wait_prompt_closed(): break
		# The node may already be freed after queue_free. Use the same unscaled
		# UI clock for close timing from the choice to the first frame without it.
		durations.append(Vector2(opened, float(RuntimeClock.ticks_usec(false) - close_started) / 1000000.0))
	Engine.time_scale = previous_scale
	if tree.check(_durations_valid(durations), "both UI phases use real time at both engine speeds"):
		print("FIM03 TIMESCALE factors=0.25,4.0 open_seconds=%.3f,%.3f close_seconds=%.3f,%.3f PASS" %
			[durations[0].x, durations[1].x, durations[0].y, durations[1].y])

func _durations_valid(durations: Array[Vector2]) -> bool:
	if durations.size() != 2: return false
	for elapsed: Vector2 in durations:
		if elapsed.x < 0.46 or elapsed.x > 0.46 + TimingAllowance: return false
		if elapsed.y < 0.20 or elapsed.y > 0.20 + TimingAllowance: return false
	return true

func _departure() -> void:
	var open_panel: Control = await _open(false, [First])
	if open_panel == null: return
	var scene: Node = tree.scene
	var previous_mode: Node.ProcessMode = scene.process_mode
	var saved: bool = await scene._save_for_quit()
	var checkpoint: Dictionary = Store.load_saved_run()
	var new_in_pack: bool = scene._run_engine.loadout_asset_is_new(checkpoint, "equipment", First)
	new_in_pack = new_in_pack and (checkpoint.get("equipment_inventory", []) as Array).has(First)
	var detached: bool = tree.prompt() == null
	scene._resume_cancelled_departure(previous_mode, false, false)
	var closing: Control = await _open(false, [First])
	if closing == null: return
	closing.set_process(false)
	closing._advance_motion(0.46)
	closing.select("keep")
	await tree.install(Fixture.cleared_room())
	if tree.check(saved and detached and new_in_pack and tree.prompt() == null
		and not tree.scene._equip_prompt_queue.has_pending(), "departure during open and reload during close"):
		print("FIM03 MOTION_DEPARTURE opening_save_quit=clear closing_reload=clear PASS")

func _pose(panel: Control, seconds: float, backdrop: float, alpha: float, scale: float, rise: float) -> bool:
	panel._advance_motion(seconds)
	return is_equal_approx(panel.color.a, backdrop) and is_equal_approx(panel.frame.modulate.a, alpha) \
		and is_equal_approx(panel.frame.scale.x, scale) and is_equal_approx(panel._new_column.position.y, rise) \
		and panel.frame.pivot_offset == panel.frame.size * 0.5 \
		and panel.get_viewport_rect().size == NativeSize

func _double_click(reduced: bool) -> void:
	var first: Control = await _open(reduced, [First, Second])
	if first == null: return
	first.set_process(false)
	var point: Vector2 = first.equip_button.get_global_rect().get_center()
	await tree.pointer(point)
	tree.mouse_button(point, true)
	first._advance_motion(first._open_seconds())
	point = first.equip_button.get_global_rect().get_center()
	tree.mouse_button(point, false)
	if not tree.check(first.input_live(), "a press before input-live cannot choose on release"):
		return
	var first_id: int = first.get_instance_id()
	await tree.click_control(first.equip_button)
	if not await tree.wait_prompt_ready(first_id): return
	var next: Control = tree.prompt()
	point = next.equip_button.get_global_rect().get_center()
	# Inject the OS double-click flag on the second press after the successor
	# is live, independent of the host's double-click detection interval.
	await tree.pointer(point)
	tree.mouse_button(point, true, true)
	tree.mouse_button(point, false)
	tree.mouse_button(point, true)
	tree.mouse_button(point, false, true)
	if tree.check(next.input_live() and _equipped_once(), "flagged press and flagged release cannot choose"):
		print("FIM04 DOUBLE_CLICK reduced=%s equipped=1 PASS" % str(reduced))
	await tree.click_control(next.keep_button)
	await tree.wait_prompt_closed()

func _held_accept(controller: bool) -> void:
	var first: Control = await _open(true, [First, Second])
	if first == null: return
	first.set_process(false)
	var first_id: int = first.get_instance_id()
	_accept_input(controller, true)
	first._advance_motion(first._open_seconds())
	if not tree.check(first.input_live(), "a held press from opening has not chosen"):
		return
	_accept_input(controller, true)
	if not tree.check(first.input_live(), "input-live only accepts fresh presses"):
		return
	_accept_input(controller, false)
	_accept_input(controller, true)
	if not await tree.wait_prompt_ready(first_id): return
	var next: Control = tree.prompt()
	if not controller:
		tree.key_input(KEY_ENTER, true, true)
	_accept_input(controller, true)
	_accept_input(controller, false)
	if tree.check(next.input_live() and _equipped_once(), "accept held over from the previous prompt cannot choose"):
		print("FIM04 %s equipped=1 PASS" % ("HELD_CONTROLLER" if controller else "HELD_KEY"))
	await tree.key(KEY_TAB)
	_accept_input(controller, true)
	_accept_input(controller, false)
	await tree.wait_prompt_closed()

func _accept_input(controller: bool, pressed: bool) -> void:
	if controller:
		tree.joy_input(JOY_BUTTON_A, pressed)
	else:
		tree.key_input(KEY_ENTER, pressed)

func _equipped_once() -> bool:
	return tree.scene._run_state["equipped_equipment"]["offhand"] == First \
		and tree.scene._run_state["equipment_inventory"].has(Second)

func _hover_gate() -> void:
	var panel: Control = await _open(false, [First])
	if panel == null: return
	panel.set_process(false)
	var card: Control = panel._new_column.find_child("CardWidget", true, false)
	var stack: Control = tree.scene._card_focus_tooltip_stack
	await tree.pointer(card.get_global_rect().get_center())
	var clear: bool = not stack.visible and stack._entries.is_empty() and panel.frame.modulate.a == 0.0
	panel._advance_motion(panel._open_seconds() * 0.5)
	await tree.pointer(card.get_global_rect().get_center())
	clear = clear and not stack.visible and stack._entries.is_empty() and panel.frame.modulate.a > 0.0
	panel._advance_motion(panel._open_seconds())
	await tree.pointer(card.get_global_rect().get_center())
	if tree.check(clear and stack.visible and not stack._entries.is_empty(),
		"incoming card hover activates with input-live"):
		print("FIM04 HOVER_BEFORE_LIVE tooltips=0 PASS")
	await tree.key(KEY_ESCAPE)
	await tree.wait_prompt_closed()
