extends RefCounted
## Choose real map nodes, then let the normal encounter picker populate them.

const Run = preload("res://scripts/run_engine.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Store = preload("res://scripts/progression_store.gd")
const BossFixture = preload("res://tools/dragon_boss_inspection.gd")
const GuardianFixture = preload("res://tools/guardian_inspection.gd")
const SeedStart := 16310
const SeedCount := 16
const StormUnits := ["arc_thrall", "storm_capacitor", "lightning_wisp", "storm_cantor", "zekarion", "noctyrax"]

static func collect(engine: RefCounted) -> Dictionary:
	var result: Dictionary = {}
	var run_engine := Run.new()
	for seed: int in range(SeedStart, SeedStart + SeedCount):
		var run: Dictionary = run_engine.create_new_run(seed, Store.default_data())
		if run.is_empty(): continue
		for room: Dictionary in run["rooms"].values():
			var kind: String = str(room.get("type", ""))
			var targets: Array[String]
			var trial: Dictionary = run.duplicate(true)
			var boss: String = str(room.get("boss_id", ""))
			if kind == "boss" and boss in ["zekarion", "noctyrax"] and not result.has(boss):
				trial = BossFixture.build(run_engine, engine, trial, {
					"dragon_id": boss, "dragon_depth": int(room["depth"]), "seed": seed})
				targets.append(boss)
			elif kind == "guardian" and room.get("guardian_id") == "storm_cantor" and not result.has("storm_cantor"):
				trial = GuardianFixture.build(run_engine, engine, trial, {"guardian_id": "storm_cantor"})
				targets.append("storm_cantor")
			elif kind == "combat" and room.get("element") == "lightning":
				if result.has("arc_thrall") and result.has("storm_capacitor") and result.has("lightning_wisp"): continue
				trial["encounter_history"] = []
				# At least one normal fight must have ended before the later storms.
				for earlier: Dictionary in trial["rooms"].values():
					if earlier.get("type") == "combat" and int(earlier.get("depth", 0)) < int(room["depth"]):
						earlier["cleared"] = true
						earlier["visited"] = true
						break
				var coord: Vector2i = room["coord"]
				trial["current_room"] = coord
				trial["mode"] = "pre_battle"
				trial["pre_battle_pending"] = true
				trial["pre_battle_travel_dir"] = _entry_direction(run, coord)
				trial = run_engine.begin_pre_battle_combat(trial)
				for id: String in ["arc_thrall", "storm_capacitor", "lightning_wisp"]:
					if not result.has(id): targets.append(id)
			else:
				continue
			var battle: Dictionary = trial.get("combat_state", {})
			var units: Array = battle.get("enemies", [])
			for index: int in range(units.size()):
				var id: String = str(units[index]["type"])
				if id in targets and not result.has(id):
					result[id] = {"run": trial, "index": index, "seed": seed, "coord": room["coord"],
						"depth": room["depth"], "kind": kind, "encounter": Graph.room(trial, room["coord"]).get("encounter_id", "")}
			if result.size() == StormUnits.size(): return result
	return result

static func _entry_direction(run: Dictionary, coord: Vector2i) -> Vector2i:
	for room: Dictionary in run["rooms"].values():
		for link: Dictionary in room.get("connections", []):
			if link.get("coord") == coord and link.get("kind") == "outward":
				return link.get("door_dir", Vector2i.RIGHT)
	return Vector2i.RIGHT
