extends RefCounted
## Authored occlusion witnesses shared with FEL26 plus the real route's frames.
const Store = preload("res://scripts/progression_store.gd")
const CaptureClock = preload("res://tools/perf173/capture_clock.gd")
const ALIGN_FRAMES := 2
const SIZE := Vector2i(1920, 1080)
const FIXTURES := {"P8": "unit-pillar", "P2": "pickup-breakable"}

var _tree: SceneTree
var _output: String
var _native: bool
var frames: Dictionary

func _init(tree: SceneTree, output: String, native: bool) -> void:
	_tree = tree
	_output = output
	_native = native

func align() -> void:
	# Keep wall-clock shader inputs and ambient motion on the same capture
	# tick even when async room preparation took a different number of frames.
	if not _native: return
	CaptureClock.begin(_tree.host)
	for frame: int in ALIGN_FRAMES: await _tree.boundary()

func record(label: String, witness: Dictionary = {}) -> bool:
	if frames.has(label): return _tree.reject("Capture repeated " + label)
	witness["frame"] = Engine.get_process_frames()
	if _native:
		var image: Image = _tree.root.get_texture().get_image()
		if image == null or image.get_size() != SIZE:
			return _tree.reject("Missing full-size rendered frame " + label)
		image.convert(Image.FORMAT_RGBA8)
		var path: String = _output.path_join(label + ".png")
		if image.save_png(path) != OK: return _tree.reject("Could not save " + path)
		var hash := HashingContext.new()
		hash.start(HashingContext.HASH_SHA256)
		hash.update(image.get_data())
		witness["rgba_sha256"] = hash.finish().hex_encode()
		print(path)
	else:
		# Dummy texture readback keeps the creation bytes after update().
		# Hash the source of the latest upload when the manager retains it.
		var overlay: Node = _tree.host.board_view._occlusion_silhouettes
		witness["fill_atlas"] = _atlas_digest(overlay, "_fill_atlas")
		witness["edge_atlas"] = _atlas_digest(overlay, "_edge_atlas")
	frames[label] = witness
	return true

func xrays() -> bool:
	for id: String in FIXTURES:
		var save_path: String = "res://tools/fel13/fixtures/%s/run.save" % id
		Store.set_run_storage_path(save_path)
		var run: Dictionary = Store.load_saved_run()
		Store.set_run_storage_path("user://perf175-run.save")
		if run.is_empty(): return _tree.reject("Missing x-ray fixture " + id)
		if not await _tree.open_host(run): return false
		await align()
		var board: Control = _tree.host.board_view
		var overlay: Node = board._occlusion_silhouettes
		var subjects: Dictionary = {}
		for key: String in overlay.entries:
			var entry: Dictionary = overlay.entries[key]
			if not bool(entry.get("on", false)) or entry.get("fill_blockers", []).is_empty(): continue
			var source: Dictionary = entry.source
			if id == "P8" and source.kind != "unit": continue
			if id == "P2" and not source.has("object_xray"): continue
			var blockers: Array = []
			for blocker: Dictionary in entry.fill_blockers:
				blockers.append(blocker.get("category", ""))
			if id == "P8" and not blockers.has("pillar"): continue
			var ink: ShaderMaterial = entry.sprite.material
			subjects[key] = {"blockers": blockers, "rim_visible": entry.sprite.visible,
				"fill_alpha": ink.get_shader_parameter("fill_alpha"), "edge_rows": entry.get("edge_rows", []).size()}
		if subjects.is_empty(): return _tree.reject("Missing active x-ray fill in " + id)
		if not record(FIXTURES[id], {"subjects": subjects, "edge_mode": overlay.edge_mode}): return false
		await _tree.close_host()
	return true


static func _atlas_digest(overlay: Node, property: String) -> String:
	var texture: Texture2D = overlay.get(property)
	if texture == null: return ""
	var image: Image = overlay.get(property + "_pixels") if property + "_pixels" in overlay else texture.get_image()
	if image == null or image.is_empty(): return ""
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(image.get_data())
	return "%s:%s" % [image.get_size(), hash.finish().hex_encode()]
