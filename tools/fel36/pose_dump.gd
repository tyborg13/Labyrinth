extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Case = preload("res://tools/fel36/board_case.gd")
const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Source = preload("res://scripts/board_occlusion_sources.gd")
const Assets = preload("res://scripts/asset_loader.gd")
const FPS := 60
const LEGACY_SAMPLE_SECONDS := 1.0
const LEGACY_HIT_SECONDS := 0.5
# Hand-scripted rigs name their clips in their motion samplers. Compiled
# Maquettes, the protagonist and Gust Shrike expose their own inventories.
const LEGACY_CLIPS := {
	"crawler": ["attack", "lunge", "coil"], "acolyte": ["dust_bolt", "siphon"],
	"harrier": ["retreat", "attack", "cast"], "warden": ["attack"],
	"cinder_ooze": ["attack", "bloom"], "cinder_droplet": ["retreat", "attack"],
	"bile_bloomer": ["burst", "mark"], "grave_surgeon": ["attack", "treat", "ward"],
	"frostglass_lancer": ["thrust", "cast"], "veilbound_acolyte": ["attack", "cast"],
	"lightning_wisp": ["attack", "cast"], "tharokh": ["roar", "claw", "brace", "faultline", "breath"],
	"vyraketh": ["roar", "maw", "kindle", "crownfire", "cinderfall"],
	"vaeloryx": ["roar", "dive", "gale", "pull", "guard"],
	"iskaldra": ["roar", "talon", "lance", "storm", "mantle"],
	"noctyrax": ["roar", "claw", "breath", "coil", "eclipse"],
	"zekarion": ["roar", "claw", "breath", "charge", "call"]}

# The existing coverage raster understands the production mesh skinning and
# paint transforms. Here only, keep every source texel and its alpha.
class FullRaster extends Alpha.ActionRaster:
	func paint(view: SubViewport, rig: Node2D) -> Image:
		size = view.size
		_alpha.resize(size.x * size.y)
		_alpha.fill(0.0)
		_walk(rig, 1.0)
		var bytes := PackedByteArray()
		bytes.resize(_alpha.size())
		for index: int in bytes.size(): bytes[index] = roundi(_alpha[index] * 255.0)
		return Image.create_from_data(size.x, size.y, false, Image.FORMAT_L8, bytes)

	func _stamp(image: Image, p: Vector2, u: Vector2, v: Vector2, texel_at: Vector2, tu: Vector2, tv: Vector2, opacity: float) -> void:
		var basis := Transform2D(u, v, p)
		if is_zero_approx(basis.determinant()): return
		var inverse: Transform2D = basis.affine_inverse()
		var rect := Rect2(p, Vector2.ZERO)
		rect = rect.expand(p + u).expand(p + v)
		var start: Vector2i = Vector2i(rect.position.floor()).max(Vector2i.ZERO)
		var end: Vector2i = Vector2i(rect.end.ceil()).min(size)
		var image_size: Vector2i = image.get_size()
		for y: int in range(start.y, end.y):
			for x: int in range(start.x, end.x):
				var index: int = y * size.x + x
				if _alpha[index] >= 1.0: continue
				var bary: Vector2 = inverse * (Vector2(x, y) + Vector2.ONE * 0.5)
				if bary.x < 0.0 or bary.y < 0.0 or bary.x + bary.y > 1.0: continue
				var pixel := Vector2i((texel_at + bary.x * tu + bary.y * tv).floor())
				if pixel.x < 0 or pixel.y < 0 or pixel.x >= image_size.x or pixel.y >= image_size.y: continue
				var alpha: float = image.get_pixelv(pixel).a * opacity
				_alpha[index] += alpha * (1.0 - _alpha[index])

var _board: Control
var _out: String
var _raster := FullRaster.new()

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		_fail("expected output and rest or clips")
		return
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	root.content_scale_size = Case.SIZE
	root.size = Case.SIZE
	_board = Board.new()
	root.add_child(_board)
	_board.size = Case.SIZE
	var types: Array = Case.Data.enemies().keys()
	types.append("player")
	var filter_at: int = args.find("--clips-only")
	var end: int = args.size() if filter_at < 0 else filter_at
	if end > 2: types = Array(args.slice(2, end))
	var only: PackedStringArray = args.slice(filter_at + 1) if filter_at >= 0 else PackedStringArray()
	types.sort()
	for type: String in types:
		for view: String in ["front", "rear"]:
			var unit: Dictionary = Case.submit(_board, type, view)
			if unit.is_empty():
				_fail("missing actor " + type)
				return
			await process_frame
			var draw: Dictionary = Source.drawing(_board, {"data": unit, "kind": "unit", "tile": unit["pos"]})
			if draw.is_empty():
				_fail("missing body " + type + " " + view)
				return
			var renderer: Node = _board.unit_cutout_renderer(unit)
			var folder: String = _out.path_join(type).path_join(view)
			DirAccess.make_dir_recursive_absolute(folder)
			if args[1] == "rest":
				if not _write_frame(folder.path_join("rest.png"), draw["texture"], renderer): return
				var rect: Rect2 = draw["rect"]
				var zoom: float = _board.get("_navigation_zoom")
				var meta := FileAccess.open(folder.path_join("size.json"), FileAccess.WRITE)
				meta.store_string(JSON.stringify([rect.position.x, rect.position.y, rect.size.x, rect.size.y, zoom]))
			elif is_instance_valid(renderer):
				_dump_clips(type, view, renderer, folder, only)
				if _failed: return
		print("FEL36 DUMP %s %s" % [args[1], type])
	quit()

