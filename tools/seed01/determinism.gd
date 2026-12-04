extends SceneTree

const RunEngineScript = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const History = preload("res://scripts/recent_event_store.gd")
const Guided = preload("res://scripts/guided_combat_scenario.gd")
const Events = preload("res://scripts/event_rules.gd")
const Boons = preload("res://scripts/opening_boon_rules.gd")
const SeedCode = preload("res://scripts/seed_code.gd")
const Objectives = preload("res://scripts/combat_objective_rules.gd")
const PROOF_SEED: int = 83
const PROOF_DEPTH: int = 0
const PROOF_LEVEL: int = 4
const PROOF_SKILL_RANKS: Dictionary = {"reavers_edge": 1}
const CARRY_RUN_COUNTER: int = 5
const BANKED_EMBERS: int = 37
const LOST_EMBERS: int = 83
const LOST_EMBERS_COORD := Vector2i(1, -1)
const HEIRLOOM: String = "duelist_rapier"
const RELIC_GIFT: String = "eclipse_mantle"
const RELIC_GIFT_ID: String = "seed01-carry-in"
const FIRST_SECTION: int = 0
const FIRST_REWARDS: int = 3
const FIXED_ROUTE := ["1,-1", "0,1", "2,-2", "0,2", "-2,0", "3,-3", "3,2", "-3,3", "-3,-2", "4,0"]

var _engine := RunEngineScript.new()
var _rooms: Dictionary = {}
var _fixed_path: Dictionary = {}
var _failed: bool = false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["clean", "carry-ins"]:
		_fail("Expected clean or carry-ins, followed by an output JSON path")
		return
	History.set_storage_path("user://seed01_determinism_recent_events.json")
	var profile: Dictionary = Store.default_data()
	profile["level"] = PROOF_LEVEL
	profile["skill_ranks"] = PROOF_SKILL_RANKS.duplicate()
	if args[0] == "carry-ins":
		profile["run_counter"] = CARRY_RUN_COUNTER
		profile[Store.EMACIATED_AWAKENING_SEEN_KEY] = true
		profile = Store.leave_heirloom(profile, HEIRLOOM)
		profile = Store.award_starting_relic_gift(profile, RELIC_GIFT_ID, RELIC_GIFT)
		profile = Store.record_lost_embers(profile, LOST_EMBERS, LOST_EMBERS_COORD, CARRY_RUN_COUNTER)
		profile = Store.set_embers(profile, BANKED_EMBERS)
		if Store.heirloom(profile) != HEIRLOOM or Store.pending_starting_relic_gifts(profile).is_empty() or Store.recovery_marker(profile).is_empty():
			_fail("Carry-in fixture must include each pending bonus")
			return
	if not Store.save_data(profile):
		_fail("Could not write profile fixture")
		return
	profile = Store.load_data()
	var prepared: Dictionary = Store.prepare_for_new_run(profile, {}, true)
	var code: String = SeedCode.encode(PROOF_SEED)
	var state: Dictionary = Guided.mark_run_eligible(_engine.create_new_run(int(SeedCode.decode(code)), prepared, true, PROOF_DEPTH, {}, "steel", true))
	var revision: int = int(state["section_map_layout_revision"])
	if revision != 9 or state["map_sections"].size() != 4:
		_fail("Typed code must start a four-section revision-9 descent")
		return
	var dragon_order: Array[String]
	for section: Dictionary in state["map_sections"]: dragon_order.append(section["boss_id"])
	print("SEED01 SHAPE: code=%s revision=%d dragons=%s" % [code, revision, dragon_order])
	var saved: Dictionary = state["progression"]
	if _engine.held_embers(state) != 0 or not state["relics"].is_empty() or state.has(Guided.RUN_ELIGIBILITY_KEY):
		_fail("Seeded state applied a carry-in")
		return
	if Store.heirloom(saved) != Store.heirloom(profile) or Store.pending_starting_relic_gifts(saved) != Store.pending_starting_relic_gifts(profile) or Store.recovery_marker(saved) != Store.recovery_marker(profile) or int(saved["embers"]) != int(profile["embers"]):
		_fail("Seeded state changed the pending profile carry-ins")
		return
	var opening: Array = Boons.available_offers(Boons.offer(state))
	if opening.is_empty() or Store.skill_ranks(saved) != PROOF_SKILL_RANKS or int(saved["level"]) != PROOF_LEVEL:
		_fail("Expected opening boons and the configured level and skill ranks")
		return
	state = Boons.choose(_engine, state, "")
	var map: Dictionary = {"sections": state["map_sections"], "rooms": state["rooms"]}
	_walk(state, [], [], [])
	if _failed: return
	var fights: int = 0
	for key: String in map["rooms"]:
		var room: Dictionary = map["rooms"][key]
		if room["section_index"] != FIRST_SECTION or room["type"] == "start": continue
		if not _rooms.has(key):
			_fail("No entry captured for first-section room " + key)
			return
		var kind: String = room.get("mystery_type", room["type"])
		if kind in ["combat", "boss", "guardian", "special"]:
			fights += 1
			if _rooms[key][0]["enemies"].is_empty():
				_fail("No enemy starting tiles captured for " + key)
				return
	if _fixed_path.is_empty():
		_fail("No first-section route contained an event and three card offers")
		return
	var file := FileAccess.open(args[1], FileAccess.WRITE)
	if file == null:
		_fail("Could not write proof JSON at " + args[1])
		return
	file.store_string(JSON.stringify({"layout_revision": revision, "dragon_order": dragon_order, "map": map, "first_section": _rooms, "opening_boons": opening, "path": _fixed_path}, "\t") + "\n")
	file.close()
	print("SEED01 FIXTURE: profile=%s code=%s depth=%d level=%d sections=%d first_section_rooms=%d encounter_rooms=%d opening_boons=%d reward_offers=%d event_picks=%d" % [args[0], SeedCode.encode(PROOF_SEED), PROOF_DEPTH, PROOF_LEVEL, map["sections"].size(), _rooms.size() + 1, fights, opening.size(), _fixed_path["rewards"].size(), _fixed_path["events"].size()])
	print("SEED01 PATH: ", JSON.stringify(_fixed_path))
	quit(0)

