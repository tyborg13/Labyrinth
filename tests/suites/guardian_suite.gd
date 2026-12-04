extends RefCounted

const TypedArrays = preload("res://scripts/typed_arrays.gd")
const GUARDIAN_HP_PERCENT_BY_SECTION: Array[int] = Array([115, 120, 125, 125, 125, 125], TYPE_INT, "", null)
const Combat = preload("res://scripts/combat_engine.gd")
const Rooms = preload("res://scripts/room_generator.gd")
const Guardians = preload("res://scripts/guardian_library.gd")
const Map = preload("res://scripts/section_map_graph.gd")
const LEGACY_SNUFF_CAP: int = 2
var failures: Array[String]
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
static func run(expect: Callable) -> void:
	var suite = new()
	suite._run()
	for failure: String in suite.failures: expect.call(false, failure)
	expect.call(suite.failures.is_empty(), "Guardian encounter, relic and versioned map contracts")
	preload("res://tests/suites/guardian_tuning_suite.gd").run(expect)

func _run() -> void:
	_test_relics()
	_test_encounter_edges()
	_test_relic_edges()
	_test_reward_flow()
	_test_cover_and_force_boundaries()
	_test_relic_forecast_regressions()
	_test_inspection_rules()
	_test_direct_attacks_follow_live_targets()
	_test_pressure_and_replacements()
	_test_pattern_outcomes_and_feedback()
	_test_connected_cohort()
	_test_displaced_patterns_and_occupied_summons()
	var names = preload("res://scripts/combat_objective_rules.gd")
	check(names.display_name("kill_all")=="Defeat All Enemies","ordinary all-enemy objective says Defeat")
	check(names.title_for_objective({"type":"kill_leader","leader_type":"warden"})=="Defeat the Leader","ordinary leader stays generic")
	for boss: String in Guardians.DEFINITIONS:
		var info: Dictionary = Guardians.for_boss(boss)
		check(names.title_for_objective({"type":"kill_leader","leader_type":info["id"]})=="Defeat "+info["name"],"Guardian objective names "+info["name"])
		check(names.title_for_objective({"type":"kill_leader","leader_type":boss})=="Defeat "+str(preload("res://scripts/game_data.gd").enemy_def(boss)["name"]),"dragon objective names "+boss)
	var engine := Combat.new()
	var generator := Rooms.new()
	for boss: String in Guardians.DEFINITIONS:
		var info: Dictionary = Guardians.for_boss(boss)
		var room: Dictionary = {"coord":Vector2i(2,1),"depth":2,"type":"guardian","element":info["element"],"boss_id":boss}
		var layout: Dictionary = generator.generate_room(92,room,Vector2i.ZERO)
		var state: Dictionary = engine.create_combat(92,layout,{"hp":24,"max_hp":24,"deck_cards":["pale_spark"]})
		check(str(state["objective"]["type"])=="kill_leader",boss+" leader objective")
		check(state["enemies"].size()>=2,boss+" helpers")
		var intent: Dictionary = state["enemies"][0]["intent"]
		var rules = preload("res://scripts/guardian_combat_rules.gd")
		if rules.has_authored_actions(intent):
			check(intent.has("committed_plan"),boss+" authored ground plan is declared")
			var before: Array = engine.enemy_intent_plan(state,0)["projected_attack"].duplicate()
			state["player"]["pos"] = Vector2i(1,1)
			check(engine.enemy_intent_plan(state,0)["projected_attack"]==before,boss+" telegraph holds")
		else:
			check(not intent.has("committed_plan"),boss+" direct attacks retain live target planning")
		for turn: int in range(8):
			state["player"]["hp"] = 24
			state = engine.resolve_enemy_turn_with_steps(state,0)["state"]
		print("Guardian exercised: ",info["name"])
	for seed_value: int in range(10):
		var run: Dictionary = {"seed":seed_value}
		Map.initialize(run)
		_test_map_counts(run, false)
		Map._initialize_revision_3(run)
		_test_map_counts(run, true)

func _test_map_counts(run: Dictionary, legacy: bool) -> void:
	var counts: Dictionary = {}
	for room: Dictionary in run["rooms"].values():
		if room["type"]=="guardian": counts[room["section_index"]]=int(counts.get(room["section_index"],0))+1
	check(counts.size() == run["map_sections"].size(), "every section has a Guardian")
	for count: int in counts.values():
		check(count == 1 if legacy else count >= 2, "one per section in older layouts" if legacy else "at least two Guardian nodes per revision 4 section")
	if not legacy:
		for index: int in range(run["map_sections"].size()):
			var outcomes: Dictionary = {}
			_test_guardian_routes(run, Map.section(run, index)["entry"], index, 0, outcomes)
			check(outcomes.has(0) and outcomes.has(1), "Revision 4 sections offer Guardian and bypass routes")

func _test_guardian_routes(run: Dictionary, coord: Vector2i, index: int, count: int, outcomes: Dictionary) -> void:
	var node: Dictionary = Map.room(run, coord)
	count += int(node["type"] == "guardian")
	if node["type"] == "boss":
		check(count <= 1, "Every revision 4 route meets at most one Guardian")
		outcomes[count] = true
		return
	for link: Dictionary in node["connections"]:
		if int(Map.room(run, link["coord"])["section_index"]) == index:
			_test_guardian_routes(run, link["coord"], index, count, outcomes)


func fixture(relic: String, positions: Array) -> Dictionary:
	var grid: Array = []
	for y: int in range(9):
		var row: Array = []
		for x: int in range(9): row.append("wall" if x==0 or y==0 or x==8 or y==8 else "stone")
		grid.append(row)
	var enemies: Array = []
	for pos: Vector2i in positions: enemies.append({"id":enemies.size()+1,"type":"warden","pos":pos,"hp":100,"max_hp":100})
	return Combat.new().create_combat(5,{"name":"Relic contract","type":"combat","depth":1,"grid":grid,"player_start":Vector2i(1,1),"enemies":enemies},{"hp":24,"max_hp":24,"relics":[relic],"deck_cards":["pale_spark"]})

