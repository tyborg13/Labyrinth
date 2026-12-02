extends RefCounted
class_name FloatingCombatText

const TypedArrays = preload("res://scripts/typed_arrays.gd")
const Elements = preload("res://scripts/element_data.gd")
const Assets = preload("res://scripts/asset_loader.gd")
const KIND_DAMAGE: String = "damage"
const KIND_EFFECT: String = "effect"
const HOLD_EFFECT_BEAT_KEY: String = "hold_floating_effect_beat"
const IMPACT_DAMAGE_KEY: String = "impact_damage"
const POPUP_ONLY_KEY: String = "popup_only"
const NUMBER_BASE_FONT_SIZE_KEY: String = "number_base_font_size"

const RESOURCE_COLORS: Dictionary = {
	"block": 0x90d9ffff,
	"heal": 0x9ee27eff,
	"draw": 0xf1d18bff,
	"card_play": 0xffe27aff,
}
# Effect typography was selected from the previous label length. Keep its
# peak, settle and exit sizes when the suffix becomes an icon.
const RESOURCE_SUFFIX_LENGTHS: Dictionary = {"stoneskin": 2, "draw": 5, "card_play": 10}
# Owner 2026-12-01: the Card Play chip read too small beside the damage it pays
# for. It sits between the effect and damage tiers so the hit stays loudest.
const CARD_PLAY_FONT_SIZES: Dictionary = {"font_size": 32, "impact_font_size": 56, "exit_font_size": 26, "reduced_motion_font_size": 34}

const GENERIC_PRESENTATION_SECONDS: float = 0.18
const ANIMATION_DURATION_SECONDS: float = 0.48
const ACTION_ADVANCE_SECONDS: float = 0.20
const STAGGER_SECONDS: float = 0.07
const TARGET_FRAME_SECONDS: float = 1.0 / 60.0

const DAMAGE_PRESENTATION_SCALE: float = 1.25
const DAMAGE_BASE_FONT_SIZE: int = 38
const DAMAGE_PEAK_FONT_SIZE: int = 75
const DAMAGE_EXIT_FONT_SIZE: int = 29
const DAMAGE_REDUCED_MOTION_FONT_SIZE: int = 40
const DAMAGE_OUTLINE_SIZE: int = 5
const DAMAGE_WIDTH: float = 140.0
const DAMAGE_SETTLE_PROGRESS: float = 0.64
const DAMAGE_FADE_START: float = 0.64
const DAMAGE_REDUCED_FADE_START: float = 0.72
const ARC_RISE_HEIGHT: float = 32.0
const ARC_LATERAL_DRIFT: float = 24.0
const ARC_END_DROP: float = 8.0
const ARC_APEX_PROGRESS: float = 0.30
const NORMAL_STACK_STEP_Y: float = 0.0
const REDUCED_STACK_STEP_Y: float = 36.0
const SCREEN_POPUP_GAP: float = 8.0
const SCREEN_POPUP_MAX_SIDE_SHIFT: float = DAMAGE_WIDTH
const SCREEN_POPUP_SOLO_VERTICAL_SHIFT: float = 48.0
const SCREEN_POPUP_STACK_VERTICAL_SHIFT: float = 112.0
const SCREEN_POPUP_ACTOR_MARGIN: float = 12.0

const EFFECT_BASE_FONT_SIZE: int = 24
const EFFECT_PEAK_FONT_SIZE: int = 48
const EFFECT_EXIT_FONT_SIZE: int = 20
const EFFECT_REDUCED_MOTION_FONT_SIZE: int = 28
const EFFECT_OUTLINE_SIZE: int = 3
const ICON_HEIGHT_RATIO: float = 1.15
const ICON_GAP_RATIO: float = 0.16

static var _digit_centers: Dictionary = {}
static var _outline_offsets: Dictionary = {}
static var _icon_silhouettes: Dictionary = {}
static var _icon_outlines: Dictionary = {}


static var _next_screen_layout_id: int = 0


# The source dictionary owns its presentation identity. Deep copies made by the
# action/timeline handoff retain it; independently created identical hits do not.
static func ensure_screen_layout_id(context: Dictionary) -> String:
	if str(context.get("screen_layout_id", "")).is_empty():
		_next_screen_layout_id += 1
		context["screen_layout_id"] = "popup:%d" % _next_screen_layout_id
	return str(context["screen_layout_id"])


