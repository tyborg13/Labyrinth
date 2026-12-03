extends RefCounted
class_name DialogueEngine

const GameData = preload("res://scripts/game_data.gd")
const ProgressionStore = preload("res://scripts/progression_store.gd")
const OpeningBoons = preload("res://scripts/opening_boon_rules.gd")

const Facts = preload("res://scripts/npc_line_facts.gd")
const Table = preload("res://scripts/npc_line_table.gd")
const Memory = preload("res://scripts/npc_line_memory.gd")
const MOMENTS := {"emaciated_man": "entrance_greeting", "scavenger": "shop_greeting", "graftwright": "greeting"}

func build_room_dialogue(room: Dictionary, run_state: Dictionary, progression: Dictionary, presentation: String = "",
		resume_entry: String = "") -> Dictionary:
	for npc: Variant in room.get("npcs", []):
		if not npc is Dictionary: continue
		var npc_id: String = str(npc.get("id", ""))
		if npc_id not in ["emaciated_man", "scavenger"]: continue
		var pick: Dictionary = greeting(npc_id, run_state, progression, presentation, false, resume_entry)
		if not pick.is_empty(): return _room_script(room, npc, pick)
	return {}

static func greeting(npc: String, state: Dictionary, profile: Dictionary, presentation: String = "", shop_panel: bool = false,
		resume_entry: String = "") -> Dictionary:
	var facts: Dictionary = Facts.collect(npc, profile, state, shop_panel)
	var memory: Dictionary = Memory.for_npc(profile, npc)
	var pinned: String = resume_entry
	if pinned.is_empty() and not presentation.is_empty() and memory.get("presentation") == presentation:
		pinned = str(memory.get("presented_id", ""))
	return Table.pick(Table.entries(), npc, MOMENTS[npc], facts, Facts.tokens(npc, facts, profile, state), memory, int(profile.get("run_counter", 0)), pinned)

static func _room_script(room: Dictionary, npc: Dictionary, pick: Dictionary) -> Dictionary:
	var npc_id: String = npc["id"]
	var npc_def: Dictionary = GameData.npc_def(npc_id)
	var speaker: String = str(npc_def.get("name", npc.get("name", npc_id)))
	var coord: Vector2i = room.get("coord", Vector2i.ZERO)
	var room_id: String = "room_%d_%d_%s" % [coord.x, coord.y, npc_id]
	# The ordinary room greeting keeps its released ID when fallback copy
	# rotates. Continue keeps the exact authored entry in its presentation.
	var id: String = room_id if int(pick["priority"]) == 0 else "%s_%s" % [room_id, pick["id"]]
	match str(pick["id"]):
		"em_awakening": id = "emaciated_awakening"
		"em_umbra_warning": id = room_id + "_umbra_warning"
		"em_first_meeting": id = "emaciated_first_meeting"
		"em_return", "scavenger_default": id = room_id
	var lines: Array = pick["lines"].duplicate(true)
	for line: Dictionary in lines: line["speaker"] = speaker
	var dialogue: Dictionary = {
		"id": id, "npc_id": npc_id, "speaker": speaker,
		"accent": str(npc_def.get("accent", npc.get("accent", "#b8aa90"))),
		"lines": lines, "npc_line_pick": pick
	}
	for effect: String in pick["effects"]:
		if Table.EFFECT_MARKERS.has(effect): dialogue[Table.EFFECT_MARKERS[effect]] = true
	return dialogue

# Offers remain available while the player is at the entrance. Costs and disabled
# reasons use the same profile wallet as the actual transaction.
func emaciated_service_dialogue(progression: Dictionary, notice: String = "") -> Dictionary:
	var shards: int = ProgressionStore.moltshard_count(progression)
	var cost: int = ProgressionStore.next_level_cost(progression)
	var maximum: bool = ProgressionStore.is_max_level(progression)
	var summary: String = "%d %s · %d Embers · Level %d" % [shards, "Moltshard" if shards == 1 else "Moltshards", int(progression.get("embers", 0)), int(progression.get("level", 1))]
	var speech: String = "Awaken Power"
	if not notice.is_empty(): speech = notice
	return {"id":"emaciated_services", "npc_id":"emaciated_man", "speaker":"Emaciated Man", "accent":"#b8aa90", "lines":[{
		"speaker":"Emaciated Man", "service":true, "text":"%s\n%s" % [speech, summary],
		"options":[
			{"label":"Trade 1 Moltshard → %d Embers" % ProgressionStore.MOLT_EXCHANGE_EMBERS, "action":"exchange_moltshard", "disabled":shards < 1, "tooltip":"Exchange one Moltshard for %d Embers." % ProgressionStore.MOLT_EXCHANGE_EMBERS if shards > 0 else "You need 1 Moltshard. The first dragon defeated each run grants one."},
			{"label":"Maximum Level" if maximum else "Level Up · %d Embers" % cost, "action":"emaciated_level_up", "disabled":not ProgressionStore.can_level_up(progression), "tooltip":"Maximum level reached." if maximum else "Spend %d Embers to gain a level and a skill point." % cost},
			{"label":"Leave", "action":"close"}
		]
	}]}

func boon_dialogue(kind: String) -> Dictionary:
	var npc: Dictionary = GameData.npc_def("emaciated_man")
	var speaker: String = str(npc.get("name", "Emaciated Man"))
	return {"id": "opening_boon_" + kind, "npc_id": "emaciated_man", "speaker": speaker,
		"accent": npc.get("accent", ""), "lines": [{"speaker": speaker, "text": OpeningBoons.definitions()["dialogue"][kind]}]}

func heirloom_dialogue(state: Dictionary) -> Dictionary:
	var ending: Dictionary = state.get(OpeningBoons.HEIRLOOM_END_KEY, {})
	if ending.has("item"): return boon_dialogue("heirloom_confirmation")
	return boon_dialogue("heirloom_prompt")
