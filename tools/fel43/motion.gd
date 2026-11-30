extends SceneTree

# Portable probe: production scripts resolve against the project under test.
const Board = preload("res://scripts/combat_board_view.gd")
const Hero = preload("res://scripts/protagonist_cutout/renderer.gd")
const Ranged = preload("res://scripts/protagonist_cutout/ranged_action.gd")
const MaquetteAction = preload("res://scripts/maquette_cutout_runtime/action.gd")
const Vaeloryx = preload("res://scripts/vaeloryx_cutout/renderer.gd")
const SIZE := Vector2i(1920, 1080)
const GRID_SIDE := 9
const HP := 20
const HERO_PATH := [Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4), Vector2i(5, 4)]
const CROWD := [["chainbound_gaoler", Vector2i(4, 5)], ["crawler", Vector2i(3, 3)],
	["frostglass_lancer", Vector2i(5, 5)], ["warden", Vector2i(6, 4)]]
const ENEMY_MOVES := [["enemy_2", "crawler_motion", Vector2i(4, 3)],
	["enemy_4", "warden_motion", Vector2i(6, 5)]]
# Debug-only attack choreography, on the original crowded board.
const ENEMY_MELEE := ["enemy_4", "warden_motion", "melee", "marching_blow", "attack"]
const ENEMY_RANGED := ["enemy_1", "chainbound_gaoler_motion", "ranged", "manacle_pin"]
const ENEMY_CRAWLER := ["enemy_2", "crawler_motion", "melee", "", "attack"]
const DRAGON_STEP := Vector2i.RIGHT
const SETTLE := 60
const WALK_FRAMES_PER_TILE := 18
const ATTACK_FRAMES := 36
const REST_FRAMES := 60
const GALLERY_ATTACK_FRAMES := 30
const MODEL_WARMUP := 12
const PROFILE_CROWD_FRAMES := 240
const PROFILE_CROWD_ORIGIN := Vector2i(3, 2)
const PROFILE_CROWD_COLUMNS := 3
const PROFILE_HERO_TILE := Vector2i(4, 6)
const NONE := Vector2i(-1, -1)
const OUTPUT := "user://probes/fel43"
const CONTRACT_DRY_RUN := "--contract-dry-run"
const MOTION_WITNESSES := {
	"hero_walk_3": [["player", "walk"]],
	"hero_melee": [["player", "attack"]],
	"hero_ranged": [["player", "shoot"]],
	"enemy_turn_two_movers": [["enemy_2", "walk"], ["enemy_4", "walk"]],
	"dragon_move": [["vaeloryx", "walk"]],
}

signal processed

var _dry: bool
var _board: Control
var _host: Node
var _model: RefCounted
var _state: Dictionary
var _presentation: Dictionary
var _encounter: Script
var _fixture_name: String
var _cases: Dictionary
var _previous: int
var _focused: bool = true
var _motion_valid: bool = true
var _cpu_profile: bool
var _captures: PackedStringArray

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 3 or args.size() > 4:
		_fail("expected fixture directory, times.json, encounter.gd, and optional headless model or --contract-dry-run")
		return
	_dry = DisplayServer.get_name() == "headless"
	var contract_dry: bool = _dry and args.size() == 4 and args[3] == CONTRACT_DRY_RUN
	_encounter = load(args[2])
	if _encounter == null:
		_fail("could not load encounter helper")
		return
	if _dry and args.size() == 4 and not contract_dry: _model = (load(args[3]) as Script).new()
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_factor = 1.0
	OS.low_processor_usage_mode = false
	_cpu_profile = _model != null and OS.get_environment("LABYRINTH_FEL43_PROFILE") == "1"
	if _dry and not contract_dry and not _cpu_profile:
		# Existing synthetic fel-37 count fixtures, with matching sample lengths.
		await _gallery_cases()
	# These are the two contract takes, shared by native and the launcher dry run.
	await _setup_crowd()
	await _crowd_cases()
	if not _capture("enemy_turn"):
		_fail("could not capture the two-enemy turn")
		return
	await _clear_board()
	if not await _setup_dragon(args[0]):
		_fail("depth-4 Vaeloryx did not settle")
		return
	await _record("depth4_idle", REST_FRAMES, func(_frame: int) -> void: pass)
	var dragon: Dictionary = _encounter._dragon(_board)
	var tile: Vector2i = dragon["pos"]
	await _record("dragon_move", WALK_FRAMES_PER_TILE, func(frame: int) -> void:
		_submit(_travel(dragon, "vaeloryx_motion", tile, tile + DRAGON_STEP, frame, 0.0)))
	if _cpu_profile:
		await _clear_board()
		await _profile_crowd()
	if not _motion_valid:
		_fail("a scripted actor did not present the expected clip")
		return
	if not _focused:
		_fail("native timing window lost focus")
		return
	if not _capture("dragon_move"):
		_fail("could not capture dragon motion")
		return
	await _clear_board()
	await _attack_replays()
	if not _motion_valid:
		_fail("a scripted attacker did not present the expected clip")
		return
	var output := FileAccess.open(args[1], FileAccess.WRITE)
	if output == null:
		_fail("could not write " + args[1])
		return
	output.store_string(JSON.stringify({"cases": _cases, "captures": Array(_captures), "dry": _dry,
		"renderer": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(), "godot": Engine.get_version_info()}))
	output.close()
	print("FEL43 MOTION %s cases=%d output=%s PASS" % ["DRY" if _dry else "NATIVE", _cases.size(), args[1]])
	quit()

