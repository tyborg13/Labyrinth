extends SceneTree

const Factory = preload("res://tools/guardian_inspection.gd")
const RunEngine = preload("res://scripts/run_engine.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Terrain = preload("res://scripts/combat_terrain_rules.gd")
const Ground = preload("res://scripts/board_surface_rules.gd")
const PixelField = preload("res://scripts/board_pixel_surface_field.gd")
const Surface = preload("res://scripts/board_surface_presentation.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Hover = preload("res://tools/txt43/native_hover.gd")
const TileTooltip = preload("res://scripts/board_tile_tooltip.gd")
const CelLook = preload("res://scripts/cel_look.gd")

const SIZE := Vector2i(1920, 1080)
const UI_SCALE: float = 1.0
const SEED: int = 7262026
const HERO_TILE := Vector2i(4, 6)
const CRAGHIDE_TILE := Vector2i(3, 3)
const RELOCATED_MITE_TILE := Vector2i(3, 2)
const RUBBLE_TILE := Vector2i(5, 6)
const OUTCROP_TILE := Vector2i(6, 5)
const PILLAR_TILE := Vector2i(5, 5)
const ROW_HERO_TILE := Vector2i(5, 6)
const ROW_TILES: Array[Vector2i] = [Vector2i(4, 5), Vector2i(4, 6), Vector2i(4, 7)]
const CLUSTER_TILES: Array[Vector2i] = [
	Vector2i(3, 5), Vector2i(4, 5), Vector2i(3, 6),
	Vector2i(4, 6), Vector2i(3, 7), Vector2i(4, 7),
]
const PERF_TILES: Array[Vector2i] = [Vector2i(4, 6), Vector2i(5, 6), Vector2i(6, 6), Vector2i(3, 3)]
const PARKED_POINTER := Vector2(8, 8)
const FIXTURE_VISION_BONUS: int = 12
const FIXTURE_OUTCROP_HEALTH: int = 3
const SETTLE_FRAMES: int = 4
const READY_FRAME_LIMIT: int = 600
const STILL_PHASE_SECONDS: float = 0.37
const PERF_STEP_SECONDS: float = 1.0 / 60.0
const PERF_WARMUP_FRAMES: int = 60
const PERF_SAMPLES: int = 240
const LEAVING_ALPHA: float = 0.5
const RUBBLE_TITLE: String = "Rubble"
const RUBBLE_DESCRIPTION: String = "Leaving Rubble costs 2 Movement."
const PAINT_PATHS: PackedStringArray = [
	"res://assets/props/terrain/rubble.png",
	"res://assets/props/terrain/rubble_2.png",
	"res://assets/props/terrain/rubble_3.png",
]
const PAINT_ALPHA_BOUNDS: Array[Rect2i] = [
	Rect2i(19, 146, 219, 100), Rect2i(24, 139, 209, 107), Rect2i(20, 142, 216, 104),
]

var _canvas: SubViewport
var _scene: Control
var _board: Control
var _headless: bool
var _candidate: bool
var _output: String
var _failed: bool

class HeadlessDraw extends Node:
	func _process(_delta: float) -> void:
		RenderingServer.frame_post_draw.emit()

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_headless = DisplayServer.get_name() == "headless"
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_candidate = args.has("--candidate")
	for argument: String in args:
		if argument.begins_with("--output="): _output = argument.trim_prefix("--output=")
	if _headless and args.has("--validate"):
		var draw := HeadlessDraw.new()
		draw.process_priority = 1000
		root.add_child.call_deferred(draw)
	_run.call_deferred(args)

func _run(args: PackedStringArray) -> void:
	if _headless and (not args.has("--validate") or args.has("--perf")):
		_fail("Use --validate for the headless fixture or the visual runner for captures and performance.")
		return
	if OS.get_environment("LABYRINTH_CEL_LOOK") != "all":
		_fail("Set LABYRINTH_CEL_LOOK=all.")
		return
	if _output.is_empty() or DirAccess.make_dir_recursive_absolute(_output) != OK:
		_fail("Supply a writable --output= directory.")
		return
	var engine := RunEngine.new()
	var combat := Combat.new()
	var run: Dictionary = Factory.build(engine, combat, engine.create_new_run(SEED, Store.default_data()),
		{"guardian_id": "craghide", "guardian_case": "encounter"})
	var state: Dictionary = run["combat_state"]
	if not _stage(combat, state):
		_fail("Could not stage The Shattered Burrow.")
		return
	await _mount(run.duplicate(true))
	if _failed: return
	if args.has("--perf"):
		await _measure(state)
	else:
		await _capture_cases(state, run)
	if _failed: return
	print("FEL67 %s: PASS" % ("FIXTURE" if _headless else ("PERF" if args.has("--perf") else "NATIVE")))
	await _shutdown(0)

func _stage(combat: RefCounted, state: Dictionary) -> bool:
	if state["enemies"].is_empty() or state["enemies"][0]["type"] != "craghide": return false
	if state["grid"][PILLAR_TILE.y][PILLAR_TILE.x] != "pillar": return false
	state["player"]["pos"] = HERO_TILE
	state["enemies"][0]["pos"] = CRAGHIDE_TILE
	for enemy: Dictionary in state["enemies"]:
		if enemy["type"] == "stoneback_mite" and enemy["pos"] == RUBBLE_TILE:
			enemy["pos"] = RELOCATED_MITE_TILE
	state["umbra"]["vision_bonus"] = FIXTURE_VISION_BONUS
	var source := {"actor_kind": "enemy", "actor_id": state["enemies"][0]["id"], "element": "earth"}
	return Terrain.raise_outcrop(combat, state, OUTCROP_TILE, FIXTURE_OUTCROP_HEALTH, source)

func _mount(run: Dictionary) -> void:
	Settings.set_storage_path("user://fel67-settings.json")
	Store.set_storage_path("user://fel67-profile.json")
	Store.set_run_storage_path("user://fel67-run.save")
	var settings: Dictionary = Settings.default_settings()
	settings.merge({"ui_scale": UI_SCALE, "display_mode": Settings.DISPLAY_WINDOWED, "reduced_motion": false}, true)
	Settings.save_settings(settings)
	Settings.apply_settings(settings, root, false)
	root.size = SIZE
	root.content_scale_size = SIZE
	_canvas = SubViewport.new()
	_canvas.size = SIZE
	_canvas.disable_3d = true
	_canvas.msaa_2d = Viewport.MSAA_4X
	_canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED if _headless else SubViewport.UPDATE_ALWAYS
	root.add_child(_canvas)
	Hover.prepare(_canvas)
	_scene = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	_canvas.add_child(_scene)
	await process_frame
	_scene.call("_load_run_state", run)
	_scene.call("_close_dialogue")
	_board = _scene.get("board_view")
	for frame: int in READY_FRAME_LIMIT:
		await process_frame
		if _scene.call("initial_presentation_is_ready") and not _scene.get("_animation_lock"):
			if not _canvas.get_visible_rect().size.is_equal_approx(Vector2(SIZE)) or not is_equal_approx(Typography.ui_scale(_scene), UI_SCALE):
				_fail("Fixture needs 1920x1080 at 100% UI scale.")
			elif not _board.get("_pixel_ground_enabled"):
				_fail("Fixture requires the default pixel ground path.")
			else:
				Hover.move_pointer(_canvas, PARKED_POINTER)
			return
	_fail("The Craghide fixture did not reach combat readiness.")

func _render(state: Dictionary, presentation: Dictionary = {}) -> void:
	_scene.set("_combat_state", state)
	_scene.call("_render_board_state", state, presentation.merged({"ambient_time_seconds": STILL_PHASE_SECONDS}))

func _capture_cases(base: Dictionary, run: Dictionary) -> void:
	var single: Dictionary = base.duplicate(true)
	Ground.place(single, RUBBLE_TILE, "rubble")
	await _capture("beside_hero_and_outcrop", single, [RUBBLE_TILE])
	if _failed or (_candidate and not _check_candidate_art()): return
	var hero: Dictionary = base.duplicate(true)
	Ground.place(hero, HERO_TILE, "rubble")
	await _capture("under_hero", hero, [HERO_TILE])
	var enemy: Dictionary = base.duplicate(true)
	Ground.place(enemy, CRAGHIDE_TILE, "rubble")
	await _capture("under_enemy", enemy, [CRAGHIDE_TILE])
	var row: Dictionary = base.duplicate(true)
	row["player"]["pos"] = ROW_HERO_TILE
	for tile: Vector2i in ROW_TILES: Ground.place(row, tile, "rubble")
	await _capture("three_in_a_row", row, ROW_TILES)
	if _failed: return
	var row_mapping: Dictionary = _record_mapping("row", ROW_TILES) if _candidate else {}
	var cluster: Dictionary = base.duplicate(true)
	cluster["player"]["pos"] = ROW_HERO_TILE
	for tile: Vector2i in CLUSTER_TILES: Ground.place(cluster, tile, "rubble")
	await _capture("cluster", cluster, CLUSTER_TILES)
	if _failed: return
	var cluster_mapping: Dictionary = _record_mapping("cluster", CLUSTER_TILES) if _candidate else {}
	var ice: Dictionary = single.duplicate(true)
	Ground.place(ice, RUBBLE_TILE, "ice")
	Ground.place(ice, HERO_TILE, "ice")
	var settings: Dictionary = _scene.get("_settings")
	_scene.set("_settings", settings.merged({"reduced_motion": true}, true))
	await _capture("ice", ice, [RUBBLE_TILE])
	_scene.set("_settings", settings)
	var fire: Dictionary = single.duplicate(true)
	Ground.place(fire, RUBBLE_TILE, "fire")
	await _capture("fire", fire, [RUBBLE_TILE])
	var leaving: Dictionary = single.duplicate(true)
	Ground.remove(leaving, RUBBLE_TILE, "rubble", "proof")
	var events: Array = [{"tile": RUBBLE_TILE, "break_surface": "rubble"}]
	# The midpoint of the production smoothstep has alpha 0.5.
	await _capture("leaving_half", leaving, [RUBBLE_TILE], {
		"surface_feedback_events": events, "surface_feedback_progress": Surface.BREAK_FADE_END * 0.5,
	})
	if _failed: return
	if _candidate and _headless:
		await _check_leaving_frame(leaving, events)
		if _failed: return
		await _check_electrified(single, base)
		if _failed: return
		await _rebuild_mappings(run, row, cluster, row_mapping, cluster_mapping)
		if _failed: return
	_render(single)
	await _settle()
	await _tooltip()

func _capture(name: String, state: Dictionary, tiles: Array[Vector2i], presentation: Dictionary = {}) -> void:
	if _failed: return
	_render(state, presentation)
	await _settle()
	var expected_alpha: float = LEAVING_ALPHA if name == "leaving_half" else 1.0
	if not _check_tiles(state, tiles, expected_alpha): return
	var ground: Node2D = _board.get("_pixel_ground")
	if name == "ice" and not _check_ice_motif(ground): return
	if name == "fire" and not ground.sheet.stamps.has(Vector3i(RUBBLE_TILE.x, RUBBLE_TILE.y, 0)):
		_fail("The Fire sheet must cover the Rubble tile.")
		return
	if ground._floor != null: ground.set_motion_time(STILL_PHASE_SECONDS)
	print("FEL67 CASE %s rubble=%d alpha=%.1f" % [name, tiles.size(), expected_alpha if _candidate or expected_alpha == 1.0 else 0.0])
	if _headless: return
	await RenderingServer.frame_post_draw
	var image: Image = _canvas.get_texture().get_image()
	var path: String = _output.path_join(name + ".png")
	if image == null or image.get_size() != SIZE or image.save_png(path) != OK:
		_fail("Could not write exact-size capture " + path)
		return
	print(path)

func _check_tiles(state: Dictionary, tiles: Array[Vector2i], alpha: float) -> bool:
	var active: Array[Vector2i] = Ground.tiles(state, "rubble")
	if active.size() != (tiles.size() if alpha == 1.0 else 0):
		return _fail("Fixture has unexpected Rubble tiles: %s." % [active])
	var ground: Node2D = _board.get("_pixel_ground")
	if not _candidate:
		for tile: Vector2i in tiles:
			if PixelField.tile_kind(ground.field.tiles.get(tile, 0), PixelField.RUBBLE) != (alpha == 1.0):
				return _fail("Wrong release Rubble field membership at %s." % tile)
			if alpha == 1.0 and not ground.depth.placements.any(
					func(placement: Dictionary) -> bool: return placement["tile"] == tile and placement["kind"] == PixelField.RUBBLE):
				return _fail("Release Rubble stones are missing at %s." % tile)
		return true

	var holder: Node2D = ground.get("rubble")
	var paintings: Dictionary = holder.get("paintings")
	if paintings.size() != tiles.size() or holder.get_child_count() != tiles.size():
		return _fail("Expected one pixel-ground painting per Rubble tile.")
	if ground._floor == null or ground._floor.get_index() >= holder.get_index() or holder.show_behind_parent:
		return _fail("Rubble must draw directly above SurfaceCells.")
	for tile: Vector2i in tiles:
		var painting: Node2D = paintings.get(tile)
		if not is_instance_valid(painting) or not painting.is_visible_in_tree() or painting.show_behind_parent or not is_equal_approx(painting.modulate.a, alpha):
			return _fail("Missing Rubble painting at %s with alpha %.1f." % [tile, alpha])
		if PixelField.tile_kind(ground.field.tiles.get(tile, 0), PixelField.RUBBLE) != (alpha == 1.0):
			return _fail("Wrong candidate Rubble field membership at %s." % tile)
		if _texture_path(painting) != PAINT_PATHS[_expected_index(tile)]:
			return _fail("Wrong retained Rubble texture at %s." % tile)
	return true

func _check_ice_motif(ground: Node2D) -> bool:
	var motif: Node2D = ground.depth.stamps.get([HERO_TILE, PixelField.ELEMENT_IDS["ice"], "rim_glint"])
	if not is_instance_valid(motif) or not motif.is_visible_in_tree():
		return _fail("The Ice still needs the standing hero's Ice contact motif.")
	print("FEL67 ICE CONTACT: PASS (standing hero motif)")
	return true

func _check_leaving_frame(state: Dictionary, events: Array) -> void:
	var ground: Node2D = _board.get("_pixel_ground")
	var holder: Node2D = ground.get("rubble")
	var painting: Node2D = holder.get("paintings")[RUBBLE_TILE]
	_render(state, {"throw_surface_frames": {RUBBLE_TILE: {
		"events": events, "progress": Surface.BREAK_FADE_END * 0.5,
	}}})
	await _settle()
	if holder.get("paintings").get(RUBBLE_TILE) != painting or not is_equal_approx(painting.modulate.a, LEAVING_ALPHA):
		_fail("The per-tile feedback frame must reuse the half-faded painting.")
		return
	_render(state, {"surface_feedback_events": events, "surface_feedback_progress": 1.0})
	await _settle()
	if not holder.get("paintings").is_empty() or ground.visible:
		_fail("The last painting and its ground canvas must retire at zero alpha.")
		return
	print("FEL67 LEAVING: PASS (per-tile feedback reuses painting; zero alpha retires it)")

func _check_electrified(rubble_state: Dictionary, base: Dictionary) -> void:
	var ground: Node2D = _board.get("_pixel_ground")
	var plain: Dictionary = base.duplicate(true)
	Ground.place(plain, RUBBLE_TILE, "electrified")
	_render(plain)
	await _settle()
	var decal_bytes: PackedByteArray = ground.decals.image.get_data()
	var shape_bytes: PackedByteArray = ground._shape.get_image().get_data()
	var stamps: Dictionary = ground.sheet.stamps.duplicate()
	var mixed: Dictionary = rubble_state.duplicate(true)
	Ground.place(mixed, RUBBLE_TILE, "electrified")
	_render(mixed)
	await _settle()
	if ground.decals.image.get_data() != decal_bytes or ground._shape.get_image().get_data() != shape_bytes or ground.sheet.stamps != stamps or stamps.is_empty():
		_fail("Rubble changed the Electrified floor inputs or sheet.")
		return
	print("FEL67 ELECTRIFIED: PASS (same decal and shape data; same sheet stamps)")

# Independent fixture oracle. The runtime selection lives in Surface.
func _expected_index(tile: Vector2i) -> int:
	return posmod(tile.y + 2 * (tile.x & 1), 3)

func _texture_path(painting: Node2D) -> String:
	var texture: Texture2D = painting.get("texture")
	return str(texture.get_meta("asset_source_path", texture.resource_path)) if texture != null else ""

func _record_mapping(label: String, tiles: Array[Vector2i]) -> Dictionary:
	var ground: Node2D = _board.get("_pixel_ground")
	var paintings: Dictionary = ground.get("rubble").paintings
	var art: Script = Surface
	var mapping: Dictionary = {}
	var distinct: Dictionary = {}
	for tile: Vector2i in tiles:
		var index: int = art.call("rubble_variant_index", tile)
		var path: String = _texture_path(paintings[tile])
		if index != _expected_index(tile) or path != PAINT_PATHS[index]:
			_fail("Wrong Rubble index or texture at %s." % tile)
			return {}
		if not distinct.has(index) and not _check_cel_texture(paintings[tile].get("texture"), index):
			return {}
		if not _check_alpha_part(tile, paintings[tile].get("texture"), PAINT_ALPHA_BOUNDS[index]):
			return {}
		mapping[tile] = path
		distinct[index] = true
		print("FEL67 MAPPING %s tile=%s index=%d texture=%s" % [label, tile, index, path])
	for tile: Vector2i in tiles:
		for offset: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if mapping.get(tile + offset) == mapping[tile]:
				_fail("Edge-sharing tiles at %s and %s selected the same Rubble." % [tile, tile + offset])
				return {}
	if distinct.size() != PAINT_PATHS.size():
		_fail("Fixture %s must show all three Rubble paintings." % label)
		return {}
	return mapping

func _rebuild_mappings(run: Dictionary, row: Dictionary, cluster: Dictionary, row_mapping: Dictionary, cluster_mapping: Dictionary) -> void:
	_canvas.queue_free()
	await _settle()
	await _mount(run.duplicate(true))
	if _failed: return
	_render(row)
	await _settle()
	if not _check_tiles(row, ROW_TILES, 1.0): return
	if _record_mapping("rebuilt_row", ROW_TILES) != row_mapping:
		_fail("The rebuilt board changed the row's Rubble selections.")
		return
	_render(cluster)
	await _settle()
	if not _check_tiles(cluster, CLUSTER_TILES, 1.0): return
	if _record_mapping("rebuilt_cluster", CLUSTER_TILES) != cluster_mapping:
		_fail("The rebuilt board changed the cluster's Rubble selections.")
		return
	print("FEL67 VARIANTS: PASS (formula, all three textures, edge separation, same mapping after rebuild)")

func _check_cel_texture(texture: Texture2D, index: int) -> bool:
	var variant: String = CelLook.variant_path(PAINT_PATHS[index])
	var expected := Image.new()
	if variant.is_empty() or expected.load_png_from_buffer(FileAccess.get_file_as_bytes(variant)) != OK:
		return _fail("The candidate requires the built Rubble cel variant.")
	var actual: Image = texture.get_image() if texture != null else null
	if actual == null or actual.get_size() != Vector2i(255, 255) or actual.get_used_rect() != PAINT_ALPHA_BOUNDS[index] or actual.get_data() != expected.get_data():
		return _fail("The runtime Rubble texture did not match the cel variant and approved alpha bounds.")
	return true

func _check_candidate_art() -> bool:
	var ground: Node2D = _board.get("_pixel_ground")
	var rubble: Node2D = ground.get("rubble").paintings[RUBBLE_TILE]
	var texture: Texture2D = rubble.get("texture")
	var index: int = _expected_index(RUBBLE_TILE)
	if not _check_cel_texture(texture, index): return false
	if not is_instance_valid(rubble.material) or rubble.material != _board.material:
		return _fail("The retained Rubble must share the board's world treatment.")
	var decals: Array = ground.decals.placements
	var stamps: Dictionary = ground.depth.stamps
	if ground._atlases.has(PixelField.RUBBLE) or decals.any(func(entry: Dictionary) -> bool: return entry["kind"] == PixelField.RUBBLE):
		return _fail("Pixel ground still uses the Rubble decal atlas.")
	for key: Variant in stamps:
		if key is Array and key.size() >= 3 and key[0] is Vector2i and key[1] == PixelField.RUBBLE:
			return _fail("Pixel depth still placed a Rubble stamp.")
	var floor_shader: Shader = ground._floor.material.shader
	if floor_shader.code.contains("rubble_ramp") or not is_zero_approx(ground._insets.get(RUBBLE_TILE, Color.TRANSPARENT).a):
		return _fail("Pixel floor still submits a Rubble stain.")
	print("FEL67 PIXEL GROUND: PASS (stone decals=0, stains=0, old stills=0, one painting per Rubble tile)")
	if not _check_alpha_part(RUBBLE_TILE, texture, PAINT_ALPHA_BOUNDS[index]): return false
	print("FEL67 PAINT: PASS (cel texture, anchor, scale, world material, alpha footprint)")
	return true

func _check_alpha_part(tile: Vector2i, texture: Texture2D, bounds: Rect2i) -> bool:
	var center: Vector2 = _board.call("_tile_center", tile)
	var width: float = _board.call("_tile_width")
	var scale: float = 0.8 * width / 248.0
	var art: Script = Surface
	var rect: Rect2 = art.call("rubble_rect", center, width)
	if not rect.size.is_equal_approx(Vector2.ONE * 255.0 * scale) or not (rect.position + Vector2(128.0, 190.4) * scale).is_equal_approx(center):
		return _fail("The Rubble canvas scale or anchor changed.")
	var overlay: Node = _board.get("_occlusion_silhouettes")
	var alpha_rect := Rect2(rect.position + Vector2(bounds.position) * scale, Vector2(bounds.size) * scale)
	for source: Dictionary in overlay.call("current_sources"):
		if source["kind"] != "surface" or source["tile"] != tile: continue
		for part: Dictionary in source["parts"]:
			if part["mask_texture"] == texture and part["mask_region"] == bounds and (part["rect"] as Rect2).is_equal_approx(alpha_rect):
				return true
	return _fail("Pixel Rubble occlusion is missing the selected painting alpha at %s." % tile)

func _tooltip() -> void:
	var local: Vector2 = _board.call("_tile_center", RUBBLE_TILE)
	var point: Vector2 = _board.get_global_transform_with_canvas() * local
	Hover.move_pointer(_canvas, point)
	await process_frame
	var pointer: Vector2 = _board.get_local_mouse_position()
	var entries: Array[Dictionary] = TileTooltip.decode(_board.call("_get_tooltip", pointer))
	if _canvas.gui_get_hovered_control() != _board or _board.get("_hover_tile") != RUBBLE_TILE or _board.call("_pointer_on_unit", pointer):
		_fail("The live pointer did not resolve the unoccupied Rubble tile.")
		return
	if entries.size() != 1 or entries[0]["title"] != RUBBLE_TITLE or entries[0]["description"] != RUBBLE_DESCRIPTION:
		_fail("The Rubble tile tooltip changed.")
		return
	var error: String = await Hover.capture(_board, point, RUBBLE_TITLE, _output.path_join("tooltip.png"))
	if not error.is_empty():
		_fail(error)
		return
	print("FEL67 TOOLTIP owner=board tile=%s embedded=true" % RUBBLE_TILE)

func _measure(base: Dictionary) -> void:
	var state: Dictionary = base.duplicate(true)
	for tile: Vector2i in PERF_TILES: Ground.place(state, tile, "rubble")
	Ground.place(state, RUBBLE_TILE, "ice")
	Ground.place(state, HERO_TILE, "fire")
	_render(state)
	await _settle()
	if not _check_tiles(state, PERF_TILES, 1.0): return
	if _candidate and not _check_candidate_art(): return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	var samples: Dictionary = {"frame_us": [], "submit_us": []}
	for frame: int in (PERF_WARMUP_FRAMES + PERF_SAMPLES):
		var started: int = Time.get_ticks_usec()
		_render(state, {"ambient_time_seconds": float(frame) * PERF_STEP_SECONDS})
		var submitted: int = Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		if frame >= PERF_WARMUP_FRAMES:
			samples["frame_us"].append(Time.get_ticks_usec() - started)
			samples["submit_us"].append(submitted - started)
		await process_frame
	var receipt := FileAccess.open(_output.path_join("perf.json"), FileAccess.WRITE)
	if receipt == null:
		_fail("Could not write perf.json.")
		return
	receipt.store_string(JSON.stringify({
		"samples": samples, "size": [SIZE.x, SIZE.y], "ui_scale": UI_SCALE, "seed": SEED, "ground_mode": "pixel",
		"rubble_tiles": PERF_TILES.map(func(tile: Vector2i) -> Array: return [tile.x, tile.y]),
		"engine": Engine.get_version_info()["string"], "renderer": RenderingServer.get_current_rendering_driver_name(),
	}, "  "))
	receipt.close()
	print("FEL67 PERF samples=%d rubble=%d" % [PERF_SAMPLES, PERF_TILES.size()])

func _settle() -> void:
	for frame: int in SETTLE_FRAMES: await process_frame

func _fail(message: String) -> bool:
	if not _failed:
		_failed = true
		push_error("TEST RESULT: FAIL " + message)
		_shutdown.call_deferred(1)
	return false

func _shutdown(code: int) -> void:
	if is_instance_valid(_canvas):
		_canvas.queue_free()
		await _settle()
	quit(code)
