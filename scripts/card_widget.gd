extends Button
class_name CardWidget

const AoePatternView = preload("res://scripts/aoe_pattern_view.gd")
const RetainedMetrics = preload("res://scripts/retained_card_metrics.gd")
var _retain_hand_refresh_work: bool = false

func enable_hand_refresh_retention() -> void:
	_retain_hand_refresh_work = true

signal activated
signal hand_pointer_pressed
signal empower_hover_changed(hovered: bool)
signal empower_toggled
signal drag_started
signal display_overrides_changed

const AssetLoader = preload("res://scripts/asset_loader.gd")
const ActionIcons = preload("res://scripts/action_icon_library.gd")
const InlineIconText = preload("res://scripts/inline_icon_text.gd")
# Approved area-pattern hover copy (director, 2026-11-10).
const AREA_PATTERN_TOOLTIP: String = "Area: the pattern shows which tiles this card hits."
const ElementData = preload("res://scripts/element_data.gd")
const GameData = preload("res://scripts/game_data.gd")
const UiTooltipPanel = preload("res://scripts/ui_tooltip_panel.gd")
const UiTypography = preload("res://scripts/ui_typography.gd")
const SettingsStore = preload("res://scripts/settings_store.gd")
const SummaryMeasurements = preload("res://scripts/card_summary_measurements.gd")
const CardFaceSpec = preload("res://scripts/card_face_spec.gd")
const CardFaceLayout = preload("res://scripts/card_face_layout.gd")
const CardFaceSentenceView = preload("res://scripts/card_face_sentence_view.gd")
const UiPalette = preload("res://scripts/ui_palette.gd")

const FRAME_REFLECTION_SECONDS: float = 0.28
# The authored frame supplies both its alpha and its metal detail. Masking the
# response to its outside edge keeps card art, parchment, and rules untouched.
const FRAME_REFLECTION_SHADER: String = """
shader_type canvas_item;
render_mode unshaded;
uniform vec2 card_size = vec2(250.0, 352.0);
uniform float layout_scale = 1.0;
uniform float progress = 1.0;
varying vec2 card_point;
void vertex() {
	card_point = VERTEX;
}
void fragment() {
	vec4 frame = texture(TEXTURE, UV);
	vec2 edge_distance = min(card_point, card_size - card_point);
	float edge = 1.0 - smoothstep(3.0 * layout_scale, 11.0 * layout_scale, min(edge_distance.x, edge_distance.y));
	float metal = smoothstep(0.12, 0.57, dot(frame.rgb, vec3(0.299, 0.587, 0.114)));
	vec2 face = card_point / max(card_size, vec2(1.0));
	float sweep = max(0.0, 1.0 - abs(face.x + face.y * 0.24 - mix(-0.28, 1.52, progress)) / 0.25);
	float envelope = sin(clamp(progress, 0.0, 1.0) * 3.14159265);
	COLOR = vec4(vec3(1.0, 0.91, 0.72), frame.a * edge * metal * sweep * sweep * envelope * 0.70);
}
"""

const DRAG_THRESHOLD: float = 10.0
const HOVER_LIFT: float = -12.0
const SELECTED_LIFT: float = -5.0
const HOVER_SCALE: float = 1.04
const SELECTED_SCALE: float = 1.01
const READY_WAVE_LIFT: float = -6.0
const READY_WAVE_SCALE_BONUS: float = 0.022
const READY_WAVE_RISE_SECONDS: float = 0.09
const READY_WAVE_SETTLE_SECONDS: float = 0.20
const READY_WAVE_GLOW_INSET: float = 4.0
const DAMAGE_NEUTRAL_COLOR: String = "#2a170c"
const DAMAGE_BONUS_COLOR: String = "#4f8a43"
const DAMAGE_PENALTY_COLOR: String = "#a34a42"
const CONDITIONAL_TEXT_COLOR: String = "#fff7df"
const CONDITIONAL_OUTLINE_COLOR: String = "#24160f"
const RULES_TEXT_COLOR: Color = Color("503d2c")
const CardPresentationCache = preload("res://scripts/card_presentation_cache.gd")
const CARD_FRAME_PATH: String = "res://assets/art/ui/card_frame.png"
const CARD_FRAME_STARTER_PATH: String = "res://assets/art/ui/card_frame_rarity_starter.png"
const CARD_FRAME_COMMON_PATH: String = "res://assets/art/ui/card_frame_rarity_common.png"
const CARD_FRAME_RARE_PATH: String = "res://assets/art/ui/card_frame_rarity_rare.png"
const CARD_FRAME_EPIC_PATH: String = "res://assets/art/ui/card_frame_rarity_epic.png"
const CARD_FRAME_LEGENDARY_PATH: String = "res://assets/art/ui/card_frame_rarity_legendary.png"
const BASE_CARD_SIZE: Vector2 = Vector2(250.0, 352.0)
# Reading views share this floor; transient/thumbnail views opt in explicitly.
# Round the width up so the 0.875 floor occupies at least 219 screen pixels.
const MIN_READABLE_CARD_SCALE: float = 0.875
const MIN_READABLE_CARD_SIZE := Vector2(ceilf(BASE_CARD_SIZE.x * MIN_READABLE_CARD_SCALE), ceilf(BASE_CARD_SIZE.x * MIN_READABLE_CARD_SCALE) * BASE_CARD_SIZE.y / BASE_CARD_SIZE.x)
const CARD_FRAME_MARGIN: float = 34.0
const COMPACT_CARD_WIDTH: float = 190.0
const CARD_VERTICAL_CHROME: float = 82.0
const ART_MIN_HEIGHT: float = 76.0
const ART_MAX_HEIGHT: float = 118.0
const DETAILS_MIN_HEIGHT: float = 92.0
const DETAILS_MAX_HEIGHT: float = 142.0
const SUMMARY_VERTICAL_PADDING: float = 10.0
const SUMMARY_COMFORT_INSET: float = 6.0
const SUMMARY_EDGE_INSET_PX: float = 2.0
const SUMMARY_MIN_ITEM_GAP: int = 4
const SUMMARY_TRANSFORM_EPSILON: float = 0.001
const SUMMARY_LAYOUT_CACHE_CAPACITY: int = 4
const RULES_FACE_MAX_ICON: float = 24.0
const RULES_FACE_ART_RELIEF: float = 18.0
const RULES_TEXT_INSET: float = 10.0
const SUMMARY_VALUE_TO_ICON_RATIO: float = 0.62
const SUMMARY_SEGMENT_VALUE_RATIO: float = 0.58
const FLURRY_ICON_WIDTH_SCALE: float = 1.80
const FLURRY_ICON_HEIGHT_SCALE: float = 1.05
const TITLE_MIN_SIZE: int = UiTypography.SIZE_CAPTION
const TITLE_FULL_NAME_MIN_PX: int = 12
const TITLE_TYPE_STEPS := [UiTypography.SIZE_BODY_LARGE, UiTypography.SIZE_BODY, UiTypography.SIZE_SMALL]
const TITLE_BADGE_GAP: float = 4.0
const ART_SHADOW_OFFSET := Vector2(1.5, 3.0)
const ART_SHADOW_COLOR := Color(0.16, 0.08, 0.03, 0.42)
const RARITY_GEM_GLOW := {
	"uncommon": Color(0.35, 0.62, 1.0, 0.9),
	"rare": Color(0.35, 0.62, 1.0, 0.9),
	# pol-54: deep amethyst so epic reads darker than rare's ice blue for green-weak
	# eyes and in grayscale, still lighter than the unlit common gem.
	"epic": Color(0.34, 0.06, 0.76, 0.9),
	"legendary": Color(1.0, 0.66, 0.25, 1.0),
}
const TITLE_FIT_RELIEF: int = 1
const TITLE_MAX_RENDER_SIZE: int = 19
const TITLE_NAMEPLATE_WIDTH_RATIO: float = 0.560
const HAND_TITLE_WIDTH_MAX: float = 236.0
const ELEMENT_FRAME_BAND: int = 42
const ELEMENT_FRAME_VALUE_MAX: float = 0.58
const ELEMENT_FRAME_SATURATION_MAX: float = 0.42
const ELEMENT_FRAME_SATURATION_FLOOR: float = 0.46
const ELEMENT_FRAME_TINT_BLEND: float = 0.78
const FIRE_FRAME_SATURATION_FLOOR: float = 0.68
const FIRE_FRAME_TINT_BLEND: float = 0.88
const FIRE_FRAME_VALUE_LIFT: float = 1.035
# The element tint recolours frame metal only, and the rarity gem's face is
# not metal. The grey common and tan starter faces are dark and unsaturated
# enough to pass the metal test in their shaded lower half, so without this
# mask that half alone took the element hue (pol-55). The shield outline is in
# frame-art pixel edges (256x352). A pixel belongs to the face when its centre
# is inside; that is exactly the set of pixels where the rarity frames differ.
const RARITY_GEM_FACE_ART_SIZE := Vector2(256.0, 352.0)
const RARITY_GEM_FACE_OUTLINE: Array = [
	Vector2(120.0, 329.0), Vector2(135.0, 329.0), Vector2(135.0, 340.5), Vector2(132.0, 343.5),
	Vector2(130.5, 344.0), Vector2(127.5, 347.0), Vector2(120.0, 339.5),
]

static var _elemental_frame_cache: Dictionary = {}
static var _card_frame_style_cache: Dictionary = {}
static var _empty_panel_style: StyleBoxEmpty = null
static var _frame_reflection_shader: Shader

static func frame_reflection_shader() -> Shader:
	if _frame_reflection_shader == null:
		_frame_reflection_shader = Shader.new()
		_frame_reflection_shader.code = FRAME_REFLECTION_SHADER
	return _frame_reflection_shader

static func rarity_glow_shader() -> Shader:
	return RarityGemGlow.shared_shader()

class HandEmpowerSeal extends "res://scripts/card_empower_seal.gd":
	static var _ring_pick_image: Image

	func _has_point(point: Vector2) -> bool:
		var card: Control = get_parent()
		if card._hand_slot() == null:
			return Rect2(Vector2.ZERO, size).has_point(point)
		return contains_painted_point(point) and card._hand_surface_at_point(get_transform() * point) == self

	func contains_painted_point(point: Vector2) -> bool:
		if _badge.visible and _badge_contains_point(point):
			return true
		var ring_rect: Rect2 = _ring.get_rect()
		if not ring_rect.has_point(point):
			return false
		# The socket paints its filled centre separately from the ring texture.
		var face := Rect2(Vector2.ZERO, size)
		var radius: float = _ring_radius(face, "inner_radius")
		if _ring_center(face).distance_squared_to(point) <= radius * radius:
			return true
		if _ring_pick_image == null and _ring.texture != null:
			_ring_pick_image = _ring.texture.get_image()
		if _ring_pick_image == null:
			return false
		var pixel := Vector2i((point - ring_rect.position) / ring_rect.size * Vector2(_ring_pick_image.get_size()))
		return Rect2i(Vector2i.ZERO, _ring_pick_image.get_size()).has_point(pixel) and _ring_pick_image.get_pixelv(pixel).a > 0.0

	func _badge_contains_point(point: Vector2) -> bool:
		var rect: Rect2 = _badge.get_rect()
		if not rect.has_point(point):
			return false
		var style: StyleBoxFlat = _badge.get_theme_stylebox("normal") as StyleBoxFlat
		var from_left: bool = point.x < rect.get_center().x
		var from_top: bool = point.y < rect.get_center().y
		var corner: Corner = CORNER_TOP_LEFT if from_left else CORNER_TOP_RIGHT
		if not from_top:
			corner = CORNER_BOTTOM_LEFT if from_left else CORNER_BOTTOM_RIGHT
		var radius: float = style.get_corner_radius(corner)
		var inset := Vector2(
			point.x - rect.position.x if from_left else rect.end.x - point.x,
			point.y - rect.position.y if from_top else rect.end.y - point.y
		)
		var from_rounding: Vector2 = Vector2(radius, radius) - inset
		return from_rounding.x <= 0.0 or from_rounding.y <= 0.0 or from_rounding.length_squared() <= radius * radius

	func _gui_input(event: InputEvent) -> void:
		var card: Control = get_parent()
		if card._hand_slot() == null:
			return
		# Consume the hand mouse gesture before BaseButton can activate from
		# its cached inside state. Keyboard and controller still use BaseButton.
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if event.pressed:
				card._handle_hand_pointer(event, self)
		elif event is InputEventMouseMotion and card._hand_pressed_seal == self:
			accept_event()
			card._handle_hand_pointer(event, self)


class CardFrameReflection:
	extends Control

	var frame: StyleBoxTexture

	func _draw() -> void:
		if frame != null:
			draw_style_box(frame, Rect2(Vector2.ZERO, size))