func _test_relics() -> void:
	var engine := Combat.new()
	var surfaces = preload("res://scripts/board_surface_rules.gd")
	var state: Dictionary = fixture("winters_spur",[Vector2i(7,7)])
	for tile: Vector2i in [Vector2i(2,1),Vector2i(3,1),Vector2i(4,1)]: surfaces.place(state,tile,"ice")
	state["player_movement_remaining"]=1
	check(engine.player_movement_targets(state).has(Vector2i(4,1)),"Spur reaches end of straight Ice for one Move")
	var moved: Dictionary = engine.apply_player_movement(state,Vector2i(4,1))
	check(moved["player"]["pos"]==Vector2i(4,1) and moved["player_movement_remaining"]==0,"Spur actual cost matches plan")
	state=fixture("resonant_clapper",[Vector2i(2,1),Vector2i(3,1),Vector2i(4,1)])
	for enemy: Dictionary in state["enemies"]: enemy["block"]=0
	var chained: Dictionary = engine.apply_player_action(state,{"type":"ranged","range":4,"damage":4,"chain":1},Vector2i(2,1))
	check(chained["enemies"][0]["hp"]==96 and chained["enemies"][1]["hp"]==95 and chained["enemies"][2]["hp"]==94,"Clapper damage is 4,5,6")
	state=fixture("ashen_brand",[Vector2i(4,4)])
	state["player"]["pos"]=Vector2i(2,4)
	state["enemies"][0]["block"]=0
	for tile: Vector2i in [Vector2i(3,4),Vector2i(4,4),Vector2i(5,4)]: surfaces.place(state,tile,"fire")
	var blast: Dictionary = engine.apply_player_action(state,{"type":"detonate","range":2,"damage":4},Vector2i(3,4))
	check(blast["enemies"][0]["hp"]==94,"Brand overlaps three crosses into one six-damage hit")
	check(blast["player"]["hp"]==20,"Brand preserves self-danger")
	check(not surfaces.has_surface(blast,Vector2i(5,4),"fire"),"Brand consumes connected Fire beyond original targeting range")
	state=fixture("galehook_talon",[Vector2i(2,1),Vector2i(3,1),Vector2i(4,1)])
	for enemy: Dictionary in state["enemies"]: enemy["block"]=0
	var forced: Dictionary = engine.apply_player_action(state,{"type":"melee","range":1,"damage":1,"push":2},Vector2i(2,1))
	check(forced["enemies"][0]["pos"]==Vector2i(4,1) and forced["enemies"][2]["pos"]==Vector2i(6,1),"Talon carries contiguous row two steps")
	check(forced["enemies"][1]["hp"]==100 and forced["enemies"][2]["hp"]==100,"A free Talon line deals no collision damage to its members")
	state=fixture("cragbound_gauntlet",[Vector2i(7,7)])
	state["player"]["stoneskin"]=7
	var cover: Dictionary = engine.apply_player_action(state,engine.card_play_actions("root_snare",state)[0],Vector2i(2,1))
	check(cover["terrain"].size()==1 and cover["terrain"][0]["hp"]==3 and cover["player"]["stoneskin"]==7,"Earth ground target raises a three-HP outcrop without spending Stoneskin")
	check(cover["player_movement_remaining"]==state["player_movement_remaining"],"Outcrop creation spends no independent Move")
	cover=engine._damage_terrain(cover,0,3)
	check(surfaces.has_surface(cover,Vector2i(2,1),"rubble"),"Destroyed outcrop leaves Rubble")
	state=fixture("procession_lantern",[Vector2i(7,7)])
	state["illusions"]=[{"id":1,"pos":Vector2i(4,4),"hp":2,"max_hp":2}]
	state["umbra"]["stage"]="heart"
	var procession: Dictionary = engine.apply_illusion_movement(state,1,Vector2i(5,4))
	check(procession["illusions"][0]["pos"]==Vector2i(5,4) and procession["player"]["pos"]==Vector2i(1,1),"Procession moves the decoy through darkness without moving player")
	check(procession["player_movement_remaining"]==1 and engine.effective_light_sources(procession).is_empty(),"Procession shares Move and grants no Light")
	var objectives=preload("res://scripts/combat_objective_rules.gd")
	check(objectives.display_name("kill_all")=="Defeat All Enemies","Defeat all copy")
	check(objectives.title_for_objective({"type":"kill_leader","leader_type":"warden"})=="Defeat the Leader","Ordinary leader copy")
	check(objectives.title_for_objective({"type":"kill_leader","leader_type":"ashen_reaver"})=="Defeat Ashen Reaver","Named guardian objective")
	print("Guardian relic contracts exercised")

func guardian_fixture(id: String, depth: int = 2, travel: Vector2i = Vector2i.ZERO) -> Dictionary:
	var info: Dictionary = Guardians.for_guardian(id)
	var boss_id: String = ""
	for candidate: String in Guardians.DEFINITIONS:
		if Guardians.DEFINITIONS[candidate]["id"] == id: boss_id = candidate
	var layout: Dictionary = Rooms.new().generate_room(92,{"coord":Vector2i(2,1),"depth":depth,"type":"guardian","element":info["element"],"boss_id":boss_id},travel)
	return Combat.new().create_combat(92,layout,{"hp":24,"max_hp":24,"deck_cards":["pale_spark"]})

