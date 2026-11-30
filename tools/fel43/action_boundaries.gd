extends SceneTree

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Round2 = preload("res://fel43_reference_alpha.gd")
const TEXELS := Vector2i(8, 8)
const TARGET := Vector2i(8, 8)
const TRIALS := 2048
const SEED := 4303
const ALPHAS := [0, 0, 1, 64, 127, 128, 191, 255, 255]
const OPACITIES := [0.25, 0.49, 0.5, 0.51, 0.75, 1.0]
const OFFSETS := [0.0, -0.00001, 0.00001, -0.25, 0.25, -0.5, 0.5, -1.0, 1.0]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var image := Image.create_empty(TEXELS.x, TEXELS.y, false, Image.FORMAT_RGBA8)
	for y: int in TEXELS.y:
		for x: int in TEXELS.x: image.set_pixel(x, y, Color8(0, 0, 0, ALPHAS[rng.randi_range(0, ALPHAS.size() - 1)]))
	var old := Round2.ActionRaster.new()
	var fresh := Alpha.ActionRaster.new()
	for step: int in TRIALS:
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		var faces := PackedInt32Array()
		for index: int in 12:
			points.append(_near_sample(rng, TARGET) / Alpha.MASK_SCALE)
			uv.append(_near_sample(rng, TEXELS))
			faces.append(index)
		var strength: float = OPACITIES[step % OPACITIES.size()]
		_reset(old)
		_reset(fresh)
		for index: int in range(0, faces.size(), 3):
			var p: Vector2 = points[index]
			var t: Vector2 = uv[index]
			old._stamp(image, p, points[index + 1] - p, points[index + 2] - p,
				t, uv[index + 1] - t, uv[index + 2] - t, strength)
		var topology := Alpha.ActionRaster.Topology.new()
		topology.triangles = faces
		if not fresh._stamp_classified(topology, image, points, uv, strength):
			push_error("FEL43 boundary case unexpectedly declined at trial %d" % step)
			quit(1)
			return
		fresh._finish_raster_queue()
		if old._solid != fresh._solid:
			push_error("FEL43 boundary bits differ at trial %d" % step)
			quit(1)
			return
		for index: int in old._solid.size():
			if old._solid[index] == 0 and old._alpha[index] != fresh._alpha[index]:
				push_error("FEL43 boundary partial alpha differs at trial %d pixel %d" % [step, index])
				quit(1)
				return
	print("FEL43 ACTION_BOUNDARIES trials=%d changed=0 PASS" % TRIALS)
	quit()

func _near_sample(rng: RandomNumberGenerator, dimensions: Vector2i) -> Vector2:
	return Vector2(rng.randi_range(-1, dimensions.x) + 0.5 + OFFSETS[rng.randi_range(0, OFFSETS.size() - 1)],
		rng.randi_range(-1, dimensions.y) + 0.5 + OFFSETS[rng.randi_range(0, OFFSETS.size() - 1)])

func _reset(raster: RefCounted) -> void:
	raster.size = TARGET
	raster._solid.resize(TARGET.x * TARGET.y)
	raster._solid.fill(0)
	raster._alpha.resize(TARGET.x * TARGET.y)
	raster._alpha.fill(0.0)
	raster._occupied.clear()
