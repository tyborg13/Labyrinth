extends RefCounted

const Data = preload("res://scripts/game_data.gd")
const Skills = preload("res://scripts/skill_tree_library.gd")
const Display = preload("res://scripts/card_display_overrides.gd")
const Glossary = preload("res://scripts/glossary.gd")
const Effects = preload("res://scripts/combat_skill_rules.gd")
const Ground = preload("res://scripts/board_surface_rules.gd")
const Ice = preload("res://scripts/ice_contact_rules.gd")
const Demo = preload("res://scripts/demo_build.gd")
const Store = preload("res://scripts/progression_store.gd")
const TreeView = preload("res://scripts/skill_tree_view.gd")
const IllusionRules = preload("res://scripts/illusion_card_rules.gd")
const Reflect = preload("res://scripts/enemy_mechanics/reflect.gd")
const NORTH_EAST := Vector2i(5, 3)
const SOUTH_EAST := Vector2i(5, 5)
const BEYOND_EAST := Vector2i(6, 4)
const NORTH := Vector2i(4, 3)
const SECOND_BLINK := Vector2i(4, 2)
const RAW_HIT := 5
const BASE_GAIN := 5


static func run(proof: SceneTree) -> void:
	_plate(proof)
	_tree(proof)
	_dials(proof)
	_fire(proof)
	_lightning(proof)
	_air(proof)
	_earth(proof)
	_light(proof)
	_illusion_placement(proof)
	_ice(proof)


static func _plate(proof: SceneTree) -> void:
	var view := TreeView.new()
	proof.root.add_child(view)
	var plate: Control = view.plate
	for id: String in Skills.ordered_ids():
		var text: Array = []
		var expected: Array = []
		for rank: int in range(Skills.max_rank(id)):
			var ranks: Dictionary = {id: rank} if rank > 0 else {}
			view.configure({"skill_ranks": ranks, "level": 12, "focused_id": id, "editing_enabled": true})
			var displayed: String = plate.rules.get_parsed_text()
			text.append(displayed.strip_edges())
			expected.append(displayed.contains(str(rank + 1)) if Skills.max_rank(id) > 1 else not displayed.is_empty())
		proof.observe(id, "plate", text.map(func(line: String) -> bool: return not line.is_empty() and not line.contains("{N}")),
			expected)
		print("TXT57 SURFACE %s %s" % [id, JSON.stringify(text)])
	for path: Dictionary in Skills.paths():
		var dial: String = ""
		for id: String in Skills.ordered_ids():
			var definition: Dictionary = Skills.definition(id)
			if definition["path"] == path["id"] and definition["kind"] == "dial": dial = id
		view.configure({"focused_id": dial})
		proof.observe("path_" + path["id"], "plate_heading", [
			plate.eyebrow.text.begins_with(path["name"].to_upper()), path["style"] in plate.rules.get_parsed_text()],
			[true, false])
	view.free()


static func _tree(proof: SceneTree) -> void:
	var level := 12
	var three := {"kindling": 3, "slow_burn": 1, "granite": 3, "rockfall": 1}
	var two := {"kindling": 2, "slow_burn": 1, "granite": 3, "reavers_edge": 2}
	var no_twist := {"kindling": 3, "granite": 3, "reavers_edge": 2}
	var seven := {"kindling": 3, "slow_burn": 1, "granite": 3}
	var already := three.duplicate()
	already["living_rock"] = 1
	proof.observe("points_per_level", "gate", [Skills.points_earned(1), Skills.points_earned(2), Skills.points_earned(level)], [0, 1, 11])
	proof.observe("twist_needs_dial_ranks", "gate", [
		Skills.can_learn({}, level, "slow_burn"), Skills.can_learn({"kindling": 1}, level, "slow_burn")],
		[{"allowed": false, "reason": "Needs 1 rank of Kindling."}, {"allowed": true, "reason": ""}])
	var allowed: Dictionary = {"allowed": true, "reason": ""}
	for row: Array in [
		["mastery_needs_dial_ranks", two, "Needs all 3 ranks of Kindling."],
		["mastery_needs_twist", no_twist, "Needs Slow Burn."],
		["mastery_needs_points_spent", seven, "Needs 8 points spent (7 so far)."],
		["masteries_per_build", already, "You already have a Mastery. Reset to change it."]]:
		var blocked: Dictionary = Skills.can_learn(row[1], level, "firestorm")
		var pass_gate: Dictionary = Skills.can_learn(three, level, "firestorm")
		var demo_gate := {"allowed": false, "reason": "Full game"}
		proof.observe(row[0], "gate", [blocked, pass_gate],
			[demo_gate, demo_gate] if Demo.is_demo() else [{"allowed": false, "reason": row[2]}, allowed])
	proof.observe("demo_masteries_locked", "build", [Skills.is_demo_locked("firestorm"), Skills.is_demo_locked("slow_burn")],
		[Demo.is_demo(), false])
	var profile: Dictionary = Store.default_data()
	profile["level"] = 2
	profile["skill_ranks"] = {"kindling": 1}
	profile["moltshards"] = 0
	var broke: Dictionary = Store.reset_skills(profile)
	profile["moltshards"] = 1
	var reset: Dictionary = Store.reset_skills(profile)
	proof.observe("reset_cost_moltshards", "payment", [
		broke["skill_ranks"], reset["moltshards"], reset["skill_ranks"], Skills.points_free(reset["skill_ranks"], 2)],
		[{"kindling": 1}, 0, {}, 1])


