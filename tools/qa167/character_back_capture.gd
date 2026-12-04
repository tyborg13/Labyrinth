extends "res://tests/character_review_fixes_probe.gd"

const BACK_CAPTURE: String = "07_controller_back.png"

func _press_controller_button(button_index: int) -> void:
	await super._press_controller_button(button_index)
	if button_index != JOY_BUTTON_B:
		return
	var scrim: Control = _instance.get("_upgrade_scrim")
	var tooltip: Control = _instance.get("_controller_loadout_tooltip")
	var focus: Control = _viewport.gui_get_focus_owner()
	print("QA167 CHARACTER BACK controller=%s character_open=%s tooltip_open=%s focus=%s" % [
		_router.call("using_controller"), scrim.visible, is_instance_valid(tooltip), focus.name if focus != null else &""])
	# Save the base failure before the inherited assertion reports it.
	if DisplayServer.get_name() != "headless":
		await _capture_frame(BACK_CAPTURE)
		print(ProjectSettings.globalize_path(REVIEW_OUTPUT.path_join(BACK_CAPTURE)))
