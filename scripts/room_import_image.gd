extends RefCounted

# CPU-only subset of Godot 4.6's CompressedTexture2D format. Decode the
# imported payload, including the importer's alpha borders and channel
# processing. Room art is 2D; streamed, resized and mipmapped imports use
# ResourceLoader as usual. Never create a RenderingServer RID on this worker.
const VERSION: int = 1
const PNG: int = 1
const WEBP: int = 2
const PNG_PREFIX: String = "PNG "
const DATA_OFFSET: int = 36
const STREAM_OR_MIPMAP_FLAGS: int = (1 << 22) | (1 << 23)

class EncodedInput extends RefCounted:
	var chunks: Array[PackedByteArray]

	func digest() -> String:
		var hash := HashingContext.new()
		hash.start(HashingContext.HASH_SHA256)
		for chunk: PackedByteArray in chunks: hash.update(chunk)
		return hash.finish().hex_encode()

static func decode(path: String, include_monochrome: bool = false) -> Image:
	var config := ConfigFile.new()
	if config.load(path + ".import") != OK or config.get_value("remap", "type", "") != "CompressedTexture2D": return null
	for key: String in config.get_section_keys("remap"):
		if key.begins_with("path."): return null
	var imported: String = config.get_value("remap", "path", "")
	if imported.get_extension() != "ctex": return null
	var file := FileAccess.open(imported, FileAccess.READ)
	if file == null or file.get_length() <= DATA_OFFSET + 20: return null
	if file.get_buffer(4).get_string_from_ascii() != "GST2" or file.get_32() != VERSION: return null
	var size := Vector2i(file.get_32(), file.get_32())
	if (file.get_32() & STREAM_OR_MIPMAP_FLAGS) != 0 or file.get_32() != 0xffffffff: return null
	file.seek(DATA_OFFSET)
	var encoding: int = file.get_32()
	if encoding != PNG and encoding != WEBP: return null
	var image_size := Vector2i(file.get_16(), file.get_16())
	if size != image_size or file.get_32() != 0: return null
	var format: int = file.get_32()
	if format != Image.FORMAT_RGB8 and format != Image.FORMAT_RGBA8:
		if not include_monochrome or format not in [Image.FORMAT_L8, Image.FORMAT_LA8, Image.FORMAT_R8, Image.FORMAT_RG8]: return null
	var length: int = file.get_32()
	if length <= 0 or length != file.get_length() - file.get_position(): return null
	if encoding == PNG:
		# Godot's PNG packer prefixes the raw PNG with its own signature.
		var prefix_size: int = PNG_PREFIX.length()
		if length <= prefix_size or file.get_buffer(prefix_size).get_string_from_ascii() != PNG_PREFIX: return null
		length -= prefix_size
	var bytes: PackedByteArray = file.get_buffer(length)
	var image := Image.new()
	var error: Error = image.load_png_from_buffer(bytes) if encoding == PNG else image.load_webp_from_buffer(bytes)
	if error != OK or image.get_size() != size or image.has_mipmaps(): return null
	if image.get_format() != format: image.convert(format)
	return image

# Bonfire provenance uses the exact encoded input. Keep ordinary room imports
# on the original streaming path without recording buffers or digests.
static func file_path(path: String) -> String:
	var config := ConfigFile.new()
	if config.load(path + ".import") != OK or config.get_value("remap", "type", "") != "CompressedTexture2D": return ""
	for key: String in config.get_section_keys("remap"):
		if key.begins_with("path."): return ""
	var imported: String = config.get_value("remap", "path", "")
	return imported if imported.get_extension() == "ctex" else ""

static func decode_file(imported: String, include_monochrome: bool, revision: HashingContext = null, encoded: EncodedInput = null) -> Image:
	if imported.is_empty(): return null
	var file := FileAccess.open(imported, FileAccess.READ)
	if file == null or file.get_length() <= DATA_OFFSET + 20: return null
	if file.get_buffer(4).get_string_from_ascii() != "GST2" or file.get_32() != VERSION: return null
	var size := Vector2i(file.get_32(), file.get_32())
	if (file.get_32() & STREAM_OR_MIPMAP_FLAGS) != 0 or file.get_32() != 0xffffffff: return null
	file.seek(DATA_OFFSET)
	var encoding: int = file.get_32()
	if encoding != PNG and encoding != WEBP: return null
	var image_size := Vector2i(file.get_16(), file.get_16())
	if size != image_size or file.get_32() != 0: return null
	var format: int = file.get_32()
	if format != Image.FORMAT_RGB8 and format != Image.FORMAT_RGBA8:
		if not include_monochrome or format not in [Image.FORMAT_L8, Image.FORMAT_LA8, Image.FORMAT_R8, Image.FORMAT_RG8]: return null
	var length: int = file.get_32()
	if length <= 0 or length != file.get_length() - file.get_position(): return null
	if revision != null or encoded != null:
		var payload_offset: int = file.get_position()
		file.seek(0)
		var header: PackedByteArray = file.get_buffer(payload_offset)
		if revision != null: revision.update(header)
		else: encoded.chunks.append(header)
	if encoding == PNG:
		# Keep the prefix separate so the PNG buffer goes straight to the decoder.
		var prefix_size: int = PNG_PREFIX.length()
		if length <= prefix_size: return null
		var prefix: PackedByteArray = file.get_buffer(prefix_size)
		if prefix.get_string_from_ascii() != PNG_PREFIX: return null
		if revision != null: revision.update(prefix)
		if encoded != null: encoded.chunks.append(prefix)
		length -= prefix_size
	var bytes: PackedByteArray = file.get_buffer(length)
	if bytes.size() != length: return null
	if revision != null: revision.update(bytes)
	if encoded != null: encoded.chunks.append(bytes)
	var image := Image.new()
	var error: Error = image.load_png_from_buffer(bytes) if encoding == PNG else image.load_webp_from_buffer(bytes)
	if error != OK or image.get_size() != size or image.has_mipmaps(): return null
	if image.get_format() != format: image.convert(format)
	return image
