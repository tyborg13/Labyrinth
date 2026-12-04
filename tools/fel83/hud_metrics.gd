extends RefCounted

const IntentBadges = preload("res://scripts/intent_badges.gd")
const HUD_GROUPS := {
	"top_bar": ["title_box", "stats_label", "loadout_button", "grimoire_button", "_section_map_hud_button", "menu_button"],
	"turn_order_rail": ["_turn_order_bar", "_turn_order_landing_strip"],
	"intent_toggle": ["_enemy_intent_toggle_button"],
	"objective": ["_combat_objective_hud"],
	"card_plays": ["_play_meter"],
	"movement": ["_movement_meter"],
	"undo_movement": ["_movement_undo_button"],
	"hand": [],
	"pass": ["_pass_preview_overlay"],
	"deck": ["draw_pile"],
	"discard": ["discard_pile"],
	"exhaust": ["burn_pile"],
	"relics": ["relic_bar"],
	"minimap": ["mini_map_overlay"],
	"log": ["log_overlay"],
	"boss": ["_boss_health_frame", "_boss_health_name", "_boss_health_host"],
	"battlefield_rule": ["_battlefield_rule_hud"],
	"action_tracker": ["_action_step_tracker", "_action_context_connector"],
	"action_choices": ["_choice_button_overlay", "_context_choice_overlay"],
	"tutorial_prompt": ["_contextual_combat_prompt"],
	"card_tooltip": ["_card_focus_tooltip_stack"],
	"action_banner": ["action_banner"],
}

static func groups(scene: Control, screen: Rect2) -> Dictionary:
	var result: Dictionary = {}
	for group: String in HUD_GROUPS:
		var parts: Dictionary = {}
		var controls: Array[Control]
		for property: String in HUD_GROUPS[group]:
			var candidate: Variant = scene.get(property)
			if candidate is Control:
				controls.append(candidate)
		if group == "hand":
			var box: Control = scene.get("hand_box")
			for index: int in range(box.get_child_count()):
				var card: Control = scene.call("_hand_card_control", index)
				if card != null: controls.append(card)
		var bounds := Rect2()
		for control: Control in controls:
			if not paints(control): continue
			var rect := screen_rect(control)
			if not rect.intersects(screen): continue
			var name := str(scene.get_path_to(control))
			parts[name] = rect
			bounds = rect if not bounds.has_area() else bounds.merge(rect)
		if bounds.has_area():
			result[group] = {"rect": bounds, "parts": parts}
	return result

static func screen_rect(control: Control) -> Rect2:
	var rect := control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
	var parent := control.get_parent()
	while parent is CanvasItem:
		if parent is Control and parent.clip_contents:
			rect = rect.intersection(parent.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, parent.size))
		parent = parent.get_parent()
	return rect

static func paints(item: CanvasItem) -> bool:
	if not item.is_visible_in_tree() or item.self_modulate.a <= 0.0:
		return false
	if item is Label and (item.text.strip_edges().is_empty() or item.get_theme_color("font_color").a <= 0.0):
		return false
	var layer_mask := item.get_viewport().canvas_cull_mask
	var cursor: Node = item
	while cursor is CanvasItem:
		if cursor.modulate.a <= 0.0 or cursor.visibility_layer & layer_mask == 0:
			return false
		cursor = cursor.get_parent()
	return not cursor is CanvasLayer or cursor.visible

static func smallest_text(scene: Control, screen: Rect2, board: Control, badges: Array) -> Dictionary:
	var candidates: Array[Dictionary]
	for node: Node in scene.find_children("*", "Control", true, false):
		var control := node as Control
		if not (control is Label or control is RichTextLabel or control is Button):
			continue
		if not paints(control) or not screen_rect(control).intersects(screen):
			continue
		var content: String = control.get_parsed_text() if control is RichTextLabel else control.text
		if content.strip_edges().is_empty() or not _text_paints(control): continue
		var scale_y: float = control.get_global_transform_with_canvas().y.length()
		var font_size: int = control.get_theme_font_size("normal_font_size" if control is RichTextLabel else "font_size")
		if control is RichTextLabel and control.bbcode_enabled:
			# Text runs can override the theme. Keep the same font-size unit as
			# Label here, then project through the actual canvas transform.
			var tags := RegEx.create_from_string("\\[font_size=(\\d+)\\]([^\\[]+)")
			for hit: RegExMatch in tags.search_all(control.text):
				_add_text(candidates, str(scene.get_path_to(control)), hit.get_string(2), int(hit.get_string(1)) * scale_y)
		_add_text(candidates, str(scene.get_path_to(control)), content, font_size * scale_y)
	_add_board_text(candidates, board, screen, badges)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not is_equal_approx(a["px"], b["px"]): return a["px"] < b["px"]
		return a["element"] < b["element"])
	return candidates.front() if not candidates.is_empty() else {}

