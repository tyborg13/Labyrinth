extends RefCounted
## The displayed board keeps announced creature footprints. Pass supplies
## battlefield beat geometry and hero contacts from its existing simulation.
## Sequential anchor and death receipts remain available to plates.

const Repeats = preload("res://scripts/pass_forecast_repeats.gd")
const Areas = preload("res://scripts/boss_area_rules.gd")
const HIT_PHASE: String = "pass_forecast_red_hits"
const RULE_KEY: String = "battlefield_rule"
const FOE_SURFACE_KEY: String = "foe_surface"
const FLOOR_KEY: String = "floor_threats"
const BATTLEFIELD_HERO_TILE: String = "battlefield_hero_tile"
const BATTLEFIELD_BEAT_FIRED: String = "battlefield_beat_fired"
const BEAT_RECEIPT: String = "_pass_forecast_red_beat_tiles"
const CONTACT_SOURCES: String = "hero_red_contact_sources"
const BEAT_CONTACT: String = "battlefield_beat"

# Keep only the first activation's anchor. Even an identical later cast can
# have a different anchor, for example if another foe moved the caster.
static func note(engine: RefCounted, cursor: Dictionary, enemy: Dictionary, after: Dictionary) -> void:
	if not bool(cursor.get("losses_only", false)): return
	var id: int = int(enemy["id"])
	if int((cursor.get("enemy_activations", {}) as Dictionary).get(id, 0)) != 1: return
	var started: int = Time.get_ticks_usec() if engine._runtime_performance_instrumentation_enabled else 0
	var key: String = "enemy_%d" % id
	var records: Dictionary = after.get(Areas.FORECAST_RECEIPT, {})
	var stamp: Dictionary = records.get(key, {})
	if not stamp.is_empty() and stamp["signature"] == Areas.forecast_signature(enemy.get("intent", {})):
		var announced: Dictionary = cursor.get("red_announced_areas", {})
		announced[key] = stamp
		cursor["red_announced_areas"] = announced
	var index: int = engine._enemy_index_for_id(after, id)
	var alive: bool = index >= 0 and int(((after.get("enemies", []) as Array)[index] as Dictionary).get("hp", 0)) > 0
	if not alive and not (cursor.get("enemy_hits", {}) as Dictionary).has(id):
		var died: Dictionary = cursor.get("red_died_first", {})
		died[id] = true
		cursor["red_died_first"] = died
	engine._record_runtime_performance_phase("pass_forecast_red_tiles", started)

# A foe visible at the forecast's start that never got to act and is gone by the
# hero's next turn died first as well (killed before its own turn came).
static func result_fields(engine: RefCounted, cursor: Dictionary) -> Dictionary:
	var died: Dictionary = (cursor.get("red_died_first", {}) as Dictionary).duplicate()
	var state: Dictionary = cursor.get("state", {})
	var activations: Dictionary = cursor.get("enemy_activations", {})
	if bool(cursor.get("losses_only", false)) and bool(cursor.get("complete", false)) and not state.is_empty():
		for id: int in cursor.get("initially_visible_enemy_ids", {}):
			if activations.has(id): continue
			var index: int = engine._enemy_index_for_id(state, id)
			if index < 0 or int(((state.get("enemies", []) as Array)[index] as Dictionary).get("hp", 0)) <= 0: died[id] = true
	return {"red_died_first": died, "red_relative_areas": cursor.get("red_announced_areas", {}),
		"red_beat_tiles": state.get(BEAT_RECEIPT, {}),
		"red_turn_start_surfaces": cursor.get("red_turn_start_surfaces", []),
		BATTLEFIELD_BEAT_FIRED: state.get(BATTLEFIELD_BEAT_FIRED, [])}

# --- atk-11: what strikes the hero's tile itself -----------------------------------

# Private forecast marker for the shared attack resolver's Chain receipts.
const FORECAST_MARKER: String = "_pass_forecast_marked"

static func schedule(engine: RefCounted, source: Dictionary, accepted: Callable = Callable()) -> Dictionary:
	var started: int = Time.get_ticks_usec() if engine._runtime_performance_instrumentation_enabled else 0
	var marked: Dictionary = source.duplicate(false)
	marked[FORECAST_MARKER] = true
	marked[Areas.FORECAST_RECEIPT] = source.get(Areas.FORECAST_RECEIPT, {}).duplicate(true)
	preload("res://scripts/pass_forecast_statuses.gd").begin(marked)
	engine._record_runtime_performance_phase(HIT_PHASE, started)
	if not accepted.is_valid(): accepted = preload("res://scripts/battlefield_rules/committed.gd").callback(engine)
	return engine.finish_player_activation(marked, preload("res://scripts/pass_forecast_statuses.gd").callback(engine, accepted))

static func hurt(before: Array, after: Array) -> bool:
	return after[0] < before[0] or after[1] < before[1] or after[2] < before[2] or after[3] > before[3] or after[4] < before[4]

