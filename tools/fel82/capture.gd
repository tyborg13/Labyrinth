extends "res://tools/fel82/driver.gd"

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	dry = args.has("--dry-run")
	for arg: String in args:
		if arg.begins_with("--output="): output = arg.trim_prefix("--output=")
	if dry != (DisplayServer.get_name() == "headless") or OS.get_environment("LABYRINTH_CEL_LOOK") != "all":
		await _finish("use LABYRINTH_CEL_LOOK=all and --dry-run only with headless")
		return
	if not dry and (Cel._files.is_empty() or not output.is_absolute_path() or DirAccess.make_dir_recursive_absolute(output) != OK):
		await _finish("native capture needs installed cel variants and an absolute writable --output= directory")
		return
	var base: Dictionary = await _start()
	if base.is_empty():
		await _finish("fixture setup")
		return
	for sample: Dictionary in CASES:
		if not await _sample(base, sample):
			await _finish(sample["card"])
			return
	if not await _extra_frames(base):
		await _finish("Sidestep Slash extra frames")
		return
	print("FEL82 CAPTURE SETUP: PASS dry_run=", dry)
	await _finish("")

func _sample(base: Dictionary, sample: Dictionary) -> bool:
	var card: String = sample["card"]
	var near: Vector2i = sample["near"]
	if not await _select(base, card): return false
	var hp: int = _enemy_hp(scene._combat_state)
	_hover(near)
	await _settle()
	if not _check(_tone("move") and _route_ends(near) and not _hint_visible(), card + " reachable attack has no label"): return false
	if not await _capture(card + "_hover_with_target"): return false
	_hover(Fixture.ENEMY)
	await _settle()
	var forecast: Dictionary = scene._pass_preview_confirmed_hover_state(Fixture.ENEMY)
	if not _check(_tone("attack") and _route_ends(near) and not _hint_visible()
		and not forecast.is_empty() and _enemy_hp(forecast) < hp, card + " shortcut still previews damage"): return false
	if not await _capture(card + "_shortcut_hover"): return false
	_hover(Fixture.FAR)
	if not _check(await _wait(_hint_faded_in) and _tone("move") and _route_ends(Fixture.FAR), card + " No target fades in on an empty move aim"): return false
	if not await _capture(card + "_hover_no_target"): return false
	# Witness the 11-10 rule with a landing that had an attack in reach.
	_hover(near)
	_commit(near)
	if not _check(await _wait(_published.bind(near, hp, false)) and not _hint_visible(), card + " reachable attack is skipped on a floor click"): return false
	if not await _capture(card + "_committed_move_only"): return false
	return await _wait(_play_has_finished)

func _extra_frames(base: Dictionary) -> bool:
	var card: String = CASES[0]["card"]
	var near: Vector2i = CASES[0]["near"]
	if not await _select(base, card): return false
	_hover(Fixture.FAR)
	if not await _wait(_hint_faded_in): return false
	_hover(near)
	if not _check(not _hint_visible(), "leaving the tile hides the label immediately"): return false
	await _settle()
	if not _check(not _hint_visible() and _route_ends(near), "reachable destination stays free of the label"): return false
	if not await _capture("label_after_leave"): return false

	scene._settings["reduced_motion"] = true
	_hover(Fixture.FAR)
	scene._refresh_board_hover_presentation()
	var feedback: CanvasLayer = scene._target_click_feedback
	var label: Control = _hint()
	var rest: Rect2 = feedback._rest_rect(label, Fixture.FAR, feedback.no_target_drop)
	feedback._update_labels(feedback.no_target_started_usec)
	if not _check(label.position.is_equal_approx(rest.position) and label.modulate.a == 0.0, "reduced-motion label starts at rest"): return false
	if not _check(await _wait(_hint_faded_in) and label.position.is_equal_approx(rest.position), "reduced-motion label fades in without rising"): return false
	if not await _capture("no_target_label_reduced_motion"): return false

	scene._settings["reduced_motion"] = false
	await scene._on_board_cancel_requested()
	root.get_node("InputRouter").set_modality("controller")
	if not await _select(base, card): return false
	scene._controller_region = "board"
	scene._controller_set_board_tile(Fixture.FAR)
	if not _check(await _wait(_hint_faded_in) and scene._controller_board_tile == Fixture.FAR, "controller focus shows the same label"): return false
	return await _capture("controller_no_target")

func _tone(value: String) -> bool:
	var border: Node2D = scene.board_view._targeted_tile_highlight
	var threat: Node2D = scene.board_view._targeted_tile_threat
	return border.visible and border.tone == value and threat.get_index() > border.get_index()

func _route_ends(tile: Vector2i) -> bool:
	var route: Array = scene.board_view.presentation.get("path_tiles", [])
	return not route.is_empty() and route.back() == tile

func _play_has_finished() -> bool:
	return play_finished

func _capture(name: String) -> bool:
	if not dry:
		await RenderingServer.frame_post_draw
		var frame: Image = canvas.get_texture().get_image()
		if not _check(frame != null and frame.get_size() == SIZE, name + " has a native 1920x1080 backing"): return false
		var path: String = output.path_join(name + ".png")
		if not _check(frame.save_png(path) == OK, "write " + path): return false
		print(path)
	print("FEL82 CAPTURE PASS " + name)
	return true
