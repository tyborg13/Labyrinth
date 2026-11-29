extends RefCounted
## CPU-only bake owned by one worker until completion. The mask and all
## source pools share the same texel classification, independent of cel look.
const OPAQUE_ALPHA_BYTE: int = 204 # The reference tests alpha > 0.8.
const CARDINAL: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]

class Part extends RefCounted:
	var name: String
	var path: String
	var bind_offset: Vector2i
	var mesh: Dictionary
	var size: Vector2i
	var opaque := PackedByteArray()
	var mask: Image
	var keys := PackedInt32Array()
	var spawn_keys := PackedInt32Array()
	var edges := PackedInt32Array()
	var lower_edges := PackedInt32Array()
	var interior := PackedInt32Array()
	var inside := PackedByteArray()
	var faces := PackedInt32Array()
	var interior_width: int

	func cell(index: int) -> Vector2i:
		@warning_ignore("integer_division")
		return Vector2i(index % size.x, index / size.x)

	func contains(point: Vector2i, cells: PackedByteArray) -> bool:
		return Rect2i(Vector2i.ZERO, size).has_point(point) and cells[point.y * size.x + point.x] != 0

class View extends RefCounted:
	var parts: Array[Part]
	var top: int
	var bottom: int

var views: Dictionary
var elapsed_usec: int

static func shows_glow(glow: Dictionary) -> bool:
	return not glow.is_empty() and glow.get("show", true)

func bake(descriptions: Dictionary, images: Dictionary, glow: Dictionary, needs_interior: bool, needs_lower_edge: bool) -> void:
	var started: int = Time.get_ticks_usec()
	for facing: String in descriptions:
		var view := View.new()
		var owners: Dictionary
		for entry: Dictionary in descriptions[facing]:
			var part: Part = _read_part(entry, images[entry["path"]], glow, needs_interior)
			view.parts.append(part)
			for index: int in range(part.opaque.size()):
				if part.opaque[index] != 0:
					# Sorted back-to-front. The outer edge belongs to the
					# uppermost part at that bind pixel, not a hidden seam.
					owners[part.bind_offset + part.cell(index)] = part
		if not owners.is_empty():
			view.top = int(owners.keys()[0].y)
			view.bottom = view.top
			for pixel: Vector2i in owners:
				view.top = mini(view.top, pixel.y)
				view.bottom = maxi(view.bottom, pixel.y)
				var part: Part = owners[pixel]
				var cell: Vector2i = pixel - part.bind_offset
				var index: int = cell.y * part.size.x + cell.x
				if not owners.has(pixel + Vector2i.UP): part.edges.append(index)
				if needs_lower_edge and not owners.has(pixel + Vector2i.DOWN): part.lower_edges.append(index)
		for part: Part in view.parts:
			part.spawn_keys = part.keys
			if not part.mesh.is_empty() and (not part.keys.is_empty() or not part.edges.is_empty()
					or not part.lower_edges.is_empty() or not part.interior.is_empty()):
				_index_faces(part)
				part.spawn_keys = _painted_cells(part, part.keys)
				part.edges = _painted_cells(part, part.edges)
				part.lower_edges = _painted_cells(part, part.lower_edges)
				part.interior = _painted_cells(part, part.interior)
			part.opaque.clear()
		views[facing] = view
	elapsed_usec = Time.get_ticks_usec() - started

