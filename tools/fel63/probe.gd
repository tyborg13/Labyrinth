extends SceneTree

const Real = preload("res://tools/ptf09/real_fixture.gd")
const FixedPacing = preload("res://tools/fx15/native_capture.gd").FixedPacing
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Noctyrax = preload("res://scripts/noctyrax_cutout/renderer.gd")
const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const EVIDENCE_HERO := Vector2i(3, 3)
const READY_FRAMES: int = 600
const SETTLE_FRAMES: int = 12
const FPS: int = 30
const FRAME_STEP: float = 1.0 / FPS
const CLIP_SECONDS: int = 5
const WALK_START := Vector2i(6, 3)
const WALK_END := Vector2i(2, 3)
const HOLD_FRAMES: int = 18

var _headless: bool
var _release: bool
var _canvas: SubViewport
var _scene: Control
var _board: CombatBoardView
var _rims: Node2D
var _output: String
var _failure: String

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	_headless = DisplayServer.get_name() == "headless"
	_release = OS.get_cmdline_user_args().has("--release")
	_output = _arg("--out")
	call_deferred("_run")

func _run() -> void:
	if _output.is_empty() or DirAccess.make_dir_recursive_absolute(_output) != OK:
		_fail("Supply a writable --out directory.")
		return
	if not await _mount(_arg("--manifest")):
		_fail("Could not mount the verified Noctyrax encounter.")
		return
	var state: Dictionary = _scene.get("_combat_state").duplicate(true)
	state["player"]["pos"] = EVIDENCE_HERO
	_scene.set("_combat_state", state)
	_scene.call("_refresh_stage_view_with_state", state)
	await _settle()
	var evidence: Dictionary = _evidence()
	if evidence.is_empty():
		_fail("The staged fight lacks a threatened brazier prop.")
		return
	var tile: Vector2i = evidence["tile"]
	if not _release and not _check_ink(evidence):
		_fail("The threatened brazier must use the active unit rim and checker in the evidence pose.")
		return
	if not _headless:
		if OS.get_environment("LABYRINTH_CEL_LOOK") != "all":
			_fail("Run the native proof with LABYRINTH_CEL_LOOK=all.")
			return
		await _frame()
		_save_frame("evidence.png")
		DirAccess.make_dir_recursive_absolute(_output.path_join("frames"))
	await _walk(state, tile)
	if _headless and not _release:
		await _settle()
		if not _check_state(state, tile) and _failure.is_empty():
			_failure = "Brazier state colors did not follow the plate at submission."
	if not _failure.is_empty():
		_fail(_failure)
		return
	quit()

func _mount(path: String) -> bool:
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not manifest is Dictionary or not manifest.get("verified", false) or manifest.get("scenario") != "dragon":
		return false
	var run_id: String = manifest["run_id"]
	var home: String = manifest["verification"]["godot_home_root"]
	var source: String = home.path_join(run_id).path_join("Library/Application Support/Escape the Umbra Parallel " + run_id)
	Store.set_storage_path(source.path_join("progression.json"))
	Store.set_run_storage_path(source.path_join("current_run.save"))
	var run: Dictionary = Store.load_saved_run()
	var profile: Dictionary = Store.load_data()
	var inspection: Dictionary = run.get("dragon_inspection", {})
	if inspection.get("id") != "noctyrax" or inspection.get("depth") != 24 or inspection.get("case") != "encounter":
		return false
	for prompt: String in Tutorial.prompt_ids():
		profile = Tutorial.resolve_progression(profile, prompt)
	run["progression"] = profile
	Store.set_storage_path("user://fel63-progression.json")
	Store.set_run_storage_path("user://fel63-current-run.save")
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["reduced_motion"] = false
	if not Settings.save_settings(settings) or not Store.save_data(profile) or not Store.save_run_state(run):
		return false
	_canvas = Real.make_canvas(self)
	_canvas.disable_3d = true
	if _headless: _canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.set_meta("labyrinth_resume_saved_run", true)
	_scene = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	if _headless:
		_scene.get("_combat_pacing").free()
		var pacing := FixedPacing.new()
		_scene.set("_combat_pacing", pacing)
		pacing.install(_scene)
	_canvas.add_child(_scene)
	_scene.call("_close_dialogue")
	_board = _scene.get("board_view")
	_rims = _board._occlusion_silhouettes
	for frame: int in READY_FRAMES:
		await _frame()
		if _scene.call("initial_presentation_is_ready") and not _scene.get("_animation_lock"):
			await _settle()
			return _canvas.size == Real.SIZE and is_equal_approx(Typography.ui_scale(_scene), 1.0)
	return false

