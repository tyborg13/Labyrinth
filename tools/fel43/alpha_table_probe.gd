extends SceneTree

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")

func _initialize() -> void:
	var bytes := PackedByteArray()
	bytes.resize(256 * 4)
	for index: int in 256: bytes[index * 4 + 3] = index
	var image := Image.create_from_data(256, 1, false, Image.FORMAT_RGBA8, bytes)
	var levels: PackedFloat32Array = Alpha.ActionRaster._byte_alpha()
	var mismatches: int = 0
	for index: int in 256:
		if levels[index] != image.get_pixelv(Vector2i(index, 0)).a: mismatches += 1
	print("FEL43 ALPHA_TABLE format=RGBA8 values=256 mismatches=%d %s" % [mismatches, "PASS" if mismatches == 0 else "FAIL"])
	quit(int(mismatches != 0))
