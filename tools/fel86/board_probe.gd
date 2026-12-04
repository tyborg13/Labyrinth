extends SceneTree
## Submit the approved census geometry through real board slices. The director's
## Continue census separately exercises live timing and its authored save plan.

const Contours = preload("res://scripts/board_threat_contours.gd")
const PassRed = preload("res://scripts/pass_forecast_red_tiles.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/battlefield_rules/dispatcher.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Ref = preload("res://tools/fel86/reference_boards.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Threats = preload("res://scripts/threat_tiles.gd")
const WINDOW := Vector2i(1920, 1080)
const SEED := 86
const BOARD_SIZE := 9
const HERO_HP := 24
const HAND_SIZE := 1
const SETTLE_FRAMES := 8
const AIM_TILE := Vector2i(1, 3)
const CAPTURE_DIR := "user://probes/fel86"

var _board: Control
var _engine: RefCounted
var _headless: bool
var _failures: int

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	Runtime.apply_from_environment()
	_headless = DisplayServer.get_name() == "headless"
	if _headless: process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	root.size = WINDOW
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	Settings.apply_settings(settings, root, false)
	root.content_scale_size = WINDOW
	root.content_scale_factor = 1.0
	_board = Board.new()
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_board)
	_engine = Combat.new()
	for i: int in Ref.FILES.size():
		var data: Dictionary = Ref.read(Ref.FILES[i])
		var state: Dictionary = _state(data)
		var shown: Dictionary = _presentation(data, state)
		if i == 0: Contours.strip_calls = 0
		await _submit(state, shown, "%02d_reference" % (i + 1))
		if i != 0: continue
		await _check_geometry_cache()
		await _check_lift(state, shown)
		shown["isolated_enemy_actor_keys"] = ["enemy_1"]
		await _submit(state, shown, "07_isolated")
		shown["isolated_enemy_actor_keys"] = []
		var rest: Dictionary = shown[Threats.REST_KEY]
		rest.erase(PassRed.BATTLEFIELD_BEAT_FIRED)
		shown.erase(PassRed.FLOOR_KEY)
		await _submit(state, shown, "08_later")
		_expect(_board._floor_threat_coverage["rule_region"].is_empty(), "No Pass beat receipt leaves the rule area clear")
	print("FEL86 BOARD PROBE: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(int(_failures != 0))

func _submit(state: Dictionary, shown: Dictionary, label: String) -> void:
	_board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, shown)
	for frame: int in SETTLE_FRAMES: await process_frame
	var floor: RefCounted = _board._threat_floor
	for tile: Vector2i in _board._floor_threat_coverage["rule_region"]:
		var slot: Node2D = floor.slots.get(tile)
		_expect(slot != null and slot.has_node("RuleSocketIcon") and slot.get_node("RuleSocketIcon").self_modulate.a == 1.0,
			label + " paints a due socket icon in its own scene tile")
	if not _headless:
		await RenderingServer.frame_post_draw
		_capture(label)

func _check_geometry_cache() -> void:
	var initial: int = Contours.strip_calls
	Contours.strip_calls = 0
	var overlay: Control = _board._overlay_render_layer
	overlay._layer_slices.invalidate(overlay, false)
	for tile: Vector2i in _board._rule_threat_tiles:
		var layer: Control = _board._scene_render_layers_by_tile[tile]
		layer._layer_slices.invalidate(layer, false)
	for frame: int in SETTLE_FRAMES: await process_frame
	var redraw: int = Contours.strip_calls
	Contours.strip_calls = -1
	_expect(initial > 0 and redraw == 0, "Unchanged overlay and rule scene redraws reuse the baked strips")
	print("FEL86 STRIP CALLS initial=%d redraw=%d" % [initial, redraw])

