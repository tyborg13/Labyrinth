extends SceneTree

const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Model = preload("res://tools/fel43/count_model.gd")
const Outline = preload("res://scripts/board_occlusion_silhouettes.gdshader")
const Stats = Sources.MotionCounts
const SIZE := Vector2i(9, 9)
const SHIFT := 2.0

class SteppedRenderer extends Node:
	var viewport := SubViewport.new()
	var facing: String = "front"
	var mirrored: bool = false
	var reduced_motion: bool = false

	func seed_idle_phase(_seed: int) -> void:
		pass

	func motion_data() -> Dictionary:
		return {"clips": {"idle": {"seconds": 0.5}}}

	func _shown_clip() -> String:
		return "idle"

var _model := Model.new()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var stepped: bool = _stepped(false)
	var order: bool = _stepped(true)
	var material: bool = _canvas_root()
	var failures: int = int(not stepped) + int(not order) + int(not material)
	print("FEL43 R2_REVIEW checks=3 failures=%d %s" % [failures, _status(failures == 0)])
	quit(int(failures != 0))

func _stepped(uncertain_atlas: bool) -> bool:
	var host := Node.new()
	root.add_child(host)
	var masks := Sources.HoleMasks.new()
	host.add_child(masks)
	if uncertain_atlas:
		var atlas := Sources.BodyAtlas.new()
		host.add_child(atlas)
		atlas.add_child(Sprite2D.new())
	var actor := SteppedRenderer.new()
	host.add_child(actor)
	actor.viewport.size = SIZE
	actor.add_child(actor.viewport)
	var body := Sprite2D.new()
	actor.viewport.add_child(body)
	var rim := Sprite2D.new()
	var ink := ShaderMaterial.new()
	ink.shader = Outline
	ink.set_shader_parameter("rim_color", Color.WHITE)
	rim.material = ink
	host.add_child(rim)
	masks.bind(rim, {"texture": actor.viewport.get_texture(), "renderer": actor})
	var first: Vector3i = _step(masks, actor.viewport, SubViewport.UPDATE_ONCE)
	body.position.x = SHIFT
	var second: Vector3i = _step(masks, actor.viewport, SubViewport.UPDATE_ONCE)
	rim.hide()
	var hidden: Vector3i = _step(masks, actor.viewport, SubViewport.UPDATE_DISABLED)
	rim.show()
	body.position.x = 0.0
	var mode: SubViewport.UpdateMode = SubViewport.UPDATE_ONCE if uncertain_atlas else SubViewport.UPDATE_WHEN_VISIBLE
	var reveal: Vector3i = _step(masks, actor.viewport, mode)
	var held: Vector3i = _step(masks, actor.viewport, mode)
	var seeded: bool = first == Vector3i(1, 1, 0) and second == first and hidden == Vector3i.ZERO
	var passed: bool = seeded and reveal == Vector3i(0, 1, 1) and held.x == 0 and held.y == 0
	print("FEL43 STEPPED atlas_uncertain=%s first=%s other=%s unused=%s reveal=%s held=%s %s" %
		[uncertain_atlas, first, second, hidden, reveal, held, _status(passed)])
	host.free()
	return passed

func _step(masks: Sources.HoleMasks, view: SubViewport, mode: SubViewport.UpdateMode) -> Vector3i:
	view.render_target_update_mode = mode
	_model.begin()
	masks.sample()
	return Vector3i(Stats.computes, Stats.forced, Stats.hits)

func _canvas_root() -> bool:
	var view := SubViewport.new()
	root.add_child(view)
	var item := Sprite2D.new()
	item.top_level = true
	item.use_parent_material = true
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; uniform float opacity; void fragment() { COLOR.a *= opacity; }"
	var ink := ShaderMaterial.new()
	ink.shader = shader
	ink.set_shader_parameter("opacity", 1.0)
	item.material = ink
	view.add_child(item)
	var inputs := Sources.RasterInputs.new()
	inputs.refresh(view, null)
	var before: int = inputs.revision
	ink.set_shader_parameter("opacity", 0.0)
	inputs.refresh(view, null)
	var passed: bool = inputs.revision == before + 1
	print("FEL43 CANVAS_ROOT opacity_revisions=%d→%d %s" % [before, inputs.revision, _status(passed)])
	view.free()
	return passed

func _status(passed: bool) -> String:
	return "PASS" if passed else "FAIL"