class TimeCostBadge:
	extends Control

	var _triangles := preload("res://scripts/card_triangle_batch.gd").new()
	var _dial_triangles := preload("res://scripts/card_triangle_batch.gd").new()

	const UiTypographyScript = preload("res://scripts/ui_typography.gd")
	const Palette = preload("res://scripts/ui_palette.gd")
	const CLOCK_HOVER_SECONDS_PER_SECOND: float = 24.0
	const MotionSettings = preload("res://scripts/settings_store.gd")
	const AssetLoaderScript = preload("res://scripts/asset_loader.gd")
	# Geometry of assets/art/ui/card_time_watch.png, from card_time_watch.json.
	const WATCH_TEXTURE_PATH: String = "res://assets/art/ui/card_time_watch.png"
	const WATCH_TEXTURE_SIZE := Vector2(147.0, 176.0)
	const WATCH_DIAL_CENTER := Vector2(73.4, 102.28)
	const WATCH_CASE_RADIUS: float = 72.24
	# The dark enamel inside the hour markers, as a share of the case radius.
	const WATCH_DIAL_RATIO: float = 0.66
	const VALUE_OUTLINE_OFFSETS: Array = [
		Vector2(-1.0, 0.0), Vector2(1.0, 0.0),
		Vector2(0.0, -1.0), Vector2(0.0, 1.0),
		Vector2(-1.0, -1.0), Vector2(1.0, 1.0),
		Vector2(-1.0, 1.0), Vector2(1.0, -1.0)
	]
	static var _watch_mipmapped: Texture2D
	static var _watch_pick_image: Image
	static var _watch_missing: bool = false

	var value: int = 0
	# Below zero while something makes this card cheaper than its own cost, above while something raises it.
	var _cost_shift: int = 0
	var _clock_seconds: float = 0.0
	var _hovered: bool = false
	var _value_fit_inputs: Array = []
	var _value_fit_size: int = 0
	var _value_text_width: float = 0.0
	var _value_baseline_offset: float = 0.0

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_refresh_processing()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED:
			_refresh_processing()

	func _refresh_processing() -> void:
		set_process(_hovered and is_visible_in_tree() and not MotionSettings.applied_reduced_motion_enabled())

	func setup(next_value: int, next_tooltip: String, own_cost: int = -1) -> void:
		_value_fit_inputs.clear()
		value = maxi(0, next_value)
		_cost_shift = signi(value - own_cost) if own_cost > 0 else 0
		_clock_seconds = float(posmod(value, 12)) * 3600.0 + float(posmod(value * 5, 60)) * 60.0 + float(posmod(value * 11, 60))
		tooltip_text = next_tooltip
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_refresh_processing()
		queue_redraw()

	func set_hovered(hovered: bool) -> void:
		if _hovered == hovered:
			_refresh_processing()
			return
		_hovered = hovered
		_refresh_processing()
		queue_redraw()

	func _process(delta: float) -> void:
		if not _hovered or not is_visible_in_tree() or MotionSettings.applied_reduced_motion_enabled():
			set_process(false)
			return
		_clock_seconds = fmod(_clock_seconds + delta * CLOCK_HOVER_SECONDS_PER_SECOND, 43200.0)
		queue_redraw()

	func _draw() -> void:
		var center: Vector2 = size * 0.5
		var case_radius: float = minf(size.x, size.y) * 0.50
		_draw_watch(center, case_radius)
		var font: Font = UiTypographyScript.ui_font()
		if font == null:
			return
		var font_size: int = value_font_size()
		var text: String = str(value)
		var baseline: Vector2 = Vector2(center.x - _value_text_width * 0.5, center.y + _value_baseline_offset)
		var outline_color: Color = Color("120804")
		outline_color.a = 0.96

		_triangles.flush(self)
		draw_string(font, baseline + Vector2(0.0, 1.6), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(0.0, 0.0, 0.0, 0.55))
		for offset_var: Variant in VALUE_OUTLINE_OFFSETS:
			_triangles.flush(self)
			draw_string(font, baseline + (offset_var as Vector2), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, outline_color)
		_triangles.flush(self)
		draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color("fff1c8") if _cost_shift == 0 else _shift_color())

	func _shift_color() -> Color:
		return Palette.ALLY.lightened(0.18) if _cost_shift < 0 else Palette.EMBER.lightened(0.14)

	func value_font_size() -> int:
		var font: Font = UiTypographyScript.ui_font()
		var inputs: Array = [font, SummaryMeasurements.font_revision(font), size, value, get_viewport_rect().size]
		if inputs == _value_fit_inputs:
			return _value_fit_size
		var font_size: int = UiTypographyScript.scaled_size(self, 21 if size.x <= 42.0 else 24)
		if font == null:
			return font_size
		var minimum: int = UiTypographyScript.scaled_size(self, get_parent().call("_rules_text_font_size")) if get_parent() != null and get_parent().has_method("_rules_text_font_size") else UiTypographyScript.SIZE_CAPTION
		while font_size > minimum and SummaryMeasurements.text_width(font, font_size, str(value), HORIZONTAL_ALIGNMENT_CENTER) > size.x * 0.58:
			font_size -= 1
		_value_fit_inputs = inputs
		_value_fit_size = font_size
		_value_text_width = SummaryMeasurements.text_width(font, font_size, str(value), HORIZONTAL_ALIGNMENT_CENTER)
		_value_baseline_offset = (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
		return font_size

	# The case, bezel, markers and enamel dial are one painted brass pocket watch
	# (tools/process_card_time_watch.py); only the hands, crystal and cost are
	# drawn here so the hands can sweep while the card is hovered.
	func _draw_watch(center: Vector2, case_radius: float) -> void:
		var watch: Texture2D = _watch_texture()
		if watch == null:
			_triangles.circle(center, case_radius, Color("6a3e18"))
			_triangles.circle(center, case_radius * 0.72, Color("1c0f0d"))
		else:
			var rect: Rect2 = _watch_face_rect(center, case_radius)
			_triangles.flush(self)
			draw_texture_rect(watch, Rect2(rect.position + Vector2(case_radius * 0.06, case_radius * 0.10), rect.size), false, Color(0.02, 0.01, 0.005, 0.55))
			_triangles.flush(self)
			draw_texture_rect(watch, rect, false)
		var dial_radius: float = case_radius * WATCH_DIAL_RATIO
		var second_angle: float = -PI * 0.5 + TAU * fposmod(_clock_seconds, 60.0) / 60.0
		var minute_angle: float = -PI * 0.5 + TAU * fposmod(_clock_seconds / 60.0, 60.0) / 60.0
		var hour_angle: float = -PI * 0.5 + TAU * fposmod(_clock_seconds / 3600.0, 12.0) / 12.0
		_draw_clock_hand(center, hour_angle, dial_radius * 0.56, dial_radius * 0.085, Color("a8742f"), Color("f3d48a"))
		_draw_clock_hand(center, minute_angle, dial_radius * 0.86, dial_radius * 0.060, Color("c8953f"), Color("fde3a0"))
		_draw_second_hand(center, second_angle, dial_radius * 0.90)
		# Moving second-hand circles must not invalidate the fixed dial rings'
		# triangle cache. Flush in the same paint order, using a separate batch.
		_triangles.flush(self)
		# Under the cost numeral the hands meet a dark pivot well, so the digits
		# never sit on top of bright brass.
		for ring: int in range(4):
			var t: float = float(ring) / 3.0
			_dial_triangles.circle(center, dial_radius * lerpf(0.50, 0.30, t), Color(0.05, 0.02, 0.015, lerpf(0.10, 0.34, t)))
		# A changed cost lights the enamel behind its numeral, so it reads at hand size.
		if _cost_shift != 0:
			var glow: Color = _shift_color()
			for ring: int in range(4):
				glow.a = lerpf(0.05, 0.13, float(ring) / 3.0)
				_dial_triangles.circle(center, dial_radius * lerpf(0.92, 0.50, float(ring) / 3.0), glow)
		# Domed crystal: a soft sheen across the upper-left of the glass.
		_dial_triangles.flush(self)
		draw_arc(center, dial_radius * 0.80, -PI * 0.96, -PI * 0.60, 18, Color(1.0, 0.96, 0.86, 0.20), maxf(1.0, dial_radius * 0.11), true)
		_triangles.flush(self)
		draw_arc(center, dial_radius * 0.80, -PI * 0.90, -PI * 0.68, 12, Color(1.0, 0.98, 0.92, 0.22), maxf(0.6, dial_radius * 0.04), true)

		_triangles.flush(self)

	func contains_painted_point(point: Vector2) -> bool:
		var center: Vector2 = size * 0.5
		var radius: float = minf(size.x, size.y) * 0.5
		var face: Rect2 = _watch_face_rect(center, radius)
		if not face.has_point(point):
			return false
		_watch_texture()
		if _watch_pick_image == null:
			return center.distance_squared_to(point) <= radius * radius
		var pixel := Vector2i((point - face.position) / face.size * Vector2(_watch_pick_image.get_size()))
		return Rect2i(Vector2i.ZERO, _watch_pick_image.get_size()).has_point(pixel) and _watch_pick_image.get_pixelv(pixel).a > 0.0

	static func _watch_face_rect(center: Vector2, radius: float) -> Rect2:
		var scale_factor: float = radius / WATCH_CASE_RADIUS
		return Rect2(center - WATCH_DIAL_CENTER * scale_factor, WATCH_TEXTURE_SIZE * scale_factor)

	static func _watch_texture() -> Texture2D:
		if _watch_mipmapped != null or _watch_missing:
			return _watch_mipmapped
		var source: Texture2D = AssetLoaderScript.load_texture(WATCH_TEXTURE_PATH)
		if source == null:
			_watch_missing = true
			return null
		_watch_mipmapped = source
		# The painting is drawn well below its native size; mipmaps keep the
		# bezel's fine milling from shimmering at small card widths.
		var image: Image = source.get_image()
		if image != null and not image.is_empty():
			image = image.duplicate() as Image
			if image.is_compressed():
				image.decompress()
			image.fix_alpha_edges()
			image.generate_mipmaps()
			_watch_pick_image = image
			_watch_mipmapped = ImageTexture.create_from_image(image)
		return _watch_mipmapped

	func _draw_clock_hand(center: Vector2, angle: float, length: float, width: float, color: Color, highlight: Color) -> void:
		var direction: Vector2 = Vector2(cos(angle), sin(angle))
		var perpendicular: Vector2 = Vector2(-direction.y, direction.x)
		var tail: Vector2 = center - direction * length * 0.16
		var tip: Vector2 = center + direction * length
		var points := PackedVector2Array([
			tail + perpendicular * width * 0.8,
			center + perpendicular * width,
			tip - direction * length * 0.22 + perpendicular * width * 0.55,
			tip,
			tip - direction * length * 0.22 - perpendicular * width * 0.55,
			center - perpendicular * width,
			tail - perpendicular * width * 0.8
		])
		_triangles.colored_polygon(_offset_polygon(points, Vector2(0.7, 1.0)), Color(0.02, 0.01, 0.004, 0.62))
		_triangles.colored_polygon(points, color)
		_triangles.flush(self)
		draw_polyline(_closed_polygon(points), Color(0.16, 0.08, 0.02, 0.70), 0.6, true)
		_triangles.flush(self)
		draw_line(tail + perpendicular * width * 0.25, tip, highlight, 0.7, true)

	func _draw_second_hand(center: Vector2, angle: float, length: float) -> void:
		var direction: Vector2 = Vector2(cos(angle), sin(angle))
		var tip: Vector2 = center + direction * length
		var tail: Vector2 = center - direction * length * 0.26
		_triangles.flush(self)
		draw_line(tail + Vector2(0.6, 0.9), tip + Vector2(0.6, 0.9), Color(0.02, 0.01, 0.004, 0.60), 1.6, true)
		_triangles.flush(self)
		draw_line(tail, tip, Color("e2b65a"), 1.0, true)
		_triangles.circle(tail, length * 0.07, Color("c08a3a"))
		_triangles.circle(tip - direction * length * 0.18, length * 0.045, Color("f6d98d"))

	func _offset_polygon(points: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
		var shifted := PackedVector2Array()
		for point: Vector2 in points:
			shifted.append(point + offset)
		return shifted

	func _closed_polygon(points: PackedVector2Array) -> PackedVector2Array:
		var closed := PackedVector2Array(points)
		if not points.is_empty():
			closed.append(points[0])
		return closed

	func _polar_point(center: Vector2, angle: float, length: float) -> Vector2:
		return center + Vector2(cos(angle), sin(angle)) * length

class RarityGemGlow:
	extends Control

	# The frame's rarity gem emits light: a breathing hot core over the gem, a
	# soft halo that spills onto the wood and parchment, slow light rays for
	# epic and legendary cards, and an occasional star glint on legendary. The
	# shader runs on the GPU clock; reduced motion holds it still.
	const MotionSettings = preload("res://scripts/settings_store.gd")
	const GEM_CENTER_RATIO := Vector2(0.5, 0.957)
	const GEM_RADIUS_RATIO: float = 0.056
	const SHADER_CODE: String = """
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform vec4 glow_color : source_color = vec4(1.0);
uniform vec2 gem_center = vec2(125.0, 337.0);
uniform float gem_radius = 14.0;
uniform float strength = 1.0;
uniform float rays = 0.0;
uniform float sparkle = 0.0;
uniform float phase = 0.0;
uniform float animate = 1.0;
varying vec2 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	float t = TIME * animate + phase;
	vec2 d = (local - gem_center) / gem_radius;
	d.y *= 0.92;
	float r = length(d);
	float breath = 0.74 + 0.20 * sin(t * 2.1) + 0.06 * sin(t * 5.7 + 1.3);
	float core = exp(-r * r * 1.6) * 0.62;
	float halo = exp(-r * 1.05) * 0.70;
	float a = atan(d.y, d.x);
	float beams = pow(max(0.0, cos(a * 3.0 + t * 0.31)), 22.0) + 0.7 * pow(max(0.0, cos(a * 4.0 - t * 0.23 + 1.1)), 30.0);
	float ray = beams * exp(-r * 0.95) * smoothstep(0.55, 1.25, r) * rays;
	float shimmer = 0.5 + 0.5 * sin(d.x * 3.1 + d.y * 4.7 - t * 3.3);
	float cycle = fract((t + 0.9) / 4.3);
	float flash = pow(max(0.0, 1.0 - abs(cycle - 0.5) * 7.0), 2.0);
	vec2 g = d - vec2(-0.30, -0.42);
	float star = (exp(-abs(g.x) * 16.0 - abs(g.y) * 1.7) + exp(-abs(g.y) * 16.0 - abs(g.x) * 1.7)) * exp(-length(g) * 0.9);
	float glint = (star + exp(-dot(g, g) * 30.0)) * flash * sparkle;
	float energy = (core * (0.82 + 0.18 * shimmer) + halo + ray) * breath + glint * 1.3;
	vec3 hot = mix(glow_color.rgb, vec3(1.0, 0.97, 0.90), clamp(core * 0.25 + glint * 0.8, 0.0, 1.0));
	COLOR = vec4(hot, clamp(energy * strength * glow_color.a, 0.0, 1.0));
}
"""
	const RARITY_LIGHT := {
		"uncommon": {"strength": 0.62, "rays": 0.0, "sparkle": 0.0},
		"rare": {"strength": 0.62, "rays": 0.0, "sparkle": 0.0},
		"epic": {"strength": 0.74, "rays": 0.55, "sparkle": 0.0},
		"legendary": {"strength": 0.86, "rays": 1.0, "sparkle": 1.0},
	}
	# The light is negligible past this many gem radii, so only that square
	# around the gem is shaded.
	const LIGHT_REACH_RADII: float = 6.0
	static var _shader: Shader
	var _material: ShaderMaterial
	var _phase: float = 0.0
	var _sparkle: float = 0.0

	static func shared_shader() -> Shader:
		if _shader == null:
			_shader = Shader.new()
			_shader.code = SHADER_CODE
		return _shader

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		_material = ShaderMaterial.new()
		_material.shader = shared_shader()
		_phase = float(get_instance_id() % 997) * 0.61
		material = _material
		visible = false

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED or what == NOTIFICATION_ENTER_TREE:
			_sync_geometry()
		if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
			refresh_motion()

	func set_glow(color: Color, rarity: String = "") -> void:
		visible = color.a > 0.0
		var light: Dictionary = RARITY_LIGHT.get(rarity, RARITY_LIGHT["rare"]) as Dictionary
		_material.set_shader_parameter("glow_color", color)
		_material.set_shader_parameter("strength", float(light.get("strength", 0.6)))
		_material.set_shader_parameter("rays", float(light.get("rays", 0.0)))
		_sparkle = float(light.get("sparkle", 0.0))
		refresh_motion()
		_sync_geometry()

	# Reduced motion holds every gem on the same calm frame with no glint, and
	# is re-read whenever the card refreshes its material or visibility.
	func refresh_motion() -> void:
		var still: bool = MotionSettings.applied_reduced_motion_enabled()
		_material.set_shader_parameter("animate", 0.0 if still else 1.0)
		_material.set_shader_parameter("phase", 0.0 if still else _phase)
		_material.set_shader_parameter("sparkle", 0.0 if still else _sparkle)

	func _sync_geometry() -> void:
		if _material == null or size.x <= 0.0:
			return
		_material.set_shader_parameter("gem_center", size * GEM_CENTER_RATIO)
		_material.set_shader_parameter("gem_radius", size.x * GEM_RADIUS_RATIO)
		queue_redraw()

	func _draw() -> void:
		var reach: float = size.x * GEM_RADIUS_RATIO * LIGHT_REACH_RADII
		var light_rect := Rect2(size * GEM_CENTER_RATIO - Vector2(reach, reach), Vector2(reach, reach) * 2.0)
		draw_rect(light_rect.intersection(Rect2(Vector2.ZERO, size)), Color.WHITE)


class DebossedRoleEmblem:
	extends Control

	const AssetLoaderScript = preload("res://scripts/asset_loader.gd")
	const EMBLEM_ALPHA: float = 0.20
	const CONTENT_ALPHA_THRESHOLD: float = 0.24
	const CONTENT_PADDING: int = 5
	static var _masked_texture_cache: Dictionary = {}

	var emblem_path: String = ""
	var layout_scale: float = 1.0

	func setup(next_emblem_path: String, next_layout_scale: float) -> void:
		emblem_path = next_emblem_path
		layout_scale = clampf(next_layout_scale, 0.44, 1.20)
		visible = not emblem_path.is_empty()
		queue_redraw()

	func _draw() -> void:
		if emblem_path.is_empty():
			return
		var texture: Texture2D = _masked_emblem_texture(emblem_path)
		if texture == null:
			return
		var emblem_scale: float = _emblem_scale_for_path(emblem_path)
		var emblem_size: float = clampf(minf(size.y * 0.90, size.x * 0.66), 72.0 * layout_scale, 136.0 * layout_scale) * emblem_scale
		var rect := _texture_rect(texture, size * 0.5, emblem_size)
		draw_texture_rect(texture, rect, false, Color(1.0, 1.0, 1.0, EMBLEM_ALPHA))

	func _emblem_scale_for_path(path: String) -> float:
		if path.ends_with("/role_block.png") or path.ends_with("/role_illusion.png") or path.ends_with("/role_mobility.png"):
			return 0.82
		return 1.0

	func _masked_emblem_texture(path: String) -> Texture2D:
		if _masked_texture_cache.has(path):
			return _masked_texture_cache.get(path, null) as Texture2D
		var source_texture: Texture2D = AssetLoaderScript.load_texture(path)
		if source_texture == null: return null
		var image: Image = source_texture.get_image()
		if image == null or image.is_empty(): return null
		var prepared: Texture2D = CardPresentationCache.texture("emblem|" + path, path, _transform_signature(), image)
		if prepared != null:
			_masked_texture_cache[path] = prepared
			return prepared
		image = _build_masked_emblem_image(image)
		var masked_texture: Texture2D = ImageTexture.create_from_image(image)
		_masked_texture_cache[path] = masked_texture
		return masked_texture

	func _transform_signature() -> String:
		return "emblem_v1|%s" % str([CONTENT_ALPHA_THRESHOLD, CONTENT_PADDING])

	func _build_masked_emblem_image(source_image: Image) -> Image:
		var image: Image = source_image
		image = image.duplicate()
		image.convert(Image.FORMAT_RGBA8)
		var content_min := Vector2i(image.get_width(), image.get_height())
		var content_max := Vector2i(-1, -1)
		for y: int in range(image.get_height()):
			for x: int in range(image.get_width()):
				var source: Color = image.get_pixel(x, y)
				var luminance: float = source.get_luminance()
				var cut_alpha: float = clampf((0.89 - luminance) / 0.47, 0.0, 1.0)
				if cut_alpha <= 0.025:
					image.set_pixel(x, y, Color.TRANSPARENT)
					continue
				var rim_mix: float = smoothstep(0.34, 0.82, luminance)
				var tint: Color = Color("2b1a10").lerp(Color("b8945f"), rim_mix)
				image.set_pixel(x, y, Color(tint.r, tint.g, tint.b, pow(cut_alpha, 0.86)))
				if cut_alpha >= CONTENT_ALPHA_THRESHOLD:
					content_min.x = mini(content_min.x, x)
					content_min.y = mini(content_min.y, y)
					content_max.x = maxi(content_max.x, x)
					content_max.y = maxi(content_max.y, y)
		if content_max.x >= content_min.x and content_max.y >= content_min.y:
			var crop_position := Vector2i(
				maxi(0, content_min.x - CONTENT_PADDING),
				maxi(0, content_min.y - CONTENT_PADDING)
			)
			var crop_end := Vector2i(
				mini(image.get_width(), content_max.x + CONTENT_PADDING + 1),
				mini(image.get_height(), content_max.y + CONTENT_PADDING + 1)
			)
			image = image.get_region(Rect2i(crop_position, crop_end - crop_position))
		return image


	func _texture_rect(texture: Texture2D, center: Vector2, max_size: float) -> Rect2:
		var texture_size: Vector2 = texture.get_size()
		if texture_size.x <= 0.0 or texture_size.y <= 0.0:
			return Rect2(center - Vector2(max_size, max_size) * 0.5, Vector2(max_size, max_size))
		var fit_scale: float = minf(max_size / texture_size.x, max_size / texture_size.y)
		var fitted_size: Vector2 = texture_size * fit_scale
		return Rect2(center - fitted_size * 0.5, fitted_size)


@onready var vbox: VBoxContainer = $Margin/VBox
@onready var title_label: Label = $Margin/VBox/TopRow/Title
@onready var art_frame: PanelContainer = $Margin/VBox/ArtBleed/ArtFrame
@onready var art_rect: TextureRect = $Margin/VBox/ArtBleed/ArtFrame/Art
@onready var details_panel: PanelContainer = $Margin/VBox/DetailsPanel
@onready var details_vbox: VBoxContainer = $Margin/VBox/DetailsPanel/DetailsMargin/DetailsVBox
@onready var desc_label: RichTextLabel = $Margin/VBox/DetailsPanel/DetailsMargin/DetailsVBox/Description
@onready var footer_label: Label = $Margin/VBox/DetailsPanel/DetailsMargin/DetailsVBox/Footer

var card_id: String = ""
var hand_uid: int = 0
var _selected: bool = false
var _dimmed: bool = false
var _usable: bool = true
var _previewed: bool = false
var _interactive: bool = true
var _printed_playable: bool = true
var _interaction_state_dirty: bool = true
var _card_override: Dictionary = {}
var _desc_text_inset: StyleBoxEmpty
var _summary_bbcode: String = ""
var _summary_rows: Array = []
var _time_surcharge: int = 0
var _rules_text_face: bool = false
var _modifier_tooltip_lines: PackedStringArray = []
var _left_pressed: bool = false
var _drag_emitted: bool = false
var _press_position: Vector2 = Vector2.ZERO
var _local_hovered: bool = false
var _external_highlighted: bool = false
var _native_tooltips_enabled: bool = true
var _native_tooltip_route: Dictionary = {}
var _hover_lift: float = HOVER_LIFT
var _hover_scale: float = HOVER_SCALE
var _pose_tween: Tween
var _ready_wave_tween: Tween
var _ready_wave_progress: float = 0.0
var _ready_wave_active: bool = false
var _ready_wave_glow: PanelContainer
var _summary_icon_box: VBoxContainer
var _summary_fit_inset: float = -1.0
var _summary_scale_refit_queued: bool = false
var _summary_display_inputs: Array = []
var _summary_layout_inputs: Array = []
# Only inactive row trees are held here. Active rows remain ordinary children,
# preserving all scene paths, container sorting and draw order.
var _summary_layout_cache: Dictionary = {}
var _summary_active_layout: float = -1.0
var _summary_active_art_height: float = 0.0
var _summary_active_details_height: float = 0.0
var _sentence_face: Control
static var _printed_face_rows: Dictionary = {}
static var _numeric_value_text: RegEx
var _role_emblem: DebossedRoleEmblem
var _empower_seal: HandEmpowerSeal
var _hand_pressed_seal: HandEmpowerSeal
var _hand_press_keeps_seal_visible: bool = false
var _empower_rim: Control
var _empower_raised: bool = false
var _empower_offered: bool = false
var _empower_charged: bool = false
var _time_badge: TimeCostBadge
var _title_right_limit: float = INF
var _title_inset: StyleBoxEmpty
var _title_rest_scale: float = 1.0
var _title_outer_scale: float = 1.0
var _title_thumbnail: bool = false
var _title_shelf: bool = false
var _title_scale_host: Control
var _title_reference_size: Vector2
var _title_base_font: Font
var _title_inputs: Array
var _title_fit_step: int = 0
var _title_fit_count: int = 0
var _elevation_shadow: Panel
var _elevation_shadow_style: StyleBoxFlat
var _frame_reflection: CardFrameReflection
var _frame_reflection_material: ShaderMaterial
var _frame_reflection_progress: float = 1.0
var _material_highlighted: bool = false
var _art_shadow: TextureRect
var _rarity_gem_glow: RarityGemGlow

func _ready() -> void:
	set_process(false)
	set_notify_transform(true)
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	set_meta("cursor_feedback_context", "action_drag")
	set_meta("cursor_feedback_drag_source", true)
	mouse_filter = Control.MOUSE_FILTER_STOP if _interactive else Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	text = ""
	art_frame.clip_contents = true
	art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_ensure_art_shadow()
	var ui_font: Font = UiTypography.ui_font()
	if ui_font != null:
		title_label.add_theme_font_override("font", ui_font)
	_title_base_font = title_label.get_theme_font("font")
	title_label.add_theme_color_override("font_color", Color("39271b"))
	title_label.add_theme_color_override("font_outline_color", Color("f8f1dd"))
	title_label.add_theme_constant_override("outline_size", 2)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	title_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	title_label.clip_text = true
	var text_font: Font = UiTypography.text_font()
	if text_font != null:
		for property_name: String in ["normal_font", "bold_font", "italics_font", "bold_italics_font", "mono_font"]:
			desc_label.add_theme_font_override(property_name, text_font)
		footer_label.add_theme_font_override("font", text_font)
	desc_label.add_theme_color_override("default_color", RULES_TEXT_COLOR)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.fit_content = true
	desc_label.scroll_active = false
	desc_label.scroll_following = false
	footer_label.visible = false
	footer_label.add_theme_color_override("font_color", Color("6d5841"))
	footer_label.add_theme_color_override("font_outline_color", Color("f5ecdb"))
	footer_label.add_theme_constant_override("outline_size", 1)
	_ensure_summary_icon_box()
	_ensure_role_emblem()
	_ensure_time_badge()
	_ensure_card_material()
	focus_entered.connect(_on_material_focus_changed)
	focus_exited.connect(_on_material_focus_changed)
	mouse_entered.connect(_on_local_mouse_entered)
	mouse_exited.connect(_on_local_mouse_exited)
	_update_layout_metrics()
	_apply_configuration()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_clear_summary_layout_cache()
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_node_ready() and _summary_icon_box != null and _summary_icon_box.visible:
		if not is_equal_approx(_summary_fit_inset, _summary_screen_inset()) and not _summary_scale_refit_queued:
			_summary_scale_refit_queued = true
			call_deferred("_refit_summary_for_scale")
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		if not is_visible_in_tree():
			_cancel_hand_pointer_press()
			_local_hovered = false
			_settle_card_motion()
			_material_highlighted = false
		else:
			_refresh_card_material(false)
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_update_layout_metrics()
		pivot_offset = size * 0.5
		_position_time_badge()
		_sync_role_emblem_geometry()
		if not card_id.is_empty():
			_apply_configuration()

func _has_point(point: Vector2) -> bool:
	var on_body: bool = Rect2(Vector2.ZERO, size).has_point(point)
	var slot: Control = _hand_slot()
	if slot == null:
		return on_body
	var fan: HandFanContainer = slot.get_parent()
	if not on_body and fan.pointer_hover_card != self and (
		_time_badge == null or not _time_badge.visible
		or not _time_badge.contains_painted_point(_time_badge.get_transform().affine_inverse() * point)
	):
		return false
	var surface: Control = fan.surface_at_point(get_global_transform_with_canvas() * point)
	return surface != null and (surface == self or surface == _time_badge)


func _hand_slot() -> Control:
	var scaler: Control = get_parent() as Control
	var slot: Control = scaler.get_parent() as Control if scaler != null and scaler.name == "CardScaleFrame" else null
	return slot if slot != null and slot.get_parent() is HandFanContainer else null


func _hand_surface_at_point(point: Vector2) -> Control:
	var slot: Control = _hand_slot()
	if slot == null:
		return null
	var fan: HandFanContainer = slot.get_parent()
	return fan.surface_at_point(get_global_transform_with_canvas() * point)


## The fan may finish a replacement while the card's ready wave is still
## playing. Resolve the parked pointer against the face's rest in that fan.
func hand_layout_transform_with_canvas() -> Transform2D:
	var drawn: Transform2D = get_global_transform_with_canvas()
	if _ready_wave_progress <= 0.0:
		return drawn
	var local: Transform2D = get_transform()
	var wave_scale: float = 1.0 + READY_WAVE_SCALE_BONUS * _ready_wave_progress
	var rested: Transform2D = local.scaled_local(Vector2.ONE / wave_scale)
	rested.origin = local * pivot_offset - rested.basis_xform(pivot_offset)
	rested.origin.y -= READY_WAVE_LIFT * _ready_wave_progress
	return drawn * local.affine_inverse() * rested

func hand_layout_z_index() -> int:
	if _ready_wave_progress <= 0.0:
		return z_index
	var rest_y: float = position.y - READY_WAVE_LIFT * _ready_wave_progress
	return z_index if rest_y < 0.0 and not is_zero_approx(rest_y) else 0


func _hand_press_crossed_threshold(origin: Vector2, endpoint: Vector2) -> bool:
	return origin.distance_squared_to(endpoint) >= DRAG_THRESHOLD * DRAG_THRESHOLD


func _handle_hand_pointer(event: InputEventMouse, seal: HandEmpowerSeal = null) -> void:
	var slot: Control = _hand_slot()
	var fan: HandFanContainer = slot.get_parent()
	if event is InputEventMouseButton:
		if not event.pressed or not _interactive or fan.pointer_press_card != null:
			return
		if seal != null:
			if seal.disabled or not seal._has_point(event.position):
				return
		elif not _has_point(event.position):
			return
		_hand_pressed_seal = seal
		_hand_press_keeps_seal_visible = _empower_seal != null and _empower_seal.visible
		# Viewport coordinates from the receiving control, so pushed events that
		# carry only a local position compare like real ones at button-up.
		_press_position = (seal if seal != null else self).get_global_transform_with_canvas() * event.position
		fan.pointer_press_card = self
		if seal == null:
			_finish_frame_reflection()
			accept_event()
		hand_pointer_pressed.emit()
	elif fan.pointer_press_card == self:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_reset_pointer_press()
		elif _hand_press_crossed_threshold(_press_position, (seal if seal != null else self).get_global_transform_with_canvas() * event.position):
			if seal == null:
				accept_event()
			_reset_pointer_press()
			drag_started.emit()


func finish_hand_pointer_press(endpoint: Vector2, cancelled: bool) -> void:
	var activate: bool = not cancelled and _interactive and is_visible_in_tree() \
		and mouse_filter != Control.MOUSE_FILTER_IGNORE \
		and not _hand_press_crossed_threshold(_press_position, endpoint)
	var pressed_seal: HandEmpowerSeal = _hand_pressed_seal
	_reset_pointer_press()
	if activate:
		if pressed_seal == null:
			activated.emit()
		elif not pressed_seal.disabled:
			pressed_seal.pressed.emit()


func _cancel_hand_pointer_press() -> void:
	var slot: Control = _hand_slot()
	if slot != null and slot.get_parent().pointer_press_card == self:
		_reset_pointer_press()


func _reset_pointer_press() -> void:
	var slot: Control = _hand_slot()
	if slot != null:
		var fan: HandFanContainer = slot.get_parent()
		if fan.pointer_press_card == self:
			fan.pointer_press_card = null
	_left_pressed = false
	_drag_emitted = false
	_hand_pressed_seal = null
	_hand_press_keeps_seal_visible = false
	_press_position = Vector2.ZERO
	_refresh_empower_visibility()


func _gui_input(event: InputEvent) -> void:
	var slot: Control = _hand_slot()
	if slot != null:
		var fan: HandFanContainer = slot.get_parent()
		if _interactive or fan.pointer_press_card == self:
			if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT) or event is InputEventMouseMotion:
				_handle_hand_pointer(event)
		return
	if not _interactive:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_finish_frame_reflection()
			_left_pressed = true
			_drag_emitted = false
			_press_position = event.position
			accept_event()
			return
		if _left_pressed:
			_left_pressed = false
			accept_event()
			if not _drag_emitted:
				activated.emit()
			_drag_emitted = false
	elif event is InputEventMouseMotion and _left_pressed and not _drag_emitted:
		if _hand_press_crossed_threshold(_press_position, event.position):
			_drag_emitted = true
			drag_started.emit()
			accept_event()

func _get_tooltip(at_position: Vector2) -> String:
	_native_tooltip_route.clear()
	if not _native_tooltips_enabled:
		return ""
	# Godot supplies a card-local query point. Resolve that point through the
	# current reward hover transform rather than sampling the live pointer again.
	var global_point: Vector2 = get_global_transform() * at_position
	if _time_badge != null and _time_badge.visible and _time_badge.get_global_rect().has_point(global_point):
		return _time_badge.tooltip_text
	var icon_tooltip: String = _tooltip_for_icon_at(global_point, _native_tooltip_route)
	_native_tooltip_route["text"] = icon_tooltip
	if not icon_tooltip.is_empty():
		return icon_tooltip
	return "modifiers" if not _modifier_tooltip_lines.is_empty() else ""

func _make_custom_tooltip(for_text: String) -> Object:
	if for_text == "modifiers":
		if _modifier_tooltip_lines.is_empty():
			return null
		return UiTooltipPanel.make_lines("MODIFIERS", _modifier_tooltip_lines)
	if for_text.strip_edges().is_empty():
		return null
	var source: Dictionary = {"kind": "hero_card", "id": card_id}
	var route: Dictionary = _native_tooltip_route if _native_tooltip_route.get("text") == for_text else {}
	var term: String = route.get("term", "")
	var panel: Control = preload("res://scripts/tooltip_loop_context.gd").card_panel_for_text(for_text, source, term, route.get("icon", ""))
	return panel if panel != null else InlineIconText.glossary_panel(for_text, source, term)

func _tooltip_for_icon_at(global_point: Vector2, route: Dictionary = {}) -> String:
	var summary_tooltip: String = _tooltip_for_control_at(_summary_icon_box, global_point, route)
	return summary_tooltip if not summary_tooltip.is_empty() else _tooltip_for_control_at(desc_label, global_point, route)

func _tooltip_for_control_at(node: Node, global_point: Vector2, route: Dictionary, inherited_route: Dictionary = {}) -> String:
	if node == null or not (node is Control):
		return ""
	var control: Control = node
	if not control.visible or not control.get_global_rect().has_point(global_point):
		return ""
	var token_route: Dictionary = control.get_meta("tooltip_loop_route", inherited_route)
	for child: Node in control.get_children():
		var child_tooltip: String = _tooltip_for_control_at(child, global_point, route, token_route)
		if not child_tooltip.is_empty():
			return child_tooltip
	if control is RichTextLabel:
		return (control as RichTextLabel).get_tooltip(control.get_global_transform().affine_inverse() * global_point)
	if not control.tooltip_text.is_empty(): route.merge(token_route, true)
	return str(control.tooltip_text)

func set_native_tooltips_enabled(enabled: bool) -> void:
	_native_tooltips_enabled = enabled

func native_tooltips_enabled() -> bool:
	return _native_tooltips_enabled

func configure(
	next_card_id: String,
	selected: bool = false,
	dimmed: bool = false,
	usable: bool = true,
	previewed: bool = false,
	interactive: bool = true,
	printed_playable: bool = true,
	card_override: Dictionary = {}
) -> void:
	card_id = next_card_id
	_selected = selected
	_dimmed = dimmed
	_usable = usable
	_previewed = previewed
	_interactive = interactive
	_printed_playable = printed_playable
	_card_override = card_override.duplicate(true)
	if is_node_ready():
		_apply_configuration()

## Replace only the definition when run modifiers change under a retained view.
func set_card_definition(definition: Dictionary) -> void:
	if _card_override == definition: return
	_card_override = definition.duplicate(true)
	if is_node_ready(): _apply_configuration()
	display_overrides_changed.emit()

func set_interaction_state(
	selected: bool,
	dimmed: bool,
	usable: bool,
	previewed: bool,
	interactive: bool,
	printed_playable: bool
) -> void:
	if (
		not _interaction_state_dirty
		and _selected == selected
		and _dimmed == dimmed
		and _usable == usable
		and _previewed == previewed
		and _interactive == interactive
		and _printed_playable == printed_playable
	):
		return
	_selected = selected
	_dimmed = dimmed
	_usable = usable
	_previewed = previewed
	_interactive = interactive
	_printed_playable = printed_playable
	if is_node_ready():
		_apply_interaction_configuration()

## `time_surcharge` is extra Time the current play adds (a toggled Empower
## +Time cost); the badge shows the total and names the surcharge in its detail.
## Every call resets it, so pooled widgets never keep another card's surcharge.
func set_display_overrides(summary_bbcode: String = "", modifier_lines: Array = [], summary_rows: Array = [], time_surcharge: int = 0) -> void:
	var next_modifier_lines := PackedStringArray()
	for line_var: Variant in modifier_lines:
		next_modifier_lines.append(str(line_var))
	var next_surcharge: int = maxi(0, time_surcharge)
	var surcharge_changed: bool = next_surcharge != _time_surcharge
	_time_surcharge = next_surcharge
	if surcharge_changed and is_node_ready():
		_refresh_time_badge(_display_card_def())
	if _summary_bbcode == summary_bbcode and _summary_rows == summary_rows and _modifier_tooltip_lines == next_modifier_lines:
		return
	_summary_bbcode = summary_bbcode
	_summary_rows = summary_rows.duplicate(true)
	_modifier_tooltip_lines = next_modifier_lines
	tooltip_text = "modifiers" if not _modifier_tooltip_lines.is_empty() else ""
	if is_node_ready():
		# State-derived damage, condition, and modifier rows change far more often
		# than the printed card, art, frame, or time badge. Refresh only the two
		# retained surfaces that consume these overrides instead of rebuilding the
		# complete card presentation after every combat-state transition.
		var card: Dictionary = _display_card_def()
		_refresh_summary_display(card)
	display_overrides_changed.emit()

func set_hover_pose(next_lift: float, next_scale: float) -> void:
	_hover_lift = clampf(next_lift, -40.0, 0.0)
	_hover_scale = clampf(next_scale, 1.0, 1.20)
	if is_node_ready() and (_local_hovered or _external_highlighted):
		_update_pose()

func can_cache_locked_appearance() -> bool:
	# Retained hover and the time badge can still animate a disabled card.
	if _interactive or _ready_wave_active or _frame_reflection_progress < 1.0:
		return false
	if _pose_tween != null and _pose_tween.is_running():
		return false
	if _ready_wave_tween != null and _ready_wave_tween.is_running():
		return false
	if _time_badge != null and _time_badge.is_visible_in_tree() and _time_badge.is_processing():
		return false
	return true

func set_external_highlighted(highlighted: bool) -> void:
	if _external_highlighted == highlighted:
		return
	_external_highlighted = highlighted
	_refresh_card_material(true)
	if _time_badge != null:
		_time_badge.set_hovered(_local_hovered or _external_highlighted)
	_update_pose()

func prepare_for_pool(preserve_pointer_hover: bool = false) -> void:
	_finish_frame_reflection()
	if _pose_tween != null and _pose_tween.is_valid():
		_pose_tween.kill()
	_pose_tween = null
	reset_ready_wave_state()
	# A card that stays in the live fan keeps native pointer ownership. There
	# may be no new mouse_entered signal to restore its local material/badge.
	if not preserve_pointer_hover:
		_reset_pointer_press()
		hand_uid = 0
		_local_hovered = false
	_external_highlighted = false
	_interaction_state_dirty = true
	visible = true
	position = Vector2.ZERO
	scale = Vector2.ONE
	rotation = 0.0
	modulate = Color.WHITE
	if _time_badge != null:
		_time_badge.set_hovered(_local_hovered)
	_refresh_card_material(false)
	_refresh_motion_processing()

func reset_ready_wave_state() -> void:
	if _ready_wave_tween != null and _ready_wave_tween.is_valid():
		_ready_wave_tween.kill()
	_ready_wave_tween = null
	_ready_wave_active = false
	_ready_wave_progress = 0.0
	for meta_key: String in [
		"ready_wave_active",
		"ready_wave_token",
		"ready_wave_reason",
		"ready_wave_order",
		"ready_wave_delay",
		"ready_wave_playable",
	]:
		remove_meta(meta_key)
	if _ready_wave_glow != null:
		_ready_wave_glow.visible = false
		_ready_wave_glow.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_ready_wave_glow.scale = Vector2.ONE
	_refresh_motion_processing()

static var _layout_probe_enabled: bool = false
static var _layout_probe_frames: Dictionary = {}

static func set_layout_instrumentation_enabled(enabled: bool) -> void:
	_layout_probe_enabled = enabled
	if enabled:
		_layout_probe_frames.clear()

static func layout_instrumentation_snapshot() -> Dictionary:
	return _layout_probe_frames.duplicate(true)

static func _record_layout_probe(phase: String, started: int) -> void:
	if not _layout_probe_enabled:
		return
	var elapsed: int = Time.get_ticks_usec() - started
	var frame: int = Engine.get_process_frames()
	if not _layout_probe_frames.has(frame):
		if _layout_probe_frames.size() >= 512:
			_layout_probe_frames.erase(_layout_probe_frames.keys()[0])
		_layout_probe_frames[frame] = {}
	var phases: Dictionary = _layout_probe_frames[frame]
	var entry: Dictionary = phases.get(phase, {"count": 0, "inclusive_usec": 0})
	entry["count"] = int(entry["count"]) + 1
	entry["inclusive_usec"] = int(entry["inclusive_usec"]) + elapsed
	phases[phase] = entry

func _apply_configuration() -> void:
	var started: int = Time.get_ticks_usec() if _layout_probe_enabled else 0
	_apply_configuration_content()
	_record_layout_probe("configuration", started)

func _apply_configuration_content() -> void:
	if not is_node_ready():
		return
	mouse_filter = Control.MOUSE_FILTER_STOP if _interactive else Control.MOUSE_FILTER_IGNORE
	var card: Dictionary = _display_card_def()
	var element_id: String = GameData.card_element_from_def(card)
	title_label.text = str(card.get("name", card_id))
	_fit_title_label(_base_title_size())
	_refresh_summary_display(card)
	_refresh_role_emblem(card)
	_refresh_time_badge(card)
	footer_label.text = ""
	footer_label.visible = false
	art_rect.texture = AssetLoader.load_texture(str(card.get("art_path", "")))
	if _art_shadow != null:
		_art_shadow.texture = art_rect.texture
	_apply_rarity_presentation(str(card.get("rarity", "common")))
	_apply_interaction_configuration(card, true)

func _apply_interaction_configuration(card: Dictionary = {}, refresh_frame_style: bool = false) -> void:
	if not is_node_ready():
		return
	_interaction_state_dirty = false
	# Frame art depends on card rarity, element, and layout scale, all of which are
	# stable while a hand card is selected/dimmed/hovered. Rebuilding five new
	# StyleBoxTextures for every interaction-state change allocated dozens of
	# resources per click even though _apply_base_style intentionally ignores the
	# transient colors and playability flags.
	if refresh_frame_style:
		if card.is_empty():
			card = _display_card_def()
		var element_id: String = GameData.card_element_from_def(card)
		var accent: Color = ElementData.accent(element_id) if ElementData.is_elemental(element_id) else Color(str(card.get("accent", "#8a6b4a")))
		var background: Color = ElementData.card_background(element_id, _selected)
		if not ElementData.is_elemental(element_id):
			background = Color("ddd0bb") if _selected else Color("efe4cf")
		if _previewed and not _selected:
			background = background.lightened(0.03)
		if _dimmed:
			background = background.darkened(0.12)
		_apply_base_style(background, accent, _usable, _previewed, _printed_playable, ElementData.card_art_background(element_id), str(card.get("rarity", "common")), element_id)
	disabled = false
	if not _interactive:
		_cancel_hand_pointer_press()
	mouse_filter = Control.MOUSE_FILTER_STOP if _interactive else Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _interactive else Control.CURSOR_ARROW
	set_meta("cursor_feedback_context", "action_drag" if _interactive else "inert")
	set_meta("cursor_feedback_drag_source", _interactive)
	var alpha: float = 1.0
	if not _usable:
		alpha = 0.56
	elif _dimmed:
		alpha = 0.72
	elif not _printed_playable:
		alpha = 0.90
	modulate = Color(1.0, 1.0, 1.0, alpha)
	_update_pose(true)
	_refresh_card_material(false)

func _update_layout_metrics() -> void:
	_apply_scaled_node_metrics()
	var width: float = size.x if size.x > 0.0 else custom_minimum_size.x
	var height: float = size.y if size.y > 0.0 else custom_minimum_size.y
	var layout_scale: float = _card_layout_scale()
	var compact: bool = width <= COMPACT_CARD_WIDTH
	var detail_size: int = _scaled_card_font_size(14 if compact else 16, 9)
	_fit_title_label(_base_title_size())
	if _retain_hand_refresh_work:
		RetainedMetrics.rich_text_size(desc_label, detail_size)
		RetainedMetrics.label_size(footer_label, detail_size)
	else:
		UiTypography.set_rich_text_size(desc_label, detail_size)
		UiTypography.set_label_size(footer_label, detail_size)
	var art_min_height: float = _scaled_card_value(68.0 if compact else ART_MIN_HEIGHT, 36.0)
	var art_max_height: float = _scaled_card_value(ART_MAX_HEIGHT, art_min_height)
	var details_min_height: float = _scaled_card_value(104.0 if compact else DETAILS_MIN_HEIGHT, 48.0)
	var details_max_height: float = _scaled_card_value(DETAILS_MAX_HEIGHT, details_min_height)
	var details_target: float = width * (0.62 if compact else 0.56)
	var art_height: float = clampf(width * 0.46, art_min_height, art_max_height)
	var details_height: float = clampf(details_target, details_min_height, details_max_height)
	if _rules_text_face:
		# A Rite's rules text is its content (type is never shrunk to fit), and
		# the parchment narrows toward its torn lower edge: lend it art height.
		var relief: float = minf(_scaled_card_value(RULES_FACE_ART_RELIEF, 0.0), art_height - art_min_height)
		art_height -= relief
		details_height += relief
	var available_body_height: float = maxf(112.0 * layout_scale, height - _scaled_card_value(CARD_VERTICAL_CHROME, 42.0))
	var body_overflow: float = art_height + details_height - available_body_height
	if body_overflow > 0.0:
		var art_reduction: float = minf(body_overflow, art_height - art_min_height)
		art_height -= art_reduction
		body_overflow -= art_reduction
		if body_overflow > 0.0:
			details_height = maxf(details_min_height, details_height - body_overflow)
	art_frame.custom_minimum_size = Vector2(0.0, art_height)
	details_panel.custom_minimum_size = Vector2(0.0, details_height)
	desc_label.custom_minimum_size = Vector2(0.0, details_height)
	footer_label.custom_minimum_size = Vector2.ZERO
	if _summary_icon_box != null:
		_summary_icon_box.custom_minimum_size = Vector2(0.0, details_height)
	_sync_role_emblem_geometry()
	_position_time_badge()
	pivot_offset = size * 0.5

func _apply_scaled_node_metrics() -> void:
	if _retain_hand_refresh_work:
		RetainedMetrics.apply_scaled_node_metrics(self)
		return
	var margin: MarginContainer = $Margin as MarginContainer
	if margin != null:
		margin.add_theme_constant_override("margin_left", _scaled_card_int(16, 6))
		margin.add_theme_constant_override("margin_top", _scaled_card_int(14, 5))
		margin.add_theme_constant_override("margin_right", _scaled_card_int(16, 6))
		margin.add_theme_constant_override("margin_bottom", _scaled_card_int(14, 5))
	vbox.add_theme_constant_override("separation", _scaled_card_int(7, 2))
	title_label.custom_minimum_size = Vector2(0.0, _scaled_card_value(40.0, 22.0))
	var art_bleed: MarginContainer = $Margin/VBox/ArtBleed as MarginContainer
	if art_bleed != null:
		art_bleed.add_theme_constant_override("margin_left", -_scaled_card_int(5, 1))
		art_bleed.add_theme_constant_override("margin_top", -_scaled_card_int(2, 1))
		art_bleed.add_theme_constant_override("margin_right", -_scaled_card_int(5, 1))
		art_bleed.add_theme_constant_override("margin_bottom", -_scaled_card_int(1, 1))
	var details_margin: MarginContainer = $Margin/VBox/DetailsPanel/DetailsMargin as MarginContainer
	if details_margin != null:
		details_margin.add_theme_constant_override("margin_left", _scaled_card_int(7, 2))
		details_margin.add_theme_constant_override("margin_top", _scaled_card_int(3, 1))
		details_margin.add_theme_constant_override("margin_right", _scaled_card_int(7, 2))
		details_margin.add_theme_constant_override("margin_bottom", _scaled_card_int(3, 1))
	details_vbox.add_theme_constant_override("separation", _scaled_card_int(5, 1))
	if _summary_icon_box != null:
		_summary_icon_box.add_theme_constant_override("separation", _scaled_card_int(5, 1))
	# Rules-text cards (Rites) keep their words on the parchment, inside the
	# frame border that the outer and details margins alone do not clear.
	if _desc_text_inset == null:
		_desc_text_inset = StyleBoxEmpty.new()
		desc_label.add_theme_stylebox_override("normal", _desc_text_inset)
		desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc_text_inset.content_margin_left = _scaled_card_value(CARD_FRAME_MARGIN - 13.0, 4.0)
	_desc_text_inset.content_margin_right = _scaled_card_value(CARD_FRAME_MARGIN - 13.0, 4.0)

func _card_layout_scale() -> float:
	var card_size: Vector2 = size
	if card_size.x <= 0.0:
		card_size.x = custom_minimum_size.x
	if card_size.y <= 0.0:
		card_size.y = custom_minimum_size.y
	if card_size.x <= 0.0 or card_size.y <= 0.0:
		return 1.0
	return clampf(minf(card_size.x / BASE_CARD_SIZE.x, card_size.y / BASE_CARD_SIZE.y), 0.44, 1.20)

func _scaled_card_value(value: float, minimum: float = 0.0) -> float:
	return maxf(minimum, value * _card_layout_scale())

func _scaled_card_int(value: int, minimum: int = 1) -> int:
	return maxi(minimum, int(round(float(value) * _card_layout_scale())))

func _scaled_card_font_size(value: int, minimum: int = 7) -> int:
	return maxi(minimum, int(round(float(value) * _card_layout_scale())))

func _apply_base_style(_background: Color, _border: Color, _usable: bool, _previewed: bool, _printed_playable: bool, _art_background: Color, rarity: String, element_id: String) -> void:
	var normal: StyleBoxTexture = _card_frame_style(0.0, rarity, element_id)
	var hover: StyleBoxTexture = _card_frame_style(0.0, rarity, element_id)
	var pressed: StyleBoxTexture = _card_frame_style(0.0, rarity, element_id)
	var disabled_style: StyleBoxTexture = _card_frame_style(0.0, rarity, element_id)
	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", pressed)
	add_theme_stylebox_override("focus", hover)
	add_theme_stylebox_override("disabled", disabled_style)
	if _frame_reflection != null:
		_frame_reflection.frame = normal
		_frame_reflection.queue_redraw()
	if _empty_panel_style == null:
		_empty_panel_style = StyleBoxEmpty.new()
	art_frame.add_theme_stylebox_override("panel", _empty_panel_style)
	details_panel.add_theme_stylebox_override("panel", _empty_panel_style)

func _card_frame_style(expand: float = 0.0, rarity: String = "", element_id: String = ElementData.NONE) -> StyleBoxTexture:
	var texture: Texture2D = _card_frame_texture(rarity, element_id)
	var frame_margin: float = _scaled_card_value(CARD_FRAME_MARGIN, 12.0)
	var cache_key: String = "%d|%.3f|%.3f" % [texture.get_instance_id() if texture != null else 0, frame_margin, expand]
	if _card_frame_style_cache.has(cache_key):
		return _card_frame_style_cache.get(cache_key, null) as StyleBoxTexture
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = frame_margin
	style.texture_margin_top = frame_margin
	style.texture_margin_right = frame_margin
	style.texture_margin_bottom = frame_margin
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.expand_margin_left = expand
	style.expand_margin_top = expand
	style.expand_margin_right = expand
	style.expand_margin_bottom = expand
	_card_frame_style_cache[cache_key] = style
	return style

func _card_frame_texture(rarity: String, element_id: String) -> Texture2D:
	var base_path: String = _card_frame_path(rarity)
	if not ElementData.is_elemental(element_id): return AssetLoader.load_texture(base_path)
	var cache_key: String = "%s|%s" % [base_path, element_id]
	if _elemental_frame_cache.has(cache_key):
		return _elemental_frame_cache[cache_key] as Texture2D
	# Match the exact image the fallback would use, including import processing.
	var base_texture: Texture2D = AssetLoader.load_texture(base_path)
	if base_texture == null: return null
	var image: Image = base_texture.get_image()
	if image == null or image.is_empty():
		_elemental_frame_cache[cache_key] = base_texture
		return base_texture
	var prepared: Texture2D = CardPresentationCache.texture(cache_key, base_path, _frame_transform_signature(element_id), image)
	if prepared != null:
		_elemental_frame_cache[cache_key] = prepared
		return prepared
	var tinted_image: Image = _build_elemental_frame_image(image, element_id)
	var tinted_texture: Texture2D = ImageTexture.create_from_image(tinted_image)
	_elemental_frame_cache[cache_key] = tinted_texture
	return tinted_texture

func _frame_transform_signature(element_id: String) -> String:
	return "frame_v2|%s" % str([RARITY_GEM_FACE_OUTLINE, ELEMENT_FRAME_BAND, ELEMENT_FRAME_VALUE_MAX, ELEMENT_FRAME_SATURATION_MAX, ELEMENT_FRAME_SATURATION_FLOOR, ELEMENT_FRAME_TINT_BLEND, FIRE_FRAME_SATURATION_FLOOR, FIRE_FRAME_TINT_BLEND, FIRE_FRAME_VALUE_LIFT, _element_frame_tint_color(element_id)])

func _build_elemental_frame_image(image: Image, element_id: String) -> Image:
	var tinted_image: Image = image.duplicate()
	var accent_hsv: Vector3 = _color_to_hsv(_element_frame_tint_color(element_id))
	var gem_face: PackedVector2Array = _rarity_gem_face_polygon(Vector2(tinted_image.get_width(), tinted_image.get_height()))
	for y: int in range(tinted_image.get_height()):
		for x: int in range(tinted_image.get_width()):
			var pixel: Color = tinted_image.get_pixel(x, y)
			if not _is_element_frame_metal_pixel(pixel, Vector2i(x, y), Vector2i(tinted_image.get_width(), tinted_image.get_height())):
				continue
			if Geometry2D.is_point_in_polygon(Vector2(float(x) + 0.5, float(y) + 0.5), gem_face):
				continue
			var pixel_hsv: Vector3 = _color_to_hsv(pixel)
			var tinted_pixel: Color = Color.from_hsv(
				accent_hsv.x,
				_element_frame_saturation(element_id, accent_hsv),
				_element_frame_value(element_id, pixel_hsv.z),
				pixel.a
			)
			tinted_image.set_pixel(x, y, pixel.lerp(tinted_pixel, _element_frame_tint_blend(element_id)))
	return tinted_image

func _rarity_gem_face_polygon(image_size: Vector2) -> PackedVector2Array:
	var art_scale: Vector2 = image_size / RARITY_GEM_FACE_ART_SIZE
	var polygon := PackedVector2Array()
	for point: Vector2 in RARITY_GEM_FACE_OUTLINE:
		polygon.append(point * art_scale)
	return polygon

func _element_frame_tint_color(element_id: String) -> Color:
	var accent: Color = ElementData.accent(element_id)
	if element_id == ElementData.FIRE:
		return accent.lerp(Color("e13f35"), 0.38)
	return accent

func _element_frame_saturation(element_id: String, accent_hsv: Vector3) -> float:
	if element_id == ElementData.FIRE:
		return clampf(maxf(FIRE_FRAME_SATURATION_FLOOR, accent_hsv.y * 1.02), 0.0, 0.86)
	return clampf(maxf(ELEMENT_FRAME_SATURATION_FLOOR, accent_hsv.y * 0.74), 0.0, 1.0)

func _element_frame_value(element_id: String, pixel_value: float) -> float:
	if element_id == ElementData.FIRE:
		return clampf(pixel_value * FIRE_FRAME_VALUE_LIFT, 0.0, 1.0)
	return pixel_value

func _element_frame_tint_blend(element_id: String) -> float:
	return FIRE_FRAME_TINT_BLEND if element_id == ElementData.FIRE else ELEMENT_FRAME_TINT_BLEND

func _is_element_frame_metal_pixel(pixel: Color, point: Vector2i, image_size: Vector2i) -> bool:
	if pixel.a < 0.08:
		return false
	var in_frame_band: bool = (
		point.x < ELEMENT_FRAME_BAND
		or point.x >= image_size.x - ELEMENT_FRAME_BAND
		or point.y < ELEMENT_FRAME_BAND
		or point.y >= image_size.y - ELEMENT_FRAME_BAND
	)
	if not in_frame_band:
		return false
	var hsv: Vector3 = _color_to_hsv(pixel)
	if hsv.z > ELEMENT_FRAME_VALUE_MAX:
		return false
	return hsv.y <= ELEMENT_FRAME_SATURATION_MAX

func _color_to_hsv(color: Color) -> Vector3:
	var max_channel: float = maxf(color.r, maxf(color.g, color.b))
	var min_channel: float = minf(color.r, minf(color.g, color.b))
	var chroma: float = max_channel - min_channel
	var hue: float = 0.0
	if chroma > 0.00001:
		if is_equal_approx(max_channel, color.r):
			hue = fmod((color.g - color.b) / chroma, 6.0) / 6.0
		elif is_equal_approx(max_channel, color.g):
			hue = (((color.b - color.r) / chroma) + 2.0) / 6.0
		else:
			hue = (((color.r - color.g) / chroma) + 4.0) / 6.0
		if hue < 0.0:
			hue += 1.0
	var saturation: float = 0.0 if max_channel <= 0.00001 else chroma / max_channel
	return Vector3(hue, saturation, max_channel)

static func _card_frame_path(rarity: String) -> String:
	match rarity:
		"starter":
			return CARD_FRAME_STARTER_PATH
		"common":
			return CARD_FRAME_COMMON_PATH
		"uncommon":
			return CARD_FRAME_RARE_PATH
		"rare":
			return CARD_FRAME_RARE_PATH
		"epic":
			return CARD_FRAME_EPIC_PATH
		"legendary":
			return CARD_FRAME_LEGENDARY_PATH
		_:
			return CARD_FRAME_PATH

func _ensure_summary_icon_box() -> void:
	if _summary_icon_box != null:
		return
	_summary_icon_box = VBoxContainer.new()
	_summary_icon_box.name = "IconSummary"
	_summary_icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_summary_icon_box.add_theme_constant_override("separation", 5)
	_summary_icon_box.sort_children.connect(_center_precise_summary_groups)
	details_vbox.add_child(_summary_icon_box)
	details_vbox.move_child(_summary_icon_box, desc_label.get_index() + 1)

func _ensure_role_emblem() -> void:
	if _role_emblem != null:
		return
	_role_emblem = DebossedRoleEmblem.new()
	_role_emblem.name = "DebossedRoleEmblem"
	_role_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details_panel.add_child(_role_emblem)
	details_panel.move_child(_role_emblem, 0)
	_sync_role_emblem_geometry()

func _sync_role_emblem_geometry() -> void:
	if _role_emblem == null:
		return
	_role_emblem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_role_emblem.layout_scale = _card_layout_scale()
	_role_emblem.queue_redraw()

# A soft, offset copy of the illustration beneath it seats the ragged art window
# into the parchment instead of leaving it pasted flat on top.
func _ensure_art_shadow() -> void:
	if _art_shadow != null or art_frame == null:
		return
	_art_shadow = TextureRect.new()
	_art_shadow.name = "ArtShadow"
	_art_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_shadow.expand_mode = art_rect.expand_mode
	_art_shadow.stretch_mode = art_rect.stretch_mode
	_art_shadow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art_shadow.offset_left = ART_SHADOW_OFFSET.x
	_art_shadow.offset_top = ART_SHADOW_OFFSET.y
	_art_shadow.offset_right = ART_SHADOW_OFFSET.x
	_art_shadow.offset_bottom = ART_SHADOW_OFFSET.y
	_art_shadow.self_modulate = ART_SHADOW_COLOR
	# ArtFrame is a container that refits its children, so the shadow lives in a
	# plain full-rect holder where its offset survives layout.
	var holder := Control.new()
	holder.name = "ArtShadowHolder"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_art_shadow)
	art_frame.add_child(holder)
	art_frame.move_child(holder, art_rect.get_index())

