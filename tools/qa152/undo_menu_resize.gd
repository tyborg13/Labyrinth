extends "res://tools/qa152/undo.gd"
## Pause and resize witness distilled from the qa-152 review probe.

const SAMPLE_FRAMES := 12
const RESIZE_DELTA := Vector2(1, 0)

func _run() -> void:
	if not await _setup_fixture():
		quit(2)
		return
	await _walk(HERO, FIRST_TILE, "first_walk")
	await _check_pause(true)
	await _undo("last_undo", false, HERO)
	await _check_pause(false)
	_scene.queue_free()
	await process_frame
	print("QA152 UNDO MODAL RESULT: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)

func _check_pause(expected: bool) -> void:
	_scene._on_menu_button_pressed()
	await _sample_frames("paused", expected, true)
	_scene.size += RESIZE_DELTA
	await _sample_frames("paused_after_resize", expected, true)
	_scene._close_menu_overlay()
	# Sample synchronously, before the next layout flush or process frame.
	var visible: bool = _button.is_visible_in_tree()
	var usable: bool = _button.undo_available()
	print("QA152 UNDO MODAL first_live_frame visible=%s usable=%s expected=%s" % [visible, usable, expected])
	if _scene._controller_modal_visible() or visible != expected or usable != expected:
		_failures += 1
	await _sample_frames("after_close", expected, false)

func _sample_frames(label: String, expected_visible: bool, modal: bool) -> void:
	var matches: int = 0
	for frame: int in range(SAMPLE_FRAMES):
		await process_frame
		if (_scene._controller_modal_visible() == modal
			and _button.is_visible_in_tree() == expected_visible
			and _button.undo_available() == (expected_visible and not modal)):
			matches += 1
	print("QA152 UNDO MODAL case=%s expected_visible=%s matched=%d/%d" % [
		label, expected_visible, matches, SAMPLE_FRAMES])
	if matches != SAMPLE_FRAMES: _failures += 1
