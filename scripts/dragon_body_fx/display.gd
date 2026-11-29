extends SubViewport
## Copy the finished body RGBA, then paint the existing particle cells over it.
## The board lights, clips and modulates this result once, in the body slot.
const CopyShader = preload("res://scripts/dragon_body_fx/display.gdshader")

signal rendering_attached

var body: SubViewport
var particles: RID
var _particle_transform := Transform2D.IDENTITY

func setup(source: SubViewport) -> void:
	body = source
	size = body.size
	transparent_bg = true
	disable_3d = true
	use_hdr_2d = body.use_hdr_2d
	msaa_2d = body.msaa_2d
	var copy := Sprite2D.new()
	copy.centered = false
	copy.texture = body.get_texture()
	copy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ink := ShaderMaterial.new()
	ink.shader = CopyShader
	copy.material = ink
	add_child(copy)
	attach_rendering(false)

func _enter_tree() -> void:
	attach_rendering()

func attach_rendering(redraw_body: bool = true) -> void:
	if not is_inside_tree() or not is_instance_valid(body) or particles.is_valid(): return
	_particle_transform = Transform2D.IDENTITY
	particles = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(particles, world_2d.get_canvas())
	RenderingServer.canvas_item_set_z_index(particles, RenderingServer.CANVAS_ITEM_Z_MAX)
	# Keep the rig's node path. The server dependency renders it first.
	RenderingServer.viewport_set_parent_viewport(body.get_viewport_rid(), get_viewport_rid())
	render_target_update_mode = UPDATE_ONCE
	if redraw_body: body.render_target_update_mode = UPDATE_ONCE
	RenderingServer.frame_pre_draw.connect(_sync_body)
	rendering_attached.emit()

func _sync_body() -> void:
	if not is_instance_valid(body): return
	if size != body.size:
		size = body.size
		render_target_update_mode = UPDATE_ONCE
	if body.render_target_update_mode != UPDATE_DISABLED:
		render_target_update_mode = UPDATE_ONCE
		if body.render_target_update_mode == UPDATE_ONCE:
			# The server consumes UPDATE_ONCE without clearing the scene property.
			# Acknowledge the request here and keep this frame's server update.
			body.render_target_update_mode = UPDATE_DISABLED
			RenderingServer.viewport_set_update_mode(body.get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_ONCE)
	var next_transform: Transform2D = body.get_final_transform() * body.canvas_transform
	if next_transform != _particle_transform:
		_particle_transform = next_transform
		RenderingServer.canvas_item_set_transform(particles, _particle_transform)
		render_target_update_mode = UPDATE_ONCE

func _exit_tree() -> void:
	detach_rendering()

func detach_rendering() -> void:
	if not particles.is_valid(): return
	if RenderingServer.frame_pre_draw.is_connected(_sync_body):
		RenderingServer.frame_pre_draw.disconnect(_sync_body)
	RenderingServer.free_rid(particles)
	particles = RID()
	if is_instance_valid(body) and body.is_inside_tree():
		RenderingServer.viewport_set_parent_viewport(body.get_viewport_rid(), get_parent().get_viewport().get_viewport_rid())
