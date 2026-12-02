extends SceneTree
## Headless assertions for registrations and the production strike painter.
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Hero = preload("res://scripts/hero_strike_trail.gd")
const Enemy = preload("res://scripts/enemy_strike_trail.gd")
const Points = preload("res://scripts/enemy_strike_points.gd")
const Trail = preload("res://scripts/strike_trail_fx.gd")
const Layer = preload("res://scripts/strike_trail_layer.gd")
const Claws = preload("res://scripts/enemy_claw_marks.gd")
const Pixel = preload("res://scripts/pixel_fx_layer.gd")
const HeroFixture = preload("res://tests/helpers/strike_trail_fixture.gd")
const EnemyFixture = preload("res://tests/helpers/enemy_strike_fixture.gd")
const ContactCheck = preload("res://tools/fel76/contact_feedback_check.gd")
const BurstCheck = preload("res://tools/fel76/burst_plan_check.gd")
const KNEE_FRACTION := 0.30
const HERO_SWEEP_PHASES := [0.36, 0.40, 0.42, 0.46, 0.52, 0.58, 0.64]
const DIRECTION := Vector2i(0, 1)
const VIEW := Vector2(1920, 1080)

var _board: Control
var _checks: int
var _errors: Array[String]

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(VIEW)
	_board = Board.new()
	_board.size = VIEW
	root.add_child(_board)
	await process_frame
	_board.set_process(false)
	_rakes()
	_reduced_and_hero_clip()
	_sweeps()
	BurstCheck.run(_expect)
	var prior_errors: int = _errors.size()
	ContactCheck.run(_board, _expect)
	print("FEL76 contact_feedback_check.gd %s" % ["PASS" if _errors.size() == prior_errors else "FAIL"])
	_board.queue_free()
	await process_frame
	for error: String in _errors: push_error(error)
	print("FEL76 FOCUSED %s: %d checks, %d failures" % [
		"PASS" if _errors.is_empty() else "FAIL", _checks, _errors.size()])
	quit(0 if _errors.is_empty() else 1)

func _rakes() -> void:
	for type: String in Points.REGISTRY:
		if Points.REGISTRY[type]["kind"] != "rake": continue
		var state: Dictionary = EnemyFixture.state(type, DIRECTION)
		var effect: Dictionary = EnemyFixture.effect(type, state)
		var trail: RefCounted = Enemy.new()
		var contact: float = Points.contact(effect)
		_present(state, EnemyFixture.presentation(type, state, effect, contact))
		var batches: Array[Dictionary] = trail.prepare(_board, effect, contact)
		_check_claws(batches, type)
		var builds: int = trail.sample_build_count
		trail.prepare(_board, effect, contact + 0.01)
		_expect(builds == trail.sample_build_count, type + " reuses the renderer's sample cache")
	var no_rig: Dictionary = EnemyFixture.state("crawler", DIRECTION)
	var fallback_effect: Dictionary = EnemyFixture.effect("crawler", no_rig)
	no_rig["enemies"].clear()
	_present(no_rig, {"effect": fallback_effect, "effect_progress": Trail.CONTACT})
	var fallback: RefCounted = Enemy.new()
	_check_claws(fallback.prepare(_board, fallback_effect, Trail.CONTACT), "missing claw point")
	_expect(fallback.resolved.get("fallback", false), "Missing point records the target fallback")
	_expect(fallback.resolved.get("glint_anchor") == Trail.target_body(_board, no_rig["player"]["pos"])["contact"],
		"Missing point uses the target contact point")
	var area_state: Dictionary = EnemyFixture.state("tharokh", DIRECTION)
	var area: Dictionary = EnemyFixture.effect("tharokh", area_state, "area")
	var area_tile: Vector2i = area["tiles"][0]
	_present(area_state, EnemyFixture.presentation("tharokh", area_state, area, 0.42, true))
	var static_batches: Array[Dictionary] = Enemy.area_rake(_board, area, area_tile, 0.42)
	_expect(static_batches.size() == 1 and static_batches[0]["shape"] == "claws",
		"Reduced dragon area retains the static claw stamp")
	_present(area_state, EnemyFixture.presentation("tharokh", area_state, area, 0.42))
	var animated: Array[Dictionary] = Enemy.area_rake(_board, area, area_tile, 0.42)
	_expect(animated.size() >= 3 and animated[0]["shape"] == "stroke", "Dragon area retains its per-tile profile")
	print("FEL76 RAKE CHECKED: registry, missing point, and dragon per-tile routes")

func _check_claws(batches: Array[Dictionary], label: String) -> void:
	_expect(not batches.is_empty() and batches[0]["shape"] == "claws", label + " emits claw marks")
	if batches.is_empty() or batches[0]["shape"] != "claws": return
	var lanes: Array[Dictionary] = Claws.cells(batches[0], Transform2D.IDENTITY, float(Pixel.style()["alpha_floor"]), Pixel.trail_thresholds())
	_expect(lanes.size() == 3, label + " has three raster lanes at contact")
	var glints: Array = batches.filter(func(batch: Dictionary) -> bool: return batch["shape"] == "glint")
	_expect(glints.size() == 1 and glints[0]["point"] == batches[0]["center"], label + " uses one contact anchor")
	_expect(batches[0]["center"].y < batches[0]["knee_y"], label + " is registered above the target knee")

