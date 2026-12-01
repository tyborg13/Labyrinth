extends RefCounted
## Director feedback 1: approved prose and its production-rule witnesses.
const Combat = preload("res://scripts/combat_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/battlefield_rules/dispatcher.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Boss = preload("res://tests/suites/dragon_boss_suite.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Elements = preload("res://tests/suites/dragon_element_rules_suite.gd")
const PatternText = preload("res://scripts/pattern_text.gd")
const Grimoire = preload("res://scripts/grimoire_library.gd")
const Inspection = preload("res://scripts/pre_battle_inspection_view.gd")
const Burrow = preload("res://scripts/enemy_mechanics/burrow.gd")
const COPY_STONE_ANCHOR := Vector2i(3, 3)
const GALE_PROOF_DEPTH: int = 6
const GALE_HELP: String = "This enemy damages you and your Illusions on Marked tiles, then Pushes you 1 tile away."
const RETIRED_RIDER_DAMAGE: Dictionary = {"worldspine_claw": 1, "razor_dive": 1}

static func run(expect: Callable) -> void:
	_approved_tuning(expect)
	_copy_and_panels(expect)
	_outcrop_occupancy(expect)
	_gale_numbers(expect)
	_eye_of_the_storm_help(expect)
	_light_blocks_eclipse(expect)

static func _approved_tuning(expect: Callable) -> void:
	var approved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/bos02_feedback1_tuning.json"))
	for id: String in approved["bosses"]:
		var reference: Dictionary = approved["bosses"][id]
		var definition: Dictionary = Data.enemy_def(id)
		expect.call(int(definition["max_hp"]) == (62 if id == "zekarion" else int(reference["max_hp"])), "F1 approved base Health: " + id)
		if reference.has("helpers"):
			expect.call(definition["dragon_helpers"] == reference["helpers"], "F1 boss-only helper roster: " + id)
		for intent: Dictionary in definition["intents"]:
			if not reference["actions"].has(str(intent["id"])): continue
			for field: String in reference["actions"][str(intent["id"])]:
				var values: Array = intent["actions"].filter(func(action: Dictionary) -> bool: return action.has(field))
				var expected: int = int(reference["actions"][str(intent["id"])][field])
				if field == "damage": expected += int(RETIRED_RIDER_DAMAGE.get(str(intent["id"]), 0))
				expect.call(not values.is_empty() and int(values[0][field]) == expected, "F1 approved " + field + ": " + id + "/" + str(intent["id"]))
	expect.call(int(Rules.instance_for("tharokh", 1)["dials"]["health"]) == 4, "F1 Tharokh stops before the Outcrop-Health rung")

static func _copy_and_panels(expect: Callable) -> void:
	var approved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/bos02_feedback1_grimoire.json"))
	var copy20: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/txt20_rules_copy.json"))
	var grimoire: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/grimoire.json"))
	var entries: Dictionary = {}
	for entry: Dictionary in grimoire["entries"]: entries[str(entry["id"])] = entry
	# pla-02: mechanic pages open with their tooltip sentence and keep one detail paragraph.
	var pages: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/pla02_grimoire_pages.json"))["pages"]
	for id: String in approved["entries"]:
		var reference: Dictionary = approved["entries"][id]
		if reference.has("lore"):
			expect.call(not entries[id].has("body") and entries[id]["lore"] == reference["lore"]
				and entries[id]["lore"] == copy20["grimoire_lore"][id], "Grimoire preserves the approved lore: " + id)
		else:
			var expected_body: Array = pages.get(id, copy20["grimoire_bodies"].get(id, reference["body"]))
			expect.call(entries[id]["body"] == expected_body, "Grimoire preserves the approved body: " + id)
		for field: String in reference["identity"]:
			expect.call(entries[id][field] == reference["identity"][field], "F1 preserves Grimoire " + field + ": " + id)
	# txt-20 approves a battlefield sentence and a separate Grimoire body.
	var panels: Dictionary = Elements.approved_sentences()
	for id: String in Elements.IDS:
		var state: Dictionary = Boss._boss_combat_state(id)
		expect.call(Rules.panel(state)["sentence"] == panels[id]["sentence"], "In-fight panel uses the approved battlefield sentence: " + id)

static func _outcrop_occupancy(expect: Callable) -> void:
	var engine := Combat.new()
	var state: Dictionary = Elements.beat_fixture("tharokh")
	var boss: Dictionary = state["enemies"][0]
	var grub: Dictionary = state["enemies"][1]
	for actor: Dictionary in [boss, grub]:
		expect.call(engine._enemy_can_occupy_anchor(state, actor, COPY_STONE_ANCHOR, engine._enemy_blocking_tiles(state, int(actor["id"]))), "F1 empty proof anchor fits " + str(actor["type"]))
	state["terrain"].append({"id":"f1_copy_stone", "kind":"crag_outcrop", "pos":COPY_STONE_ANCHOR, "hp":int(Rules.active(state)["dials"]["health"]), "owner_kind":"enemy", "owner_id":int(boss["id"])})
	for actor: Dictionary in [boss, grub]:
		expect.call(not engine._enemy_can_occupy_anchor(state, actor, COPY_STONE_ANCHOR, engine._enemy_blocking_tiles(state, int(actor["id"]))), "F1 Outcrop blocks " + str(actor["type"]))
	grub["erupt_tile"] = COPY_STONE_ANCHOR
	expect.call(Burrow.landing_tile(engine, state, grub) != COPY_STONE_ANCHOR, "F1 a Burrow Grub cannot erupt on an Outcrop")
	state = Rules.fire(engine, state)
	expect.call(engine._terrain_index_at_tile(state, COPY_STONE_ANCHOR) >= 0, "F1 the next Upheaval does not expire an unbroken Outcrop")

static func _gale_numbers(expect: Callable) -> void:
	var gale: Dictionary = {}
	var eye: Dictionary = {}
	for intent: Dictionary in Data.enemy_def("vaeloryx")["intents"]:
		if intent["id"] == "hollow_gale": gale = intent
		if intent["id"] == "eye_of_storm": eye = intent
	var gale_text: String = "Hollow Gale damages you and your Illusions on Marked tiles, then Pushes you 1 tile away from Vaeloryx."
	var gale_page := RichTextLabel.new()
	var page_text: String = preload("res://scripts/input_wording.gd").grimoire_body(Grimoire.entry_def("combat:hollow_gale"), false)
	preload("res://scripts/inline_icon_text.gd").apply_to(gale_page, PatternText.display_rules(page_text))
	expect.call(gale_page.get_parsed_text().split("\n")[0].strip_edges() == gale_text, "Hollow Gale renders the exact Marked tile, Illusion and Push 1 sentence")
	gale_page.free()
	_gale_live_help(expect, gale)
	expect.call(int(gale["actions"][0]["range"]) == 2, "F1 Hollow Gale retains its radius-two body attack")
	expect.call(int(eye["actions"][1]["damage"]) > int(eye["actions"][2]["damage"]), "F1 Eye's inner bite remains weaker than its outer ring")
	var wind: Dictionary = Rules.instance_for("vaeloryx", 1)
	expect.call(int(wind["dials"]["tiles"]) == 1 and int(wind["at_half_health"]["dials"]["tiles"]) == 2, "F1 the rule wind stays Push 1 then Push 2")


static func _gale_live_help(expect: Callable, gale: Dictionary) -> void:
	var engine := Combat.new()
	var state: Dictionary = Boss._boss_combat_state("vaeloryx", GALE_PROOF_DEPTH)
	var enemy: Dictionary = Boss._boss_from_state(state)
	var live: Dictionary = engine._scale_enemy_intent(gale, GALE_PROOF_DEPTH, state, enemy)
	enemy["intent"] = live
	var action: Dictionary = live["actions"][0]
	var damage: int = int(action["damage"])
	var damage_help: String = "Deal %d damage in this attack's area." % damage
	var push_help: String = "Move the target 1 tile straight away from the source, causing a Collision if blocked."
	var board := Board.new()
	board.combat_state = state
	var tokens: Array = []
	for row: Array in board._move_rows_for_unit(enemy, live): tokens.append_array(row)
	var push: Array = tokens.filter(func(token: Dictionary) -> bool: return token.get("icon") == "push")
	var hits: Array = tokens.filter(func(token: Dictionary) -> bool: return token.get("field") == "damage")
	expect.call(push.size() == 1 and push[0]["value"] == 1 and Icons.token_tooltip(push[0]) == "Push\n" + push_help, "Hollow Gale's live intent has exactly one Push 1 token and its exact tooltip")
	expect.call(damage > int(gale["actions"][0]["damage"]) and hits.size() == 1 and hits[0]["icon"] == "melee" and hits[0]["value"] == damage and Icons.token_tooltip(hits[0]) == damage_help, "Hollow Gale's live damage uses the plain area attack icon, scaled amount and exact tooltip")
	var help: String = board.enemy_intent_tooltip("enemy_%d" % int(enemy["id"]))
	print("HOLLOW GALE BOARD ", JSON.stringify(help))
	var lines: PackedStringArray = help.split("\n")
	expect.call(lines.count("Push") == 1 and lines.count(push_help) == 1 and lines.count(damage_help) == 1, "Hollow Gale's live help shows one Push 1 and one damage line")
	expect.call(lines.count(GALE_HELP) == 1, "Hollow Gale's live help shows its exact targeting sentence once")
	board.free()

	var host: Node = preload("res://scripts/run_scene.gd").new()
	var row: Control = Inspection.build_move(host, live, Data.enemy_def("vaeloryx"), enemy, state)
	expect.call(row.tooltip_text.split("\n").count(GALE_HELP) == 1, "Hollow Gale's inspection help shows its exact targeting sentence once")
	row.free()
	host.free()


static func _eye_of_the_storm_help(expect: Callable) -> void:
	var eye_copy: String = "Vaeloryx moves away before Eye of the Storm. Leave the area or move closer to take less damage."
	var gust_copy: String = "After each Vaeloryx turn, Gust Pushes each unit 1 tile, then turns a quarter clockwise. "
	var full_copy: String = gust_copy + eye_copy
	var late_copy: String = gust_copy + "At half Health, Gust Pushes 2 tiles. After Vaeloryx moves away, move closer to take less damage from Eye of the Storm."
	var diagram: String = "@pattern(ring_2:5) "
	expect.call(PatternText.display_rules(full_copy) == diagram + full_copy and PatternText.display_rules(late_copy) == diagram + late_copy, "Both whole-line Vaeloryx pattern lookups bind to the approved ring and text")
	var entry: Dictionary = Grimoire.entry_def("combat:hollow_gale")
	var grimoire := RichTextLabel.new()
	var page_text: String = preload("res://scripts/input_wording.gd").grimoire_body(entry, false)
	preload("res://scripts/inline_icon_text.gd").apply_to(grimoire, page_text)
	expect.call(grimoire.get_parsed_text().contains(full_copy) and grimoire.get_meta("inline_pattern_count") == 2, "Vaeloryx's Grimoire renders both existing diagrams with the exact new Eye sentence")
	grimoire.free()

	var enemy: Dictionary = Data.enemy_def("vaeloryx")
	var intent: Dictionary = {}
	for move: Dictionary in enemy["intents"]:
		if move["id"] == "eye_of_storm": intent = move
	var host: Node = preload("res://scripts/run_scene.gd").new()
	var row: Control = Inspection.build_move(host, intent, enemy)
	expect.call(row.tooltip_text.split("\n").has(diagram + eye_copy), "Eye of the Storm intent help uses the authored sentence with the ring diagram")
	var popup: Control = row.call("_make_custom_tooltip", row.tooltip_text)
	var found: bool = false
	if popup != null:
		for label: RichTextLabel in popup.find_children("*", "RichTextLabel", true, false):
			if label.get_meta("inline_pattern_count", 0) == 1 and label.get_parsed_text().contains(eye_copy):
				found = true
		popup.free()
	expect.call(found, "The actual Eye of the Storm tooltip renders the ring with the exact sentence")
	row.free()
	host.free()

static func _light_blocks_eclipse(expect: Callable) -> void:
	var engine := Combat.new()
	var state: Dictionary = Boss._boss_combat_state("noctyrax", 24)
	var brazier: Dictionary = state["guardian_braziers"][0]
	state["player"]["pos"] = brazier["pos"]
	var hp: int = int(state["player"]["hp"])
	var action: Dictionary = {}
	for intent: Dictionary in Data.enemy_def("noctyrax")["intents"]:
		if intent["id"] == "last_eclipse": action = intent["actions"][0]
	state = engine._enemy_umbra_eclipse(state, 0, action)
	expect.call(int(state["player"]["hp"]) == hp, "F1 a lit brazier protects against Eclipse damage")
	expect.call(not engine._umbra_eclipse_threat_tiles(state).has(brazier["pos"]), "F1 Eclipse's warning also respects Light")
