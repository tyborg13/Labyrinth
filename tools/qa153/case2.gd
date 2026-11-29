extends "res://tools/qa153/probe.gd"

const Fixtures = preload("res://tests/suites/en03_enemies_suite.gd")
const HERO_POS := Vector2i(3, 3)
const FIRST_MIRROR_POS := Vector2i(3, 5)
const CASTING_MIRROR_POS := Vector2i(5, 5)
const REFLECT_HOVER := Vector2i(3, 4)
const CLEAR_HOVER := Vector2i(3, 1)
const CASTING_MIRROR_KEY: String = "enemy_3"
const REFLECT_DAMAGE: int = 4

func _prove() -> void:
	var scene: Control = await _new_run(Fixtures.TEST_SEED)
	var mirror: Dictionary = Fixtures.enemy("glacial_mirror", 2, FIRST_MIRROR_POS)
	var caster: Dictionary = Fixtures.enemy("glacial_mirror", 3, CASTING_MIRROR_POS, "refraction")
	Fixtures.install(scene, Fixtures.state([mirror, caster], HERO_POS))
	await _settle()
	scene._begin_player_movement_selection()
	var targets: Array = scene._player_movement_target_tiles
	if not (targets.has(REFLECT_HOVER) and targets.has(CLEAR_HOVER)):
		await _finish(2, false, false, "fixture movement destinations are not legal")
		return
	var board: Control = scene.board_view
	scene._on_board_tile_hovered(REFLECT_HOVER)
	await _settle()
	var projected_before: int = _projection(board)
	var prepared_before: int = _prepared_row(board)
	await _capture("case2-reflect")
	scene._on_board_tile_hovered(CLEAR_HOVER)
	await _settle()
	var projected_after: int = _projection(board)
	var prepared_after: int = _prepared_row(board)
	await _capture("case2-cleared")
	await _finish(2, board.presentation.get("show_all_enemy_intents", false) and projected_before == REFLECT_DAMAGE and projected_after == 0,
		prepared_before == projected_before and prepared_after == projected_after,
		"projected=%d->%d prepared=%d->%d" % [projected_before, projected_after, prepared_before, prepared_after])

func _projection(board: Control) -> int:
	for threat: Dictionary in board.presentation.get("enemy_threat_previews", []):
		if threat.get("enemy_key") == CASTING_MIRROR_KEY: return int(threat.get("reflect_return_damage", 0))
	return 0

func _prepared_row(board: Control) -> int:
	for entry: Dictionary in board._hud_layout_entries_cache:
		if entry.get("actor_key") != CASTING_MIRROR_KEY: continue
		for row: Array in entry["layout"].get("rows", []):
			for token: Dictionary in row:
				if token.get("icon") == "reflect": return int(token["value"])
		return 0
	return -1
