extends SceneTree
## Finds ordinary opening fights with an occupied-slot pickup in walking reach.

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Run = preload("res://scripts/run_engine.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const Store = preload("res://scripts/progression_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const LIMIT: int = 64
const RESULTS: int = 8

func _initialize() -> void:
	Runtime.apply_from_environment()
	var engine := Run.new()
	var combat := Combat.new()
	var profile: Dictionary = Tutorial.complete_tutorial(Store.default_data())
	var found: int = 0
	for seed_value: int in range(1, LIMIT + 1):
		var start: Dictionary = engine.create_new_run(seed_value, profile)
		for room: Vector2i in engine.available_moves(start):
			if engine.room_metadata(start, room).get("type") != "combat": continue
			var entering: Dictionary = engine.move_to_pre_battle(start, room)
			var run: Dictionary = engine.begin_pre_battle_combat(entering)
			var battle: Dictionary = run["combat_state"]
			if battle.is_empty() or (battle.get("objective", {}) as Dictionary).get("type") != CombatObjectiveRules.KILL_ALL: continue
			var reachable: Array[Vector2i] = combat.player_movement_targets(battle)
			for loot: Dictionary in battle["loot"]:
				if loot.get("kind") != "equipment" or not reachable.has(loot["pos"]): continue
				var id: String = loot["equipment_id"]
				var slot: String = Data.equipment_slot(id)
				if str(start["equipped_equipment"].get(slot, "")).is_empty(): continue
				print("FIM03 CANDIDATE seed=%d room=%s gear=%s slot=%s pickup=%s enemies=%s" %
					[seed_value, room, id, slot, loot["pos"], battle["enemies"].map(func(enemy: Dictionary) -> String: return "%s:%d" % [enemy["type"], enemy["hp"]])])
				found += 1
		if found >= RESULTS: break
	quit(0 if found > 0 else 1)