static func _dials(proof: SceneTree) -> void:
	var ordinary: Dictionary = proof.fight()
	var hit := {"type": "melee", "damage": RAW_HIT}
	for rank: int in range(1, 4):
		var state: Dictionary = ordinary.duplicate(true)
		state["skill_ranks"] = {"reavers_edge": rank, "kindling": rank, "conductor": rank, "battering_wind": rank,
			"granite": rank, "lamplight": rank, "bitter_cold": rank}
		var bonus: int = Data.fixed_point_amount(rank)
		var echo: Dictionary = hit.duplicate()
		echo["_illusion_echo"] = true
		proof.observe("reavers_edge", "rank%d" % rank, [
			proof.combat.final_damage_for_player_action(state, hit),
			proof.combat.final_damage_for_player_action(state, hit, false),
			proof.combat.final_damage_for_player_action(state, echo),
			proof.combat.final_damage_for_player_action(state, {"type": "ranged", "damage": RAW_HIT})],
			[RAW_HIT + bonus, RAW_HIT, RAW_HIT, RAW_HIT])
		var contact: Array = []
		for starts: bool in [false, true]:
			for actor: String in ["enemy", "player", "illusion"]:
				for owner: String in ["player", "enemy"]:
					var source := {"actor_kind": owner}
					contact.append(proof.combat.fire_contact_damage(state, actor, starts, source) -
						proof.combat.fire_contact_damage(ordinary, actor, starts, source))
		proof.observe("kindling", "rank%d" % rank, contact, [bonus, bonus, 0, 0, 0, 0, bonus, bonus, 0, 0, 0, 0])
		proof.observe("conductor", "rank%d" % rank,
			[proof.combat.player_chain_reach(state, BASE_GAIN), proof.combat.player_chain_reach(state, 0)],
			[BASE_GAIN + rank, 0])
		proof.observe("battering_wind", "rank%d" % rank, [
			Effects.collision_damage_bonus(proof.combat, state, 2, true),
			Effects.collision_damage_bonus(proof.combat, state, 2, false),
			Effects.collision_damage_bonus(proof.combat, state, 0, true)], [2 * bonus, 0, 0])
		proof.observe("granite", "rank%d" % rank, [
			proof.combat.player_stoneskin_gain(state, BASE_GAIN), proof.combat.player_stoneskin_gain(state, 0)],
			[BASE_GAIN + bonus, 0])
		var light: Dictionary = proof.combat._create_umbra_light_source(state, NORTH, {"radius": 1})
		light = proof.combat._create_umbra_light_source(light, NORTH, {"radius": 1, "light_owner": "enemy"})
		var sources: Array = light["umbra"]["light_sources"]
		proof.observe("lamplight", "rank%d" % rank,
			[sources[0]["radius"], sources[1]["radius"]], [1 + rank, 1])
		var projected_chain: Dictionary = Display._project_skill_dials(state, {"type": "ranged", "chain": 2})
		var projected_light: Dictionary = Display._project_skill_dials(state, {"type": "illuminate", "radius": 2})
		var projected_skin: Dictionary = Display._project_skill_dials(state, {"type": "stoneskin", "amount": BASE_GAIN})
		proof.observe("skill_chips", "rank%d" % rank,
			[projected_chain["chain"], projected_light["radius"], projected_skin["amount"]], [2 + rank, 2 + rank, BASE_GAIN + bonus])
		var fire: String = Glossary.combat_definition("surface_fire", state)
		var ice: String = Glossary.combat_definition("surface_ice", state)
		var collision: String = Glossary.combat_definition("collision", state)
		proof.observe("skill_chips", "ground_rank%d" % rank, [fire, ice, collision], [
			"You take 2 damage entering Fire, and 3 starting on Fire.\nAn enemy entering Fire takes %d damage, and an enemy starting on Fire takes %d." % [2 + rank, 3 + rank],
			"Your units entering Ice or starting a turn on Ice gain Expose 2.\nAn enemy entering Ice or starting a turn on Ice gains Expose %d." % (2 + rank),
			"A blocked Push or Pull deals 2 damage per unmoved tile to the mover and blocker.\nYour Collisions deal %d damage to enemies per unmoved tile." % (2 + rank)])
		var enemy: Dictionary = state["enemies"][0]
		Ice.apply_expose(proof.combat, state, "enemy", 1, enemy, false)
		Ice.apply_expose(proof.combat, state, "enemy", 1, enemy, true)
		proof.observe("bitter_cold", "rank%d" % rank, [enemy["expose"], Ice.expose_amount(state, "player"), Ice.expose_amount(state, "illusion")],
			[Ground.ICE_EXPOSE + rank, Ground.ICE_EXPOSE, Ground.ICE_EXPOSE])


