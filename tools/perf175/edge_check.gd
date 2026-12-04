extends SceneTree
## Disposable parity check for the measured edge conversion. Reference is the
## release per-pixel dilation, including threshold, corners, padding and RGBA.
const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const WIDTHS := [1, 2, 6, 7, 8, 9, 15, 16, 17, 31, 32, 33, 256, 347]
const HEIGHTS := [1, 2, 9, 383]
const ALPHAS := [0, 1, 126, 127, 128, 129, 254, 255]
const FIXTURE_SEED := 175

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = FIXTURE_SEED
	var checks: int = 0
	var failures: int = 0
	for width: int in WIDTHS:
		for height: int in HEIGHTS:
			for pattern: int in range(-1, ALPHAS.size()):
				var pixels := PackedByteArray()
				pixels.resize(width * height * 4)
				for offset: int in range(3, pixels.size(), 4):
					pixels[offset] = ALPHAS[pattern] if pattern >= 0 else ALPHAS[rng.randi_range(0, ALPHAS.size() - 1)]
				var source := Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, pixels)
				var reference: Image = _legacy(source)
				var candidate: Image = Alpha.occluder_edge_image(source)
				checks += 1
				if reference.get_size() == candidate.get_size() and reference.get_data() == candidate.get_data(): continue
				failures += 1
				printerr("PERF175 EDGE mismatch size=%s pattern=%d" % [source.get_size(), pattern])
	print("PERF175 EDGE %s checks=%d failures=%d" % ["PASS" if failures == 0 else "FAIL", checks, failures])
	quit(0 if failures == 0 else 1)

static func _legacy(image: Image) -> Image:
	var size: Vector2i = image.get_size()
	var padded: Vector2i = size + Vector2i(2, 2)
	var source: PackedByteArray = image.get_data()
	var result := PackedByteArray()
	result.resize(padded.x * padded.y * 4)
	for y: int in size.y:
		for x: int in size.x:
			if source[(y * size.x + x) * 4 + 3] < 128: continue
			var center: int = ((y + 1) * padded.x + x + 1) * 4 + 3
			result[center] = 1
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					var neighbor: int = center + (dy * padded.x + dx) * 4
					if result[neighbor] == 0: result[neighbor] = 255
	for alpha: int in range(3, result.size(), 4):
		if result[alpha] == 1: result[alpha] = 0
		elif result[alpha] == 255:
			result[alpha - 3] = 15
			result[alpha - 2] = 11
			result[alpha - 1] = 10
	return Image.create_from_data(padded.x, padded.y, false, Image.FORMAT_RGBA8, result)
