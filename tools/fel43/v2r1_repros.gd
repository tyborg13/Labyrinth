extends SceneTree

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Attacks = preload("res://scripts/board_occlusion_unit_attacks.gd")
const Silhouettes = preload("res://scripts/board_occlusion_silhouettes.gd")
const Hero = preload("res://scripts/protagonist_cutout/renderer.gd")
const Stalker = preload("res://assets/units/gloam_stalker_cutout/renderer.gd")
const SIZE := Vector2i(16, 16)
const ATTACK := Vector2i.ZERO
const SHARED := Vector2i.ONE
const RECT := Rect2(0, 0, 16, 16)

class TestHero extends Hero:
	func _ready() -> void:
		viewport = SubViewport.new()
		viewport.size = SIZE
		add_child(viewport)
		var rig := Node2D.new()
		viewport.add_child(rig)
		rigs[facing] = rig

class FakeLob:
	static func floor_marks(_board: Control) -> Dictionary: return {}

class FakeBoard extends Control:
	const LobView = FakeLob
	var _board_layout_cache_tile_polygons: Dictionary
	var combat_state: Dictionary
	var presentation: Dictionary
	var _unit_textures: Dictionary
	var _enemy_shadow_dissolve_effects_by_key: Dictionary
	var _floor_threat_coverage := {"alphas": {ATTACK: 1.0}}
	var positions := {"settled": Vector2.ZERO, "near": Vector2.ZERO, "far": Vector2(40, 0)}
	var texture: Texture2D

	func _texture_for_unit(_data: Dictionary) -> Texture2D: return texture
	func _unit_center(data: Dictionary) -> Vector2: return positions[data["key"]]
	func _unit_texture_draw_rect(_data: Dictionary, point: Vector2) -> Rect2: return Rect2(point, RECT.size)
	func _unit_impact_shake_strength(_data: Dictionary) -> float: return 0.0
	func _board_tile_is_visible_to_player(_tile: Vector2i) -> bool: return true
	func _tile_center(_tile: Vector2i) -> Vector2: return RECT.get_center()
	func _tile_width() -> int: return SIZE.x
	func _tile_height() -> int: return SIZE.y

class FakeManager extends Node2D:
	var board: FakeBoard
	var sources: Array[Dictionary]
	var order := {"settled": Vector3i.ZERO, "near": Vector3i(1, 0, 0), "far": Vector3i(2, 0, 0)}
	func body_order(key: String) -> Vector3i: return order[key]
	func switched_on(amount: float, _was_on: bool, _unit: bool) -> bool: return amount > 0.5
	func unit_attack_props(_sources: Array[Dictionary], _masks: Array[Dictionary]) -> Dictionary: return {}

var _failures: int

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if "--full-res-cost" in OS.get_cmdline_user_args():
		_full_resolution()
		quit()
		return
	_images()
	_rows()
	_held()
	print("FEL43 V2R1_REPRO checks=3 failures=%d %s" % [_failures, _status(_failures == 0)])
	quit(int(_failures > 0))

func _images() -> void:
	var raster := Alpha.ActionRaster.new()
	raster.collect_cells = true
	var retained: Array[int]
	var bytes: Array[int]
	var peak: int
	for iteration: int in 4:
		var actor := Stalker.new()
		root.add_child(actor)
		actor.set_process(false)
		var direction: Vector2i = Vector2i.DOWN if iteration % 2 == 0 else Vector2i.UP
		for frame: int in 4:
			actor.present({"clip": "slash", "phase": float(frame) / 4.0, "direction": direction}, false)
			raster.capture(actor.viewport, actor.rigs[actor.facing])
		peak = maxi(peak, raster._textures.size())
		actor.free()
		retained.append(raster._textures.size())
		if "_cached_image_bytes" in raster: bytes.append(raster.get("_cached_image_bytes"))
	_report("image_owners peak=%d after_exit=%s bytes=%s" % [peak, retained, bytes],
		peak > 0 and retained == [0, 0, 0, 0] and bytes == [0, 0, 0, 0])