static func damage_entry(
	tile: Vector2i,
	text: String,
	color: Color,
	overrides: Dictionary = {}
) -> Dictionary:
	var hit_scale: float = damage_hit_scale(absi(text.to_int()))
	var entry: Dictionary = {
		"kind": KIND_DAMAGE,
		"tile": tile,
		"text": text,
		"color": color,
		"automatic_anchor": true,
		"width": DAMAGE_WIDTH,
		"font_size": DAMAGE_BASE_FONT_SIZE,
		"outline_size": DAMAGE_OUTLINE_SIZE,
		"outline_color": Color("230706"),
		"shadow_offset": Vector2(2.0, 4.0),
		"shadow_color": Color(0.06, 0.01, 0.01, 0.78),
		"alignment": HORIZONTAL_ALIGNMENT_CENTER,
		"hit_scale": hit_scale,
		# A bigger number grows down into the body, not up into the health bars,
		# which would shove it off its target.
		"offset": maxf(0.0, hit_scale - 1.0) * DAMAGE_PEAK_FONT_SIZE * 0.8,
	}
	entry.merge(overrides, true)
	return entry


static func resource_entry(kind: String, tile: Vector2i, signed_amount: int, overrides: Dictionary = {}) -> Dictionary:
	var text: String = "%s%d" % ["−" if signed_amount < 0 else "+", absi(signed_amount)]
	var suffix_length: int = int(RESOURCE_SUFFIX_LENGTHS.get(kind, 0))
	if kind == "block" and signed_amount < 0:
		suffix_length = 2
	var entry: Dictionary = {
		"kind": KIND_EFFECT,
		"resource_kind": kind,
		"tile": tile,
		"icon": kind,
		"text": text,
		"color": Elements.accent(Elements.EARTH) if kind == "stoneskin" else Color.hex(RESOURCE_COLORS[kind]),
		"style_text_length": text.length() + suffix_length,
	}
	if signed_amount > 0 and kind in ["block", "stoneskin", "heal"]:
		entry["gain"] = kind
	if kind == "card_play": entry.merge(CARD_PLAY_FONT_SIZES, true)
	entry.merge(overrides, true)
	return entry


# A bigger hit throws a bigger number. These are the hit-stop's and the screen
# shake's damage steps, so the number, the freeze and the shake agree on a hit.
static func damage_hit_scale(amount: int) -> float:
	return 0.8 if amount <= 3 else 1.0 if amount <= 7 else 1.25 if amount <= 11 else 1.5


static func is_damage_entry(entry: Dictionary) -> bool:
	return str(entry.get("kind", "")) == KIND_DAMAGE


static func is_effect_entry(entry: Dictionary) -> bool:
	return str(entry.get("kind", "")) == KIND_EFFECT


static func is_popup_entry(entry: Dictionary) -> bool:
	return is_damage_entry(entry) or is_effect_entry(entry)


static func is_number_entry(entry: Dictionary) -> bool:
	return is_damage_entry(entry) or str(entry.get("resource_kind", "")) in ["heal", "block", "stoneskin", "draw", "card_play"]


static func number_fade_start_seconds(reduced_motion: bool) -> float:
	return ANIMATION_DURATION_SECONDS * (DAMAGE_REDUCED_FADE_START if reduced_motion else DAMAGE_FADE_START)


## The first displayed gain starts its tile's batch. Later floats keep their
## existing stagger while the body effects use the authored ordering and clock.
static func _gain_batches(base_entries: Array) -> Dictionary:
	var batches: Dictionary
	for value: Variant in base_entries:
		if not value is Dictionary or not value.has("gain"): continue
		var entry: Dictionary = value
		var tile: Vector2i = entry["tile"]
		if not batches.has(tile):
			batches[tile] = {"id": ensure_screen_layout_id(entry), "gains": []}
		batches[tile]["gains"].append(entry["gain"])
	return batches


static func animate_entries(base_entries: Array, elapsed_seconds: float, reduced_motion: bool) -> Array[Dictionary]:
	var animated: Array[Dictionary]
	var sequence_count_by_anchor: Dictionary = {}
	var gain_batches: Dictionary = _gain_batches(base_entries)
	for base_var: Variant in base_entries:
		if typeof(base_var) != TYPE_DICTIONARY:
			continue
		var base_entry: Dictionary = base_var
		var anchor_key: String = _anchor_key(base_entry)
		var sequence_index: int = int(sequence_count_by_anchor.get(anchor_key, 0))
		sequence_count_by_anchor[anchor_key] = sequence_index + 1
		var delay_seconds: float = float(sequence_index) * STAGGER_SECONDS
		if elapsed_seconds + 0.0001 < delay_seconds:
			continue
		var local_elapsed: float = maxf(0.0, elapsed_seconds - delay_seconds)
		var local_progress: float = clampf(local_elapsed / ANIMATION_DURATION_SECONDS, 0.0, 1.0)
		var entry: Dictionary = animate_entry(base_entry, local_progress, reduced_motion)
		entry["screen_layout_key"] = ensure_screen_layout_id(base_entry)
		if entry.has("gain"):
			entry["gain_batch"] = gain_batches[entry["tile"]]
		entry["sequence_index"] = sequence_index
		entry["sequence_delay_seconds"] = delay_seconds
		var motion_offset: Vector2 = entry.get("motion_offset", Vector2.ZERO)
		if reduced_motion:
			motion_offset.y -= float(sequence_index) * REDUCED_STACK_STEP_Y
		else:
			motion_offset.y -= float(sequence_index) * NORMAL_STACK_STEP_Y
		entry["motion_offset"] = motion_offset
		animated.append(entry)
	return animated