# Rarity reads from the live light in the frame's rarity gem alone; every name
# keeps the same brown ink so the nameplate stays calm.
func _apply_rarity_presentation(rarity: String) -> void:
	if _rarity_gem_glow == null:
		_rarity_gem_glow = RarityGemGlow.new()
		_rarity_gem_glow.name = "RarityGemGlow"
		add_child(_rarity_gem_glow)
	_rarity_gem_glow.set_glow(RARITY_GEM_GLOW.get(rarity, Color.TRANSPARENT) as Color, rarity)

func _refresh_role_emblem(card: Dictionary) -> void:
	_ensure_role_emblem()
	var emblem_path: String = ActionIcons.card_role_emblem_path(card)
	_role_emblem.setup(emblem_path, _card_layout_scale())
	_role_emblem.visible = _summary_icon_box != null and _summary_icon_box.visible and not emblem_path.is_empty()

func set_empower_state(offered: bool, charged: bool, raised: bool, blocked: bool, locked: bool, glyph: String, detail: String) -> void:
	if not offered and _empower_seal == null: return
	if _empower_seal == null:
		_empower_seal = HandEmpowerSeal.new()
		_empower_seal.name = "EmpowerSeal"
		add_child(_empower_seal)
		_empower_seal.pressed.connect(func() -> void:
			if not _empower_seal.locked:
				empower_toggled.emit()
		)
		_empower_seal.mouse_entered.connect(func() -> void:
			if _hand_slot() == null:
				_left_pressed = false
			empower_hover_changed.emit(true)
		)
		_empower_seal.mouse_exited.connect(func() -> void: empower_hover_changed.emit(false))
		_empower_rim = preload("res://scripts/card_empower_rim.gd").new()
		_empower_rim.name = "EmpowerRim"
		add_child(_empower_rim)
	_empower_offered = offered
	_empower_raised = raised
	_empower_charged = charged
	_position_empower_seal()
	_empower_seal.configure(charged, blocked, locked, raised, glyph, detail)
	_refresh_empower_visibility()

