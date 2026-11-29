extends Node
## Runs over the live map from the start of its existing opening fade.

const Transition = preload("res://scripts/section_transition.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Palette = preload("res://scripts/ui_palette.gd")

const BANNER_AT: float = 0.15
const PAN_AT: float = 1.30
const PAN_SECONDS: float = 1.30
const HOLD_SECONDS: float = 0.70
const RETURN_SECONDS: float = 0.90
const CUT_AT: float = 1.40
const CUT_HOLD_SECONDS: float = 1.00

var elapsed: float = 0.0
var active: bool = false
var _reduced: bool
var _after_transition: bool
var _panel: Control
var _scrim: Control
var _boss: Vector2i
var _opening_scroll: float
var _left_opening_view: bool = false
var _section_index: int
var _completed: Callable
var _banner: Control
var _band: ColorRect
var _eyebrow: Label
var _title: Label
var _skip_fade: Tween
var _scrim_focus_behavior: int
var _owns_scrim_focus_lock: bool = false
var _transition_crossfading: bool = false

static func duration(reduced: bool, after_transition: bool) -> float:
	var start: float = Transition.MAP_CROSSFADE_SECONDS if after_transition else (CUT_AT if reduced else PAN_AT)
	return start + (CUT_HOLD_SECONDS if reduced else PAN_SECONDS + HOLD_SECONDS + RETURN_SECONDS)

static func scroll_progress_at(seconds: float, reduced: bool, after_transition: bool) -> float:
	var start: float = Transition.MAP_CROSSFADE_SECONDS if after_transition else (CUT_AT if reduced else PAN_AT)
	if reduced: return 1.0 if seconds >= start and seconds < start + CUT_HOLD_SECONDS else 0.0
	var return_at: float = start + PAN_SECONDS + HOLD_SECONDS
	if seconds < return_at: return _sine_progress(seconds - start, PAN_SECONDS)
	return 1.0 - _sine_progress(seconds - return_at, RETURN_SECONDS)

static func _sine_progress(seconds: float, length: float) -> float:
	return float(Tween.interpolate_value(0.0, 1.0, clampf(seconds, 0.0, length), length, Tween.TRANS_SINE, Tween.EASE_IN_OUT))

static func banner_pose_at(seconds: float, reduced: bool) -> Vector2:
	var fade_in: float = Transition.SKIP_CROSSFADE_SECONDS if reduced else Transition.TEXT_SECONDS
	var fade_out: float = Transition.SKIP_CROSSFADE_SECONDS if reduced else Transition.ARRIVAL_FADE_SECONDS
	var entry: float = clampf((seconds - BANNER_AT) / fade_in, 0.0, 1.0)
	var alpha: float = entry * (1.0 - clampf((seconds - PAN_AT) / fade_out, 0.0, 1.0))
	return Vector2(alpha, 0.0 if reduced else Transition.TEXT_RISE_PX * (1.0 - entry))

func begin(host: Control, panel: Control, info: Dictionary, after_transition: bool, completed: Callable) -> void:
	_panel = panel
	_scrim = host.get("_large_map_scrim")
	_section_index = int(info["index"])
	_boss = info["boss"]
	_after_transition = after_transition
	_reduced = bool(host.call("_reduced_motion_enabled"))
	_completed = completed
	_opening_scroll = panel.call("scroll_offset")
	active = true
	_panel.call("set_intro_input_locked", true)
	_scrim.visibility_changed.connect(_on_map_visibility_changed)
	var transition: Node = host.get("_section_transition") if after_transition else null
	if is_instance_valid(transition):
		# The transition owns the scrim during its crossfade and restores its
		# focus behavior before emitting finished.
		_transition_crossfading = true
		transition.finished.connect(_on_transition_finished, CONNECT_ONE_SHOT)
	else:
		_lock_scrim_focus()
	if not _after_transition:
		_build_banner(host, info)
		_apply_banner(banner_pose_at(0.0, _reduced))

func _process(delta: float) -> void:
	advance(delta / Engine.time_scale if Engine.time_scale > 0.0 else 0.0)

func advance(seconds: float) -> void:
	if not active: return
	var end: float = duration(_reduced, _after_transition)
	elapsed = minf(end, elapsed + seconds)
	var progress: float = 0.0 if _transition_crossfading else scroll_progress_at(elapsed, _reduced, _after_transition)
	# Opening may precede the first container layout. Keep the resting scroll
	# from the live panel until the sequence actually takes over the camera.
	if not _left_opening_view: _opening_scroll = _panel.call("scroll_offset")
	_left_opening_view = _left_opening_view or progress > 0.0
	var scroll: float = lerpf(_opening_scroll, float(_panel.call("intro_boss_scroll", _boss)), progress)
	if not is_equal_approx(scroll, float(_panel.call("scroll_offset"))): _panel.call("scroll_to", scroll)
	if _banner != null: _apply_banner(banner_pose_at(elapsed, _reduced))
	if elapsed >= end: _end(false)

func _input(event: InputEvent) -> void:
	if not active: return
	get_viewport().set_input_as_handled()
	var router: Node = get_node_or_null("/root/InputRouter")
	if router != null: router.call("record_input_activity", event)
	if elapsed < Transition.SKIP_AT: return
	if (event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		_end(true)

func _lock_scrim_focus() -> void:
	if not active: return
	_scrim_focus_behavior = _scrim.focus_behavior_recursive
	_scrim.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_owns_scrim_focus_lock = true

func _on_transition_finished() -> void:
	_transition_crossfading = false
	_lock_scrim_focus()

func _unlock() -> void:
	active = false
	_panel.call("scroll_to", _opening_scroll)
	_panel.call("set_intro_input_locked", false)
	if _owns_scrim_focus_lock:
		_scrim.focus_behavior_recursive = _scrim_focus_behavior
		_owns_scrim_focus_lock = false

func _end(skipped: bool) -> void:
	_unlock()
	if skipped and _banner != null and _banner.modulate.a > 0.0:
		_skip_fade = create_tween()
		_skip_fade.tween_property(_banner, "modulate:a", 0.0, Transition.SKIP_CROSSFADE_SECONDS)
		_skip_fade.finished.connect(cancel)
	else:
		cancel()
	_completed.call({
		"section_index": _section_index,
		"skipped": skipped,
		"elapsed_seconds": snappedf(elapsed, 0.01),
		"reduced_motion": _reduced,
		"after_transition": _after_transition,
	})

func cancel() -> void:
	if active: _unlock()
	if _skip_fade != null and _skip_fade.is_running(): _skip_fade.kill()
	if is_instance_valid(_banner):
		_banner.hide()
		_banner.queue_free()
	queue_free()

func _on_map_visibility_changed() -> void:
	if not _scrim.visible: cancel()

func _build_banner(host: Control, info: Dictionary) -> void:
	_banner = Control.new()
	_banner.name = "SectionMapIntroBanner"
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim.add_child(_banner)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_band = ColorRect.new()
	_band.name = "SectionTextBand"
	_band.color = Color.BLACK
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = Transition.TEXT_BAND_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	_band.material = material
	_banner.add_child(_band)
	_eyebrow = Label.new()
	_eyebrow.name = "SectionNumeral"
	_eyebrow.text = "SECTION " + str(_panel.call("_roman", _section_index))
	Typography.apply_eyebrow(_eyebrow, Transition.EYEBROW_SIZE, Palette.GOLD_BRIGHT)
	_title = Label.new()
	_title.name = "SectionHeading"
	_title.text = str(info["title"])
	_title.add_theme_font_override("font", Typography.display_font())
	_title.add_theme_font_size_override("font_size", Transition.TITLE_SIZE)
	_title.add_theme_color_override("font_color", Palette.TEXT)
	var shadow_style := Label.new()
	host.call("_apply_relic_choice_title_depth", host.call("_relic_choice_title_accent", "DRAGON VANQUISHED"), true, shadow_style)
	for label: Label in [_eyebrow, _title]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_shadow_color", shadow_style.get_theme_color("font_shadow_color"))
		for key: String in ["shadow_offset_x", "shadow_offset_y"]:
			label.add_theme_constant_override(key, shadow_style.get_theme_constant(key))
		_banner.add_child(label)
	shadow_style.free()

func _apply_banner(pose: Vector2) -> void:
	_banner.modulate.a = pose.x
	var field: Rect2 = _panel.call("intro_field_rect")
	var centre: float = (_banner.get_global_transform().affine_inverse() * field.get_center()).y
	var height_ratio: float = _banner.size.y / Transition.REFERENCE_SIZE.y
	var band_half_height: float = Transition.TEXT_BAND_HALF_HEIGHT * height_ratio
	centre += pose.y * height_ratio
	_band.position = Vector2(0.0, centre - band_half_height)
	_band.size = Vector2(_banner.size.x, band_half_height * 2.0)
	for label: Label in [_eyebrow, _title]:
		var card_y: float = Transition.EYEBROW_Y if label == _eyebrow else Transition.TITLE_Y
		var y: float = centre + (card_y - Transition.TEXT_BAND_CENTRE_Y) * height_ratio
		label.size = _banner.size
		label.position = Vector2(0.0, y - label.size.y * 0.5)
