extends "res://tools/qa153/probe.gd"

const WarbandFixture = preload("res://tests/suites/warband_orders_suite.gd")
const TerrainFixture = preload("res://tests/suites/en04_enemies_suite.gd")
const RUN_SEED: int = 84301
const SLAGMASTER_TILE := Vector2i(5, 5)
const HERO_TILE := Vector2i(7, 5)
const EXISTING_OUTCROP_TILE := Vector2i(7, 3)
const RAISE_STONE_TILE := Vector2i(7, 7)
const BARRAGE_SIDE: int = 1
const SLAGMASTER_QUEUE_DELAY: int = 13
const RAISE_STONE_INDEX: int = 0
const STAGE_SETTLE_SECONDS: float = 0.3

func _prove() -> void:
	var scene: Control = await _new_run(RUN_SEED)
	var state: Dictionary = _state()
	var actor_key: String = state["turn_queue"][0]["actor_key"]
	_install_combat(scene, state, {"grid": state["grid"], "coord": state["room_coord"], "type": "combat", "name": state["room_name"]})
	scene._show_all_enemy_intents = true
	scene._refresh_stage_view()
	await _settle_stage(scene)
	var board: Control = scene.board_view
	var live_before: int = _live_crosses(board, actor_key)
	var prepared_before: int = _prepared_crosses(board, actor_key)
	var badges: Array = _order_badges(board).duplicate(true)
	var expanded_before: bool = board.presentation.get("show_all_enemy_intents", false)
	await _capture("case5-before")

	await scene._on_card_pressed(RAISE_STONE_INDEX)
	scene._on_board_tile_hovered(RAISE_STONE_TILE)
	await scene._on_board_tile_clicked(RAISE_STONE_TILE)
	await _settle_stage(scene)
	var live_after: int = _live_crosses(board, actor_key)
	var prepared_after: int = _prepared_crosses(board, actor_key)
	var badge_unchanged: bool = not badges.is_empty() and badges == _order_badges(board)
	var raised_outcrop: bool = (scene._combat_state["terrain"] as Array).any(
		func(entry: Dictionary) -> bool: return entry.get("pos") == RAISE_STONE_TILE and entry.get("kind") == "crag_outcrop" and entry.get("owner_kind") == "player")
	await _capture("case5-after")

	var expanded: bool = expanded_before and board.presentation.get("show_all_enemy_intents", false)
	var valid: bool = expanded and raised_outcrop and badge_unchanged and live_before == 2 and live_after == 1
	await _finish(5, valid, prepared_before == live_before and prepared_after == live_after,
		"live=%d->%d prepared=%d->%d order_unchanged=%s raised_outcrop=%s expanded=%s" % [
			live_before, live_after, prepared_before, prepared_after, badge_unchanged, raised_outcrop, expanded])

func _state() -> Dictionary:
	var state: Dictionary = WarbandFixture.battle("fire")
	state["enemies"].resize(1)
	var enemy: Dictionary = state["enemies"][0]
	enemy["pos"] = SLAGMASTER_TILE
	state["player"]["pos"] = HERO_TILE
	enemy["intent"] = WarbandFixture.authored(state, "lob_slag")
	enemy["intent"]["barrage_side"] = BARRAGE_SIDE
	state["terrain"].append(TerrainFixture.terrain(EXISTING_OUTCROP_TILE))
	state["deck"]["hand"] = ["raise_stone", "brace"]
	state["deck"]["draw"] = ["quick_stab"]
	var actor_id: int = enemy["id"]
	state["turn_queue"] = [{
		"kind": "enemy", "actor_key": "enemy_%d" % actor_id, "enemy_id": actor_id,
		"time": int(state.get("initiative_clock", 0)) + SLAGMASTER_QUEUE_DELAY, "seq": 1,
	}]
	return state

func _settle_stage(scene: Control) -> void:
	await _settle()
	await create_timer(STAGE_SETTLE_SECONDS).timeout
	scene._refresh_stage_view()

func _order_badges(board: Control) -> Array:
	return board.presentation.get("threats_at_rest", {}).get("badges", [])

func _live_crosses(board: Control, actor_key: String) -> int:
	var unit: Dictionary = board._units_by_key(board._hud_layout_units()).get(actor_key, {})
	return -1 if unit.is_empty() else _crosses(board._move_rows_for_unit(unit, unit["intent"]))

func _prepared_crosses(board: Control, actor_key: String) -> int:
	for entry: Dictionary in board._hud_layout_entries_cache:
		if entry["actor_key"] == actor_key: return _crosses(entry["layout"]["rows"])
	return -1

func _crosses(rows: Array) -> int:
	var count: int = 0
	for row: Array in rows:
		for token: Dictionary in row:
			if token.has("mark_affected_origin"): count += 1
	return count