static func _fire(proof: SceneTree) -> void:
	var state: Dictionary = proof.fight({"slow_burn": 1})
	var action := {"type": "detonate", "surface": "fire", "damage": RAW_HIT, "range": 3}
	Ground.place(state, proof.EAST, "fire")
	state["damage_context"] = {}
	var enemy_burst: Dictionary = action.duplicate()
	enemy_burst["_enemy_id"] = 1
	var retained: Dictionary = proof.combat._resolve_board_detonate(state.duplicate(true), action, proof.EAST)
	var destroyed: Dictionary = proof.combat._resolve_board_detonate(state, enemy_burst, proof.EAST)
	proof.observe("slow_burn", "fuel", [Ground.has_surface(retained, proof.EAST, "fire"),
		Ground.has_surface(destroyed, proof.EAST, "fire")], [true, false])
	state = proof.fight({"firestorm": 1}, [proof.EAST, proof.FAR], [NORTH_EAST])
	Ground.place(state, proof.EAST, "fire")
	state = proof.combat._damage_enemy(state, 0, proof.HP)
	proof.observe("firestorm", "death_spread", [
		Ground.has_surface(state, BEYOND_EAST, "fire"), Ground.has_surface(state, SOUTH_EAST, "fire"),
		Ground.has_surface(state, NORTH_EAST, "fire"), Ground.has_surface(state, proof.HERO, "fire"),
		Ground.has_surface(state, NORTH, "fire")], [true, true, false, false, false])


static func _lightning(proof: SceneTree) -> void:
	var state: Dictionary = proof.fight({"live_ground": 1})
	var accepted: Array = []
	for ground: String in ["electrified", "fire", "ice", "rubble", "floor"]:
		var board: Dictionary = state.duplicate(true)
		Ground.place(board, NORTH, ground)
		accepted.append(Effects.relay_ground(board, NORTH, Skills.effect("live_ground")["grounds"]))
	proof.observe("live_ground", "relays", accepted, [true, true, true, true, false])
	state = proof.fight({"thunderhead": 1})
	Ground.place(state, proof.EAST, "electrified")
	var shocked: Dictionary = state.duplicate(true)
	shocked["player_turn_restrictions"] = {"shocked": true}
	shocked = Effects.turn_start(proof.combat, shocked)
	state = Effects.turn_start(proof.combat, state)
	proof.observe("thunderhead", "activation", [state["enemies"][0]["hp"], state["enemies"][1]["hp"], shocked["enemies"][0]["hp"]],
		[proof.HP - Data.fixed_point_amount(3), proof.HP, proof.HP])


