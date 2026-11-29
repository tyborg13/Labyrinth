extends RefCounted
## Report baked source-space pools against the actual source textures.
const Source = preload("res://scripts/dragon_body_fx/source.gd")
const Surface = preload("res://scripts/dragon_body_fx/surface.gd")
const Pools = preload("res://scripts/dragon_body_fx/pools.gd")
const ATLAS_WIDTH: int = 640
const ATLAS_MARGIN: int = 4
const ATLAS_BACKGROUND := Color("#221f27")
const OVERLAY_INK := Color.MAGENTA

static func by_part(pools: Array[Pools.Pool]) -> Dictionary:
	var entries: Dictionary
	for pool: Pools.Pool in pools: entries[pool.surface.part.name] = pool.cells
	return entries

static func atlas(surfaces: Array[Surface], entries: Dictionary, path: String, check: Callable) -> Dictionary:
	var cursor := Vector2i(ATLAS_MARGIN, ATLAS_MARGIN)
	var tallest: int = 0
	var rects: Dictionary
	for surface: Surface in surfaces:
		var part: Source.Part = surface.part
		if cursor.x + part.size.x + ATLAS_MARGIN > ATLAS_WIDTH:
			cursor = Vector2i(ATLAS_MARGIN, cursor.y + tallest + ATLAS_MARGIN)
			tallest = 0
		rects[part.name] = Rect2i(cursor, part.size)
		cursor.x += part.size.x + ATLAS_MARGIN
		tallest = maxi(tallest, part.size.y)
	var sheet := Image.create_empty(ATLAS_WIDTH, cursor.y + tallest + ATLAS_MARGIN, false, Image.FORMAT_RGBA8)
	sheet.fill(ATLAS_BACKGROUND)
	var counts: Dictionary
	var total: int = 0
	for surface: Surface in surfaces:
		var part: Source.Part = surface.part
		var source: Image = Source.original_image(part.path)
		if not check.call(source != null, "Read overlay source " + part.path): continue
		source.convert(Image.FORMAT_RGBA8)
		var cells: PackedInt32Array = entries.get(part.name, PackedInt32Array())
		for index: int in cells: source.set_pixelv(part.cell(index), OVERLAY_INK)
		counts[part.name] = cells.size()
		total += cells.size()
		var rect: Rect2i = rects[part.name]
		sheet.blend_rect(source, Rect2i(Vector2i.ZERO, part.size), rect.position)
		rects[part.name] = [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
	check.call(sheet.save_png(path) == OK, "Write " + path)
	return {"counts": counts, "total": total, "path": path, "atlas": rects}

static func check_lower_edge(surfaces: Array[Surface], pools: Pools, source: Dictionary, check: Callable) -> void:
	var owners: Dictionary
	var top: int = 2147483647
	var bottom: int = -2147483648
	for surface: Surface in surfaces:
		var part: Source.Part = surface.part
		var image: Image = Source.original_image(part.path)
		if not check.call(image != null, "Read silhouette source " + part.path): return
		image.convert(Image.FORMAT_RGBA8)
		var pixels: PackedByteArray = image.get_data()
		for index: int in part.size.x * part.size.y:
			if pixels[index * 4 + 3] <= Source.OPAQUE_ALPHA_BYTE: continue
			var pixel: Vector2i = part.bind_offset + part.cell(index)
			owners[pixel] = part
			top = mini(top, pixel.y)
			bottom = maxi(bottom, pixel.y)
	var emitted: Dictionary
	for pool: Pools.Pool in pools.lower_edge:
		var part: Source.Part = pool.surface.part
		for index: int in pool.cells:
			var pixel: Vector2i = part.bind_offset + part.cell(index)
			check.call(not emitted.has(pixel), "Lower-edge has one owner")
			emitted[pixel] = part
	var expected: Dictionary
	var band: Array = source["lower_edge_band"]
	for pixel: Vector2i in owners:
		var fraction: float = inverse_lerp(top, bottom, pixel.y)
		if fraction < float(band[0]) or fraction > float(band[1]) or owners.has(pixel + Vector2i.DOWN): continue
		var part: Source.Part = owners[pixel]
		var local: Vector2i = pixel - part.bind_offset
		if not part.mesh.is_empty() and part.faces[local.y * part.size.x + local.x] < 0: continue
		expected[pixel] = part
	check.call(not emitted.is_empty() and emitted == expected, "Lower edge matches the band-limited opaque silhouette and frontmost owner")

static func check_inside(pools: Pools, min_width: int, check: Callable) -> void:
	check.call(not pools.inside.is_empty(), "Wind has an eligible interior")
	for pool: Pools.Pool in pools.inside:
		var part: Source.Part = pool.surface.part
		var image: Image = Source.original_image(part.path)
		if not check.call(image != null, "Read eroded interior source " + part.path): continue
		image.convert(Image.FORMAT_RGBA8)
		var pixels: PackedByteArray = image.get_data()
		var valid: bool = part.interior_width >= min_width
		for index: int in pool.cells:
			var cell: Vector2i = part.cell(index)
			for y: int in range(cell.y - 1, cell.y + 2):
				for x: int in range(cell.x - 1, cell.x + 2):
					valid = valid and x >= 0 and y >= 0 and x < part.size.x and y < part.size.y
					valid = valid and pixels[(y * part.size.x + x) * 4 + 3] > Source.OPAQUE_ALPHA_BYTE
		check.call(valid, "Wind interior is eroded and meets the minimum width for " + part.name)
