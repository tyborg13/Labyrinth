extends Control

const Skills = preload("res://scripts/skill_tree_library.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Surface = preload("res://scripts/ui_component_surface.gd")
const Frame = preload("res://scripts/ui_gilded_frame.gd")
const Rule = preload("res://scripts/ui_gilded_rule.gd")
const UiSkin = preload("res://scripts/ui_skin.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Inline = preload("res://scripts/inline_icon_text.gd")
const Socket = preload("res://scripts/ui_socket.gd")
const CursorFeedback = preload("res://scripts/cursor_feedback.gd")
const PLATE_BOTTOM := 0x0d0a08ff
const FOOT_CONTENT_WIDTH := 562
const RESET_WIDTH := 240
const FOOT_GAP := 16
const HINT_MAX_WIDTH := 300

var learn: Button
var reset: Button
var keep: Button
var confirm: Button
var migration_notice: MarginContainer
var eyebrow: Label
var state_line: Label
var rules: RichTextLabel
var reset_reason: Label
var _skin := UiSkin.new()
var _rest := VBoxContainer.new()
var _confirmation := VBoxContainer.new()
var _rest_scroll := ScrollContainer.new()
var _confirm_scroll := ScrollContainer.new()
var _title: Label
var _icon: TextureRect
var _progress_text: Label
var _progress_bar: Control
var _progress_fraction := 0.0
var _loss: HFlowContainer
var _points: Label
var _shards: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	var padding := _padding(32, 30, 32, 28)
	add_child(padding)
	padding.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for scroll: ScrollContainer in [_rest_scroll, _confirm_scroll]:
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		padding.add_child(scroll)
		var column: VBoxContainer = _rest if scroll == _rest_scroll else _confirmation
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.add_child(column)
	_confirm_scroll.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_ENABLED
	_confirm_scroll.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_ENABLED
	_rest.add_theme_constant_override("separation", _px(18))
	_confirmation.add_theme_constant_override("separation", _px(16))
	_build_rest()
	_build_confirmation()
	_confirm_scroll.hide()

func present_progress(level: int, embers: int, cost: int) -> void:
	_progress_fraction = clampf(float(embers) / maxi(1, cost), 0.0, 1.0)
	_progress_bar.visible = cost > 0
	_progress_bar.queue_redraw()
	_progress_text.text = "%d / %d Embers to Level %d" % [embers, cost, level + 1] if cost > 0 else "Max level"

func present_card(id: String, path: String, color: Color, rank: int, status: Dictionary, editable: bool) -> void:
	var definition: Dictionary = Skills.definitions()[id]
	var next_rank: int = mini(rank + 1, Skills.max_rank(id))
	var kind: String = definition["kind"]
	var suffix: String = ""
	match kind:
		"dial": suffix = " · RANK %d OF %d" % [rank, Skills.max_rank(id)]
		"mastery": suffix = " · ONE PER BUILD"
	eyebrow.text = "%s · %s%s" % [path.to_upper(), kind.to_upper(), suffix]
	eyebrow.add_theme_color_override("font_color", color)
	_title.text = definition["name"]
	_icon.texture = Icons.icon_texture(Skills.icon_key(id))
	Inline.apply_to(rules, Skills.description(id, next_rank), 23.0 / 21.0)
	if not status["allowed"]:
		state_line.text = status["reason"]
	elif rank > 0 and kind == "dial":
		state_line.text = "Next rank: +%d." % Skills.rank_value(id, next_rank)
	else:
		state_line.text = "Ready to learn."
	learn.name = "Learn_%s" % id
	learn.disabled = not editable or not status["allowed"]

func present_confirmation(ranks: Dictionary, points: int, shards: int) -> void:
	for child: Node in _loss.get_children():
		_loss.remove_child(child)
		child.queue_free()
	for id: String in Skills.ordered_ids():
		var rank: int = Skills.rank(ranks, id)
		if rank == 0: continue
		var socket := Socket.new()
		socket.interactive = false
		socket.setup(Icons.icon_texture(Skills.icon_key(id)), "", str(rank) if Skills.max_rank(id) > 1 else "")
		_loss.add_child(socket)
	_points.text = "1 point to spend" if points == 1 else "%d points to spend" % points
	_shards.text = "You have %d." % shards
	_rest_scroll.hide()
	_confirm_scroll.show()
	_confirm_scroll.scroll_vertical = 0
	keep.grab_focus()

func confirmation_scope() -> Control:
	return _confirmation

func show_rest() -> void:
	_confirm_scroll.hide()
	_confirm_scroll.modulate.a = 1.0
	_rest_scroll.show()
	_rest_scroll.modulate.a = 1.0

func set_reset_transition(amount: float) -> void:
	_rest_scroll.show()
	_rest_scroll.modulate.a = amount
	_confirm_scroll.modulate.a = 1.0 - amount

func _build_rest() -> void:
	migration_notice = _padding(16, 14, 16, 14)
	migration_notice.name = "SkillMigrationRefundNotice"
	_rest.add_child(migration_notice)
	migration_notice.resized.connect(migration_notice.queue_redraw)
	migration_notice.draw.connect(_draw_notice)
	var notice := HBoxContainer.new()
	notice.add_theme_constant_override("separation", _px(14))
	migration_notice.add_child(notice)
	notice.add_child(_image("skill_point", 32))
	var notice_text := _rich_text(20, 1.35)
	notice_text.add_text(Skills.notice("migration_refund"))
	notice.add_child(notice_text)
	migration_notice.hide()

	var progress := VBoxContainer.new()
	progress.add_theme_constant_override("separation", _px(8))
	_rest.add_child(progress)
	progress.add_child(_eyebrow("NEXT LEVEL"))
	_progress_bar = Control.new()
	_progress_bar.custom_minimum_size.y = _px(10)
	_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.add_child(_progress_bar)
	_progress_bar.draw.connect(_draw_progress)
	_progress_bar.resized.connect(_progress_bar.queue_redraw)
	_progress_text = _label("", 16, Palette.TEXT_3)
	progress.add_child(_progress_text)

	var well := PanelContainer.new()
	well.name = "SkillCard"
	well.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_rest.add_child(well)
	_skin.apply_choice_finish(well, Palette.GOLD_DIM)
	var card_padding := _padding(22, 20, 22, 20)
	well.add_child(card_padding)
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 0)
	card_padding.add_child(card)
	eyebrow = _eyebrow("")
	eyebrow.name = "SkillCardEyebrow"
	card.add_child(eyebrow)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", _px(12))
	_add_card_row(card, title_row, 6)
	_icon = _image("", 38)
	title_row.add_child(_icon)
	_title = _label("", 28, Palette.GOLD_BRIGHT, true)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_title)
	var divider: Control = _rule()
	divider.name = "SkillCardRule"
	_add_card_row(card, divider, 12)
	rules = _rich_text(21, 1.45)
	rules.name = "SkillCardRules"
	_add_card_row(card, rules, 9)
	state_line = _label("", 16, Palette.TEXT_3)
	state_line.name = "SkillCardState"
	state_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_add_card_row(card, state_line, 8)

	learn = _button("LearnSkill", "Learn · 1 point", UiSkin.VARIANT_SELECTED)
	learn.set_meta(CursorFeedback.CUE_CLICK_META, true)
	# Preserve the selected skin while confining its expanded focus box and
	# ornament to the action's authored 54 px face.
	var learn_face := MarginContainer.new()
	learn_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	learn_face.clip_contents = true
	var learn_gap := _padding(0, 2, 0, 0)
	_rest.add_child(learn_gap)
	learn_gap.add_child(learn_face)
	learn_face.add_child(learn)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rest.add_child(spacer)
	_rest.add_child(_rule())

	var foot_block := VBoxContainer.new()
	foot_block.add_theme_constant_override("separation", _px(10))
	_rest.add_child(foot_block)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", _px(FOOT_GAP))
	foot_block.add_child(foot)
	var hint := _rich_text(16, 1.35, Palette.TEXT_3)
	hint.add_text("Lit = learned. A breathing rim = you can learn it now.")
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var hint_inset := _padding(0, 0, FOOT_CONTENT_WIDTH - RESET_WIDTH - FOOT_GAP - HINT_MAX_WIDTH, 0)
	hint_inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(hint_inset)
	hint_inset.add_child(hint)
	reset = _button("ResetSkills", "Reset skills", UiSkin.VARIANT_STANDARD)
	reset.set_meta(CursorFeedback.CUE_CLICK_META, true)
	reset.custom_minimum_size.x = _px(RESET_WIDTH)
	foot.add_child(reset)
	reset_reason = _label("", 16, Palette.TEXT_3)
	reset_reason.name = "SkillResetUnavailableReason"
	reset_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	reset_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot_block.add_child(reset_reason)