func _refresh_empower_visibility() -> void:
	if _empower_seal == null: return
	_empower_seal.visible = _empower_offered and (_empower_raised or _empower_charged or _hand_press_keeps_seal_visible)
	_empower_rim.visible = _empower_offered and _empower_charged

func _position_empower_seal() -> void:
	if _empower_seal == null or _time_badge == null: return
	# Mirror the watch's centre anchor; the seal itself is exactly 66 layout px.
	var diameter: float = _scaled_card_value(66.0, 66.0)
	_empower_seal.custom_minimum_size = Vector2.ONE * diameter
	_empower_seal.size = Vector2.ONE * diameter
	var watch_center: Vector2 = _time_badge.position + _time_badge.size * 0.5
	_empower_seal.position = Vector2(size.x - watch_center.x, watch_center.y) - Vector2.ONE * diameter * 0.5
	_empower_seal.pivot_offset = _empower_seal.size * 0.5
	_empower_rim.size = size
	_empower_rim.queue_redraw()

func _ensure_time_badge() -> void:
	if _time_badge != null:
		return
	_time_badge = TimeCostBadge.new()
	_time_badge.name = "TimeCostBadge"
	_time_badge.visible = false
	add_child(_time_badge)
	_position_time_badge()

func _refresh_time_badge(card: Dictionary) -> void:
	_ensure_time_badge()
	var printed_cost: int = maxi(1, int(card.get("time", 5)))
	var item_surcharge: int = int(card.get("_item_time_surcharge", 0))
	var tempo_surcharge: int = int(card.get("_tempo_time_surcharge", 0))
	var total_surcharge: int = maxi(_time_surcharge, item_surcharge + tempo_surcharge)
	var time_cost: int = printed_cost + total_surcharge
	_time_badge.visible = time_cost > 0
	var detail: String = ActionIcons.tooltip("time")
	var time_saved: int = maxi(0,int(card.get("_time_reserve_base",printed_cost)) - printed_cost)
	if time_saved > 0: detail += "\nSpends %d stored Time." % time_saved
	if int(card.get("_rite_time_discount", 0)) > 0: detail += "\nRite: −%d" % int(card["_rite_time_discount"])
	if int(card.get("_relic_time_discount", 0)) > 0: detail += "\n%s: −%d" % [str(GameData.relic_def(str(card.get("_relic_time_discount_relic", ""))).get("name", "Relic")), int(card["_relic_time_discount"])]
	if int(card.get("_quicken_discount", 0)) > 0: detail += "\nThis card costs %d less Time this turn." % int(card["_quicken_discount"])
	if tempo_surcharge > 0: detail += "\n%s: +%d" % [str(GameData.relic_def(str(card.get("_tempo_time_surcharge_relic", ""))).get("name", "Relic")), tempo_surcharge]
	if item_surcharge > 0: detail += "\n%s: +%d" % [str(GameData.relic_def(str(card.get("_item_time_surcharge_relic", ""))).get("name", "Relic")), item_surcharge]
	if total_surcharge > tempo_surcharge + item_surcharge: detail += "\nEmpower adds %d Time." % (total_surcharge - tempo_surcharge - item_surcharge)
	# A card's own cost, before anything passing lowers it. Upgrades change the card itself, so they stay plain.
	var own_cost: int = maxi(printed_cost, maxi(int(card.get("_time_discount_base", 0)), int(card.get("_time_reserve_base", 0))))
	_time_badge.setup(time_cost, detail, own_cost)
	_position_time_badge()

