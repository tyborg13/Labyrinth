extends LineEdit

signal code_changed(code: String)

const SeedCode = preload("res://scripts/seed_code.gd")

var _accepted_text: String
var _before_caret: int
var _before_selection := Vector2i(-1, -1)
var _has_invalid_overflow: bool

func _ready() -> void:
	_accepted_text = text
	gui_input.connect(_before_gui_input)
	get_menu().about_to_popup.connect(_remember_edit)
	text_changed.connect(_on_text_changed)
	text_change_rejected.connect(_on_text_change_rejected)

func _before_gui_input(event: InputEvent) -> void:
	_remember_edit()
	if event.is_action_pressed(&"ui_paste", true):
		if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD) and not SeedCode.accepts_input(DisplayServer.clipboard_get()): accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE:
		if middle_mouse_paste_enabled and DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD_PRIMARY) and not SeedCode.accepts_input(DisplayServer.clipboard_get_primary()): accept_event()
	elif event is InputEventKey and event.pressed and event.unicode >= 32 and not event.ctrl_pressed and not event.meta_pressed:
		if not SeedCode.accepts_input(String.chr(event.unicode)): accept_event()

func _remember_edit() -> void:
	# A clipboard edit can defer text_changed. A later input event must not
	# overwrite the selection that existed before the still-pending edit.
	if text != _accepted_text: return
	_before_caret = caret_column
	_before_selection = Vector2i(get_selection_from_column(), get_selection_to_column()) if has_selection() else Vector2i(-1, -1)

func _on_text_change_rejected(overflow: String) -> void:
	if SeedCode.accepts_input(overflow): return
	_has_invalid_overflow = true
	# Invalid characters past max_length can be clipped before text_changed.
	# LineEdit might also omit that signal if it inserted nothing.
	_reject_overflow.call_deferred()

func _reject_overflow() -> void:
	if _has_invalid_overflow: _restore_edit()

func _restore_edit() -> void:
	_has_invalid_overflow = false
	if text != _accepted_text: text = _accepted_text
	if _before_selection.x >= 0:
		select(_before_selection.x, _before_selection.y)
	else:
		deselect()
	caret_column = _before_caret

func _on_text_changed(next: String) -> void:
	if _has_invalid_overflow or not SeedCode.accepts_input(next):
		_restore_edit()
		return
	var code: String = SeedCode.clean(next)
	if code != next:
		var caret: int = caret_column
		text = code
		caret_column = caret
	_accepted_text = code
	code_changed.emit(code)
