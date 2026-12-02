extends SceneTree

const Combat = preload("res://scripts/combat_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const Run = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const Gear = preload("res://tools/txt57/gear_cases.gd")
const Skills = preload("res://tools/txt57/skill_cases.gd")
const Boons = preload("res://tools/txt57/boon_cases.gd")
const Events = preload("res://tools/txt57/event_cases.gd")
const Omens = preload("res://tools/txt57/omen_cases.gd")
const Depths = preload("res://tools/txt57/depth_cases.gd")
const Services = preload("res://tools/txt57/service_cases.gd")

const SEED := 57
const BOARD_SIZE := 10
const HERO := Vector2i(4, 4)
const EAST := Vector2i(5, 4)
const FAR := Vector2i(7, 7)
const HP := 60

var combat := Combat.new()
var run := Run.new()
var base: Dictionary
var _keys: Dictionary = {}
var _mismatches := 0


func _initialize() -> void:
	_execute.call_deferred()


func _execute() -> void:
	if OS.get_cmdline_user_args().has("--depth-only"):
		Depths.run(self)
	else:
		base = run.create_new_run(SEED, Store.default_data())
		Gear.run(self)
		Skills.run(self)
		Boons.run(self)
		Events.run(self)
		Omens.run(self)
		Depths.run(self)
		Services.run(self)
	print("TXT57 PROBE DONE %d cases" % _keys.size())
	quit(int(_mismatches > 0))


func room(positions: Array = [EAST, FAR], loot: Array = [], walls: Array = []) -> Dictionary:
	var grid: Array = []
	for y: int in range(BOARD_SIZE):
		var row: Array[String]
		for x: int in range(BOARD_SIZE):
			var border: bool = x in [0, BOARD_SIZE - 1] or y in [0, BOARD_SIZE - 1]
			row.append("wall" if border or Vector2i(x, y) in walls else "stone")
		grid.append(row)
	var enemies: Array = []
	for tile: Vector2i in positions:
		enemies.append({"id": enemies.size() + 1, "type": "crawler", "pos": tile, "hp": HP, "max_hp": HP})
	return {"type": "combat", "coord": Vector2i(1, 0), "grid": grid,
		"player_start": HERO, "enemies": enemies, "loot": loot, "umbra_stage": "clear"}


func snapshot() -> Dictionary:
	return {"hp": HP, "max_hp": HP, "deck_cards": Data.starting_deck(), "relics": []}


func fight(ranks: Dictionary = {}, positions: Array = [EAST, FAR], walls: Array = []) -> Dictionary:
	var player: Dictionary = snapshot()
	player["skill_ranks"] = ranks
	return combat.create_combat(SEED, room(positions, [], walls), player)


func observe(owner: String, test_case: String, observed: Variant, expected: Variant) -> void:
	var key := "%s %s" % [owner, test_case]
	if _keys.has(key) or observed != expected:
		_mismatches += 1
		push_error("TXT57 mismatch %s expected %s observed %s" % [key, expected, observed])
	_keys[key] = true
	print("TXT57 CASE %s %s" % [key, JSON.stringify(observed)])