func _gallery_cases() -> void:
	_fixture_name = "fel37"
	_new_board()
	var gallery: Script = load(get_script().resource_path.get_base_dir().path_join("../fel36/board_case.gd"))
	gallery.submit(_board, "crawler", "front")
	_state = _board.combat_state
	_presentation = _board.presentation
	await _warm_up()
	await _record("held_idle", REST_FRAMES, func(_frame: int) -> void: pass)
	await _record("melee_uncovered", GALLERY_ATTACK_FRAMES, func(frame: int) -> void:
		_submit(_crawler_action("enemy_1", "attack", Vector2i.DOWN, frame)))
	_presentation = {}
	_state = {"grid": _state["grid"], "room_coord": Vector2i.ONE, "turn": 1,
		"player": _unit(0, "player", Vector2i(7, 5)),
		"enemies": [_unit(1, "vaeloryx", Vector2i(5, 5)), _unit(2, "crawler", Vector2i(4, 4))]}
	await _settle()
	await _record("behind_dragon", REST_FRAMES, func(_frame: int) -> void: pass)
	for clip: String in ["attack", "lunge"]:
		await _record("covered_" + clip, GALLERY_ATTACK_FRAMES, func(frame: int) -> void:
			_submit(_crawler_action("enemy_2", clip, Vector2i.RIGHT, frame)))
		await _settle()
	await _clear_board()

static func _crawler_action(key: String, variant: String, direction: Vector2i, frame: int) -> Dictionary:
	return {"crawler_motion": {key: {"clip": "attack", "variant": variant,
		"phase": float(frame) / GALLERY_ATTACK_FRAMES, "direction": direction}}}

func _setup_crowd() -> void:
	_fixture_name = "normal"
	_new_board()
	var grid: Array = []
	var warnings: Array[Vector2i]
	for y: int in GRID_SIDE:
		var row: Array = []
		for x: int in GRID_SIDE:
			var wall: bool = x == 0 or y == 0 or x == GRID_SIDE - 1 or y == GRID_SIDE - 1
			row.append("wall" if wall else "floor")
			if not wall: warnings.append(Vector2i(x, y))
		grid.append(row)
	var enemies: Array[Dictionary]
	for index: int in CROWD.size():
		enemies.append(_unit(index + 1, CROWD[index][0], CROWD[index][1]))
	_state = {"grid": grid, "room_coord": Vector2i.ZERO, "turn": 1,
		"player": _unit(0, "player", HERO_PATH[0]), "enemies": enemies}
	_presentation = {"threats_at_rest": {"hero_tile": HERO_PATH[0],
		"threats": [{"key": "enemy_1", "tiles": warnings}]}}
	await _settle()

func _crowd_cases() -> void:
	await _record("normal_idle", REST_FRAMES, func(_frame: int) -> void: pass)
	var hero: Dictionary = _actor("player")
	var stride: float = _board.protagonist_source_pixel_scale() * Hero.walk_cycle_distance()
	var length: float = _board.world_position_for_unit_origin(hero, HERO_PATH[0]).distance_to(
		_board.world_position_for_unit_origin(hero, HERO_PATH[1]))
	await _record("hero_walk_3", WALK_FRAMES_PER_TILE * 3, func(frame: int) -> void:
		var segment: int = frame / WALK_FRAMES_PER_TILE
		_submit(_travel(hero, "protagonist_motion", HERO_PATH[segment], HERO_PATH[segment + 1],
			frame % WALK_FRAMES_PER_TILE, length * segment / stride)))
	_state = _state.duplicate(true)
	_state["player"]["pos"] = HERO_PATH.back()
	await _settle()
	for name: String in ["hero_melee", "hero_ranged"]:
		await _record(name, ATTACK_FRAMES, _hero_attack.bind(name))
		await _settle()
	var movers: Array[Dictionary]
	for move: Array in ENEMY_MOVES: movers.append(_actor(move[0]))
	await _record("enemy_turn_two_movers", WALK_FRAMES_PER_TILE * movers.size(), func(frame: int) -> void:
		var index: int = frame / WALK_FRAMES_PER_TILE
		var move: Array = ENEMY_MOVES[index]
		if frame == WALK_FRAMES_PER_TILE:
			_state = _state.duplicate(true)
			_state["enemies"][1]["pos"] = ENEMY_MOVES[0][2]
		_submit(_travel(movers[index], move[1], movers[index]["pos"], move[2], frame % WALK_FRAMES_PER_TILE, 0.0)))

