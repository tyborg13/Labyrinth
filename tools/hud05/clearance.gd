extends SceneTree

const Board = preload("res://tools/hud05/comparison_board.gd")
const Placement = preload("res://tools/hud05/placements.gd")
const Game = preload("res://scripts/game_data.gd")
const Dragons = preload("res://scripts/dragon_boss_library.gd")

const PROBE_TILE := Vector2i(4, 4)
const PROBE_HERO := Vector2i(4, 7)
const PROBE_HP: int = 20

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var board := Board.new()
	board.hide()
	board.size = Vector2(Placement.SIZE)
	root.add_child(board)
	var roster: Array[Dictionary]
	for type: String in Game.enemies():
		roster.append({"id": roster.size() + 1, "hp": PROBE_HP, "max_hp": PROBE_HP,
			"type": type, "pos": PROBE_TILE})
	var player := {"pos": PROBE_HERO, "hp": PROBE_HP, "max_hp": PROBE_HP}
	board.set_combat_state({"enemies": roster, "player": player}, [], [], Vector2i(-1, -1),
		"", "", {}, {}, {"reduced_motion": true})
	var dragons_seen: Dictionary = {}
	var failures: int = 0
	var changed: int = 0
	var unchanged_without_renderer: int = 0
	var rows: int = 0
	for unit: Dictionary in board._hud_layout_units():
		if unit["role"] != "enemy":
			continue
		var type: String = unit["type"]
		var renderer: Node = board.unit_cutout_renderer(unit)
		var center: Vector2 = board._unit_center(unit)
		var no_renderer: Dictionary = unit.duplicate(false)
		no_renderer["id"] = -1
		no_renderer["key"] = ""
		board.release_clearance = true
		var fallback: Rect2 = board._enemy_hud_actor_clear_rect(no_renderer, center)
		board.release_clearance = false
		if is_instance_valid(board.unit_cutout_renderer(no_renderer)) or fallback != board._enemy_hud_actor_clear_rect(no_renderer, center):
			failures += 1
			print("HUD05 CLEAR WITHOUT RENDERER type=%s FAIL" % type)
		unchanged_without_renderer += 1
		if not is_instance_valid(renderer):
			continue
		if Dragons.is_dragon_boss_id(type):
			dragons_seen[type] = true
		for view: String in ["front", "rear"]:
			for mirrored: bool in [false, true]:
				renderer.set("facing", view)
				renderer.set("mirrored", mirrored)
				board.release_clearance = true
				var release: Rect2 = board._enemy_hud_actor_clear_rect(unit, center)
				board.release_clearance = false
				var branch: Rect2 = board._enemy_hud_actor_clear_rect(unit, center)
				var matches: bool = release == branch
				if not matches:
					changed += 1
					if view != "front" or not mirrored or not is_instance_valid(board._directional_enemy_renderer_for_unit(unit)):
						failures += 1
				rows += 1
				print("HUD05 CLEAR type=%s view=%s reflection=%s release=%s branch=%s %s" % [
					type, view, "r" if mirrored else "l", release, branch, "MATCH" if matches else "CHANGED"])
	if dragons_seen.size() != Dragons.BOSS_ELEMENTS.size() or changed == 0:
		failures += 1
	print("HUD05 CLEAR SUMMARY rows=%d changed=%d dragons=%d no_renderer=%d %s" % [
		rows, changed, dragons_seen.size(), unchanged_without_renderer, "PASS" if failures == 0 else "FAIL"])
	board.free()
	quit(0 if failures == 0 else 1)