static func total_duration(base_entries: Array, advance_numbers: bool = false, reduced_motion: bool = false) -> float:
	if base_entries.is_empty():
		return GENERIC_PRESENTATION_SECONDS
	var sequence_count_by_anchor: Dictionary = {}
	var duration: float = 0.0
	for base_var: Variant in base_entries:
		if typeof(base_var) != TYPE_DICTIONARY:
			continue
		var base_entry: Dictionary = base_var
		var anchor_key: String = _anchor_key(base_entry)
		var sequence_index: int = int(sequence_count_by_anchor.get(anchor_key, 0))
		sequence_count_by_anchor[anchor_key] = sequence_index + 1
		var lifetime: float = number_fade_start_seconds(reduced_motion) if advance_numbers and is_number_entry(base_entry) else ANIMATION_DURATION_SECONDS
		duration = maxf(duration, lifetime + float(sequence_index) * STAGGER_SECONDS)
	return ANIMATION_DURATION_SECONDS if duration == 0.0 else duration


static func action_advance_duration(base_entries: Array) -> float:
	if base_entries.is_empty():
		return GENERIC_PRESENTATION_SECONDS
	var sequence_count_by_anchor: Dictionary = {}
	var largest_sequence_index: int = 0
	for base_var: Variant in base_entries:
		if typeof(base_var) != TYPE_DICTIONARY:
			continue
		var base_entry: Dictionary = base_var
		var anchor_key: String = _anchor_key(base_entry)
		var sequence_index: int = int(sequence_count_by_anchor.get(anchor_key, 0))
		sequence_count_by_anchor[anchor_key] = sequence_index + 1
		largest_sequence_index = maxi(largest_sequence_index, sequence_index)
	return ACTION_ADVANCE_SECONDS + float(largest_sequence_index) * STAGGER_SECONDS


static func timeline_group(base_entries: Array, start_seconds: float) -> Dictionary:
	for base_var: Variant in base_entries:
		if typeof(base_var) == TYPE_DICTIONARY:
			ensure_screen_layout_id(base_var as Dictionary)
	return {
		"entries": base_entries.duplicate(true),
		"start_seconds": maxf(0.0, start_seconds),
	}


static func timeline_duration(groups: Array) -> float:
	var duration_seconds: float = 0.0
	for group_var: Variant in groups:
		if typeof(group_var) != TYPE_DICTIONARY:
			continue
		var group: Dictionary = group_var
		var entries: Array = group.get("entries", []) as Array
		if entries.is_empty():
			continue
		duration_seconds = maxf(
			duration_seconds,
			float(group.get("start_seconds", 0.0)) + total_duration(entries)
		)
	return duration_seconds


static func animate_timeline(groups: Array, elapsed_seconds: float, reduced_motion: bool) -> Array[Dictionary]:
	var active_batches: Array = []
	for group_var: Variant in groups:
		if typeof(group_var) != TYPE_DICTIONARY:
			continue
		var group: Dictionary = group_var
		var entries: Array = group.get("entries", []) as Array
		if entries.is_empty():
			continue
		var local_elapsed: float = elapsed_seconds - float(group.get("start_seconds", 0.0))
		if local_elapsed < 0.0 or local_elapsed >= total_duration(entries):
			continue
		var animated_batch: Array[Dictionary] = animate_entries(entries, local_elapsed, reduced_motion)
		active_batches.append(animated_batch)
	# The screen-space allocator places new arrivals around established lanes.
	# Restacking old batches here would jump them when a later action is queued.
	var animated: Array[Dictionary]
	for batch_var: Variant in active_batches:
		for entry_var: Variant in batch_var as Array:
			if typeof(entry_var) == TYPE_DICTIONARY:
				animated.append(entry_var as Dictionary)
	return animated


static func rendered_font_size(entry: Dictionary) -> float:
	return float(entry.get("font_size", 0)) * float(entry.get("font_scale", 1.0))