func _check_lift(state: Dictionary, shown: Dictionary) -> void:
	var aimed: Dictionary = shown.duplicate(true)
	aimed["board_targeting"] = true
	var marker_rows: Array = aimed[Threats.REST_KEY]["threats"].duplicate(true)
	marker_rows[0]["marker_tiles"] = [AIM_TILE]
	aimed[Threats.MARKER_KEY] = marker_rows
	_board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, aimed)
	_board.set_targeted_tile_context({"active": true, "reduced_motion": true, "targets": [AIM_TILE],
		"colors": {"valid": Palette.GOLD}}, AIM_TILE)
	for frame: int in SETTLE_FRAMES: await process_frame
	var marker: Dictionary = _board._targeted_tile_threat._paint
	_expect(marker.get("contours", {}).get("enemy_1") == Vector2i(15, 0), "Lift uses the marker's one-tile mask")
	var overlay: Control = _board._overlay_render_layer
	var canvases: Array = [overlay]
	canvases.append_array(overlay._layer_slices.canvases)
	var fills: Array[Color]
	for canvas: Control in canvases:
		for op: Array in canvas._render_slice_ops:
			if op[0] != "draw_colored_polygon" or op[1][0] != marker.get("inner"): continue
			var color: Color = op[1][1]
			if color == Color(Palette.DANGER, Threats.FILL_ALPHA):
				fills.append(color)
	_expect(fills == [Color(Palette.DANGER, Threats.FILL_ALPHA)],
		"Lift draws a single creature fill; rule sockets stay on the floor")
	_board.set_targeted_tile_context({}, Vector2i(-1, -1))

func _state(data: Dictionary) -> Dictionary:
	var grid: Array
	for y: int in BOARD_SIZE:
		var row: Array[String]
		row.resize(BOARD_SIZE)
		row.fill("stone")
		grid.append(row)
	var enemies: Array[Dictionary]
	for unit: Dictionary in data["units"]:
		var definition: Dictionary = Data.enemy_def(unit["type"])
		var hp: int = definition["max_hp"]
		var intent: Dictionary = {}
		for option: Dictionary in definition["intents"]:
			if option["id"] == unit["intent"]: intent = option.duplicate(true)
		enemies.append({"id": int(unit["id"]), "type": unit["type"], "pos": Ref.tile(unit["pos"]),
			"hp": hp, "max_hp": hp, "intent": intent})
	var room: Dictionary = {"name": "fel-86 proof", "coord": Vector2i.ZERO, "depth": 2, "type": "combat",
		"grid": grid, "player_start": Ref.tile(data["player"]), "enemies": enemies, "terrain": [], "traps": [], "loot": []}
	var state: Dictionary = _engine.create_combat(SEED, room, {"hp": HERO_HP, "max_hp": HERO_HP,
		"deck_cards": ["quick_stab", "brace"], "skill_ids": [], "relics": [], "hand_size": HAND_SIZE})
	state.erase("umbra")
	var rule: Dictionary = Rules.instance_for(data["units"][0]["type"], 1)
	if rule.get("rule") == "frostbite": Rules.HalfHealth.replace_values(rule, rule["at_half_health"])
	state["battlefield_rule"] = rule
	return state

# The board probe replays the approved reference memberships. check_gate.gd
# independently exercises the real Pass simulator and its receipt publishing.
func _presentation(data: Dictionary, state: Dictionary) -> Dictionary:
	var rows: Array = Ref.rows(data)
	var rest: Dictionary = {"hero_tile": Ref.tile(data["player"]), "threats": rows.filter(
		func(row: Dictionary) -> bool: return row["key"] != Threats.RULE_KEY)}
	var beats: Array[Dictionary]
	var floor: Array = rest["threats"].duplicate()
	for row: Dictionary in rows:
		if row["key"] != Threats.RULE_KEY: continue
		beats.append({"rule": data["rule"], "source": state["battlefield_rule"]["source"], "tiles": row["tiles"]})
		if row["tiles"].has(rest["hero_tile"]):
			floor.append({"key": Threats.RULE_KEY, "tiles": [rest["hero_tile"]], "hero_hit": true, "rule_outline": true})
	if not beats.is_empty(): rest[PassRed.BATTLEFIELD_BEAT_FIRED] = beats
	return {"reduced_motion": true, "isolated_enemy_actor_keys": [], Threats.REST_KEY: rest, PassRed.FLOOR_KEY: floor}

func _output_dir() -> String:
	var output: String = OS.get_environment("FEL86_OUTPUT")
	return CAPTURE_DIR if output.is_empty() else output

func _capture(label: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_output_dir()))
	var path: String = ProjectSettings.globalize_path(_output_dir().path_join(label + ".png"))
	var image: Image = root.get_texture().get_image()
	_expect(image.get_size() == WINDOW and image.save_png(path) == OK, label + " captured at 1920x1080")
	print(path)

func _expect(ok: bool, message: String) -> void:
	if ok: return
	_failures += 1
	push_error(message)