static func original_image(path: String) -> Image:
	# Call on the main thread: imported textures may require render readback.
	# Source PNGs are present in the checkout. The Steam pack exposes the
	# original imported texture at the same path, alongside cel variants.
	var image := Image.new()
	if FileAccess.file_exists(path) and image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
		return image
	var texture: Texture2D = ResourceLoader.load(path, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	return texture.get_image() if texture != null else null

static func _read_part(entry: Dictionary, image: Image, glow: Dictionary, needs_interior: bool) -> Part:
	var part := Part.new()
	part.name = entry["name"]
	part.path = entry["path"]
	part.bind_offset = entry["offset"]
	part.mesh = entry["mesh"]
	if image == null or image.is_empty(): return part
	part.size = image.get_size()
	var count: int = part.size.x * part.size.y
	part.opaque.resize(count)
	if needs_interior: part.inside.resize(count)
	var has_key: bool = not glow.is_empty()
	var show_glow: bool = shows_glow(glow)
	var mask := PackedByteArray()
	if show_glow: mask.resize(count)
	image.convert(Image.FORMAT_RGBA8)
	var pixels: PackedByteArray = image.get_data()
	var hue: Array = glow.get("hue", [])
	var sat_min: float = glow.get("sat_min", 0.0)
	var val_min: float = glow.get("val_min", 0.0)
	for index: int in count:
		var rgba: int = index * 4
		if pixels[rgba + 3] <= OPAQUE_ALPHA_BYTE: continue
		part.opaque[index] = 1
		if has_key and _keyed(pixels[rgba], pixels[rgba + 1], pixels[rgba + 2], hue, sat_min, val_min):
			if show_glow: mask[index] = 255
			part.keys.append(index)
	if show_glow and not part.keys.is_empty():
		_bake_halo(part, mask, int(glow["halo_radius"]))
		part.mask = Image.create_from_data(part.size.x, part.size.y, false, Image.FORMAT_R8, mask)
	if needs_interior: _erode_interior(part)
	return part

static func _keyed(red: int, green: int, blue: int, hue: Array, sat_min: float, val_min: float) -> bool:
	var value: int = maxi(red, maxi(green, blue))
	if float(value) / 255.0 <= val_min: return false
	var span: int = value - mini(red, mini(green, blue))
	if span == 0 or float(span) / value <= sat_min: return false
	var sector: float
	if value == red:
		sector = fposmod(float(green - blue) / span, 6.0)
	elif value == green:
		sector = float(blue - red) / span + 2.0
	else:
		sector = float(red - green) / span + 4.0
	var h: float = sector / 6.0
	return h >= float(hue[0]) and h <= float(hue[1])

static func _bake_halo(part: Part, mask: PackedByteArray, radius: int) -> void:
	for index: int in part.keys:
		var source: Vector2i = part.cell(index)
		var bounds: Rect2i = Rect2i(source - Vector2i.ONE * radius, Vector2i.ONE * (2 * radius + 1))
		bounds = bounds.intersection(Rect2i(Vector2i.ZERO, part.size))
		for y: int in range(bounds.position.y, bounds.end.y):
			for x: int in range(bounds.position.x, bounds.end.x):
				if ((x + part.bind_offset.x + y + part.bind_offset.y) & 1) != 0: continue
				var neighbor: int = y * part.size.x + x
				if part.opaque[neighbor] != 0 and mask[neighbor] == 0:
					mask[neighbor] = 128

static func _erode_interior(part: Part) -> void:
	var bounds: Rect2i
	for y: int in range(1, part.size.y - 1):
		for x: int in range(1, part.size.x - 1):
			var index: int = y * part.size.x + x
			if part.opaque[index] == 0: continue
			var above: int = index - part.size.x
			var below: int = index + part.size.x
			# The reference erodes with a 3x3 minimum filter.
			if not (part.opaque[above-1] and part.opaque[above] and part.opaque[above+1]
					and part.opaque[index-1] and part.opaque[index+1]
					and part.opaque[below-1] and part.opaque[below] and part.opaque[below+1]):
				continue
			part.interior.append(index)
			part.inside[index] = 1
			var pixel := Vector2i(x, y)
			bounds = Rect2i(pixel, Vector2i.ONE) if bounds.size == Vector2i.ZERO else bounds.merge(Rect2i(pixel, Vector2i.ONE))
	part.interior_width = mini(bounds.size.x, bounds.size.y)

static func _index_faces(part: Part) -> void:
	part.faces.resize(part.size.x * part.size.y)
	part.faces.fill(-1)
	var uvs: PackedVector2Array = part.mesh["uvs"]
	var triangles: Array = part.mesh["triangles"]
	for face: int in triangles.size():
		var tri: PackedInt32Array = triangles[face]
		var a: Vector2 = uvs[tri[0]]
		var b: Vector2 = uvs[tri[1]]
		var c: Vector2 = uvs[tri[2]]
		var start := Vector2i(a.min(b).min(c).floor()).max(Vector2i.ZERO)
		var end := Vector2i(a.max(b).max(c).ceil()).min(part.size)
		for y: int in range(start.y, end.y):
			for x: int in range(start.x, end.x):
				var pixel := Vector2(x + 0.5, y + 0.5)
				if Geometry2D.point_is_inside_triangle(pixel, a, b, c):
					part.faces[y * part.size.x + x] = face

static func _painted_cells(part: Part, cells: PackedInt32Array) -> PackedInt32Array:
	var painted := PackedInt32Array()
	for cell: int in cells:
		if part.faces[cell] >= 0: painted.append(cell)
	return painted