static func icon_rect(texture: Texture2D, font: Font, font_size: int) -> Rect2:
	if texture == null or texture.get_height() <= 0:
		return Rect2()
	var height: float = float(font_size) * ICON_HEIGHT_RATIO
	var width: float = height * texture.get_width() / texture.get_height()
	return Rect2(0.0, _digit_center(font, font_size) - height * 0.5, width, height)


static func icon_advance(rect: Rect2, font_size: int) -> float:
	return rect.size.x + float(font_size) * ICON_GAP_RATIO if rect.has_area() else 0.0


static func _digit_center(font: Font, font_size: int) -> float:
	var key: Array = [font, font_size]
	if not _digit_centers.has(key):
		var center: float = -font.get_ascent(font_size) * 0.5
		var server := TextServerManager.get_primary_interface()
		for rid: RID in font.get_rids():
			var digit: int = server.font_get_glyph_index(rid, font_size, 0x30, 0)
			var points: PackedVector3Array = server.font_get_glyph_contours(rid, font_size, digit).get("points", PackedVector3Array())
			if points.is_empty():
				continue
			var top: float = points[0].y
			var bottom: float = top
			for point: Vector3 in points:
				top = minf(top, point.y)
				bottom = maxf(bottom, point.y)
			center = (top + bottom) * 0.5
			break
		_digit_centers[key] = center
	return _digit_centers[key]


static func outline_offsets(outline_size: int) -> Array[Vector2]:
	if not _outline_offsets.has(outline_size):
		var offsets: Array[Vector2]
		for y: int in range(-outline_size, outline_size + 1):
			for x: int in range(-outline_size, outline_size + 1):
				var offset := Vector2(x, y)
				if offset != Vector2.ZERO and offset.length() <= float(outline_size) + 0.35:
					offsets.append(offset)
		_outline_offsets[outline_size] = offsets
	return _outline_offsets[outline_size]


static func uses_nearest_filter(source_size: Vector2, screen_size: Vector2) -> bool:
	var ratio: Vector2 = screen_size / source_size
	return ratio.x >= 1.0 and ratio.y >= 1.0 and ratio.is_equal_approx(ratio.round())


static func _icon_ink(texture: Texture2D, rect: Rect2, outline_size: int) -> Dictionary:
	var size: Vector2i = Vector2i(rect.size.round()).max(Vector2i.ONE)
	var key: Array = [texture, size, outline_size]
	if not _icon_outlines.has(key):
		var ink: Dictionary = {}
		if not _icon_silhouettes.has(texture):
			var image: Image = Assets.texture_source_image(texture)
			if image == null or image.is_empty():
				return ink
			if image.is_compressed() and image.decompress() != OK:
				return ink
			image.convert(Image.FORMAT_RGBA8)
			# Keep the source alpha and use white so both ink passes accept tint.
			var bytes: PackedByteArray = image.get_data()
			for index: int in range(0, bytes.size(), 4):
				bytes[index] = 255
				bytes[index + 1] = 255
				bytes[index + 2] = 255
			var mask := Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, bytes.slice(0, image.get_width() * image.get_height() * 4))
			_icon_silhouettes[texture] = {"image": mask, "texture": ImageTexture.create_from_image(mask)}
		var silhouette: Dictionary = _icon_silhouettes[texture]
		ink["shadow"] = silhouette["texture"]
		if outline_size > 0:
			var mask: Image = (silhouette["image"] as Image).duplicate()
			mask.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
			var pad := Vector2i(outline_size, outline_size)
			var baked := Image.create_empty(size.x + pad.x * 2, size.y + pad.y * 2, false, Image.FORMAT_RGBA8)
			for offset: Vector2 in outline_offsets(outline_size):
				baked.blend_rect(mask, Rect2i(Vector2i.ZERO, size), pad + Vector2i(offset))
			ink["outline"] = ImageTexture.create_from_image(baked)
		_icon_outlines[key] = ink
	return _icon_outlines[key]


