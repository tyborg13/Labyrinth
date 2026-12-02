extends SceneTree

const Skills = preload("res://scripts/skill_tree_library.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Glossary = preload("res://scripts/glossary.gd")
const Sigil = preload("res://scripts/skill_tree_sigil.gd")
const EngineScript = preload("res://scripts/combat_engine.gd")
const SkillFixture = preload("res://tests/suites/skill_combat_suite.gd")
const Data = preload("res://scripts/game_data.gd")
const Ground = preload("res://scripts/board_surface_rules.gd")
const Run = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const RunScene = preload("res://scenes/run_scene.tscn")
const ICON_SIZE := Vector2i(128, 128)
const PLATE_SIZE := Vector2i(1024, 1024)
const PLATE_PATH := "res://assets/art/ui/skill_tree/plate.png"
const SIGIL_PATH := "res://scripts/skill_tree_sigil.gd"
const LABEL_BOUNDS := Rect2(0, 0, 960, 860)
const LABEL_CLEARANCE_RADIUS := 388.0
const GREEN_DIFFERENCE := 40.0 / 255.0
const VISIBLE_ALPHA := 0.05
const TEST_DECK: Array[String] = ["quick_stab", "guarded_step", "quick_stab", "guarded_step", "quick_stab"]
const HERO_READY_TIME := 2
const ACTIVE_STATUS := 1
const LETHAL_TARGET_HEALTH := 1
const RIM_BEARINGS := 720
const RIM_SAMPLE_STEP := 0.125
const RIM_TOLERANCE := 1.5
const RETREAT_SEED := 124
const RETREAT_HEALTH := 1
const RESUME_FRAMES := 14
const RESUME_VIEWPORT_SIZE := Vector2i(1920, 1080)
const RETREAT_MARKER := "last_door_finished_combat"

var _checks := 0
var _failures := 0

class PlaybackHost extends "res://scripts/run_scene.gd":
	var cut: String
	var callbacks: Array[String]

	func _ready() -> void: pass
	func _reduced_motion_enabled() -> bool: return true
	func _floating_texts_for_target_losses(_losses: Array, _status_text: String = "", _status_tile: Vector2i = Vector2i.ZERO) -> Array[Dictionary]:
		return preload("res://scripts/typed_arrays.gd").dictionaries([])

	func _play_strike_animation_frames(_frames: int, _seconds: float, _render: Callable, _strike: TileBurstFx.StrikeCue) -> void:
		await _animation_cut("strike")

	func _animate_surface_change(_before: Dictionary, _after: Dictionary, _base: Dictionary = {}, _first: Callable = Callable(), _split: bool = false, _hero_feedback: bool = false) -> void:
		await _animation_cut("surface")

	func _animate_defeats_and_terrain_destruction(_before: Dictionary, _after: Dictionary, _base: Dictionary = {}, _skip_terrain: bool = false) -> void:
		await _animation_cut("defeat")

	func _animate_player_action_step(_before: Dictionary, _after: Dictionary, _card: String, _action: Dictionary, _target: Vector2i, _chain: Array = [], _bump: Dictionary = {}, _caption: Dictionary = {}) -> void:
		await _animation_cut("push")

	func _animation_cut(boundary: String) -> void:
		callbacks.append(boundary)
		await get_tree().process_frame
		if boundary == cut: _run_load_generation += 1

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	_check_art()
	await _check_sigil()
	_check_turn_start_skill("thunderhead")
	_check_turn_start_skill("stormwall")
	await _check_replaced_playback()
	await _check_legacy_retreats()
	print("SKL06 CHECK %s checks=%d failures=%d" % ["PASS" if _failures == 0 else "FAIL", _checks, _failures])
	quit(0 if _failures == 0 else 1)

func _check_art() -> void:
	_expect(Skills.definitions().size() == 19, "The 19 shipped skills have art")
	for id: String in Skills.ordered_ids():
		var key: String = Skills.icon_key(id)
		_expect(key == "skill_" + id and Icons.all_icon_keys().has(key), "Registered skill identity: " + id)
		_expect(Icons.label(key) == Skills.display_name(id), "Registered skill label: " + id)
		_expect(Glossary.lookup(key).get("icon") == key, "Glossary skill identity: " + id)
		_expect(Icons.icon_path(key) == "res://assets/art/icons/skill_tree/%s.png" % id, "Shipped skill path: " + id)
		_check_texture(Icons.icon_texture(key), ICON_SIZE, id)
	_expect(Sigil.PLATE_TEXTURE.resource_path == PLATE_PATH, "Sigil preloads the shipped plate")
	_check_texture(Sigil.PLATE_TEXTURE, PLATE_SIZE, "plate")
	_check_rim(Sigil.PLATE_TEXTURE.get_image())

func _check_rim(image: Image) -> void:
	var center := (Vector2(image.get_size()) - Vector2.ONE) * 0.5
	var units_per_pixel: float = 2.0 * Sigil.PLATE_RADIUS / image.get_width()
	var smallest: float = INF
	var largest: float = 0.0
	# Match the review's half-alpha edge, bearing spacing and radial sampling.
	for bearing: int in range(RIM_BEARINGS):
		var direction := Vector2.from_angle(TAU * bearing / RIM_BEARINGS)
		var radius: float = ceilf(center.length())
		while radius > 0.0:
			var pixel := Vector2i((center + direction * radius).round())
			if Rect2i(Vector2i.ZERO, image.get_size()).has_point(pixel) and image.get_pixelv(pixel).a8 >= 128:
				break
			radius -= RIM_SAMPLE_STEP
		smallest = minf(smallest, radius * units_per_pixel)
		largest = maxf(largest, radius * units_per_pixel)
	print("SKL06 RIM %d bearings min=%.3f max=%.3f" % [RIM_BEARINGS, smallest, largest])
	_expect(smallest >= Sigil.PLATE_RADIUS - RIM_TOLERANCE and largest <= Sigil.PLATE_RADIUS + RIM_TOLERANCE,
		"Painted rim stays within 1.5 sigil units of the plate radius")

func _check_texture(texture: Texture2D, dimensions: Vector2i, label: String) -> void:
	if not _expect(texture != null and Vector2i(texture.get_size()) == dimensions, "Texture loads at authored size: " + label):
		return
	var image: Image = texture.get_image()
	for y: int in range(image.get_height()):
		for x: int in range(image.get_width()):
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a > VISIBLE_ALPHA and pixel.g > pixel.r + GREEN_DIFFERENCE and pixel.g > pixel.b + GREEN_DIFFERENCE:
				_expect(false, "%s has visible chroma green at (%d, %d)" % [label, x, y])
				return
	_expect(true, "No visible chroma green: " + label)

func _check_sigil() -> void:
	var sigil := Sigil.new()
	sigil.size = LABEL_BOUNDS.size
	root.add_child(sigil)
	await process_frame
	await process_frame
	var labels: Control = sigil._labels
	_expect(labels.get_child_count() == 6, "The sigil lays out six element labels")
	for label: Label in labels.get_children():
		var rect: Rect2 = label.get_rect()
		var nearest: Vector2 = Sigil.CENTER.clamp(rect.position, rect.end)
		var clearance: float = nearest.distance_to(Sigil.CENTER)
		print("SKL06 LABEL %s rect=%s radius=%.3f" % [label.text, rect, clearance])
		_expect(LABEL_BOUNDS.encloses(rect), label.text + " fits in the view box")
		_expect(clearance >= LABEL_CLEARANCE_RADIUS, label.text + " clears the plate by 8 units")
	var core_source: String = FileAccess.get_file_as_string(SIGIL_PATH)
	var plate_draw: String = core_source.get_slice("func _draw_plate()", 1).get_slice("\nfunc ", 0)
	_expect(plate_draw.count("_stage.draw_arc(") == 2 and not plate_draw.contains("draw_arc(CENTER, PLATE_RADIUS"),
		"Plate draw keeps the engraving and dotted mastery ring")
	_expect(not core_source.contains("plate_rim") and not core_source.contains("inner_ring")
		and not plate_draw.contains("draw_arc(CENTER, 380") and not plate_draw.contains("draw_arc(CENTER, 372"),
		"The painted rim owns both former strokes")
	sigil.free()

func _turn_start_fixture(combat: RefCounted, skill: String) -> Dictionary:
	var base: Dictionary = SkillFixture._state(combat, [], TEST_DECK)
	var target: Vector2i = base["player"]["pos"] + Vector2i.RIGHT
	base["enemies"][0]["pos"] = target
	base["skill_ranks"] = {skill: 1}
	base["turn_queue"] = [combat._player_actor_entry(HERO_READY_TIME, 0)]
	base["current_actor"] = {"kind": "transition"}
	if skill == "thunderhead":
		Ground.place(base, target, Skills.effect(skill)["ground"], {"actor_kind": "player"})
	return base

func _check_turn_start_skill(skill: String) -> void:
	var combat := EngineScript.new()
	var base: Dictionary = _turn_start_fixture(combat, skill)
	var target: Vector2i = base["enemies"][0]["pos"]
	var effect: Dictionary = Skills.effect(skill)
	var thunderhead: bool = skill == "thunderhead"
	var hp: int = base["enemies"][0]["hp"]
	for status: String in ["", "shock", "freeze", "petrify"]:
		var before: Dictionary = base.duplicate(true)
		if not status.is_empty(): before["player"][status] = ACTIVE_STATUS
		var fires: bool = status.is_empty()
		var expected_hp: int = hp - Data.fixed_point_amount(int(effect["damage"])) if fires and thunderhead else hp
		var expected_pos: Vector2i = target + Vector2i.RIGHT * int(effect["distance"]) if fires and not thunderhead else target
		var cursor: Dictionary = combat.begin_revealed_enemy_actions_preview(before, true)
		# Take one actor step. A full Pass forecast keeps going after a Frozen
		# turn, so its final snapshot can include a later, eligible trigger.
		combat._advance_revealed_enemy_actions_preview(cursor, 0)
		var forecast: Dictionary = combat.revealed_enemy_actions_preview_result(cursor)
		var live: Dictionary = combat.advance_one_activation_with_steps(before)
		var context: String = "%s / %s" % [skill, "unblocked" if fires else status]
		for result: Dictionary in [live, forecast]:
			var after: Dictionary = result["state"]
			var enemy: Dictionary = after["enemies"][0]
			var events: Array = after.get("skill_events", [])
			_expect(after["turn"] == before["turn"] + 1, context + " advances to the hero turn")
			_expect(enemy["hp"] == expected_hp and enemy["pos"] == expected_pos, context + " resolves expected damage and position")
			_expect(events.size() == int(fires) and (not fires or events[0]["skill_id"] == skill), context + " has only the expected trigger receipt")
		var steps: Array = live["steps"]
		_expect(steps.any(func(step: Dictionary) -> bool: return step.get("skill_id") == skill) == fires,
			context + " has only the expected presentation")
		if status == "freeze":
			var resumed: Dictionary = combat.finish_revealed_enemy_actions_preview(cursor)
			var events: Array = resumed["state"].get("skill_events", [])
			_expect(resumed["skipped_turns"] == 1 and events.size() == 1
				and events[0]["skill_id"] == skill and events[0]["turn"] == before["turn"] + 2,
				context + " Pass spans one skipped turn and triggers once at the next eligible turn")
		var enemy: Dictionary = live["state"]["enemies"][0]
		print("SKL06 TURN START %s hp=%d position=%s receipts=%d" % [context, enemy["hp"], enemy["pos"], live["state"].get("skill_events", []).size()])

func _check_replaced_playback() -> void:
	var combat := EngineScript.new()
	for cut: String in ["strike", "surface", "defeat", "push"]:
		var skill: String = "stormwall" if cut == "push" else "thunderhead"
		var state: Dictionary = _turn_start_fixture(combat, skill)
		state["enemies"][0]["hp"] = LETHAL_TARGET_HEALTH
		var result: Dictionary = combat.advance_one_activation_with_steps(state)
		var steps: Array = result["steps"].filter(func(entry: Dictionary) -> bool: return entry.get("kind") == "skill_turn_start")
		if not _expect(steps.size() == 1, cut + " reaches the skill playback fixture"): continue
		var step: Dictionary = steps[0]
		if cut == "surface": step["tiles"] = []
		var host: Node = RunScene.instantiate()
		host.set_script(PlaybackHost)
		host.cut = cut
		root.add_child(host)
		var generation: int = host._run_load_generation
		var animated: Dictionary = step["before"].duplicate(true)
		# A second skill step witnesses a stale caller continuing the sequence.
		await host._animate_enemy_phase_steps(animated, [step, step])
		var expected: Array = ["strike", "defeat"] if cut == "defeat" else [cut]
		_expect(host._run_load_generation == generation + 1, cut + " replaces the run during the awaited callback")
		_expect(host.callbacks == expected, cut + " stops remaining callbacks and steps")
		_expect(animated == step["before"], cut + " keeps the old snapshot from being applied")
		print("SKL06 REPLACED %s callbacks=%s stale_defeats=%d snapshot_applied=%s" % [
			cut, host.callbacks, host.callbacks.count("defeat") - int(cut == "defeat"), animated != step["before"]])
		host.free()

func _check_legacy_retreats() -> void:
	var engine := Run.new()
	var profile: Dictionary = Store.default_data()
	var retreat: Dictionary = engine.create_new_run(RETREAT_SEED, profile)
	var fight: Dictionary = _next_fight(engine, retreat)
	if _expect(not fight.is_empty(), "Retreat fixture has a reachable fight"):
		retreat["player_hp"] = RETREAT_HEALTH
		retreat[RETREAT_MARKER] = "last-door-fight"
		retreat["combat_state"] = fight["combat_state"]
		retreat["combat_state"]["player"]["hp"] = 0
		retreat[Run.COMBAT_CONTINUATION_KEY] = [{"boundary": "enemy_phase_continue", "resume_enemy_phase": true}]
		_use_retreat_paths("fixture")
		if _expect(Store.save_data(profile) and Store.save_run_state(retreat), "Retreat fixture saves to disk"):
			await _check_retreat_continue(engine, "fixture", true)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] != "--legacy-saves": return
	for source: String in ["release", "master"]:
		for variant: String in ["genuine", "retained"]:
			var label: String = "%s/%s" % [source, variant]
			var path: String = args[1].path_join(label)
			var target: String = _use_retreat_paths(source + "-" + variant)
			if not _expect(DirAccess.copy_absolute(path.path_join("profile.json"), target.path_join("profile.json")) == OK
				and DirAccess.copy_absolute(path.path_join("run.save"), target.path_join("run.save")) == OK, label + " copies the old save"):
				continue
			await _check_retreat_continue(engine, label, variant == "retained")

