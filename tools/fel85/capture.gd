extends "reason_driver.gd"

const Cel = preload("res://scripts/cel_look.gd")
const EDGE_CARD_INSET := Typography.SAFE_MARGIN + 8.0
const FRAMES := [
	["mouse_no_card_plays", RANGED_CARD, "budget", "No Card Plays left"],
	["shocked", RANGED_CARD, "shocked", "Shocked: can't attack"],
	["immobilized", MOVE_CARD, "immobilized", "Immobilized: can't move"],
	["no_target", TARGET_CARD, "out_of_range", "No target"],
	["controller_confirm", RANGED_CARD, "shocked", "Shocked: can't attack"],
	["full_hand_left_clamp", RANGED_CARD, "budget", "No Card Plays left"],
	["full_hand_right_clamp", RANGED_CARD, "budget", "No Card Plays left"],
	["reduced_motion", RANGED_CARD, "shocked", "Shocked: can't attack"],
]

var output: String

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--output="): output = arg.trim_prefix("--output=")
	var dry_requested: bool = args.has("--dry-run")
	var headless: bool = DisplayServer.get_name() == "headless"
	if not _check(dry_requested == headless and Cel.mode == "all" and not Cel._files.is_empty(),
		"use the installed cel look and --dry-run for headless only"):
		await _finish()
		return
	if not headless and not _check(output.is_absolute_path() and DirAccess.make_dir_recursive_absolute(output) == OK,
		"windowed capture requires an absolute writable --output= directory"):
		await _finish()
		return
	if await _start():
		_prepare_feedback()
		for sample: Array in FRAMES:
			await _sample_frame(sample[0], sample[1], sample[2], sample[3])
	print("FEL85 CAPTURE SETUP %s dry_run=%s" % ["PASS" if failures == 0 else "FAIL", dry])
	await _finish()

func _sample_frame(name: String, card: String, condition: String, expected: String) -> void:
	var reduced: bool = name == "reduced_motion"
	await _load_reason(card, condition, reduced)
	var index: int = 0
	match name:
		"controller_confirm":
			if not _check(await _focus_first_card(), name + " focuses the first card"): return
			_joy(JOY_BUTTON_A)
		"full_hand_left_clamp", "full_hand_right_clamp":
			var left: bool = name == "full_hand_left_clamp"
			index = 0 if left else scene.hand_box.get_child_count() - 1
			if not _check(scene.hand_box.get_child_count() == EngineRules.MAX_HAND_SIZE, name + " has a full hand"): return
			_place_edge_card(index, left)
			_key((KEY_1 + index) as Key)
		_:
			_mouse(index)
	if not _check(label.visible and label.text == expected and scene._selected_card_index == -1, name + " shows the expected rejection"): return
	if reduced:
		feedback._update_labels(feedback.reason_started_usec)
		_check(label.modulate.a == 0.0 and _matches_anchor(index), name + " starts at rest without rise")
	if not _check(await _wait(_in_middle_hold), name + " reached mid-hold"): return
	await _settle()
	if not _check(_matches_anchor(index) and label.modulate.a == 1.0, name + " at the live clamped card anchor"): return
	if name.ends_with("_clamp"):
		var safe: Rect2 = canvas.get_visible_rect().grow(-Typography.SAFE_MARGIN)
		var shown_edge: float = label.position.x if index == 0 else label.get_rect().end.x
		var safe_edge: float = safe.position.x if index == 0 else safe.end.x
		if not _check(is_equal_approx(shown_edge, safe_edge), name + " reached the actual safe-area edge"): return
	if not dry:
		await RenderingServer.frame_post_draw
		var frame: Image = canvas.get_texture().get_image()
		if not _check(frame != null and frame.get_size() == SIZE, name + " is a native 1920x1080 frame"): return
		var path: String = output.path_join(name + ".png")
		if not _check(frame.save_png(path) == OK, "wrote " + path): return
		print(path)
	print("FEL85 CAPTURE PASS " + name)

func _place_edge_card(index: int, left: bool) -> void:
	# Offset the full production fan within the proof viewport to exercise clamps
	# that the normally centered hand does not reach in a 1920x1080 composition.
	scene.hand_box.snap_hand_motion()
	var edge_x: float = EDGE_CARD_INSET if left else SIZE.x - EDGE_CARD_INSET
	scene.hand_box.position.x += edge_x - _card_point(index).x
