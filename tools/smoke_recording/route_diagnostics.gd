extends RefCounted
## Preserve click geometry even when the target disappears before its wait ends.

var _recorded: bool
var _point: Variant
var _hovered: String
var _target: String
var _rect: Variant

func remember(point: Variant, target: Control, label: String = "<none>") -> void:
	_recorded = true
	_point = point
	_hovered = "<unchecked>"
	_target = _control_path(target) if is_instance_valid(target) else label
	_rect = _control_rect(target)

func record_hover(control: Control) -> void:
	_hovered = _control_path(control)

func report(frame: int, scene: Node) -> void:
	if not _recorded: return
	print("CAP09 DIAG frame=%d click_point=%s hovered=%s target=%s target_rect=%s" % [
		frame, str(_point), _hovered, _target, str(_rect)])
	var in_run: bool = is_instance_valid(scene) and scene.name == "RunScene"
	var state: Dictionary = scene.get("_combat_state") if in_run else {}
	var phase: String = str(state.get("current_actor", {}).get("kind", "<none>"))
	var map_scrim: Control = scene.get("_large_map_scrim") if in_run else null
	print("CAP09 DIAG animation_lock=%s selected_card_index=%s combat_phase=%s large_map_open=%s" % [
		str(scene.get("_animation_lock")) if in_run else "<none>",
		str(scene.get("_selected_card_index")) if in_run else "<none>", phase, _visible(map_scrim)])
	var notice: Control = scene.get("log_overlay") if in_run else null
	var notice_label: RichTextLabel = scene.get("log_label") if in_run else null
	var notice_text: String = notice_label.text if is_instance_valid(notice_label) else ""
	print("CAP09 DIAG LogOverlay rect=%s visible=%s text=%s" % [
		str(_control_rect(notice)), _visible(notice), JSON.stringify(notice_text)])

func _control_path(control: Control) -> String:
	return str(control.get_path()) if is_instance_valid(control) and control.is_inside_tree() else "<none>"

func _control_rect(control: Control) -> Variant:
	if not is_instance_valid(control) or not control.is_inside_tree(): return null
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)

func _visible(control: Control) -> bool:
	return is_instance_valid(control) and control.is_visible_in_tree()
