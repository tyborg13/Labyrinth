extends RefCounted
## Compare isolated RGBA caption output against the release scrim at the live
## canvas coordinates. The moving board is excluded from both readbacks.
const RELEASE_SCRIM := "7987214c2:scripts/action_caption_scrim.gd"
const PROOF_BUFFER_HEIGHT: int = 256
const COLOR_KEYS := ["font_color", "font_outline_color", "font_shadow_color"]
const CONSTANT_KEYS := ["outline_size", "shadow_offset_x", "shadow_offset_y", "shadow_outline_size"]
const TITLE_INK_MARGIN: float = 10.0

var frames: int = 0
var identical: bool = true
var pixel_trace: Array[String]
var release_scrim: Script

var _tree: SceneTree
var _banner: Label
var _viewports: Array[SubViewport]
var _titles: Array[Label]
var _region := Rect2i()

func load_reference() -> bool:
	var source: Array = []
	if OS.execute("git", ["show", RELEASE_SCRIM], source) != 0: return false
	var script := GDScript.new()
	script.source_code = "".join(source)
	if script.reload() != OK: return false
	release_scrim = script
	return true

func install(tree: SceneTree, banner: Label) -> void:
	_tree = tree
	_banner = banner
	var live_scrim: Control = _banner.get_node("ActionCaptionScrim")
	for script: Script in [live_scrim.get_script(), release_scrim]:
		var viewport := SubViewport.new()
		viewport.size = Vector2i(tree.root.size.x, PROOF_BUFFER_HEIGHT)
		viewport.msaa_2d = tree.root.msaa_2d
		viewport.transparent_bg = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		tree.root.add_child(viewport)
		var label := Label.new()
		viewport.add_child(label)
		label.add_child(script.new())
		var icon := TextureRect.new()
		icon.name = "BattlefieldRuleCaptionIcon"
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		label.add_child(icon)
		label.add_theme_font_override("font", banner.get_theme_font("font"))
		label.add_theme_font_size_override("font_size", banner.get_theme_font_size("font_size"))
		label.add_theme_stylebox_override("normal", banner.get_theme_stylebox("normal"))
		for property: String in COLOR_KEYS:
			label.add_theme_color_override(property, banner.get_theme_color(property))
		for property: String in CONSTANT_KEYS:
			label.add_theme_constant_override(property, banner.get_theme_constant(property))
		label.horizontal_alignment = banner.horizontal_alignment
		label.vertical_alignment = banner.vertical_alignment
		_viewports.append(viewport)
		_titles.append(label)
	tree.process_frame.connect(_queue_update)
	RenderingServer.frame_post_draw.connect(_compare)

func close() -> void:
	if _tree == null: return
	_tree.process_frame.disconnect(_queue_update)
	RenderingServer.frame_post_draw.disconnect(_compare)
	for viewport: SubViewport in _viewports: viewport.queue_free()

func _queue_update() -> void:
	_update.call_deferred()

func _update() -> void:
	if not is_instance_valid(_banner) or not is_instance_valid(_viewports[0]): return
	var transform: Transform2D = _tree.root.get_final_transform() * _banner.get_global_transform_with_canvas()
	var title_rect: Rect2 = transform * Rect2(Vector2.ZERO, _banner.size)
	# Translate by a whole number of pixels to preserve the raster phase.
	var origin := Vector2(0.0, floorf(title_rect.position.y) - TITLE_INK_MARGIN)
	_region = Rect2i(Vector2i.ZERO, _viewports[0].size)
	var live_icon: TextureRect = _banner.get_node_or_null("BattlefieldRuleCaptionIcon")
	for label: Label in _titles:
		label.text = _banner.text
		label.position = title_rect.position - origin
		label.size = _banner.size
		label.scale = Vector2(transform.x.length(), transform.y.length())
		label.visible = _banner.is_visible_in_tree()
		label.modulate = _banner.modulate
		label.self_modulate = _banner.self_modulate
		var icon: TextureRect = label.get_node("BattlefieldRuleCaptionIcon")
		icon.visible = live_icon != null and live_icon.visible
		if icon.visible:
			icon.texture = live_icon.texture
			icon.stretch_mode = live_icon.stretch_mode
			icon.position = live_icon.position
			icon.size = live_icon.size
			icon.modulate = live_icon.modulate
			icon.self_modulate = live_icon.self_modulate

func _compare() -> void:
	if not _region.has_area(): return
	var actual: Image = _viewports[0].get_texture().get_image()
	var expected: Image = _viewports[1].get_texture().get_image()
	if actual == null or expected == null or actual.is_empty() or expected.is_empty():
		identical = false
		return
	var bytes: PackedByteArray = actual.get_data()
	identical = identical and bytes == expected.get_data()
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(bytes)
	var frame_hash: String = digest.finish().hex_encode()
	if pixel_trace.is_empty() or pixel_trace.back() != frame_hash: pixel_trace.append(frame_hash)
	frames += 1