func _dump_clips(type: String, view: String, renderer: Node, folder: String, only: PackedStringArray) -> void:
	var rig: Node2D = renderer.rigs[view]
	var clips: Dictionary = _clips(type, renderer)
	for clip: String in clips:
		if not only.is_empty() and not only.has(clip): continue
		var count: int = clips[clip]
		var output: String = folder.path_join(clip)
		DirAccess.make_dir_recursive_absolute(output)
		for index: int in range(count + 1):
			var phase: float = float(index) / count
			if renderer.has_method("_shown_clip"):
				renderer.reduced_motion = false
				renderer.clip = clip
				renderer.phase = phase
				if clip == "idle":
					renderer._idle_seconds = phase * float(renderer.motion_data()["clips"][clip]["seconds"])
				renderer._apply_pose()
			else:
				# Seek the production sampler, including clips which are normally
				# entered through an action or a damage reaction.
				preload("res://scripts/cutout_reaction_playback.gd").apply_pose(rig, clip, phase, false)
			if not _write_frame(output.path_join("%04d.png" % index), renderer.texture(), renderer): return

func _clips(type: String, renderer: Node) -> Dictionary:
	var out: Dictionary = {}
	if renderer.has_method("motion_data"):
		var specs: Dictionary = renderer.motion_data()["clips"]
		for clip: String in specs:
			out[clip] = maxi(1, ceili(float(specs[clip].get("seconds", 0.0)) * FPS))
		return out
	if type == "player":
		for clip: String in preload("res://scripts/protagonist_cutout/motion.gd").CLIP_SPECS:
			var spec: Dictionary = preload("res://scripts/protagonist_cutout/motion.gd").CLIP_SPECS[clip]
			out[clip] = maxi(int(spec["frames"]), ceili(float(spec["duration"]) * FPS))
		return out
	if type == "gust_shrike":
		var gust = preload("res://scripts/gust_shrike_cutout/motion_data.gd")
		for clip: String in gust.TRACKS:
			out[clip] = ceili((gust.IDLE_SECONDS if clip == "idle" else LEGACY_SAMPLE_SECONDS) * FPS)
		return out
	var constants: Dictionary = renderer.get_script().get_script_constant_map()
	if preload("res://scripts/guardian_cutout/renderer.gd").handles(type):
		out["walk"] = ceili(renderer.walk_cycle_seconds(type) * FPS)
		if type in preload("res://scripts/guardian_cutout/motion.gd").CHALLENGE_IDS:
			out["challenge"] = ceili(preload("res://scripts/guardian_cutout/motion.gd").CHALLENGE_SECONDS * FPS)
	for clip: String in ["idle", "walk", "hit", "death"]:
		var suffix: String = "_CYCLE_SECONDS" if clip in ["idle", "walk"] else "_SECONDS"
		var fallback: float = LEGACY_HIT_SECONDS if clip == "hit" else LEGACY_SAMPLE_SECONDS
		if not out.has(clip):
			out[clip] = ceili(float(constants.get(clip.to_upper() + suffix, fallback)) * FPS)
	var actions: Array = LEGACY_CLIPS.get(type, ["strike", "brace", "cast"])
	for clip: String in actions:
		var seconds: Dictionary = constants.get("ACTION_SECONDS", {})
		if seconds.has(clip): out[clip] = ceili(float(seconds[clip]) * FPS)
		elif constants.has(clip.to_upper() + "_SECONDS"):
			out[clip] = ceili(float(constants[clip.to_upper() + "_SECONDS"]) * FPS)
		else: out[clip] = int(constants.get(clip.to_upper() + "_FRAMES", constants.get("ATTACK_FRAMES", FPS)))
	return out

func _write_frame(path: String, texture: Texture2D, renderer: Node) -> bool:
	var image: Image
	if is_instance_valid(renderer) and texture is ViewportTexture:
		image = _raster.paint(renderer.viewport, renderer.rigs[renderer.facing])
	else:
		image = Assets.texture_source_image(texture)
		if image != null:
			image = image.duplicate() as Image
			if image.is_compressed() and image.decompress() != OK: image = null
	if image != null and not image.is_empty() and image.save_png(path) == OK: return true
	_fail("missing drawing pixels " + path)
	return false

var _failed: bool = false

func _fail(reason: String) -> void:
	_failed = true
	push_error("FEL36 " + reason)
	quit(1)