func _position_time_badge() -> void:
	if _time_badge == null:
		return
	var width: float = size.x if size.x > 0.0 else custom_minimum_size.x
	var badge_size: float = clampf(width * 0.198, _scaled_card_value(38.0, 22.0), _scaled_card_value(50.0, 30.0))
	_time_badge.custom_minimum_size = Vector2(badge_size, badge_size)
	_time_badge.size = Vector2(badge_size, badge_size)
	var overhang: float = clampf(width * 0.020, _scaled_card_value(3.5, 1.5), _scaled_card_value(5.0, 3.0))
	# The watch's crown and bow already rise above the card, so the case sits
	# almost level with the frame corner.
	var vertical_lift: float = badge_size * 0.03
	var edge_overhang: float = overhang * 0.5
	_time_badge.position = Vector2(-edge_overhang, -edge_overhang - vertical_lift)
	_time_badge.z_index = 12
	_position_empower_seal()

func _refresh_summary_display(card: Dictionary) -> void:
	# Frame style overrides emit theme_changed too. Compare the actual font
	# resources/revisions rather than invalidating fitted rows for frame paint.
	var inputs: Array = [card, _summary_rows, _summary_bbcode, size, custom_minimum_size,
		UiTypography.ui_scale(self), UiTypography.default_font(self), UiTypography.text_font(),
		SummaryMeasurements.font_revision(UiTypography.default_font(self)),
		SummaryMeasurements.font_revision(UiTypography.text_font()), _summary_screen_inset()]
	if inputs == _summary_display_inputs:
		return
	_summary_display_inputs = inputs.duplicate(true)
	# Reconfiguration of a pooled card returns the art loan before measuring the
	# next face. The result must not depend on which card used this widget first.
	_update_layout_metrics()
	var rows: Array = _summary_rows.duplicate(true)
	if rows.is_empty() and _summary_bbcode.is_empty():
		rows = ActionIcons.rows_for_card(card)
	if rows.is_empty():
		if _rules_text_face:
			_rules_text_face = false
			_update_layout_metrics()
		desc_label.visible = true
		var rules_text: String = _summary_bbcode if not _summary_bbcode.is_empty() else ActionIcons.card_rules_text(card)
		if InlineIconText.has_icons(rules_text):
			InlineIconText.apply_to(desc_label, rules_text)
		else:
			desc_label.text = rules_text
		_lend_art_height_to_rules(_rules_text_height(rules_text))
		if _summary_icon_box != null:
			_summary_icon_box.visible = false
			_clear_summary_layout_cache()
			_summary_layout_inputs.clear()
			_summary_active_layout = -1.0
			_clear_children(_summary_icon_box)
		return
	desc_label.visible = false
	desc_label.text = ""
	_summary_icon_box.visible = true
	var sentence_face: Dictionary = _resolved_sentence_face(rows)
	if not sentence_face.is_empty():
		if _rules_text_face:
			_rules_text_face = false
			_update_layout_metrics()
		_render_sentence_face(sentence_face)
		return
	var rules_face: bool = _rows_have_rules_text(rows)
	if rules_face != _rules_text_face:
		_rules_text_face = rules_face
		_update_layout_metrics()
	_render_summary_icon_rows(CardFaceSpec.ordered_icon_rows(card_id, CardFaceSpec.display_icon_rows(CardFaceSpec.spec_for(card_id), rows)))

# ---------------------------------------------------------------- sentence faces
# A card listed in data/card_faces.json shows its approved sentence face
# (target chip + one sentence with inline icons) instead of icon rows, as long
# as its live rows have the printed card's shape. Numbers follow the live rows:
# a modified value shows its live number in the rows' bonus/penalty ink. Any
# other change (an added rider, a changed area) falls back to the icon rows,
# which are generated from the live card and stay true.

func _resolved_sentence_face(rows: Array) -> Dictionary:
	var spec: Dictionary = CardFaceSpec.spec_for(card_id)
	if not spec.has("sentence") or UiTypography.text_font() == null or UiTypography.ui_font() == null:
		return {}
	var printed_tokens: Array = []
	var live_tokens: Array = []
	if not sentence_rows_match(card_id, rows, printed_tokens, live_tokens):
		return {}
	var face: Dictionary = spec.duplicate(true)
	var used: Dictionary = {}
	var sentence: Array = face.get("sentence", []) as Array
	for index: int in range(sentence.size()):
		var segment: Dictionary = sentence[index]
		if segment.has("pattern"):
			segment["tooltip"] = AREA_PATTERN_TOOLTIP
			continue
		if segment.has("duration"):
			var duration_index: int = _match_face_token(printed_tokens, used, "time", false, int(segment["duration"]))
			if duration_index >= 0:
				used[duration_index] = true
				_bind_face_value(segment, "time", int(segment["duration"]), printed_tokens[duration_index], live_tokens[duration_index])
			continue
		if segment.has("bind"):
			if not _bind_explicit_face_value(segment, live_tokens):
				return {}
			continue
		if not (segment.has("term") or segment.has("damage")):
			continue
		var icon_key: String = str(segment.get("term", segment.get("damage", "")))
		segment["tooltip"] = ActionIcons.tooltip(icon_key, segment.get("number"))
		segment["tone"] = "neutral"
		if segment.get("number", null) == null:
			var context_index: int = live_tokens.find_custom(func(token: Dictionary) -> bool: return token.get("icon") == icon_key and token.has("tooltip_amount"))
			if context_index >= 0:
				segment["tooltip"] = ActionIcons.token_tooltip(live_tokens[context_index], true)
			continue
		segment["display"] = str(int(segment["number"]))
		if bool(segment.get("bonus", false)):
			continue
		var match_index: int = _match_face_token(printed_tokens, used, icon_key, segment.has("damage"), int(segment["number"]))
		if match_index < 0:
			continue
		used[match_index] = true
		_bind_face_value(segment, icon_key, int(segment["number"]), printed_tokens[match_index], live_tokens[match_index])
	var chip: Variant = face.get("chip", null)
	if typeof(chip) == TYPE_DICTIONARY:
		var chip_dict: Dictionary = chip
		chip_dict["display"] = str(int(chip_dict.get("range", 0)))
		chip_dict["tooltip"] = ActionIcons.tooltip("range", chip_dict.get("range"))
		chip_dict["tone"] = "neutral"
		var range_index: int = _match_face_token(printed_tokens, used, "range", false, int(chip_dict.get("range", 0)))
		if range_index >= 0:
			_bind_face_value(chip_dict, "range", int(chip_dict.get("range", 0)), printed_tokens[range_index], live_tokens[range_index])
	return face

static func _bind_explicit_face_value(segment: Dictionary, live_tokens: Array) -> bool:
	var key: String = segment["bind"]
	for token: Dictionary in live_tokens:
		var values: Dictionary = token.get("face_values", {})
		if not values.has(key):
			continue
		var number: int = int(values[key])
		segment["display"] = str(number).replace("-", "−")
		segment["tone"] = str(token.get("tone", "neutral"))
		if segment.has("damage"):
			segment["tooltip"] = ActionIcons.token_tooltip(token, true)
		return true
	return false

func _bind_face_value(target: Dictionary, icon_key: String, printed_number: int, printed: Dictionary, live: Dictionary) -> void:
	var contextual_damage: bool = live.has("damage_target_tooltip")
	if contextual_damage:
		var face_token: Dictionary = live.duplicate()
		face_token["icon"] = icon_key
		target["tooltip"] = ActionIcons.token_tooltip(face_token, true)
	if typeof(live.get("value", null)) not in [TYPE_INT, TYPE_FLOAT]:
		return
	var delta: int = int(live["value"]) - int(printed["value"])
	target["display"] = str(printed_number + delta).replace("-", "−")
	target["tone"] = str(live.get("tone", "neutral"))
	if contextual_damage:
		return
	if str(live.get("icon", "")) == icon_key:
		target["tooltip"] = ActionIcons.token_tooltip(live, true)
	else:
		var base: String = ActionIcons.tooltip(icon_key, printed_number + delta)
		target["tooltip"] = ActionIcons.token_tooltip({"tooltip": base, "modifiers": live.get("modifiers", [])})

static func sentence_rows_match(id: String, rows: Array, printed_tokens: Array = [], live_tokens: Array = []) -> bool:
	return _face_rows_shape(rows, live_tokens) == _face_rows_shape(_printed_rows_for_face(id), printed_tokens)

static func _printed_rows_for_face(card_id: String) -> Array:
	var source: Variant = GameData.cards().get(card_id, {})
	var key: Array = [card_id, hash(source)]
	if not _printed_face_rows.has(key):
		if _printed_face_rows.size() >= 64:
			_printed_face_rows.clear()
		_printed_face_rows[key] = ActionIcons.rows_for_card(GameData.card_def(card_id))
	return _printed_face_rows[key]

## The rows' structure with numbers left out; fills `tokens` with the
## dictionary tokens in order, so equal shapes align token for token.
static func _face_rows_shape(rows: Array, tokens: Array) -> Array:
	if _numeric_value_text == null:
		_numeric_value_text = RegEx.create_from_string("^[+\\-\u2212]?\\d+$")
	var shape: Array = []
	for row_var: Variant in rows:
		if typeof(row_var) != TYPE_ARRAY:
			continue
		var row_shape: Array = []
		for token_var: Variant in row_var as Array:
			if typeof(token_var) != TYPE_DICTIONARY:
				continue
			var token: Dictionary = token_var
			tokens.append(token)
			var value: Variant = token.get("value", null)
			var value_shape: Variant = null
			var numeric_caption: bool = bool(token.get("face_numeric_caption", false))
			if not numeric_caption and typeof(value) == TYPE_STRING and _numeric_value_text.search(str(value)) == null:
				value_shape = value
			row_shape.append([str(token.get("kind", "")), str(token.get("icon", "")), str(token.get("field", "")),
				str(token.get("surface", "")), str(token.get("prefix", "")), "" if numeric_caption else str(token.get("suffix", "")),
				str(token.get("keyword_segment", "")), str(token.get("state_condition", "")),
				str(token.get("pattern", "")), bool(token.get("show_origin", false)), value_shape,
				(token.get("face_values", {}) as Dictionary).keys()])
		shape.append(row_shape)
	return shape

## The printed token a face number stands for: damage numbers match the card's
## damage fields (Burst included), other terms their own icon.
static func _match_face_token(tokens: Array, used: Dictionary, icon_key: String, damage: bool, number: int) -> int:
	for index: int in range(tokens.size()):
		if used.has(index):
			continue
		var token: Dictionary = tokens[index]
		var value: Variant = token.get("value", null)
		if damage and token.has("damage_target_tooltip") and value is String and value == "+%d" % number:
			return index
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or int(value) != number:
			continue
		var damage_field: bool = str(token.get("field", "")) == "damage"
		if (damage or icon_key == "burst") and damage_field:
			return index
		if icon_key == "health" and token.get("field") == "health":
			return index
		if not damage and str(token.get("icon", "")) == icon_key and not damage_field:
			return index
	return -1

func _sentence_face_metrics() -> Dictionary:
	var floor_size: int = _rules_text_font_size()
	var sizes: Array = []
	for text_size: int in range(maxi(floor_size, UiTypography.scaled_size(self, floor_size)), floor_size - 1, -1):
		sizes.append(text_size)
	var extra_art_relief: float = _scaled_card_value(float(CardFaceSpec.spec_for(card_id).get("extra_art_relief", 0.0)))
	return {
		"text_font": UiTypography.text_font(),
		"ui_font": UiTypography.ui_font(),
		"text_sizes": sizes,
		"chip_size": UiTypography.scaled_size(self, _scaled_card_font_size(UiTypography.SIZE_CAPTION, 9)),
		"scale": _card_layout_scale(),
		"rows_top": _summary_rows_top(),
		"details_height": details_panel.custom_minimum_size.y,
		"max_relief": _available_art_relief(extra_art_relief),
	}

## Card y of the rows box before any art lend: the margins and separations
## _apply_scaled_node_metrics sets above it.
func _summary_rows_top() -> float:
	var art_bleed: float = float(_scaled_card_int(2, 1) + _scaled_card_int(1, 1))
	return float(_scaled_card_int(14, 5) + 2 * _scaled_card_int(7, 2) + _scaled_card_int(3, 1)) + _scaled_card_value(40.0, 22.0) + art_frame.custom_minimum_size.y - art_bleed

func _sentence_face_style(face: Dictionary) -> Dictionary:
	var tones: Dictionary = {}
	var tooltips: Dictionary = {}
	var sentence: Array = face.get("sentence", []) as Array
	for index: int in range(sentence.size()):
		var segment: Dictionary = sentence[index]
		if segment.has("tooltip"):
			tooltips[index] = str(segment["tooltip"])
		if segment.has("tone"):
			tones[index] = _token_value_color(segment)
	var chip: Dictionary = face.get("chip", {}) if typeof(face.get("chip", null)) == TYPE_DICTIONARY else {}
	var style: Dictionary = {
		"text_font": UiTypography.text_font(), "ui_font": UiTypography.ui_font(), "scale": _card_layout_scale(),
		"ink": RULES_TEXT_COLOR, "title_ink": UiPalette.CARD_TITLE_INK,
		"number_ink": _token_value_color({}), "number_outline": _token_outline_color(false), "number_outline_size": 3,
		"tones": tones, "tooltips": tooltips, "pattern_tooltip": AREA_PATTERN_TOOLTIP,
		"chip_tooltip": str(chip.get("tooltip", "")),
	}
	if str(chip.get("tone", "neutral")) in ["bonus", "penalty"]:
		style["chip_tone"] = _token_value_color(chip)
	return style

func _render_sentence_face(face: Dictionary) -> void:
	var started: int = Time.get_ticks_usec() if _layout_probe_enabled else 0
	# The icon-row fitter's caches describe other trees; a later row face rebuilds.
	_clear_summary_layout_cache()
	_summary_layout_inputs.clear()
	_summary_active_layout = -1.0
	_summary_fit_inset = _summary_screen_inset()
	var face_plan: Dictionary = CardFaceLayout.plan(face, _sentence_face_metrics())
	for child: Node in _summary_icon_box.get_children():
		if child != _sentence_face:
			_summary_icon_box.remove_child(child)
			child.queue_free()
	if _sentence_face == null or not is_instance_valid(_sentence_face) or _sentence_face.get_parent() != _summary_icon_box:
		_sentence_face = CardFaceSentenceView.new()
		_summary_icon_box.add_child(_sentence_face)
	_sentence_face.call("apply", face_plan, _sentence_face_style(face))
	var lend: float = float(face_plan.get("lend", 0.0))
	_remember_summary_layout(art_frame.custom_minimum_size.y - lend, details_panel.custom_minimum_size.y + lend)
	_record_layout_probe("sentence_face", started)

