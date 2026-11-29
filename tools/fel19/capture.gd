extends RefCounted
## Spool real-time RGB with per-frame timestamps and record the live master mix.

const FrameSink = preload("res://tools/steam_trailer_frame_sink.gd")
const CAPTURE_SIZE = preload("res://tools/fel01/checkpoint.gd").VIEWPORT_SIZE
const AUDIO_PREROLL_SECONDS := 0.10
const AUDIO_DRAIN_SECONDS := 0.10

var directory: String
var viewport: SubViewport
var frames: Array[Dictionary]
var clips: Array[Dictionary]
var error: String
var _sink
var _record: AudioEffectRecord
var _audio_origin: int
var _audio_first_frame: int
var _master: int
var _effect_index: int
var _baseline_written: bool = false


func start() -> bool:
	_sink = FrameSink.new()
	if _sink.start(directory.path_join("rgb")) != OK:
		error = "could not start native RGB spool"
		return false
	_master = AudioServer.get_bus_index("Master")
	_effect_index = AudioServer.get_bus_effect_count(_master)
	_record = AudioEffectRecord.new()
	_record.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(_master, _record, _effect_index)
	return true


func record_continue() -> bool:
	var image: Image = viewport.get_texture().get_image()
	if image == null or image.is_empty() or image.get_size() != CAPTURE_SIZE:
		error = "Continue proof readback is not 1920×1080"
		return false
	var path: String = directory.path_join("continue.png")
	if image.save_png(path) != OK:
		error = "could not save Continue proof PNG"
		return false
	_baseline_written = true
	print(path)
	return true


func start_clip(tree: SceneTree) -> void:
	_audio_first_frame = frames.size()
	_audio_origin = Time.get_ticks_usec()
	_record.set_recording_active(true)
	# Give the mixer a buffer before the first recorded visual frame.
	await tree.create_timer(AUDIO_PREROLL_SECONDS, true, false, true).timeout


func sample(usec: int) -> bool:
	var readback_start: int = Time.get_ticks_usec()
	var image: Image = viewport.get_texture().get_image()
	var readback_ms: float = (Time.get_ticks_usec() - readback_start) / 1000.0
	if image == null or image.is_empty() or image.get_size() != CAPTURE_SIZE:
		error = "viewport readback is not 1920×1080"
		return false
	var index: int = frames.size()
	if not _sink.append(index, image):
		error = "RGB spool rejected frame %d" % index
		return false
	frames.append({"index": index, "usec": usec, "readback_ms": readback_ms})
	return true


func finish_clip(tree: SceneTree, end_usec: int) -> bool:
	_record.set_recording_active(false)
	# The recorder's worker publishes its final buffer asynchronously.
	await tree.create_timer(AUDIO_DRAIN_SECONDS, true, false, true).timeout
	var audio: AudioStreamWAV = _record.get_recording()
	var name: String = "audio-%02d.wav" % clips.size()
	if audio == null or audio.data.is_empty() or audio.save_to_wav(directory.path_join(name)) != OK:
		error = "could not record live Master audio for " + name
		return false
	clips.append({"audio": name, "audio_origin_usec": _audio_origin, "first": _audio_first_frame,
		"last": frames.size() - 1, "end_usec": end_usec})
	return true


func finish() -> bool:
	if _record != null:
		_record.set_recording_active(false)
		AudioServer.remove_bus_effect(_master, _effect_index)
		_record = null
	if _sink == null: return false
	var spool: Dictionary = _sink.finish()
	_sink = null
	if not spool["failure"].is_empty() or spool["written_frames"] != frames.size():
		error = "incomplete RGB spool: " + str(spool)
		return false
	return _baseline_written
