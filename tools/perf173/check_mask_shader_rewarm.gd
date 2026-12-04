extends SceneTree
## Two authored Fire fights on one board, with a settings change between them.

const Board = preload("res://scripts/combat_board_view.gd")
const Fixture = preload("fixture.gd")
const Ground = preload("res://scripts/board_pixel_surface_layer.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Warm = preload("res://scripts/canvas_pipeline_prewarm.gd")
const FRAME_LIMIT := 120
const MASK_RECIPES := [Warm.Recipes.GROUND_FIELD_MASK, Warm.Recipes.GROUND_SHEET_MASK, Warm.Recipes.GROUND_FLOOR_MASK]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	OS.set_environment(Ground.MODE_ENV, "pixel")
	var board := Board.new()
	root.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fixture := Fixture.new()
	var high: Dictionary = await _fight(board, fixture, false, Settings.EDGE_SMOOTHING_HIGH)
	var off: Dictionary = await _fight(board, fixture, true, Settings.EDGE_SMOOTHING_OFF)
	var passed: bool = not high.is_empty() and not off.is_empty()
	if passed:
		for name: String in MASK_RECIPES:
			if high[name].key == off[name].key or high[name].shader != off[name].shader:
				push_error("PERF173 %s did not rewarm the same shader for a new key" % name)
				passed = false
			print("PERF173 MASK TARGET %s: %s -> %s" % [name, high[name].key, off[name].key])
	passed = passed and Warm.prepared_source_target_shader(null, Warm.Recipes.GROUND_FIELD_MASK) == null
	print("PERF173 MASK SHADER REWARM: %s (two Fire fights; 4x -> off; three shaders)" % ["PASS" if passed else "FAIL"])
	board.free()
	quit(0 if passed else 1)

func _fight(board: Board, fixture: Fixture, later: bool, smoothing: String) -> Dictionary:
	var settings: Dictionary = Settings.default_settings()
	settings["edge_smoothing"] = smoothing
	Settings.apply_settings(settings, root, false)
	var expected_msaa: Viewport.MSAA = Viewport.MSAA_DISABLED if later else Viewport.MSAA_4X
	if root.msaa_2d != expected_msaa: return _fail("Edge smoothing did not change the framebuffer")
	var encounter: Dictionary = fixture.make(later)
	if encounter.is_empty(): return _fail("Fire fixture unavailable")
	var keys: Dictionary = {}
	for name: String in MASK_RECIPES:
		keys[name] = Warm._key(root, {"name": name})
		if Warm.prepared_source_target_shader(root, name) != null:
			return _fail("The new framebuffer already had a warmed key for " + name)
	# The ground masks now belong to the title queue. Reuse that queue
	# after a framebuffer change, as the title idle watcher does.
	Warm.start(board, Warm.Recipes.Phase.TITLE_IDLE)
	for frame: int in FRAME_LIMIT:
		if not board.has_node(Warm.NODE_NAME): break
		await process_frame
	Warm.stop(board)
	var stage: Dictionary = encounter["stage"]
	var resolved: Dictionary = fixture.game.advance_to_next_player_turn_with_steps(fixture.game.finish_player_activation(stage["state"]))
	board.set_combat_state(resolved["state"])
	var ground: Ground = board.get_node("PixelGround")
	if not ground.field.tiles.has(stage["trap"]) or ground.sheet.ink == null:
		return _fail("The committed move did not present the Fire trap on the board")
	var sources: Dictionary = {Warm.Recipes.GROUND_FIELD_MASK: ground._material,
		Warm.Recipes.GROUND_SHEET_MASK: ground.sheet.ink,
		Warm.Recipes.GROUND_FLOOR_MASK: board._art_treatment.cache_bake_material}
	var result: Dictionary = {}
	for name: String in MASK_RECIPES:
		var material: ShaderMaterial = board._occlusion_silhouettes._content_material(sources[name])
		var warmed: Shader = Warm.prepared_source_target_shader(root, name)
		if warmed == null or material.shader != warmed:
			return _fail("Board and prewarm used different shaders for " + name)
		result[name] = {"key": keys[name], "shader": warmed}
	return result

func _fail(message: String) -> Dictionary:
	push_error("PERF173 " + message)
	return {}
