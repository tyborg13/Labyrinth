extends SceneTree

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Gallery = preload("res://tools/fel36/board_case.gd")
# The body FX layer attaches this shader only after its asynchronous mask bake.
const BAKED_BODY_SHADER = preload("res://shaders/dragon_body_glow.gdshader")

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	root.size = Gallery.SIZE
	root.content_scale_size = Gallery.SIZE
	var board: Control = Board.new()
	root.add_child(board)
	board.size = Gallery.SIZE
	var roster: Array = Gallery.Data.enemies().keys()
	roster.append("player")
	roster.sort()
	var shaders: Dictionary = {}
	var renderer_count: int = 0
	for kind: String in roster:
		var unit: Dictionary = Gallery.submit(board, kind, "front")
		if unit.is_empty():
			push_error("TIME census missing actor " + kind)
			quit(1)
			return
		var renderer: Node = board.unit_cutout_renderer(unit)
		if not is_instance_valid(renderer): continue
		renderer_count += 1
		# Include hidden rigs and auxiliary body viewports on the renderer.
		_collect(renderer, shaders, kind)
		if renderer.get_node_or_null("DragonBodyFxDisplay") != null:
			shaders.get_or_add(BAKED_BODY_SHADER, {})[kind] = true
	var offenders: Array[String]
	var inspected: Array[String]
	for shader: Shader in shaders:
		var state := Alpha.ShaderCoverage.new()
		state.refresh(shader)
		var label: String = shader.resource_path if not shader.resource_path.is_empty() else shader.resource_name
		var users: Array = shaders[shader].keys()
		users.sort()
		inspected.append("%s:%s" % [label, ",".join(users)])
		if state.reads_time: offenders.append(label)
	inspected.sort()
	offenders.sort()
	for line: String in inspected: print("FEL38 TIME_SHADER %s" % line)
	print("FEL38 TIME_CENSUS units=%d live_renderers=%d shaders=%d coverage_time=%s %s" %
		[roster.size(), renderer_count, shaders.size(), str(offenders), "PASS" if offenders.is_empty() else "FAIL"])
	board.free()
	quit(int(not offenders.is_empty()))

func _collect(node: Node, shaders: Dictionary, kind: String) -> void:
	if node is CanvasItem:
		var material := Alpha.ShaderCoverage.material_for(node) as ShaderMaterial
		if material != null and material.shader != null:
			shaders.get_or_add(material.shader, {})[kind] = true
	for child: Node in node.get_children(): _collect(child, shaders, kind)
