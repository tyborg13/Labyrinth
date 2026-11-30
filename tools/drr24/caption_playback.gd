extends RefCounted
## Rehearse resolved enemy turns through RunScene and sample the submitted rig.

const Cases = preload("res://tools/fx18/cases.gd")
const Geometry = preload("res://tools/drr05/geometry.gd")
const Paths = preload("res://scripts/path_utils.gd")
const Surfaces = preload("res://scripts/board_surface_rules.gd")
const PRIMARY := {"kindle_ground": "kindle", "cinderfall": "cinderfall",
	"crownfire": "crownfire", "cinder_maw": "maw"}
const HERO_APPROACHES := [
	Vector2i(0, 2), Vector2i(2, 0), Vector2i(0, -1), Vector2i(-1, 0),
	Vector2i(1, 2), Vector2i(2, 1), Vector2i(1, -1), Vector2i(-1, 1),
]
const REHEARSAL_HELPER_SLOT := Vector2i(6, 5)
const MAX_TICKS := 600

var _finished: bool

static func state_at(initial: Dictionary, tile: Vector2i) -> Dictionary:
	var state: Dictionary = initial.duplicate(true)
	var boss: Dictionary = {}
	for enemy: Dictionary in state["enemies"]:
		if enemy["type"] == "vyraketh":
			boss = enemy
			break
	if boss.is_empty():
		return {}
	boss["pos"] = tile
	var boss_cells: Array[Vector2i] = Surfaces.footprint_tiles(boss)
	var occupied: Dictionary = {}
	for enemy: Dictionary in state["enemies"]:
		if enemy == boss:
			continue
		var cells: Array[Vector2i] = Surfaces.footprint_tiles(enemy)
		if cells.any(func(cell: Vector2i) -> bool: return boss_cells.has(cell)):
			# Rehearse this otherwise legal origin with the helper in the
			# room generator's other minion slot.
			enemy["pos"] = REHEARSAL_HELPER_SLOT
			cells = Surfaces.footprint_tiles(enemy)
		for cell: Vector2i in cells:
			occupied[cell] = true
	for key: String in ["terrain", "traps"]:
		for row: Dictionary in state.get(key, []):
			occupied[row["pos"]] = true
	state["umbra"]["stage"] = "clear"
	for offset: Vector2i in HERO_APPROACHES:
		var hero_tile: Vector2i = tile + offset
		if Paths.is_passable(state["grid"], hero_tile) and not occupied.has(hero_tile):
			state["player"]["pos"] = hero_tile
			return state
	return {}

func run(host: SceneTree, scene: Control, initial: Dictionary, tile: Vector2i, seed: int,
		intent_id: String, witness: Callable = Callable()) -> Dictionary:
	var state: Dictionary = state_at(initial, tile)
	if state.is_empty():
		print("DRR24 CAPTION TRACE no adjacent hero tile at %s" % tile)
		return {}
	var board: Control = scene.get("board_view")
	var combat: RefCounted = scene.get("_combat_engine")
	var boss_index: int = (state["enemies"] as Array).find_custom(func(enemy: Dictionary) -> bool:
		return enemy["type"] == "vyraketh")
	var boss: Dictionary = state["enemies"][boss_index]
	Cases._seed_fuel(state, boss, intent_id)
	Cases._declare(combat, state, boss, intent_id, seed)
	boss = state["enemies"][boss_index]
	if boss.get("intent", {}).get("id") != intent_id:
		print("DRR24 CAPTION TRACE declared=%s expected=%s" % [boss.get("intent", {}).get("id"), intent_id])
		return {}
	var result: Dictionary = combat.call("resolve_enemy_turn_with_steps", state.duplicate(true), boss_index)
	if (result.get("steps", []) as Array).is_empty():
		print("DRR24 CAPTION TRACE resolver returned no steps for " + intent_id)
		return {}
	var name: String = boss["intent"]["name"]
	var clip: String = PRIMARY[intent_id]
	scene.call("_set_action_banner", "")
	scene.set("_combat_state", state)
	scene.call("_render_board_state", state, {})
	await host.process_frame
	var prepared: Dictionary = scene.get("_combat_state")
	scene.set("_animation_lock", true)
	_finished = false
	_play(scene, prepared.duplicate(true), result)
	var frames: Array[Dictionary]
	var banner: Control = scene.get("action_banner")
	var scrim: Control = banner.get_node("ActionCaptionScrim")
	var hero := Geometry.pair(state["player"]["pos"])
	var observed: Dictionary = {}
	var witnessed: bool = false
	for tick: int in MAX_TICKS:
		await host.process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
		var actor: Dictionary = Geometry.unit(board, "vyraketh")
		if not actor.is_empty():
			var renderer: Node = board.call("unit_cutout_renderer", actor)
			var pose: Dictionary = renderer.call("snapshot")
			observed[str(pose.get("clip"))] = str(banner.get("text"))
			if pose.get("clip") == clip and banner.is_visible_in_tree():
				var rig: Node2D = renderer.rigs[pose["facing"]]
				var draw: Rect2 = board.get_global_transform_with_canvas() * Rect2(board.call("_unit_texture_draw_rect", actor, board.call("_unit_center", actor)))
				var caption: Rect2 = scrim.get_global_transform_with_canvas() * Rect2(scrim.call("caption_scrim_rect"))
				var frame: Dictionary = {
					"phase": pose["phase"], "facing": pose["facing"], "mirrored": pose["mirrored"],
					"draw": _rect(draw), "caption": _rect(caption), "text": banner.get("text"),
					"bones": Geometry.bones(rig, true), "source_origin": Geometry.pair(actor["pos"]),
				}
				witnessed = witness.is_valid() and bool(witness.call(frames.size(), frame, state))
				frames.append(frame)
				if witnessed:
					break
		if _finished:
			break
	scene.set("_animation_lock", false)
	scene.call("_set_action_banner", "")
	if (not _finished and not witnessed) or frames.is_empty():
		var steps: Array = (result["steps"] as Array).map(func(step: Dictionary) -> Array:
			return [step.get("kind"), step.get("label"), step.get("action_type"), step.get("reason")])
		print("DRR24 CAPTION TRACE missing intent=%s hero=%s finished=%s observed=%s steps=%s" %
			[intent_id, hero, _finished, observed, steps])
		return {}
	return {"intent": name, "intent_id": intent_id, "clip": clip, "frames": frames, "hero": hero}

func _play(scene: Control, animated: Dictionary, result: Dictionary) -> void:
	await scene.call("_animate_enemy_phase_steps", animated, result["steps"], result["state"])
	_finished = true

static func _rect(value: Rect2) -> Array[float]:
	var result: Array[float]
	result.assign([value.position.x, value.position.y, value.size.x, value.size.y])
	return result
