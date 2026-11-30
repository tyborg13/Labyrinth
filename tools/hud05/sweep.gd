extends SceneTree

const Board = preload("res://tools/hud05/comparison_board.gd")
const Placement = preload("res://tools/hud05/placements.gd")
const Sweep = preload("res://tools/encounter_sweep.gd")
const Specials = preload("res://scripts/special_encounter_library.gd")
const Tables = preload("res://scripts/encounter_tables.gd")

const FIRST_SEED: int = 1
const SEED_COUNT: int = 24
const PLAYER_HP: int = 24
const MAX_DIAGNOSTICS: int = 12

var _changed: int = 0
var _changed_other: int = 0
var _compared: int = 0

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var board := Board.new()
	board.hide()
	board.size = Vector2(Placement.SIZE)
	root.add_child(board)
	var cohorts: PackedStringArray = Sweep.cohorts(Sweep.LATEST_REVISION)
	for variant: String in Specials.enabled_types():
		if variant != "warband":
			cohorts.append("snare" if variant == "umbral_snare" else variant)
	var expected: Dictionary = {}
	for table: Array in Tables.load()["tiers"].values():
		for composition: Dictionary in table:
			expected[composition["id"]] = true
	var seen: Dictionary = {}
	var encounters: int = 0
	var engine := Sweep.Combat.new()
	var player := {"hp": PLAYER_HP, "max_hp": PLAYER_HP, "deck_cards": Sweep.Game.starting_deck(),
		"equipped_equipment": Sweep.Game.starting_equipped_equipment()}
	for seed_value: int in range(FIRST_SEED, FIRST_SEED + SEED_COUNT):
		var map: Dictionary = Sweep.map_for_seed(seed_value)
		for sample: Dictionary in Sweep.samples(map, cohorts):
			var layout: Dictionary = Sweep.layout(sample, map)
			seen[layout.get("encounter_id", "")] = true
			var state: Dictionary = engine.create_combat(seed_value, layout, player)
			board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {},
				{"reduced_motion": true, "biome_id": sample["biome"]})
			board.presentation["show_all_enemy_intents"] = true
			_compare(board, sample)
			encounters += 1
			await process_frame
	var missing: PackedStringArray
	for id: String in expected:
		if not seen.has(id):
			missing.append(id)
	var passed: bool = _changed > 0 and _changed_other == 0 and missing.is_empty()
	print("HUD05 SWEEP COVERAGE placements=%d composition_ids=%d/%d missing=%s off_scope=%d" % [
		_compared, expected.size() - missing.size(), expected.size(), str(missing), _changed_other])
	print("HUD05 SWEEP encounters=%d placements_changed=%d changed_only_on_mirrored_fronts=%s %s" % [
		encounters, _changed, str(_changed_other == 0), "PASS" if passed else "FAIL"])
	board.free()
	quit(0 if passed else 1)

func _compare(board: Board, sample: Dictionary) -> void:
	board.release_clearance = true
	var release: Dictionary = Placement.read(board)
	board.release_clearance = false
	var branch: Dictionary = Placement.read(board)
	for unit: Dictionary in board._hud_layout_units():
		var key: String = unit["key"]
		if not release.has(key) and not branch.has(key):
			continue
		_compared += 1
		if release.get(key) == branch.get(key):
			continue
		_changed += 1
		if Placement.mirrored_front(board, unit):
			continue
		_changed_other += 1
		if _changed_other <= MAX_DIAGNOSTICS:
			var renderer: Node = board.unit_cutout_renderer(unit)
			print("HUD05 SWEEP DIFFERENCE seed=%s room=%s type=%s view=%s reflected=%s release=%s branch=%s" % [
				sample["seed"], sample["room"]["coord"], unit["type"],
				renderer.get("facing") if is_instance_valid(renderer) else "none",
				renderer.get("mirrored") if is_instance_valid(renderer) else false,
				str(release.get(key)), str(branch.get(key))])
