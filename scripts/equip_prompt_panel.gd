extends ColorRect

signal chosen(choice: String)
signal closed

const Menu = preload("res://scripts/character_menu_view.gd")
const ShopAction = preload("res://scripts/scavenger_action.gd")
const CardScene = preload("res://scenes/card_widget.tscn")
const KeywordHover = preload("res://scripts/card_keyword_hover.gd")
const DisplayOverrides = preload("res://scripts/card_display_overrides.gd")
const Data = preload("res://scripts/game_data.gd")
const Router = preload("res://scripts/input_router.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Type = preload("res://scripts/ui_typography.gd")
const Assets = preload("res://scripts/asset_loader.gd")
const Clock = preload("res://scripts/presentation_clock.gd")

const FULL_CARD := Vector2(250, 352)
const WEAPON_SCALE: float = 0.8
const INSET: float = 32.0
const COLUMN_GAP: float = 64.0
const SECTION_Y: float = 128.0
const TILE_Y: float = 154.0
const TILE_HEIGHT: float = 72.0
const CARD_Y: float = TILE_Y + TILE_HEIGHT + 18.0
const BUTTON_SIZE := Vector2(230, 50)
# One slow frame may advance the open/close motion by at most this much, so a hitch right after the dim hand-over
# never jumps the HUD band (or the panel) to its end state in a single frame.
const MAX_MOTION_STEP: float = 1.0 / 30.0
const BUTTON_GAP: float = 20.0
const CENTER_OFFSET: float = 4.0

const OPEN_BACKDROP_SECONDS: float = 0.25
const OPEN_PANEL_DELAY: float = 0.08
const OPEN_NEW_DELAY: float = 0.16
const OPEN_PANEL_SECONDS: float = 0.30
const OPEN_SCALE: float = 0.96
const OPEN_NEW_Y: float = 14.0
const CLOSE_PANEL_SECONDS: float = 0.18
const CLOSE_BACKDROP_SECONDS: float = 0.20
const CLOSE_SCALE: float = 0.98
const REDUCED_OPEN_SECONDS: float = 0.15
const REDUCED_CLOSE_SECONDS: float = 0.12

enum Phase { OPENING, LIVE, CLOSING }

class PromptAction extends ShopAction:
	func _active() -> bool:
		return has_focus() or super._active()

	func _draw() -> void:
		super._draw()
		if has_focus():
			draw_line(Vector2(size.x * 0.12, size.y - 5), Vector2(size.x * 0.88, size.y - 5), Palette.EMBER, 2.0, true)

var frame: PanelContainer
var equip_button: Button
var keep_button: Button
var phase: Phase = Phase.OPENING
var motion_elapsed: float = 0.0
var held_inputs: Dictionary
var _new_column: Control
var _panel_size: Vector2
var _rest_scale: float = 1.0
var _reduced_motion: bool
var _steady_backdrop: bool
var _backdrop_color: Color
var _opening_backdrop: Color
var _source_backdrop: ColorRect
var _outside_backdrop_color: Color
var _started_usec: int = -1
var _handoff_frame: int = -1
var _mouse_press_live: bool
var _mouse_choice_allowed: bool

func build(state: Dictionary, comparison: Dictionary, slot_label: String, rarity_label: Callable,
		badge: Control, card_definition: Callable, scaled_slot: Callable, tooltip_stack: Control, reduced_motion: bool) -> void:
	_reduced_motion = reduced_motion
	var incoming: String = comparison["equipment_id"]
	var equipped: String = comparison["replaced_equipment_id"]
	var equipped_cards: Array = Data.equipment_cards(equipped, state)
	var incoming_cards: Array = Data.equipment_cards(incoming, state)
	var weapon: bool = maxi(equipped_cards.size(), incoming_cards.size()) > 2
	var card_scale: float = WEAPON_SCALE if weapon else 1.0
	var card_size: Vector2 = (FULL_CARD * card_scale).round()
	var card_gap: float = roundf(16.0 * card_scale)
	var column_width: float = (3.0 if weapon else 2.0) * card_size.x + (2.0 if weapon else 1.0) * card_gap
	_panel_size = Vector2(INSET * 2 + column_width * 2 + COLUMN_GAP, 716.0 - FULL_CARD.y + card_size.y)

	frame = PanelContainer.new()
	frame.name = "EquipPromptFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	add_child(frame)
	Menu.finish_dialog(frame)
	var content := Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(content)

	_eyebrow(content, "NEW GEAR · " + slot_label, Vector2(INSET, 30), Type.SIZE_SMALL, Palette.TEXT_2)
	var title: Label = Menu.label("Equip %s?" % Data.equipment_def(incoming).get("name", incoming), 44, Palette.GOLD_BRIGHT)
	title.add_theme_font_override("font", Type.display_font())
	title.position = Vector2(INSET, 46)
	content.add_child(title)
	var column_y_end: float = 600.0 - FULL_CARD.y + card_size.y
	_rule(content, Rect2(INSET + column_width + COLUMN_GAP * 0.5, SECTION_Y + 4.0, 1, column_y_end - SECTION_Y - 4.0))
	_add_column(content, "EQUIPPED", equipped, equipped_cards, INSET, column_width, slot_label,
		rarity_label, null, card_size, card_gap, state, card_definition, scaled_slot, tooltip_stack)
	_new_column = Control.new()
	_new_column.name = "EquipPromptNewColumn"
	_new_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_new_column)
	_add_column(_new_column, "NEW", incoming, incoming_cards, INSET + column_width + COLUMN_GAP, column_width,
		slot_label, rarity_label, badge, card_size, card_gap, state, card_definition, scaled_slot, tooltip_stack)

	var button_x: float = (_panel_size.x - BUTTON_SIZE.x * 2 - BUTTON_GAP) * 0.5
	var button_y: float = CARD_Y + card_size.y + 30.0
	equip_button = _button(content, "Equip", "equip", Vector2(button_x, button_y), "action", reduced_motion)
	keep_button = _button(content, "Keep in Pack", "keep", Vector2(button_x + BUTTON_SIZE.x + BUTTON_GAP, button_y), "quiet", reduced_motion)
	resized.connect(_fit)
	_fit()
	set_process(false)

