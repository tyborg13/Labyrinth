extends RefCounted
## Swap only the old checker shader onto the same frozen board. Whole
## cross-worktree frames also contain unrelated hand and RunScene changes.

const SECTIONS := ["CONTENT_MASK_CODE", "CONTENT_FRAGMENT_START", "CONTENT_FRAGMENT_END"]
var _legacy: Dictionary = {}
var _checked: int = 0

func compare(scene: Node, output: String) -> bool:
	var viewport: Viewport = scene.get_viewport()
	var overlay: Node = scene.board_view.get("_occlusion_silhouettes")
	var current: Dictionary = overlay.get_script().get_script_constant_map()
	var original: Script = load("res://tools/fel31/parity_baseline.gd")
	if original == null: return false
	var previous: Dictionary = original.get_script_constant_map()
	var swapped: Dictionary = {}
	for screen: Dictionary in overlay._content_tiles.values():
		if screen.get("attack_layer", -1) >= 0:
			push_error("FEL31 selected no-window moment has active attack paint")
			return false
		for canvas: CanvasItem in _canvases(screen):
			var ink: ShaderMaterial = canvas.material
			if not _legacy.has(ink.shader):
				var shader := Shader.new()
				var code: String = ink.shader.code
				for name: String in SECTIONS:
					if not code.contains(current[name]): return false
					code = code.replace(current[name], previous[name])
				shader.code = code
				_legacy[ink.shader] = shader
			var reference := ShaderMaterial.new()
			reference.shader = _legacy[ink.shader]
			# The current and original uniforms agree except for the new
			# attack subject, which is inactive in this comparison.
			for uniform: Dictionary in ink.shader.get_shader_uniform_list():
				var name: String = uniform["name"]
				if name not in ["attack_layer", "include_attack_base"]:
					reference.set_shader_parameter(name, ink.get_shader_parameter(name))
			swapped[canvas] = [ink, reference]
	var was_paused: bool = scene.get_tree().paused
	var was_blocked: bool = RenderingServer.is_blocking_signals()
	scene.get_tree().paused = true
	RenderingServer.set_block_signals(true)
	var branch: Image = _read(viewport)
	for canvas: CanvasItem in swapped: canvas.material = swapped[canvas][1]
	var base: Image = _read(viewport)
	for canvas: CanvasItem in swapped: canvas.material = swapped[canvas][0]
	var control: Image = _read(viewport)
	RenderingServer.set_block_signals(was_blocked)
	scene.get_tree().paused = was_paused
	if branch == null or base == null or control == null: return false
	var same: bool = branch.get_data() == base.get_data() and branch.get_data() == control.get_data()
	if not same:
		branch.save_png(output + "-branch.png")
		base.save_png(output + "-base.png")
		control.save_png(output + "-control.png")
		return false
	_checked += 1
	if _checked == 1:
		var witness: String = output + "-identical.png"
		if branch.save_png(witness) != OK: return false
		print(witness)
	print("FEL31 PIXEL_IDENTITY key=%s digests_equal=1" % output.get_file())
	return true


func _canvases(screen: Dictionary) -> Array[CanvasItem]:
	var result: Array[CanvasItem] = [screen["painter"], screen["floor"]]
	for canvas: CanvasItem in screen["object_items"].values(): result.append(canvas)
	for entry: Dictionary in screen["pixel_items"].values(): result.append(entry["canvas"])
	return result


static func _read(viewport: Viewport) -> Image:
	RenderingServer.force_draw(false, 0.0)
	RenderingServer.force_sync()
	var frame: Image = viewport.get_texture().get_image()
	if frame == null or frame.get_size() != Vector2i(1920, 1080): return null
	frame.convert(Image.FORMAT_RGBA8)
	return frame