# A float adds at most three icon rectangles regardless of outline radius.
static func paint_icon(canvas: IconCanvas, owner: CanvasItem, popup: Dictionary, origin: Vector2, alpha: float, shadow_color: Color, outline_color: Color, paint_parent: RID = RID()) -> int:
	var rect: Rect2 = popup["icon_rect"]
	if not rect.has_area():
		return 0
	var texture: Texture2D = popup["icon_texture"]
	var entry: Dictionary = popup["entry"]
	var scale: float = popup["font_scale"]
	var screen: Transform2D = owner.get_viewport().get_final_transform() * owner.get_global_transform_with_canvas()
	var nearest: bool = uses_nearest_filter(texture.get_size(), rect.size * scale * screen.get_scale().abs())
	var item: RID = canvas.item_for_filter(owner, nearest, paint_parent)
	var ink: Dictionary = _icon_ink(texture, rect, int(entry.get("outline_size", 2)))
	rect.position.x += float(popup["glyph_inset"])
	var shadow_offset: Vector2 = entry.get("shadow_offset", Vector2.ZERO)
	var submissions: int = 1
	if ink.has("shadow") and not shadow_offset.is_zero_approx():
		var shadow_rect := Rect2(origin + (rect.position + shadow_offset) * scale, rect.size * scale)
		RenderingServer.canvas_item_add_texture_rect(item, shadow_rect, (ink["shadow"] as Texture2D).get_rid(), false, shadow_color)
		submissions += 1
	if ink.has("outline"):
		var outline_rect := Rect2(origin + rect.position * scale, rect.size * scale).grow(float(entry.get("outline_size", 2)) * scale)
		RenderingServer.canvas_item_add_texture_rect(item, outline_rect, (ink["outline"] as Texture2D).get_rid(), false, outline_color)
		submissions += 1
	var tint: Color = entry.get("icon_tint", Color.WHITE)
	tint.a *= alpha
	RenderingServer.canvas_item_add_texture_rect(item, Rect2(origin + rect.position * scale, rect.size * scale), texture.get_rid(), false, tint)
	return submissions

# Each filter has its own canvas item because Godot exposes one filter per item.
class IconCanvas:
	var _items: Dictionary = {}

	func clear() -> void:
		for item: RID in _items.values():
			RenderingServer.canvas_item_clear(item)

	func item_for_filter(owner: CanvasItem, nearest: bool, paint_parent: RID) -> RID:
		if not _items.has(nearest):
			var created: RID = RenderingServer.canvas_item_create()
			RenderingServer.canvas_item_set_parent(created, paint_parent if paint_parent.is_valid() else owner.get_canvas_item())
			RenderingServer.canvas_item_set_default_texture_filter(created, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_NEAREST if nearest else RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR)
			_items[nearest] = created
		return _items[nearest]

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			for item: RID in _items.values():
				RenderingServer.free_rid(item)


static func animate_entry(base_entry: Dictionary, progress: float, reduced_motion: bool) -> Dictionary:
	ensure_screen_layout_id(base_entry)
	var entry: Dictionary = base_entry.duplicate(true)
	if is_number_entry(entry) and not entry.has(NUMBER_BASE_FONT_SIZE_KEY):
		entry[NUMBER_BASE_FONT_SIZE_KEY] = int(base_entry.get("font_size", 0))
	var t: float = clampf(progress, 0.0, 1.0)
	if is_damage_entry(entry):
		entry = _animate_damage_entry(entry, t, reduced_motion)
	else:
		entry = _animate_effect_entry(entry, t, reduced_motion)
	entry["motion_offset"] = _motion_offset(entry, t, reduced_motion)
	entry["animation_reduced_motion"] = reduced_motion
	entry["animation_progress"] = t
	return entry


static func _animate_damage_entry(entry: Dictionary, t: float, reduced_motion: bool) -> Dictionary:
	var base_font_size: int = int(entry.get("font_size", DAMAGE_BASE_FONT_SIZE))
	var hit_scale: float = float(entry.get("hit_scale", 1.0))
	if reduced_motion:
		entry["font_size"] = roundi(maxi(base_font_size, DAMAGE_REDUCED_MOTION_FONT_SIZE) * hit_scale)
		entry["font_scale"] = 1.0
		entry["outline_size"] = maxi(int(entry.get("outline_size", DAMAGE_OUTLINE_SIZE)), DAMAGE_OUTLINE_SIZE)
		entry["alpha"] = _alpha_for_progress(t, DAMAGE_REDUCED_FADE_START)
		return entry

	var peak_font_size: int = maxi(base_font_size, int(entry.get("impact_font_size", DAMAGE_PEAK_FONT_SIZE)))
	var exit_font_size: int = mini(base_font_size, int(entry.get("exit_font_size", DAMAGE_EXIT_FONT_SIZE)))
	var animated_font_size: float
	if t <= DAMAGE_SETTLE_PROGRESS:
		var settle_t: float = clampf(t / DAMAGE_SETTLE_PROGRESS, 0.0, 1.0)
		var settle_ease: float = smoothstep(0.0, 1.0, settle_t)
		animated_font_size = lerpf(float(peak_font_size), float(base_font_size), settle_ease)
	else:
		var exit_t: float = clampf((t - DAMAGE_SETTLE_PROGRESS) / (1.0 - DAMAGE_SETTLE_PROGRESS), 0.0, 1.0)
		animated_font_size = lerpf(float(base_font_size), float(exit_font_size), smoothstep(0.0, 1.0, exit_t))
	entry["font_size"] = roundi(peak_font_size * hit_scale)
	entry["font_scale"] = animated_font_size / float(maxi(1, peak_font_size))
	entry["outline_size"] = roundi(6.0 * sqrt(hit_scale))
	entry["alpha"] = _alpha_for_progress(t, DAMAGE_FADE_START)
	return entry


