extends RefCounted
## Generated routes. Only setup may fast-forward the rules for preceding rooms.
const EngineRules = preload("res://scripts/run_engine.gd")
const Route = preload("res://tools/scn02/entry_route.gd")
const Store = preload("res://scripts/progression_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Objective = preload("res://scripts/combat_objective_rules.gd")
const SEED := 7262026
const SEED_SEARCH := 12

static func find(kind: String) -> Dictionary:
	var engine := EngineRules.new()
	for offset: int in SEED_SEARCH:
		var progression: Dictionary = Tutorial.complete_tutorial(Store.default_data())
		var run: Dictionary = engine.create_new_run(SEED + offset, progression)
		for room: Dictionary in run.get("rooms", {}).values():
			var type: String = room["type"]
			if type != ("combat" if kind in ["battle", "door"] else kind): continue
			var dest: Vector2i = room["coord"]
			var path: Array[Vector2i] = Route.find(run, dest)
			var previous: Dictionary = Route.before_last(engine, run, path)
			if previous.is_empty(): continue
			if kind in ["battle", "door"]:
				var preview: Dictionary = engine.move_to_pre_battle(previous, dest)
				if preview.get("mode") != "pre_battle": continue
				if kind == "door":
					var combat_run: Dictionary = engine.begin_pre_battle_combat(preview)
					var combat: Dictionary = combat_run["combat_state"]
					if combat.get("objective", {}).get("type") in [Objective.SURVIVE, Objective.REACH_EXIT]:
						continue
					var cleared: Dictionary = engine.finish_combat(combat_run, Route.victory_state(combat))
					if cleared.get("mode") == "reward": cleared = engine.skip_reward_for_heal(cleared)
					if cleared.get("mode") != "room" or engine.exit_options(cleared).is_empty():
						continue
			return {"previous": previous, "destination": dest, "room_type": type}
	return {}
