extends "res://tools/qa152/undo.gd"
## Encore discard Cancel witness from the qa-152 round-2 review.

func _run() -> void:
	if not await _setup_fixture():
		quit(2)
		return
	_scene._combat_state["deck"]["discard"].append("brace")
	_scene._run_state = _scene._run_engine.set_combat_state(_scene._run_state, _scene._combat_state)
	await _walk(HERO, FIRST_TILE, "encore_walk")
	_scene._begin_encore_card_selection("encore")
	var opened: bool = _scene._controller_modal_visible() and _button.is_visible_in_tree() and not _button.undo_available()
	print("QA152 ENCORE open modal=%s visible=%s usable=%s" % [
		_scene._controller_modal_visible(), _button.is_visible_in_tree(), _button.undo_available()])
	var before: int = _button._ui33_refreshes
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	_scene._input(cancel)
	var modal: bool = _scene._controller_modal_visible()
	var visible: bool = _button.is_visible_in_tree()
	var usable: bool = _button.undo_available()
	var refreshes: int = _button._ui33_refreshes - before
	print("QA152 ENCORE first_live_frame modal=%s visible=%s usable=%s sync_refreshes=%d" % [
		modal, visible, usable, refreshes])
	if not opened or modal or not visible or not usable or refreshes != 1: _failures += 1
	if not await _settle(): _failures += 1
	_scene.queue_free()
	await process_frame
	print("QA152 ENCORE RESULT: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)