func _evidence() -> Dictionary:
	var result: Dictionary = {}
	for marker: Dictionary in _board._noctyrax_brazier_markers():
		var tile: Vector2i = marker["tile"]
		var source: Dictionary = _prop_at(tile)
		var entry: Dictionary = _rims.entries.get(_key(tile), {})
		var target: bool = not source.is_empty() and _rims._rim_targets.has(_rims.latest_sources.find(source))
		var coverage: String = "n/a" if not target else "%.6f" % _coverage(source)
		var color: String = "n/a" if not target else _hex(source["brazier_color"])
		print("FEL63 COVER brazier=%s coverage=%s on=%s color=%s target=%s" % [
			tile, coverage, entry.get("on", false), color, target])
		if marker["threatened"]: result = source
	if not result.is_empty(): print("FEL63 TETHER end_to_silhouette_px=%.3f" % _tether_distance(result))
	var boss: Dictionary = _boss()
	var renderer: Node = _board.unit_cutout_renderer(boss)
	print("FEL63 STAGE hero=%s boss=%s pose=%s brazier=%s endpoint=%s" % [
		_board.combat_state["player"]["pos"], boss["pos"], renderer.call("snapshot"), result.get("tile"),
		_board.get_global_transform_with_canvas() * _board._tile_center(result.get("tile", Vector2i.ZERO))])
	return result

func _check_ink(source: Dictionary) -> bool:
	var entry: Dictionary = _rims.entries.get(source["key"], {})
	if not entry.get("on", false): return false
	var sprite: Sprite2D = entry["sprite"]
	var ink: ShaderMaterial = sprite.material
	var rim: Color = ink.get_shader_parameter("rim_color")
	var fill: float = ink.get_shader_parameter("fill_alpha")
	var bodies: int = ink.get_shader_parameter("body_count")
	var shader_matches: bool = ink.shader == _rims.Outline or ink.shader == _rims._rim_edge_shader
	var texture_matches: bool = sprite.texture == source["mask_texture"]
	var passed: bool = (shader_matches and texture_matches and bodies > 0
		and is_equal_approx(rim.a, _rims.UNIT_ALPHA) and is_equal_approx(fill, _rims.UNIT_FILL_ALPHA))
	print("FEL63 INK rim_alpha=%.2f fill_alpha=%.2f front_bodies=%d unit_shader=%s prop_texture=%s %s" % [
		rim.a, fill, bodies, shader_matches, texture_matches, "PASS" if passed else "FAIL"])
	return passed

func _check_state(base: Dictionary, tile: Vector2i) -> bool:
	var colors: PackedStringArray
	var matched: bool = true
	var reused: bool = true
	var boss: Dictionary = _boss()
	var mask: Dictionary = _prop_at(tile)["mask"]
	for step: int in 3:
		var state: Dictionary = base.duplicate(true)
		if step == 0:
			for enemy: Dictionary in state["enemies"]:
				if enemy["id"] != boss["id"]: continue
				for action: Dictionary in enemy["intent"]["actions"]:
					action.erase("snuff_brazier")
		if step == 2:
			for brazier: Dictionary in state["guardian_braziers"]:
				if brazier["pos"] == tile: brazier["lit"] = false
		_submit(state, _walk_base())
		var marker_color: String = _plate_color(tile)
		var entry: Dictionary = _rims.entries.get(_key(tile), {})
		var sprite: Sprite2D = entry.get("sprite")
		var color: String = "missing" if sprite == null else _hex(sprite.material.get_shader_parameter("rim_color"))
		colors.append(color)
		matched = matched and color == marker_color
		_rims.sync_coverage()
		reused = reused and is_same(_prop_at(tile).get("mask"), mask)
	_submit(base, _walk_base())
	var expected := PackedStringArray(["#ffe4a0", "#ffb096", "#bbb4cd"])
	matched = matched and colors == expected
	print("FEL63 STATE lit->threatened->unlit colors=%s same_frame_as_plate=%s %s" % [
		",".join(colors), matched, "PASS" if matched else "FAIL"])
	print("FEL63 MASK reuse_across_states=%s %s" % [reused, "PASS" if reused else "FAIL"])
	return matched and reused

func _plate_color(tile: Vector2i) -> String:
	for marker: Dictionary in _board._noctyrax_brazier_markers():
		if marker["tile"] == tile:
			return "#bbb4cd" if not marker["lit"] else "#ffb096" if marker["threatened"] else "#ffe4a0"
	return "missing"

