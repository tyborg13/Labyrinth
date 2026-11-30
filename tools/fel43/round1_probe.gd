extends SceneTree

# Review diagnostics for the temporary projects mounted by counts.py.
const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Crawler = preload("res://scripts/crawler_cutout/renderer.gd")
const Outline = preload("res://scripts/board_occlusion_silhouettes.gdshader")
const Model = preload("res://tools/fel43/count_model.gd")
const Stats = Sources.MotionCounts
const SIZE := Vector2i(9, 9)
const SHIFT := 2.0

var _model := Model.new()
var _failures: int = 0
var _checks: int = 0
var _host: Node
var _masks: Sources.HoleMasks
var _actor: Node
var _view: SubViewport
var _rim: Sprite2D

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_mesh()
	for field: StringName in [&"polygon", &"uv"]: _packed_geometry(field)
	for fixture: String in ["texture_only", "reentrant", "unknown_slot", "source_first"]:
		_atlas(fixture)
	for mode: int in [SubViewport.UPDATE_WHEN_VISIBLE, SubViewport.UPDATE_WHEN_PARENT_VISIBLE,
			SubViewport.UPDATE_DISABLED, SubViewport.UPDATE_ONCE, SubViewport.UPDATE_ALWAYS]:
		_update_mode(mode)
	_unobserved_pose()
	_tint(false)
	_tint(true)
	print("FEL43 R1_REVIEW checks=%d failures=%d %s" % [_checks, _failures, _status(_failures == 0)])
	quit(int(_failures > 0))

func _setup() -> void:
	_host = Node.new()
	root.add_child(_host)
	_masks = Sources.HoleMasks.new()
	_host.add_child(_masks)
	_actor = Crawler.new()
	_actor.defer_rig_build = true
	_actor.set_process(false)

func _attach_actor() -> void:
	_host.add_child(_actor)
	_view = _actor.viewport
	_view.size = SIZE

func _bind_rim() -> void:
	_rim = Sprite2D.new()
	var ink := ShaderMaterial.new()
	ink.shader = Outline
	ink.set_shader_parameter("rim_color", Color.WHITE)
	_rim.material = ink
	_host.add_child(_rim)
	_masks.bind(_rim, {"texture": _view.get_texture(), "renderer": _actor})

func _step(mode: int = SubViewport.UPDATE_ONCE) -> Vector3i:
	_view.render_target_update_mode = mode
	_model.begin()
	_masks.sample()
	return Vector3i(Stats.computes, Stats.forced, Stats.hits)

func _mesh() -> void:
	_setup()
	_attach_actor()
	_bind_rim()
	var mesh := _quad()
	_view.add_child(mesh)
	var original: Array[PackedInt32Array]
	original.append(PackedInt32Array([0, 1, 2, 3]))
	var intermediate: Array[PackedInt32Array]
	intermediate.append(PackedInt32Array([0, 1, 2]))
	mesh.polygons = original
	var first: Vector3i = _step()
	mesh.polygons = intermediate
	var second: Vector3i = _step()
	var edited: PackedInt32Array = original[0]
	edited[0] = 1
	original[0] = edited
	mesh.polygons = original
	var third: Vector3i = _step()
	var passed: bool = first == Vector3i(1, 1, 0) and second == first and third == first
	_report("MESH", "first=%s intermediate=%s edited=%s" % [first, second, third], passed)
	_host.free()

func _packed_geometry(field: StringName) -> void:
	_setup()
	_attach_actor()
	_bind_rim()
	var mesh := _quad()
	_view.add_child(mesh)
	var authored: PackedVector2Array = mesh.get(field)
	mesh.set(field, authored)
	_step()
	mesh.position.x = SHIFT
	_step()
	mesh.position.x = 0.0
	authored[0] = Vector2.ONE
	mesh.set(field, authored)
	var actual: Vector3i = _step()
	_report("PACKED", "field=%s edited=%s" % [field, actual], actual == Vector3i(1, 1, 0))
	_host.free()