## The current sentence face's plan (empty for icon-row faces); for checks.
func sentence_face_plan() -> Dictionary:
	if _sentence_face != null and is_instance_valid(_sentence_face) and _sentence_face.get_parent() == _summary_icon_box:
		return _sentence_face.call("plan")
	return {}

func _render_summary_icon_rows(rows: Array) -> void:
	var started: int = Time.get_ticks_usec() if _layout_probe_enabled else 0
	_rebuild_summary_icon_rows(rows)
	_record_layout_probe("summary_rows", started)

func _rebuild_summary_icon_rows(rows: Array) -> void:
	if _summary_icon_box == null:
		return
	# Reset metrics above returned the previous art loan. Cache that loan with
	# the fitted tree, so returning to a hand scale restores the same geometry.
	var layout_inputs: Array = [rows, size, custom_minimum_size, UiTypography.ui_scale(self),
		UiTypography.default_font(self), UiTypography.text_font(),
		SummaryMeasurements.font_revision(UiTypography.default_font(self)),
		SummaryMeasurements.font_revision(UiTypography.text_font()),
		art_frame.custom_minimum_size, details_panel.custom_minimum_size]
	var inset: float = _summary_screen_inset()
	# The old path detached and immediately reattached these very same children
	# on an exact hit. Restore the art loan reset by _update_layout_metrics without
	# another subtree exit/entry (and its inherited theme/layout notifications).
	if _retain_hand_refresh_work and layout_inputs == _summary_layout_inputs and _summary_active_layout == inset:
		_remember_summary_layout(_summary_active_art_height, _summary_active_details_height)
		return
	if layout_inputs != _summary_layout_inputs:
		_clear_summary_layout_cache()
		_summary_layout_inputs = layout_inputs.duplicate(true)
		_summary_active_layout = -1.0
	if _summary_active_layout >= 0.0:
		if _summary_layout_cache.size() >= SUMMARY_LAYOUT_CACHE_CAPACITY:
			var oldest: Variant = _summary_layout_cache.keys()[0]
			for child: Node in _summary_layout_cache[oldest]["children"]:
				child.free()
			_summary_layout_cache.erase(oldest)
		var children: Array[Node] = _summary_icon_box.get_children()
		for child: Node in children:
			_summary_icon_box.remove_child(child)
		_summary_layout_cache[_summary_active_layout] = {"children": children,
			"art_height": _summary_active_art_height, "details_height": _summary_active_details_height}
	else:
		_clear_children(_summary_icon_box)
	_summary_fit_inset = inset
	_summary_active_layout = inset
	if _summary_layout_cache.has(inset):
		var cached: Dictionary = _summary_layout_cache[inset]
		_summary_layout_cache.erase(inset)
		for child: Node in cached["children"]:
			_summary_icon_box.add_child(child)
		_remember_summary_layout(float(cached["art_height"]), float(cached["details_height"]))
		return
	var row_groups: Array = []
	var rendered_rows: Array = []
	for row_var: Variant in rows:
		if typeof(row_var) != TYPE_ARRAY:
			continue
		var segments: Array = []
		for segment: Array in _summary_token_segments(row_var as Array):
			if not segment.is_empty():
				segments.append(segment)
				rendered_rows.append(segment)
		if not segments.is_empty():
			row_groups.append({
				"segments": segments
			})
	if rendered_rows.is_empty():
		_remember_summary_layout(art_frame.custom_minimum_size.y, details_panel.custom_minimum_size.y)
		return
	var metrics: Dictionary = _summary_layout_metrics(rendered_rows, row_groups)
	var icon_size: float = float(metrics.get("icon_size", _summary_icon_size()))
	var label_size: int = int(metrics.get("label_size", 15))
	var row_gap: int = int(metrics.get("row_gap", 6))
	_lend_art_height_to_rules(_summary_height_estimate(rendered_rows, icon_size, label_size, row_gap, row_groups) + _scaled_card_value(SUMMARY_VERTICAL_PADDING, 4.0))
	for group_var: Variant in row_groups:
		if typeof(group_var) != TYPE_DICTIONARY:
			continue
		var group: Dictionary = group_var
		var segments: Array = group.get("segments", [])
		_add_summary_action_group(_summary_icon_box, segments, icon_size, label_size, row_gap)
	if _summary_icon_box.has_meta("summary_wrapped"):
		_lend_art_height_to_rules(_summary_icon_box.get_minimum_size().y + _scaled_card_value(SUMMARY_VERTICAL_PADDING, 4.0))
		_summary_icon_box.remove_meta("summary_wrapped")
	_remember_summary_layout(art_frame.custom_minimum_size.y, details_panel.custom_minimum_size.y)

func _remember_summary_layout(art_height: float, details_height: float) -> void:
	_summary_active_art_height = art_height
	_summary_active_details_height = details_height
	art_frame.custom_minimum_size.y = art_height
	details_panel.custom_minimum_size.y = details_height
	desc_label.custom_minimum_size.y = details_height
	_summary_icon_box.custom_minimum_size.y = details_height

func _clear_summary_layout_cache() -> void:
	for cached: Dictionary in _summary_layout_cache.values():
		for child: Node in cached["children"]:
			child.free()
	_summary_layout_cache.clear()

func _add_summary_action_group(parent: Node, segments: Array, icon_size: float, label_size: int, row_gap: int) -> void:
	if segments.is_empty():
		return
	if segments.size() == 1 and typeof(segments[0]) == TYPE_ARRAY:
		_add_summary_segment(parent, segments[0] as Array, icon_size, label_size, row_gap)
		return
	var inner := VBoxContainer.new()
	inner.name = "SummaryActionGroup"
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	inner.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_theme_constant_override("separation", maxi(0, row_gap - 4))
	inner.set_meta("summary_action_group", true)
	parent.add_child(inner)
	for segment_index: int in range(segments.size()):
		var segment_var: Variant = segments[segment_index]
		if typeof(segment_var) == TYPE_ARRAY:
			_add_summary_segment(inner, segment_var as Array, icon_size, label_size, maxi(1, row_gap - 1), false, segment_index > 0)

func _add_summary_segment(parent: Node, segment: Array, icon_size: float, label_size: int, row_gap: int, conditional: bool = false, continuation: bool = false) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_horizontal = Control.SIZE_SHRINK_END if continuation else Control.SIZE_SHRINK_CENTER
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", row_gap)
	row.set_meta("summary_action_continuation", continuation)
	if continuation:
		var continuation_label := Label.new()
		continuation_label.text = "↳"
		continuation_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		continuation_label.tooltip_text = "Continues the action above."
		continuation_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UiTypography.set_label_size(continuation_label, maxi(_summary_min_label_size(), label_size - 2))
		continuation_label.add_theme_color_override("font_color", Color("8b5d35"))
		continuation_label.add_theme_color_override("font_outline_color", Color("f8f1dd"))
		continuation_label.add_theme_constant_override("outline_size", 1)
		continuation_label.set_meta("summary_continuation_glyph", true)
		row.add_child(continuation_label)
	for token_var: Variant in segment:
		if typeof(token_var) != TYPE_DICTIONARY:
			continue
		_add_token_to_summary_row(row, token_var as Dictionary, icon_size, label_size, conditional)
	if row.get_child_count() > 0:
		_fit_summary_segment(parent, row)
	else:
		row.free()

# Keep the established fitter and every already-fitting face unchanged. Only
# its overflowing fallback rows tighten, then wrap whole existing item nodes.
# The fit belongs to this face's actual screen scale, including its hand pose.
func _fit_summary_segment(parent: Node, row: HBoxContainer) -> void:
	# Containers resolve their child minima only after entering the tree.
	parent.add_child(row)
	# BoxContainer centres on whole local pixels; round the inset upward so
	# snapping cannot consume part of the required two screen pixels.
	var width_limit: float = _summary_parchment_width() - 2.0 * _summary_screen_inset()
	var gap: int = row.get_theme_constant("separation")
	var row_width: float = row.get_combined_minimum_size().x
	if row_width <= width_limit:
		return
	# A continuation cue belongs to the next item. Preserve their authored gap
	# inside an indivisible unit; only gaps BETWEEN units may tighten.
	if row.get_child_count() >= 2 and row.get_child(0).has_meta("summary_continuation_glyph"):
		var glyph: Control = row.get_child(0)
		var item: Control = row.get_child(1)
		var unit := HBoxContainer.new()
		unit.name = "SummaryContinuationItem"
		unit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		unit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		unit.add_theme_constant_override("separation", gap)
		unit.custom_minimum_size = Vector2(glyph.get_combined_minimum_size().x + float(gap) + item.get_combined_minimum_size().x, maxf(glyph.get_combined_minimum_size().y, item.get_combined_minimum_size().y))
		unit.set_meta("summary_continuation_unit", true)
		row.add_child(unit)
		glyph.reparent(unit, false)
		item.reparent(unit, false)
		row.move_child(unit, 0)
	if row_width > width_limit and gap < SUMMARY_MIN_ITEM_GAP:
		# Legacy continuation rows can start below the new fitting floor. Keep
		# those unchanged when they fit; repaired rows use at least four pixels.
		row_width += float((SUMMARY_MIN_ITEM_GAP - gap) * (row.get_child_count() - 1))
		gap = SUMMARY_MIN_ITEM_GAP
		row.add_theme_constant_override("separation", gap)
	while row_width > width_limit and gap > SUMMARY_MIN_ITEM_GAP:
		gap -= 1
		# Theme invalidation is deferred; account for the gap change directly
		# rather than querying BoxContainer's stale cached minimum in this loop.
		row_width -= float(row.get_child_count() - 1)
		row.add_theme_constant_override("separation", gap)
	if row_width <= width_limit or row.get_child_count() < 2:
		# A 171px atomic caption fits the actual 171.43px budget at deck scale,
		# although integer container centering leaves one edge short. Centre that
		# indivisible unit geometrically, preserving its glyph, text and spacing.
		if row_width > width_limit and row_width <= _summary_unrounded_width():
			_mark_summary_precise_center(row)
		return
	# Fill the first line in source order; keep each icon/value/condition item
	# intact. This adds no continuation wording or glyphs to the authored row.
	var items: Array[Node] = row.get_children()
	var first_width: float = 0.0
	var split: int = 0
	for item: Control in items:
		var next_width: float = first_width + (float(gap) if split > 0 else 0.0) + ceilf(item.get_combined_minimum_size().x)
		if split > 0 and next_width > width_limit:
			break
		first_width = next_width
		split += 1
	if split == items.size():
		return
	var second := HBoxContainer.new()
	second.mouse_filter = Control.MOUSE_FILTER_IGNORE
	second.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	second.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	second.alignment = BoxContainer.ALIGNMENT_CENTER
	second.add_theme_constant_override("separation", gap)
	second.set_meta("summary_action_continuation", false)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(second)
	for index: int in range(split, items.size()):
		items[index].reparent(second)
	_summary_icon_box.set_meta("summary_wrapped", true)
	for line: HBoxContainer in [row, second]:
		if line.get_combined_minimum_size().x > width_limit and line.get_combined_minimum_size().x <= _summary_unrounded_width():
			_mark_summary_precise_center(line)

func _summary_screen_inset() -> float:
	var screen_scale: float = get_global_transform_with_canvas().get_scale().abs().x if is_inside_tree() else 1.0
	return ceilf(SUMMARY_EDGE_INSET_PX / maxf(screen_scale, SUMMARY_TRANSFORM_EPSILON))

func _summary_unrounded_width() -> float:
	var screen_scale: float = get_global_transform_with_canvas().get_scale().abs().x
	return _summary_parchment_width() - 2.0 * SUMMARY_EDGE_INSET_PX / maxf(screen_scale, SUMMARY_TRANSFORM_EPSILON)

func _refit_summary_for_scale() -> void:
	_summary_scale_refit_queued = false
	if is_node_ready() and not card_id.is_empty() and not is_equal_approx(_summary_fit_inset, _summary_screen_inset()):
		_refresh_summary_display(_display_card_def())

func _mark_summary_precise_center(row: HBoxContainer) -> void:
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var group: Control = row
	while group.get_parent() != _summary_icon_box:
		group = group.get_parent() as Control
	group.set_meta("summary_precise_center", true)
	if group is Container and not group.sort_children.is_connected(_center_precise_summary_groups):
		group.sort_children.connect(_center_precise_summary_groups)

func _center_precise_summary_groups() -> void:
	for group: Control in _summary_icon_box.get_children():
		if not group.has_meta("summary_precise_center"): continue
		group.position.x = (_summary_icon_box.size.x - group.size.x) * 0.5
		if group.has_meta("summary_action_group"):
			for row: Control in group.get_children():
				if row.size_flags_horizontal == Control.SIZE_SHRINK_CENTER:
					row.position.x = (group.size.x - row.size.x) * 0.5

func _add_token_to_summary_row(row: HBoxContainer, token: Dictionary, icon_size: float, label_size: int, conditional: bool = false) -> void:
	if str(token.get("kind", "")) == "surface_condition":
		_add_summary_condition(row, token, icon_size, label_size)
		return
	var icon_key: String = str(token.get("icon", ""))
	var term: String = str(token.get("card_term", ""))
	if term.is_empty(): term = str(token.get("glossary_key", icon_key))
	var tooltip_route: Dictionary = {"term": term, "icon": icon_key}
	var tooltip: String = ActionIcons.token_tooltip(token)
	if not str(token.get("diagram_tooltip", "")).is_empty():
		var modifier_start: int = tooltip.find("\nModified by:\n")
		tooltip = str(token["diagram_tooltip"]) + (tooltip.substr(modifier_start) if modifier_start >= 0 else "")
	if str(token.get("kind", "")) == "aoe_pattern":
		if tooltip.is_empty(): tooltip = AREA_PATTERN_TOOLTIP
		var pattern_view := AoePatternView.new()
		pattern_view.setup(token.get("pattern", []), bool(token.get("show_origin", false)), tooltip, _aoe_pattern_scale(icon_size))
		pattern_view.set_meta("tooltip_loop_route", tooltip_route)
		row.add_child(pattern_view)
		return
	if str(token.get("kind", "")) == "rules_text":
		row.add_child(_summary_rules_label(ActionIcons.token_value_text(token)))
		return
	if str(token.get("kind", "")) == "text":
		var text_label := _summary_value_label(ActionIcons.token_value_text(token), tooltip, label_size, token, conditional)
		text_label.set_meta("tooltip_loop_route", tooltip_route)
		row.add_child(text_label)
		return
	var layout: Dictionary = _summary_token_layout(token, icon_size, label_size)
	var token_group := Control.new()
	token_group.name = "SummaryToken_%s" % str(token.get("icon", "value"))
	token_group.custom_minimum_size = layout.get("size", Vector2(icon_size, icon_size))
	token_group.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	token_group.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	token_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	token_group.tooltip_text = tooltip
	token_group.set_meta("tooltip_loop_route", tooltip_route)
	token_group.set_meta("summary_token", true)
	row.add_child(token_group)
	var icon := TextureRect.new()
	icon.custom_minimum_size = layout.get("icon_size", _summary_icon_box_size(token, icon_size))
	icon.size = icon.custom_minimum_size
	icon.texture = ActionIcons.icon_texture(str(token.get("icon", "")))
	icon.expand_mode = 1
	icon.stretch_mode = 5
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.tooltip_text = tooltip
	token_group.add_child(icon)
	var value_text: String = ActionIcons.token_value_text(token)
	if not value_text.is_empty():
		var label := _summary_value_label(value_text, tooltip, label_size, token, conditional)
		label.position = layout.get("value_position", Vector2.ZERO)
		label.custom_minimum_size = layout.get("value_size", Vector2.ZERO)
		label.size = label.custom_minimum_size
		label.set_meta("summary_value_suffix", true)
		token_group.add_child(label)
	if ActionIcons.token_is_modified(token):
		_add_token_modifier_marker(token_group, tooltip, label_size, conditional, layout)

func _add_summary_condition(row: HBoxContainer, token: Dictionary, icon_size: float, label_size: int) -> void:
	# Focused cards explain conditions in the side stack. Keep the entire
	# condition group inert so the icon cannot inherit a group popup.
	var group := HBoxContainer.new()
	group.name = "SurfaceCondition"
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_theme_constant_override("separation", 3)
	var prefix: String = str(token.get("prefix", "if"))
	if not prefix.is_empty():
		group.add_child(_summary_value_label(prefix, "", label_size, token))
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = ActionIcons.icon_texture(str(token.get("icon", "surface")))
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(icon)
	group.add_child(_summary_value_label(str(token.get("suffix", ":")), "", label_size, token))
	row.add_child(group)

func _summary_value_label(value_text: String, tooltip: String, label_size: int, token: Dictionary, conditional: bool = false) -> Label:
	var label := Label.new()
	label.text = value_text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.tooltip_text = tooltip
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiTypography.set_label_size(label, label_size)
	label.add_theme_color_override("font_color", _token_value_color(token, conditional))
	label.add_theme_color_override("font_outline_color", _token_outline_color(conditional))
	label.add_theme_color_override("font_shadow_color", Color("24160f"))
	label.add_theme_constant_override("outline_size", 2 if conditional else 3)
	label.add_theme_constant_override("shadow_outline_size", 2)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 0)
	return label

# Rules text under a Rite's keyword row: the card's text font and size, wrapped
# inside the same parchment inset the plain description used.
func _summary_rules_label(text: String) -> Control:
	if InlineIconText.has_icons(text):
		var rich := RichTextLabel.new()
		rich.name = "SummaryRulesText"
		rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rich.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rich.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rich.custom_minimum_size = Vector2(_rules_text_width(), 0.0)
		rich.fit_content = true
		rich.scroll_active = false
		rich.add_theme_font_override("normal_font", UiTypography.text_font())
		UiTypography.set_rich_text_size(rich, _rules_text_font_size())
		rich.add_theme_color_override("default_color", RULES_TEXT_COLOR)
		rich.set_meta("summary_rules_text", true)
		InlineIconText.apply_to(rich, text)
		return rich
	var label := Label.new()
	label.name = "SummaryRulesText"
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(_rules_text_width(), 0.0)
	var text_font: Font = UiTypography.text_font()
	if text_font != null:
		label.add_theme_font_override("font", text_font)
	UiTypography.set_label_size(label, _rules_text_font_size())
	# RichTextLabel line rhythm (no extra Label line spacing), as before.
	label.add_theme_constant_override("line_spacing", 0)
	label.add_theme_color_override("font_color", RULES_TEXT_COLOR)
	label.set_meta("summary_rules_text", true)
	return label

func _rules_text_font_size() -> int:
	var width: float = size.x if size.x > 0.0 else custom_minimum_size.x
	return _scaled_card_font_size(14 if width <= COMPACT_CARD_WIDTH else 16, 9)

