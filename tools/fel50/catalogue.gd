extends SceneTree

const Tables = preload("res://scripts/encounter_tables.gd")
const TableSuite = preload("res://tests/suites/encounter_tables_suite.gd")
const Rooms = preload("res://scripts/room_generator.gd")
const Specials = preload("res://scripts/special_encounter_library.gd")
const Fixture = preload("res://tools/snare_inspection.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const SIZE := Vector2(1920, 1080)
const TRAVEL := Vector2i.RIGHT
const ELEMENTS := ["none", "fire", "earth", "ice", "air", "lightning"]
const TIERS := [1, 2, 3]
const PLAYER := {"hp": 20, "max_hp": 20, "deck_cards": ["quick_stab"], "hand_size": 1}
const SEAL_ID := "snare_seal"

class LayoutBoard extends "res://scripts/combat_board_view.gd":
	func _ready() -> void:
		pass

var _board: LayoutBoard
var _combat := Combat.new()
var _failures: Array[String]

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var snapshot: String = args[0] if not args.is_empty() else ""
	if snapshot.is_empty():
		push_error("FEL50 catalogue needs a release snapshot path")
		quit(1)
		return
	var reference := args.has("--reference")
	var file := FileAccess.open(snapshot, FileAccess.WRITE if reference else FileAccess.READ)
	if file == null:
		push_error("FEL50 cannot open catalogue snapshot " + snapshot)
		quit(1)
		return
	_board = LayoutBoard.new()
	_board.size = SIZE
	root.add_child(_board)
	var cases := _catalogue()
	if reference and _failures.is_empty():
		file.store_var(cases)
		print("FEL50 RELEASE catalogue=%s encounters=%d" % [snapshot, cases.size()])
	elif not reference:
		_compare(file.get_var(), cases)
	_board.free()
	for failure: String in _failures: push_error(failure)
	quit(0 if _failures.is_empty() else 1)

func _catalogue() -> Dictionary:
	var result: Dictionary = {}
	var generator := TableSuite.EntryGenerator.new()
	var tiers: Dictionary = Tables.load()["tiers"]
	for tier: String in tiers:
		for entry: Dictionary in tiers[tier]:
			generator.entry = entry
			for biome: String in Tables.BIOMES:
				for element: String in ELEMENTS:
					if not Tables.supports_element(entry, element): continue
					var room := Fixture.room_spec(element, int(tier))
					room.merge({"type": "combat", "encounter_biome": biome, "section_index": 0, "section_map_layout_revision": 4}, true)
					var key := "%s/%s/%s" % [entry["id"], biome, element]
					result[key] = _sample(generator.generate_room(Fixture.FIXTURE_SEED, room, TRAVEL), key, false)
	var special_generator := Rooms.new()
	for special: String in Specials.enabled_types():
		var variants: Dictionary = Specials.definition(special).get("variants", {})
		var biomes: Array = variants.keys() if not variants.is_empty() else Array(Tables.BIOMES)
		for biome: String in biomes:
			for tier: int in TIERS:
				var room := Fixture.room_spec(biome, tier)
				room["special_type"] = special
				var key := "%s/%s/%d" % [special, biome, tier]
				result[key] = _sample(special_generator.generate_room(Fixture.FIXTURE_SEED, room, TRAVEL), key, special == "umbral_snare")
	return result

func _sample(layout: Dictionary, key: String, snare: bool) -> Dictionary:
	var state: Dictionary = _combat.create_combat(Fixture.FIXTURE_SEED, layout, PLAYER)
	state["umbra"]["vision_bonus"] = Combat.UMBRA_UNLIMITED_RADIUS
	_board.combat_state = state
	_board.presentation = {"show_all_enemy_intents": true}
	_board._invalidate_board_layout_cache()
	_board._clear_hud_layout_signature_cache()
	var units: Array[Dictionary] = _board._hud_layout_units()
	var by_key: Dictionary = _board._units_by_key(units)
	var entries: Array = _board._build_hud_layout_data(units)["entries"]
	var intents: Dictionary = {}
	var seal_count := 0
	for entry: Dictionary in entries:
		if entry["kind"] not in ["enemy", "boss"]: continue
		var actor_key: String = entry["actor_key"]
		var intent: Dictionary = by_key[actor_key]["intent"]
		var id: String = str(intent.get("id", ""))
		if id == SEAL_ID: seal_count += 1
		var hud: Dictionary = entry["layout"]
		var rows := PackedStringArray()
		for row: Array in hud["rows"]: rows.append(Icons.plain_text_for_tokens(row, true))
		intents[actor_key] = {"id": id, "title": hud["intent_name"], "rows": rows, "rects": hud["line_rects"]}
	_expect(intents.size() == state["enemies"].size() and not intents.is_empty(), key + " produced HUD entries for every enemy")
	_expect((seal_count > 0) == snare, key + " has the expected Sealbinder roster")
	return intents

func _compare(release: Dictionary, branch: Dictionary) -> void:
	_expect(release.keys() == branch.keys() and not branch.is_empty(), "release and branch have the same encounter cases")
	var changed := 0
	var compared := 0
	var changed_only_near_sealbinders := true
	for encounter: String in branch:
		var old_intents: Dictionary = release.get(encounter, {})
		var new_intents: Dictionary = branch[encounter]
		_expect(old_intents.keys() == new_intents.keys(), encounter + " preserves the roster")
		var has_release_seal := false
		for actor: String in new_intents:
			var new: Dictionary = new_intents[actor]
			var old: Dictionary = old_intents.get(actor, {})
			_expect(old.get("id", "") == new["id"], encounter + "/" + actor + " preserves the intent id")
			if new["id"] != SEAL_ID: continue
			has_release_seal = has_release_seal or not old.get("rects", []).is_empty()
			_expect(not old.get("title", "").is_empty() and not old.get("rects", []).is_empty() and new["title"].is_empty() and new["rows"].is_empty() and new["rects"].is_empty(), encounter + "/" + actor + " removes the Seal lines and their reservations")
		for actor: String in new_intents:
			var new: Dictionary = new_intents[actor]
			if new["id"] == SEAL_ID: continue
			var old: Dictionary = old_intents.get(actor, {})
			compared += 1
			_expect(old.get("title") == new["title"] and old.get("rows") == new["rows"], encounter + "/" + actor + " preserves the intent text")
			if old.get("rects") == new["rects"]: continue
			changed += 1
			changed_only_near_sealbinders = changed_only_near_sealbinders and has_release_seal
			print("FEL50 PLACEMENT case=%s actor=%s intent=%s" % [encounter, actor, new["id"]])
	_expect(compared > 0 and changed_only_near_sealbinders, "other intent placement only changes in rooms with an expanded release Seal")
	print("FEL50 CATALOGUE other_intents_compared=%d" % compared)
	if _failures.is_empty():
		print("FEL50 OTHERS encounters=%d intents_changed=%d changed_only_near_sealbinders=true PASS" % [branch.size(), changed])

func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append(message)
