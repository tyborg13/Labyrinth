extends SceneTree
## Count FX-specific calls through the real renderer process and sprite submission.
const FRAMES: int = 600
const TICK: float = 1.0 / 60.0
const DRAW_RECT := Rect2(0, 0, 512, 512)
const HELD: Array[String] = ["vyraketh", "zekarion", "tharokh", "noctyrax", "vaeloryx"]

class Board extends "res://scripts/combat_board_view.gd":
	var actor: Node
	var fx_lookups: int
	var draws: int

	# Stub the ordinary geometry and texture queries so only extra body-FX
	# lookups reach the counter.
	func _texture_for_unit(_unit: Dictionary) -> Texture2D:
		return actor.texture()

	func _unit_texture_draw_rect(_unit: Dictionary, _center: Vector2, _body_scale: float = 1.0, _align_pixels: bool = true) -> Rect2:
		return DRAW_RECT

	func unit_cutout_renderer(_unit: Dictionary) -> Node:
		fx_lookups += 1
		return actor

	func _draw_world_texture(_texture: Texture2D, _rect: Rect2, _tint: Color = Color.WHITE, _profile: int = 0, _source: Rect2 = Rect2()) -> void:
		draws += 1

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var before: bool = OS.get_cmdline_user_args().has("--before")
	var expected: int = FRAMES if before else 0
	var ok: bool = true
	for id: String in HELD:
		var board := Board.new()
		root.add_child(board)
		board.set_meta("rd03_canvas", true)
		var script := GDScript.new()
		script.source_code = """extends "res://scripts/%s_cutout/renderer.gd"
var fx_ticks: int
var fx_dispatches: int
func _tick_body_fx(_delta: float) -> void:
	fx_ticks += 1
func body_fx_display_texture(body: Texture2D) -> Texture2D:
	fx_dispatches += 1
	return body
""" % id
		if script.reload() != OK:
			quit(1)
			return
		var actor: Node = script.new()
		actor.name = id.capitalize() + "Cutout_1"
		board.add_child(actor)
		board.actor = actor
		var unit: Dictionary = {"id": 1, "type": id, "role": "enemy", "key": "enemy_1", "pos": Vector2i(2, 2)}
		actor.present({}, false, true)
		for frame: int in FRAMES:
			actor._process(TICK)
			board._draw_unit_sprite(unit)
		var counts: Array[int] = [actor.fx_ticks, board.fx_lookups, actor.fx_dispatches]
		var passed: bool = actor.body_fx == null and board.draws == FRAMES and counts == [expected, expected, expected]
		ok = ok and passed
		print("DRR03 held %s frames=%d draws=%d tick=%d lookup=%d dispatch=%d %s" % [
			id, FRAMES, board.draws, counts[0], counts[1], counts[2], "PASS" if passed else "FAIL"])
		board.free()
	quit(int(not ok))