func _rules_text_width() -> float:
	# Local widget units, the description's established inset (162 of 250):
	# the frame border plus the parchment's shaded rim on both sides.
	var width: float = size.x if size.x > 0.0 else custom_minimum_size.x
	if width <= 0.0:
		width = BASE_CARD_SIZE.x
	return maxf(_scaled_card_value(60.0, 30.0), width - 2.0 * _scaled_card_value(CARD_FRAME_MARGIN + RULES_TEXT_INSET, 16.0))

func _rules_text_height(text: String) -> float:
	text = InlineIconText.plain_text(text)
	var font: Font = UiTypography.text_font()
	var font_size: int = UiTypography.scaled_size(self, _rules_text_font_size())
	if font == null:
		return float(font_size) * 1.3 * ceilf(float(text.length()) * float(font_size) * 0.5 / maxf(1.0, _rules_text_width()))
	return SummaryMeasurements.multiline_height(font, font_size, text, _rules_text_width())

func _add_token_modifier_marker(token_group: Control, tooltip: String, label_size: int, conditional: bool, layout: Dictionary) -> void:
	var marker := Label.new()
	marker.text = "+"
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.tooltip_text = tooltip
	marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiTypography.set_label_size(marker, maxi(_summary_min_label_size(), label_size - 1))
	marker.add_theme_color_override("font_color", Color(DAMAGE_BONUS_COLOR))
	marker.add_theme_color_override("font_outline_color", _token_outline_color(conditional))
	marker.add_theme_constant_override("outline_size", 2)
	marker.position = layout.get("marker_position", Vector2.ZERO)
	marker.custom_minimum_size = layout.get("marker_size", Vector2.ZERO)
	marker.size = marker.custom_minimum_size
	marker.set_meta("summary_modifier_marker", true)
	token_group.add_child(marker)

func _summary_icon_size() -> float:
	var width: float = _card_visual_width()
	return _scaled_card_value(24.0 if width <= COMPACT_CARD_WIDTH else 28.0, 11.0)

func _aoe_pattern_scale(icon_size: float) -> float:
	var width: float = _card_visual_width()
	if width <= COMPACT_CARD_WIDTH:
		return clampf(icon_size / 40.0, 0.42, 0.78)
	return clampf(icon_size / 30.0, 0.52, 1.0)

func _summary_layout_metrics(rendered_rows: Array, row_groups: Array = []) -> Dictionary:
	var width: float = _card_visual_width()
	var compact: bool = width <= COMPACT_CARD_WIDTH
	var details_height: float = details_panel.custom_minimum_size.y if details_panel.custom_minimum_size.y > 0.0 else desc_label.custom_minimum_size.y
	# Spend the existing art allowance before reducing summary icons. Rules and
	# numeric type keep the context's rules size even when a row cannot fit.
	var available_height: float = maxf(_scaled_card_value(56.0, 28.0), details_height + _available_art_relief() - _scaled_card_value(SUMMARY_VERTICAL_PADDING, 4.0))
	var available_width: float = _summary_parchment_width() - 2.0 * _summary_screen_inset()
	# Sparse cards earn bold, scan-level icons; dense cards still step down to fit.
	var base_candidates: Array = [42.0, 40.0, 38.0, 36.0, 34.0, 32.0, 30.0, 28.0, 26.0, 24.0, 22.0, 20.0, 18.0, 16.0] if compact else [46.0, 44.0, 42.0, 40.0, 38.0, 36.0, 34.0, 32.0, 30.0, 28.0, 26.0, 24.0, 22.0, 20.0]
	var icon_candidates: Array = []
	# A rules-text face (Rite) keeps its keyword row modest and the same on
	# every Rite: the text below is the card's content, not the row.
	var rules_text_face: bool = _rows_have_rules_text(rendered_rows)
	for candidate_var: Variant in base_candidates:
		if rules_text_face and float(candidate_var) > RULES_FACE_MAX_ICON and not icon_candidates.is_empty():
			continue
		icon_candidates.append(_scaled_card_value(minf(float(candidate_var), RULES_FACE_MAX_ICON) if rules_text_face else float(candidate_var), 10.0))
	var row_count: int = maxi(1, rendered_rows.size())
	var minimum_label_size: int = _summary_min_label_size()
	# First keep every row clear of the parchment's shaded rim beside the frame;
	# only a row that cannot fit that way may use the full width to the border.
	var comfortable_width: float = minf(available_width, _summary_parchment_width() - 2.0 * _scaled_card_value(SUMMARY_COMFORT_INSET, 2.0))
	for width_limit: float in [comfortable_width, available_width]:
		for candidate_var: Variant in icon_candidates:
			var icon_size: float = float(candidate_var)
			var label_size: int = maxi(minimum_label_size, int(round(icon_size * SUMMARY_VALUE_TO_ICON_RATIO)))
			var row_gap: int = _summary_row_gap(icon_size, row_count)
			if _summary_height_estimate(rendered_rows, icon_size, label_size, row_gap, row_groups) <= available_height and _summary_width_estimate(rendered_rows, icon_size, label_size, row_gap, row_groups) <= width_limit:
				return {
					"icon_size": icon_size,
					"label_size": label_size,
					"row_gap": row_gap
				}
	var fallback_icon: float = float(icon_candidates[icon_candidates.size() - 1])
	return {
		"icon_size": fallback_icon,
		"label_size": maxi(minimum_label_size, int(round(fallback_icon * SUMMARY_VALUE_TO_ICON_RATIO))),
		"row_gap": _summary_row_gap(fallback_icon, row_count)
	}

func _rows_have_rules_text(rendered_rows: Array) -> bool:
	for segment_var: Variant in rendered_rows:
		if typeof(segment_var) != TYPE_ARRAY:
			continue
		for token_var: Variant in segment_var as Array:
			if typeof(token_var) == TYPE_DICTIONARY and str((token_var as Dictionary).get("kind", "")) == "rules_text":
				return true
	return false

func _summary_row_gap(icon_size: float, row_count: int) -> int:
	var base_gap: int = 4 if icon_size <= _scaled_card_value(22.0, 10.0) else 5 if icon_size <= _scaled_card_value(26.0, 12.0) else 6
	var gap: int = _scaled_card_int(base_gap, 1)
	if row_count >= 3:
		gap -= 1
	if row_count >= 4:
		gap -= 1
	return maxi(1, gap)

func _summary_min_label_size() -> int:
	return _rules_text_font_size()

func _available_art_relief(extra_art_relief: float = 0.0) -> float:
	var width: float = size.x if size.x > 0.0 else custom_minimum_size.x
	var minimum: float = _scaled_card_value(68.0 if width <= COMPACT_CARD_WIDTH else ART_MIN_HEIGHT, 36.0)
	return maxf(0.0, art_frame.custom_minimum_size.y - maxf(0.0, minimum - extra_art_relief))

func _lend_art_height_to_rules(required_height: float) -> void:
	var relief: float = minf(_available_art_relief(), maxf(0.0, required_height - details_panel.custom_minimum_size.y))
	if relief <= 0.0:
		return
	art_frame.custom_minimum_size.y -= relief
	details_panel.custom_minimum_size.y += relief
	desc_label.custom_minimum_size.y = details_panel.custom_minimum_size.y
	_summary_icon_box.custom_minimum_size.y = details_panel.custom_minimum_size.y

func _summary_available_width() -> float:
	# The frame occupies both edges. Keep glyphs and their outline on parchment.
	return _summary_parchment_width()

func _summary_parchment_width() -> float:
	# The same frame-border limit in this widget's own (unscaled) layout units.
	var width: float = size.x if size.x > 0.0 else custom_minimum_size.x
	if width <= 0.0:
		width = BASE_CARD_SIZE.x
	return maxf(_scaled_card_value(52.0, 28.0), width - 2.0 * _scaled_card_value(CARD_FRAME_MARGIN, 14.0) - 6.0)

func _summary_height_estimate(rendered_rows: Array, icon_size: float, label_size: int, row_gap: int, row_groups: Array = []) -> float:
	var label_height: float = _summary_text_height(label_size)
	var total_height: float = 0.0
	for segment_var: Variant in rendered_rows:
		var row_height: float = maxf(icon_size, label_height)
		if typeof(segment_var) == TYPE_ARRAY:
			for token_var: Variant in segment_var as Array:
				if typeof(token_var) != TYPE_DICTIONARY:
					continue
				var token: Dictionary = token_var
				if str(token.get("kind", "")) == "aoe_pattern":
					row_height = maxf(row_height, _summary_pattern_size(token, icon_size).y)
					continue
				if str(token.get("kind", "")) == "rules_text":
					row_height = _rules_text_height(ActionIcons.token_value_text(token))
					continue
				row_height = maxf(row_height, (_summary_token_layout(token, icon_size, label_size).get("size", Vector2.ZERO) as Vector2).y)
		total_height += row_height
	var group_chrome_height: float = 0.0
	for group_var: Variant in row_groups:
		if typeof(group_var) != TYPE_DICTIONARY:
			continue
		var segments: Array = (group_var as Dictionary).get("segments", []) as Array
		if segments.size() <= 1:
			continue
		var condition: Dictionary = (group_var as Dictionary).get("condition", {}) as Dictionary
		group_chrome_height += _summary_action_group_chrome_size(not str(condition.get("element", "")).is_empty()).y
	return total_height + float(maxi(0, rendered_rows.size() - 1) * row_gap) + group_chrome_height

func _summary_width_estimate(rendered_rows: Array, icon_size: float, label_size: int, row_gap: int, row_groups: Array = []) -> float:
	var widest: float = 0.0
	for segment_var: Variant in rendered_rows:
		if typeof(segment_var) != TYPE_ARRAY:
			continue
		widest = maxf(widest, _summary_segment_width_estimate(segment_var as Array, icon_size, label_size, row_gap))
	for group_var: Variant in row_groups:
		if typeof(group_var) != TYPE_DICTIONARY:
			continue
		var group: Dictionary = group_var as Dictionary
		var segments: Array = group.get("segments", []) as Array
		if segments.size() <= 1:
			continue
		var condition: Dictionary = group.get("condition", {}) as Dictionary
		widest = maxf(widest, _summary_action_group_width_estimate(segments, icon_size, label_size, row_gap, not str(condition.get("element", "")).is_empty()))
	return widest

func _summary_action_group_width_estimate(segments: Array, icon_size: float, label_size: int, row_gap: int, conditional: bool = false) -> float:
	var widest_content: float = 0.0
	var continuation_label_size: int = maxi(_summary_min_label_size(), label_size - 2)
	var continuation_gap: int = maxi(1, row_gap - 1)
	for segment_index: int in range(segments.size()):
		var segment_var: Variant = segments[segment_index]
		if typeof(segment_var) != TYPE_ARRAY:
			continue
		var segment_width: float = _summary_segment_width_estimate(segment_var as Array, icon_size, label_size, continuation_gap)
		if segment_index > 0:
			segment_width += _summary_text_width("↳", continuation_label_size) + float(continuation_gap)
		widest_content = maxf(widest_content, segment_width)
	return widest_content + _summary_action_group_chrome_size(conditional).x

func _summary_action_group_chrome_size(conditional: bool) -> Vector2:
	if conditional:
		return Vector2(2.0, 2.0)
	return Vector2.ZERO

func _summary_segment_width_estimate(segment: Array, icon_size: float, label_size: int, row_gap: int) -> float:
	var child_width: float = 0.0
	var child_count: int = 0
	for token_var: Variant in segment:
		if typeof(token_var) != TYPE_DICTIONARY:
			continue
		var token: Dictionary = token_var
		if str(token.get("kind", "")) == "aoe_pattern":
			child_width += _summary_pattern_size(token, icon_size).x
			child_count += 1
			continue
		if str(token.get("kind", "")) == "rules_text":
			continue # Wraps at its own fixed width; never widens an icon row.
		if str(token.get("kind", "")) == "surface_condition":
			var condition_prefix: String = str(token.get("prefix", "if"))
			child_width += _summary_text_width(condition_prefix, label_size) + icon_size + _summary_text_width(str(token.get("suffix", ":")), label_size) + (6.0 if not condition_prefix.is_empty() else 3.0)
		elif str(token.get("kind", "")) == "text":
			child_width += _summary_text_width(ActionIcons.token_value_text(token), label_size)
		else:
			child_width += (_summary_token_layout(token, icon_size, label_size).get("size", Vector2.ZERO) as Vector2).x
		child_count += 1
	return child_width + float(maxi(0, child_count - 1) * row_gap)

func _summary_pattern_size(token: Dictionary, icon_size: float) -> Vector2:
	return AoePatternView.measured_size(token.get("pattern", []), bool(token.get("show_origin", false)), _aoe_pattern_scale(icon_size))

func _summary_token_layout(token: Dictionary, icon_size: float, label_size: int) -> Dictionary:
	var icon_box: Vector2 = _summary_icon_box_size(token, icon_size)
	var value_text: String = ActionIcons.token_value_text(token)
	var value_size := Vector2.ZERO
	var value_position := Vector2.ZERO
	if not value_text.is_empty():
		value_size = Vector2(_summary_text_width(value_text, label_size) + 2.0, _summary_text_height(label_size) + 2.0)
		var horizontal_overlap: float = maxf(_scaled_card_value(5.0, 2.0), value_size.x * 0.36)
		value_position = Vector2(
			maxf(icon_box.x * 0.56, icon_box.x - horizontal_overlap),
			maxf(0.0, icon_box.y - value_size.y * 0.76)
		)
	var marker_size := Vector2.ZERO
	var marker_position := Vector2.ZERO
	if ActionIcons.token_is_modified(token):
		var marker_label_size: int = maxi(_summary_min_label_size(), label_size - 1)
		marker_size = Vector2(_summary_text_width("+", marker_label_size) + 2.0, _summary_text_height(marker_label_size) + 2.0)
		marker_position = Vector2(maxf(0.0, icon_box.x - marker_size.x * 0.72), 0.0)
	var composite_size := Vector2(
		maxf(icon_box.x, maxf(value_position.x + value_size.x, marker_position.x + marker_size.x)),
		maxf(icon_box.y, maxf(value_position.y + value_size.y, marker_position.y + marker_size.y))
	)
	return {
		"size": composite_size,
		"icon_size": icon_box,
		"value_position": value_position,
		"value_size": value_size,
		"marker_position": marker_position,
		"marker_size": marker_size
	}

func _summary_icon_box_size(token: Dictionary, icon_size: float) -> Vector2:
	if str(token.get("icon", "")) == "flurry":
		return Vector2(icon_size * FLURRY_ICON_WIDTH_SCALE, icon_size * FLURRY_ICON_HEIGHT_SCALE)
	return Vector2(icon_size, icon_size)

func _summary_text_width(text: String, label_size: int) -> float:
	var scaled_label_size: int = UiTypography.scaled_size(self, label_size)
	var font: Font = UiTypography.default_font(self)
	if font == null:
		return float(text.length()) * float(scaled_label_size) * 0.62
	return SummaryMeasurements.text_width(font, scaled_label_size, text)

func _summary_text_height(label_size: int) -> float:
	var scaled_label_size: int = UiTypography.scaled_size(self, label_size)
	var font: Font = UiTypography.default_font(self)
	if font == null:
		return float(scaled_label_size)
	return SummaryMeasurements.text_height(font, scaled_label_size)

func _card_visual_width() -> float:
	var width: float = size.x if size.x > 0.0 else custom_minimum_size.x
	if width <= 0.0:
		width = COMPACT_CARD_WIDTH
	# All summary measurements are local units. CardScaleFrame (and hand pose)
	# scales the finished composition once; applying it here shrank dense rows a
	# second time, especially the Sabatons' long scaling-condition suffixes.
	return width

func _summary_token_segments(tokens: Array) -> Array:
	var clean_tokens: Array = []
	for token_var: Variant in tokens:
		if typeof(token_var) != TYPE_DICTIONARY:
			continue
		var token: Dictionary = token_var
		clean_tokens.append(token)
	if clean_tokens.is_empty():
		return []
	var preferred_icon_size: float = _summary_icon_size()
	# Row breaks follow the established compact measure so a shared-target
	# action never splits merely because its rendered values grew bolder.
	var preferred_label_size: int = maxi(_summary_min_label_size(), int(round(preferred_icon_size * SUMMARY_SEGMENT_VALUE_RATIO)))
	var preferred_gap: int = _summary_row_gap(preferred_icon_size, 1)
	var available_width: float = _summary_available_width()
	if clean_tokens.size() <= 4 and _summary_segment_width_estimate(clean_tokens, preferred_icon_size, preferred_label_size, preferred_gap) <= available_width:
		return [clean_tokens]
	# Keep the attack (including its ground rider) above the paired Light
	# radius/duration when the complete action needs a continuation row.
	for index: int in range(1, clean_tokens.size()):
		if str((clean_tokens[index] as Dictionary).get("row_group", "")) != "light":
			continue
		var primary: Array = clean_tokens.slice(0, index)
		if _summary_segment_width_estimate(primary, preferred_icon_size, preferred_label_size, preferred_gap) <= available_width:
			return [primary, clean_tokens.slice(index)]
		break
	var units: Array = []
	for token_var: Variant in clean_tokens:
		var token: Dictionary = token_var
		var group: String = str(token.get("row_group", ""))
		if not group.is_empty() and not units.is_empty() and str(((units.back() as Array).back() as Dictionary).get("row_group", "")) == group:
			(units.back() as Array).append(token)
		else:
			units.append([token])
	var segments: Array = []
	var current: Array = []
	for unit_var: Variant in units:
		var unit: Array = unit_var
		var candidate: Array = current + unit
		if not current.is_empty() and (candidate.size() > 3 or _summary_segment_width_estimate(candidate, preferred_icon_size, preferred_label_size, preferred_gap) > available_width):
			segments.append(current)
			current = []
		current.append_array(unit)
	if not current.is_empty():
		segments.append(current)
	return segments

func _token_value_color(token: Dictionary, conditional: bool = false) -> Color:
	if conditional:
		return Color(CONDITIONAL_TEXT_COLOR)
	match str(token.get("tone", "neutral")):
		"bonus":
			return Color(DAMAGE_BONUS_COLOR)
		"penalty":
			return Color(DAMAGE_PENALTY_COLOR)
		_:
			return Color(DAMAGE_NEUTRAL_COLOR)

func _token_outline_color(conditional: bool) -> Color:
	return Color(CONDITIONAL_OUTLINE_COLOR) if conditional else Color("f8f1dd")

func _display_card_def() -> Dictionary:
	return _card_override.duplicate(true) if not _card_override.is_empty() else GameData.card_def(card_id)

func display_summary_rows() -> Array:
	return _summary_rows.duplicate(true) if not _summary_rows.is_empty() else ActionIcons.rows_for_card(_display_card_def())

func _base_title_size() -> int:
	var width: float = size.x if size.x > 0.0 else custom_minimum_size.x
	if width <= COMPACT_CARD_WIDTH:
		return _scaled_card_font_size(17, 8)
	if width <= HAND_TITLE_WIDTH_MAX:
		return _scaled_card_font_size(18, 9)
	# Fit relief takes one step off, so full-size cards render at the 19 px cap.
	return _scaled_card_font_size(20, 9)

