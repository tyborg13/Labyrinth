extends "res://tools/vrb02/probe.gd"

const Warband = preload("res://scripts/warband_combat_rules.gd")
const Tags = preload("res://scripts/pre_battle_threat_tags.gd")
var _checks: int
var _failures: int


func _run() -> void:
	var board := Board.new()
	board.combat_state = _combat_fixture(Combat.new())
	for pair: Array in [["grave_surgeon", "field_brace"], ["frostglass_lancer", "refract_guard"]]:
		var intent: Dictionary = _intent(pair[0], pair[1])
		var actor: Dictionary = {"id": 1, "type": pair[0], "role": "enemy", "pos": STATUS_FIXTURE_TILE, "hp": COMBAT_FIXTURE_HP}
		var rows: Array = board._own_move_rows_for_unit(actor, intent)
		var block: Dictionary = _token(rows, "block")
		_expect(not block.is_empty() and _token(rows, "surface_consume").is_empty(), pair[1] + " uses Block and drops Expend")
		_expect(Icons.token_tooltip(block).contains("Removes "), pair[1] + " preserves ground removal help")
	board.free()

	var gust: Dictionary = _intent("gust_shrike", "hover")
	_expect(Known.summary(gust, Known.rows(gust, {"type": "gust_shrike"}, {}, true)) == "Move 2 · Block 3", "Gust Shrike uses the approved Move row")
	_expect(not Tags.from_intents([gust]).any(func(t: Dictionary) -> bool: return t["icon_key"] in ["retreat", "move"]), "Retreat contributes no threat tag")
	var aliases := {"guard_ally": "block", "heal_ally": "heal", "lightning_strikes": "marked", "cinder_marks": "marked",
		"detonate_cinders": "burst", "terrain_burst": "burst", "gale_force": "push", "illusion_swap": "swap"}
	for action: String in aliases:
		_expect(Icons.action_icon_key({"type": action}) == aliases[action], action + " resolves through the central merge")

	var geode: Dictionary = Data.card_def("geode")
	_expect(not _token(Icons.rows_for_card(geode), "outcrop").is_empty(), "Geode paints Outcrop")
	var reprise: Dictionary = Data.card_def("reprise")
	var health: Dictionary = _token(Icons.rows_for_card(reprise), "health")
	_expect(Icons.token_tooltip(health).contains("Lose %d Health." % int(reprise["health_cost"])), "Reprise paces the Health tooltip with the printed cost")
	var tonic: Array = Hover.entries_for_card("bitter_tonic", Icons.rows_for_card(Data.card_def("bitter_tonic")))
	_expect(tonic.any(func(e: Dictionary) -> bool: return e["title"] == "Item"), "Bitter Tonic has Item help")
	_expect(not tonic.any(func(e: Dictionary) -> bool: return e["title"] == "Consume"), "Bitter Tonic omits the old Consume heading")
	_expect(Inline.concept_keys(Data.relic_def("quartermasters_ledger")["description"]).has("item"), "Quartermaster's Ledger expands Item")
	_expect(Inline.concept_keys(Skills.description("makeshift_tool")) == ["item"], "Makeshift Tool expands Item")
	_expect(Icons.MARKER_ART["meteorfall"].ends_with("/cinder_marks.png"), "The painted Meteorfall marker is preserved")
	_expect(Warband.order_line({"special_type": "warband", "special_variant": "lightning"}) ==
		"Order: When the Dynamo uses Arc Lash, lightning strikes every Electrified tile for 4.", "The Dynamo uses approved Order copy")
	print("VRB02 ROUND ONE %s checks=%d failures=%d" % ["PASS" if _failures == 0 else "FAIL", _checks, _failures])
	quit(0 if _failures == 0 else 1)


func _intent(enemy: String, id: String) -> Dictionary:
	for intent: Dictionary in Data.enemy_def(enemy)["intents"]:
		if intent["id"] == id: return intent
	return {}


func _token(rows: Array, icon: String) -> Dictionary:
	for row: Array in rows:
		for token: Dictionary in row:
			if token.get("icon", "") == icon: return token
	return {}


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("TEST RESULT: FAIL " + message)