func _fit() -> void:
	var fit: float = minf(size.x / _panel_size.x, size.y / (_panel_size.y + CENTER_OFFSET * 2))
	_rest_scale = minf(fit, Type.ui_scale(self))
	frame.size = _panel_size
	frame.pivot_offset = frame.size * 0.5
	frame.position = ((size - _panel_size * _rest_scale) * 0.5 + Vector2(0, CENTER_OFFSET * _rest_scale)).round()
	if _started_usec >= 0:
		_apply_motion(motion_elapsed)
		if _source_backdrop != null:
			queue_redraw()

func _add_column(host: Control, heading: String, id: String, cards: Array, x: float, width: float,
		slot_label: String, rarity_label: Callable, badge: Control, card_size: Vector2, gap: float,
		state: Dictionary, card_definition: Callable, scaled_slot: Callable, tooltip_stack: Control) -> void:
	var section: Label = _eyebrow(host, heading, Vector2(x, SECTION_Y), Type.SIZE_SMALL, Palette.GOLD)
	var rule_x: float = section.position.x + section.get_minimum_size().x + 10.0
	_rule(host, Rect2(rule_x, SECTION_Y + 9.0, x + width - rule_x, 1))
	var tile := Panel.new()
	tile.name = "NewGearTile" if badge != null else "EquippedGearTile"
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.position = Vector2(x, TILE_Y)
	tile.size = Vector2(width, TILE_HEIGHT)
	var style: StyleBoxFlat = Menu.row_style()
	style.bg_color = Palette.EQUIP_PROMPT_TILE
	style.border_color = Palette.EQUIP_PROMPT_TILE_EDGE
	style.set_corner_radius_all(0)
	tile.add_theme_stylebox_override("panel", style)
	host.add_child(tile)
	var gear: Dictionary = Data.equipment_def(id)
	var socket: Button = Menu.socket(Assets.load_texture(str(gear.get("icon_path", ""))), 49)
	socket.position = Vector2(12, 12)
	socket.size = Vector2(49, 49)
	tile.add_child(socket)
	_eyebrow(tile, "%s · %s" % [slot_label, rarity_label.call(Data.equipment_rarity(id))],
		Vector2(76, 14), Type.SIZE_CAPTION, Palette.TEXT_3)
	var title: Label = Menu.label(str(gear.get("name", id)), 22, Palette.TEXT)
	title.position = Vector2(76, 32)
	tile.add_child(title)
	if badge != null:
		tile.add_child(badge)
		badge.position = Vector2(width - 14.0 - badge.get_combined_minimum_size().x, 14)
	for index: int in cards.size():
		var card_id: String = str(cards[index])
		var card: Control = CardScene.instantiate()
		card.configure(card_id, false, false, true, false, true, true, card_definition.call(card_id))
		DisplayOverrides.bind(card, state)
		KeywordHover.bind(card, tooltip_stack)
		var slot: Control = scaled_slot.call(card, card_size, true)
		slot.name = "EquipPromptCard"
		slot.position = Vector2(x + index * (card_size.x + gap), CARD_Y)
		host.add_child(slot)
		card.focus_mode = Control.FOCUS_NONE

func _eyebrow(host: Control, copy: String, origin: Vector2, font_size: int, ink: Color) -> Label:
	var caption: Label = Menu.label(copy, font_size, ink)
	Type.apply_spaced_eyebrow(caption, font_size, 3, ink)
	caption.position = origin
	host.add_child(caption)
	return caption