## Layout owners pass the scale of the resting face. Animation transforms never
## participate in title fitting. Thumbnail contexts retain the legacy fitter.
func set_title_layout(rest_scale: float, thumbnail: bool = false, host: Control = null, reference_size: Vector2 = Vector2.ZERO, shelf: bool = false) -> void:
	if _title_scale_host != host:
		if is_instance_valid(_title_scale_host):
			_title_scale_host.resized.disconnect(_refit_title)
		_title_scale_host = host
		if host != null:
			host.resized.connect(_refit_title)
	_title_rest_scale = rest_scale
	_title_thumbnail = thumbnail
	_title_reference_size = reference_size
	_title_shelf = shelf
	_refit_title()

func set_title_outer_scale(rest_scale: float) -> void:
	_title_outer_scale = rest_scale
	_refit_title()

func _title_layout_scale() -> float:
	var scale_factor: float = _title_rest_scale * _title_outer_scale
	if is_instance_valid(_title_scale_host) and _title_scale_host.size.x > 0.0 and _title_scale_host.size.y > 0.0:
		scale_factor *= minf(_title_scale_host.size.x / _title_reference_size.x, _title_scale_host.size.y / _title_reference_size.y)
	return scale_factor

## A flight uses the source's resting layout, including the hand watch inset.
func copy_title_layout(source: CardWidget) -> void:
	_title_right_limit = source._title_right_limit
	_title_outer_scale = 1.0
	set_title_layout(source._title_layout_scale(), source._title_thumbnail, null, Vector2.ZERO, source._title_shelf)

func _refit_title() -> void:
	if is_node_ready():
		_fit_title_label(_base_title_size())

func _fit_title_label(base_size: int) -> void:
	if title_label == null:
		return
	var width: float = _title_nameplate_width()
	var height: float = title_label.custom_minimum_size.y
	var scale_factor: float = _title_layout_scale()
	var inputs: Array = [title_label.text, width, height, base_size, UiTypography.ui_scale(title_label), scale_factor, _title_thumbnail, _title_shelf]
	if _title_inputs == inputs:
		return
	_title_inputs = inputs
	_title_fit_count += 1
	_update_title_inset()

	var font: Font = _title_base_font
	var legacy_size: int = _fitted_title_size(_relieved_title_size(base_size), font)
	var source_px: int = UiTypography.scaled_size(title_label, legacy_size)
	var overrun: TextServer.OverrunBehavior = TextServer.OVERRUN_NO_TRIMMING
	_title_fit_step = 0
	if _title_thumbnail:
		if legacy_size == _title_min_size() and SummaryMeasurements.text_width(font, source_px, title_label.text) > width:
			overrun = TextServer.OVERRUN_TRIM_ELLIPSIS
	else:
		var minimum: int = ceili(float(TITLE_FULL_NAME_MIN_PX) / scale_factor)
		var preferred: int = maxi(source_px, ceili(float(TITLE_MIN_SIZE) / scale_factor))
		var last_size: int = mini(preferred, minimum)
		_title_fit_step = 1
		source_px = preferred
		while source_px > last_size and not _full_title_fits(font, source_px, width, height):
			source_px -= 1
			_title_fit_step = 2
		if not _full_title_fits(font, source_px, width, height):
			# Prefer a tight full name at the last size before reporting overflow.
			font = UiTypography.tight_card_title_font()
			_title_fit_step = 3 if _full_title_fits(font, source_px, width, height) else 4
			if _title_fit_step == 4 and _title_shelf:
				# Shelf previews keep the full name through the hover lift.
				_title_fit_step = 5
				while source_px > 1 and not _full_title_fits(font, source_px, width, height):
					source_px -= 1

	if title_label.get_theme_font("font") != font:
		title_label.add_theme_font_override("font", font)
	if title_label.text_overrun_behavior != overrun:
		title_label.text_overrun_behavior = overrun
	RetainedMetrics.font_size_override(title_label, &"font_size", source_px)

func _full_title_fits(font: Font, font_size: int, width: float, height: float) -> bool:
	return SummaryMeasurements.text_height(font, font_size) <= height \
		and SummaryMeasurements.text_width(font, font_size, title_label.text) <= width

func _fitted_title_size(initial_size: int, font: Font) -> int:
	var width: float = _title_nameplate_width()
	var height: float = maxf(_scaled_card_value(28.0, 16.0), title_label.custom_minimum_size.y)
	var minimum: int = _title_min_size()
	var candidate: int = initial_size
	for step: int in TITLE_TYPE_STEPS:
		if step >= candidate or step <= minimum: continue
		if _title_fits(font, title_label.text, UiTypography.scaled_size(title_label, candidate), width, height):
			return candidate
		candidate = step
	if _title_fits(font, title_label.text, UiTypography.scaled_size(title_label, candidate), width, height):
		return candidate
	return minimum

func _relieved_title_size(candidate: int) -> int:
	var relief: int = _scaled_card_int(TITLE_FIT_RELIEF, 1)
	return mini(_title_max_render_size(), maxi(_title_min_size(), candidate - relief))

func _title_min_size() -> int:
	return maxi(TITLE_MIN_SIZE, _scaled_card_font_size(TITLE_MIN_SIZE, 7))

func _title_max_render_size() -> int:
	return maxi(_title_min_size(), _scaled_card_font_size(TITLE_MAX_RENDER_SIZE, 8))

func _title_available_width() -> float:
	var width: float = size.x if size.x > 0.0 else custom_minimum_size.x
	var card_inner_width: float = maxf(_scaled_card_value(80.0, 42.0), width - _scaled_card_value(32.0, 12.0))
	# TopRow currently gives its sole title child the complete card inner width.
	# Measuring the live label here is unstable while a card face is hidden behind
	# a reveal back: Godot can report a transient sliver before its container sorts,
	# which permanently refits the title to the minimum size. Use the authored
	# geometry so hidden, pooled, and visible cards all choose the same title size.
	var title_left: float = _title_nameplate_left()
	return minf(card_inner_width, maxf(0.0, _title_right_limit - title_left))

func _title_nameplate_left() -> float:
	var width: float = size.x if size.x > 0.0 else custom_minimum_size.x
	return (width - maxf(72.0, width * TITLE_NAMEPLATE_WIDTH_RATIO)) * 0.5

## The fan supplies the next watch's left edge in resting card coordinates.
func set_title_occluder(left_edge: float) -> void:
	var limit: float = left_edge - TITLE_BADGE_GAP
	if is_equal_approx(limit, _title_right_limit) or (is_inf(limit) and is_inf(_title_right_limit)):
		return
	_title_right_limit = limit
	if is_node_ready():
		_update_title_inset()
		_refit_title()

func _update_title_inset() -> void:
	if _title_inset == null:
		_title_inset = StyleBoxEmpty.new()
		title_label.add_theme_stylebox_override("normal", _title_inset)
	var width: float = size.x if size.x > 0.0 else custom_minimum_size.x
	var margin: float = _scaled_card_value(16.0, 6.0)
	var left: float = _title_nameplate_left()
	var right: float = maxf(left, minf(width - left, _title_right_limit))
	if _retain_hand_refresh_work:
		RetainedMetrics.horizontal_margins(_title_inset, maxf(0.0, left - margin), maxf(0.0, width - margin - right))
	else:
		_title_inset.content_margin_left = maxf(0.0, left - margin)
		_title_inset.content_margin_right = maxf(0.0, width - margin - right)

func _title_nameplate_width() -> float:
	var width: float = size.x if size.x > 0.0 else custom_minimum_size.x
	var visual_width: float = maxf(72.0, width * TITLE_NAMEPLATE_WIDTH_RATIO)
	return minf(_title_available_width(), visual_width)

func _title_fits(font: Font, title: String, font_size: int, available_width: float, available_height: float) -> bool:
	if title.strip_edges().is_empty():
		return true
	var full_width: float = SummaryMeasurements.text_width(font, font_size, title)
	var line_height: float = SummaryMeasurements.text_height(font, font_size)
	return full_width <= available_width and line_height <= available_height + 3.0

func _clear_children(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _on_local_mouse_entered() -> void:
	_local_hovered = true
	_refresh_empower_visibility()
	_refresh_card_material(true)
	if _time_badge != null:
		_time_badge.set_hovered(true)
	_update_pose()

func _on_local_mouse_exited() -> void:
	_local_hovered = false
	_refresh_empower_visibility()
	_refresh_card_material(false)
	if _time_badge != null:
		_time_badge.set_hovered(_external_highlighted)
	_update_pose()

func play_ready_wave(delay_seconds: float = 0.0) -> void:
	var probe_started: int = Time.get_ticks_usec() if _layout_probe_enabled else 0
	if not is_node_ready() or top_level or not _interactive or _dimmed or not _usable:
		return
	if SettingsStore.applied_reduced_motion_enabled() or not is_visible_in_tree():
		_settle_card_motion()
		return
	if _ready_wave_tween != null:
		_ready_wave_tween.kill()
	_ready_wave_active = true
	_refresh_motion_processing()
	_ready_wave_progress = 0.0
	set_meta("ready_wave_active", true)
	_ensure_ready_wave_glow()
	if _ready_wave_glow != null:
		_sync_ready_wave_glow_geometry()
		_ready_wave_glow.visible = true
		_ready_wave_glow.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_ready_wave_glow.scale = Vector2(0.995, 0.995)
	_ready_wave_tween = create_tween()
	var safe_delay: float = maxf(0.0, delay_seconds)
	if safe_delay > 0.0:
		_ready_wave_tween.tween_interval(safe_delay)
	_ready_wave_tween.tween_method(_set_ready_wave_progress, 0.0, 1.0, READY_WAVE_RISE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _ready_wave_glow != null:
		_ready_wave_tween.parallel().tween_property(_ready_wave_glow, "modulate:a", 0.82, READY_WAVE_RISE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_ready_wave_tween.parallel().tween_property(_ready_wave_glow, "scale", Vector2(1.012, 1.012), READY_WAVE_RISE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_ready_wave_tween.tween_method(_set_ready_wave_progress, 1.0, 0.0, READY_WAVE_SETTLE_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _ready_wave_glow != null:
		_ready_wave_tween.parallel().tween_property(_ready_wave_glow, "modulate:a", 0.0, READY_WAVE_SETTLE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_ready_wave_tween.parallel().tween_property(_ready_wave_glow, "scale", Vector2(1.028, 1.028), READY_WAVE_SETTLE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_ready_wave_tween.tween_callback(_finish_ready_wave)
	_refresh_motion_processing()
	_record_layout_probe("ready_wave", probe_started)

func _set_ready_wave_progress(progress: float) -> void:
	_ready_wave_progress = clampf(progress, 0.0, 1.0)
	_apply_pose_now()

func _finish_ready_wave() -> void:
	_ready_wave_progress = 0.0
	_ready_wave_active = false
	set_meta("ready_wave_active", false)
	if _ready_wave_glow != null:
		_ready_wave_glow.visible = false
	_apply_pose_now()
	_refresh_motion_processing()

func _ensure_ready_wave_glow() -> void:
	if _ready_wave_glow != null:
		return
	var probe_started: int = Time.get_ticks_usec() if _layout_probe_enabled else 0
	_ready_wave_glow = PanelContainer.new()
	_ready_wave_glow.name = "ReadyWaveGlow"
	_ready_wave_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ready_wave_glow.z_index = 10
	_ready_wave_glow.visible = false
	_ready_wave_glow.add_theme_stylebox_override("panel", _ready_wave_glow_style())
	add_child(_ready_wave_glow)
	_sync_ready_wave_glow_geometry()
	_record_layout_probe("ready_wave_glow_construction", probe_started)

func _sync_ready_wave_glow_geometry() -> void:
	if _ready_wave_glow == null:
		return
	_ready_wave_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ready_wave_glow.offset_left = READY_WAVE_GLOW_INSET
	_ready_wave_glow.offset_top = READY_WAVE_GLOW_INSET
	_ready_wave_glow.offset_right = -READY_WAVE_GLOW_INSET
	_ready_wave_glow.offset_bottom = -READY_WAVE_GLOW_INSET
	var base_size: Vector2 = size if size.x > 0.0 and size.y > 0.0 else BASE_CARD_SIZE
	var glow_size: Vector2 = base_size - Vector2(READY_WAVE_GLOW_INSET * 2.0, READY_WAVE_GLOW_INSET * 2.0)
	_ready_wave_glow.pivot_offset = glow_size * 0.5

func _ready_wave_glow_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.78, 0.30, 0.035)
	style.border_color = Color(1.0, 0.88, 0.48, 0.34)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_right = 18
	style.corner_radius_bottom_left = 18
	style.shadow_color = Color(1.0, 0.62, 0.22, 0.18)
	style.shadow_size = 10
	style.shadow_offset = Vector2.ZERO
	return style

func _update_pose(immediate: bool = false) -> void:
	if not is_node_ready():
		return
	var pose: Dictionary = _pose_target()
	var lift: float = float(pose.get("lift", 0.0))
	var target_scale: Vector2 = pose.get("scale", Vector2.ONE)
	z_index = 20 if lift < 0.0 else 0
	if _pose_tween != null:
		_pose_tween.kill()
	if top_level:
		scale = target_scale
		return
	if immediate or _ready_wave_active or not is_inside_tree() or SettingsStore.applied_reduced_motion_enabled():
		_apply_pose_now()
		return
	_pose_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pose_tween.tween_property(self, "position:y", lift, 0.12)
	_pose_tween.parallel().tween_property(self, "scale", target_scale, 0.12)
	_refresh_motion_processing()

func _pose_target() -> Dictionary:
	var lift: float = 0.0
	var target_scale: Vector2 = Vector2.ONE
	if (_local_hovered or _external_highlighted) and _interactive and not _dimmed:
		lift = _hover_lift
		target_scale = Vector2.ONE * _hover_scale
	elif _selected or _previewed:
		lift = SELECTED_LIFT
		target_scale = Vector2.ONE * SELECTED_SCALE
	if _ready_wave_progress > 0.0:
		lift += READY_WAVE_LIFT * _ready_wave_progress
		target_scale *= 1.0 + READY_WAVE_SCALE_BONUS * _ready_wave_progress
	return {"lift": lift, "scale": target_scale}

func _apply_pose_now() -> void:
	var pose: Dictionary = _pose_target()
	var lift: float = float(pose.get("lift", 0.0))
	var target_scale: Vector2 = pose.get("scale", Vector2.ONE)
	z_index = 20 if lift < 0.0 else 0
	if top_level:
		scale = target_scale
		return
	position = Vector2(position.x, lift)
	scale = target_scale

# Decoration is outside the card's content/layout tree and never receives input.
# One short response follows a new hover/focus; there is no idle shader clock.
func _ensure_card_material() -> void:
	_elevation_shadow = Panel.new()
	_elevation_shadow.name = "CardElevationShadow"
	_elevation_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_elevation_shadow.show_behind_parent = true
	_elevation_shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_elevation_shadow_style = StyleBoxFlat.new()
	_elevation_shadow_style.draw_center = false
	_elevation_shadow.add_theme_stylebox_override("panel", _elevation_shadow_style)
	add_child(_elevation_shadow)
	_frame_reflection_material = ShaderMaterial.new()
	_frame_reflection_material.shader = frame_reflection_shader()
	_frame_reflection = CardFrameReflection.new()
	_frame_reflection.name = "CardFrameReflection"
	_frame_reflection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame_reflection.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame_reflection.material = _frame_reflection_material
	_frame_reflection.visible = false
	add_child(_frame_reflection)

func _on_material_focus_changed() -> void:
	_refresh_card_material(true)

func _material_is_highlighted() -> bool:
	return _usable and not _dimmed and (
		_external_highlighted or (_interactive and (_local_hovered or has_focus()))
	)

func _refresh_card_material(allow_response: bool) -> void:
	if _rarity_gem_glow != null and _rarity_gem_glow.visible:
		_rarity_gem_glow.refresh_motion()
	if _elevation_shadow == null:
		return
	var highlighted: bool = _material_is_highlighted()
	var elevated: bool = highlighted or _selected or _previewed
	var layout_scale: float = _card_layout_scale()
	# Keep the solid shadow core beneath the authored frame; only its feather
	# should extend beyond the card, including at inspection sizes.
	var shadow_inset: float = 8.0 * layout_scale
	_elevation_shadow.offset_left = shadow_inset
	_elevation_shadow.offset_top = shadow_inset
	_elevation_shadow.offset_right = -shadow_inset
	_elevation_shadow.offset_bottom = -shadow_inset
	_elevation_shadow_style.shadow_color = Color(0.0, 0.0, 0.0, 0.50 if elevated else 0.34)
	_elevation_shadow_style.shadow_size = roundi((16.0 if elevated else 8.0) * layout_scale)
	_elevation_shadow_style.shadow_offset = Vector2(0.0, 9.0 if elevated else 4.0) * layout_scale
	var radius: int = roundi(14.0 * layout_scale)
	_elevation_shadow_style.set_corner_radius_all(radius)
	_frame_reflection_material.set_shader_parameter("card_size", size)
	_frame_reflection_material.set_shader_parameter("layout_scale", layout_scale)
	if highlighted and not _material_highlighted and allow_response and is_visible_in_tree() and not SettingsStore.applied_reduced_motion_enabled():
		_frame_reflection_progress = 0.0
		_frame_reflection_material.set_shader_parameter("progress", 0.0)
		_frame_reflection.visible = true
	elif not highlighted or SettingsStore.applied_reduced_motion_enabled():
		_finish_frame_reflection()
	_material_highlighted = highlighted
	_refresh_motion_processing()

func _finish_frame_reflection() -> void:
	_frame_reflection_progress = 1.0
	if _frame_reflection != null:
		_frame_reflection.visible = false
	_refresh_motion_processing()

func _settle_card_motion() -> void:
	_finish_frame_reflection()
	if _pose_tween != null:
		_pose_tween.kill()
		_pose_tween = null
	if _ready_wave_tween != null:
		_ready_wave_tween.kill()
		_ready_wave_tween = null
	_finish_ready_wave()
	if _time_badge != null:
		_time_badge.set_hovered(_local_hovered or _external_highlighted)
	_refresh_motion_processing()

func _refresh_motion_processing() -> void:
	var pose_running: bool = _pose_tween != null and _pose_tween.is_running()
	set_process(is_visible_in_tree() and (_frame_reflection_progress < 1.0 or _ready_wave_active or pose_running))

func _process(delta: float) -> void:
	if not is_visible_in_tree() or SettingsStore.applied_reduced_motion_enabled():
		_settle_card_motion()
		return
	if _frame_reflection_progress < 1.0:
		_frame_reflection_progress = minf(1.0, _frame_reflection_progress + delta / FRAME_REFLECTION_SECONDS)
		_frame_reflection_material.set_shader_parameter("progress", _frame_reflection_progress)
		if _frame_reflection_progress >= 1.0:
			_frame_reflection.visible = false
	_refresh_motion_processing()
