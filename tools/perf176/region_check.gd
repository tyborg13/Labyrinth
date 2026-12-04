extends SceneTree
## Loader precedence, original-format padding and room crop eviction.

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Manager = preload("res://scripts/board_occlusion_silhouettes.gd")
const Assets = preload("res://scripts/asset_loader.gd")
const Payload = Assets.BonfirePayload
const FRAME_SIZE := Vector2i(992, 640)
const INTERIOR_FRAME := 10
const IMPORT_PADDING_BYTE := 24

class BoardFixture extends Control:
	var combat_state: Dictionary

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var alive := func() -> bool: return true
	var request: int = Assets.subscribe_bonfire_texture(root, alive)
	await Assets.finish_bonfire_texture_for(root, Assets.present_preparation_frame.bind(self), alive, request)
	var texture: Texture2D = Assets.load_bonfire_texture(root)
	if "--streamed" in OS.get_cmdline_user_args():
		if not _check_streamed(texture):
			_fail("CPU-declined import did not use release precedence")
			return
		print("PERF176 STREAMED IMPORT PASS: ResourceLoader CompressedTexture2D, zero payload blocks, release occlusion crop")
	elif not _check(texture):
		_fail("Region, digest or crop eviction mismatch")
		return
	else:
		print("PERF176 REGION CHECK PASS cel=%s: prepared source, two crops and masks, cached mask refilled, crops evicted" % Assets.CelLook.mode)
	quit()

func _check(texture: Texture2D) -> bool:
	var source: Payload = Assets.bonfire_payload(texture)
	if source == null or source.revision != FileAccess.get_sha256(source.file) or source._direct_pixels != null: return false
	if Assets.CelLook.mode == "off" and not source.file.ends_with(".ctex"): return false
	var imported: String = Payload.ImportedImage.file_path(Payload.PATH)
	if not _check_revision(imported) or not _check_revision(source.file): return false
	print("PERF176 LOADER REVISION PASS file=", source.file, " sha256=", source.revision)
	for format: Image.Format in [Image.FORMAT_RGBA8, Image.FORMAT_RGB8]:
		if not _check_padding(format): return false
		print("PERF176 PADDING PASS format=%s clipped=1 fully_outside=1 last_short_block=1 upload_unchanged=true" % ("RGB8" if format == Image.FORMAT_RGB8 else "RGBA8"))

	var sheet: Image = Payload.decode(source.file).get("image")
	if sheet == null or sheet.get_format() != source._format: return false
	var frame_size := Vector2i(texture.get_width() / 4, texture.get_height() / 4)
	if frame_size != FRAME_SIZE: return false
	var frames: Array[Texture2D] = Assets.build_sprite_sheet_frames(texture, frame_size)
	var first: AtlasTexture = frames.front() as AtlasTexture
	var interior: AtlasTexture = frames[INTERIOR_FRAME] as AtlasTexture
	var legacy := Alpha.new()
	var legacy_pixels: Dictionary
	var legacy_masks: Dictionary
	for frame: AtlasTexture in [first, interior]:
		var image: Image = sheet.get_region(Rect2i(frame.region))
		legacy_masks[frame] = legacy.mask_from_image(image, str(frame.get_instance_id()))
		image.convert(Image.FORMAT_RGBA8)
		legacy_pixels[frame] = image
	var board := BoardFixture.new()
	var manager := Manager.new()
	manager.board = board
	manager._campfire_pass = true
	var passed: bool = _fill_check(manager, first, interior, legacy_pixels, legacy_masks)
	manager.free()
	board.free()
	return passed

static func _check_streamed(texture: Texture2D) -> bool:
	if not texture is CompressedTexture2D or Assets.bonfire_payload(texture) != null: return false
	if Payload.ImportedImage.decode(Payload.PATH) != null: return false
	var frame_size := Vector2i(texture.get_width() / 4, texture.get_height() / 4)
	var frames: Array[Texture2D] = Assets.build_sprite_sheet_frames(texture, frame_size)
	if frames.is_empty(): return false
	var alpha := Alpha.new()
	var expected: Image = alpha._actions.source_images.image_for(frames[0])
	if expected == null: return false
	expected.convert(Image.FORMAT_RGBA8)
	return _same(alpha.campfire_region(frames[0], Rect2i()), expected) and alpha.campfire_fallback_crops == 1

static func _check_padding(format: Image.Format) -> bool:
	var image := Image.create_empty(7, Payload.BLOCK_ROWS + 3, false, format)
	image.fill(Color8(32, 91, 204, 113))
	image.set_pixel(1, Payload.BLOCK_ROWS + 2, Color8(190, 30, 11, 245))
	var before: PackedByteArray = image.get_data()
	var record := Payload.new()
	record.record({"file": "fixture", "revision": "", "image": image})
	if image.get_format() != format or image.get_data() != before: return false
	var restored: Image = record.restore_image()
	if restored.get_format() != format or restored.get_data() != before: return false
	for rect: Rect2i in [Rect2i(-2, -1, 5, 4), Rect2i(12, 7, 3, 4), Rect2i(0, Payload.BLOCK_ROWS - 1, 5, 5)]:
		var expected: Image = image.get_region(rect)
		expected.convert(Image.FORMAT_RGBA8)
		if not _same(record.crop(rect), expected): return false
	return true

static func _check_revision(source: String) -> bool:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(source)
	if bytes.is_empty(): return false
	var extension: String = source.get_extension()
	var imported: bool = extension == "ctex"
	if not imported: bytes.append(0)
	var offset: int = IMPORT_PADDING_BYTE if imported else bytes.size() - 1
	var path: String = "user://perf176-revision." + extension
	if not _write(path, bytes): return false
	var original: Dictionary = Payload.decode(path)
	if original.is_empty(): return false
	var record := Payload.new()
	record.record(original)
	original = {}
	bytes[offset] ^= 1
	if not _write(path, bytes): return false
	var updated: Dictionary = Payload.decode(path)
	return not updated.is_empty() and record.revision != updated["revision"] and updated["file"] == record.file

static func _write(path: String, bytes: PackedByteArray) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: return false
	file.store_buffer(bytes)
	file.close()
	return true

static func _fill_check(manager: Node, first: Texture2D, interior: Texture2D, pixels: Dictionary, masks: Dictionary) -> bool:
	var alpha: RefCounted = manager.alpha_masks
	for frame: Texture2D in [interior, first, interior]:
		var source: Dictionary = {"kind": "prop", "prop_kind": "campfire_bonfire", "mask_texture": frame,
			"tile": Vector2i.ZERO, "rect": Rect2(Vector2.ZERO, frame.get_size())}
		var sources: Array[Dictionary]
		sources.append(source)
		alpha.prepare_campfire(sources)
		if source["mask"]["bits"] != masks[frame]["bits"]: return false
		var returning: bool = frame == interior and alpha.builds == 2
		var key: Array = [frame, Rect2i()]
		if returning and alpha.campfire_regions().has(key): return false
		manager._fill_sources(sources)
		if alpha.campfire_regions().size() != 1 or not _same(alpha.campfire_regions().get(key), pixels[frame]): return false
	var empty: Array[Dictionary]
	manager._fill_sources(empty)
	return alpha.campfire_regions().is_empty() and alpha.campfire_fallback_crops == 0

static func _same(image: Image, expected: Image) -> bool:
	return image != null and expected != null and image.get_format() == expected.get_format() and image.get_size() == expected.get_size() \
		and image.get_data() == expected.get_data()

func _fail(message: String) -> void:
	push_error("PERF176 REGION CHECK FAIL: " + message)
	quit(1)