func _reduced_and_hero_clip() -> void:
	var hero: RefCounted = Hero.new()
	for motion: String in ["sword", "heavy", "stab", "thrust", "lash"]:
		var state: Dictionary = HeroFixture.state(DIRECTION)
		var from: Vector2i = state["player"]["pos"]
		var to: Vector2i = state["enemies"][0]["pos"]
		var effect: Dictionary = {"kind": "melee", "protagonist_melee": true, "protagonist_weapon_motion": motion,
			"from": from, "to": to}
		var shown: Dictionary = {"effect": effect, "equipped_equipment": {"weapon": HeroFixture.LOADOUTS[motion]}}
		for progress: float in HERO_SWEEP_PHASES:
			shown["effect_progress"] = progress
			shown["protagonist_motion"] = {"clip": "attack", "phase": progress, "direction": DIRECTION}
			_present(state, shown)
			var submitted: Array[Dictionary] = hero.prepare(_board, effect, progress)
			if not submitted.is_empty():
				var unit: Dictionary = state["enemies"][0].merged({"key": "enemy_1"})
				var foot: Vector2 = _board.world_position_for_unit_origin(unit, to)
				var body: Rect2 = _board.call("_unit_draw_rect_for_center", unit, _board.call("_unit_center", unit))
				var knee: float = foot.y - KNEE_FRACTION * body.size.y
				_expect(is_equal_approx(float(submitted[0]["knee_y"]), knee), motion + " carries the target's body knee")
				_expect(is_equal_approx(Layer.knee_clip_rect(Rect2(Vector2.ZERO, VIEW), knee).end.y, knee),
					motion + " cuts the entire composited stamp at the knee")
			_present(state, shown.merged({"reduced_motion": true}, true))
			_expect(hero.prepare(_board, effect, progress).is_empty(), motion + " emits no reduced-motion trail")
	var enemy: RefCounted = Enemy.new()
	for type: String in ["crawler", "warden", "ash_hound", "ashen_reaver", "harrier", "lightning_wisp"]:
		var state: Dictionary = EnemyFixture.state(type, DIRECTION)
		var effect: Dictionary = EnemyFixture.effect(type, state)
		for progress: float in HERO_SWEEP_PHASES:
			_present(state, EnemyFixture.presentation(type, state, effect, progress, true))
			_expect(enemy.prepare(_board, effect, progress).is_empty(), type + " emits no reduced-motion trail")
	print("FEL76 REDUCED AND CLIP CHECKED: hero and enemy at multiple attack phases")

func _sweeps() -> void:
	for type: String in ["ashen_reaver", "warden", "ash_hound"]:
		var state: Dictionary = EnemyFixture.state(type, DIRECTION)
		var effect: Dictionary = EnemyFixture.effect(type, state, "guardian_area" if type == "ashen_reaver" else "")
		var peak: float = Points.contact(effect)
		var cutoff: float = float(ceili(peak * 60.0))
		var trail: RefCounted = Enemy.new()
		for frame: int in range(int(cutoff) - 8, int(cutoff) + 1):
			var phase: float = float(frame) / 60.0
			var shown: Dictionary = EnemyFixture.presentation(type, state, effect, phase)
			shown["effect_frame_count"] = 60
			_present(state, shown)
			var batches: Array[Dictionary] = trail.prepare(_board, effect, phase)
			if frame < cutoff - 6:
				_expect(batches.is_empty(), type + " is dark beyond the six-frame lead")
			if frame == int(cutoff):
				_expect(not batches.is_empty() and batches[0]["shape"] == "crescent", type + " submits a contact crescent")
				if not batches.is_empty():
					_expect(is_equal_approx(float(batches[0].get("alpha", 0.0)), 1.0), type + " peaks at contact")
					_expect(is_equal_approx(float(trail.resolved.get("visual_progress", 0.0)), Trail.CONTACT),
						type + " uses normalized .42 contact")
					_expect(batches[0].has("knee_y"), type + " passes its target's clip to the painter")
					var source: Dictionary = Enemy.actor(_board, effect)
					var center: Vector2 = (_board.call("_unit_draw_rect", source) as Rect2).get_center()
					var target: Vector2i = Enemy.strike_target_tile(_board, effect)
					var axis: Vector2 = (_board.world_position_for_tile(target) - _board.world_position_for_tile(source["pos"])).normalized()
					var forward: bool = true
					for tip: Vector2 in batches[0].get("points", PackedVector2Array()):
						forward = forward and (tip - center).dot(axis) >= 0.0
					_expect(forward, type + " contact path is on the target side")
	print("FEL76 SWEEP CHECKED: Reaver, Warden and Hound contact and lead")

func _present(state: Dictionary, shown: Dictionary) -> void:
	_board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, shown)

func _expect(ok: bool, message: String) -> void:
	_checks += 1
	if not ok and not _errors.has(message): _errors.append(message)