func _walk_base() -> Dictionary:
	var shown: Dictionary = _board.presentation.duplicate(false)
	# RunScene submits the brazier props again from the current state.
	var props: Array[Dictionary]
	for prop: Dictionary in shown.get("scene_props", []):
		if not str(prop.get("kind", "")).begins_with("watch_brazier_"): props.append(prop)
	shown["scene_props"] = props
	return shown

func _submit(state: Dictionary, shown: Dictionary) -> void:
	_scene.call("_render_board_state", state, shown, true)

func _walk(state: Dictionary, tile: Vector2i) -> void:
	var base: Dictionary = _walk_base()
	var boss: Dictionary = _boss()
	var key: String = boss["key"]
	var direction: Vector2i = (WALK_END - WALK_START).sign()
	var from: Vector2 = _board.world_position_for_unit_origin(boss, WALK_START)
	var to: Vector2 = _board.world_position_for_unit_origin(boss, WALK_END)
	var cycle: float = _board.source_pixel_scale_for_type("noctyrax") * Noctyrax.walk_cycle_distance()
	var times: Array[int]
	var uncovered: Dictionary = {}
	var alphas := PackedFloat32Array()
	var still: bool = false
	var frame_count: int = FPS * CLIP_SECONDS
	for frame: int in range(-HOLD_FRAMES, frame_count):
		var t: float = clampf(float(frame - HOLD_FRAMES) / (frame_count - HOLD_FRAMES * 2), 0.0, 1.0)
		var position: Vector2 = from.lerp(to, t)
		var draw_tile: Vector2i = _board._nearest_tile_for_world_position(position)
		var shown: Dictionary = _scene.call("_movement_actor_frame_presentation", base, key, position, draw_tile, boss["pos"])
		shown["noctyrax_motion"] = {key: {"clip": "walk", "direction": direction, "phase": from.distance_to(position) / cycle}}
		_submit(state, shown)
		var started: int = Time.get_ticks_usec()
		_rims.sync_coverage()
		var elapsed: int = Time.get_ticks_usec() - started
		if t > 0.0 and t < 1.0: times.append(elapsed)
		_rims._advance_rims(FRAME_STEP)
		_rims.set_process(false)
		if frame < 0:
			await _frame()
			continue
		alphas.append(float(_rims.entries.get(_key(tile), {}).get("alpha", 0.0)))
		var capture_still: bool = false
		if _all_uncovered():
			uncovered[str(frame)] = _rim_output()
			capture_still = not still
		if not _headless:
			await RenderingServer.frame_post_draw
			if capture_still:
				_save_frame("uncovered.png")
				still = true
			_save_frame("frames/%04d.png" % frame, frame in [0, frame_count - 1])
		await process_frame
	_submit(state, base)
	if not _release:
		var rose: bool = alphas.has(1.0) and alphas[0] == 0.0
		var fell: bool = alphas[alphas.size() - 1] == 0.0
		var step: float = FRAME_STEP / _rims.FADE_SECONDS
		var steps: bool = true
		for frame: int in range(1, alphas.size()):
			steps = steps and absf(alphas[frame] - alphas[frame - 1]) <= step + 0.00001
		print("FEL63 WALK frames=%d fade_in=%s fade_out=%s fade_step_matches=%s" % [frame_count, rose, fell, steps])
		if not (rose and fell and steps):
			_failure = "Walk did not exercise both fades. Min/max/start/end: %s/%s/%s/%s" % [
				Array(alphas).min(), Array(alphas).max(), alphas[0], alphas[alphas.size() - 1]]
			return
	if uncovered.is_empty() or (not _headless and not still):
		_failure = "The walk did not produce an uncovered board."
		return
	if _headless: _compare(uncovered, times)

func _all_uncovered() -> bool:
	for marker: Dictionary in _board._noctyrax_brazier_markers():
		var tile: Vector2i = marker["tile"]
		var source: Dictionary = _prop_at(tile)
		if source.is_empty() or _coverage(source) >= _rims.UNIT_ON: return false
		if float(_rims.entries.get(_key(tile), {}).get("alpha", 0.0)) > 0.0: return false
	return true

