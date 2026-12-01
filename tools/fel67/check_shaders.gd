extends SceneTree
## Ask Godot to compile the field shader and its production content-mask variant.

const FieldShader = preload("res://shaders/ground_surface_field.gdshader")
const DecalInclude = preload("res://shaders/ground_surface_decals.gdshaderinc")
const Occlusion = preload("res://scripts/board_occlusion_silhouettes.gd")
const ELEMENT_UNIFORMS: PackedStringArray = [
	"fire_atlas", "ice_atlas", "electrified_atlas", "decal_data",
	"fire_ramp", "ice_ramp", "electrified_ramp",
]

func _initialize() -> void:
	var overlay := Occlusion.new()
	var field := ShaderMaterial.new()
	field.shader = FieldShader
	var masked: ShaderMaterial = overlay._content_material(field)
	var required: PackedStringArray = ELEMENT_UNIFORMS.duplicate()
	required.append("content_factors")
	var ok: bool = (
		not DecalInclude.code.is_empty()
		and FieldShader.code.contains("ground_surface_decals.gdshaderinc")
		and _check_uniforms(FieldShader, ELEMENT_UNIFORMS)
		and _check_uniforms(masked.shader, required)
	)
	overlay.free()
	if not ok:
		push_error("TEST RESULT: FAIL pixel ground shader uniforms")
		quit(1)
		return
	print("FEL67 SHADER COMPILE: PASS (field, decals include, content mask; driver=%s)" % RenderingServer.get_current_rendering_driver_name())
	quit()

func _check_uniforms(shader: Shader, expected: PackedStringArray) -> bool:
	var names := PackedStringArray()
	for uniform: Dictionary in shader.get_shader_uniform_list():
		names.append(uniform["name"])
	for name: String in expected:
		if not names.has(name): return false
	return not names.has("rubble_atlas") and not names.has("rubble_ramp")