func _rule(host: Control, rect: Rect2) -> void:
	var line := ColorRect.new()
	line.position = rect.position
	line.size = rect.size
	line.color = Palette.EQUIP_PROMPT_RULE
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(line)

func _button(host: Control, title: String, choice: String, origin: Vector2, surface: String, reduced_motion: bool) -> Button:
	var button := PromptAction.new()
	button.name = "EquipPromptEquip" if choice == "equip" else "EquipPromptKeep"
	button.text = title
	button.surface = surface
	button.reduced_motion = reduced_motion
	button.position = origin
	button.size = BUTTON_SIZE
	Type.set_button_size(button, 23)
	host.add_child(button)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_choose_from_pointer.bind(choice))
	return button

func begin_open(steady_backdrop: bool, source_backdrop: ColorRect = null) -> void:
	_backdrop_color = color
	_source_backdrop = source_backdrop
	_opening_backdrop = source_backdrop.color if source_backdrop != null else Color(color, 0.0)
	if source_backdrop != null:
		source_backdrop.item_rect_changed.connect(queue_redraw)
		color = Color.TRANSPARENT
		_handoff_frame = Engine.get_process_frames()
	_start_motion(Phase.OPENING, steady_backdrop)

func take_backdrop() -> ColorRect:
	var backdrop: ColorRect = _source_backdrop
	_source_backdrop = null
	if is_instance_valid(backdrop):
		backdrop.item_rect_changed.disconnect(queue_redraw)
	return backdrop

static func release_backdrop(backdrop: ColorRect) -> void:
	if is_instance_valid(backdrop):
		backdrop.hide()
		backdrop.queue_free()

func begin_close(steady_backdrop: bool) -> void:
	frame.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_start_motion(Phase.CLOSING, steady_backdrop)

func _start_motion(next_phase: Phase, steady_backdrop: bool) -> void:
	phase = next_phase
	_steady_backdrop = steady_backdrop
	_started_usec = Clock.ticks_usec(false)
	motion_elapsed = 0.0
	_apply_motion(0.0)
	set_process(true)

func _process(_delta: float) -> void:
	if phase == Phase.OPENING and Engine.get_process_frames() == _handoff_frame:
		return
	_advance_motion(minf(seconds_since_motion_start(), motion_elapsed + MAX_MOTION_STEP))

func _advance_motion(seconds: float) -> void:
	motion_elapsed = seconds
	_apply_motion(seconds)
	if phase == Phase.OPENING and seconds >= _open_seconds():
		phase = Phase.LIVE
		frame.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		equip_button.focus_mode = Control.FOCUS_ALL
		keep_button.focus_mode = Control.FOCUS_ALL
		equip_button.grab_focus()
		set_process(false)
	elif phase == Phase.CLOSING and seconds >= _close_seconds():
		set_process(false)
		closed.emit()

func seconds_since_motion_start() -> float:
	return float(Clock.ticks_usec(false) - _started_usec) / 1000000.0

func input_live() -> bool:
	return phase == Phase.LIVE

func _open_seconds() -> float:
	return REDUCED_OPEN_SECONDS if _reduced_motion else OPEN_NEW_DELAY + OPEN_PANEL_SECONDS

func _close_seconds() -> float:
	if _reduced_motion:
		return REDUCED_CLOSE_SECONDS
	return CLOSE_PANEL_SECONDS if _steady_backdrop else CLOSE_BACKDROP_SECONDS

func _apply_motion(seconds: float) -> void:
	if phase == Phase.LIVE:
		frame.scale = Vector2.ONE * _rest_scale
		return
	var panel_alpha: float
	var frame_scale: float = 1.0
	var backdrop_fraction: float
	var rise: float = 0.0
	if _reduced_motion:
		var duration: float = REDUCED_OPEN_SECONDS if phase == Phase.OPENING else REDUCED_CLOSE_SECONDS
		var fraction: float = clampf(seconds / duration, 0.0, 1.0)
		panel_alpha = fraction if phase == Phase.OPENING else 1.0 - fraction
		backdrop_fraction = panel_alpha
	elif phase == Phase.OPENING:
		panel_alpha = _curve(seconds - OPEN_PANEL_DELAY, OPEN_PANEL_SECONDS, Tween.TRANS_CUBIC, Tween.EASE_OUT)
		frame_scale = lerpf(OPEN_SCALE, 1.0, panel_alpha)
		backdrop_fraction = _curve(seconds, OPEN_BACKDROP_SECONDS, Tween.TRANS_SINE, Tween.EASE_OUT)
		rise = OPEN_NEW_Y * (1.0 - _curve(seconds - OPEN_NEW_DELAY, OPEN_PANEL_SECONDS, Tween.TRANS_CUBIC, Tween.EASE_OUT))
	else:
		var hidden: float = _curve(seconds, CLOSE_PANEL_SECONDS, Tween.TRANS_CUBIC, Tween.EASE_IN)
		panel_alpha = 1.0 - hidden
		frame_scale = lerpf(1.0, CLOSE_SCALE, hidden)
		backdrop_fraction = 1.0 - _curve(seconds, CLOSE_BACKDROP_SECONDS, Tween.TRANS_SINE, Tween.EASE_IN)
	_apply_backdrop(backdrop_fraction)
	frame.modulate.a = panel_alpha
	frame.scale = Vector2.ONE * (_rest_scale * frame_scale)
	_new_column.position.y = rise