func _rim_output() -> Array:
	# The dummy renderer has no viewport pixels. Compare ordered draw inputs
	# that determine the x-ray layer's pixels, excluding runtime texture IDs.
	var output: Array = []
	for child: Node in _rims.get_children():
		if not child is Sprite2D or not child.visible or child.self_modulate.a <= 0.0: continue
		var ink: ShaderMaterial = child.material
		var draw: Array = [str(child.position), str(child.scale), str(child.z_index), str(child.self_modulate),
			str(child.texture.get_meta("asset_source_path", child.texture.resource_path)), str(child.texture.get_size()),
			str(ink.shader.code.sha256_text())]
		for parameter: Dictionary in ink.shader.get_shader_uniform_list():
			var value: Variant = ink.get_shader_parameter(parameter["name"])
			if value is Texture2D:
				value = [value.get_meta("asset_source_path", value.resource_path), str(value.get_size())]
			draw.append(str(value))
		output.append(draw)
	return output

func _compare(uncovered: Dictionary, times: Array[int]) -> void:
	times.sort()
	var median: int = times[times.size() >> 1]
	var path: String = _arg("--baseline")
	if _release:
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			_failure = "Could not write the release layer baseline."
			return
		file.store_string(JSON.stringify({"frames": uncovered, "sync_usec_median": median}))
		print("FEL63 RELEASE frames=%d sync_usec_median=%d baseline=%s" % [uncovered.size(), median, path])
		return
	var baseline: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not baseline is Dictionary or not baseline.has("frames"):
		_failure = "Supply the release --baseline JSON."
		return
	var diff: int = 0
	for frame: String in uncovered:
		if JSON.stringify(baseline["frames"].get(frame)) != JSON.stringify(uncovered[frame]):
			if diff == 0: print("FEL63 DIFF first_frame=%s" % frame)
			diff += 1
	print("FEL63 UNCOVERED frames=%d diff=%d %s" % [uncovered.size(), diff, "PASS" if diff == 0 else "FAIL"])
	print("FEL63 COST sync_usec_median=%d release=%d" % [median, baseline["sync_usec_median"]])
	if diff != 0: _failure = "Uncovered x-ray layer draw inputs differ from release."

func _save_frame(name: String, announce: bool = true) -> void:
	var image: Image = _canvas.get_texture().get_image()
	var path: String = _output.path_join(name)
	if image == null or image.get_size() != Real.SIZE or image.save_png(path) != OK:
		_failure = "Could not save " + path
	elif announce:
		print(path)

func _coverage(source: Dictionary) -> float:
	var index: int = _rims.latest_sources.find(source)
	if not source.has("key"): source = source.merged({"key": _key(source["tile"])})
	var bodies: Dictionary = _rims._registered_bodies
	var canvas: Control = _board._scene_render_layers_by_tile[source["tile"]]
	var prop := {"order": Vector3i(canvas.z_index, canvas.get_index(), -1)}
	return _rims._unit_coverage(source, source, index, _rims.latest_sources,
		_rims._front_bodies(source, prop, bodies), false)

func _tether_distance(source: Dictionary) -> float:
	var rect: Rect2 = source["rect"]
	var tile: Vector2i = source["tile"]
	var transform: Transform2D = _board.get_global_transform_with_canvas()
	var endpoint: Vector2 = transform * _board._tile_center(tile)
	var image: Image = Alpha.cpu_texture_source(source["mask_texture"])
	var cell: Vector2 = rect.size / Vector2(image.get_size())
	var distance: float = INF
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).a <= 0.0: continue
			var first: Vector2 = transform * (rect.position + Vector2(x, y) * cell)
			var last: Vector2 = transform * (rect.position + Vector2(x + 1, y + 1) * cell)
			distance = minf(distance, endpoint.distance_to(endpoint.clamp(first, last)))
	return distance

func _boss() -> Dictionary:
	for unit: Dictionary in _board._visible_units():
		if unit["type"] == "noctyrax": return unit
	return {}

func _prop_at(tile: Vector2i) -> Dictionary:
	for source: Dictionary in _rims.latest_sources:
		if source["tile"] == tile and str(source.get("prop_kind", "")).begins_with("watch_brazier_"):
			return source
	return {}

func _key(tile: Vector2i) -> String:
	return "brazier:%s" % str(tile)

func _hex(color: Color) -> String:
	return "#" + color.to_html(false)

func _settle() -> void:
	for sample: int in SETTLE_FRAMES: await _frame()

func _frame() -> void:
	await process_frame
	if not _headless: await RenderingServer.frame_post_draw

func _arg(name: String) -> String:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var index: int = args.find(name)
	return args[index + 1] if index >= 0 and index + 1 < args.size() else ""

func _fail(message: String) -> void:
	push_error("FEL63 FAIL: " + message)
	quit(1)
