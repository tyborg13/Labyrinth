extends RefCounted

const SeedCode = preload("res://scripts/seed_code.gd")
const Build = preload("res://scripts/build_info.gd")
const Skills = preload("res://scripts/skill_tree_library.gd")
const DATA_PATH: String = "res://data/daily_descent.json"
const DATE_KEY: String = "daily_date"
const PRACTICE_KEY: String = "daily_practice"
const TWISTS_KEY: String = "daily_twists"
const PATH_KEY: String = "daily_path"
const ATTEMPTS_KEY: String = "daily_descents"
const BOARD_KEY: String = "daily_board"
const MENU_REQUEST: StringName = &"labyrinth_start_daily"
const ATTEMPT_LIMIT: int = 60
const DAY_SECONDS: int = 86400
const MONTH_LENGTHS := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

# Tools can supply the same clock used by the game's single start entry point.
static var utc_date_override: Callable
static var utc_time_override: Callable
static var _data: Dictionary = {}
static var _twists: Dictionary = {}
static var _recipes: Dictionary = {}
static var _last_recipe_day: int

static func today_utc() -> String:
	return str(sample()["date"])

static func now_utc() -> int:
	return int(sample()["timestamp"])

static func sample() -> Dictionary:
	var service := steam_service()
	var active: bool = service != null and bool(service.is_steam_active())
	var server_time: int = int(service.steam_server_time()) if active else 0
	var timestamp: int = server_time if server_time > 0 else _local_utc()
	if utc_date_override.is_valid():
		var test_date: int = date_timestamp(str(utc_date_override.call()))
		if test_date >= 0: timestamp = test_date + posmod(timestamp, DAY_SECONDS)
	return {"timestamp": timestamp, "date": Time.get_date_string_from_unix_time(timestamp),
		"account": str(service.steam_id()) if active else "",
		"can_score": server_time > 0 and bool(service.uses_steam_account_dir())}

static func _local_utc() -> int:
	return int(utc_time_override.call()) if utc_time_override.is_valid() else int(Time.get_unix_time_from_system())

static func steam_service() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("SteamService") if tree != null else null

static func active_steam() -> Object:
	if steam_active() and Engine.has_singleton("Steam"):
		return Engine.get_singleton("Steam")
	return null

static func steam_active() -> bool:
	var service := steam_service()
	return service != null and bool(service.is_steam_active())

static func board_name(date: String, dev: bool = Build.label_text() == "DEV BUILD") -> String:
	return ("dev_daily_" if dev else "daily_") + date.replace("-", "")

static func receipt_board(date: String, attempt: Dictionary) -> String:
	return str(attempt.get("board", board_name(date, false)))

static func twist_text(id: String) -> String:
	_load_data()
	return str(_twists[id]["text"])

static func deck_index(day: Dictionary) -> int:
	_load_data()
	for index: int in range(_data["decks"].size()):
		if _data["decks"][index]["deck"] == day.get("deck"): return index
	return -1

static func _load_data() -> void:
	if not _data.is_empty(): return
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	_last_recipe_day = date_timestamp(str(_data["epoch"])) - DAY_SECONDS
	for group: String in ["gifts", "pressures"]:
		for twist: Dictionary in _data[group]:
			_twists[twist["id"]] = twist

static func date_timestamp(date: String) -> int:
	if date.length() != 10 or date[4] != "-" or date[7] != "-": return -1
	var digits: String = date.replace("-", "")
	if digits.length() != 8 or not digits.is_valid_int() or digits[0] in ["+", "-"]: return -1
	var year: int = int(date.substr(0, 4))
	var month: int = int(date.substr(5, 2))
	var day: int = int(date.substr(8, 2))
	if year < 1970 or month < 1 or month > 12 or day < 1: return -1
	var days_in_month: int = MONTH_LENGTHS[month - 1]
	if month == 2 and year % 4 == 0 and (year % 100 != 0 or year % 400 == 0):
		days_in_month += 1
	if day > days_in_month: return -1
	return Time.get_unix_time_from_datetime_string(date + "T00:00:00")

