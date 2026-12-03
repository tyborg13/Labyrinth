extends RefCounted
## Sparse profile data. The durable profile owns dialogue receipts even when
## Continue loads an older checkpoint from the same descent.

const Table = preload("res://scripts/npc_line_table.gd")

const KEY: String = "npc_line_memory"
const RECENT_LIMIT: int = 3

static func for_npc(profile: Dictionary, npc: String) -> Dictionary:
	var memory: Variant = profile.get(KEY)
	var entry: Variant = memory.get(npc) if memory is Dictionary else null
	return entry if entry is Dictionary else {}

static func normalized(value: Variant, run_counter: int) -> Dictionary:
	var result: Dictionary = {}
	if not value is Dictionary or value.is_empty(): return result
	var catalog: Dictionary = {}
	for entry: Dictionary in Table.entries(): catalog[entry["id"]] = entry
	for npc: Variant in value:
		var raw: Variant = value[npc]
		if not npc is String or not raw is Dictionary: continue
		var times: int = maxi(0, int(raw.get("times_met", 0)))
		var last_run: int = maxi(0, int(raw.get("last_met_run", 0)))
		var picked_runs: Dictionary = {}
		if raw.get("last_picked_runs") is Dictionary:
			for id: Variant in raw["last_picked_runs"]:
				if id is String and catalog.get(id, {}).get("npc") == npc and int(catalog[id]["cooldown_runs"]) > 0:
					picked_runs[id] = maxi(0, int(raw["last_picked_runs"][id]))
		var recent: Array = _ids(raw.get("recent", []), false)
		var once: Array = []
		for id: String in _ids(raw.get("seen_once", [])):
			if catalog.get(id, {}).get("npc") == npc: once.append(id)
		result[npc] = {
			"times_met": times, "last_met_run": last_run,
			"runs_since_met": maxi(0, run_counter - last_run) if times > 0 else 0,
			"last_met_level": maxi(1, int(raw.get("last_met_level", 1))),
			"met_this_run": maxi(0, int(raw.get("met_this_run", 0))),
			"seen_once": once,
			"recent": recent.slice(0, RECENT_LIMIT), "last_picked_runs": picked_runs,
			"presentation": str(raw.get("presentation", "")),
			"presented_id": str(raw.get("presented_id", ""))
		}
	return result

static func _ids(value: Variant, unique: bool = true) -> Array:
	var ids: Array = []
	if value is Array:
		for id: Variant in value:
			if id is String and not id.is_empty() and (not unique or not ids.has(id)): ids.append(id)
	return ids

static func shown_fields(profile: Dictionary, pick: Dictionary, run_counter: int, level: int, presentation: String, defer_once: bool = false) -> Dictionary:
	var all_memory: Dictionary = normalized(profile.get(KEY, {}), int(profile.get("run_counter", run_counter)))
	var memory: Dictionary = all_memory.get(pick["npc"], {})
	var id: String = pick["id"]
	var met: int = int(memory.get("met_this_run", 0)) if memory.get("last_met_run", -1) == run_counter else 0
	memory["times_met"] = int(memory.get("times_met", 0)) + 1
	memory["last_met_run"] = run_counter
	memory["runs_since_met"] = maxi(0, int(profile.get("run_counter", run_counter)) - run_counter)
	memory["met_this_run"] = met + 1
	memory["last_met_level"] = level
	if not presentation.is_empty():
		memory["presentation"] = presentation
		memory["presented_id"] = id
	var recent: Array = memory.get("recent", [])
	recent.push_front(id)
	memory["recent"] = recent.slice(0, RECENT_LIMIT)
	var picked_runs: Dictionary = memory.get("last_picked_runs", {})
	if int(pick.get("cooldown_runs", 0)) > 0: picked_runs[id] = run_counter
	memory["last_picked_runs"] = picked_runs
	if bool(pick["once"]) and not defer_once: _mark_seen(memory, id)
	all_memory[pick["npc"]] = memory
	return {KEY: all_memory}

static func _mark_seen(memory: Dictionary, id: String) -> void:
	var seen: Array = memory.get("seen_once", [])
	if not seen.has(id): seen.append(id)
	memory["seen_once"] = seen

static func merge(target: Dictionary, source: Dictionary) -> void:
	if not target.has(KEY) and not source.has(KEY): return
	var run_counter: int = int(target.get("run_counter", 0))
	var result: Dictionary = normalized(target.get(KEY, {}), run_counter)
	var source_memory: Dictionary = normalized(source.get(KEY, {}), run_counter)
	for npc: String in source_memory:
		var other: Dictionary = source_memory[npc]
		var current: Dictionary = result.get(npc, {})
		# The newer receipt owns recency/counters. Once and cooldown evidence is
		# monotonic, including when an older run snapshot is being reconciled.
		if int(other.get("times_met", 0)) > int(current.get("times_met", 0)):
			var previous: Dictionary = current
			current = other
			other = previous
		var seen: Array = current.get("seen_once", []).duplicate()
		for id: String in other.get("seen_once", []):
			if not seen.has(id): seen.append(id)
		current["seen_once"] = seen
		var picked_runs: Dictionary = current.get("last_picked_runs", {}).duplicate()
		var other_runs: Dictionary = other.get("last_picked_runs", {})
		for id: String in other_runs:
			picked_runs[id] = maxi(int(picked_runs.get(id, 0)), int(other_runs[id]))
		current["last_picked_runs"] = picked_runs
		result[npc] = current
	target[KEY] = normalized(result, run_counter)
