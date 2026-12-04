extends RefCounted
## The combat HUD's compact right column and bottom Pass/pile dock.
const Layout = preload("res://scripts/turn_order_layout.gd")
const Slots = preload("res://scripts/turn_order_slots.gd")
var plan: Dictionary = {}
var _entries: Array[Dictionary]
var _entries_signature: String = ""
# A live rail can alternate between a projected and committed slot count on
# every hand press. The fit solver's only varying inputs are count and height.
var _fit_height: float = -1.0
var _fit_plans: Dictionary = {}
var _placing: bool = false
var _signature: String = ""
const BOTTOM_DOCK_GAP: float = 10.0
const TOP_BAR_GAP: float = 12.0

func clear() -> void:
	_entries.clear()
	_entries_signature = ""
	_signature = ""
	plan = {}
	_fit_plans.clear()

# The next present() reconciles every slot back to its motion baseline, even
# when the order itself is unchanged (a rail motion cut short, atk-10).
func invalidate() -> void:
	_signature = ""

func present(scene: Control, entries: Array[Dictionary]) -> void:
	_entries = scene._turn_order_array(entries)
	_entries_signature = ""
	if entries.is_empty():
		var hover_changed: bool = Slots.reconcile(scene, entries)
		scene._set_turn_order_visible(false)
		_signature = ""
		if hover_changed: scene._refresh_rail_hover_target()
	else:
		scene._layout_turn_order_anchor()

func layout(scene: Control) -> void:
	if _placing or _entries.is_empty() or scene._turn_order_panel == null or str(scene._run_state.get("mode", "")) != "combat":
		return
	var pass_overlay: Control = scene._pass_preview_overlay
	_placing = true
	# The pile row's dock is known before its children receive their first sort.
	# Reading the child rects here can put Pass over the draw pile for a frame.
	var piles: Rect2 = scene._combat_pile_dock_rect()
	# Pass may still be hidden while the opening hand is being fitted. Its
	# visibility is not a prerequisite for the initiative rail. Measure the same
	# Layout C dock from the piles and Pass's available geometry instead.
	var pass_size: Vector2 = pass_overlay.size.max(pass_overlay.get_combined_minimum_size()) if pass_overlay != null else Vector2.ZERO
	var pass_top: float = piles.position.y - pass_size.y - BOTTOM_DOCK_GAP
	if pass_overlay != null:
		pass_overlay.global_position = Vector2(piles.end.x - pass_size.x, pass_top)
	# Pass art starts at the top of its authored chip. Reserve its dock even
	# while the forecast container is hidden or waiting for a sort.
	var pass_dock_top: float = piles.position.y - scene.PASS_PREVIEW_CHIP_SIZE.y - BOTTOM_DOCK_GAP
	var root_origin: Vector2 = scene.ui_root.global_position
	# Always measure the live header; never feed the anchor's old position
	# back into layout after a container sort or a held-hand layout callback.
	var header_bottom: float = top(scene)
	var bottom: float = pass_dock_top - root_origin.y - Layout.DETAILS_PASS_GAP
	var total_height: float = maxf(0.0, bottom - header_bottom)
	var available_height: float = maxf(0.0, total_height - scene.ENEMY_INTENT_TOGGLE_HEIGHT - scene.ENEMY_INTENT_TOGGLE_TOP_GAP)
	plan = _fit_plan(scene, _entries.size(), available_height)
	var rail_height: float = float(plan.height)
	total_height = rail_height + scene.ENEMY_INTENT_TOGGLE_TOP_GAP + scene.ENEMY_INTENT_TOGGLE_HEIGHT
	bottom = header_bottom + total_height
	var width: float = float(plan.width)
	var anchor: Control = scene._turn_order_anchor
	anchor.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	anchor.offset_left = -width - scene.TURN_ORDER_RAIL_EDGE_GAP
	anchor.offset_right = -scene.TURN_ORDER_RAIL_EDGE_GAP
	anchor.offset_top = header_bottom
	anchor.offset_bottom = bottom
	anchor.size = Vector2(width, total_height)
	anchor.visible = true
	var panel: Control = scene._turn_order_panel
	# The full-rect panel follows the anchor. The minimum also applies during container sort.
	panel.custom_minimum_size = Vector2(width, total_height)
	panel.visible = true
	scene._turn_order_header_host.custom_minimum_size = Vector2(width, 0.0)
	var bar: Control = scene._turn_order_bar
	bar.custom_minimum_size = Vector2(width, rail_height)
	bar.size = bar.custom_minimum_size
	# Includes transient insertion/reflow/defeat paint: the rail cannot draw
	# above the header or underneath Details/Pass during production tweens.
	bar.clip_contents = true
	var details: Button = scene._enemy_intent_toggle_button
	var margin: MarginContainer = details.get_parent() as MarginContainer
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.custom_minimum_size.x = width
	details.set_rail_docked(true)
	var visible: Array[Dictionary]
	for index: int in range(int(plan.visible)): visible.append(_entries[index])
	var overflow_entries: Array[Dictionary]
	for index: int in range(visible.size(), _entries.size()): overflow_entries.append(_entries[index])
	if scene._hand_cycle_baseline or _entries_signature.is_empty():
		_entries_signature = scene._turn_order_signature(_entries)
	var signature: String = _entries_signature + str(plan) + str(rail_height)
	var hover_changed: bool = false
	if signature != _signature:
		_signature = signature
		# Geometry participates in retention, so resize/scale refreshes redraw the
		# portrait mask, health bar and brush without changing the control's input.
		hover_changed = Slots.reconcile(scene, visible)
		if not overflow_entries.is_empty():
			var overflow: Control = Slots.overflow(scene, overflow_entries, visible.size())
			bar.add_child(overflow)
		for slot: Control in bar.get_children():
			var badge: Control = slot.find_child("ProjectionPreviewBadge", true, false) as Control
			if badge != null: badge.position.x = width - Layout.PROJECTION_WIDTH - slot.position.x
		scene._turn_order_rendered_entries = scene._turn_order_array(_entries)
		scene._turn_order_render_signature = "%s|overflow:%s" % [_entries_signature, scene._turn_order_signature(overflow_entries)]
	_placing = false
	if hover_changed: scene._refresh_rail_hover_target()

func _fit_plan(scene: Node, count: int, height: float) -> Dictionary:
	if scene._hand_cycle_baseline: return Layout.solve(scene, count, height)
	if height != _fit_height:
		_fit_height = height
		_fit_plans.clear()
	if not _fit_plans.has(count):
		_fit_plans[count] = Layout.solve(scene, count, height)
	return _fit_plans[count]

func slot_size(scene: Node, index: int) -> Vector2:
	var sizes: Array = plan.get("sizes", [])
	return sizes[index] if index < sizes.size() else Layout.baseline_size(scene, index)

func slot_position(index: int) -> Vector2:
	var positions: Array = plan.get("positions", [])
	return positions[index] if index < positions.size() else Vector2.ZERO

static func top(scene: Control) -> float:
	var header_bottom: float = scene.ui_root.global_position.y
	if scene.top_bar != null: header_bottom = maxf(header_bottom, scene.top_bar.get_global_rect().end.y)
	header_bottom = maxf(header_bottom, scene._utility_stack_visible_bottom())
	return header_bottom - scene.ui_root.global_position.y + TOP_BAR_GAP
