extends RefCounted
## The loader's exact revision and a lossless, bounded regional CPU source.

const PATH := "res://assets/art/tiles/campfire_bonfire_idle.png"
const META := &"_bonfire_texture_payload"
const ImportedImage = preload("res://scripts/room_import_image.gd")
const BLOCK_ROWS := 64
const BLOCK_FORMAT := FileAccess.COMPRESSION_FASTLZ

var file: String
var revision: String
var size: Vector2i
var _format: Image.Format
var _pixel_bytes: int
var _blocks: Array[PackedByteArray]
# Only a direct board miss uses this handoff. Publication and block encoding
# share the original decoded Image until the worker has returned its blocks.
var _direct_pixels: Image

static func decode(file_path: String, deferred_digest: bool = false) -> Dictionary:
	if file_path.is_empty(): return {}
	var input: ImportedImage.EncodedInput = ImportedImage.EncodedInput.new() if deferred_digest else null
	var digest: HashingContext
	if not deferred_digest:
		digest = HashingContext.new()
		digest.start(HashingContext.HASH_SHA256)
	var image: Image
	if file_path.get_extension() == "ctex":
		image = ImportedImage.decode_file(file_path, false, digest, input if deferred_digest else null)
	else:
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(file_path)
		if bytes.is_empty(): return {}
		if deferred_digest: input.chunks.append(bytes)
		else: digest.update(bytes)
		image = Image.new()
		if image.load_png_from_buffer(bytes) != OK: return {}
	if image == null or image.is_empty(): return {}
	return {"file": file_path, "revision": "" if deferred_digest else digest.finish().hex_encode(),
		"encoded": input, "image": image}

func record(decoded: Dictionary) -> void:
	file = decoded["file"]
	revision = decoded["revision"]
	var image: Image = decoded["image"]
	size = image.get_size()
	_format = image.get_format()
	_pixel_bytes = 3 if _format == Image.FORMAT_RGB8 else 4
	for y: int in range(0, size.y, BLOCK_ROWS):
		var block: Image = image.get_region(Rect2i(0, y, size.x, mini(BLOCK_ROWS, size.y - y)))
		_blocks.append(block.get_data().compress(BLOCK_FORMAT))

# A completed unpublished entry can retain blocks across suspend with no
# decoded Image. Reconstruct the original upload format on resume.
func restore_image() -> Image:
	var image := Image.create_empty(size.x, size.y, false, _format)
	for index: int in range(_blocks.size()):
		var y: int = index * BLOCK_ROWS
		var rows: int = mini(BLOCK_ROWS, size.y - y)
		var block: Image = _read_block(index, rows)
		image.blit_rect(block, Rect2i(Vector2i.ZERO, block.get_size()), Vector2i(0, y))
	return image

func _read_block(index: int, rows: int) -> Image:
	var bytes: PackedByteArray = _blocks[index].decompress(size.x * rows * _pixel_bytes, BLOCK_FORMAT)
	return Image.create_from_data(size.x, rows, false, _format, bytes)

func crop(region: Rect2i) -> Image:
	if _direct_pixels != null:
		var direct: Image = _direct_pixels.get_region(region)
		direct.convert(Image.FORMAT_RGBA8)
		return direct
	var crop := Image.create_empty(region.size.x, region.size.y, false, _format)
	var inside: Rect2i = region.intersection(Rect2i(Vector2i.ZERO, size))
	if inside.has_area():
		for index: int in range(inside.position.y / BLOCK_ROWS, (inside.end.y - 1) / BLOCK_ROWS + 1):
			var y: int = index * BLOCK_ROWS
			var rows: int = mini(BLOCK_ROWS, size.y - y)
			var block: Image = _read_block(index, rows)
			var overlap: Rect2i = inside.intersection(Rect2i(0, y, size.x, rows))
			var source := Rect2i(overlap.position - Vector2i(0, y), overlap.size)
			crop.blit_rect(block, source, overlap.position - region.position)
	crop.convert(Image.FORMAT_RGBA8)
	return crop
