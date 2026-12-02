extends SceneTree
## The resolver and both fallback views run unchanged. Observe their completion
## calls on the real RunScene, with one isolated landing step in the queue.

const En02 = preload("res://tests/suites/en02_enemies_suite.gd")
const Adapter = preload("res://assets/units/hoarfrost_seer_cutout/actions.gd")
const Maquette = preload("res://scripts/maquette_cutout_runtime/action.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Run = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const SEED := 83
const STATUS_DURATION := 1

class PlaybackScene extends "res://scripts/run_scene.gd":
	var watching: bool = false
	var fall_starts: int = 0
	var icefall_completions: int = 0
	var wind_calls: int = 0
	var _seen_fall: bool = false
	var _completing_icefall: bool = false

	func _render_board_state(display_state: Dictionary, presentation: Dictionary, stable: bool = false) -> void:
		if watching:
			var falling: bool = presentation.get("effect", {}).get("icefall_phase") == "fall"
			if falling and not _seen_fall: fall_starts += 1
			_seen_fall = falling
		super._render_board_state(display_state, presentation, stable)

	func _animate_turn_order_alongside_defeats(before: Dictionary, after: Dictionary,
			presentation: Dictionary = {}, skip_terrain: bool = false, order_before: Dictionary = {}) -> void:
		if watching: icefall_completions += 1
		_completing_icefall = true
		await super._animate_turn_order_alongside_defeats(before, after, presentation, skip_terrain, order_before)
		_completing_icefall = false

	func _animate_turn_order_and_defeats_for_run(generation: int, before: Dictionary, after: Dictionary,
			presentation: Dictionary = {}, skip_terrain: bool = false, order_before: Dictionary = {}) -> void:
		# Wind dispatches here directly; Icefall arrives through the wrapper above.
		if watching and not _completing_icefall: wind_calls += 1
		await super._animate_turn_order_and_defeats_for_run(generation, before, after, presentation, skip_terrain, order_before)

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	_run.call_deferred()

func _run() -> void:
	var engine := Combat.new()
	var battle: Dictionary = En02.fixture(engine)
	battle["enemies"][0]["intent"] = En02.intent("hoarfrost_seer", "icefall")
	var marked: Dictionary = engine.resolve_enemy_turn_with_steps(battle, 0)["state"]
	var restriction_ok: bool = true
	for status: String in ["shock", "freeze", "petrify"]:
		var trial: Dictionary = marked.duplicate(true)
		trial["enemies"][0][status] = STATUS_DURATION
		var resolved: Dictionary = engine.resolve_enemy_turn_with_steps(trial, 0)
		var mechanic_steps: Array = resolved["steps"].filter(func(step: Dictionary) -> bool:
			return str(step.get("en02_mechanic", "")).begins_with("icefall"))
		var held: bool = not marked["enemies"][0]["icefall_tiles"].is_empty() and (
			resolved["state"]["enemies"][0].get("icefall_tiles", []) == marked["enemies"][0]["icefall_tiles"])
		restriction_ok = restriction_ok and mechanic_steps.is_empty() and held
		var declaration: Dictionary = battle.duplicate(true)
		declaration["enemies"][0][status] = STATUS_DURATION
		var declare_steps: Array = engine.resolve_enemy_turn_with_steps(declaration, 0)["steps"]
		var declarations: int = declare_steps.filter(func(step: Dictionary) -> bool:
			return step.get("en02_mechanic") == "icefall_mark").size()
		restriction_ok = restriction_ok and declarations == 0
		print("FIX19 SEER %s declaration_steps=%d landing_steps=%d marks_held=%s" % [
			status, declarations, mechanic_steps.size(), held])
	var landed: Dictionary = engine.resolve_enemy_turn_with_steps(marked, 0)
	var landings: Array = landed["steps"].filter(func(step: Dictionary) -> bool: return step.get("en02_mechanic") == "icefall_land")
	if landings.size() != 1:
		print("FIX19 ICEFALL FALLBACK: FAIL (landing fixture)")
		quit(1)
		return
	var step: Dictionary = landings[0].duplicate(true)
	var actor: Dictionary = marked["enemies"][0]
	# Seer uses the explicit Hoarfrost branch when no generic adapter claims it.
	var generic: Script = Maquette.playback_adapter(step, actor)
	var real_adapter: bool = generic == Adapter or (generic == null and Adapter.handles(step, actor))
	# Only the probe tags a real resolved landing to make both adapter checks decline it.
	step["cancelled"] = true
	var bypassed: bool = Maquette.playback_adapter(step, actor) == null and not Adapter.handles(step, actor)
	var runner := Run.new()
	var run: Dictionary = runner.create_new_run(SEED, Store.default_data())
	run["mode"] = "combat"
	run["current_room_layout"] = runner._room_layout_from_combat_state(marked)
	run["combat_state"] = marked
	var instance: Node = load("res://scenes/run_scene.tscn").instantiate()
	instance.get_node("CombatPacing").free()
	instance.set_script(PlaybackScene)
	var scene := instance as PlaybackScene
	root.add_child(scene)
	current_scene = scene
	await process_frame
	scene._load_run_state(run)
	scene._close_dialogue()
	await process_frame
	scene._animation_lock = true
	scene._combat_pacing.begin_enemies()
	scene.watching = true
	await scene._animate_enemy_phase_steps(marked.duplicate(true), [step])
	scene.watching = false
	scene._combat_pacing.end_scope()
	var passed: bool = restriction_ok and real_adapter and bypassed and scene.fall_starts == 1 and (
		scene.icefall_completions == 1 and scene.wind_calls == 0)
	print("FIX19 ICEFALL FALLBACK: %s (fall_starts=%d completions=%d wind_calls=%d normal_adapter=%s bypassed=%s)" % [
		"PASS" if passed else "FAIL", scene.fall_starts, scene.icefall_completions, scene.wind_calls, real_adapter, bypassed])
	current_scene = null
	scene.queue_free()
	await process_frame
	quit(0 if passed else 1)