func set_cycle(engine: RefCounted, state: Dictionary, slot: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	state["enemies"][0]["guardian_cycle"] = slot-1
	engine._assign_enemy_intent(state,0,rng)

func _test_encounter_edges() -> void:
	var engine := Combat.new()
	var rules = preload("res://scripts/guardian_combat_rules.gd")
	var surfaces = preload("res://scripts/board_surface_rules.gd")
	var data = preload("res://scripts/game_data.gd")
	var paths = preload("res://scripts/path_utils.gd")
	for info: Dictionary in Guardians.DEFINITIONS.values():
		for depth: int in [2,6,10,14,18,22]:
			var section: int = int((depth - 1) / 4)
			for entry: Vector2i in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
				var opening: Dictionary = guardian_fixture(info["id"],depth,entry)
				var occupied: Dictionary = {opening["player"]["pos"]:true}
				for actor: Dictionary in opening["enemies"]:
					check(paths.is_passable(opening["grid"],actor["pos"]) and not occupied.has(actor["pos"]),info["id"]+" rotated arena spawn is legal")
					occupied[actor["pos"]] = true
					check(paths.manhattan(opening["player"]["pos"],actor["pos"])>=3,info["id"]+" entry halo")
					var expected: int = ceili(float(data.enemy_def(actor["type"])["max_hp"])*(1.0+.08*section))
					expected = ceili(float(expected) * GUARDIAN_HP_PERCENT_BY_SECTION[section] / 100.0)
					check(actor["max_hp"]==expected,info["id"]+" section and frozen tier HP scaling")
	var state: Dictionary = guardian_fixture("ashen_reaver")
	state = engine._damage_enemy(state,1,100)
	check(state["room_embers"]==0 and state["death_bonus_card_plays_this_turn"]==1,"finite helper grants one play and zero Embers")
	state = guardian_fixture("storm_cantor")
	state = engine._damage_enemy(state,1,100)
	check(state["death_bonus_card_plays_this_turn"]==0 and state["room_embers"]==0,"initial renewable wisp cannot farm rewards")
	set_cycle(engine,state,3)
	state = engine.resolve_enemy_turn_with_steps(state,0)["state"]
	check(state["enemies"].size()==4 and state["enemies"][3]["summoned"],"Cantor replaces missing wisp with scheduled summoned actor")
	var summoned_id: int = state["enemies"][3]["id"]
	check(summoned_id>state["enemies"][2]["id"],"summon has a new stable id")
	var wisp_cap: int = int(data.enemy_def("storm_cantor")["intents"][3]["actions"][0]["guardian_cap"])
	# The living Tender and first Wisp fill the separate two-helper cohort cap.
	# Open that slot before exercising the authored two-Wisp kind cap.
	set_cycle(engine,state,3)
	state = engine.resolve_enemy_turn_with_steps(state,0)["state"]
	check(state["enemies"].size()==4,"Cantor respects the total helper cap while the Tender lives")
	state = engine._damage_enemy(state,2,100)
	for count: int in range(1,wisp_cap):
		set_cycle(engine,state,3)
		state = engine.resolve_enemy_turn_with_steps(state,0)["state"]
		check(state["enemies"].size()==4+count,"Cantor fills its authored Wisp cap")
	set_cycle(engine,state,3)
	state = engine.resolve_enemy_turn_with_steps(state,0)["state"]
	check(state["enemies"].size()==3+wisp_cap,"Cantor skips an occupied summon slot without exceeding helper cap")
	for status: String in ["freeze","shock"]:
		state = guardian_fixture("last_lamplighter")
		# An already-authored old-save Snuff can still have cap two. Preserve the
		# cleanup regression with a living original and an outage-linked Shade.
		state["enemies"][0]["intent"]["actions"][0]["guardian_cap"]=LEGACY_SNUFF_CAP
		state = engine.resolve_enemy_turn_with_steps(state,0)["state"]
		check(not state["guardian_braziers"][0]["lit"] and state["guardian_braziers"][1]["lit"],"Snuff preserves one light")
		check(state["enemies"].size()==3,"Snuff adds one temporary shade beside original")
		state = engine.resolve_enemy_turn_with_steps(state,0)["state"]
		state["enemies"][0][status] = 1
		state = bytes_to_var(var_to_bytes(state))
		state = engine.resolve_enemy_turn_with_steps(state,0)["state"]
		check(state["guardian_braziers"][0]["lit"] and state["guardian_braziers"][1]["lit"],status+" skipped Procession restores lights")
		check(state["enemies"][1]["hp"]>0 and state["enemies"][2]["hp"]==0 and state["enemies"][2]["departed"],status+" cleanup removes only outage shade without death reward")
		check(state["enemies"][0]["guardian_cycle"]==3,status+" advances the encounter cycle")
	state = fixture("",[Vector2i(7,7)])
	for y: int in range(1,8): state["grid"][y][4] = "wall"
	state["grid"][4][4] = "stone"
	check(not rules.preserves_routes(engine,state,Vector2i(4,4)),"outcrop cannot close a one-cell bridge between open rooms")
	check(rules.preserves_routes(engine,state,Vector2i(2,2)),"outcrop may redirect an open floor route")
	state = guardian_fixture("craghide")
	state["terrain"] = [{"kind":"crag_outcrop","owner_id":1,"pos":Vector2i(3,4),"hp":3},{"kind":"crag_outcrop","owner_id":1,"pos":Vector2i(5,4),"hp":3}]
	state["player"]["pos"] = Vector2i(4,4)
	set_cycle(engine,state,1)
	check(engine.enemy_intent_plan(state,0)["projected_attack"].has(Vector2i(2,4)),"quake shows declared outcrop threats")
	state = engine._damage_terrain(state,0,3)
	check(engine.enemy_intent_plan(state,0)["projected_attack"].has(Vector2i(2,4)),"destroying an outcrop preserves its announced Groundsplit tiles")
	var hp_before: int = state["player"]["hp"]
	state = engine.resolve_enemy_turn_with_steps(state,0)["state"]
	check(hp_before-state["player"]["hp"]==7,"Groundsplit deals one ordinary hit across its frozen union")
	state = guardian_fixture("ashen_reaver")
	state["player"]["pos"] = Vector2i(4,7)
	set_cycle(engine,state,1)
	var original: Dictionary = engine.enemy_intent_plan(state,0)
	var path: Array = original["path"]
	check(path.size()>1,"held sweep fixture has an approach")
	if path.size()>1:
		state["terrain"].append({"kind":"raised_cover","pos":path[1],"hp":3,"max_hp":3,"owner_kind":"player"})
		var blocked: Dictionary = engine.enemy_intent_plan(state,0)
		var delta: Vector2i = state["enemies"][0]["pos"] - Vector2i(original["destination"])
		var shifted: Array[Vector2i]
		for tile: Vector2i in original["projected_attack"]:
			var moved: Vector2i = tile + delta
			if engine._tile_is_passable(state,moved) and engine._terrain_index_at_tile(state,moved)<0: shifted.append(moved)
		check(blocked["path"].size()==1 and preload("res://tests/suites/boss_area_rules_suite.gd").same(blocked["projected_attack"],shifted),"blocked approach shifts the whole stamp back with its stopped body")
		var start: Vector2i = state["enemies"][0]["pos"]
		state = engine.resolve_enemy_turn_with_steps(state,0)["state"]
		check(state["enemies"][0]["pos"]==start and (state["player"]["hp"]<24) == shifted.has(state["player"]["pos"]),"blocked sweep hits only its shifted stamp while the body stays behind cover")
	state = guardian_fixture("ashen_reaver")
	set_cycle(engine,state,2)
	state = engine.resolve_enemy_turn_with_steps(state,0)["state"]
	check(state["enemies"][0]["expose"]==3,"missed Reaver Fall still creates its punish window")

func _test_relic_edges() -> void:
	var engine := Combat.new()
	var surfaces = preload("res://scripts/board_surface_rules.gd")
	var rules = preload("res://scripts/guardian_relic_rules.gd")
	var state: Dictionary = fixture("winters_spur",[Vector2i(7,7)])
	for tile: Vector2i in [Vector2i(2,1),Vector2i(3,1),Vector2i(3,2),Vector2i(3,3)]: surfaces.place(state,tile,"ice")
	check(engine.movement_cost_for_path(state,[Vector2i(1,1),Vector2i(2,1),Vector2i(3,1),Vector2i(3,2),Vector2i(3,3)])==2,"Spur charges a new straight segment after a corner")
	surfaces.place(state,Vector2i(3,2),"rubble")
	check(engine.movement_cost_for_path(state,[Vector2i(1,1),Vector2i(2,1),Vector2i(3,1),Vector2i(3,2),Vector2i(3,3)])==3,"Spur retains Rubble exit cost")
	state["relics"].append("procession_lantern")
	state["illusions"] = [{"id":1,"pos":Vector2i(2,1),"hp":3,"max_hp":3}]
	check(int(engine.illusion_movement_plan(state,1)["costs"].get(Vector2i(3,3),999))>2,"Illusion never inherits player's Ice discount")
	state = fixture("cragbound_gauntlet",[Vector2i(7,7)])
	state["player"]["stoneskin"] = 7
	var earth: Dictionary = engine.card_play_actions("root_snare",state)[0]
	var before: Dictionary = state.duplicate(true)
	check(engine.apply_player_action(state,earth,Vector2i(7,6))==before,"Out-of-range Earth target costs nothing")
	state = engine.apply_player_action(state,earth,Vector2i(2,1))
	state = bytes_to_var(var_to_bytes(state))
	check(state["terrain"][0]["owner_kind"]=="player" and state["terrain"][0]["hp"]==3,"Outcrop retains ownership and HP across serialization")
	state = engine._damage_terrain(state,0,3)
	check(surfaces.has_surface(state,Vector2i(2,1),"rubble"),"Destroyed outcrop leaves Rubble")
	state = fixture("galehook_talon",[Vector2i(2,1),Vector2i(3,1),Vector2i(4,1)])
	for actor: Dictionary in state["enemies"]: actor["block"]=0
	state["grid"][1][6] = "wall"
	state = engine.apply_player_action(state,{"type":"melee","range":1,"damage":1,"push":3},Vector2i(2,1))
	check(state["enemies"][0]["pos"]==Vector2i(3,1) and state["enemies"][2]["pos"]==Vector2i(5,1),"Talon stops the whole line at the first obstruction")
	check(state["enemies"][2]["hp"]==96 and state["enemies"][1]["hp"]==100 and state["enemies"][0]["hp"]==99,"Only Talon's front member collides (2 per lost tile); other members take no collision damage and the wall takes none")
	state = fixture("galehook_talon",[Vector2i(2,1),Vector2i(4,1)])
	state["enemies"][0]["footprint"] = Vector2i(2,2)
	for actor: Dictionary in state["enemies"]: actor["block"]=0
	state = engine.apply_player_action(state,{"type":"melee","range":1,"damage":1,"push":1},Vector2i(2,1))
	check(state["enemies"][0]["pos"]==Vector2i(3,1) and state["enemies"][1]["pos"]==Vector2i(5,1),"Talon joins adjacent large and small full footprints")
	state = fixture("resonant_clapper",[Vector2i(2,1),Vector2i(6,1)])
	for actor: Dictionary in state["enemies"]: actor["block"]=0
	for x: int in range(2,7): surfaces.place(state,Vector2i(x,1),"electrified")
	state = engine.apply_player_action(state,{"type":"ranged","range":4,"damage":4,"element":"lightning"},Vector2i(2,1))
	check(state["enemies"][0]["hp"]==96 and state["enemies"][1]["hp"]==96,"Clapper does not enhance conduction without intrinsic Chain")
	state = fixture("resonant_clapper",[Vector2i(2,1),Vector2i(4,1),Vector2i(5,1)])
	for actor: Dictionary in state["enemies"]: actor["block"]=0
	surfaces.place(state,Vector2i(3,1),"electrified")
	state = engine.apply_player_action(state,{"type":"ranged","range":4,"damage":4,"chain":1},Vector2i(2,1))
	check(state["enemies"][1]["hp"]==95 and state["enemies"][2]["hp"]==94,"empty Chain relays do not increment damage hop")
	check(rules.boosted(3,2,25)==5 and rules.boosted(3,1,25)==4,"relic bonus rounds the combined amount half-up")
	state = fixture("procession_lantern",[Vector2i(5,4)])
	state["umbra"]["stage"] = "heart"
	state["illusions"] = [{"id":1,"pos":Vector2i(4,4),"hp":3,"max_hp":3}]
	check((engine.illusion_movement_plan(state,1)["paths"] as Dictionary).has(Vector2i(5,4)),"hidden occupancy does not leak into Illusion preview")
	var after: Dictionary = engine.apply_illusion_movement(state,1,Vector2i(5,4))
	check(after["illusions"][0]["pos"]==Vector2i(4,4),"actual hidden occupancy stops the decoy without overlap")
	check(after["player"]["pos"]==state["player"]["pos"] and engine.visible_enemy_ids(after).is_empty(),"unlit decoy neither moves hero nor grants vision")

func _test_reward_flow() -> void:
	var factory = preload("res://tools/guardian_inspection.gd")
	var run_engine = preload("res://scripts/run_engine.gd").new()
	var combat := Combat.new()
	var progression = preload("res://scripts/progression_store.gd")
	var data = preload("res://scripts/game_data.gd")
	var exclusives: Array[String]
	for id: String in data.relics():
		if bool(data.relic_def(id).get("exclusive_guardian",false)): exclusives.append(id)
	check(exclusives.size()==6,"six exclusive Guardian trophies")
	for info: Dictionary in Guardians.DEFINITIONS.values():
		var route: Dictionary = factory.build(run_engine,combat,run_engine.create_new_run(7262026,progression.default_data()),{"guardian_id":info["id"],"guardian_case":"map_choice"})
		for node: Dictionary in route["rooms"].values():
			if str(node.get("guardian_id",""))!=info["id"]:continue
			# Some middle paths begin with a noncombat room before the Guardian.
			# The map-choice fixture intentionally opens before that branch choice.
			for prior: Dictionary in route["rooms"].values():
				for link: Dictionary in prior.get("connections",[]):
					if link["coord"]==node["coord"]:
						route["current_room"]=prior["coord"]
						prior["cleared"]=true
			var entered: Dictionary = run_engine.move_to_pre_battle(route,node["coord"])
			check(str(entered["mode"])=="pre_battle",info["id"]+" map choice enters pre-battle")
		var state: Dictionary = factory.build(run_engine,combat,run_engine.create_new_run(7262026,progression.default_data()),{"guardian_id":info["id"],"guardian_case":"encounter"})
		var battle: Dictionary = state["combat_state"].duplicate(true)
		battle["enemies"][0]["hp"] = 0
		var reward: Dictionary = run_engine.finish_combat(state,battle)
		check(reward["mode"]=="treasure" and reward["pending_relics"]==[info["relic"]],"leader defeat awards only "+info["relic"])
		check(reward["combat_state"].is_empty(),"remaining helpers are cleared without forcing another fight")
		var resumed: Dictionary = bytes_to_var(var_to_bytes(reward))
		var claimed: Dictionary = run_engine.claim_relic(resumed,info["relic"])
		check(claimed["relics"].count(info["relic"])==1 and claimed["guardian_reward"].is_empty(),"trophy claim persists once and clears pending state")
		claimed = run_engine.finish_combat(claimed,battle)
		claimed = run_engine.claim_relic(claimed,info["relic"])
		check(claimed["relics"].count(info["relic"])==1 and claimed["pending_relics"].is_empty(),"replayed completed Guardian cannot reoffer its trophy")
		for offer: String in run_engine._generate_relic_choices(state,Vector2i(1,0)):
			check(not exclusives.has(offer),"exclusive trophies never leak into ordinary offers")

func _test_cover_and_force_boundaries() -> void:
	var engine := Combat.new()
	var state: Dictionary = fixture("cragbound_gauntlet",[Vector2i(4,1)])
	state["player"]["stoneskin"]=3
	state=engine.apply_player_action(state,engine.card_play_actions("root_snare",state)[0],Vector2i(2,1))
	var shot: Dictionary = {"type":"ranged","range":4,"damage":4}
	check(not engine.valid_targets_for_player_action(state,shot).has(Vector2i(4,1)),"raised cover blocks the player's ranged attack sight")
	check(engine.valid_targets_for_player_action(state,shot).has(Vector2i(2,1)),"the blocking cover itself remains attackable")
	check(not engine.combat_line_of_sight(state,Vector2i(4,1),Vector2i(1,1)),"cover blocks enemy attack sight too")
	state=fixture("",[Vector2i(2,4)])
	for y: int in range(1,8):
		for x: int in range(1,8): state["grid"][y][x]="stone" if y==4 else "wall"
	state["player"]["pos"]=Vector2i(6,4)
	state["terrain"]=[{"id":"weak_cover","kind":"crag_outcrop","pos":Vector2i(4,4),"hp":2,"max_hp":2,"owner_kind":"player"}]
	state["enemies"][0]["intent"]={"id":"approach","name":"Approach","time":5,"actions":[{"type":"move_toward","range":2},{"type":"melee","range":1,"damage":3}]}
	state=engine.resolve_enemy_turn_with_steps(state,0)["state"]
	check(int(state["terrain"][0]["hp"])==0 and not engine._occupied_actor_tiles(state).has(Vector2i(4,4)),"normal enemy AI clears weak cover on its route")
	state=fixture("galehook_talon",[Vector2i(2,1),Vector2i(3,1)])
	state["player"]["pos"]=Vector2i(4,1)
	for actor: Dictionary in state["enemies"]: actor["block"]=0
	state=engine.apply_player_action(state,{"type":"ranged","range":4,"damage":1,"pull":2},Vector2i(2,1))
	check(state["enemies"][0]["pos"]==Vector2i(2,1) and state["enemies"][1]["pos"]==Vector2i(3,1),"Talon never carries a group into the player")
	state=fixture("resonant_clapper",[Vector2i(3,1),Vector2i(3,3),Vector2i(4,1),Vector2i(4,3)])
	for actor: Dictionary in state["enemies"]: actor["block"]=0
	var heads: Array[Vector2i] = TypedArrays.vector2i([Vector2i(3,1),Vector2i(3,3)])
	state=engine._resolve_board_attack(state,{"type":"aoe","range":3,"damage":4,"chain":1},Vector2i(3,1),"player",-1,{},heads)
	check(state["enemies"][0]["hp"]==96 and state["enemies"][1]["hp"]==96,"multiple native Chain heads each start at base damage")
	check(state["enemies"][2]["hp"]==95 and state["enemies"][3]["hp"]==95,"each head owns a distinct first hop without a global counter")


func _test_relic_forecast_regressions() -> void:
	var engine := Combat.new()
	var surfaces = preload("res://scripts/board_surface_rules.gd")
	var data = preload("res://scripts/game_data.gd")
	var state: Dictionary = fixture("ashen_brand",[Vector2i(4,3)])
	state["player"]["pos"]=Vector2i(4,4)
	state["enemies"][0]["block"]=0
	surfaces.place(state,Vector2i(4,3),"fire")
	var phoenix: Dictionary = data.card_def("phoenix_cleave")["actions"][-1]
	var result: Dictionary = engine.apply_player_action(state,phoenix)
	check(result["enemies"][0]["hp"]==90 and not surfaces.has_surface(result,Vector2i(4,3),"fire"),"Brand preserves Phoenix Cleave's automatic Detonate")
	state=fixture("ashen_brand",[Vector2i(2,4),Vector2i(6,4)])
	state["player"]["pos"]=Vector2i(4,4)
	for enemy: Dictionary in state["enemies"]:enemy["block"]=0
	for tile: Vector2i in [Vector2i(2,4),Vector2i(3,4),Vector2i(5,4),Vector2i(6,4)]:surfaces.place(state,tile,"fire")
	var pattern: Dictionary = {"type":"detonate","target":"player","damage":4,"pattern":[[-1,0],[1,0]],"rotate":false}
	result=engine.apply_player_action(state,pattern)
	check(result["enemies"][0]["hp"]==95 and result["enemies"][1]["hp"]==95,"Brand expands both disconnected Fire seeds beyond a multi-tile pattern")
	for tile: Vector2i in [Vector2i(2,4),Vector2i(3,4),Vector2i(5,4),Vector2i(6,4)]:check(not surfaces.has_surface(result,tile,"fire"),"Brand consumes every seeded component")
	state=fixture("ashen_brand",[Vector2i(4,4)])
	state["player"]["pos"]=Vector2i(4,5)
	state["enemies"][0]["block"]=0
	for tile: Vector2i in [Vector2i(3,4),Vector2i(4,4),Vector2i(5,4)]:surfaces.place(state,tile,"fire")
	pattern["pattern"]=[[-1,-1],[1,-1]]
	result=engine.apply_player_action(state,pattern)
	check(result["enemies"][0]["hp"]==94,"Two pattern seeds in one Fire component cannot double-count its crosses")
	var attack: Dictionary = {"type":"ranged","range":4,"damage":4,"chain":1,"push":1}
	state=fixture("galehook_talon",[Vector2i(2,1),Vector2i(3,1),Vector2i(5,1)])
	for enemy: Dictionary in state["enemies"]:enemy["block"]=0
	state["enemies"][0]["hp"]=1
	var preview: Dictionary = engine.surface_preview_for_player_action(state,attack,Vector2i(2,1))
	result=engine.apply_player_action(state,attack,Vector2i(2,1))
	check(result["enemies"][0]["hp"]==0 and result["enemies"][1]["hp"]==96 and result["enemies"][2]["hp"]==96,"Talon's defeated Chain head leaves both live hops available")
	# B moves beside C; C's own Push then carries their newly contiguous group.
	check(result["enemies"][1]["pos"]==Vector2i(5,1) and result["enemies"][2]["pos"]==Vector2i(6,1),"Talon resolves each new native target's live group after a defeated head")
	check(preview["state"]["enemies"]==result["enemies"] and preview["chain_hits"].size()==3,"Talon lethal-head preview matches committed actors and full route")
	for with_talon: bool in [false,true]:
		state=fixture("resonant_clapper",[Vector2i(2,1),Vector2i(4,1),Vector2i(6,1)])
		if with_talon:state["relics"].append("galehook_talon")
		for enemy: Dictionary in state["enemies"]:enemy["block"]=0
		state["enemies"][1]["hp"]=5
		preview=engine.surface_preview_for_player_action(state,attack,Vector2i(2,1))
		result=engine.apply_player_action(state,attack,Vector2i(2,1))
		check(result["enemies"][1]["hp"]==0 and result["enemies"][1]["pos"]==Vector2i(4,1),"Clapper's amplified lethal hop cannot Push its defeated victim")
		check(result["enemies"][2]["hp"]==100 and result["enemies"][2]["pos"]==Vector2i(6,1),"Clapper cannot continue Chain from an imaginary displaced position")
		check(preview["chain_hits"].size()==2 and preview["state"]["enemies"]==result["enemies"],"Clapper lethal-hop forecast matches commitment, including Talon combination")

func _test_inspection_rules() -> void:
	var data = preload("res://scripts/game_data.gd")
	for info: Dictionary in Guardians.DEFINITIONS.values():
		var summary: String = Guardians.inspection_summary({"type":info["id"]})
		check(summary.is_empty(), "Guardian inspection no longer promises automatic replacements for "+str(info["id"]))
		for helper: String in info["helpers"]:
			var detail: String = Guardians.inspection_summary({"type":helper,"guardian_helper":true})
			check(not detail.contains("Replaced") and not detail.contains("replaces"), "Guardian helper inspection does not promise automatic replacements for "+helper)
	check(Guardians.inspection_summary({"type":"lightning_wisp"}).is_empty(), "ordinary Wisps do not inherit Guardian reinforcement rules")
	check(Guardians.inspection_summary({"type":"wick_shade","guardian_helper":true}).contains("Stays through Last Procession"), "Shade inspection distinguishes temporary and starting helpers")
	var snuff: Dictionary = data.enemy_def("last_lamplighter")["intents"][0]
	var procession: Dictionary = data.enemy_def("last_lamplighter")["intents"][2]
	check(Guardians.intent_notes(snuff).contains("after Last Procession"), "Snuff inspection explains outage duration")
	# pla-01: exception clauses leave the notes; the skipped-turn rule lives in the Grimoire.
	check(Guardians.intent_notes(procession) == "Relights braziers and dismisses Snuff's Shades.", "Procession inspection explains light and Shade cleanup in one sentence")
	check(not Guardians.intent_notes(data.enemy_def("craghide")["intents"][1]).contains("Overlapping"), "Groundsplit inspection carries no overlap exception (the preview shows one number per unit)")

	var icons = preload("res://scripts/action_icon_library.gd")
	var summon_text: String = icons.plain_text_for_rows(icons.rows_for_actions(snuff["actions"]))
	check(summon_text.contains("Summon") and not summon_text.contains("Shock"), "Snuff summary identifies summoning rather than Shock")

	var peal_text: String = icons.plain_text_for_rows(icons.rows_for_actions(data.enemy_def("storm_cantor")["intents"][1]["actions"]))
	check(peal_text.contains("Move") and not peal_text.contains("Conducted hits:"), "Peal retains Move while its impact belongs to the beat")
	check(icons.plain_text_for_rows(icons.rows_for_actions(data.enemy_def("rime_spitter")["intents"][0]["actions"])).contains("At lane end"), "Rime Needle row identifies terminal Ice")
	check(icons.plain_text_for_rows(icons.rows_for_actions(data.enemy_def("ashen_reaver")["intents"][2]["actions"])).contains("Expose"), "Executioner row identifies self-Expose")
	check(icons.plain_text_for_rows(icons.rows_for_actions(data.enemy_def("rimejaw")["intents"][0]["actions"])).contains("Trail"), "Rime Trail row identifies trailing Ice")

	var upheaval_text: String = icons.plain_text_for_rows(icons.rows_for_actions(data.enemy_def("craghide")["intents"][0]["actions"]))
	check(upheaval_text.contains("Move") and not upheaval_text.contains("Raise Terrain"), "Crag Heave keeps Move while its raise belongs to the beat")
	var burst_text: String = icons.plain_text_for_rows(icons.rows_for_actions(data.enemy_def("craghide")["intents"][1]["actions"]))
	check(burst_text.contains("Within 2 tiles of each Outcrop") and not burst_text.contains("Spire"), "Groundsplit identifies surviving outcrops")
	var rooms := Rooms.new()
	for entry: Vector2i in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
		var layout: Dictionary = rooms.generate_room(92,{"coord":Vector2i(2,1),"depth":2,"type":"guardian","element":"air","boss_id":"vaeloryx"},entry)
		check(layout["traps"].size()==2, "Roc retains both authored Air traps for every entrance")
		for trap: Dictionary in layout["traps"]:
			check(trap["element"]=="air" and trap["damage"]>0,"Roc traps use the ordinary scaled Air trap")
			check(str(layout["grid"][trap["pos"].y][trap["pos"].x])=="stone", "Roc traps rotate onto legal floor")
			for enemy: Dictionary in layout["enemies"]:check(enemy["pos"]!=trap["pos"],"Roc traps do not overlap starting actors")
			for loot: Dictionary in layout["loot"]:check(loot["pos"]!=trap["pos"],"Roc traps do not overlap staged loot")

func _test_direct_attacks_follow_live_targets() -> void:
	var engine := Combat.new()
	var rules = preload("res://scripts/guardian_combat_rules.gd")
	var data = preload("res://scripts/game_data.gd")
	var state: Dictionary = fixture("",[Vector2i(4,4)])
	state["enemies"][0]["type"] = "rimejaw"
	state["enemies"][0]["block"] = 0
	var bite: Dictionary = data.enemy_def("rimejaw")["intents"][2]
	state["enemies"][0]["intent"] = rules.commit(engine,state,0,bite)
	state["player"]["pos"] = Vector2i(4,5)
	state["player"]["block"] = 0
	state["player"]["stoneskin"] = 0
	var resolved: Dictionary = engine._resolve_enemy_intent(state.duplicate(true),0,state["enemies"][0]["intent"])
	check(resolved["player"]["hp"] < state["player"]["hp"],"A revealed ordinary Guardian bite hits a target that enters its current reach")
	state = fixture("",[Vector2i(4,4)])
	state["enemies"][0]["type"] = "rimejaw"
	var pounce: Dictionary = data.enemy_def("rimejaw")["intents"][1]
	state["enemies"][0]["intent"] = rules.commit(engine,state,0,pounce)
	state["player"]["pos"] = Vector2i(6,4)
	state["player"]["block"] = 0
	state["player"]["stoneskin"] = 0
	resolved = engine._resolve_enemy_intent(state.duplicate(true),0,state["enemies"][0]["intent"])
	check(resolved["player"]["hp"] < state["player"]["hp"],"Direct Guardian approach and attack follow the current target together")

func _test_pressure_and_replacements() -> void:
	var engine := Combat.new()
	var rules = preload("res://scripts/guardian_combat_rules.gd")
	var data = preload("res://scripts/game_data.gd")
	for id: String in ["ash_hound","rime_whelp","rime_spitter","bell_tender","roc_fledgling","stoneback_mite","wick_shade"]:
		for intent: Dictionary in data.enemy_def(id)["intents"]:
			var state: Dictionary = fixture("",[Vector2i(6,4)])
			state["player"]["pos"]=Vector2i(3,4)
			state["enemies"][0]["type"]=id
			state["enemies"][0]["guardian_helper"]=true
			state["guardian_id"]="ashen_reaver"
			# Only intents the helper can be offered here (spx-08: the Shade's Snuff
			# needs a brazier the hero can relight, which no Guardian arena has).
			if preload("res://scripts/enemy_mechanics/snuff.gd").available_intents(state,[intent]).is_empty(): continue
			state["enemies"][0]["intent"]=rules.commit(engine,state,0,intent)
			var before_distance: int = 3
			var resolved: Dictionary = engine._resolve_enemy_intent(state,0,state["enemies"][0]["intent"])
			var distance: int = preload("res://scripts/path_utils.gd").manhattan(resolved["enemies"][0]["pos"],resolved["player"]["pos"])
			check(resolved["player"]["hp"]<24 or distance<before_distance or not resolved["surfaces"].is_empty(),id+" every intent advances, attacks or extends the cohort network")
	for info: Dictionary in Guardians.DEFINITIONS.values():
		var state: Dictionary = guardian_fixture(info["id"])
		state["enemies"][1]["hp"]=0
		for round_index: int in range(5):
			# Slot two is never an authored summon, for any Guardian.
			set_cycle(engine,state,2)
			check(not str(state["enemies"][0]["intent"]).contains("guardian_reinforcement"),info["id"]+" declares no automatic replacement")
			state["player"]["hp"]=100
			var before_count: int = state["enemies"].size()
			state=engine._resolve_enemy_intent(state,0,state["enemies"][0]["intent"])
			check(state["enemies"].size()==before_count,info["id"]+" activation never replaces a missing helper")
	var flanks: Dictionary = fixture("",[Vector2i(6,4),Vector2i(4,3)])
	flanks["guardian_id"]="ashen_reaver"
	flanks["player"]["pos"]=Vector2i(4,4)
	for actor: Dictionary in flanks["enemies"]:
		actor["type"]="ash_hound"
		actor["guardian_helper"]=true
		actor["intent"]=data.enemy_def("ash_hound")["intents"][0]
	check(engine.enemy_intent_plan(flanks,0)["destination"]==Vector2i(4,5),"second Hound closes the opposite flank instead of stacking on its sibling")

func _test_pattern_outcomes_and_feedback() -> void:
	var engine := Combat.new()
	var rules = preload("res://scripts/guardian_combat_rules.gd")
	var surfaces = preload("res://scripts/board_surface_rules.gd")
	var data = preload("res://scripts/game_data.gd")
	var state: Dictionary = fixture("",[Vector2i(3,4)])
	state["enemies"][0]["type"]="ashen_reaver"
	state["player"]["pos"]=Vector2i(6,4)
	var rake: Dictionary = data.enemy_def("ashen_reaver")["intents"][0].duplicate(true)
	rake["actions"].pop_front()
	state["enemies"][0]["intent"]=rules.commit(engine,state,0,rake)
	var threatened: Array = engine.enemy_intent_plan(state,0)["projected_attack"]
	check(threatened.size()==9 and threatened.has(state["player"]["pos"]) and not threatened.has(Vector2i(5,4)),"Raking Flame aims nine tiles around the target with its declared second-row gap")
	var outcome: Dictionary = engine.resolve_enemy_turn_with_steps(state,0)
	for tile: Vector2i in threatened: check(surfaces.has_surface(outcome["state"],tile,"fire"),"every marked rake tile becomes Fire")
	var setup_step: Dictionary = {}
	for step: Dictionary in outcome["steps"]:
		if bool(step.get("guardian_mechanic",false)): setup_step=step;break
	check(not setup_step.is_empty() and setup_step["tiles"].size()==9 and setup_step["surface"]=="fire","raking setup feedback carries all nine actual Fire tiles")
	check(not (setup_step.get("guardian_board_after",{}) as Dictionary).has("deck") and not (setup_step.get("guardian_board_after",{}) as Dictionary).has("player_turn_time_spent"),"Guardian playback cannot replace hand or activation ownership")
	state=fixture("",[Vector2i(3,4)])
	state["enemies"][0]["type"]="ashen_reaver"
	state["player"]["pos"]=Vector2i(4,4)
	var sweep: Dictionary = data.enemy_def("ashen_reaver")["intents"][1].duplicate(true)
	sweep["actions"].pop_front()
	state["enemies"][0]["intent"]=rules.commit(engine,state,0,sweep)
	threatened=engine.enemy_intent_plan(state,0)["projected_attack"]
	state["player"]["pos"]=Vector2i(1,1)
	outcome=engine.resolve_enemy_turn_with_steps(state,0)
	check(outcome["state"]["player"]["hp"]==24,"evading a declared sweep avoids its hit")
	for tile: Vector2i in threatened: check(surfaces.has_surface(outcome["state"],tile,"fire"),"an evaded sword sweep still lays its marked Fire")
	# Old persisted direct actions had the same erroneous commit flag. They must
	# use native live targeting after loading without rewriting a save by hand.
	state=fixture("",[Vector2i(4,4)])
	state["enemies"][0]["type"]="ash_hound"
	var old: Dictionary = data.enemy_def("ash_hound")["intents"][0].duplicate(true)
	old["committed_plan"]={"projected_attack":[],"path":[Vector2i(4,4)]}
	for action: Dictionary in old["actions"]:
		if action["type"]=="melee": action["_guardian_committed"]=true;action["declared_tiles"]=[]
	state["player"]["pos"]=Vector2i(4,5)
	state["enemies"][0]["intent"]=bytes_to_var(var_to_bytes(old))
	check(engine._resolve_enemy_intent(state,0,state["enemies"][0]["intent"])["player"]["hp"]<24,"old saved direct Guardian attacks recover live targeting")

func _test_connected_cohort() -> void:
	var engine := Combat.new()
	var rules = preload("res://scripts/guardian_combat_rules.gd")
	var data = preload("res://scripts/game_data.gd")
	var surfaces = preload("res://scripts/board_surface_rules.gd")
	var state: Dictionary = fixture("",[Vector2i(2,4),Vector2i(4,3)])
	state["enemies"][0]["type"]="storm_cantor"
	state["enemies"][1]["type"]="bell_tender"
	state["player"]["pos"]=Vector2i(6,4)
	for x: int in range(2,5): surfaces.place(state,Vector2i(x,4),"electrified")
	var join: Dictionary = data.enemy_def("bell_tender")["intents"][0].duplicate(true)
	join["actions"].pop_front()
	state["enemies"][1]["intent"]=rules.commit(engine,state,1,join)
	state=engine._resolve_enemy_intent(state,1,state["enemies"][1]["intent"])
	check(surfaces.connected_component(state,Vector2i(2,4)).has(Vector2i(6,4)),"Tender extends Cantor's existing network to the player")
	# Peal is now only Move 1. The data-installed beat strikes the network.
	var peal: Dictionary = data.enemy_def("storm_cantor")["intents"][1].duplicate(true)
	check(peal["actions"].size()==1 and peal["actions"][0]["range"]==1,"Peal has no bespoke conductor impact")
	preload("res://scripts/battlefield_rules/dispatcher.gd").install(engine,state,preload("res://scripts/battlefield_rules/dispatcher.gd").instance_for("storm_cantor",1))
	preload("res://tests/suites/battlefield_rules_suite.gd").mature_fuel(state)
	var before: int = state["player"]["hp"]
	state = preload("res://scripts/battlefield_rules/dispatcher.gd").fire(engine,state)
	var beat_damage: int = int(preload("res://scripts/battlefield_rules/dispatcher.gd").instance_for("storm_cantor")["dials"]["damage"])
	check(state["player"]["hp"]==before-beat_damage,"Cantor's beat strikes the distant network for its authored damage")
	check(surfaces.connected_component(state,Vector2i(2,4)).has(Vector2i(6,4)),"electrified network remains available to the Wisp's next attack")

func _test_displaced_patterns_and_occupied_summons() -> void:
	var engine := Combat.new()
	var rules = preload("res://scripts/guardian_combat_rules.gd")
	for id: String in ["last_lamplighter","gallows_roc","ashen_reaver"]:
		var state: Dictionary = guardian_fixture(id)
		for y: int in range(1,8):
			for x: int in range(1,8): state["grid"][y][x]="stone"
		state["player"]["pos"] = Vector2i(4,7)
		set_cycle(engine,state,1 if id in ["last_lamplighter","ashen_reaver"] else 0)
		var before: Dictionary = engine.enemy_intent_plan(state,0)
		state["enemies"][0]["pos"] += Vector2i(1,0)
		var plan: Dictionary = engine.enemy_intent_plan(state,0)
		check(not plan["projected_attack"].is_empty(),id+" retains a ground pattern after displacement")
		var result: Dictionary = engine.resolve_enemy_turn_with_steps(state,0)
		var shown: Array[Vector2i]
		for step: Dictionary in result["steps"]:
			if bool(step.get("guardian_mechanic",false)) and str(step.get("kind",""))!="summon":
				for tile: Vector2i in step.get("tiles",[]):
					if not shown.has(tile): shown.append(tile)
		check(shown==plan["projected_attack"],id+" displaced preview matches resolved action tiles")
	for id: String in ["storm_cantor", "last_lamplighter"]:
		var state: Dictionary = guardian_fixture(id)
		state["enemies"][1]["hp"]=0
		set_cycle(engine,state,3 if id=="storm_cantor" else 0)
		var reserved: Array = engine.enemy_intent_plan(state,0).get("projected_summon",[])
		check(not reserved.is_empty(),id+" announces replacement")
		if reserved.is_empty(): continue
		state["player"]["pos"]=reserved[0]
		var plan: Dictionary = engine.enemy_intent_plan(state,0)
		var fallback: Array = plan.get("projected_summon",[])
		check(not fallback.is_empty() and not fallback.has(state["player"]["pos"]),id+" redirects occupied summon reservation")
		var result: Dictionary = engine.resolve_enemy_turn_with_steps(state,0)
		var spawned: Array = result["state"]["enemies"].slice(state["enemies"].size())
		check(spawned.size()==1 and fallback.has(spawned[0]["pos"]),id+" summon resolves on the replacement preview")
