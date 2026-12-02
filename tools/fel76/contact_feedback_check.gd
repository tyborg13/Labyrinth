extends RefCounted
## CPU raster receipts for two contact failures. The native census supplies
## framebuffer evidence separately.
const Trail = preload("res://scripts/strike_trail_fx.gd")
const Layer = preload("res://scripts/strike_trail_layer.gd")
const Lines = preload("res://scripts/pixel_fx_lines.gd")
const Pixel = preload("res://scripts/pixel_fx_layer.gd")
const Hero = preload("res://scripts/hero_strike_trail.gd")
const Enemy = preload("res://scripts/enemy_strike_trail.gd")
const Fixture = preload("res://tests/helpers/strike_trail_fixture.gd")
const EnemyFixture = preload("res://tests/helpers/enemy_strike_fixture.gd")
const RunScene = preload("res://scripts/run_scene.gd")
const Settings = preload("res://scripts/settings_store.gd")
const AttackFx = preload("res://scripts/attack_fx_library.gd")
const Action = preload("res://scripts/maquette_cutout_runtime/action.gd")

const PROOF_FPS := 30
const ECHO_SOURCE := Vector2i(4, 5)
const DRAGON_ORIGIN := Vector2i(3, 3)
const STRUCK_TILE := Vector2i(4, 4)

static func run(board: Control, expect: Callable) -> void:
	var state: Dictionary = Fixture.state()
	state["player"]["pos"] = Vector2i(2, 4)
	state["enemies"][0].merge({"type": "noctyrax", "pos": DRAGON_ORIGIN, "footprint": Vector2i(2, 2)}, true)
	state["illusions"] = [{"id": 1, "pos": ECHO_SOURCE, "hp": 1, "max_hp": 1, "block": 0}]
	var effect: Dictionary = {"kind": "melee", "illusion_echo": true, "from": ECHO_SOURCE, "to": STRUCK_TILE}
	_present(board, state, effect, Trail.CONTACT)
	var hero: RefCounted = Hero.new()
	var batches: Array[Dictionary] = hero.prepare(board, effect, Trail.CONTACT)
	var shot: Dictionary = _paint(board, batches)
	var hero_unit: Dictionary = {"type": "player", "key": "player", "role": "player"}
	var ground: Vector2 = board.world_position_for_tile(STRUCK_TILE)
	var hero_rect: Rect2 = board.call("_unit_draw_rect_for_center", hero_unit, ground)
	expect.call(is_equal_approx(float(batches[0]["knee_y"]), ground.y - Trail.KNEE_HEIGHT_FRACTION * hero_rect.size.y),
		"Triptych measures the struck tile using the hero-size knee height")
	expect.call(shot["trail_px"] > 0 and shot["glint_px"] > 0, "Triptych has a painted trail and glint")
	print("FEL76 TRIPTYCH AFTER: %d opaque trail px, %d glint px" % [shot["trail_px"], shot["glint_px"]])

	var tight: Array[Dictionary] = batches.duplicate(true)
	tight[0]["knee_y"] = 0.0
	var fallback: Dictionary = _paint(board, tight)
	expect.call(fallback["unclipped"] and fallback["trail_px"] > 0,
		"An empty clip leaves a painted trail unclipped")
	expect.call(fallback["glint_px"] == shot["glint_px"], "Glint coverage is independent of the knee line")

	var speed: float = Settings.combat_speed_scale({"combat_speed": Settings.COMBAT_FASTEST})
	var first: int = _pose_after_tick(1, speed)
	var second: int = _pose_after_tick(2, speed)
	expect.call(first == 2 and second == 4, "Fastest at 30 fps crosses from authored pose 2 to 4")
	hero = Hero.new()
	var early: Array[Dictionary] = hero.prepare(board, effect, float(first) / Trail.FALLBACK_ATTACK_POSES)
	var crossing: Array[Dictionary] = hero.prepare(board, effect, float(second) / Trail.FALLBACK_ATTACK_POSES)
	var missed_pose: Dictionary = _paint(board, crossing)
	expect.call(_paint(board, early)["glint_px"] == 0, "Windup has no contact glint")
	expect.call(missed_pose["trail_px"] > 0 and missed_pose["glint_px"] > 0, "Skipped contact paints the echo trail and glint")
	expect.call(_glint_age(crossing) == 0.0, "Skipped contact starts a fresh glint")
	expect.call(hero.prepare(board, effect, 5.0 / Trail.FALLBACK_ATTACK_POSES).is_empty(),
		"The following pose resumes the ordinary fade")
	print("FEL76 FASTEST 30 FPS %d -> %d: %d opaque trail px, %d glint px, glint age %.1f" % [
		first, second, missed_pose["trail_px"], missed_pose["glint_px"], _glint_age(crossing)])
	_check_hero_area(board, expect, first, second)

	var ordinary: Dictionary = EnemyFixture.state("warden", Vector2i(0, 1))
	var enemy_effect: Dictionary = EnemyFixture.effect("warden", ordinary)
	var enemy: RefCounted = Enemy.new()
	for phase: float in [float(first) / Trail.FALLBACK_ATTACK_POSES, float(second) / Trail.FALLBACK_ATTACK_POSES]:
		var shown: Dictionary = EnemyFixture.presentation("warden", ordinary, enemy_effect, phase)
		shown["effect_frame_count"] = Trail.FALLBACK_ATTACK_POSES
		board.set_combat_state(ordinary, [], [], Vector2i(-1, -1), "", "", {}, {}, shown)
		batches = enemy.prepare(board, enemy_effect, phase)
	var enemy_contact: Dictionary = _paint(board, batches)
	expect.call(enemy_contact["trail_px"] > 0 and enemy_contact["glint_px"] > 0 and _glint_age(batches) == 0.0,
		"Skipped enemy weapon contact also paints its peak and starts the glint")

