extends RefCounted
## Read renderer-facing Control geometry for the frame sample.

const Card = preload("res://scripts/card_widget.gd")
const LIFT_SCALE_TOLERANCE := 0.002
const HUD_FIELDS := [
	"top_bar", "mini_map_overlay", "log_overlay", "draw_pile", "discard_pile", "burn_pile",
	"_combat_objective_hud", "_battlefield_rule_hud", "_turn_order_panel", "_play_meter",
	"_movement_meter", "_movement_undo_button", "_choice_button_overlay", "_pass_preview_overlay",
]

static func frame(scene: Node, pointer: Vector2, include_hud: bool) -> Dictionary:
	var cards: Array[Dictionary]
	var hand: Control = scene.get("hand_box")
	var hovered: int = scene.get("_hovered_card_index")
	var hovered_id := ""
	for index: int in range(hand.get_child_count()):
		var card: Card = scene.call("_hand_card_control", index)
		if not shown(card): continue
		var slot: Control = hand.get_child(index) as Control
		var row: Dictionary = card_row(card, "hand", index, include_hud)
		var rest: Rect2 = hand.resting_slot_rect(slot)
		row["slot_z"] = slot.z_index
		row["fan_z"] = HandFanContainer.card_z_index_for_layout(index, hand.get_child_count())
		row["settled_scale"] = slot.scale.is_equal_approx(Vector2.ONE)
		row["lift"] = rest.position.y - (row["rect"][1] as float)
		# Compare scale to a resting slot of this size. A fan/body tilt alone
		# does not constitute hover lift.
		row["lifted"] = float(row["scale"][0]) > rest.size.x / card.size.x + LIFT_SCALE_TOLERANCE
		if OS.get_environment("QA146_IDENTITY") == "1":
			var seal: Control = card.get_node_or_null("EmpowerSeal")
			if shown(seal):
				row["seal_quad"] = quad(seal)
				row["seal_order"] = paint(seal)["order"]
			var watch: Control = card.get_node_or_null("TimeCostBadge")
			if shown(watch) and watch.has_method("contains_painted_point") and watch.contains_painted_point(
				watch.get_global_transform_with_canvas().affine_inverse() * pointer
			):
				row["watch_order"] = paint(watch)["order"]
			if (
				hand.has_method("surface_at_point") and hand.get("pointer_hover_card") == card
				and hand.emphasized_index() == index
			):
				var pose: Dictionary = hand.get("_laid_out").get(slot, {})
				if not pose.is_empty():
					var scaler: Control = card.get_parent()
					var local: Transform2D = (pose["title_transform"] as Transform2D) * scaler.get_transform()
					var rest_canvas: Transform2D = hand.get_global_transform_with_canvas() * local
					row["pointer_rest_quad"] = _quad_for_transform(rest_canvas, Rect2(Vector2.ZERO, card.size))
		if index == hovered: hovered_id = row["node"]
		cards.append(row)
	var fx: Control = scene.get("_card_fx_layer")
	if is_instance_valid(fx):
		for proxy: Node in fx.get_children():
			if proxy.has_meta("scaled_card_proxy"): _add_proxy(cards, proxy, "flight")
	_add_proxy(cards, scene.get("_drag_card_proxy"), "drag")
	var arrow: Node = scene.get("_drag_target_arrow")
	var aim: Array = []
	if is_instance_valid(arrow) and arrow.visible:
		aim = [xy(arrow.targeting_start()), xy(arrow.targeting_end())]
	var state: Dictionary = scene.get("_combat_state")
	var deck: Dictionary = state.get("deck", {})
	var hud: Array[Dictionary]
	if include_hud:
		for field: String in HUD_FIELDS:
			var panel: Control = scene.get(field)
			if shown(panel) and float(paint(panel)["alpha"]) > 0.0:
				hud.append({"id": field, "quad": quad(panel), "order": paint(panel)["order"]})
	return {"cards": cards, "hover": hovered_id, "hover_index": hovered, "focus": scene.get("_controller_hand_index"),
		"pointer_hover_allowed": scene._hand_pointer_hover_allowed(), "emphasis_index": hand.emphasized_index(),
		"aim": aim, "pointer": xy(pointer), "hud": hud, "locked": scene.get("_animation_lock"),
		"drag_cancel": scene.get("_drag_cancel_in_progress"),
		"lock_cache": scene.get("_locked_hand_render_cache").active,
		"enemy_phase": scene.get("_combat_pacing").enemies_active,
		"sliding": hand.is_sliding(),
		"turn": state.get("turn", -1), "actor": state.get("current_actor", {}).get("kind", ""),
		"hand_size": deck.get("hand", []).size(), "draw_revision": deck.get("draw_revision", 0),
		"discard_size": deck.get("discard", []).size(), "board_hover": xy(scene.get("_hovered_board_tile"))}


