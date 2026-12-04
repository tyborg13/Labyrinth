extends RefCounted
## Borrows loaded game resources. In particular, ResourceLoader.load() can
## wait for a threaded dependency even when the warmer only wants a reference.

const UiTypography = preload("res://scripts/ui_typography.gd")
const Recipes = preload("res://scripts/canvas_pipeline_recipes.gd")
const Geometry = preload("res://scripts/canvas_pipeline_geometry.gd")
const NATIVE_DRAW_COMPLETE_META := &"prewarm_native_draw_complete"
const SAMPLE_IMAGE_SIZE := Vector2i(24, 24)

static func dependencies(recipe: Dictionary) -> PackedStringArray:
	var paths := PackedStringArray()
	for field: String in ["path", "source"]:
		var path: String = recipe.get(field, "")
		if not path.is_empty(): paths.append(path)
	if recipe.get("draw") == "banner": paths.append(UiTypography.DISPLAY_FONT_PATH)
	return paths

static func dependencies_cached(recipe: Dictionary) -> bool:
	for path: String in dependencies(recipe):
		if not ResourceLoader.has_cached(path): return false
	return true

static func valid(sample: CanvasItem, recipe: Dictionary) -> bool:
	if sample == null: return false
	if sample.material is ShaderMaterial: return (sample.material as ShaderMaterial).shader != null
	return sample.material != null or not (recipe.has("path") or recipe.has("blend"))

static func watch_completion(sample: CanvasItem) -> void:
	# Geometry places its witness after its GDScript draw commands. Labels
	# and meshes submit their commands in native CanvasItem drawing code.
	if not sample is Geometry:
		sample.draw.connect(sample.set_meta.bind(NATIVE_DRAW_COMPLETE_META, true), CONNECT_ONE_SHOT)

static func draw_completed(sample: CanvasItem) -> bool:
	if sample is Geometry: return sample.draw_complete
	return sample.has_meta(NATIVE_DRAW_COMPLETE_META)

static func build(recipe: Dictionary, sample_texture: Texture2D, draw_witness: Callable = Callable()) -> CanvasItem:
	var path: String = recipe.get("path", "")
	var resource: Resource = ResourceLoader.get_cached_ref(path) if not path.is_empty() else null
	if not path.is_empty() and resource == null: return null
	var shape: String = recipe.get("draw", "texture_rect")
	var source: Resource
	if recipe.has("source"):
		source = ResourceLoader.get_cached_ref(recipe["source"])
		if source == null: return null
		if recipe.get("source_factory") == "impact_flash_shader":
			source = preload("res://scripts/combat_pacing.gd").impact_flash_shader(source)
			if source == null: return null

	var sample: CanvasItem
	match shape:
		"surface":
			var particle: MeshInstance2D = resource.new()
			particle.configure(Geometry.BOX.get_center(), Geometry.BOX.size, 0.0, Color.WHITE)
			particle.texture = sample_texture
			Geometry.witness_mesh(particle, draw_witness)
			return particle
		"electric":
			return Geometry.electric(resource, draw_witness)
		"banner":
			var font := ResourceLoader.get_cached_ref(UiTypography.DISPLAY_FONT_PATH) as Font
			if font == null: return null
			var label := Label.new()
			label.text = Recipes.COVER_MESSAGE + "..."
			label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
			label.add_theme_font_override("font", font)
			UiTypography.set_label_size(label, UiTypography.role_size(UiTypography.ROLE_BANNER))
			label.add_theme_constant_override("outline_size", recipe.get("outline_size", Recipes.COVER_OUTLINE_SIZE))
			if draw_witness.is_valid():
				label.draw.connect(func() -> void:
					draw_witness.call("glyph_quads", {"msdf": font.multichannel_signed_distance_field, "outline": label.get_theme_constant("outline_size") > 0}))
			sample = label
		_:
			sample = Geometry.build(shape, sample_texture, draw_witness)
	if recipe.has("blend"):
		var canvas_material := CanvasItemMaterial.new()
		canvas_material.blend_mode = recipe["blend"]
		sample.material = canvas_material
	elif resource != null:
		var shader: Shader = resource as Shader
		if recipe.has("factory"):
			shader = resource.call(recipe["factory"], source) if source != null else resource.call(recipe["factory"])
		if shader == null:
			sample.free()
			return null
		var shader_material := ShaderMaterial.new()
		shader_material.shader = shader
		if recipe.get("factory") == "portrait_shader":
			shader_material.set_shader_parameter("coverage", sample_texture)
			shader_material.set_shader_parameter("coverage_bit", 1)
		for parameter: String in recipe.get("parameters", {}):
			shader_material.set_shader_parameter(parameter, recipe["parameters"][parameter])
		if recipe.get("factory") == "silhouette_shader":
			shader_material.set_shader_parameter("art", sample_texture)
		sample.material = shader_material
		for parameter: String in recipe.get("instance_parameters", {}):
			sample.set_instance_shader_parameter(parameter, recipe["instance_parameters"][parameter])
	return sample

static func texture_for_samples() -> ImageTexture:
	var image := Image.create_empty(SAMPLE_IMAGE_SIZE.x, SAMPLE_IMAGE_SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	return ImageTexture.create_from_image(image)