static func _animate_effect_entry(entry: Dictionary, t: float, reduced_motion: bool) -> Dictionary:
	entry["kind"] = KIND_EFFECT
	var text_length: int = int(entry.get("style_text_length", str(entry.get("text", "")).length()))
	var default_base_size: int = EFFECT_BASE_FONT_SIZE if text_length <= 7 else (22 if text_length <= 16 else 18)
	var default_peak_size: int = EFFECT_PEAK_FONT_SIZE if text_length <= 7 else (39 if text_length <= 16 else 31)
	var default_exit_size: int = EFFECT_EXIT_FONT_SIZE if text_length <= 7 else (18 if text_length <= 16 else 16)
	var base_font_size: int = maxi(int(entry.get("font_size", 0)), default_base_size)
	var peak_font_size: int = maxi(base_font_size, int(entry.get("impact_font_size", default_peak_size)))
	var exit_font_size: int = mini(base_font_size, int(entry.get("exit_font_size", default_exit_size)))
	_prepare_effect_composition(entry, text_length, base_font_size)
	if reduced_motion:
		entry["font_size"] = maxi(base_font_size, int(entry.get("reduced_motion_font_size", EFFECT_REDUCED_MOTION_FONT_SIZE if text_length <= 7 else base_font_size)))
		entry["font_scale"] = 1.0
		entry["outline_size"] = maxi(int(entry.get("outline_size", EFFECT_OUTLINE_SIZE)), EFFECT_OUTLINE_SIZE)
		entry["alpha"] = _alpha_for_progress(t, DAMAGE_REDUCED_FADE_START)
		return entry

	var animated_font_size: float
	if t <= DAMAGE_SETTLE_PROGRESS:
		var settle_t: float = clampf(t / DAMAGE_SETTLE_PROGRESS, 0.0, 1.0)
		var settle_ease: float = smoothstep(0.0, 1.0, settle_t)
		animated_font_size = lerpf(float(peak_font_size), float(base_font_size), settle_ease)
	else:
		var exit_t: float = clampf((t - DAMAGE_SETTLE_PROGRESS) / (1.0 - DAMAGE_SETTLE_PROGRESS), 0.0, 1.0)
		animated_font_size = lerpf(float(base_font_size), float(exit_font_size), smoothstep(0.0, 1.0, exit_t))
	entry["font_size"] = peak_font_size
	entry["font_scale"] = animated_font_size / float(maxi(1, peak_font_size))
	entry["outline_size"] = 4
	entry["alpha"] = _alpha_for_progress(t, DAMAGE_FADE_START)
	return entry


static func _prepare_effect_composition(entry: Dictionary, text_length: int, base_font_size: int) -> void:
	if not entry.has("width"):
		entry["width"] = clampf(34.0 + float(text_length) * float(base_font_size) * 0.68, 86.0, 220.0)
	if not entry.has("automatic_anchor"):
		entry["automatic_anchor"] = true
	if not entry.has("alignment"):
		entry["alignment"] = HORIZONTAL_ALIGNMENT_CENTER
	if not entry.has("outline_color"):
		entry["outline_color"] = Color("1d0c08")
	if not entry.has("shadow_offset"):
		entry["shadow_offset"] = Vector2(2.0, 3.0)
	if not entry.has("shadow_color"):
		entry["shadow_color"] = Color(0.03, 0.01, 0.01, 0.72)


static func _anchor_key(entry: Dictionary) -> String:
	if not str(entry.get("anchor_id", "")).is_empty():
		return str(entry.get("anchor_id", ""))
	var tile: Vector2i = entry.get("tile", Vector2i(-1, -1))
	return "%d:%d" % [tile.x, tile.y]


