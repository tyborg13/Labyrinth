extends SceneTree

const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Crawler = preload("res://scripts/crawler_cutout/renderer.gd")
const SIZE := Vector2i(1920, 1080)
const MASK_SIZE := Vector2i(9, 9)
const MASK_PLACEMENT := Vector2i(240, 240)
const MASK_ZOOM := 32
const PIXEL_MIDPOINT := 16
const VISIBLE_SAMPLE := MASK_PLACEMENT + Vector2i(3, 4) * MASK_ZOOM + Vector2i.ONE * PIXEL_MIDPOINT
const SAMPLES := 12
const OUTPUT := "user://probes/fel38/"
const ATLAS_PLACEMENT := Vector2i(680, 240)
const BORDER_PIXEL := Vector2i(2, 2)
const ATLAS_SAMPLE := ATLAS_PLACEMENT + BORDER_PIXEL * MASK_ZOOM + Vector2i.ONE * PIXEL_MIDPOINT

class RigOwner extends Node:
	var viewport: SubViewport
	var rigs: Dictionary
	var facing: String = "front"
	var mirrored: bool = false
	var reduced_motion: bool = false

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_factor = 1.0
	var recent_idle: bool = "--recent-idle" in OS.get_cmdline_user_args()
	var owner: Node
	var view: SubViewport
	if recent_idle:
		owner = Crawler.new()
		root.add_child(owner)
		owner.set_process(false)
		view = owner.viewport
		for item: CanvasItem in owner.rigs.values(): item.hide()
	else:
		owner = RigOwner.new()
		root.add_child(owner)
		view = SubViewport.new()
	view.size = MASK_SIZE
	view.disable_3d = true
	view.transparent_bg = true
	view.world_2d = World2D.new()
	if not recent_idle:
		owner.add_child(view)
		owner.viewport = view
	var rig := Node2D.new()
	view.add_child(rig)
	owner.rigs = {"front": rig}
	var body := Sprite2D.new()
	body.centered = false
	rig.add_child(body)
	var ring := Image.create_empty(MASK_SIZE.x, MASK_SIZE.y, false, Image.FORMAT_RGBA8)
	ring.fill_rect(Rect2i(1, 2, 7, 6), Color.WHITE)
	ring.fill_rect(Rect2i(2, 3, 5, 4), Color.TRANSPARENT)
	var closed: ImageTexture = _texture(ring)
	var open: Image = ring.duplicate()
	open.set_pixelv(BORDER_PIXEL, Color.TRANSPARENT)
	var opened: ImageTexture = _texture(open)
	body.texture = closed
	var mask_pass := Sources.HoleMasks.new()
	root.add_child(mask_pass)
	var mask_preview := Sprite2D.new()
	mask_preview.centered = false
	mask_preview.texture = closed
	mask_preview.position = Vector2(MASK_PLACEMENT)
	mask_preview.scale = Vector2.ONE * MASK_ZOOM
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform sampler2D body_holes : filter_nearest, repeat_disable;
uniform bool body_rim = false;
uniform vec4 rim_color : source_color = vec4(1.0);
void fragment() {
	float hole = body_rim ? texture(body_holes, UV).r : 0.5;
	COLOR = vec4(vec3(hole), 1.0) * rim_color;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("rim_color", Color.WHITE)
	mask_preview.material = material
	root.add_child(mask_preview)
	mask_pass.bind(mask_preview, {"texture": view.get_texture(), "renderer": owner})
	var dry: bool = DisplayServer.get_name() == "headless"
	if recent_idle:
		# Witness the source in a frame before attaching its dependent atlas.
		if not dry: await RenderingServer.frame_post_draw
		_attach_atlas(owner, view)

	if dry:
		print("FEL38 SAME_FRAME headless_fixture=ready")
		mask_pass.software_proof = true
		var mismatches: int = 0
		var mask_pixel := Vector2i(3, 4)
		for frame: int in SAMPLES:
			var enclosed: bool = frame % 2 == 0
			body.texture = closed if enclosed else opened
			mask_pass.sample()
			var mask: Texture2D = material.get_shader_parameter("body_holes")
			if mask == null or not is_equal_approx(mask.get_image().get_pixelv(mask_pixel).r, float(enclosed)):
				mismatches += 1
		print("FEL38 SAME_FRAME headless_samples=%d mismatches=%d %s" %
			[SAMPLES, mismatches, "PASS" if mismatches == 0 else "FAIL"])
		root.remove_child(mask_pass)
		mask_pass.free()
		quit(int(mismatches != 0))
		return
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	var mismatches: int = 0
	var builds: int = mask_pass.builds
	for frame: int in SAMPLES:
		await process_frame
		var enclosed: bool = frame % 2 == 0
		body.texture = closed if enclosed else opened
		if recent_idle: owner.set("_pose_signature", [enclosed])
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		var observed: float = image.get_pixelv(VISIBLE_SAMPLE).r
		mismatches += int(not is_equal_approx(observed, float(enclosed)))
		if recent_idle: mismatches += int((image.get_pixelv(ATLAS_SAMPLE).r > 0.5) != enclosed)
		if frame < 2:
			var path: String = OUTPUT.path_join("fel38-mask-%s.png" % ("closed" if enclosed else "open"))
			if image.save_png(path) != OK: mismatches += 1
			print(ProjectSettings.globalize_path(path))
	print("FEL38 SAME_FRAME frames=%d mismatches=%d %s" % [SAMPLES, mismatches, "PASS" if mismatches == 0 else "FAIL"])
	if recent_idle:
		var writes: int = mask_pass.builds - builds
		# The first closed pose may already have been drawn while the probe
		# waited for its first process signal.
		var passed: bool = mismatches == 0 and mask_pass._gpu and writes in [1, 2]
		print("FEL43 SAME_FRAME_RECENT frames=%d builds=%d atlas_mismatches=%d %s" %
			[SAMPLES, writes, mismatches, "PASS" if passed else "FAIL"])
		if not passed: mismatches += 1
	root.remove_child(mask_pass)
	mask_pass.free()
	quit(int(mismatches != 0))

func _attach_atlas(owner: Node, view: SubViewport) -> void:
	var atlas := Sources.BodyAtlas.new()
	root.add_child(atlas)
	var draw := {"texture": view.get_texture(), "renderer": owner}
	atlas.sync({"probe": draw}, func(_sizes: Dictionary) -> Dictionary:
		return {"size": MASK_SIZE, "regions": {"probe": Rect2i(Vector2i.ZERO, MASK_SIZE)}})
	var preview := Sprite2D.new()
	preview.centered = false
	preview.texture = atlas.get_texture()
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.position = Vector2(ATLAS_PLACEMENT)
	preview.scale = Vector2.ONE * MASK_ZOOM
	root.add_child(preview)

static func _texture(image: Image) -> ImageTexture:
	var texture := ImageTexture.create_from_image(image)
	texture.set_meta("gear_rest_image", image)
	return texture