func _add_card_row(card: VBoxContainer, row: Control, top: int) -> void:
	var inset := _padding(0, top, 0, 0)
	card.add_child(inset)
	inset.add_child(row)

func _build_confirmation() -> void:
	_confirmation.name = "SkillResetConfirmationPanel"
	_confirmation.add_child(_label("Reset your skills?", 34, Palette.GOLD_BRIGHT, true))
	_confirmation.add_child(_rule())
	var lose_row: HBoxContainer = _confirm_row("YOU LOSE")
	_loss = HFlowContainer.new()
	_loss.add_theme_constant_override("h_separation", _px(8))
	_loss.add_theme_constant_override("v_separation", _px(8))
	_loss.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lose_row.add_child(_loss)
	var get_row := _value_row("YOU GET", "skill_point")
	_points = _label("", 23, Palette.TEXT, true)
	_points.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	get_row.add_child(_points)
	var cost_row := _value_row("IT COSTS", "moltshard")
	var cost := _label("1 Moltshard", 23, Palette.TEXT, true)
	# The muted balance follows the cost at the authored 18 px gap.
	var balance_inset := _padding(8, 0, 0, 0)
	_shards = _label("", 18, Palette.TEXT_3)
	_shards.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	balance_inset.add_child(_shards)
	cost_row.add_child(cost)
	cost_row.add_child(balance_inset)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", _px(16))
	var button_inset := _padding(0, 8, 0, 0)
	_confirmation.add_child(button_inset)
	button_inset.add_child(buttons)
	keep = _button("CancelSkillReset", "Keep", UiSkin.VARIANT_STANDARD)
	confirm = _button("ConfirmSkillReset", "Reset", UiSkin.VARIANT_DESTRUCTIVE)
	for button: Button in [keep, confirm]:
		button.set_meta(CursorFeedback.CUE_CLICK_META, true)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(button)

