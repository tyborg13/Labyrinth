extends RefCounted
## Inspect the live scene geometry and font outlines in either renderer mode.

const TextAudit = preload("res://tools/pol79/text_audit.gd")
const EDGE_TOLERANCE := 0.75
const POPUP_SURFACES := [
	"SettingsPanel", "ChroniclePanel", "RunEndChronicle", "GrimoireScrim",
	"NewDescentPanel", "OpeningBoonOverlay", "MagicPurgeOverlay", "EventView",
	"RunEndRecapOverlay", "LargeMapScrim", "PreBattleScrim", "MenuScrim",
	"PileScrim", "CardUpgradeScrim", "RelicChoiceOverlay", "PassForecastFocusTooltip",
	"PinnedTooltipScrim", "SkillStatusScrim", "SkillChoiceScrim", "ScavengerShopView"
]

var _text = TextAudit.new()

func inspect(viewport: Viewport) -> Dictionary:
	var stage := Rect2(Vector2.ZERO, viewport.get_visible_rect().size)
	var unbounded := stage.grow(stage.size.length() * 2.0)
	var report := {"small_text": [], "clipped_text": [], "interactive_overlaps": [], "interactive_outside": [], "popup_overlaps_info": []}
	var targets: Array[Dictionary]
	_scan(viewport, viewport, Transform2D.IDENTITY, unbounded, unbounded, "", report, targets)
	for index: int in range(targets.size()):
		var first: Dictionary = targets[index]
		var rect: Rect2 = first["rect"]
		if not stage.grow(EDGE_TOLERANCE).encloses(rect):
			report["interactive_outside"].append(_summary(first))
		if not stage.intersects(rect): continue
		for other_index: int in range(index + 1, targets.size()):
			var second: Dictionary = targets[other_index]
			if first.node.is_ancestor_of(second.node) or second.node.is_ancestor_of(first.node): continue
			var overlap: Rect2 = rect.intersection(second.rect).intersection(stage)
			if overlap.size.x <= EDGE_TOLERANCE or overlap.size.y <= EDGE_TOLERANCE: continue
			var cross_popup: bool = first.popup != second.popup and (not first.popup.is_empty() or not second.popup.is_empty())
			var category: String = "popup_overlaps_info" if cross_popup else "interactive_overlaps"
			var pair: Dictionary = {"first": _summary(first), "second": _summary(second)}
			if cross_popup: pair["severity"] = "INFO"
			report[category].append(pair)
	return report

func _scan(node: Node, stage: Viewport, canvas: Transform2D, input_clip: Rect2, text_clip: Rect2, popup: String, report: Dictionary, targets: Array[Dictionary]) -> void:
	if node is Viewport and node != stage:
		# Other SubViewports are world/FX textures. Only embedded Windows
		# contribute directly inspectable controls to the tour canvas.
		var window := node as Window
		if window == null or not window.visible: return
		canvas = canvas.translated(Vector2(window.position))
		var bounds := canvas * Rect2(Vector2.ZERO, Vector2(window.size))
		input_clip = input_clip.intersection(bounds)
		text_clip = text_clip.intersection(bounds)
		popup = str(stage.get_path_to(window))
	if node is CanvasItem and not node.is_visible_in_tree(): return
	if node is Control:
		var control := node as Control
		if control.modulate.a <= 0.001: return
		var name_path: String = str(stage.get_path_to(control))
		if str(control.name) in POPUP_SURFACES: popup = name_path
		var transform: Transform2D = canvas * control.get_global_transform_with_canvas()
		var rect: Rect2 = transform * Rect2(Vector2.ZERO, control.size)
		var hit: Rect2 = _hit_rect(control, transform).intersection(input_clip)
		if hit.has_area() and _interactive(control):
			targets.append({"node": control, "name": name_path, "rect": hit, "popup": popup})
		var visible_text_clip: Rect2 = text_clip.intersection(Rect2(Vector2.ZERO, stage.get_visible_rect().size))
		if control.self_modulate.a > 0.001 and visible_text_clip.intersects(rect):
			_text.inspect(control, name_path, transform, visible_text_clip, report)
		if control.clip_contents:
			input_clip = input_clip.intersection(rect)
			text_clip = text_clip.intersection(rect)
	for child: Node in node.get_children(true):
		_scan(child, stage, canvas, input_clip, text_clip, popup, report, targets)

func _interactive(control: Control) -> bool:
	if control is BaseButton:
		return not control.disabled and (control.get_mouse_filter_with_override() != Control.MOUSE_FILTER_IGNORE or control.focus_mode != Control.FOCUS_NONE)
	if control.get_mouse_filter_with_override() == Control.MOUSE_FILTER_IGNORE: return false
	if control is ScrollBar or control is Slider or control is LineEdit or control is TextEdit: return true
	if not control.gui_input.get_connections().is_empty(): return true
	var script := control.get_script() as Script
	if script == null or control.focus_mode == Control.FOCUS_NONE: return false
	for method: Dictionary in script.get_script_method_list():
		if method["name"] == "_gui_input": return true
	return false

func _hit_rect(control: Control, transform: Transform2D) -> Rect2:
	if control.has_method("hit_rect"):
		var shape: Variant = control.call("hit_rect")
		if shape is Rect2: return transform * shape
	return transform * Rect2(Vector2.ZERO, control.size)

func _summary(target: Dictionary) -> Dictionary:
	var rect: Rect2 = target["rect"]
	return {"name": target["name"], "rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y], "popup": target["popup"]}
