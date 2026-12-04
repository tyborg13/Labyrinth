extends RefCounted

# Shared VP4 drawing utilities; no scene ownership. Texture materials expose
# saturation (0..1) and fade_start (0..1, 1 disables the right-edge fade).
const Palette = preload("res://scripts/ui_palette.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const AssetLoader = preload("res://scripts/asset_loader.gd")
const ICON_SHADER_CODE: String = """
shader_type canvas_item;
uniform float saturation = 1.0;
uniform float fade_start = 1.0;
uniform float content_width = 54.0;
varying vec2 local_point;
void vertex() { local_point = VERTEX; }
void fragment() {
	// In a canvas_item fragment, COLOR already holds texture * modulate.
	vec4 pixel = COLOR;
	float grey = dot(pixel.rgb, vec3(0.299, 0.587, 0.114));
	pixel.rgb = mix(vec3(grey), pixel.rgb, saturation);
	if (fade_start < 1.0) { pixel.a *= 1.0 - smoothstep(fade_start, 1.0, local_point.x / content_width); }
	COLOR = pixel;
}
"""
static var _icon_shader: Shader
static var _socket_fill: Texture2D
static var _mipmapped_textures: Dictionary = {}
static var _radial_textures: Dictionary = {}
static var _socket_materials: Dictionary = {}

# Shared by YOUR KIT and the event Health strip.
static func style_kit_health_bar(bar: ProgressBar, tint: Color = Palette.ALLY) -> void:
	var background := StyleBoxFlat.new()
	background.bg_color = Palette.INK_3
	background.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", background)
	var fill := background.duplicate() as StyleBoxFlat
	fill.bg_color = tint
	bar.add_theme_stylebox_override("fill", fill)

static func icon_shader() -> Shader:
	if _icon_shader == null:
		_icon_shader = Shader.new()
		_icon_shader.code = ICON_SHADER_CODE
	return _icon_shader

static func texture_material(fade_start: float = 1.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = icon_shader()
	material.set_shader_parameter("fade_start", fade_start)
	return material

# Socket materials are immutable; state changes select a cached saturation.
static func socket_material(saturation: float = 1.0) -> ShaderMaterial:
	if not _socket_materials.has(saturation):
		var material: ShaderMaterial = texture_material()
		material.set_shader_parameter("saturation", saturation)
		_socket_materials[saturation] = material
	return _socket_materials[saturation] as ShaderMaterial

static func clear_button_style(button: Button) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func label_style(label: Label, font_size: int, color: Color) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", Typography.ui_font())
	Typography.set_label_size(label, font_size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

static func radial_texture(color: Color, end_offset: float = 1.0) -> Texture2D:
	var key: Array = [color, end_offset]
	if _radial_textures.has(key):
		return _radial_textures[key] as Texture2D
	var gradient := Gradient.new()
	gradient.set_color(0, color)
	gradient.set_color(1, Color(color, 0.0))
	gradient.set_offset(1, end_offset)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	_radial_textures[key] = texture
	return texture

static func socket_fill() -> Texture2D:
	if _socket_fill == null:
		_socket_fill = ImageTexture.create_from_image(_socket_fill_image())
	return _socket_fill

static func _socket_fill_image() -> Image:
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y: int in range(128):
		for x: int in range(128):
			var point := Vector2(float(x) + 0.5, float(y) + 0.5) / 128.0
			var distance: float = point.distance_to(Vector2(0.36, 0.34)) / 0.65
			var color: Color = Palette.INK_3.lerp(Palette.INK_0, clampf(distance, 0.0, 1.0))
			color.a = clampf((0.5 - point.distance_to(Vector2(0.5, 0.5))) * 128.0, 0.0, 1.0)
			image.set_pixel(x, y, color)
	return image

# Socket pixels and mipmaps are private CPU data until this caller joins.
static func prepare_initial_assets_for(root: Node, present_frame: Callable, still_active: Callable) -> void:
	var path: String = "res://assets/art/ui/visual_pass_4/medallion_ring.png"
	if _socket_fill != null and _mipmapped_textures.has(path): return
	await AssetLoader.prepare_textures_for(root, {path: false}, present_frame, still_active)
	if not bool(still_active.call()): return
	var source: Image = AssetLoader.load_texture(path).get_image() if not _mipmapped_textures.has(path) else null
	# Headless texture readback can return the renderer's stored image.
	if source != null: source = source.duplicate() as Image
	var result: Variant = await AssetLoader.prepare_cpu_value_for(root, _prepare_socket_images.bind(source, _socket_fill == null), present_frame, still_active)
	if not bool(still_active.call()) or not result is Dictionary: return
	if _socket_fill == null and result.get("fill") != null: _socket_fill = ImageTexture.create_from_image(result["fill"])
	if not _mipmapped_textures.has(path) and result.get("ring") != null: _mipmapped_textures[path] = ImageTexture.create_from_image(result["ring"])

static func _prepare_socket_images(source: Image, needs_fill: bool) -> Dictionary:
	if source != null:
		if source.is_compressed(): source.decompress()
		source.generate_mipmaps()
	return {"ring": source, "fill": _socket_fill_image() if needs_fill else null}

static func mipmapped_texture(path: String) -> Texture2D:
	if not _mipmapped_textures.has(path):
		var source: Texture2D = AssetLoader.load_texture(path)
		if source == null:
			return null
		var image: Image = source.get_image()
		if image.is_compressed():
			image.decompress()
		image.generate_mipmaps()
		_mipmapped_textures[path] = ImageTexture.create_from_image(image)
	return _mipmapped_textures[path] as Texture2D

static func draw_plate(canvas: Control, rect: Rect2, top: Color, bottom: Color, radius: float, border: Color, horizontal: bool = false) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	radius = minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var centers := PackedVector2Array([
		rect.position + Vector2(radius, radius),
		rect.position + Vector2(rect.size.x - radius, radius),
		rect.end - Vector2(radius, radius),
		rect.position + Vector2(radius, rect.size.y - radius),
	])
	for corner: int in range(4):
		for step: int in range(9):
			var angle: float = PI + float(corner) * PI * 0.5 + float(step) * PI / 16.0
			var point: Vector2 = centers[corner] + Vector2.from_angle(angle) * radius
			points.append(point)
			var weight: float = (point.x - rect.position.x) / maxf(rect.size.x, 1.0) if horizontal else (point.y - rect.position.y) / maxf(rect.size.y, 1.0)
			colors.append(top.lerp(bottom, weight))
	canvas.draw_polygon(points, colors)
	var outline := StyleBoxFlat.new()
	outline.bg_color = Color.TRANSPARENT
	outline.border_color = border
	outline.set_border_width_all(maxi(1, roundi(Typography.scaled_value(canvas, 1.0))))
	outline.set_corner_radius_all(roundi(radius))
	outline.anti_aliasing = true
	canvas.draw_style_box(outline, rect)

static func equipment_panel_style(accent: Color, active: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.PREVIEW_INK.lightened(0.06 if active else 0.0)
	style.border_color = accent.lightened(0.22 if active else 0.04)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	# Quiet contact depth; margins, radii and state/rarity accents stay native.
	style.border_blend = true
	style.shadow_color = Palette.PREVIEW_SHADOW
	style.shadow_size = 5
	style.shadow_offset = Vector2(0.0, 2.0)
	return style