func _confirm_row(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = _px(52)
	row.add_theme_constant_override("separation", _px(14))
	_confirmation.add_child(row)
	var key := _eyebrow(title)
	key.custom_minimum_size.x = _px(136)
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(key)
	return row

func _value_row(title: String, icon: String) -> HBoxContainer:
	var row := _confirm_row(title)
	var value := HBoxContainer.new()
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	value.add_theme_constant_override("separation", _px(10))
	row.add_child(value)
	value.add_child(_image(icon, 26))
	return value

func _px(value: int) -> int:
	return Typography.scaled_size(self, value)

func _padding(left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var padding := MarginContainer.new()
	padding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for entry: Array in [["left", left], ["top", top], ["right", right], ["bottom", bottom]]:
		padding.add_theme_constant_override("margin_" + entry[0], _px(entry[1]))
	return padding

func _label(copy: String, font_size: int, color: Color, display: bool = false) -> Label:
	var label := Label.new()
	label.text = copy
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", Typography.ui_font() if display else Typography.text_font())
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", _px(font_size))
	return label

func _eyebrow(copy: String) -> Label:
	var label := Label.new()
	label.text = copy
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Typography.apply_spaced_eyebrow(label, _px(14), 3.0, Palette.TEXT_3)
	return label

func _rich_text(font_size: int, line_height: float, color: Color = Palette.TEXT) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.fit_content = true
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("normal_font", Typography.text_font())
	label.add_theme_font_size_override("normal_font_size", _px(font_size))
	label.add_theme_color_override("default_color", color)
	var font_height: float = Typography.text_font().get_height(_px(font_size))
	label.add_theme_constant_override("line_separation", roundi(_px(font_size) * line_height - font_height))
	return label

func _image(id: String, diameter: int) -> TextureRect:
	var image := TextureRect.new()
	if not id.is_empty(): image.texture = Icons.icon_texture(id)
	image.custom_minimum_size = Vector2.ONE * _px(diameter)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image

func _button(node_name: String, copy: String, variant: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = copy
	button.custom_minimum_size.y = _px(54)
	_skin.apply_button_stylebox_overrides(button, variant)
	_skin.apply_button_text_overrides(button, Palette.GOLD_BRIGHT if variant == UiSkin.VARIANT_SELECTED else Palette.TEXT, Palette.TEXT_OUTLINE, Palette.TEXT_3)
	Typography.apply_button_role(button, Typography.ROLE_BODY)
	button.add_theme_font_size_override("font_size", _px(20))
	return button

func _rule() -> Control:
	var rule := Rule.new()
	rule.span_ratio = 1.0
	rule.custom_minimum_size.y = _px(8)
	return rule

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	Frame.draw_shadow(self, rect, 12.0, 0.5)
	Frame.draw_fill(self, rect, Color(Palette.INK_2, 0.94), Color(Color.hex(PLATE_BOTTOM), 0.96), 0.0)
	Frame.draw_gilding(self, rect, Palette.GOLD, 1.0, 5.0, 0.0, false)

func _draw_notice() -> void:
	Surface.draw_plate(migration_notice, Rect2(Vector2.ZERO, migration_notice.size), Color(Palette.EMBER, 0.16), Color(Palette.INK_1, 0.6), 0.0, Color(Palette.EMBER, 0.55), true)

func _draw_progress() -> void:
	var rect := Rect2(Vector2.ZERO, _progress_bar.size)
	Surface.draw_plate(_progress_bar, rect, Palette.INK_3, Palette.INK_3, rect.size.y * 0.5, Palette.LINE)
	if _progress_fraction > 0.0:
		rect = rect.grow(-1.0)
		rect.size.x *= _progress_fraction
		Surface.draw_plate(_progress_bar, rect, Palette.EMBER, Palette.GOLD_BRIGHT, rect.size.y * 0.5, Color.TRANSPARENT, true)