static func recipe(date: String) -> Dictionary:
	_load_data()
	var timestamp: int = date_timestamp(date)
	if timestamp < date_timestamp(str(_data["epoch"])): return {}
	while _last_recipe_day < timestamp:
		var next_day: int = _last_recipe_day + DAY_SECONDS
		var next_date: String = Time.get_date_string_from_unix_time(next_day)
		var previous: Dictionary = _recipes.get(Time.get_date_string_from_unix_time(next_day - DAY_SECONDS), {})
		var earlier: Dictionary = _recipes.get(Time.get_date_string_from_unix_time(next_day - 2 * DAY_SECONDS), {})
		_recipes[next_date] = _recipe_for_day(next_date, previous, earlier)
		_last_recipe_day = next_day
	return _recipes[date].duplicate(true)

static func _recipe_for_day(date: String, previous: Dictionary, earlier: Dictionary) -> Dictionary:
	var hash_bytes: PackedByteArray = ("%s:%s" % [_data["hash_salt"], date]).sha256_buffer()
	var seed: int = 0
	for index: int in range(5):
		seed = (seed << 8) | hash_bytes[index]
	var decks: Array = _data["decks"].filter(func(row: Dictionary) -> bool:
		return row["deck"] != previous.get("deck") and row["deck"] != earlier.get("deck"))
	var deck: Dictionary = decks[_u16(hash_bytes, 5) % decks.size()]
	var gifts: Array = _data["gifts"].filter(func(row: Dictionary) -> bool:
		return row["id"] != previous.get("gift"))
	var gift: Dictionary = gifts[_u16(hash_bytes, 7) % gifts.size()]
	var pressures: Array = _data["pressures"].filter(func(row: Dictionary) -> bool:
		return not row["id"] in previous.get("pressures", []) and row["modifier"]["type"] != gift["modifier"]["type"])
	var first: Dictionary = pressures[_u16(hash_bytes, 9) % pressures.size()]
	pressures = pressures.filter(func(row: Dictionary) -> bool:
		return row["modifier"]["type"] != first["modifier"]["type"])
	var second: Dictionary = pressures[_u16(hash_bytes, 11) % pressures.size()]
	var ordered: Array[String]
	for row: Dictionary in _data["pressures"]:
		if row["id"] in [first["id"], second["id"]]: ordered.append(row["id"])
	return {DATE_KEY: date, "seed": seed & SeedCode.MAX_SEED, "deck": deck["deck"],
		"path": deck["path"], "gift": gift["id"], "pressures": ordered}

static func _u16(bytes: PackedByteArray, offset: int) -> int:
	return (int(bytes[offset]) << 8) | int(bytes[offset + 1])

static func run_fields(day: Dictionary, practice: bool) -> Dictionary:
	var twists: Array[String]
	twists.append(str(day["gift"]))
	twists.append_array(day["pressures"])
	return {DATE_KEY: day[DATE_KEY], PRACTICE_KEY: practice, PATH_KEY: day["path"], TWISTS_KEY: twists}

static func active(state: Dictionary) -> bool:
	return not str(state.get(DATE_KEY, "")).is_empty()

static func modifier(state: Dictionary, type: String, enemy_class: String) -> Dictionary:
	_load_data()
	for id: String in state.get(TWISTS_KEY, []):
		var rule: Dictionary = _twists.get(id, {}).get("modifier", {})
		if rule.get("type") == type and (enemy_class.is_empty() or rule.get("class") == enemy_class):
			return rule
	return {}

static func level(state: Dictionary, profile: Dictionary) -> int:
	if not active(state): return int(profile.get("level", 1))
	_load_data()
	return int(_data["loadout"]["level"])

static func effective_progression(state: Dictionary, profile: Dictionary) -> Dictionary:
	if not active(state): return profile
	var result: Dictionary = profile.duplicate()
	result["skill_ranks"] = loadout_ranks(state)
	result["level"] = level(state, profile)
	return result

static func loadout_ranks(state: Dictionary) -> Dictionary:
	_load_data()
	var loadout: Dictionary = _data["loadout"]
	var ranks: Dictionary = {"reavers_edge": int(loadout["reavers_edge"])}
	var definitions: Dictionary = Skills.definitions()
	for id: String in definitions:
		var skill: Dictionary = definitions[id]
		if skill["path"] != state.get(PATH_KEY): continue
		var kind: String = "path_" + str(skill["kind"])
		if loadout.has(kind): ranks[id] = int(loadout[kind])
	return ranks

