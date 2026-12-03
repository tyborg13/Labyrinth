extends Control

signal back_requested
signal descend_requested(id: String)

const Decks = preload("res://scripts/starter_deck_rules.gd")
const DeckPlate = preload("res://scripts/starter_deck_plate.gd")
const Dialogue = preload("res://scripts/dialogue_box_view.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const DeckSkin = preload("res://scripts/ui_skin.gd")
const QuietLink = preload("res://scripts/ui_quiet_link.gd")
const InputRouter = preload("res://scripts/input_router.gd")
const Previews = preload("res://scripts/item_preview_builders.gd")
const Settings = preload("res://scripts/settings_store.gd")

const BASE_SIZE := Vector2(1920, 1080)
const PLATE_TOP := 150.0
const PLATE_GAP := 16.0
const LINE_FADE_SECONDS := 0.15
const PICKER_LAYOUT := {
	"eyebrow_top": 88.0, "gear_top": 685.0, "dialogue_top": 754.0,
	"dialogue_height": 144.0, "scrim_opacity": 0.80,
	"footer_top": 950.0, "footer_height": 54.0, "action_width": 200.0,
}

var _profile: Dictionary
var _initial_deck: String
var _stage := Control.new()
var _row := Control.new()
var _dialogue: Control
var _line_fading: Label
var _line_tween: Tween
var _back: Button
var _descend: Button
var _plates: Array[Control]
var _index: int = -1
var _previews := Previews.new()
var _preview: Control
var _preview_owner: Control
var _hovered_strip: Control
var _focused_strip: Control
var _mouse_press: bool
var _closing: bool

func configure(profile: Dictionary, focused_deck: String = "") -> void:
	_profile = profile
	_initial_deck = Decks.last_deck(profile) if focused_deck.is_empty() else focused_deck

func focused_deck_id() -> String:
	return _plates[_index].deck_id if _index >= 0 else Decks.DEFAULT

func begin_close() -> void:
	_closing = true

func _ready() -> void:
	name = "StarterDeckPicker"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var scrim := ColorRect.new()
	scrim.color = Color(Palette.INK_0, PICKER_LAYOUT.scrim_opacity)
	add_child(scrim)
	scrim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_stage.mouse_filter = MOUSE_FILTER_IGNORE
	_stage.size = BASE_SIZE
	add_child(_stage)
	var eyebrow := _centered_label("STARTING DECK", PICKER_LAYOUT.eyebrow_top)
	eyebrow.name = "StarterDeckEyebrow"
	Typography.apply_eyebrow(eyebrow, Typography.SIZE_CAPTION, Palette.GOLD)
	_row.name = "StarterDeckRow"
	_row.mouse_filter = MOUSE_FILTER_IGNORE
	_stage.add_child(_row)
	_build_plates()
	var gear := _centered_label("Every deck starts with your gear.", PICKER_LAYOUT.gear_top)
	gear.add_theme_font_override("font", Typography.text_font())
	gear.add_theme_font_size_override("font_size", 16)
	gear.add_theme_color_override("font_color", Palette.TEXT_3)
	_build_dialogue()
	_build_footer()
	_wire_focus()
	resized.connect(_layout)
	_layout()
	for index: int in range(_plates.size()):
		if _plates[index].deck_id == _initial_deck:
			_plates[index].grab_focus()
			return
	_plates[0].grab_focus()

func _centered_label(text: String, top: float) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.position.y = top
	label.size.x = BASE_SIZE.x
	_stage.add_child(label)
	return label

func _build_plates() -> void:
	var rows: Array = Decks.catalog()
	var row_width: float = rows.size() * DeckPlate.PLATE_SIZE.x + (rows.size() - 1) * PLATE_GAP
	_row.size = Vector2(row_width, DeckPlate.PLATE_SIZE.y)
	_row.position = Vector2((BASE_SIZE.x - row_width) * 0.5, PLATE_TOP)
	for index: int in range(rows.size()):
		var row: Dictionary = rows[index]
		var plate := DeckPlate.new()
		_row.add_child(plate)
		plate.configure(row, Decks.unlocked(_profile, row["id"]))
		plate.position.x = index * (DeckPlate.PLATE_SIZE.x + PLATE_GAP)
		plate.focus_entered.connect(_select.bind(index))
		plate.pointer_selected.connect(_pointer_select.bind(index))
		for strip: Control in plate.strips:
			strip.focus_entered.connect(_select.bind(index))
			strip.mouse_entered.connect(_set_hovered_strip.bind(strip, true))
			strip.mouse_exited.connect(_set_hovered_strip.bind(strip, false))
			strip.focus_entered.connect(_set_focused_strip.bind(strip, true))
			strip.focus_exited.connect(_set_focused_strip.bind(strip, false))
		_plates.append(plate)

func _build_dialogue() -> void:
	_dialogue = Dialogue.new()
	var top: float = PICKER_LAYOUT.dialogue_top
	var band := Rect2(_row.position.x, top, _row.size.x, PICKER_LAYOUT.dialogue_height)
	_dialogue.build(self, _stage, band)
	_dialogue.present_compact("emaciated_man")
	_line_fading = Label.new()
	_line_fading.add_theme_font_override("font", Typography.text_font())
	_line_fading.add_theme_font_size_override("font_size", 25)
	_line_fading.add_theme_color_override("font_color", Palette.TEXT)
	_line_fading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_fading.mouse_filter = MOUSE_FILTER_IGNORE
	_line_fading.modulate.a = 0.0
	_dialogue.body.get_parent().add_child(_line_fading)

func _build_footer() -> void:
	var width: float = PICKER_LAYOUT.action_width
	var top: float = PICKER_LAYOUT.footer_top
	var height: float = PICKER_LAYOUT.footer_height
	_back = QuietLink.new()
	_back.name = "StarterDeckBack"
	_back.text = "Back"
	_back.reset_size()
	_back.position = Vector2(BASE_SIZE.x * 0.5 - width - PLATE_GAP + (width - _back.size.x) * 0.5, top)
	_back.size.y = height
	_back.pressed.connect(back_requested.emit)
	_stage.add_child(_back)
	_descend = Button.new()
	_descend.name = "StarterDeckDescend"
	_descend.text = "Descend"
	_descend.position = Vector2(BASE_SIZE.x * 0.5 + PLATE_GAP, top)
	_descend.size = Vector2(width, height)
	var skin := DeckSkin.new()
	skin.apply_button_stylebox_overrides(_descend, DeckSkin.VARIANT_SELECTED)
	skin.apply_button_text_overrides(_descend)
	preload("res://scripts/ui_button_feedback.gd").bind_button(_descend)
	_descend.pressed.connect(_descend_focused)
	_stage.add_child(_descend)

func _wire_focus() -> void:
	for index: int in range(_plates.size()):
		var plate: Control = _plates[index]
		var left: Control = _plates[maxi(0, index - 1)]
		var right: Control = _plates[mini(_plates.size() - 1, index + 1)]
		plate.focus_neighbor_left = plate.get_path_to(left)
		plate.focus_neighbor_right = plate.get_path_to(right)
		plate.focus_neighbor_top = plate.get_path_to(plate)
		plate.focus_neighbor_bottom = plate.get_path_to(plate.strips.front())
		var previous: Control = plate
		plate.focus_previous = plate.get_path_to(_back if index == 0 else _plates[index - 1].strips.back())
		for strip: Control in plate.strips:
			previous.focus_next = previous.get_path_to(strip)
			strip.focus_previous = strip.get_path_to(previous)
			previous.focus_neighbor_bottom = previous.get_path_to(strip)
			strip.focus_neighbor_top = strip.get_path_to(previous)
			strip.focus_neighbor_left = strip.get_path_to(left)
			strip.focus_neighbor_right = strip.get_path_to(right)
			previous = strip
		previous.focus_next = previous.get_path_to(_back if index == _plates.size() - 1 else right)
	_back.focus_previous = _back.get_path_to(_plates.back().strips.back())
	_descend.focus_next = _descend.get_path_to(_plates.front())
	_descend.focus_previous = _descend.get_path_to(_back)

func _layout() -> void:
	var fit: float = minf(size.x / BASE_SIZE.x, size.y / BASE_SIZE.y)
	_stage.scale = Vector2.ONE * fit
	_stage.position = (size - BASE_SIZE * fit) * 0.5
	if is_instance_valid(_preview): _position_preview()

func _select(index: int) -> void:
	if index == _index: return
	if _index >= 0: _plates[_index].set_emphasized(false)
	_index = index
	var plate: Control = _plates[index]
	plate.set_emphasized(true)
	var locked: bool = not Decks.unlocked(_profile, plate.deck_id)
	_descend.disabled = locked
	_descend.focus_mode = FOCUS_NONE if locked else FOCUS_ALL
	for candidate: Control in _plates:
		var bottom: Control = candidate.strips.back()
		bottom.focus_neighbor_bottom = bottom.get_path_to(_back if locked else _descend)
	_back.focus_next = _back.get_path_to(_plates.front() if locked else _descend)
	_back.focus_neighbor_left = _back.get_path_to(_back)
	_back.focus_neighbor_right = _back.get_path_to(_back if locked else _descend)
	_descend.focus_neighbor_left = _descend.get_path_to(_back)
	_descend.focus_neighbor_right = _descend.get_path_to(_descend)
	for button: Button in [_back, _descend]:
		button.focus_neighbor_top = button.get_path_to(plate.strips.back())
		button.focus_neighbor_bottom = button.get_path_to(button)
	_set_line(str(Decks.deck(plate.deck_id)["dialogue"]))

func _pointer_select(index: int) -> void:
	if _index != index: _plates[index].grab_focus()

func _set_line(text: String) -> void:
	var body: RichTextLabel = _dialogue.body
	if _line_tween != null: _line_tween.kill()
	_line_fading.text = body.text
	_line_fading.position = body.position
	_line_fading.size = Vector2(body.size.x, 0.0)
	body.text = text
	_dialogue.sync_layout()
	if Settings.applied_reduced_motion_enabled() or _line_fading.text.is_empty():
		body.modulate.a = 1.0
		_line_fading.modulate.a = 0.0
		return
	body.modulate.a = 0.0
	_line_fading.modulate.a = 1.0
	_line_tween = create_tween().set_parallel()
	_line_tween.tween_property(body, "modulate:a", 1.0, LINE_FADE_SECONDS)
	_line_tween.tween_property(_line_fading, "modulate:a", 0.0, LINE_FADE_SECONDS)

func _set_hovered_strip(strip: Control, entered: bool) -> void:
	if entered: _hovered_strip = strip
	elif strip == _hovered_strip: _hovered_strip = null
	_sync_preview.call_deferred()

func _set_focused_strip(strip: Control, entered: bool) -> void:
	if entered and not _mouse_press: _focused_strip = strip
	elif not entered and strip == _focused_strip: _focused_strip = null
	_sync_preview.call_deferred()

func _sync_preview() -> void:
	# Focus and hover can both change during one input dispatch. Reconcile
	# after dispatch, when the picker and its children are safe to modify.
	if _closing or not is_inside_tree(): return
	var owner: Control = _hovered_strip if is_instance_valid(_hovered_strip) else _focused_strip
	if owner == _preview_owner: return
	if is_instance_valid(_preview):
		remove_child(_preview)
		_preview.queue_free()
	_preview_owner = owner
	_preview = null
	if not is_instance_valid(owner): return
	_preview = _previews.card_tooltip(owner.card_id)
	_preview.name = "StarterDeckCardPopup"
	_preview.z_index = 10
	add_child(_preview)
	_preview.resized.connect(_position_preview)
	_position_preview()

func _position_preview() -> void:
	if not is_instance_valid(_preview): return
	var strip_rect: Rect2 = _preview_owner.get_global_rect()
	var bounds: Vector2 = _preview.size.max(_preview.get_combined_minimum_size())
	var gap: float = Typography.SPACE_SMALL
	var right: float = strip_rect.end.x + gap
	var left: float = strip_rect.position.x - bounds.x - gap
	_preview.global_position = Vector2(
		clampf(right if right + bounds.x <= size.x else left, 0.0, maxf(0.0, size.x - bounds.x)),
		clampf(strip_rect.get_center().y - bounds.y * 0.5, 0.0, maxf(0.0, size.y - bounds.y))
	)

func handle_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_press = event.pressed
	if event is InputEventJoypadButton:
		var router: Node = get_node_or_null("/root/InputRouter")
		if router != null: router.call("record_input_activity", event)
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed(InputRouter.ACTION_CANCEL):
		back_requested.emit()
		return true
	if event.is_action_pressed("ui_accept") or event.is_action_pressed(InputRouter.ACTION_ACCEPT):
		if _back.has_focus() and not (event is InputEventKey and event.keycode in [KEY_ENTER, KEY_KP_ENTER]):
			back_requested.emit()
		else:
			_descend_focused()
		return true
	return false

func _descend_focused() -> void:
	if _index < 0 or _descend.disabled: return
	descend_requested.emit(_plates[_index].deck_id)