static func note_beat(engine: RefCounted, before: Dictionary, after: Dictionary, projection: Dictionary) -> void:
	if not before.has(FORECAST_MARKER): return
	var started: int = Time.get_ticks_usec() if engine._runtime_performance_instrumentation_enabled else 0
	var instance: Dictionary = before["battlefield_rule"]
	var affected: Dictionary = {}
	# The committed resolver's projection already samples Geometry.affected_tiles
	# at the beat. Gust instead uses the starting tiles of moved or blocked units.
	if instance["rule"] == "gust":
		var gust_actors: Dictionary = {}
		for move: Dictionary in projection["moves"]: gust_actors[move["actor_key"]] = true
		for collision: Dictionary in projection["collision_markers"]: gust_actors[collision["actor_key"]] = true
		var disclosed: Variant = before.get("_pass_forecast_disclosed_actors")
		for actor: Dictionary in engine._surface_actor_records(before):
			var key: String = actor["key"]
			if not gust_actors.has(key): continue
			if actor["kind"] == "enemy" and disclosed is Dictionary and not disclosed.has(key): continue
			affected[actor["unit"]["pos"]] = true
	else:
		var group: String = {"wildfire": "catch", "frostbite": "freeze", "lightning_storm": "strike", "upheaval": "rise"}.get(instance["rule"], "")
		for tile: Vector2i in projection["tiles"].get(group, []): affected[tile] = true
	var beats: Array = after.get_or_add(BATTLEFIELD_BEAT_FIRED, [])
	beats.append({"rule": instance["rule"], "source": instance["source"], "tiles": affected.keys(),
		"hero_tile": before["player"]["pos"]})
	if hurt(Repeats.hero_mark(before), Repeats.hero_mark(after)):
		var tiles: Dictionary = after.get(BEAT_RECEIPT, {})
		tiles[before["player"]["pos"]] = true
		after[BEAT_RECEIPT] = tiles
	engine._record_runtime_performance_phase(HIT_PHASE, started)

# The contact boundary excludes draw/Fatigue, status ticks and Meteorfall. Keep
# every contact in a Freeze-extended span, rather than overwriting an earlier hit.
static func before_turn_start_contact(engine: RefCounted, state: Dictionary) -> Dictionary:
	var started: int = Time.get_ticks_usec() if engine._runtime_performance_instrumentation_enabled else 0
	var tile: Vector2i = (state.get("player", {}) as Dictionary).get("pos", Vector2i(-1, -1))
	var result: Dictionary = {"tile": tile, "mark": Repeats.hero_mark(state), "entry": engine.BoardSurfaceRules.surface_at(state, tile).duplicate(true)}
	engine._record_runtime_performance_phase(HIT_PHASE, started)
	return result

static func note_turn_start_surface(engine: RefCounted, cursor: Dictionary, contact: Dictionary, after: Dictionary) -> void:
	var started: int = Time.get_ticks_usec() if engine._runtime_performance_instrumentation_enabled else 0
	var entry: Dictionary = contact["entry"]
	if not str(entry.get("elemental", "")).is_empty() and hurt(contact["mark"], Repeats.hero_mark(after)):
		var contacts: Array = cursor.get("red_turn_start_surfaces", [])
		contacts.append({"tile": contact["tile"], "elemental": str(entry["elemental"]), "source": entry.get("elemental_source", {})})
		cursor["red_turn_start_surfaces"] = contacts
	engine._record_runtime_performance_phase(HIT_PHASE, started)

# Walking onto fire is a separate cost, outside this contact receipt. At turn
# start, a foe's ground still belongs to that foe even if it was laid earlier.
static func hero_owners(engine: RefCounted, source: Dictionary, phase_result: Dictionary) -> Dictionary:
	var started: int = Time.get_ticks_usec() if engine._runtime_performance_instrumentation_enabled else 0
	var owners: Dictionary = {}
	for surface: Dictionary in phase_result.get("red_turn_start_surfaces", []):
		var laid: Dictionary = surface["source"]
		if str(laid.get("source_kind", "")) != RULE_KEY and str(laid.get("actor_kind", "")) == "enemy" and int(laid.get("actor_id", -1)) >= 0:
			var key: String = "enemy_%d" % int(laid["actor_id"])
			if source.has("_pass_forecast_disclosed_actors") and not source["_pass_forecast_disclosed_actors"].has(key): continue
			owners[key] = true
	engine._record_runtime_performance_phase(HIT_PHASE, started)
	return owners


# Summary view, keyed like the rest badges ("enemy_<id>").
static func summary_fields(phase_result: Dictionary) -> Dictionary:
	var died: Dictionary = {}
	for id: int in phase_result.get("red_died_first", {}):
		died["enemy_%d" % id] = true
	return {"died_first_keys": died, "relative_red_areas": phase_result.get("red_relative_areas", {}),
		BATTLEFIELD_BEAT_FIRED: phase_result.get(BATTLEFIELD_BEAT_FIRED, [])}