func _apply_backdrop(fraction: float) -> void:
	var outside := Color(_backdrop_color, _backdrop_color.a * (1.0 if _steady_backdrop else fraction))
	var covered: Color = _opening_backdrop.lerp(_backdrop_color, fraction) \
		if phase == Phase.OPENING and not _steady_backdrop else outside
	if _source_backdrop == null:
		color = covered
	else:
		_source_backdrop.color = covered
		_outside_backdrop_color = outside
		queue_redraw()

func covered_backdrop_rect() -> Rect2:
	var local: Transform2D = get_global_transform_with_canvas().affine_inverse() \
		* _source_backdrop.get_global_transform_with_canvas()
	return (local * Rect2(Vector2.ZERO, _source_backdrop.size)).intersection(Rect2(Vector2.ZERO, size))

func _draw() -> void:
	if _source_backdrop == null or _outside_backdrop_color.a <= 0.0:
		return
	# The source still draws in its old layer. Cover only the space around it
	# here, with no gaps or double dimming where the rectangles meet.
	var covered: Rect2 = covered_backdrop_rect()
	if not covered.has_area():
		draw_rect(Rect2(Vector2.ZERO, size), _outside_backdrop_color)
		return
	_draw_backdrop_region(Rect2(0.0, 0.0, size.x, covered.position.y))
	_draw_backdrop_region(Rect2(0.0, covered.end.y, size.x, size.y - covered.end.y))
	_draw_backdrop_region(Rect2(0.0, covered.position.y, covered.position.x, covered.size.y))
	_draw_backdrop_region(Rect2(covered.end.x, covered.position.y, size.x - covered.end.x, covered.size.y))

func _draw_backdrop_region(region: Rect2) -> void:
	if region.has_area():
		draw_rect(region, _outside_backdrop_color)

static func _curve(seconds: float, duration: float, transition: Tween.TransitionType, easing: Tween.EaseType) -> float:
	return float(Tween.interpolate_value(0.0, 1.0, clampf(seconds, 0.0, duration), duration, transition, easing))

func select(choice: String) -> void:
	if not input_live():
		return
	# A choice commits synchronously. Lock before emitting it into the host.
	phase = Phase.CLOSING
	chosen.emit(choice)

func handle_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_pointer_button(event)
		return
	if event is InputEventMouse or event is InputEventScreenTouch:
		if not input_live(): get_viewport().set_input_as_handled()
		return # The scrim absorbs events outside the native GUI controls.
	get_viewport().set_input_as_handled()
	if not _fresh_press(event) or not input_live():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed(Router.ACTION_CANCEL):
		select("keep")
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev"):
		(keep_button if equip_button.has_focus() else equip_button).grab_focus()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed(Router.ACTION_ACCEPT):
		select("keep" if keep_button.has_focus() else "equip")

func _handle_pointer_button(event: InputEventMouseButton) -> void:
	_mouse_choice_allowed = false
	if event.pressed:
		_mouse_press_live = input_live() and not event.double_click
		if not _mouse_press_live:
			get_viewport().set_input_as_handled()
		return
	var release_live: bool = _mouse_press_live and input_live()
	_mouse_press_live = false
	if release_live:
		# Let the native button clear its pressed state even on a flagged release.
		_mouse_choice_allowed = not event.double_click
	else:
		get_viewport().set_input_as_handled()

func _choose_from_pointer(choice: String) -> void:
	if _mouse_choice_allowed:
		_mouse_choice_allowed = false
		select(choice)

func _fresh_press(event: InputEvent) -> bool:
	var identifier: Variant
	if event is InputEventKey:
		identifier = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	elif event is InputEventJoypadButton:
		identifier = event.button_index
	elif event is InputEventAction:
		identifier = event.action
	else:
		return not event.is_echo()
	var input: Array = [event.get_class(), event.device, identifier]
	if not event.is_pressed():
		held_inputs.erase(input)
		return false
	var fresh: bool = not held_inputs.has(input) and not event.is_echo()
	held_inputs[input] = true
	return fresh
