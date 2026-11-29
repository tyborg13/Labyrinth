extends "res://tools/qa153/probe.gd"

const Data = preload("res://scripts/game_data.gd")
const ChainFixture = preload("res://tests/suites/chain_attack_suite.gd")
const RUN_SEED: int = 84301
const CRAWLER_KEY: String = "enemy_1"
const CRAWLER_HP: int = 3
const CRAWLER_OFFSETS: Array[int] = [1, 6]
const DRAG_CARD_INDEX: int = 0
const OUTSIDE := Vector2(-100.0, -100.0)
const AT_REST: Array = [true, 2, false, true]

func _prove() -> void:
	var scene: Control = await _new_run(RUN_SEED)
	var combat: RefCounted = scene._combat_engine
	var state: Dictionary = _state(combat)
	_install_combat(scene, state, {"grid": state["grid"], "coord": state["room_coord"], "type": "combat", "name": state["room_name"]})
	await _settle()
	var board: Control = scene.board_view
	var before: Array = _disc(board)
	var rest: Dictionary = scene._rest_pass_disc_marks.duplicate(true)
	await _capture("case4-rest")
	var hero: Vector2i = state["player"]["pos"]
	var on_board: Vector2 = board.get_global_transform_with_canvas() * board.world_position_for_tile(hero)
	scene._on_card_drag_started(DRAG_CARD_INDEX, OUTSIDE)
	await scene._update_card_drag(on_board)
	var drag_active: bool = scene._pass_preview_drag_play_active()
	var drag_count: int = int(scene._pass_preview_summary().get("enemy_activations", {}).get(CRAWLER_KEY, 0))
	await _settle()
	var during: Array = _disc(board)
	var kept_rest: bool = scene._rest_pass_disc_marks == rest
	var revision_unchanged: bool = scene._combat_preview_revision == rest.get("revision", -1)
	var living: bool = scene._combat_state["enemies"][0]["hp"] == CRAWLER_HP
	await _capture("case4-drag")
	await scene._update_card_drag(OUTSIDE)
	await _settle()
	var after: Array = _disc(board)
	scene._cancel_drag_play()
	var valid: bool = before == AT_REST and drag_active and drag_count == 0 and revision_unchanged and living
	await _finish(4, valid, during == before and kept_rest and after == before,
		"disc[danger,repeats,cancelled,threat]=%s -> %s -> %s drag_activations=%d rest_kept=%s" % [before, during, after, drag_count, kept_rest])

func _state(combat: RefCounted) -> Dictionary:
	var state: Dictionary = ChainFixture.fixture(combat)
	var hero: Vector2i = state["player"]["pos"]
	var enemies: Array[Dictionary]
	var queue: Array[Dictionary]
	for offset: int in CRAWLER_OFFSETS:
		var actor_id: int = enemies.size() + 1
		var crawler: Dictionary = combat._spawned_enemy_entry(state, "crawler", actor_id, hero + Vector2i.RIGHT * offset, false)
		crawler["intent"] = Data.enemy_def("crawler")["intents"][0]
		if actor_id == 1: crawler["hp"] = CRAWLER_HP
		enemies.append(crawler)
		queue.append({"kind": "enemy", "actor_key": "enemy_%d" % actor_id, "enemy_id": actor_id, "time": actor_id, "seq": actor_id})
	state["enemies"] = enemies
	state["turn_queue"] = queue
	state["deck"]["hand"] = ["frost_nova"]
	state["deck"]["draw"] = ["quick_stab"]
	return state

func _disc(board: Control) -> Array:
	var rest: Dictionary = board.presentation.get("threats_at_rest", {})
	var threats: Array = rest.get("threats", [])
	for badge: Dictionary in rest.get("badges", []):
		if badge.get("key") == CRAWLER_KEY:
			return [badge["danger"], badge["repeats"], badge["cancelled"],
				threats.any(func(threat: Dictionary) -> bool: return threat.get("key") == CRAWLER_KEY)]
	return []