static func _motion_offset(entry: Dictionary, progress: float, reduced_motion: bool) -> Vector2:
	if reduced_motion:
		return Vector2.ZERO
	var t: float = clampf(progress, 0.0, 1.0)
	var lateral_t: float = sin(t * PI * 0.5)
	var x: float = ARC_LATERAL_DRIFT * lateral_t
	var y: float
	if t <= ARC_APEX_PROGRESS:
		var rise_t: float = clampf(t / ARC_APEX_PROGRESS, 0.0, 1.0)
		y = -ARC_RISE_HEIGHT * sin(rise_t * PI * 0.5)
	else:
		var fall_t: float = clampf(
			(t - ARC_APEX_PROGRESS) / (1.0 - ARC_APEX_PROGRESS),
			0.0,
			1.0
		)
		y = lerpf(-ARC_RISE_HEIGHT, ARC_END_DROP, smoothstep(0.0, 1.0, fall_t))
	return Vector2(x, y)


static func _alpha_for_progress(progress: float, fade_start: float) -> float:
	if progress <= fade_start:
		return 1.0
	return clampf(1.0 - ((progress - fade_start) / maxf(0.001, 1.0 - fade_start)), 0.0, 1.0)


# Reserve peak glyph bounds, not today's shrinking glyph boxes. Existing
# placements survive until the popup burst clears, so a new staggered label
# never makes an older damage number jump to another lane.
static func place_screen_popups(popups: Array[Dictionary], bounds: Rect2, cache: Dictionary, obstacles: Array = []) -> Array[Dictionary]:
	if popups.is_empty():
		cache.clear()
		return popups
	var occupied: Array[Rect2]
	for obstacle: Variant in obstacles:
		if typeof(obstacle) == TYPE_RECT2:
			occupied.append(obstacle as Rect2)
	for popup: Dictionary in popups:
		var key: String = str(popup.get("key", ""))
		if cache.has(key):
			var placement: Dictionary = cache[key]
			popup["layout_offset"] = placement.get("offset", Vector2.ZERO)
			occupied.append(_offset_rect((popup.get("envelope", Rect2()) as Rect2).grow(SCREEN_POPUP_GAP * 0.5), popup["layout_offset"] as Vector2))
	for popup: Dictionary in popups:
		var key: String = str(popup.get("key", ""))
		if cache.has(key):
			continue
		var envelope: Rect2 = popup.get("envelope", Rect2())
		var same_target_count: int = 0
		for other: Dictionary in popups:
			if other.get("tile", null) == popup.get("tile", null):
				same_target_count += 1
		var vertical_limit: float = SCREEN_POPUP_STACK_VERTICAL_SHIFT if same_target_count > 1 else SCREEN_POPUP_SOLO_VERTICAL_SHIFT
		var offset: Vector2 = _nearest_clear_popup_offset(envelope, occupied, bounds, vertical_limit, popup.get("actor_association", {}))
		popup["layout_offset"] = offset
		cache[key] = {"offset": offset, "scale": float(popup.get("layout_scale", 1.0))}
		occupied.append(_offset_rect(envelope, offset).grow(SCREEN_POPUP_GAP * 0.5))
	return popups