func _use_retreat_paths(label: String) -> String:
	var path: String = "user://skl06_retreat_" + label
	DirAccess.make_dir_recursive_absolute(path)
	Store.set_storage_path(path.path_join("profile.json"))
	Store.set_run_storage_path(path.path_join("run.save"))
	return path

func _check_retreat_continue(engine: RefCounted, label: String, retained: bool) -> void:
	var serialized: Dictionary = Store.load_saved_run()
	_expect(serialized.get("mode") == "room" and serialized.get("player_hp") == RETREAT_HEALTH
		and (not serialized.get("combat_state", {}).is_empty()) == retained, label + " is a retreat save with the intended board")
	var viewport := SubViewport.new()
	viewport.size = RESUME_VIEWPORT_SIZE
	root.add_child(viewport)
	root.set_meta("labyrinth_resume_saved_run", true)
	var scene := RunScene.instantiate()
	viewport.add_child(scene)
	for frame: int in range(RESUME_FRAMES): await process_frame
	var resumed: Dictionary = scene._run_state
	_expect(resumed.get("mode") == "room" and resumed.get("player_hp") == RETREAT_HEALTH
		and resumed.get("current_room") == serialized.get("current_room"), label + " Continue keeps the room and its Health")
	_expect(Store.moltshard_count(resumed.get("progression", {})) == Store.moltshard_count(serialized.get("progression", {})),
		label + " Continue preserves Moltshards")
	_expect(scene._combat_state.is_empty() and not resumed.has(Run.COMBAT_CONTINUATION_KEY) and not resumed.has(RETREAT_MARKER),
		label + " Continue clears the finished combat, pending checkpoints and marker")
	var fight: Dictionary = _next_fight(engine, resumed)
	var board: Dictionary = fight.get("combat_state", {})
	var health: int = int(board.get("player", {}).get("hp", -1))
	var outcome: String = "" if board.is_empty() else scene._combat_engine.combat_outcome(board)
	_expect(fight.get("mode") == "combat" and health == RETREAT_HEALTH and outcome.is_empty(),
		label + " starts the next fight at 1 Health")
	print("SKL06 RETREAT %s mode=%s health=%s next_health=%d next_outcome=%s" % [
		label, resumed.get("mode", ""), resumed.get("player_hp", -1), health, outcome])
	viewport.queue_free()
	await process_frame

func _next_fight(engine: RefCounted, room: Dictionary) -> Dictionary:
	for target: Vector2i in engine.available_moves(room):
		var candidate: Dictionary = engine.move_to_room(room, target)
		if candidate.get("mode") == "pre_battle": candidate = engine.begin_pre_battle_combat(candidate)
		if candidate.get("mode") == "combat": return candidate
	return {}

func _expect(ok: bool, message: String) -> bool:
	_checks += 1
	if not ok:
		_failures += 1
		push_error(message)
	return ok
