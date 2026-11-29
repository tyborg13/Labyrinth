extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Actor = preload("res://scripts/actor_presentation.gd")
const AssetLoader = preload("res://scripts/asset_loader.gd")
const Fixture = preload("res://tests/suites/vyraketh_cutout_suite.gd")
const SIZE := Vector2i(1920, 1080)
const TILE_WIDTH := 128.0
const BOSS_CENTER := Vector2(960, 540)
const PLAYER_CENTER := Vector2(720, 510)
const ENEMY_KEY := "enemy_1"
const INTENTS := {"tharokh": "Worldspine Claw", "noctyrax": "Void Claw"}
const PLAYER_TILES := {
	"front": Vector2i(3, 6), "rear": Vector2i(3, 1), "rear_mirrored": Vector2i(1, 3),
}

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		_fail("Supply the HUD receipt path")
		return
	root.size = SIZE
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var receipts: Dictionary = {}
	for dragon: String in INTENTS:
		var board := Board.new()
		board.size = Vector2(SIZE)
		viewport.add_child(board)
		var facings: Dictionary = {}
		for view: String in PLAYER_TILES:
			var row: Dictionary = _sample(board, dragon, view)
			if row.is_empty():
				_fail("Could not observe expanded intent for %s %s" % [dragon, view])
				return
			facings[view] = row
		receipts[dragon] = facings
		board.free()
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		_fail("Could not write the HUD receipt")
		return
	file.store_string(JSON.stringify(receipts))
	quit()

func _sample(board: Board, dragon: String, view: String) -> Dictionary:
	var state: Dictionary = Fixture.fixture_state()
	var boss: Dictionary = state["enemies"][0]
	boss["type"] = dragon
	boss["boss_bar"] = true
	boss["intent"] = {"name": INTENTS[dragon], "actions": [{"type": "melee", "damage": 1}]}
	state["enemies"] = [boss]
	state["player"]["pos"] = PLAYER_TILES[view]
	board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, {
		"expanded_enemy_actor_keys": [ENEMY_KEY],
		"unit_world_positions": {ENEMY_KEY: BOSS_CENTER, "player": PLAYER_CENTER},
		"reduced_motion": true,
	})
	board.set("_board_layout_cache_tile_width", TILE_WIDTH)
	var units: Array[Dictionary] = board._visible_units()
	for unit: Dictionary in units:
		if unit.get("key") != ENEMY_KEY:
			continue
		var renderer: Node = board.unit_cutout_renderer(unit)
		var facing: String = "front" if view == "front" else "rear"
		var mirrored: bool = view == "rear_mirrored"
		if renderer == null or renderer.get("facing") != facing or renderer.get("mirrored") != mirrored:
			return {}
		var font: Font = board.get_theme_default_font()
		var obstacles: Array[Rect2] = board._enemy_hud_reserved_rects(units, font)
		var layout: Dictionary = board._boss_intent_layout(unit, BOSS_CENTER, obstacles, font)
		var lines: Array = layout["line_rects"]
		if layout["intent_name"] != INTENTS[dragon] or lines.is_empty():
			return {}
		var title: Rect2 = lines[0]
		var clear: Rect2 = board._enemy_hud_actor_clear_rect(unit, BOSS_CENTER)
		var line_rects: Array = []
		for line: Rect2 in lines:
			line_rects.append(_rect(line))
		return {"title_pos": [title.position.x, title.position.y], "lines": line_rects,
			"clear_rect": _rect(clear), "expected_rear_rect": _rect(_rear_rect(board, unit, mirrored)),
			"tile_width": board.get("_board_layout_cache_tile_width")}
	return {}

func _rear_rect(board: Board, unit: Dictionary, mirrored: bool) -> Rect2:
	var texture: Texture2D = AssetLoader.load_texture_source_first("res://assets/units/%s_cutout/rear/rest.png" % unit["type"])
	var size_px: Vector2 = board._unit_draw_rect_for_texture(unit, BOSS_CENTER, texture).size
	var anchor: Vector2 = Actor.floor_anchor(unit["type"], "rear", mirrored)
	var mask_rect := Rect2(AssetLoader.texture_used_rect(texture))
	if mirrored:
		mask_rect.position.x = texture.get_width() - mask_rect.end.x
	var scale_px: Vector2 = size_px / texture.get_size()
	return Rect2(BOSS_CENTER - anchor * scale_px + mask_rect.position * scale_px,
		mask_rect.size * scale_px).grow(Board.ENEMY_HUD_ACTOR_CLEARANCE)

func _rect(rect: Rect2) -> Array:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]

func _fail(message: String) -> void:
	push_error("DRR09 INTENT HUD FAIL: " + message)
	quit(1)