static func _check_hero_area(board: Control, expect: Callable, first: int, second: int) -> void:
	var state: Dictionary = Fixture.state()
	var origin: Vector2i = state["player"]["pos"]
	var effect: Dictionary = {"kind": "aoe", "protagonist_melee": true, "protagonist_weapon_motion": "sword",
		"protagonist_melee_frames": Trail.FALLBACK_ATTACK_POSES, "from": origin, "to": origin}
	var hero: RefCounted = Hero.new()
	var boundary: float = AttackFx.feedback_start_progress(effect)
	var batches: Array[Dictionary]
	for pose: int in [first, second]:
		var progress: float = float(pose) / Trail.FALLBACK_ATTACK_POSES
		var body_phase: float = Action.contact_phase(progress, boundary, Trail.CONTACT)
		var shown: Dictionary = {"effect": effect, "effect_progress": progress,
			"equipped_equipment": {"weapon": Fixture.LOADOUTS["sword"]},
			"protagonist_motion": {"clip": "attack", "phase": body_phase, "direction": Vector2i(0, 1)}}
		board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, shown)
		batches = hero.prepare(board, effect, progress)
	var contact: Dictionary = _paint(board, batches)
	expect.call(contact["trail_px"] > 0 and contact["glint_px"] > 0 and _glint_age(batches) == 0.0,
		"The remapped six-pose hero attack replays the missed contact before the fade gate")
	print("FEL76 HERO SIX-POSE CONTACT: %d opaque trail px, %d glint px, glint age %.1f" % [
		contact["trail_px"], contact["glint_px"], _glint_age(batches)])

static func _paint(board: Control, batches: Array[Dictionary]) -> Dictionary:
	if batches.is_empty(): return {"trail_px": 0, "glint_px": 0, "unclipped": false}
	var viewport: Viewport = board.get_viewport()
	var grid: int = Pixel.grid_px(roundi(Pixel.viewport_pixels(viewport).y))
	var screen: Transform2D = viewport.get_stretch_transform() * board.get_global_transform_with_canvas()
	var to_cells: Transform2D = Transform2D(0.0, Vector2.ONE / grid, 0.0, Vector2.ZERO) * screen
	var knee: float = floorf((screen * Vector2(0.0, batches[0].get("knee_y", INF))).y)
	var unclipped: bool = not Layer.has_painted_trail_above(batches, to_cells, knee / grid)
	if unclipped: knee = INF
	var ramp: PackedColorArray = Pixel.trail_palette(Pixel.trail_ramp_id("none"))
	var glint_px: int = Layer.glint_cells(batches, to_cells, ramp).size() * grid * grid
	var opaque_pixels: Dictionary
	if batches[0]["shape"] in ["crescent", "streak"]:
		var style: Dictionary = Pixel.style()
		var profile: Dictionary = Lines.trail_profile(batches[0], to_cells, style["alpha_floor"], Pixel.trail_thresholds(), style["trail_shape"])
		for band: Array in profile["bands"]:
			for rect: Rect2i in band:
				for y: int in range(rect.position.y * grid, rect.end.y * grid):
					if y >= knee: break
					for x: int in range(rect.position.x * grid, rect.end.x * grid):
						opaque_pixels[Vector2i(x, y)] = true
	return {"trail_px": opaque_pixels.size(), "glint_px": glint_px, "unclipped": unclipped}

static func _glint_age(batches: Array[Dictionary]) -> float:
	for batch: Dictionary in batches:
		if batch["shape"] == "glint": return batch["age"]
	return -1.0

static func _pose_after_tick(tick: int, speed: float) -> int:
	var elapsed_usec: int = roundi(tick * speed * 1000000.0 / PROOF_FPS)
	var pose_usec: int = roundi(RunScene.ATTACK_FRAME_SECONDS * 1000000.0)
	return mini(Trail.FALLBACK_ATTACK_POSES, 1 + int(elapsed_usec / float(pose_usec)))

static func _present(board: Control, state: Dictionary, effect: Dictionary, phase: float) -> void:
	board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, {"effect": effect, "effect_progress": phase})
