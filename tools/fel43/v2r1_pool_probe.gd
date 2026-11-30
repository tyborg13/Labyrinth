extends SceneTree

const Sources = preload("res://scripts/board_occlusion_sources.gd")
const SIZE := Vector2i(16, 16)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var holes := Sources.HoleMasks.new()
	var source := Sources.HoleMasks.Region.new()
	source.live = true
	source.key = [ImageTexture.new(), Rect2i(Vector2i.ZERO, SIZE)]
	var texture := Texture2DRD.new()
	var mask := Sources.HoleMasks.Mask.new()
	mask.source = source
	mask.texture = texture
	mask.job = {"completed_revision": 1}
	var key: Array = source.key + [1]
	holes._masks[key] = mask
	holes._bound_masks[texture] = 1
	holes._retire_mask(key)
	holes._queue_unbound_retirements()
	var waited: bool = holes._spare_r8.is_empty() and holes._deferred_retired.has(texture)
	holes._bound_masks.clear()
	holes._queue_unbound_retirements()
	var retained: int = holes._spare_texels
	var wrong: Texture2DRD = holes._take_r8(SIZE * 2)
	var reuse: bool = holes._take_r8(SIZE) == texture
	var emptied: bool = holes._spare_r8.is_empty() and holes._spare_texels == 0
	var passed: bool = waited and wrong != texture and reuse and emptied and retained == SIZE.x * SIZE.y
	print("FEL43 V2R1_R8_POOL bound_wait=%s size_match=%s reused=%s spare_texels=%d drained=%s %s" %
		[waited, wrong != texture, reuse, retained, emptied, "PASS" if passed else "FAIL"])
	holes.free()
	quit(int(not passed))