static func _add_proxy(cards: Array[Dictionary], proxy: Node, kind: String) -> void:
	if not is_instance_valid(proxy) or proxy.get_child_count() == 0: return
	var card: Card = proxy.get_child(0) as Card
	if shown(card): cards.append(card_row(card, kind, -1, false))


static func card_row(card: Card, kind: String, slot: int, include_title: bool) -> Dictionary:
	var transform: Transform2D = card.get_global_transform_with_canvas()
	var pose: Dictionary = paint(card)
	var rectangle: Rect2 = transform * Rect2(Vector2.ZERO, card.size)
	return {"node": str(card.get_instance_id()), "id": card.card_id, "kind": kind, "slot": slot,
		"rect": [rectangle.position.x, rectangle.position.y, rectangle.size.x, rectangle.size.y],
		"quad": quad(card), "center": xy(transform * (card.size * 0.5)),
		"rotation": rad_to_deg(transform.get_rotation()), "scale": xy(transform.get_scale()),
		"modulate": card.modulate.a, "alpha": pose["alpha"], "order": pose["order"],
		"usable": card.get("_usable"), "title": title_quad(card.title_label) if include_title else []}


static func shown(control: Control) -> bool:
	return is_instance_valid(control) and control.is_visible_in_tree() and control.size.x > 0 and control.size.y > 0


static func paint(item: CanvasItem) -> Dictionary:
	var alpha: float = item.self_modulate.a
	var z := 0
	var relative := true
	var path: Array[int]
	var layer := 0
	var node: Node = item
	while node != null and not node is Viewport:
		if node is CanvasLayer: layer = node.layer
		else:
			path.push_front(node.get_index())
			if node is CanvasItem:
				alpha *= node.modulate.a
				if relative:
					z += node.z_index
					relative = node.z_as_relative and not node.is_set_as_top_level()
		node = node.get_parent()
	return {"order": [layer, z, path], "alpha": alpha}


static func quad(control: Control, box: Rect2 = Rect2()) -> Array:
	if not box.has_area(): box = Rect2(Vector2.ZERO, control.size)
	return _quad_for_transform(control.get_global_transform_with_canvas(), box)


static func _quad_for_transform(t: Transform2D, box: Rect2) -> Array:
	return [xy(t * box.position), xy(t * Vector2(box.end.x, box.position.y)),
		xy(t * box.end), xy(t * Vector2(box.position.x, box.end.y))]


static func title_quad(label: Label) -> Array:
	if not shown(label): return []
	var style: StyleBox = label.get_theme_stylebox("normal")
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var left: float = style.get_content_margin(SIDE_LEFT)
	var width: float = maxf(0.0, label.size.x - left - style.get_content_margin(SIDE_RIGHT))
	var text_width := minf(width, font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var height: float = minf(label.size.y, font.get_height(font_size))
	if text_width <= 0.0 or height <= 0.0: return []
	if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER: left += (width - text_width) * 0.5
	elif label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT: left += width - text_width
	var top: float = style.get_content_margin(SIDE_TOP)
	if label.vertical_alignment == VERTICAL_ALIGNMENT_CENTER: top = (label.size.y - height) * 0.5
	elif label.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM: top = label.size.y - height - style.get_content_margin(SIDE_BOTTOM)
	return quad(label, Rect2(left, top, text_width, height))


static func xy(point: Vector2) -> Array:
	return [point.x, point.y]