func _hero_attack(frame: int, name: String) -> void:
	var from: Vector2i = HERO_PATH.back()
	var target: Vector2i = CROWD[2][1] if name == "hero_melee" else CROWD[1][1]
	var t: float = float(frame) / ATTACK_FRAMES
	var effect := {"kind": "melee" if name == "hero_melee" else "ranged",
		"actor_key": "player", "from": from, "to": target}
	var motion := {"clip": "attack", "phase": t, "direction": target - from}
	if name == "hero_ranged":
		effect["protagonist_ranged"] = "shoot"
		motion = Ranged.motion_for_effect(effect, t)
	_submit({"protagonist_motion": motion, "effect": effect, "effect_progress": t})

func _attack_replays() -> void:
	await _setup_crowd()
	_state = _state.duplicate(true)
	_state["player"]["pos"] = HERO_PATH.back()
	await _settle()
	for name: String in ["hero_melee", "hero_ranged"]:
		for take: String in ["_first", "_repeat"]:
			await _record(name + take, ATTACK_FRAMES, _hero_attack.bind(name), MOTION_WITNESSES[name])
			await _settle()
	var ranged_effect := {"kind": ENEMY_RANGED[2], "intent_id": ENEMY_RANGED[3]}
	var ranged_clip: String = MaquetteAction.clip_for(ranged_effect, _actor(ENEMY_RANGED[0]))
	if ranged_clip.is_empty():
		_motion_valid = false
		return
	var ranged: Array = ENEMY_RANGED + [ranged_clip]
	var cases := {"enemy_melee": [ENEMY_MELEE], "enemy_ranged": [ranged],
		"enemy_turn_three_attackers": [ENEMY_MELEE, ranged, ENEMY_CRAWLER]}
	for name: String in cases:
		var attacks: Array = cases[name]
		var witnesses: Array = []
		for attack: Array in attacks: witnesses.append([attack[0], attack[4]])
		# Use a fresh renderer history for the first take of each case.
		await _clear_board()
		await _setup_crowd()
		_state = _state.duplicate(true)
		_state["player"]["pos"] = HERO_PATH.back()
		await _settle()
		for take: String in ["_first", "_repeat"]:
			await _record(name + take, ATTACK_FRAMES * attacks.size(), _enemy_attack.bind(attacks), witnesses)
			await _settle()

func _enemy_attack(frame: int, attacks: Array) -> void:
	@warning_ignore("integer_division")
	var attack: Array = attacks[frame / ATTACK_FRAMES]
	var actor: Dictionary = _actor(attack[0])
	var from: Vector2i = actor["pos"]
	var target: Vector2i = _state["player"]["pos"]
	var phase: float = float(frame % ATTACK_FRAMES) / ATTACK_FRAMES
	var effect := {"actor_key": attack[0], "kind": attack[2], "intent_id": attack[3],
		"from": from, "to": target}
	var motion := {"clip": attack[4], "phase": phase, "direction": target - from}
	_submit({attack[1]: {attack[0]: motion}, "effect": effect, "effect_progress": phase})

# Match the 13-actor idle fixture from fel-38's profiler.
func _profile_crowd() -> void:
	await _setup_crowd()
	_state = _state.duplicate(true)
	var roster: PackedStringArray = ["crawler", "chainbound_gaoler", "frostglass_lancer", "gale_herald",
		"ashbound_guard", "storm_cantor", "cinder_hexer", "gloam_stalker", "gust_shrike",
		"briar_weaver", "hollow_mimic", "glacial_mirror"]
	var enemies: Array[Dictionary]
	for i: int in roster.size():
		var tile: Vector2i = PROFILE_CROWD_ORIGIN + Vector2i(i % PROFILE_CROWD_COLUMNS, i / PROFILE_CROWD_COLUMNS)
		enemies.append(_unit(i + 1, roster[i], tile))
	_state["enemies"] = enemies
	_state["player"]["pos"] = PROFILE_HERO_TILE
	_presentation = {}
	await _settle()
	for frame: int in SETTLE: await _next_frame()
	await _record("crowded_idle", PROFILE_CROWD_FRAMES, func(_frame: int) -> void: pass)

func _setup_dragon(fixture: String) -> bool:
	_fixture_name = "depth4"
	var scene: Control = _encounter.load_encounter(root, fixture, false, _dry)
	if scene == null: return false
	_host = scene
	_board = scene.get("board_view")
	for frame: int in _encounter.SETTLE_LIMIT:
		await _next_frame()
		if _encounter.ready(scene, _board): break
	if not _encounter.ready(scene, _board): return false
	_state = _board.combat_state
	_presentation = _board.presentation
	await _settle()
	return true

