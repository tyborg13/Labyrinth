extends "res://tools/qa144/campaign.gd"
## Launched only from a disposable project that enables the native hunt clock.

func _check_room_leaks(sample: Dictionary) -> void:
	var key: String = _section_key()
	if _sections_seen.has(key): return
	super._check_room_leaks(sample)
	_capture_section(int(sample["section"]))

func _capture_section(index: int) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = output.path_join("section-%d.png" % (index + 1))
	if image == null or image.get_size() != Hover.BOARD_SIZE or image.save_png(path) != OK:
		push_error("QA144 native texture census capture failed: " + path)
		return
	_emit("qa144_native_growth", {"section": index, "capture": path,
		"texture_bytes": int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))})
	print(path)