static func _air(proof: SceneTree) -> void:
	var state: Dictionary = proof.fight({"off_balance": 1}, [proof.EAST, BEYOND_EAST, proof.FAR])
	var event := {"actor_kind": "enemy", "id": 1, "blockers": [{"kind": "enemy", "id": 2}]}
	var unowned: Dictionary = event.duplicate(true)
	Effects.add_collision_stagger(proof.combat, state, unowned, false)
	Effects.add_collision_stagger(proof.combat, state, event, true)
	var delays: Array = event.get("stagger_delays", {}).values()
	proof.observe("off_balance", "participants", [delays, unowned.has("stagger_delays")], [[4, 4], false])
	state = proof.fight({}, [proof.EAST, SOUTH_EAST, proof.FAR])
	state["skill_ranks"] = {"stormwall": 1}
	var shocked: Dictionary = state.duplicate(true)
	shocked["player_turn_restrictions"] = {"shocked": true}
	shocked = Effects.turn_start(proof.combat, shocked)
	var shocked_position: Vector2i = shocked["enemies"][0]["pos"]
	var suppressed: Array = []
	for status: String in ["shock", "freeze", "petrify"]:
		var restricted: Dictionary = state.duplicate(true)
		restricted["player"][status] = 1
		restricted = Effects.turn_start(proof.combat, restricted)
		suppressed.append(str(restricted["enemies"][0]["pos"]))
	proof.observe("stormwall", "status_gates", suppressed, [str(proof.EAST), str(proof.EAST), str(proof.EAST)])
	state = Effects.turn_start(proof.combat, state)
	proof.observe("stormwall", "activation", [
		str(state["enemies"][0]["pos"]), str(state["enemies"][1]["pos"]), str(shocked_position)],
		[str(BEYOND_EAST), str(SOUTH_EAST), str(proof.EAST)])


static func _earth(proof: SceneTree) -> void:
	var state: Dictionary = proof.fight({"rockfall": 1, "living_rock": 1}, [NORTH_EAST, BEYOND_EAST, proof.FAR])
	state = Effects.outcrop_destroyed(proof.combat, state, {"pos": NORTH, "raised_by_player": false})
	var unowned: int = state["enemies"][0]["hp"]
	state = Effects.outcrop_destroyed(proof.combat, state, {"pos": NORTH, "raised_by_player": true})
	proof.observe("rockfall", "raised_terrain", [unowned, state["enemies"][0]["hp"], state["enemies"][1]["hp"]],
		[proof.HP, proof.HP - Data.fixed_point_amount(5), proof.HP])
	var bare: int = Effects.living_rock(state)
	state["player"]["stoneskin"] = 1
	proof.observe("living_rock", "stoneskin", [bare, Effects.living_rock(state)], [0, 3])


static func _light(proof: SceneTree) -> void:
	var state: Dictionary = proof.fight({"afterimage": 1})
	var blink := {"type": "blink", "range": 2}
	state = proof.combat.apply_player_action(state, blink, NORTH)
	var first: Array = state["illusions"].duplicate(true)
	state = proof.combat.apply_player_action(state, blink, SECOND_BLINK)
	proof.observe("afterimage", "first_blink", [str(first[0]["pos"]), first[0]["hp"], state["illusions"].size()],
		[str(proof.HERO), Data.fixed_point_amount(2), 1])
	var snapshot: Dictionary = proof.snapshot()
	snapshot["skill_ranks"] = {"afterimage": 1}
	snapshot["relics"] = ["glassway_compass"]
	var occupied: Dictionary = proof.combat.create_combat(proof.SEED, proof.room(), snapshot)
	occupied = proof.combat._create_illusion(occupied, NORTH, 4)
	occupied = proof.combat.apply_player_action(occupied, blink, NORTH)
	proof.observe("afterimage", "compass_swap", [
		str(occupied["player"]["pos"]), occupied["illusions"].size(),
		str(occupied["illusions"][0]["pos"]), occupied["illusions"][0]["hp"]],
		[str(NORTH), 1, str(proof.HERO), 4])
	state = proof.fight({"dawn": 1}, [proof.EAST, NORTH_EAST, BEYOND_EAST, proof.FAR])
	state["guardian_braziers"] = [{"pos": proof.EAST, "lit": true}]
	state["deck"]["hand"] = []
	state["deck"]["draw"] = ["quick_stab", "brace"]
	var counts: Array = []
	for index: int in [3, 0, 1]:
		state = proof.combat._damage_enemy(state, index, proof.HP)
		counts.append(state["deck"]["hand"].size())
	var turn: Dictionary = proof.combat._prepare_next_player_turn_in_place(state)
	turn["deck"]["hand"] = []
	turn["deck"]["draw"] = ["patch_up"]
	turn = proof.combat._damage_enemy(turn, 2, proof.HP)
	counts.append(turn["deck"]["hand"].size())
	proof.observe("dawn", "light_kills", counts, [0, 1, 1, 1])