static func _nearest_clear_popup_offset(envelope: Rect2, occupied: Array[Rect2], bounds: Rect2, vertical_limit: float = SCREEN_POPUP_SOLO_VERTICAL_SHIFT, association: Dictionary = {}) -> Vector2:
	var candidates_y: Array[float] = TypedArrays.floats([0.0])
	var candidates_x: Array[float]
	candidates_x.append_array([0.0, -SCREEN_POPUP_MAX_SIDE_SHIFT, SCREEN_POPUP_MAX_SIDE_SHIFT])
	for rect: Rect2 in occupied:
		candidates_y.append(rect.position.y - SCREEN_POPUP_GAP * 0.5 - envelope.end.y)
		candidates_y.append(rect.end.y + SCREEN_POPUP_GAP * 0.5 - envelope.position.y)
		candidates_x.append(rect.position.x - SCREEN_POPUP_GAP * 0.5 - envelope.end.x)
		candidates_x.append(rect.end.x + SCREEN_POPUP_GAP * 0.5 - envelope.position.x)
	# Each half-plane keeps the whole glyph-center trajectory nearer its actor
	# than another visible actor. A short displacement can still cross onto a
	# neighbor in a clustered volley, even when every glyph avoids other labels.
	var planes: Array[Vector3]
	if not association.is_empty():
		var target: Vector2 = association["target"]
		var centers: Rect2 = association["centers"]
		for neighbor: Vector2 in association["neighbors"]:
			if neighbor.is_equal_approx(target):
				continue
			var normal: Vector2 = target.direction_to(neighbor)
			var farthest := Vector2(centers.end.x if normal.x >= 0.0 else centers.position.x, centers.end.y if normal.y >= 0.0 else centers.position.y)
			var margin: float = minf(SCREEN_POPUP_ACTOR_MARGIN, target.distance_to(neighbor) * 0.125)
			var clearance: float = normal.dot((target + neighbor) * 0.5 - farthest) - margin
			planes.append(Vector3(normal.x, normal.y, clearance))
	var min_x: float = maxf(-SCREEN_POPUP_MAX_SIDE_SHIFT, bounds.position.x - envelope.position.x)
	var max_x: float = minf(SCREEN_POPUP_MAX_SIDE_SHIFT, bounds.end.x - envelope.end.x)
	var lowest_y: float = maxf(-vertical_limit, bounds.position.y - envelope.position.y)
	var highest_y: float = minf(vertical_limit, bounds.end.y - envelope.end.y)
	# Clipping finds intersections between actor constraints too. Sampling only
	# obstacle edges and individual planes can miss a narrow, feasible region.
	for vertex: Vector2 in _popup_actor_region(planes, Rect2(Vector2(min_x, lowest_y), Vector2(max_x - min_x, highest_y - lowest_y))):
		candidates_x.append(vertex.x)
	# Neighboring bars often share edges, and distant obstacles all clamp to
	# the same limits. Evaluate each resulting lane only once in large bursts.
	var unique_x: Dictionary = {}
	var unique_y: Dictionary = {}
	for dx: float in candidates_x:
		unique_x[clampf(clampf(dx, -SCREEN_POPUP_MAX_SIDE_SHIFT, SCREEN_POPUP_MAX_SIDE_SHIFT), bounds.position.x - envelope.position.x, maxf(bounds.position.x - envelope.position.x, bounds.end.x - envelope.end.x))] = true
	for dy: float in candidates_y:
		unique_y[clampf(clampf(dy, -vertical_limit, vertical_limit), bounds.position.y - envelope.position.y, maxf(bounds.position.y - envelope.position.y, bounds.end.y - envelope.end.y))] = true
	var best_offset := Vector2.ZERO
	var best_cost: float = INF
	for dx: float in unique_x:
		var min_y: float = lowest_y
		var max_y: float = highest_y
		var admissible: bool = true
		for plane: Vector3 in planes:
			if is_zero_approx(plane.y):
				if dx * plane.x > plane.z + 0.001:
					admissible = false
					break
			elif plane.y > 0.0:
				max_y = minf(max_y, (plane.z - dx * plane.x) / plane.y)
			else:
				min_y = maxf(min_y, (plane.z - dx * plane.x) / plane.y)
		if not admissible or min_y > max_y + 0.001:
			continue
		max_y = maxf(min_y, max_y)
		var admissible_y: Dictionary = {}
		for dy: float in unique_y:
			admissible_y[clampf(dy, min_y, max_y)] = true
		for dy: float in admissible_y:
			# A wall of neighboring health bars must never move a hit onto the
			# actor below it. Search exact side-clearance lanes within one label
			# width, and keep vertical displacement local even in a crowded burst.
			var offset := Vector2(dx, dy)
			var candidate: Rect2 = _offset_rect(envelope, offset).grow(SCREEN_POPUP_GAP * 0.5)
			var overlap_area: float = 0.0
			for rect: Rect2 in occupied:
				overlap_area += candidate.intersection(rect).get_area()
			var cost: float = overlap_area * 10000.0 + absf(offset.y) * 2.0 + absf(offset.x)
			if cost < best_cost:
				best_cost = cost
				best_offset = offset
	if is_inf(best_cost) and not association.is_empty():
		# Keep feedback visible if the canvas cannot contain an actor's reserved
		# trajectory. Normal crowded layouts have a feasible local half-plane.
		return _nearest_clear_popup_offset(envelope, occupied, bounds, vertical_limit)
	return best_offset


static func _popup_actor_region(planes: Array[Vector3], bounds: Rect2) -> Array[Vector2]:
	var polygon: Array[Vector2]
	if bounds.size.x < 0.0 or bounds.size.y < 0.0:
		return polygon
	polygon.append_array([bounds.position, Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(bounds.position.x, bounds.end.y)])
	for plane: Vector3 in planes:
		if polygon.is_empty():
			break
		var clipped: Array[Vector2]
		var previous: Vector2 = polygon.back()
		var previous_distance: float = plane.x * previous.x + plane.y * previous.y - plane.z
		for current: Vector2 in polygon:
			var current_distance: float = plane.x * current.x + plane.y * current.y - plane.z
			if (previous_distance <= 0.0) != (current_distance <= 0.0):
				clipped.append(previous.lerp(current, previous_distance / (previous_distance - current_distance)))
			if current_distance <= 0.0:
				clipped.append(current)
			previous = current
			previous_distance = current_distance
		polygon = clipped
	return polygon


static func _offset_rect(rect: Rect2, offset: Vector2) -> Rect2:
	return Rect2(rect.position + offset, rect.size)
