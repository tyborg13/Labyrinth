extends SceneTree
## Headless revision-9 survey through the production graph and combat factories.
const Graph = preload("res://scripts/section_map_graph.gd")
const Run = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const Bosses = preload("res://scripts/dragon_boss_library.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Rooms = preload("res://scripts/room_generator.gd")
const Score = preload("res://scripts/run_score_rules.gd")
const Events = preload("res://scripts/event_rules.gd")
const Data = preload("res://scripts/game_data.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const FIRST_SEED: int = 1
const SEED_COUNT: int = 20
const TARGETS: Array[int] = Array([6, 6, 7, 7], TYPE_INT, "", null)
const HEALTH: Array[float] = Array([1.0, 1.08, 1.24, 1.32], TYPE_FLOAT, "", null)
const DAMAGE: Array[int] = Array([0, 1, 2, 2], TYPE_INT, "", null)
const SUPPORT: Array[int] = Array([0, 0, 1, 2], TYPE_INT, "", null)
const GUARDIAN_HP: Array[int] = Array([115, 120, 125, 125], TYPE_INT, "", null)
const DRAGON_HP: Array[int] = Array([125, 135, 135, 135], TYPE_INT, "", null)
const SIGHT: Array[String] = Array(["fringe", "advancing", "deep", "heart"], TYPE_STRING, "", null)
const SHADOW_EVENTS: Array[String] = Array(["umbral_bargain", "your_own_body", "last_hearth"], TYPE_STRING, "", null)

var failures: int = 0
var engine := Run.new()
var combat := Combat.new()
var events_by_pool: Dictionary = {}

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	_check(Events.validate_data(9).is_empty() and Events.validate_data(8).is_empty(), "Event ranges validate across revisions")
	print("Cells show boss, route fights, Health/damage/support/trap dials, Guardian/dragon Health tiers, gear chance, and sight.")
	print("| Seed | Sections | I | II | III | IV |")
	print("| --- | ---: | --- | --- | --- | --- |")
	for seed_value: int in range(FIRST_SEED, FIRST_SEED + SEED_COUNT):
		var state: Dictionary = engine.create_new_run(seed_value, Store.default_data())
		var sections: Array = state["map_sections"]
		_check(Graph.Length.revision(state) == 9 and sections.size() == 4, "Revision 9 contains four sections")
		var expected: Array[String] = Bosses.elemental_boss_order(seed_value)
		expected.resize(3)
		expected.append(Bosses.SHADOW_BOSS_ID)
		var cells := PackedStringArray([str(seed_value), str(sections.size())])
		for index: int in range(sections.size()):
			cells.append(_cell(state, sections[index], expected[index]))
		print("| %s |" % " | ".join(cells))
	_check_fallback()
	_check_recovery()
	_check_scores()
	for key: String in events_by_pool:
		print("ELIGIBLE %s count=%d" % [key, events_by_pool[key].size()])
	var shadow: Array = events_by_pool.get("IV shadow", [])
	var shadow_titles := PackedStringArray()
	for id: String in SHADOW_EVENTS:
		_check(shadow.has(id), "Final pool includes " + id)
		shadow_titles.append(str(Data.event_def(id).get("title", id)))
	print("IV shadow-only witnesses: " + ", ".join(shadow_titles))
	print("RUN-01 GENERATION: %d seeds, %d failures" % [SEED_COUNT, failures])
	quit(int(failures != 0))

func _cell(state: Dictionary, info: Dictionary, expected_boss: String) -> String:
	var index: int = int(info["index"])
	var revision: int = Graph.Length.revision(state)
	_check(info["boss_id"] == expected_boss, "Seeded dragon sequence")
	_check(int(info["fight_count"]) == TARGETS[index], "Fight target")
	var bounds: Vector2i = _route_bounds(state, info["entry"], {})
	_check(bounds.x >= TARGETS[index] - 2 and bounds.y <= TARGETS[index] + 1, "All route fight counts are within tolerance")
	var guardian: Dictionary = engine._combat_layout_for_room(Graph.room(state, info["guardian"]), Vector2i.RIGHT, state)
	var boss: Dictionary = engine._combat_layout_for_room(Graph.room(state, info["boss"]), Vector2i.RIGHT, state)
	var hp_tier: int = int(guardian["difficulty_stats"]["hp_percent"])
	var dragon_tier: int = int(boss["difficulty_stats"]["hp_percent"])
	_check(hp_tier == GUARDIAN_HP[index] and dragon_tier == DRAGON_HP[index], "Generated Guardian and dragon Health tiers")
	var room_depth: int = index * 4 + 2
	var dial: int = Graph.Length.dial_index(index, Graph.Length.revision(boss))
	var health: float = 1.0 + Rooms.ENEMY_HP_SCALE_PER_SEQUENCE * dial
	var damage: int = int(combat._scale_enemy_action_for_depth({"type": "melee", "damage": 10}, room_depth, boss)["damage"]) - 10
	var support: int = int(combat._scale_enemy_action_for_depth({"type": "block", "amount": 10}, room_depth, boss)["amount"]) - 10
	var trap: int = Rooms.new()._trap_damage_scale(2, dial) - Rooms.TRAP_DAMAGE_BY_ENCOUNTER_DEPTH[1]
	_check(is_equal_approx(health, HEALTH[index]) and damage == DAMAGE[index] and support == SUPPORT[index] and trap == DAMAGE[index], "Combat scaling follows section dials")
	var sight: String = combat._initial_umbra_state({"depth": room_depth, Graph.Length.REVISION_KEY: revision})["stage"]
	_check(sight == SIGHT[index], "Section sight")
	_check(Graph.full_visibility(state, index) == (index < 3), "Final section has proximity fog")
	var element: String = Bosses.element_for_boss(expected_boss)
	var pool_key: String = ["I", "II", "III", "IV"][index] + " " + element
	if not events_by_pool.has(pool_key):
		var ids: Array[String]
		for id: String in Data.events():
			if Events.eligible_in_section(Data.event_def(id), index, element, revision): ids.append(id)
		events_by_pool[pool_key] = ids
	var gear_percent: int = Run.SECTION_ONE_EQUIPMENT_DROP_PERCENT if index == 0 else Run.EQUIPMENT_ROOM_DROP_PERCENT
	_check(gear_percent == (55 if index == 0 else 38), "Gear rates retain section I and later values")
	return "%s %d–%d, %.2f/+%d/+%d/+%d, %d/%d%%, %d%%, %s" % [expected_boss, bounds.x, bounds.y, health, damage, support, trap, hp_tier, dragon_tier, gear_percent, sight]

func _route_bounds(state: Dictionary, coord: Vector2i, memo: Dictionary) -> Vector2i:
	if memo.has(coord): return memo[coord]
	var room: Dictionary = Graph.room(state, coord)
	var kind: String = room["mystery_type"] if room["type"] == "mystery" else room["type"]
	if kind == "boss": return Vector2i.ONE
	var bounds := Vector2i(999, 0)
	for link: Dictionary in room["connections"]:
		var child: Vector2i = _route_bounds(state, link["coord"], memo)
		bounds = Vector2i(mini(bounds.x, child.x), maxi(bounds.y, child.y))
	if kind in ["combat", "special", "guardian"]: bounds += Vector2i.ONE
	memo[coord] = bounds
	return bounds

func _check_fallback() -> void:
	var state: Dictionary = {"seed": FIRST_SEED}
	Graph.initialize(state, {"force_v7_fallback": true})
	for index: int in range(TARGETS.size()):
		var info: Dictionary = Graph.section(state, index)
		var topology_index: int = 5 if index == 3 else index
		var baseline: Dictionary = Graph._fallback_layout_v7(FIRST_SEED, topology_index, 8)
		var actual: Dictionary = Graph._fallback_layout_v7(FIRST_SEED, index, 9)
		_check(actual["children"] == baseline["children"] and actual["rows"] == baseline["rows"], "Fallback takes the requested topology")
		_check(int(info["room_count"]) == (baseline["rows"] as Dictionary).size() + 1, "Fallback room count matches its topology")
		var bounds: Vector2i = _route_bounds(state, info["entry"], {})
		_check(bounds.x >= TARGETS[index] - 2 and bounds.y <= TARGETS[index] + 1, "Fallback keeps the route fight budget")
	print("FORCED FALLBACK: legacy topologies 0/1/2/5")

func _check_recovery() -> void:
	for source_depth: int in [18, 22]:
		var profile: Dictionary = Store.prepare_for_new_run(Store.default_data())
		profile = Store.record_lost_embers(profile, 23, Vector2i(source_depth, 0), int(profile["run_counter"]))
		var state: Dictionary = engine.create_new_run(FIRST_SEED, Store.prepare_for_new_run(profile))
		var target: Vector2i = engine._recovery_coord_for_run(state)
		var room: Dictionary = Graph.room(state, target)
		_check(int(room["section_index"]) == 3 and int(room["recovery_amount"]) == 23, "Old V/VI marker stages in IV")
		print("RECOVERY depth=%d -> section=%d coord=%s" % [source_depth, int(room["section_index"]) + 1, str(target)])

func _check_scores() -> void:
	var profile: Dictionary = Store.default_data()
	profile["best_score"] = 9999
	profile["best_time_seconds"] = 1.0
	var state: Dictionary = {
		"mode": "victory", "section_map_layout_revision": 9, "relics": ["a", "b"],
		"run_stats": {
			"dragons_slain": ["tharokh", "vyraketh", "iskaldra", "noctyrax"],
			"mystery_rooms_entered": 7, "events_resolved": 5,
			"max_held_embers": 800, "run_seconds": 1800.0,
		},
	}
	var scored: Dictionary = Score.score(state, "victory")
	var dragon_row: Dictionary = scored["lines"][0]
	_check(dragon_row["detail"] == "All four" and dragon_row["points"] == 500, "All four scores 500")
	var feats: Dictionary = {}
	for row: Dictionary in scored["feats"]: feats[row["id"]] = row["points"]
	_check(feats == {"seeker": 25, "bargainer": 25, "ember_hoard": 50, "swift": 25, "ascetic": 50}, "Revision-9 feat thresholds")
	var current: Dictionary = Store.record_run_result(profile, "proof-four", {}, state, "victory")
	_check(Store.best_score(current["data"]) == scored["total"] and Store.best_time_seconds(current["data"]) == 1800.0, "Current score and clear clock replace historical profile bests")
	var legacy: Dictionary = state.duplicate(true)
	legacy["section_map_layout_revision"] = 8
	legacy["run_stats"]["dragons_slain"].append_array(["vaeloryx", "zekarion"])
	legacy["run_stats"]["run_seconds"] = 1500.0
	var old: Dictionary = Store.record_run_result(current["data"], "proof-six", {}, legacy, "victory")
	_check(old["result"]["lines"][0]["detail"] == "All six" and old["result"]["score"] > scored["total"], "Legacy scoring retains six-dragon points")
	_check(Store.best_score(old["data"]) == Store.best_score(current["data"]) and Store.best_time_seconds(old["data"]) == 1800.0, "Legacy high score and faster time leave current bests intact")
	print("SCORE AND BESTS: four=%d legacy=%d current_best=%d current_best_seconds=%.0f" % [scored["total"], old["result"]["score"], Store.best_score(old["data"]), Store.best_time_seconds(old["data"])])

func _check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	printerr("RUN-01 FAIL: " + message)