static func start_attempt(profile: Dictionary, date: String, board: String = "") -> bool:
	var attempts: Dictionary = profile.get(ATTEMPTS_KEY, {}).duplicate()
	if attempts.has(date): return false
	attempts[date] = {"status": "started", "score": 0, "run_seconds": 0, "outcome": "", "uploaded": false,
		"board": board_name(date) if board.is_empty() else board}
	var bounded: Dictionary = bounded_attempts(attempts)
	# A date older than the kept window would be pruned at once and could be scored again: practice only.
	if not bounded.has(date): return false
	profile[ATTEMPTS_KEY] = bounded
	return true

static func end_attempt(profile: Dictionary, state: Dictionary, outcome: String, score: int, seconds: int) -> void:
	if not active(state) or bool(state.get(PRACTICE_KEY, false)): return
	var date: String = state[DATE_KEY]
	var attempts: Dictionary = profile.get(ATTEMPTS_KEY, {}).duplicate()
	var prior: Dictionary = attempts.get(date, {})
	if prior.get("status") == "ended": return
	var run_board: String = str(state.get(BOARD_KEY, ""))
	if not prior.is_empty() and not run_board.is_empty() and receipt_board(date, prior) != run_board: return
	var entry: Dictionary = {"status": "ended", "score": score, "run_seconds": seconds, "outcome": outcome, "uploaded": false}
	var board: String = run_board if prior.is_empty() else str(prior.get("board", ""))
	if not board.is_empty(): entry["board"] = board
	attempts[date] = entry
	profile[ATTEMPTS_KEY] = bounded_attempts(attempts)

static func record_board_result(profile: Dictionary, date: String, board: String, row: Dictionary) -> bool:
	var attempts: Dictionary = profile.get(ATTEMPTS_KEY, {}).duplicate()
	var prior: Dictionary = attempts.get(date, {})
	if not prior.is_empty() and (prior.get("status") != "started" or receipt_board(date, prior) != board):
		return false
	attempts[date] = {"status": "ended", "outcome": "board", "score": int(row["score"]),
		"run_seconds": int(row["seconds"]), "uploaded": true, "board": board}
	var bounded: Dictionary = bounded_attempts(attempts)
	if not bounded.has(date): return false
	profile[ATTEMPTS_KEY] = bounded
	return true

static func merge_attempts(target: Dictionary, source: Dictionary) -> void:
	if not source.has(ATTEMPTS_KEY): return
	var incoming: Variant = source[ATTEMPTS_KEY]
	if not incoming is Dictionary: return
	var current: Variant = target.get(ATTEMPTS_KEY, {})
	var attempts: Dictionary = current.duplicate() if current is Dictionary else {}
	for date: String in incoming:
		var entry: Variant = attempts.get(date)
		var other: Variant = incoming[date]
		if not other is Dictionary: continue
		if not entry is Dictionary:
			attempts[date] = other
		elif receipt_board(date, entry) == receipt_board(date, other):
			if entry.get("status") == "started":
				attempts[date] = other
			elif other.get("outcome") != "board" and bool(other.get("uploaded", false)):
				if int(entry.get("score", 0)) == int(other.get("score", 0)) and int(entry.get("run_seconds", 0)) == int(other.get("run_seconds", 0)):
					var merged: Dictionary = entry.duplicate()
					merged["uploaded"] = true
					attempts[date] = merged
	target[ATTEMPTS_KEY] = bounded_attempts(attempts)

static func bounded_attempts(attempts: Dictionary) -> Dictionary:
	var dates: Array = attempts.keys()
	dates.sort()
	var result: Dictionary = {}
	for index: int in range(dates.size() - 1, -1, -1):
		var date: String = dates[index]
		var entry: Variant = attempts[date]
		if date_timestamp(date) < 0 or not entry is Dictionary or entry.get("status") not in ["started", "ended"]: continue
		result[date] = {"status": str(entry["status"]), "score": int(entry.get("score", 0)),
			"run_seconds": int(entry.get("run_seconds", 0)), "outcome": str(entry.get("outcome", "")),
			"uploaded": entry["status"] == "ended" and bool(entry.get("uploaded", false))}
		var board: String = str(entry.get("board", ""))
		if not board.is_empty(): result[date]["board"] = board
		if result.size() == ATTEMPT_LIMIT: break
	return result