func _rows() -> void:
	var board := FakeBoard.new()
	var manager := FakeManager.new()
	var attacks := Attacks.new()
	root.add_child(board)
	board.add_child(manager)
	manager.add_child(attacks)
	manager.board = board
	board.texture = _texture()
	attacks.fade_seconds = 1.0
	attacks.atlas_layout = Silhouettes._atlas_layout
	attacks.pack_atlas = Silhouettes._pack_atlas
	attacks._motion = {"near": true, "far": true}
	var polygon := PackedVector2Array([Vector2(0, 8), Vector2(8, 0), Vector2(16, 8), Vector2(8, 16)])
	var mask := {"size": Vector2i.ONE, "bits": PackedByteArray([1]),
		"points": PackedVector2Array([Vector2(0.5, 0.5)]), "key": "opaque"}
	manager.sources.assign([{"kind": "danger", "tile": ATTACK, "rect": RECT, "mask": mask, "diamond": polygon, "attack_active": true}])
	for key: String in ["settled", "near", "far"]:
		manager.sources.append({"kind": "unit", "key": key, "tile": SHARED, "rect": RECT, "mask": mask,
			"eligible": key == "settled", "data": {"key": key}})
	var no_props: Array[Dictionary]
	attacks.sync(manager, manager.sources, no_props, Vector4.ONE, [])
	var before: int = attacks.tiles[ATTACK]["rows"].size()
	board.positions["far"] = Vector2(2, 0)
	attacks.invalidate_pose(SHARED)
	attacks.sync(manager, manager.sources, no_props, Vector4.ONE, [])
	var rows: Array = attacks.tiles[ATTACK]["rows"]
	var first: String = rows[0]["source"]["key"]
	_report("moving_rows before=%d after=%d front=%s" % [before, rows.size(), first],
		before == 2 and rows.size() == 3 and first == "far")
	board.free()

func _held() -> void:
	var actor := TestHero.new()
	root.add_child(actor)
	var rig: Node2D = actor.rigs[actor.facing]
	var mesh := Polygon2D.new()
	mesh.polygon = PackedVector2Array([Vector2.ZERO, Vector2(16, 0), Vector2(0, 16)])
	mesh.uv = mesh.polygon
	mesh.texture = _texture()
	rig.add_child(mesh)
	var painter := Alpha.new()
	var source := {"key": "actor", "renderer": actor}
	var draw := {"rect": RECT}
	var start: Array = Sources.BodyAtlas.action_stamp(actor)
	var first: int = painter.action_source(source, draw, start)["mask"]["bits"].count(1)
	mesh.modulate.a = 0.0
	var held: Array = Sources.BodyAtlas.action_stamp(actor)
	var current: int = painter.action_source(source, draw, held)["mask"]["bits"].count(1)
	var fresh: int = painter._actions.capture(actor.viewport, rig).count(1)
	_report("held_alpha before=%d held=%d fresh=%d revised=%s" % [first, current, fresh, start != held],
		first == 10 and current == fresh and fresh == 0 and start != held)
	actor.free()

func _full_resolution() -> void:
	const WITNESS_FRAMES := 8
	for source: Array in [[Hero, "attack"], [Stalker, "slash"]]:
		var actor: Node = source[0].new()
		root.add_child(actor)
		actor.set_process(false)
		var raster := Alpha.ActionRaster.new()
		raster.single_quad = true
		raster.source_pixels = Alpha.cpu_texture_source
		var total: int
		for frame: int in WITNESS_FRAMES:
			actor.present({"clip": source[1], "phase": float(frame) / WITNESS_FRAMES, "direction": Vector2i.DOWN}, false)
			var started: int = Time.get_ticks_usec()
			var bits: PackedByteArray = raster.capture(actor.viewport, actor.rigs[actor.facing], 1.0)
			Alpha.hole_image(bits, actor.viewport.size)
			total += Time.get_ticks_usec() - started
		print("FEL43 FULL_RES_CPU actor=%s pixels=%d frames=%d mean_ms=%.3f" %
			[source[1], actor.viewport.size.x * actor.viewport.size.y, WITNESS_FRAMES, float(total) / WITNESS_FRAMES / 1000.0])
		actor.free()

func _texture() -> ImageTexture:
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	return ImageTexture.create_from_image(image)

func _report(message: String, passed: bool) -> void:
	_failures += int(not passed)
	print("FEL43 V2R1_REPRO %s %s" % [message, _status(passed)])

static func _status(passed: bool) -> String:
	return "PASS" if passed else "FAIL"
