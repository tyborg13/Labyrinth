extends RefCounted

## Deterministic player-inspection setups. Encounter fixtures keep production
## scaling, initiative, card limits and save flow; mechanic studies stage only
## their opening board and then use ordinary gameplay.
const Guardians = preload("res://scripts/guardian_library.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Data = preload("res://scripts/game_data.gd")
const Surfaces = preload("res://scripts/board_surface_rules.gd")
const Rules = preload("res://scripts/guardian_combat_rules.gd")
const CASES = ["beat", "encounter", "pre_battle", "map_entry", "map_choice", "relic", "reward", "outage", "telegraph", "outcrops", "summon", "reinforcements", "network", "ground_targeting", "occupied_summon", "displaced_pattern", "sweep", "occlusion", "relight"]

static func build(engine: RefCounted, combat: RefCounted, source: Dictionary, options: Dictionary) -> Dictionary:
	var state: Dictionary = source.duplicate(true)
	var id: String = str(options.get("guardian_id", "ashen_reaver"))
	var study: String = str(options.get("guardian_case", "encounter"))
	var info: Dictionary = Guardians.for_guardian(id)
	assert(not info.is_empty() and CASES.has(study))
	var room: Dictionary = _guardian_room(state, id)
	if room.is_empty() and Graph.Length.sections_total(state) == Graph.Length.FOUR_SECTIONS:
		state["section_map_layout_revision"] = 8
		Graph.initialize(state)
		room = _guardian_room(state, id)
	assert(not room.is_empty())
	_loadout(state, options, int(room["section_index"]), id)
	var coord: Vector2i = room["coord"]
	var travel: Vector2i = Vector2i(0,-1)
	for prior: Dictionary in state["rooms"].values():
		for connection: Dictionary in prior.get("connections", []):
			if connection["coord"] == coord: travel = connection["door_dir"]
	state["guardian_inspection"] = {"id":id,"case":study,"section":room["section_index"]}
	state["notice"] = ""
	if study in ["map_entry", "map_choice"]:
		coord = Graph.section(state, int(room["section_index"]))["entry"]
		if study == "map_choice":
			# Stop at an actual incoming edge. Guardians can occupy different
			# middle-group steps, so a fixed step number is not a route choice.
			for prior: Dictionary in state["rooms"].values():
				for connection: Dictionary in prior.get("connections",[]):
					if connection["coord"]==room["coord"]: coord=prior["coord"];break
				if coord!=Graph.section(state,int(room["section_index"]))["entry"]: break
		_mark_route(state, Graph.section(state, int(room["section_index"]))["entry"], coord)
		room = Graph.room(state, coord)
		room["cleared"] = true
		room["revealed"] = true
		room["visited"] = true
		state["current_room"] = coord
		state["mode"] = "room"
		state["combat_state"] = {}
		state["current_room_layout"] = engine._display_layout_for_room(int(state["seed"]), room, Vector2i.ZERO)
		Graph.refresh_knowledge(state)
		return state
	room["cleared"] = false
	room["revealed"] = true
	room["visited"] = true
	room["sealed"] = false
	state["current_room"] = coord
	state["current_room_layout"] = engine._display_layout_for_room(int(state["seed"]), room, travel)
	state["mode"] = "pre_battle"
	state["pre_battle_pending"] = true
	state["pre_battle_travel_dir"] = travel
	state["combat_state"] = {}
	Graph.refresh_knowledge(state)
	if study == "pre_battle": return state
	state = engine.begin_pre_battle_combat(state)
	var battle: Dictionary = state["combat_state"]
	if study == "beat":
		battle = preload("res://tools/guardian_beat_fixture.gd").before_beat(combat,battle)
	elif study in ["relic","ground_targeting"]:
		state = _relic_study(engine, combat, state, info, study=="relic")
		battle = state["combat_state"]
	elif study == "reward":
		battle["enemies"][0]["hp"] = 0
		return engine.finish_combat(state, battle)
	elif study == "outage":
		assert(id == "last_lamplighter")
		# End a normal activation through the initiative scheduler, stopping
		# after the first Snuff when control returns to the player.
		battle["player_turn_time_spent"] = 6
		battle = combat.advance_to_next_player_turn_with_steps(combat.finish_player_activation(battle))["state"]
		assert(combat.is_player_turn(battle))
		assert(not bool(battle["guardian_braziers"][0]["lit"]))
		battle["player"]["hp"] = state["player_hp"]
	elif study == "outcrops":
		assert(id=="craghide")
		# The rule now raises stone after the second source turn. Reuse the
		# real beat boundary, then declare this existing focused quake study.
		battle = preload("res://tools/guardian_beat_fixture.gd").before_beat(combat,battle)
		battle = combat.advance_to_next_player_turn_with_steps(combat.finish_player_activation(battle))["state"]
		var rng := RandomNumberGenerator.new()
		rng.seed=51
		battle["enemies"][0]["guardian_cycle"]=0
		combat._assign_enemy_intent(battle,0,rng)
		battle["player"]["hp"]=state["player_hp"]
	elif study in ["summon","network"]:
		assert(id=="storm_cantor")
		# Advance the real opening setup intent and stop at the next player turn.
		battle["player_turn_time_spent"]=18
		battle=combat.advance_to_next_player_turn_with_steps(combat.finish_player_activation(battle))["state"]
		assert(combat.is_player_turn(battle))
		if study=="summon":
			for helper: Dictionary in battle["enemies"]:
				if str(helper["type"])=="lightning_wisp":helper["hp"]=0
			var rng := RandomNumberGenerator.new()
			rng.seed=51
			battle["enemies"][0]["guardian_cycle"]=2
			combat._assign_enemy_intent(battle,0,rng)
		battle["player"]["hp"]=state["player_hp"]
	elif study in ["reinforcements","occupied_summon"]:
		battle["enemies"][1]["hp"]=0
		var rng := RandomNumberGenerator.new()
		rng.seed=51
		battle["enemies"][0]["guardian_cycle"]=(2 if id=="storm_cantor" else -1) if study=="occupied_summon" else int(battle["enemies"][0].get("guardian_cycle",0))-1
		combat._assign_enemy_intent(battle,0,rng)
		if study=="occupied_summon":
			assert(id in ["storm_cantor","last_lamplighter"],"Only authored Guardian summons reserve helper tiles")
			var reserved: Array = combat.enemy_intent_plan(battle,0).get("projected_summon",[])
			assert(not reserved.is_empty())
			battle["player"]["pos"]=reserved[0]
	elif study in ["displaced_pattern","relight"]:
		assert(id in ["last_lamplighter","gallows_roc"])
		var rng := RandomNumberGenerator.new()
		rng.seed=51
		battle["player"]["pos"]=Vector2i(4,7)
		battle["enemies"][0]["guardian_cycle"]=1 if study=="relight" else 0 if id=="last_lamplighter" else -1
		combat._assign_enemy_intent(battle,0,rng)
		if study=="displaced_pattern":
			battle["enemies"][0]["pos"]+=Vector2i(1,0)
			# This focused study exposes the translated footprint despite Umbra.
			battle["umbra"]["vision_bonus"]=8
			battle["umbra"]["vision_bonus_activations"]=-1
		else: battle["guardian_braziers"][0]["lit"]=false
	elif study=="sweep":
		assert(id=="storm_cantor")
		battle["player"]["pos"]=Vector2i(4,3)
		battle["enemies"][0]["pos"]=Vector2i(4,5)
		battle["enemies"][1]["pos"]=Vector2i(2,3)
		battle["enemies"][1]["hp"]=0
		battle["enemies"][2]["hp"]=0
		var replacement: Dictionary = combat._spawned_enemy_entry(battle,"lightning_wisp",4,Vector2i(2,3),true)
		replacement["guardian_helper"]=true
		battle["enemies"].append(replacement)
		battle["enemies"][0]["guardian_cycle"]=2
		var rng := RandomNumberGenerator.new()
		rng.seed=51
		combat._assign_enemy_intent(battle,0,rng)
		combat._assign_enemy_intent(battle,battle["enemies"].size()-1,rng)
		combat._schedule_enemy_after_spawn(battle,replacement,0)
	elif study=="occlusion":
		assert(id=="craghide")
		battle["player"]["pos"]=Vector2i(4,4)
		battle["grid"][5][5]="stone"
		assert(preload("res://scripts/combat_terrain_rules.gd").raise_outcrop(combat,battle,Vector2i(5,5),3,{"actor_kind":"enemy","actor_id":1}))
	elif study == "telegraph":
		var rng := RandomNumberGenerator.new()
		rng.seed = 51
		battle["enemies"][0]["guardian_cycle"] = 1
		combat._assign_enemy_intent(battle,0,rng)
	if study not in ["relic","ground_targeting"]: _seed_hand(battle, ["chain_bolt","stone_plate","shadow_step","cleaver_hook","patch_up"])
	if study=="sweep": _seed_hand(battle,["hamstring_shot","needle_flurry","cleaver_hook","patch_up","stone_plate"])
	state["combat_state"] = battle
	return state

static func _guardian_room(state: Dictionary, id: String) -> Dictionary:
	for candidate: Dictionary in state["rooms"].values():
		if str(candidate.get("guardian_id", "")) == id: return candidate
	return {}

static func _mark_route(state: Dictionary, start: Vector2i, destination: Vector2i) -> bool:
	var current: Dictionary = Graph.room(state, start)
	if start != destination:
		var found: bool = false
		for link: Dictionary in current.get("connections", []):
			if Graph.descendants(state, link["coord"]).has(destination) and _mark_route(state, link["coord"], destination):
				found = true
				break
		if not found: return false
	current["cleared"] = true
	current["visited"] = true
	current["revealed"] = true
	return true

static func _loadout(state: Dictionary, options: Dictionary, section: int, id: String) -> void:
	if str(options.get("equip", "")).is_empty():
		state["equipped_equipment"]["weapon"] = "iron_cleaver"
		state["equipped_equipment"]["offhand"] = "ward_kite"
		state["collected_equipment"] = state["equipped_equipment"].values()
	if str(options.get("attuned_magic", "")).is_empty():
		state["attuned_magic_cards"] = ["chain_bolt","stone_plate","cinderline_tempo","rimeplate_lock","basalt_guard","gust_step"]
		if id == "craghide": state["attuned_magic_cards"] = ["root_snare","basalt_guard","chain_bolt","stone_plate","cinderline_tempo","gust_step"]
	if id=="craghide" and str(options.get("guardian_case",""))=="relic" and str(options.get("equipped_items","")).is_empty():
		state["equipped_items"] = ["grave_dust_satchel"]
		state["item_inventory"] = ["grave_dust_satchel"]
	if str(options.get("relics", "")).is_empty():
		state["relics"] = ["iron_buckler"] if section == 0 else ["iron_buckler","reinforced_shield"]
	state["deck_cards"] = Data.compile_deck_cards(state["equipped_equipment"], state["attuned_magic_cards"], state.get("equipped_items", []))
	state["magic_inventory"] = state["attuned_magic_cards"].duplicate()
	state["card_upgrades"] = {}
	if section >= 2: state["card_upgrades"] = {"chain_bolt":1,"cleaver_hook":1}
	state["player_hp"] = state["player_max_hp"]

static func _seed_hand(battle: Dictionary, desired: Array) -> void:
	var deck: Dictionary = battle["deck"]
	var remaining: Array = []
	for pile: String in ["hand","draw","discard"]: remaining.append_array(deck.get(pile, []))
	var hand: Array = []
	for id: String in desired:
		if remaining.has(id):
			remaining.erase(id)
			hand.append(id)
	while hand.size() < 5 and not remaining.is_empty(): hand.append(remaining.pop_front())
	deck["hand"] = hand
	deck["draw"] = remaining
	deck["discard"] = []

static func _relic_study(engine: RefCounted, combat: RefCounted, state: Dictionary, info: Dictionary, include_relic: bool = true) -> Dictionary:
	if include_relic: state["relics"].append(info["relic"])
	var grid: Array = []
	for y: int in range(9):
		var row: Array = []
		for x: int in range(9): row.append("wall" if x==0 or y==0 or x==8 or y==8 else "stone")
		grid.append(row)
	var enemies: Array = []
	for tile: Vector2i in [Vector2i(3,4),Vector2i(4,4),Vector2i(5,4)]:
		enemies.append({"id":enemies.size()+1,"type":"crawler","pos":tile,"hp":12,"max_hp":12})
	var layout: Dictionary = {"name":"Guardian trophy study","type":"combat","depth":1,"grid":grid,"player_start":Vector2i(2,4),"enemies":enemies,"loot":[],"terrain":[],"traps":[]}
	var battle: Dictionary = combat.create_combat(int(state["seed"]),layout,engine._player_snapshot(state))
	state["current_room_layout"] = layout
	var room: Dictionary = Graph.room(state, state["current_room"])
	room["type"] = "combat"
	room.erase("guardian_id")
	room.erase("guardian_relic")
	room.erase("boss_id")
	match str(info["relic"]):
		"ashen_brand":
			for tile: Vector2i in [Vector2i(3,4),Vector2i(4,4),Vector2i(3,5)]: Surfaces.place(battle,tile,"fire")
			_seed_hand(battle,["cinderline_tempo","shadow_step","stone_plate","patch_up","chain_bolt"])
		"winters_spur":
			battle["player"]["pos"] = Vector2i(1,2)
			for x: int in range(2,7): Surfaces.place(battle,Vector2i(x,2),"ice")
			Surfaces.place(battle,Vector2i(5,2),"rubble")
		"resonant_clapper":
			_seed_hand(battle,["chain_bolt","stone_plate","gust_step","patch_up","shadow_step"])
		"galehook_talon":
			_seed_hand(battle,["kite_bash","gust_step","cleaver_hook","stone_plate","shadow_step"])
		"cragbound_gauntlet":
			battle["player"]["pos"] = Vector2i(2,6)
			battle["player"]["stoneskin"] = 7
			_seed_hand(battle,["root_snare","grave_dust_satchel","shadow_step","patch_up","stone_plate"])
		"procession_lantern":
			battle["player"]["pos"] = Vector2i(2,6)
			battle["illusions"] = [{"id":1,"pos":Vector2i(3,3),"hp":3,"max_hp":3}]
			battle["next_illusion_id"] = 2
			battle["umbra"]["stage"] = "advancing"
	state["combat_state"] = battle
	return state
