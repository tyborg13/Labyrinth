extends RefCounted

## The shared production wind-push slide, without inventing a walk or throw.
static func animate(scene: Control, before: Dictionary, after: Dictionary, actors: Array[Dictionary], base: Dictionary = {}) -> void:
	var engine: RefCounted = scene._combat_engine
	var reduced: bool = scene._reduced_motion_enabled()
	var badges: Array = scene.board_view.presentation.get("threats_at_rest", {}).get("badges", [])
	if badges.is_empty() and not reduced:
		badges = preload("res://scripts/intent_badges.gd").build(engine, before, before).get("badges", [])
	var displacement_started: Array[bool] = [false]
	await scene._play_timed_animation_frames(1 if reduced else scene.MOVE_STEP_FRAMES, 0.0 if reduced else scene.MOVE_FRAME_SECONDS, func(frame: int) -> void:
		var progress: float = 1.0 if reduced else float(frame) / float(scene.MOVE_STEP_FRAMES)
		var positions: Dictionary = {}
		var landing_tiles: Dictionary = {}
		var snapped_actors: Array[String]
		for actor: Dictionary in actors:
			var key: String = engine._surface_actor_key(str(actor["kind"]), int(actor["id"]))
			var start: Vector2 = scene.board_view._tile_center(actor["unit"]["pos"])
			var destination: Vector2i = engine._surface_actor(after, str(actor["kind"]), int(actor["id"])).get("pos", actor["unit"]["pos"])
			var finish: Vector2 = scene.board_view._tile_center(destination)
			if reduced and start != finish: snapped_actors.append(key)
			landing_tiles[key] = destination
			positions[key] = start.lerp(finish, progress)
		var shown: Dictionary = base.duplicate()
		shown["effect_progress"] = progress
		shown["unit_world_positions"] = positions
		# This sample moves the body before the settled combat state is
		# published. Retire its old connector for that single submission.
		if not snapped_actors.is_empty(): shown["forced_connector_transit"] = snapped_actors
		if not displacement_started[0]:
			displacement_started[0] = true
			shown["displacement_starts"] = positions.keys()
		if not reduced:
			shown["forced_hud_tiles"] = landing_tiles
			shown["forced_intent_badges"] = badges
		scene._render_board_state(before, shown))

const FRAME_SECONDS := 1.0 / 60.0
const TRAVEL_BASE := 5
const TRAVEL_PER_TILE := 3
const TRAVEL_CAP := 20
const BUMP_FRAMES := 2
const RETURN_FRAMES := 5
const BUMP_TILES := 0.25
const RECOIL = preload("res://scripts/combat_pacing.gd")

static func travel_frames(distance: int) -> int:
	return mini(TRAVEL_CAP, TRAVEL_BASE + TRAVEL_PER_TILE * distance) if distance > 0 else 0

static func ease_out(progress: float) -> float:
	return 1.0 - pow(1.0 - clampf(progress, 0.0, 1.0), 3.0)

static func position(start: Vector2, finish: Vector2, step: Vector2, travel: int, frame: int, blocked: bool) -> Vector2:
	if frame <= travel and travel > 0:
		var progress: float = float(frame) / travel
		return start.lerp(finish, progress if blocked else ease_out(progress))
	if not blocked:
		return finish
	var bump: int = frame - travel
	var weight: float = float(bump) / BUMP_FRAMES if bump <= BUMP_FRAMES else 1.0 - ease_out(float(bump - BUMP_FRAMES) / RETURN_FRAMES)
	return finish + step * BUMP_TILES * clampf(weight, 0.0, 1.0)

static func show_position(board: Control, shown: Dictionary, key: String, unit: Dictionary, world: Vector2, tile: Vector2i) -> void:
	var positions: Dictionary = shown.get_or_add("unit_world_positions", {})
	positions[key] = world
	var draw_tiles: Dictionary = shown.get_or_add("unit_draw_tiles", {})
	draw_tiles[key] = board.draw_tile_for_unit_origin(unit, tile)