static func _miss_and_reflect(proof: SceneTree) -> void:
	var state: Dictionary = proof.fight({"creeping_frost": 1}, [BEYOND_EAST, proof.FAR])
	state["enemies"][0]["type"] = "glacial_mirror"
	Ground.place(state, BEYOND_EAST, "ice")
	var ranged := {"type": "ranged", "range": 3, "damage": RAW_HIT, "_card_id": "spark_dart"}
	var missed: Dictionary = proof.combat.apply_player_action(state, ranged, proof.FAR)
	var reflected: Dictionary = proof.combat.apply_player_action(state, ranged, BEYOND_EAST)
	proof.observe("creeping_frost", "miss_and_reflect", [
		missed["enemies"][0]["hp"], Ground.has_surface(missed, proof.EAST, "ice"),
		reflected["enemies"][0]["hp"], reflected["player"]["hp"], Ground.has_surface(reflected, proof.EAST, "ice"),
		Reflect.bounces_between(state, reflected).size()], [proof.HP, false, proof.HP, proof.HP - RAW_HIT, false, 1])


static func _ice(proof: SceneTree) -> void:
	_miss_and_reflect(proof)
	var state: Dictionary = proof.fight({"creeping_frost": 1, "deep_winter": 1})
	Ground.place(state, proof.EAST, "ice")
	var contexts: Array = [
		[RAW_HIT, {"actor_kind": "player", "source_kind": "direct_attack", "player_card": true}, 0, false],
		[0, {"actor_kind": "player", "source_kind": "direct_attack", "player_card": true}, 0, false],
		[RAW_HIT, {"actor_kind": "player", "source_kind": "direct_attack", "player_card": true}, RAW_HIT, false],
		[proof.HP, {"actor_kind": "player", "source_kind": "direct_attack", "player_card": true}, 0, false],
		[RAW_HIT, {"actor_kind": "enemy", "source_kind": "reflect"}, 0, false],
		[RAW_HIT, {"actor_kind": "player", "source_kind": "direct_attack", "player_card": true}, 0, true],
		[RAW_HIT, {"actor_kind": "player", "source_kind": "retaliate"}, 0, false]]
	var spread: Array = []
	for row: Array in contexts:
		var case_state: Dictionary = state.duplicate(true)
		case_state["damage_context"] = row[1]
		case_state["enemies"][0]["block"] = row[2]
		if row[3]: Effects.set_echo_origin(case_state, 1)
		case_state = proof.combat._damage_enemy(case_state, 0, row[0])
		spread.append([Ground.has_surface(case_state, NORTH_EAST, "ice"),
			Ground.has_surface(case_state, proof.HERO, "ice"), Ground.has_surface(case_state, NORTH, "ice")])
	proof.observe("creeping_frost", "hit_classes", spread, [
		[true, false, false], [false, false, false], [true, false, false], [true, false, false],
		[false, false, false], [false, false, false], [true, false, false]])
	var standing: Dictionary = state.duplicate(true)
	var entering: Dictionary = state.duplicate(true)
	Ice.apply_contact(proof.combat, standing, "enemy", 1, standing["enemies"][0], true)
	Ice.apply_contact(proof.combat, entering, "enemy", 1, entering["enemies"][0], false)
	proof.observe("deep_winter", "contact", [standing["enemies"][0].get("immobilize", 0), entering["enemies"][0].get("immobilize", 0)], [false, true])


static func _illusion_placement(proof: SceneTree) -> void:
	var state: Dictionary = proof.fight()
	var action: Dictionary = proof.combat.card_play_actions("mirror_feint", state)[0]
	var open: Array[Vector2i] = IllusionRules.placement_tiles(proof.combat, state, action, proof.EAST)
	state = proof.combat._create_illusion(state, NORTH_EAST, 4)
	var blocked: Array[Vector2i] = IllusionRules.placement_tiles(proof.combat, state, action, proof.EAST)
	var placed: Dictionary = proof.combat.apply_player_action(state, action, proof.EAST)
	proof.observe("illusion", "mirror_feint_redirect", [
		str(open[0]), str(blocked[0]), str(placed["illusions"].back()["pos"])],
		[str(NORTH_EAST), str(BEYOND_EAST), str(BEYOND_EAST)])
