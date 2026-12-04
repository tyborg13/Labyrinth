extends "res://tools/seed01/determinism.gd"

const Daily = preload("res://scripts/daily_descent.gd")
const Depths = preload("res://scripts/depth_rules.gd")
const FIXTURE_DATE: String = "2026-12-05"
const RECIPE_COUNT: int = 60
const HIGH_LEVEL: int = 15
const HIGH_RANKS: Dictionary = {"conductor": 3, "live_ground": 1, "reavers_edge": 3}

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["clean", "carry-ins"]:
		_fail("Expected clean or carry-ins, followed by an output JSON path")
		return
	History.set_storage_path("user://day01a_determinism_recent_events.json")
	var profile: Dictionary = Store.default_data()
	if args[0] == "carry-ins":
		profile["level"] = HIGH_LEVEL
		profile["skill_ranks"] = HIGH_RANKS.duplicate()
		profile["run_counter"] = CARRY_RUN_COUNTER
		profile[Store.EMACIATED_AWAKENING_SEEN_KEY] = true
		profile = Store.leave_heirloom(profile, HEIRLOOM)
		profile = Store.award_starting_relic_gift(profile, RELIC_GIFT_ID, RELIC_GIFT)
		profile = Store.record_lost_embers(profile, LOST_EMBERS, LOST_EMBERS_COORD, CARRY_RUN_COUNTER)
		profile = Store.set_embers(profile, BANKED_EMBERS)
	if not Store.save_data(profile):
		_fail("Could not write profile fixture")
		return
	profile = Store.load_data()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Daily.DATA_PATH))
	var recipes: Array = _recipes_for_epoch(data)
	if _failed: return
	var recipe: Dictionary = Daily.recipe(FIXTURE_DATE)
	var prepared: Dictionary = Store.prepare_for_new_run(profile, {}, true)
	var state: Dictionary = Guided.mark_run_eligible(_engine.create_daily_run(recipe, prepared, false))
	if state["starter_deck"] != recipe["deck"] or not state["seeded"] or Depths.depth(state) != 0 or state.has(Guided.RUN_ELIGIBILITY_KEY):
		_fail("Daily did not start as a Depth 0 seeded run in the recipe deck")
		return
	var saved: Dictionary = state["progression"]
	if _engine.held_embers(state) != 0 or not state["relics"].is_empty() or Store.heirloom(saved) != Store.heirloom(profile) or Store.pending_starting_relic_gifts(saved) != Store.pending_starting_relic_gifts(profile) or Store.recovery_marker(saved) != Store.recovery_marker(profile):
		_fail("Pending carry-ins affected the daily")
		return
	var revision: int = int(state["section_map_layout_revision"])
	if revision != 9 or state["map_sections"].size() != 4:
		_fail("Daily must start a four-section revision-9 descent")
		return
	var opening: Array = Boons.available_offers(Boons.offer(state))
	if opening.is_empty():
		_fail("Daily offered no opening boons")
		return
	state = Boons.choose(_engine, state, "")
	var first_rooms: Dictionary = {}
	for key: String in state["rooms"]:
		var room: Dictionary = state["rooms"][key]
		if room.get("section_index") == FIRST_SECTION: first_rooms[key] = room
	_walk(state, [], [], [])
	if _failed: return
	var fights: int = 0
	for key: String in first_rooms:
		var room: Dictionary = first_rooms[key]
		if room["type"] == "start": continue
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
		_fail("No first-section route offered three card rewards")
		return
	var file := FileAccess.open(args[1], FileAccess.WRITE)
	if file == null:
		_fail("Could not write " + args[1])
		return
	file.store_string(JSON.stringify({"recipes": recipes, "layout_revision": revision,
		"map": {"section": state["map_sections"][FIRST_SECTION], "rooms": first_rooms},
		"first_section": _rooms, "opening_boons": opening, "path": _fixed_path}, "\t") + "\n")
	file.close()
	print("DAILY FIXTURE: profile=%s level=%s ranks=%s code=%s rooms=%d encounters=%d opening_boons=%d reward_offers=%d" % [
		args[0], profile["level"], JSON.stringify(profile["skill_ranks"]), SeedCode.from_state(state),
		first_rooms.size(), fights, opening.size(), _fixed_path["rewards"].size()])
	quit(0)

func _captures_route(_path: Array, offers: Array, _events: Array) -> bool:
	return _fixed_path.is_empty() and offers.size() >= FIRST_REWARDS

func _recipes_for_epoch(data: Dictionary) -> Array:
	var types: Dictionary = {}
	for group: String in ["gifts", "pressures"]:
		for twist: Dictionary in data[group]:
			types[twist["id"]] = twist["modifier"]["type"]
	var epoch: int = Daily.date_timestamp(data["epoch"])
	var previous_decks: Array = []
	var previous_twists: Array = []
	var result: Array = []
	print("Date | Seed code | Deck | Path | Gift | Pressure 1 | Pressure 2")
	print("--- | --- | --- | --- | --- | --- | ---")
	for offset: int in range(RECIPE_COUNT):
		var date: String = Time.get_date_string_from_unix_time(epoch + offset * Daily.DAY_SECONDS)
		var recipe: Dictionary = Daily.recipe(date)
		var twists: Array = [recipe["gift"], recipe["pressures"][0], recipe["pressures"][1]]
		var seen: Dictionary = {}
		for id: String in twists:
			if id in previous_twists or seen.has(types[id]):
				_fail("Repeated twist or modifier type on " + date)
				return []
			seen[types[id]] = true
		if recipe["deck"] in previous_decks:
			_fail("Repeated deck within two days on " + date)
			return []
		previous_decks.push_front(recipe["deck"])
		if previous_decks.size() > 2: previous_decks.pop_back()
		previous_twists = twists
		recipe["seed_code"] = SeedCode.encode(recipe["seed"])
		result.append(recipe)
		print("%s | %s | %s | %s | %s | %s | %s" % [
			date, recipe["seed_code"], recipe["deck"], recipe["path"], twists[0], twists[1], twists[2]])
	if not Daily.recipe("2026-11-30").is_empty() or not Daily.recipe("2027-02-29").is_empty():
		_fail("Accepted a pre-epoch or invalid date")
		return []
	print("DAILY RECIPE CONSTRAINTS: PASS (60 dates; no deck within two days, prior-day twist, or duplicate modifier type)")
	return result
