extends SceneTree
## Check the raw L8 mask path against the original colour-sampling rule on
## every authored atlas and row. No renderer or fixture textures are needed.

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Sheet = preload("res://scripts/board_ground_fx_sheet.gd")

func _initialize() -> void:
	_check.call_deferred()

func _check() -> void:
	Sheet.prepare_textures()
	var rows: int = Sheet._data["rows"].size()
	var frames: int = Sheet._data["frames"]
	var checked: int = 0
	for sheet: int in Sheet._textures.size():
		var image: Image = Sheet._textures[sheet].get_image()
		var cells: Array = Sheet._data["sizes"][sheet]["frame_cells"]
		var size := Vector2i(int(cells[0]), int(cells[1]))
		if image.get_format() != Image.FORMAT_L8 or image.get_size() != size * Vector2i(frames, rows):
			push_error("PERF173 sheet format differs from the L8 coverage contract")
			quit(1)
			return
		for row: int in rows:
			var region := Rect2i(0, row * size.y, size.x * frames, size.y)
			var actual := Alpha._sheet_coverage(image, region, size, frames)
			if actual != _original_coverage(image, region, size, frames):
				push_error("PERF173 sheet %d row %d coverage differs" % [sheet, row])
				quit(1)
				return
			checked += 1
	if not _check_row_wrap():
		push_error("PERF173 out-of-bounds row coverage wrapped at the image edge")
		quit(1)
		return
	print("PERF173 INDEXED COVERAGE: PASS (%d authored sheet rows matched; 9x2 wrap case passed)" % checked)
	quit()

func _check_row_wrap() -> bool:
	var image := Image.create_empty(9, 2, false, Image.FORMAT_L8)
	image.set_pixel(0, 1, Color.WHITE)
	image.set_pixel(5, 0, Color.WHITE)
	var region := Rect2i(3, 0, 8, 1)
	var expected := PackedByteArray([0, 0, 1, 0, 0, 0, 0, 0])
	return Alpha._sheet_coverage(image, region, region.size, 1) == expected

func _original_coverage(image: Image, region: Rect2i, size: Vector2i, frames: int) -> PackedByteArray:
	var coverage := PackedByteArray()
	coverage.resize(size.x * size.y)
	for y: int in size.y:
		for x: int in size.x:
			for frame: int in frames:
				if image.get_pixel(frame * size.x + x, region.position.y + y).r < 0.5 / 255.0:
					continue
				coverage[y * size.x + x] = 1
				break
	return coverage