# The full forecast records turn-start contacts separately from attack red.
static func hero_fields(engine: RefCounted, source: Dictionary, phase_result: Dictionary) -> Dictionary:
	var contacts: Dictionary = {}
	var sources: Dictionary = {}
	for tile: Vector2i in phase_result.get("red_beat_tiles", {}):
		contacts[tile] = {RULE_KEY: true}
		sources[tile] = {RULE_KEY: {BEAT_CONTACT: true}}
	for surface: Dictionary in phase_result.get("red_turn_start_surfaces", []):
		var laid: Dictionary = surface["source"]
		var id: int = int(laid.get("actor_id", -1))
		var key: String
		if str(laid.get("source_kind", "")) == RULE_KEY:
			key = RULE_KEY
		elif str(laid.get("actor_kind", "")) == "enemy":
			var index: int = engine._enemy_index_for_id(source, id)
			var enemies: Array = source.get("enemies", [])
			var actor_key: String = "enemy_%d" % id
			var known: Variant = source.get("_pass_forecast_disclosed_actors")
			var visible: bool = known.has(actor_key) if known is Dictionary else index >= 0 and engine.is_enemy_visible_to_player(source, enemies[index])
			key = actor_key if visible else FOE_SURFACE_KEY
		else:
			continue
		var owners: Dictionary = contacts.get_or_add(surface["tile"], {})
		owners[key] = true
		var tile_sources: Dictionary = sources.get_or_add(surface["tile"], {})
		var owner_sources: Dictionary = tile_sources.get_or_add(key, {})
		owner_sources[surface["elemental"]] = true
	return {"hero_red_owners": hero_owners(engine, source, phase_result), "hero_red_contacts": contacts,
		CONTACT_SOURCES: sources, BATTLEFIELD_HERO_TILE: source.get("player", {}).get("pos", Vector2i(-1, -1))}

static func rule_contacts(contacts: Dictionary) -> Dictionary:
	var tiles: Dictionary = {}
	for tile: Vector2i in contacts:
		if contacts[tile].has(RULE_KEY): tiles[tile] = true
	return tiles

static func floor_override(rest: Dictionary, release_rest: Dictionary, marks: Dictionary, rule_marks: Variant = null) -> Variant:
	var first: Array = rest.get(FLOOR_KEY, rest.get("threats", []))
	var hero: Vector2i = rest.get("hero_tile", Vector2i(-1, -1))
	var contacts: Dictionary = marks.get("hero_red_contacts", {}).get(hero, {})
	var rule_projection: Dictionary = marks if rule_marks == null else rule_marks
	var rule_tiles: Dictionary = rule_contacts(rule_projection.get("hero_red_contacts", {}))
	var supplement: Array[Dictionary]
	for key: String in contacts:
		if key != RULE_KEY: supplement.append({"key": key, "tiles": [hero], "hero_hit": true, "rule_outline": false})
	if not rule_tiles.is_empty():
		supplement.append({"key": RULE_KEY, "tiles": rule_tiles.keys(), "hero_hit": true, "rule_outline": true})
	if supplement.is_empty():
		return null if first == release_rest.get("threats", []) else first
	var floor: Array = first.duplicate()
	floor.append_array(supplement)
	return floor

static func floor_rows(presentation: Dictionary) -> Array:
	var rest: Dictionary = presentation.get("threats_at_rest", {})
	return presentation.get(FLOOR_KEY, rest.get("threats", []))

# The shown surface has already changed while its Pass summary is pending.
# Rubble and elemental ground can share a tile. Keep any untouched cause.
static func floor_contacts_changed(presentation: Dictionary, next_contacts: Dictionary, hero: Vector2i, additions_only: bool = false) -> bool:
	var current: Dictionary = {}
	var current_rule: Dictionary = {}
	for row: Dictionary in floor_rows(presentation):
		if not row.get("hero_hit", false): continue
		if row["key"] == RULE_KEY:
			for tile: Vector2i in row["tiles"]: current_rule[tile] = true
		elif (row["tiles"] as Array).has(hero):
			current[row["key"]] = true
	var next: Dictionary = next_contacts.get(hero, {}).duplicate()
	next.erase(RULE_KEY)
	var next_rule: Dictionary = rule_contacts(next_contacts)
	if additions_only:
		for key: String in next:
			if not current.has(key): return true
		for tile: Vector2i in next_rule:
			if not current_rule.has(tile): return true
		return false
	return current != next or current_rule != next_rule


static func adjust_from_summary(rest: Dictionary, summary: Dictionary) -> Dictionary:
	var died_first: Dictionary = summary.get("died_first_keys", {})
	var relative_areas: Dictionary = summary.get("relative_red_areas", {})
	if died_first.is_empty() and relative_areas.is_empty(): return rest
	var threats: Array[Dictionary]
	for threat: Dictionary in rest.get("threats", []):
		var key: String = str(threat.get("key", ""))
		if not bool(threat.get("area_announced", threat.get("area_fixed", false))) and died_first.has(key): continue
		var resolved: Dictionary = relative_areas.get(key, {})
		var signature: Array = threat.get("area_signature", [])
		if not signature.is_empty() and resolved.get("signature", []) == signature:
			threat = threat.duplicate(false)
			threat["tiles"] = (resolved["tiles"] as Array).duplicate()
			threat["area_forecast_anchor"] = resolved["anchor"]
		threats.append(threat)
	var result: Dictionary = rest.duplicate(false)
	result["threats"] = threats
	return result
