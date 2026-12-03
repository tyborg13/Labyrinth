extends SceneTree
## Scratch content is proof-only. No production rows or profile files are changed.

const Chronicle = preload("res://scripts/chronicle_rules.gd")
const Profile = preload("res://scripts/progression_store.gd")
const Facts = preload("res://scripts/npc_line_facts.gd")
const Table = preload("res://scripts/npc_line_table.gd")
const Memory = preload("res://scripts/npc_line_memory.gd")
const Score = preload("res://scripts/run_score_rules.gd")

const NPC: String = "emaciated_man"
const MOMENT: String = "entrance_greeting"
const FIXTURE_RUN: int = 2
const FIXTURE_SEED: int = 1

var _table: Array
var _fallbacks: Array
var _failed: bool = false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var scratch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/npc01/reactive_entries.json"))
	# The scratch cases prove the selector in isolation from director reactions.
	_fallbacks = Table.entries().filter(func(entry: Dictionary) -> bool: return entry["id"] == "em_return")
	_table = _fallbacks + scratch["entries"]
	_demo("Tharokh defeat", {"enemy_type": "tharokh"}, [], "proof_tharokh", "Tharokh")
	_demo("first Vyraketh kill", {}, ["vyraketh"], "proof_first_vyraketh", "Vyraketh")
	_check_rotation()
	print("NPC01 REACTIVE DEMO: " + ("FAIL" if _failed else "PASS"))
	quit(1 if _failed else 0)

func _demo(label: String, killer: Dictionary, slain: Array, expected: String, token: String) -> void:
	var profile: Dictionary = Profile.mark_emaciated_first_meeting_seen(Profile.default_data())
	profile["run_counter"] = FIXTURE_RUN
	var terminal: Dictionary = {"run_index": FIXTURE_RUN - 1, "seed": FIXTURE_SEED,
		Chronicle.PATH_KEY: [], "run_stats": {"killer": killer, "dragons_slain": slain}}
	profile = Profile.record_chronicle(profile, Chronicle.build_record(terminal, "defeat", Score.score(terminal, "defeat")))
	var facts: Dictionary = Facts.collect(NPC, profile, {})
	var tokens: Dictionary = Facts.tokens(NPC, facts, profile, {})
	var before: Dictionary = _pick(facts, tokens, profile)
	var preview_id: String = str(before.get("id", ""))
	_expect(preview_id == expected and Table.plain_text(before.get("lines", [])).begins_with(token), label + " selects and expands its scratch entry")
	_expect(profile.get(Memory.KEY, {}).is_empty() and _pick(facts, tokens, profile) == before, label + " preview is repeatable and does not consume")
	_expect(_pick(facts, {}, profile).get("id") == "em_return", label + " missing token falls back")
	var fields: Dictionary = Memory.shown_fields(profile, before, FIXTURE_RUN, 1, "demo", false)
	profile.merge(fields, true)
	var after: String = str(_pick(facts, tokens, profile).get("id", ""))
	_expect(after == "em_return", label + " skips the shown once-entry")
	print("NPC01 REACTIVE %s: preview=%s, token=%s, after shown=%s" % [label, preview_id, Table.plain_text(before.get("lines", [])), after])

func _pick(facts: Dictionary, tokens: Dictionary, profile: Dictionary) -> Dictionary:
	return Table.pick(_table, NPC, MOMENT, facts, tokens, Memory.for_npc(profile, NPC), FIXTURE_RUN)

func _check_rotation() -> void:
	var variant: Dictionary = _table.back().duplicate(true)
	variant.merge({"id": "proof_rotation", "when": {}, "once": false, "cooldown_runs": 1, "lines": [{"text": "{runs_total}"}]}, true)
	var alternatives: Array = _fallbacks + [variant]
	var facts: Dictionary = {"first_meeting_seen": true}
	var tokens: Dictionary = {"runs_total": "1"}
	var recent: Dictionary = {"recent": ["proof_rotation"]}
	_expect(Table.pick(alternatives, NPC, MOMENT, facts, tokens, recent, FIXTURE_RUN).get("id") == "em_return", "A recent entry yields to another eligible entry")
	var spent: Dictionary = {"last_picked_runs": {"proof_rotation": FIXTURE_RUN}}
	_expect(Table.pick(alternatives, NPC, MOMENT, facts, tokens, spent, FIXTURE_RUN + 1).get("id") == "em_return", "Cooldown excludes the following run")
	_expect(Table.pick(alternatives, NPC, MOMENT, facts, tokens, spent, FIXTURE_RUN + 2).get("id") == "proof_rotation", "Expired cooldown allows the entry")
	var tie: Dictionary = variant.duplicate(true)
	tie.merge({"id": "proof_weighted", "weight": 3}, true)
	var tied: Array = alternatives + [tie]
	var first: Dictionary = Table.pick(tied, NPC, MOMENT, facts, tokens, {}, FIXTURE_RUN)
	var second: Dictionary = Table.pick(tied, NPC, MOMENT, facts, tokens, {}, FIXTURE_RUN)
	_expect(first == second and first.get("id") == "proof_weighted", "Weighted tie has a stable seeded outcome")
	print("NPC01 SELECTION: recency, cooldown and weighted reload checked")

func _expect(passed: bool, description: String) -> void:
	if passed: return
	_failed = true
	push_error(description)
