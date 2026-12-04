extends "res://tools/fel89/connector_probe.gd"
## Real animated rail replacement, with one viewport mouse event before death.

const RAIL_WINDOW := Vector2i(1920, 1080)
const POINTER_OUTSIDE_RAIL := Vector2(5, 800)

class HeadlessRailScene extends FinalCases.LiveRailScene:
	# The headless display has no OS cursor, but Viewport.push_input still
	# drives the real GUI enter/exit path.
	var viewport_pointer := Vector2(-1.0, -1.0)

	func _current_mouse_position() -> Vector2:
		return viewport_pointer

func _run() -> void:
	Runtime.apply_from_environment()
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	root.size = RAIL_WINDOW
	root.content_scale_size = RAIL_WINDOW
	_engine = Combat.new()
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["reduced_motion"] = false
	Settings.set_storage_path("user://fel89b-rail-settings.json")
	Settings.save_settings(settings)
	FinalCases.Store.set_storage_path("user://fel89b-rail-progress.json")
	FinalCases.Store.set_run_storage_path("user://fel89b-rail-run.save")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "--g2" in args:
		await _menu_case()
	elif "--gap" in args or "--g1" in args:
		await _gap_case("--g1" in args)
	else:
		await _death_case(false)
		await _death_case(true)
	print("FEL89B RAIL REBUILD: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(int(_failures != 0))

func _death_case(with_focus: bool) -> void:
	var scene: Control = FinalCases.LiveFight.Run.instantiate()
	scene.set_script(HeadlessRailScene)
	root.add_child(scene)
	for frame: int in FinalCases.LIVE_RAIL_READY_FRAMES: await process_frame
	FinalCases.LiveFight.configure(scene, false)
	for frame: int in FinalCases.LIVE_RAIL_SETTLE_FRAMES: await process_frame
	scene._begin_player_movement_selection()
	var portraits: Dictionary
	for slot: Control in scene._turn_order_bar.get_children():
		if slot.has_meta("rail_hover_entry"):
			portraits.get_or_add(slot.get_meta("rail_hover_entry")[1], slot)
	_expect(portraits.size() >= 3 and scene._player_movement_selected and not scene._reduced_motion_enabled(),
		"The live fixture needs three portraits, a movement forecast and an animated rail")
	if portraits.size() < 3:
		scene.free()
		return
	var a: Control = portraits.values()[0]
	var b: Control = portraits.values()[1]
	var c: Control = portraits.values()[2]
	var a_entry: Array = a.get_meta("rail_hover_entry")
	var b_entry: Array = b.get_meta("rail_hover_entry")
	var c_key: String = c.get_meta("rail_hover_entry")[1]
	var b_id: int = b.get_instance_id()
	if with_focus: scene._controller_set_focus_candidate(scene._controller_candidate_for_control(a), true)
	var mouse := InputEventMouseMotion.new()
	mouse.position = b.get_global_transform_with_canvas() * (b.size * 0.5)
	mouse.global_position = mouse.position
	scene.viewport_pointer = mouse.position
	root.push_input(mouse, true)
	await process_frame
	_expect(scene._turn_order_hovered_enemy_key == b_entry[1] and (not with_focus or a.has_focus()),
		"Viewport pointer owns B before death, independently of A's focus")
	var state: Dictionary = scene._combat_state
	var before: Array[Dictionary] = scene._turn_order_entries_from_state(state)
	var defeated_index: int = _engine._enemy_index_for_id(state, int(c_key.trim_prefix("enemy_")))
	var after_state: Dictionary = _engine._damage_enemy(state.duplicate(true), defeated_index, FinalCases.LIVE_RAIL_LETHAL_DAMAGE, false, true)
	var after: Array[Dictionary] = scene._turn_order_entries_from_state(after_state)
	scene._animation_lock = true
	scene._combat_state = after_state
	await scene._animate_turn_order_transition(before, after, {"enemy:%s" % c_key: true})
	scene.record_rail_publications = true
	scene._animation_lock = false
	for frame: int in FinalCases.LIVE_RAIL_UNLOCK_FRAMES: await process_frame
	var replacement: Control
	for slot: Control in scene._turn_order_bar.get_children():
		if not Rect2(Vector2.ZERO, slot.size).has_point(slot.get_global_transform_with_canvas().affine_inverse() * mouse.position): continue
		replacement = slot
	var owner: String = scene._turn_order_hovered_enemy_key
	_expect(replacement != null and replacement.get_instance_id() != b_id and replacement.get_meta("rail_hover_entry", []) == b_entry,
		"B's replacement occupies the stationary viewport pointer")
	var focus_owner: Control = root.gui_get_focus_owner()
	_expect(not with_focus or (focus_owner != null and focus_owner.get_meta("rail_hover_entry", []) == a_entry),
		"Controller focus stays on A")
	_expect(owner == b_entry[1] and scene.board_owners == [[b_entry[1]]] and scene.forecast_targets == [b_entry[0]],
		"Unlock publishes B's isolation and forecast exactly once without pointer motion")
	print("FEL89B STATIONARY POINTER controller=%s expected=%s actual=%s board=%s forecast=%s" %
		[with_focus, b_entry[1], owner, scene.board_owners, scene.forecast_targets])
	scene.free()

func _gap_case(check_exit: bool) -> void:
	var scene: Control = FinalCases.LiveFight.Run.instantiate()
	scene.set_script(HeadlessRailScene)
	root.add_child(scene)
	for frame: int in FinalCases.LIVE_RAIL_READY_FRAMES: await process_frame
	FinalCases.LiveFight.configure(scene, false)
	for frame: int in FinalCases.LIVE_RAIL_SETTLE_FRAMES: await process_frame
	scene._begin_player_movement_selection()
	var state: Dictionary = scene._combat_state
	var before: Array[Dictionary] = scene._turn_order_entries_from_state(state)
	var rail: Control = scene._turn_order_bar
	var original: Array[Rect2]
	for slot: Control in rail.get_children(): original.append(slot.get_global_rect())
	var defeated_index: int = _engine._enemy_index_for_id(state, 1)
	var after_state: Dictionary = _engine._damage_enemy(state.duplicate(true), defeated_index, FinalCases.LIVE_RAIL_LETHAL_DAMAGE, false, true)
	var after: Array[Dictionary] = scene._turn_order_entries_from_state(after_state)
	# Find a screen pixel that the final layout gives to enemy_2 and the
	# initial layout gives to the rail itself. Restore before injecting input.
	scene._set_turn_order_bar_entries(after)
	var pointer := Vector2.INF
	var target := Vector2i(-1, -1)
	for slot: Control in rail.get_children():
		var entry: Array = slot.get_meta("rail_hover_entry", [])
		if entry.is_empty() or entry[1] != "enemy_2": continue
		var rect: Rect2 = slot.get_global_rect()
		for y: int in range(ceili(rect.position.y) + 1, floori(rect.end.y)):
			var candidate := Vector2(rect.get_center().x, y)
			if not rail.get_global_rect().has_point(candidate) or original.any(func(old: Rect2) -> bool: return old.has_point(candidate)): continue
			pointer = candidate
			target = entry[0]
			break
		if pointer.is_finite(): break
	scene._set_turn_order_bar_entries(before)
	for frame: int in FinalCases.LIVE_RAIL_UNLOCK_FRAMES: await process_frame
	_expect(pointer.is_finite(), "The animation fixture has a gap opening onto enemy_2")
	if not pointer.is_finite():
		scene.free()
		return
	var mouse := InputEventMouseMotion.new()
	mouse.position = pointer
	mouse.global_position = pointer
	scene.viewport_pointer = pointer
	root.push_input(mouse, true)
	await process_frame
	var starts_in_gap: bool = root.gui_get_hovered_control() == rail and scene._turn_order_hovered_enemy_key.is_empty()
	_expect(starts_in_gap and scene._player_movement_selected, "The unmoving pointer starts in the rail gap with a live Pass forecast")
	scene._animation_lock = true
	scene._combat_state = after_state
	await scene._animate_turn_order_transition(before, after, {"enemy:enemy_1": true})
	scene.record_rail_publications = true
	scene._animation_lock = false
	for frame: int in FinalCases.LIVE_RAIL_UNLOCK_FRAMES: await process_frame
	_expect(scene._turn_order_hovered_enemy_key == "enemy_2" and scene.board_owners == [["enemy_2"]] and scene.forecast_targets == [target],
		"Death slides enemy_2 under a stationary pointer, publishing isolation and Pass once")
	print("FEL89B R1 F1 gap=%s pointer=%s owner=%s board=%s forecast=%s" %
		[starts_in_gap, pointer, scene._turn_order_hovered_enemy_key, scene.board_owners, scene.forecast_targets])
	if check_exit:
		scene.board_owners.clear()
		scene.forecast_targets.clear()
		_move_pointer(scene, POINTER_OUTSIDE_RAIL)
		for frame: int in FinalCases.LIVE_RAIL_UNLOCK_FRAMES: await process_frame
		_expect(scene._turn_order_hovered_enemy_key.is_empty() and scene.board_owners == [[]]
			and scene.forecast_targets == [Vector2i(-1, -1)], "Leaving a position-acquired portrait clears isolation and Pass once")
		print("FEL89B R2 G1 owner=%s board=%s forecast=%s" %
			[str(scene._turn_order_hovered_enemy_key), scene.board_owners, scene.forecast_targets])
	scene.free()

func _menu_case() -> void:
	var scene: Control = FinalCases.LiveFight.Run.instantiate()
	scene.set_script(HeadlessRailScene)
	root.add_child(scene)
	for frame: int in FinalCases.LIVE_RAIL_READY_FRAMES: await process_frame
	FinalCases.LiveFight.configure(scene, false)
	for frame: int in FinalCases.LIVE_RAIL_SETTLE_FRAMES: await process_frame
	var rail: Control = scene._turn_order_bar
	var portrait: Control
	for slot: Control in rail.get_children():
		if slot.get_meta("rail_hover_entry", []).has("enemy_1"):
			portrait = slot
			break
	_expect(portrait != null, "The pause test needs the first enemy portrait")
	if portrait == null:
		scene.free()
		return
	var pointer: Vector2 = portrait.get_global_transform_with_canvas() * (portrait.size * 0.5)
	scene._open_menu_overlay()
	for frame: int in FinalCases.LIVE_RAIL_UNLOCK_FRAMES: await process_frame
	_move_pointer(scene, pointer)
	await process_frame
	var hovered: Control = root.gui_get_hovered_control()
	var blocked: bool = scene._menu_scrim.visible and is_instance_valid(hovered) and hovered != rail and not rail.is_ancestor_of(hovered)
	_expect(blocked and scene._turn_order_hovered_enemy_key.is_empty(), "The visible menu owns hover over the portrait")
	scene._combat_hud_layout.right_column.invalidate()
	scene._set_turn_order_bar_entries(scene._turn_order_entries_from_state(scene._combat_state))
	await process_frame
	var rebuilt_owner: String = scene._turn_order_hovered_enemy_key
	_move_pointer(scene, POINTER_OUTSIDE_RAIL)
	await process_frame
	_move_pointer(scene, pointer)
	for frame: int in FinalCases.LIVE_RAIL_UNLOCK_FRAMES: await process_frame
	_expect(rebuilt_owner.is_empty() and scene._turn_order_hovered_enemy_key.is_empty() and scene._menu_scrim.visible,
		"The menu blocks rail pointer ownership through rebuild and motion")
	print("FEL89B R2 G2 scrim_owns_hover=%s after_rebuild=%s after_motion=%s" %
		[blocked, rebuilt_owner, scene._turn_order_hovered_enemy_key])
	scene.free()

func _move_pointer(scene: Control, pointer: Vector2) -> void:
	var mouse := InputEventMouseMotion.new()
	mouse.position = pointer
	mouse.global_position = pointer
	scene.viewport_pointer = pointer
	root.push_input(mouse, true)