func _new_board() -> void:
	_board = Board.new()
	_host = _board
	root.add_child(_board)
	_board.size = SIZE

func _clear_board() -> void:
	_host.queue_free()
	_board = null
	await _next_frame()

static func _unit(id: int, type: String, tile: Vector2i) -> Dictionary:
	return {"id": id, "type": type, "pos": tile, "hp": HP, "max_hp": HP}

func _actor(key: String) -> Dictionary:
	for unit: Dictionary in _board._visible_units():
		if unit["key"] == key: return unit
	return {}

func _travel(unit: Dictionary, motion_key: String, from: Vector2i, to: Vector2i, frame: int,
		phase_base: float) -> Dictionary:
	var fraction: float = float(frame + 1) / WALK_FRAMES_PER_TILE
	var start: Vector2 = _board.world_position_for_unit_origin(unit, from)
	var end: Vector2 = _board.world_position_for_unit_origin(unit, to)
	var point: Vector2 = start.lerp(end, fraction)
	var key: String = unit["key"]
	var cycle: float = 1.0
	if key == "player": cycle = start.distance_to(end) / (_board.protagonist_source_pixel_scale() * Hero.walk_cycle_distance())
	if unit["type"] == "vaeloryx":
		cycle = start.distance_to(end) / (_board.vaeloryx_source_pixel_scale() * Vaeloryx.walk_cycle_distance())
	var motion := {"clip": "walk", "direction": to - from, "phase": phase_base + fraction * cycle}
	return {"unit_world_positions": {key: point}, "unit_footprint_world_positions": {key: point},
		"unit_draw_tiles": {key: _board.draw_tile_for_unit_origin(unit, to)},
		motion_key: motion if key == "player" else {key: motion}}

func _submit(extra: Dictionary) -> void:
	var none: Array[Vector2i]
	_board.set_combat_state(_state, none, none, NONE, "", "", {}, {}, _presentation.merged(extra, true))

func _settle() -> void:
	_submit({})
	await _warm_up()

func _warm_up() -> void:
	for frame: int in SETTLE: await _next_frame()
	if _model != null:
		for frame: int in MODEL_WARMUP:
			_model.begin()
			await _next_frame()

func _record(name: String, frames: int, submit: Callable, witnesses: Array = []) -> void:
	var times := PackedInt64Array()
	var counts: Array[Dictionary]
	if witnesses.is_empty(): witnesses = MOTION_WITNESSES.get(name, [])
	_previous = Time.get_ticks_usec()
	for frame: int in frames:
		if _model != null: _model.begin()
		submit.call(frame)
		await _next_frame()
		var now: int = Time.get_ticks_usec()
		if not _dry:
			_focused = _focused and DisplayServer.window_is_focused()
			times.append(now - _previous)
		_previous = now
		if _model != null: counts.append(_model.finish(_board))
		if _dry:
			for index: int in witnesses.size():
				if frame != int((index + 0.5) * frames / witnesses.size()): continue
				_check_clip(name, witnesses[index][0], witnesses[index][1])
	_cases[name] = {"fixture": _fixture_name, "frames": frames, "frame_usec": Array(times), "counts": counts}

func _check_clip(case_name: String, actor: String, expected: String) -> void:
	var unit: Dictionary = _encounter._dragon(_board) if actor == "vaeloryx" else _actor(actor)
	var renderer: Node = _board.unit_cutout_renderer(unit) if not unit.is_empty() else null
	var clip: String = renderer.snapshot().get("clip", "") if is_instance_valid(renderer) else ""
	print("FEL43 CLIP case=%s actor=%s expected=%s shown=%s" % [case_name, actor, expected, clip])
	_motion_valid = _motion_valid and clip.begins_with(expected)

func _next_frame() -> void:
	if _dry:
		await process_frame
		processed.emit.call_deferred()
		await processed
		if _cpu_profile: _model.before_predraw()
		RenderingServer.frame_pre_draw.emit()
		if _model != null: _model.ordinary_draw(root)
		RenderingServer.frame_post_draw.emit()
	else:
		await RenderingServer.frame_post_draw

func _capture(name: String) -> bool:
	var filename: String = "fel43-" + name + ".png"
	_captures.append(filename)
	if _dry: return true
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	var path: String = OUTPUT.path_join(filename)
	var image: Image = root.get_texture().get_image()
	if image == null or image.get_size() != SIZE or image.save_png(path) != OK: return false
	print(ProjectSettings.globalize_path(path))
	return true

func _fail(reason: String) -> void:
	push_error("FEL43 " + reason)
	quit(1)
