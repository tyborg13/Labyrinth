extends Node
## Shared entry points for the six dragon renderers. Their pose and canvas
## submission stay owned by the existing renderers.
const BodyFx = preload("res://scripts/dragon_body_fx/layer.gd")

var body_fx: BodyFx

func _mount_body_fx(dragon: String) -> void:
	var entry: Dictionary = BodyFx.definition(dragon)
	if entry.is_empty() or not get_parent().has_method("_unit_texture_draw_rect"): return
	var canvas: SubViewport = get("viewport")
	body_fx = BodyFx.new()
	body_fx.name = "DragonBodyFx"
	canvas.add_child(body_fx)
	body_fx.setup(self, dragon, entry)

func _sync_body_fx(reduced: bool, enabled: bool) -> void:
	if is_instance_valid(body_fx): body_fx.set_state(reduced, enabled)

func body_fx_display_texture(body: Texture2D) -> Texture2D:
	if is_instance_valid(body_fx) and body_fx.is_inside_tree() and body == body_fx._viewport.get_texture():
		return body_fx._display.get_texture()
	return body
