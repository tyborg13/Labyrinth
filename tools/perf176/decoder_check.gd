extends SceneTree

const Decoder = preload("res://scripts/room_import_image.gd")
const SYNTHETIC := "user://perf176-decoder.png"

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2:
		_fail("Expected the legacy script and import inventory")
		return
	var legacy: Script = load(args[0])
	var inputs: PackedStringArray = FileAccess.get_file_as_string(args[1]).split("\n", false)
	if legacy == null or inputs.is_empty():
		_fail("Missing legacy decoder or import inventory")
		return
	var accepted: int = 0
	for path: String in inputs:
		for monochrome: bool in [false, true]:
			var before: Image = legacy.decode(path, monochrome)
			var after: Image = Decoder.decode(path, monochrome)
			if not _same(before, after):
				_fail("Imported pixels differ for " + path)
				return
			if after != null: accepted += 1
	var synthetic: int = _synthetic(legacy)
	if synthetic < 0 or accepted == 0:
		_fail("Synthetic decode or revision differs")
		return
	print("PERF176 DECODER PARITY PASS imports=%d accepted=%d synthetic=%d" % [inputs.size(), accepted, synthetic])
	quit()

func _synthetic(legacy: Script) -> int:
	var sample := Image.create_empty(3, 2, false, Image.FORMAT_RGBA8)
	sample.fill(Color8(30, 90, 155, 191))
	var config := ConfigFile.new()
	var target: String = SYNTHETIC + ".ctex"
	config.set_value("remap", "type", "CompressedTexture2D")
	config.set_value("remap", "path", target)
	if config.save(SYNTHETIC + ".import") != OK: return -1
	var checks: int
	for encoding: int in [Decoder.PNG, Decoder.WEBP]:
		var body: PackedByteArray = sample.save_png_to_buffer() if encoding == Decoder.PNG else sample.save_webp_to_buffer()
		var bytes: PackedByteArray = "PNG ".to_ascii_buffer() + body if encoding == Decoder.PNG else body
		for format: int in [Image.FORMAT_RGBA8, Image.FORMAT_RGB8, Image.FORMAT_L8, Image.FORMAT_LA8, Image.FORMAT_R8, Image.FORMAT_RG8]:
			for length: int in [bytes.size(), bytes.size() - 1, bytes.size() + 1, 0, 1, 0xffffffff]:
				if not _write(target, sample.get_size(), encoding, format, length, bytes): return -1
				for monochrome: bool in [false, true]:
					var before: Image = legacy.decode(SYNTHETIC, monochrome)
					var hash := HashingContext.new()
					hash.start(HashingContext.HASH_SHA256)
					var after: Image = Decoder.decode_file(target, monochrome, hash)
					if not _same(before, after): return -1
					if after != null and hash.finish().hex_encode() != FileAccess.get_sha256(target): return -1
					checks += 1
	return checks

static func _write(path: String, size: Vector2i, encoding: int, format: int, length: int, bytes: PackedByteArray) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: return false
	file.store_buffer("GST2".to_ascii_buffer())
	file.store_32(Decoder.VERSION)
	file.store_32(size.x)
	file.store_32(size.y)
	file.store_32(0)
	file.store_32(0xffffffff)
	for word: int in 3: file.store_32(0)
	file.store_32(encoding)
	file.store_16(size.x)
	file.store_16(size.y)
	file.store_32(0)
	file.store_32(format)
	file.store_32(length)
	file.store_buffer(bytes)
	file.close()
	return true

static func _same(left: Image, right: Image) -> bool:
	if left == null or right == null: return left == right
	return left.get_size() == right.get_size() and left.get_format() == right.get_format() and left.get_data() == right.get_data()

func _fail(message: String) -> void:
	push_error("PERF176 DECODER PARITY FAIL " + message)
	quit(1)
