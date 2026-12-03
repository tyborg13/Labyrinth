extends RefCounted
## Shared contract with tools/npc_lines_check.py. A pick is a pure preview.
## Only the presentation adapter records a pick or acknowledges its effects.

const PATH: String = "res://data/npc_lines.json"
const EFFECT_MARKERS := {
	"mark_emaciated_awakening_seen": "marks_emaciated_awakening_seen",
	"mark_emaciated_first_meeting_seen": "marks_emaciated_first_meeting_seen",
	"mark_umbra_warning_seen": "marks_umbra_warning_seen"
}

static var _entries: Variant = null
static var _entries_mutex := Mutex.new()
static var _token_pattern: RegEx

static func entries() -> Array:
	_entries_mutex.lock()
	if _entries == null:
		var table: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if not table is Dictionary or table.get("version") != 1 or not table.get("entries") is Array:
			push_error("Invalid NPC line table: " + PATH)
			_entries = []
		else:
			_entries = table["entries"]
	var result: Array = _entries
	_entries_mutex.unlock()
	return result

static func pick(table: Array, npc: String, moment: String, facts: Dictionary, tokens: Dictionary, memory: Dictionary, run_counter: int, pinned_id: String = "") -> Dictionary:
	var preferred: Array[Dictionary]
	var repeats: Array[Dictionary]
	for entry: Dictionary in table:
		if entry["npc"] != npc or entry["moment"] != moment: continue
		var id: String = entry["id"]
		var pinned: bool = not pinned_id.is_empty() and id == pinned_id
		if not pinned and not _eligible(entry, facts, memory, run_counter): continue
		# A pin resumes the presented line even if the presentation itself
		# changed its once state, recency or meet-count predicate.
		var lines: Array = _resolved_lines(entry["lines"], tokens)
		if lines.size() != (entry["lines"] as Array).size(): continue
		var candidate: Dictionary = {"id": id, "npc": npc, "once": entry["once"], "effects": owned_effects(entry),
			"lines": lines, "priority": int(entry["priority"]), "weight": int(entry["weight"]),
			"cooldown_runs": int(entry["cooldown_runs"])}
		if pinned: return candidate
		if id in memory.get("recent", []): repeats.append(candidate)
		else: preferred.append(candidate)
	var eligible: Array[Dictionary] = repeats
	if not preferred.is_empty(): eligible = preferred
	if eligible.is_empty(): return {}
	var best: int = int(eligible.front()["priority"])
	for candidate: Dictionary in eligible: best = maxi(best, int(candidate["priority"]))
	var candidates: Array[Dictionary]
	for candidate: Dictionary in eligible:
		if int(candidate["priority"]) == best: candidates.append(candidate)
	var total: int = 0
	for candidate: Dictionary in candidates: total += int(candidate["weight"])
	var seed_text: String = "%d|%s|%s" % [run_counter, npc, moment]
	var roll: int = seed_text.sha256_text().substr(0, 12).hex_to_int() % total
	for candidate: Dictionary in candidates:
		roll -= int(candidate["weight"])
		if roll < 0: return candidate
	return {}

static func owned_effects(entry: Dictionary) -> Array:
	var effects: Array = []
	if entry.get("npc") != "emaciated_man" or (entry.get("lines", []) as Array).is_empty(): return effects
	for effect: String in entry.get("effects", []):
		if EFFECT_MARKERS.has(effect): effects.append(effect)
	return effects

static func _eligible(entry: Dictionary, facts: Dictionary, memory: Dictionary, run_counter: int) -> bool:
	var id: String = entry["id"]
	if bool(entry["once"]) and id in memory.get("seen_once", []): return false
	var picks: Dictionary = memory.get("last_picked_runs", {})
	if picks.has(id) and int(entry["cooldown_runs"]) > 0 and run_counter - int(picks[id]) <= int(entry["cooldown_runs"]):
		return false
	var conditions: Dictionary = entry["when"]
	for key: String in conditions:
		if not facts.has(key) or not _matches(facts[key], conditions[key]): return false
	return true

static func _matches(value: Variant, condition: Variant) -> bool:
	if not condition is Dictionary: return value == condition
	if condition.has("any"): return value in condition["any"]
	if condition.has("has"):
		if not value is Array: return false
		var needed: Variant = condition["has"]
		if not needed is Array: return needed in value
		for item: Variant in needed:
			if item not in value: return false
		return true
	if value is Array: value = value.size()
	if not (value is int or value is float): return false
	return (not condition.has("min") or value >= condition["min"]) and (not condition.has("max") or value <= condition["max"])

static func _resolved_lines(lines: Array, tokens: Dictionary) -> Array:
	if _token_pattern == null: _token_pattern = RegEx.create_from_string("\\{([^{}]+)\\}")
	var resolved: Array = []
	for line: Dictionary in lines:
		var copy: Dictionary = line.duplicate()
		for field: String in line:
			var source: String = line[field]
			var rendered: String = ""
			var start: int = 0
			for token: RegExMatch in _token_pattern.search_all(source):
				var value: String = str(tokens.get(token.get_string(1), ""))
				if value.strip_edges().is_empty(): return []
				rendered += source.substr(start, token.get_start() - start) + value
				start = token.get_end()
			copy[field] = rendered + source.substr(start)
		resolved.append(copy)
	return resolved

static func plain_text(lines: Array) -> String:
	var text := PackedStringArray()
	for line: Dictionary in lines: text.append(line["text"])
	return "\n".join(text)