static func _text_paints(control: Control) -> bool:
	if control is RichTextLabel: return control.get_theme_color("default_color").a > 0.0
	if control is Button:
		var color_key := "font_color"
		match control.get_draw_mode():
			BaseButton.DRAW_PRESSED: color_key = "font_pressed_color"
			BaseButton.DRAW_HOVER: color_key = "font_hover_color"
			BaseButton.DRAW_DISABLED: color_key = "font_disabled_color"
			BaseButton.DRAW_HOVER_PRESSED: color_key = "font_hover_pressed_color"
		return control.get_theme_color(color_key).a > 0.0
	return true

static func _add_board_text(candidates: Array[Dictionary], board: Control, screen: Rect2, badges: Array) -> void:
	var transform := board.get_global_transform_with_canvas()
	var scale_y := transform.y.length()
	var presentation: Dictionary = board.get("presentation")
	for badge: Dictionary in badges:
		if not screen.intersects(transform * (badge["rect"] as Rect2)): continue
		if (not badge.get("contextual", false) or badge.get("unfurled", false)):
			_add_text(candidates, "Intent %s primary" % badge["key"], str(badge.get("number", "")), IntentBadges.PRIMARY_FONT_SIZE * scale_y)
			_add_text(candidates, "Intent %s secondary" % badge["key"], str(badge.get("secondary_number", "")), IntentBadges.SECONDARY_FONT_SIZE * scale_y)
	for entry: Dictionary in board.get("_hud_layout_entries_cache"):
		var layout: Dictionary = entry.get("layout", {})
		if layout.is_empty(): continue
		for row: Array in layout.get("rows", []):
			var row_text := ""
			for token: Dictionary in row:
				row_text += str(token.get("text", token.get("value", "")))
			var rect: Rect2 = layout.get("intent_rect", Rect2())
			if screen.intersects(transform * rect):
				var pixels: float = board.get("INTENT_POPUP_ROW_FONT_SIZE")
				if pixels > 0.0: _add_text(candidates, "Expanded intent %s" % entry["actor_key"], row_text, pixels * scale_y)
	for key: String in presentation.get("damage_preview", {}):
		var preview: Dictionary = presentation["damage_preview"][key]
		var rect: Rect2 = board.get("_hud_health_rects_cache").get(key, Rect2())
		if board.call("_damage_preview_shows_lost_hp", preview) and screen.intersects(transform * rect):
			# _draw_health_bar_text submits at 13 px.
			_add_text(candidates, "Board Health preview " + key, "Health numeral", 13.0 * scale_y)
	for chip: Dictionary in presentation.get("movement_risk_chips", []):
		var center: Vector2 = board.call("_tile_center", chip.get("tile", Vector2i.ZERO))
		if screen.has_point(transform * center):
			var pixels: float = board.get("MOVE_RISK_CHIP_FONT_SIZE")
			_add_text(candidates, "Movement risk chip", str(chip.get("label", "")), pixels * scale_y)
	var ink: Object = board.get("_label_ink")
	if ink != null:
		for number: Array in ink.get("_numbers"):
			if screen.has_point(transform * (number[1] as Vector2)):
				_add_text(candidates, "Board damage forecast", number[2], float(number[4]) * scale_y)

static func _add_text(candidates: Array[Dictionary], element: String, content: String, pixels: float) -> void:
	if not content.strip_edges().is_empty() and pixels > 0.0:
		candidates.append({"element": element, "text": content, "px": pixels})