func _walk(state: Dictionary, path: Array, offers: Array, events: Array) -> void:
	var next_moves: Array[Vector2i] = _engine.available_moves(state)
	for destination: Vector2i in next_moves:
		var room: Dictionary = Graph.room(state, destination)
		if room.get("section_index") != FIRST_SECTION or path.has(Graph.key(destination)): continue
		var next_path: Array = path + [Graph.key(destination)]
		var next_offers: Array = offers.duplicate()
		var next_events: Array = events.duplicate()
		var entered: Dictionary = _engine.move_to_pre_battle(state, destination)
		if entered["current_room"] != destination:
			_fail("Could not enter first-section room " + Graph.key(destination))
			return
		if entered["mode"] == "pre_battle": entered = _engine.begin_pre_battle_combat(entered)
		var enemies: Array[Dictionary]
		var combat: Dictionary = entered.get("combat_state", {})
		for enemy: Dictionary in combat.get("enemies", []):
			enemies.append({"type": enemy["type"], "tile": Graph.key(enemy["pos"])})
		var key: String = Graph.key(destination)
		if not _rooms.has(key): _rooms[key] = []
		var entry: Dictionary = {"path": next_path, "mode": entered["mode"], "enemies": enemies}
		if not combat.is_empty(): entry["player_tile"] = Graph.key(combat["player"]["pos"])
		_rooms[key].append(entry)
		if room["type"] == "boss":
			if _captures_route(next_path, next_offers, next_events):
				_fixed_path = {"rooms": next_path, "rewards": next_offers.slice(0, FIRST_REWARDS), "events": next_events}
			continue
		var next: Dictionary = _settle(entered, next_offers, next_events)
		if _failed: return
		_walk(next, next_path, next_offers, next_events)
		if _failed: return

func _captures_route(path: Array, offers: Array, events: Array) -> bool:
	return path == FIXED_ROUTE and offers.size() >= FIRST_REWARDS and not events.is_empty()

func _settle(state: Dictionary, offers: Array, events: Array) -> Dictionary:
	var next: Dictionary = state
	var key: String = Graph.key(state["current_room"])
	match str(next["mode"]):
		"combat":
			# Fixture-only outcome. Initial roster is already captured. Let the
			# production victory path generate the offers without playing turns.
			var combat: Dictionary = next["combat_state"].duplicate(true)
			for enemy: Dictionary in combat["enemies"]: enemy["hp"] = 0
			var objective: Dictionary = combat["objective"]
			if objective["type"] == Objectives.SURVIVE:
				combat["initiative_clock"] = objective["target_clock"]
			elif objective["type"] == Objectives.REACH_EXIT:
				# Keep all map branches available for the room census.
				combat["objective"] = {"type": Objectives.KILL_ALL}
			next = _engine.finish_combat(next, combat)
		"event":
			events.append({"room": key, "event": Events.current_id(next)})
			next = _engine.resolve_map_event(next, Events.first_available_choice_id(next))
			next = _engine.resolve_map_event(next, "continue")
		"campfire": next = _engine.leave_campfire(next)
		"graftwright": next = _engine.leave_graftwright(next)
	if next["mode"] == "reward":
		var reward: Dictionary = next.get("pending_reward", {})
		var cards: Array = reward.get("cards", [])
		if not cards.is_empty():
			offers.append({"room": key, "cards": cards, "heal_amount": reward.get("heal_amount", 0), "ember_amount": reward.get("ember_amount", 0)})
		next = _engine.skip_reward_for_heal(next)
	if next["mode"] == "treasure":
		var relic: String = str(next["pending_relics"][0]) if not next.get("guardian_reward", {}).is_empty() else ""
		next = _engine.claim_relic(next, relic)
	if next["mode"] != "room": _fail("Could not settle %s (%s)" % [key, next["mode"]])
	return next

func _fail(message: String) -> void:
	_failed = true
	printerr("SEED01 FIXTURE: FAIL ", message)
	quit(1)