func _atlas(fixture: String) -> void:
	_setup()
	var atlas := Sources.BodyAtlas.new()
	if fixture == "source_first":
		_attach_actor()
		_masks.sample()
	if fixture == "reentrant":
		atlas.tree_entered.connect(_attach_actor)
	_host.add_child(atlas)
	if fixture != "reentrant" and fixture != "source_first": _attach_actor()
	var slot := {"texture": _view.get_texture()}
	if fixture == "texture_only":
		var wrapped := AtlasTexture.new()
		wrapped.atlas = _view.get_texture()
		wrapped.region = Rect2(Vector2.ZERO, Vector2(SIZE))
		slot["texture"] = wrapped
	if fixture == "reentrant": slot["renderer"] = _actor
	atlas.sync({"body": slot}, func(_sizes: Dictionary) -> Dictionary:
		return {"size": SIZE, "regions": {"body": Rect2i(Vector2i.ZERO, SIZE)}})
	if fixture == "unknown_slot":
		var other := Sprite2D.new()
		other.texture = _view.get_texture()
		atlas.add_child(other)
	# Round 0 supplied an optional roster. Round 1 observes all active
	# BodyAtlas instances, including those between tree_entered and node_added.
	if "body_atlases" in _masks:
		_masks.set("body_atlases", func() -> Array[Sources.BodyAtlas]:
			var atlases: Array[Sources.BodyAtlas]
			atlases.append(atlas)
			return atlases)
	_bind_rim()
	var body := _quad()
	_view.add_child(body)
	_step()
	body.position.x = SHIFT
	_step()
	body.position.x = 0.0
	var actual: Vector3i = _step()
	var expected := Vector3i(0, 0, 1) if fixture == "source_first" else Vector3i(1, 1, 0)
	var detected: bool = atlas.samples_view(_view)
	var passed: bool = actual == expected and (fixture != "texture_only" or detected)
	_report("ATLAS", "fixture=%s texture_detected=%s revisited=%s" % [fixture, detected, actual], passed)
	_host.free()

func _update_mode(mode: int) -> void:
	_setup()
	_attach_actor()
	_bind_rim()
	var body := _quad()
	_view.add_child(body)
	_step()
	body.position.x = SHIFT
	_step()
	body.position.x = 0.0
	var actual: Vector3i = _step(mode)
	var unconditional: bool = mode == SubViewport.UPDATE_ONCE or mode == SubViewport.UPDATE_ALWAYS
	var expected := Vector3i(0, 0, 1) if unconditional else Vector3i(1, 1, 0)
	_report("MODE", "mode=%d revisited=%s" % [mode, actual], actual == expected)
	_host.free()

func _unobserved_pose() -> void:
	_setup()
	_attach_actor()
	_bind_rim()
	var body := _quad()
	_view.add_child(body)
	_step(SubViewport.UPDATE_WHEN_VISIBLE)
	_rim.hide()
	body.position.x = SHIFT
	var hidden: Vector3i = _step()
	_rim.show()
	body.position.x = 0.0
	var revealed: Vector3i = _step(SubViewport.UPDATE_WHEN_VISIBLE)
	_report("UNOBSERVED", "hidden=%s revealed=%s" % [hidden, revealed],
		hidden == Vector3i.ZERO and revealed == Vector3i(1, 1, 0))
	_host.free()

func _tint(inherited: bool) -> void:
	_setup()
	_attach_actor()
	_bind_rim()
	var parent := Node2D.new()
	_view.add_child(parent)
	var body := _quad()
	parent.add_child(body)
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; void fragment() { COLOR.a *= COLOR.r; }"
	var ink := ShaderMaterial.new()
	ink.shader = shader
	if inherited:
		parent.material = ink
		body.use_parent_material = true
	else:
		body.material = ink
	_step()
	body.position.x = SHIFT
	_step()
	body.position.x = 0.0
	var cyan := Color(0.0, 1.0, 1.0, 1.0)
	if inherited: parent.modulate = cyan
	else: body.self_modulate = cyan
	var actual: Vector3i = _step()
	_report("RGB", "inherited=%s revisited=%s" % [inherited, actual], actual == Vector3i(1, 1, 0))
	_host.free()

static func _quad() -> Polygon2D:
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2.ZERO, Vector2(8, 0), Vector2(8, 8), Vector2(0, 8)])
	body.uv = body.polygon
	return body

func _report(case_name: String, details: String, passed: bool) -> void:
	_checks += 1
	_failures += int(not passed)
	print("FEL43 R1_%s %s %s" % [case_name, details, _status(passed)])

static func _status(passed: bool) -> String:
	return "PASS" if passed else "FAIL"
