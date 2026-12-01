extends SceneTree
## Read-only semantic render probe. Use --records to include JSON evidence for the CSV.
const Icons = preload("res://scripts/action_icon_library.gd")
const Inline = preload("res://scripts/inline_icon_text.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Known = preload("res://scripts/known_move_text.gd")
const Inspection = preload("res://scripts/pre_battle_inspection_view.gd")
const IntentBadges = preload("res://scripts/intent_badges.gd")
const ThreatTags = preload("res://scripts/pre_battle_threat_tags.gd")
const Data = preload("res://scripts/game_data.gd")
const Card = preload("res://scripts/card_widget.gd")
const Faces = preload("res://scripts/card_face_spec.gd")
const Hover = preload("res://scripts/card_keyword_hover.gd")
const ItemPreview = preload("res://scripts/item_preview_builders.gd")
const Events = preload("res://scripts/event_rules.gd")
const EventPreview = preload("res://scripts/event_reward_preview.gd")
const Omens = preload("res://scripts/omen_badges.gd")
const Skills = preload("res://scripts/skill_tree_library.gd")
const Boons = preload("res://scripts/opening_boon_rules.gd")
const Tooltip = preload("res://scripts/ui_tooltip_panel.gd")
const Glossary = preload("res://scripts/glossary.gd")
const Grimoire = preload("res://scripts/grimoire_library.gd")
const Hud = preload("res://scripts/combat_hud_forecast.gd")
const TileTooltip = preload("res://scripts/board_tile_tooltip.gd")
const Guardians = preload("res://scripts/guardian_library.gd")
const Dragon = preload("res://scripts/dragon_boss_library.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const EventFixture = preload("res://tests/helpers/event_preview_checks.gd")
const Run = preload("res://scripts/run_scene.gd")
const RunEngine = preload("res://scripts/run_engine.gd")
const RuleData = preload("res://scripts/battlefield_rules/dispatcher.gd")
const Tempo = preload("res://scripts/tempo_rules.gd")
const Forecast = preload("res://scripts/pass_forecast_focus_tooltip.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Maneuvers = preload("res://scripts/maneuver_rules.gd")

const CUT_PATH := "res://tools/vrb02/cut_entries.json"
const STATUS_FIXTURE_AMOUNT := 2
const STATUS_FIXTURE_TILE := Vector2i(1, 1)
const COMBAT_FIXTURE_SEED := 41027
const COMBAT_FIXTURE_SIZE := 9
const COMBAT_FIXTURE_HP := 24
const BOON_FIXTURE_SEED := 421
const COMBAT_FIXTURE_HERO := Vector2i(4, 4)
const TILE_FIXTURE_KEG_HP := 2
const TILE_FIXTURE_KEG_DAMAGE := 3
const BOSS_BRAZIER_FIXTURE_RADIUS := 2

var _words: Dictionary = {}
var _art: Dictionary = {}
var _hits: Dictionary = {}
var _surfaces: Dictionary = {}
var _counts: Dictionary = {}
var _records: bool
var _round_one: bool
var _svg: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var entries: Variant = JSON.parse_string(FileAccess.get_file_as_string(CUT_PATH))
	if not entries is Dictionary or entries.is_empty():
		push_error("VRB02 could not load the cut list.")
		quit(1)
		return
	_records = "--records" in OS.get_cmdline_user_args()
	_round_one = "--round-one" in OS.get_cmdline_user_args()
	for key: String in entries:
		var entry: Dictionary = entries[key]
		if entry.has("word_pattern"):
			_words[key] = RegEx.create_from_string(entry["word_pattern"])
		for icon: String in entry.get("icon_keys", []):
			var path: String = Icons.icon_path(icon)
			if _round_one and path.is_empty():
				var painted: String = "%s/%s.png" % [Icons.ICON_ROOT, icon]
				if FileAccess.file_exists(painted): path = painted
			if not path.is_empty():
				_art[path] = {"key": icon, "cut": key}
	_enemies()
	_cards_and_gear()
	_rewards_and_events()
	_reference_surfaces()
	_status_and_board()
	if _records:
		for path: String in _svg:
			print("VRB02 ART ", JSON.stringify({"asset": path, "png": _svg[path]}))
	print("VRB02 COVERAGE ", JSON.stringify(_counts, "", true))
	print("VRB02 TOTAL hits=%d surfaces=%d" % [_hits.size(), _surfaces.size()])
	quit()


func _hit(surface: String, id: String, mode: String, cut: String, sample: String, path: String = "", source: String = "") -> void:
	var identity: Array = [surface, id, mode, cut]
	if _hits.has(identity):
		return
	_hits[identity] = true
	_surfaces[surface] = true
	print("VRB02 HIT %s %s %s cut=%s" % [surface, id, mode, cut])
	if _records:
		print("VRB02 RECORD ", JSON.stringify({
			"surface": surface, "id": id, "mode": mode, "cut": cut,
			"sample": sample.strip_edges(), "asset": path, "source": source,
		}))


func _icon(surface: String, id: String, key: String) -> void:
	var path: String = key if key.begins_with("res://") else Icons.icon_path(key)
	if not _art.has(path) or Icons.AssetLoader.load_texture(path) == null:
		return
	var meaning: Dictionary = _art[path]
	if _records and path.ends_with(".svg") and not _svg.has(path):
		var pixels := Image.new()
		if pixels.load_svg_from_string(FileAccess.get_file_as_string(path)) == OK:
			_svg[path] = Marshalls.raw_to_base64(pixels.save_png_to_buffer())
	_hit(surface, id, "icon:" + meaning["key"], meaning["cut"], key, path)


func _copy(surface: String, id: String, value: String, title: bool = false, source: String = "") -> void:
	for key: String in Inline.icon_keys(value):
		_icon(surface, id, str(Glossary.lookup(key).get("icon", "")))
	# Bare @icon is silent. Preserve literal fallback markup as its own evidence.
	var copy: String = _visible_copy(value)
	for line: String in copy.split("\n", false):
		for key: String in _words:
			if key == "charge" and line.strip_edges() != "Charge" and not " Charge" in line:
				continue
			var match_value: RegExMatch = _words[key].search(line)
			if match_value != null:
				_hit(surface, id, "word", key, line, "", source)
		if title and line.strip_edges() in ["Turns", "Bursts"]:
			_hit(surface, id, "word", line.to_lower(), line)


func _visible_copy(markup: String) -> String:
	var result: String = markup
	var tokens: Array[RegExMatch] = Inline._tokens(markup)
	for index: int in range(tokens.size() - 1, -1, -1):
		var token: RegExMatch = tokens[index]
		var key: String = token.get_string(2)
		var entry: Dictionary = Glossary.lookup(key)
		var replacement: String = token.get_string()
		if not entry.is_empty():
			if token.get_string(1) == "icon":
				var icon: String = str(entry.get("icon", ""))
				if icon.begins_with("res://") or Icons.icon_texture(icon) != null:
					replacement = ""
			else:
				replacement = Inline._word(token)
		result = result.substr(0, token.get_start()) + replacement + result.substr(token.get_end())
	return result


func _node(surface: String, id: String, node: Node) -> void:
	if node == null or (node is CanvasItem and not node.visible):
		return
	if node is Label or node is Button:
		_copy(surface, id, node.text, true)
	if node is Card and not node.card_id.is_empty():
		var card: Dictionary = node._display_card_def()
		var card_rows: Array = node.display_summary_rows()
		_copy(surface, id, str(card.get("name", "")), true)
		var face: Dictionary = node._resolved_sentence_face(card_rows)
		if not face.is_empty():
			_sentence_face(surface, id, face)
		else:
			_rows(surface, id, Faces.ordered_icon_rows(node.card_id, Faces.display_icon_rows(Faces.spec_for(node.card_id), card_rows)))
	if node is RichTextLabel:
		_copy(surface, id, node.get_parsed_text())
	if node is Control:
		_copy(surface, id, node.tooltip_text, true)
	if node is TextureRect and node.texture != null:
		_icon(surface, id, node.texture.resource_path)
	_icon(surface, id, str(node.get_meta("icon_key", "")))
	for key: String in node.get_meta("inline_icon_keys", []):
		_icon(surface, id, str(Glossary.lookup(key).get("icon", "")))
	for child: Node in node.get_children():
		_node(surface, id, child)


func _panel(surface: String, id: String, node: Node) -> void:
	_node(surface, id, node)
	if node != null:
		node.free()


func _rows(surface: String, id: String, rows: Array, board: Control = null) -> void:
	for row: Array in rows:
		for token: Dictionary in row:
			_icon(surface, id, str(token.get("icon", "")))
			var value: String = Icons.token_value_text(token) if board == null else board._intent_token_visible_text(token)
			if not value.is_empty():
				_counts["token_values_checked"] = int(_counts.get("token_values_checked", 0)) + 1
				_copy(surface, id, value, false, "token-value")


func _badges(surface: String, id: String, badges: Array) -> void:
	for badge: Dictionary in badges:
		var icon: String = str(badge.get("icon", ""))
		_icon(surface, id, icon)
		_copy(surface, id, str(badge.get("tooltip", "")), true)
		_copy(surface, id, str(badge.get("status_word", "")), true)


func _enemies() -> void:
	var board := Board.new()
	var host := Run.new()
	var engine := Combat.new()
	for enemy_id: String in Data.enemies():
		var enemy: Dictionary = Data.enemy_def(enemy_id)
		var unit: Dictionary = {"id": 1, "type": enemy_id, "role": "enemy",
			"pos": STATUS_FIXTURE_TILE, "hp": int(enemy["max_hp"]), "name": enemy["name"]}
		_copy("enemy-name", enemy_id, enemy["name"], true)
		# Rail hover delegates to the board intent panel. Its own slot builder
		# receives the actor name and timing, with no per-move icon.
		var order_entry: Dictionary = {"kind": "enemy", "actor_key": "enemy_1", "name": enemy["name"],
			"type": enemy_id, "enemy_id": 1, "eta": 0, "time": 0, "active": true}
		_panel("turn-order", enemy_id, host._build_turn_order_slot(order_entry, 0))
		var overflow: Array[Dictionary]
		overflow.append(order_entry)
		_copy("turn-order", enemy_id, host._turn_order_overflow_tooltip(overflow), true)
		var room_title: String = Dragon.room_name_for_boss(enemy_id) if Dragon.is_dragon_boss_id(enemy_id) else ""
		_copy("boss-room-name", enemy_id, room_title, true)
		if bool(enemy.get("guardian", false)):
			_copy("bestiary-threat-tags", enemy_id, Guardians.inspection_summary(enemy))
		var intents: Array = enemy.get("intents", [])
		board.combat_state = _combat_fixture(engine)
		board.combat_state["enemies"] = [unit]
		_counts["intent_tooltips_checked"] = int(_counts.get("intent_tooltips_checked", 0))
		for intent: Dictionary in intents:
			_counts["intents"] = int(_counts.get("intents", 0)) + 1
			var id: String = enemy_id + "/" + str(intent["id"])
			unit["intent"] = intent
			if enemy_id == "storm_capacitor" and intent["id"] == "discharge":
				unit["charge"] = preload("res://scripts/enemy_mechanics/capacitor.gd").MAX_CHARGE
			var own_rows: Array = board._intent_rows_for_unit(unit, intent)
			_rows("enemy-intent-row", id, board._rows_below_intent_title(own_rows, intent["name"]), board)
			_copy("enemy-move-name", id, board._intent_display_name(intent), true)
			var tip: String = board.enemy_intent_tooltip("enemy_1")
			_copy("enemy-intent-tooltip", id, tip, true)
			if not tip.is_empty():
				_counts["intent_tooltips_checked"] += 1
			var base: Dictionary = Known.base_intent(intent, intents)
			var known_rows: Array = Known.rows(base, unit, {}, true)
			var key: String = Known.display_icon(base, known_rows)
			_icon("grimoire-creature", id, key)
			_copy("grimoire-creature", id, base["name"], true)
			_copy("grimoire-creature", id, Known.summary(base, known_rows, key))
			_panel("bestiary-moves", id, Inspection.build_move(host, base, enemy.merged({"id": enemy_id}), unit))
			var primary: Dictionary = IntentBadges.primary_action(base)
			if not primary.is_empty():
				var descriptor: Dictionary = IntentBadges.descriptor(primary, base)
				_icon("board-intent-badge", id, str(descriptor.get("icon", "")))
				for field: String in ["secondary_icon", "condition_icon"]:
					_icon("board-intent-badge", id, str(descriptor.get(field, "")))
		for tag: Dictionary in ThreatTags.build(enemy_id, unit):
			_icon("bestiary-threat-tags", enemy_id, str(tag.get("icon_key", "")))
			_copy("bestiary-threat-tags", enemy_id, str(tag.get("text", "")), true)
		if enemy_id == "storm_capacitor":
			unit["charge"] = STATUS_FIXTURE_AMOUNT
		var traits: Array[Dictionary] = board._unit_status_presentation_badges(unit)
		_badges("status-chip", enemy_id, traits)
		for badge: Dictionary in traits:
			if badge.get("status_class") == "trait":
				_badges("grimoire-creature-trait", enemy_id, [badge])
		for entry_id: String in Grimoire.entry_ids_for_enemy_types([enemy_id]):
			_link("grimoire-enemy-link", enemy_id, entry_id)
	board.free()
	host.free()
	_counts["enemies"] = Data.enemies().size()


func _cards_and_gear() -> void:
	var widget := Card.new()
	var previews := ItemPreview.new()
	for id: String in Data.cards():
		var card: Dictionary = Data.card_def(id)
		var item: bool = Data.card_is_item(id)
		if bool(Data.cards()[id].get("retired", false)):
			_counts["retired_card_ids_checked"] = int(_counts.get("retired_card_ids_checked", 0)) + 1
			continue
		var rows: Array = Icons.rows_for_card(card)
		var face_surface: String = "item-face" if item else "card-face"
		var hover_surface: String = "item-keywords" if item else "card-keywords"
		widget.card_id = id
		_copy(face_surface, id, str(card.get("name", "")), true)
		if item:
			_copy("item-rules-text", id, Icons.card_rules_text(card))
		var face: Dictionary = widget._resolved_sentence_face(rows)
		if not face.is_empty():
			_sentence_face(face_surface, id, face)
			for segment: Dictionary in face["sentence"]:
				_copy("card-inline-tooltip", id, str(segment.get("tooltip", "")), true)
		elif rows.is_empty():
			_copy(face_surface, id, Icons.card_rules_text(card))
		else:
			_rows(face_surface, id, Faces.ordered_icon_rows(id, Faces.display_icon_rows(Faces.spec_for(id), rows)))
		_badges(hover_surface, id, Hover.entries_for_card(id, rows, ["rite"] if Icons.card_is_rite(card) else []))
		_counts["item_cards" if item else "other_cards"] = int(_counts.get("item_cards" if item else "other_cards", 0)) + 1
		for entry_id: String in Grimoire.entry_ids_for_card_id(id):
			_link("grimoire-card-link", id, entry_id)
	for id: String in Data.equipment():
		_panel("equipment-hover", id, previews.equipment_tooltip(id))
	widget.free()
	_counts["equipment"] = Data.equipment().size()
	var engine := RunEngine.new()
	var stock: Dictionary = {
		"merchant-card-hover": engine._available_merchant_magic_ids({}),
		"merchant-item-hover": engine._available_merchant_item_ids(),
		"merchant-gear-hover": engine._available_merchant_equipment_ids({}),
	}
	for surface: String in stock:
		for id: String in stock[surface]:
			var panel: Control = previews.equipment_tooltip(id) if surface == "merchant-gear-hover" else previews.card_tooltip(id)
			_panel(surface, id, panel)
		_counts[surface.replace("-", "_")] = stock[surface].size()


func _sentence_face(surface: String, id: String, face: Dictionary) -> void:
	var chip: Dictionary = face["chip"] if face.get("chip") is Dictionary else {}
	_icon(surface, id, str(chip.get("icon", "")))
	_copy(surface, id, str(chip.get("word", "")), true)
	for segment: Dictionary in face["sentence"]:
		_icon(surface, id, str(segment.get("term", segment.get("damage", ""))))
		_copy(surface, id, str(segment.get("text", segment.get("word", ""))))


func _rewards_and_events() -> void:
	for id: String in Data.relics():
		if bool(Data.relics()[id].get("retired", false)):
			_counts["retired_relic_ids_checked"] = int(_counts.get("retired_relic_ids_checked", 0)) + 1
			continue
		var relic: Dictionary = Data.relic_def(id)
		if relic.is_empty():
			continue
		_copy("relic-description", id, relic["name"], true)
		_copy("relic-description", id, relic["description"])
		_panel("relic-hover", id, ItemPreview.relic_tooltip(id))
	for id: String in Data.omens():
		var omen: Dictionary = Data.omen_def(id).merged({"fights_left": int(Data.omen_def(id)["fights"])})
		var badge := Omens.Badge.new()
		badge.update_entry(omen)
		_panel("omen-hover", id, badge._make_custom_tooltip(""))
		badge.free()
	for id: String in Skills.visible_ids():
		var tooltip: String = "%s\n%s" % [Skills.display_name(id), Skills.description(id)]
		_icon("skill-tooltip", id, Skills.icon_key(id))
		_panel("skill-tooltip", id, ItemPreview.text_tooltip(tooltip))
	var engine := RunEngine.new()
	var state: Dictionary = EventFixture.fixture(engine)
	for id: String in Boons.definitions().get("boons", {}):
		var rng := RandomNumberGenerator.new()
		rng.seed = BOON_FIXTURE_SEED
		var boon: Dictionary = Boons.roll(id, state, rng)
		if not boon.is_empty():
			_panel("opening-boon", id, Tooltip.make_lines(str(Boons.definitions()["boons"][id]["name"]), PackedStringArray([Boons.text(boon)])))
	for id: String in Data.events():
		EventFixture.set_event(state, id)
		var event: Dictionary = Data.event_def(id)
		_copy("event-body", id, event["title"], true)
		_copy("event-body", id, event["body"])
		for choice: Dictionary in event["choices"]:
			var choice_id: String = choice["id"]
			var source: String = id + "/" + choice_id
			_counts["event_choices"] = int(_counts.get("event_choices", 0)) + 1
			_copy("event-choice", source, Events.choice_label(state, choice))
			_copy("event-result", source, str(choice.get("result", "")))
			for line: Dictionary in Events.preview_lines(state, id, choice_id):
				_copy("event-preview", source, str(line.get("text", "")))
				_panel("event-preview", source, EventPreview.build(line, state))
			var resolved: Dictionary = Events.choose_event(state, choice_id, engine)
			if resolved.has("event_state"):
				_copy("event-result", source, str(resolved["event_state"].get("result_text", "")))
				for line: String in Events.outcome_lines(resolved):
					_copy("event-result", source, line)
	_counts.merge({"relics": Data.relic_ids().size(), "omens": Data.omens().size(),
		"skills": Skills.visible_ids().size(), "events": Data.events().size(),
		"boons": Boons.definitions().get("boons", {}).size(),
		"retired_skill_ids_checked": Skills.definitions().size() - Skills.visible_ids().size()})


func _link(surface: String, source_id: String, entry_id: String) -> void:
	var entry: Dictionary = Grimoire.entry_def(entry_id)
	var id: String = source_id + ">" + entry_id
	_icon(surface, id, str(entry.get("icon", "")))
	_copy(surface, id, str(entry.get("title", "")), true)


func _reference_surfaces() -> void:
	for entry: Dictionary in Glossary.all_entries():
		var id: String = entry["id"]
		_icon("glossary", id, str(entry.get("icon", "")))
		_copy("glossary", id, entry["name"], true)
		_copy("glossary", id, Glossary.definition(id))
	for entry: Dictionary in Grimoire.entries():
		var id: String = entry["id"]
		_icon("grimoire-page", id, str(entry.get("icon", "")))
		for field: String in ["title", "summary", "body"]:
			var values: Variant = entry.get(field, "")
			for value: Variant in values if values is Array else [values]:
				if value is String:
					_copy("grimoire-page", id, value, field == "title")
	var rules: Dictionary = RuleData.data()
	for id: String in rules["instances"]:
		var rule: Dictionary = RuleData.instance_for(id)
		var actor: Dictionary = {"id": int(rule["source"].get("id", -1)), "hp": COMBAT_FIXTURE_HP}
		var panel: Dictionary = RuleData.panel({"battlefield_rule": rule, "enemies": [actor]})
		_icon("battlefield-rule", id, str(panel.get("icon", "")))
		_copy("battlefield-rule", id, str(panel.get("sentence", rule["sentence"])))
		_copy("battlefield-rule", id, str(rule.get("at_half_health", {}).get("sentence", "")))
	_counts.merge({"glossary_entries": Glossary.all_entries().size(),
		"grimoire_entries": Grimoire.entries().size(), "battlefield_instances": rules["instances"].size()})


func _status_and_board() -> void:
	var board := Board.new()
	var hero: Dictionary = {"hp": COMBAT_FIXTURE_HP, "pos": COMBAT_FIXTURE_HERO, "role": "player"}
	var state: Dictionary = {"player": hero}
	Tempo.gain_quicken(state, {"amount": STATUS_FIXTURE_AMOUNT})
	Tempo.gain_next_attack(state, {"damage": STATUS_FIXTURE_AMOUNT})
	for flag: String in ["ice_skate", "fire_immune_turn"]:
		Maneuvers.gain_flag(state, {"flag": flag})
	_badges("status-chip", "player-buffs", Hud.keyword_badges(state))
	var enemy: Dictionary = {"id": 1, "type": "iskaldra", "role": "enemy", "hp": COMBAT_FIXTURE_HP, "pos": STATUS_FIXTURE_TILE, "frost_armor": STATUS_FIXTURE_AMOUNT}
	board.combat_state = _combat_fixture(Combat.new())
	board.combat_state["player"] = hero
	board.combat_state["enemies"] = [enemy]
	board.combat_state["terrain"] = [{"pos": STATUS_FIXTURE_TILE, "kind": "powder_keg", "health": TILE_FIXTURE_KEG_HP, "burst_damage": TILE_FIXTURE_KEG_DAMAGE}]
	board.combat_state["traps"] = [{"pos": STATUS_FIXTURE_TILE, "element": "ice", "damage": STATUS_FIXTURE_AMOUNT}]
	preload("res://scripts/board_surface_rules.gd").place(board.combat_state, STATUS_FIXTURE_TILE, "ice")

	_badges("status-chip", "iskaldra/crystal-mantle", board._unit_status_presentation_badges(enemy))
	for entry: Dictionary in TileTooltip.build_entries(board, STATUS_FIXTURE_TILE, {}, {}, {}):
		_icon("board-tile-tooltip", "iskaldra", str(entry.get("icon", "")))
		_copy("board-tile-tooltip", "iskaldra", "%s\n%s" % [entry.get("title", ""), entry.get("display_description", entry.get("description", ""))], true)
	_copy("board-tile-tooltip", "tethered-light", board._tethered_light_tooltip({"radius": BOSS_BRAZIER_FIXTURE_RADIUS}, true))
	var marked_tiles: Array[Vector2i]
	marked_tiles.append(STATUS_FIXTURE_TILE)
	board.combat_state["meteor_marks"] = [{"tiles": marked_tiles, "surface": "fire", "damage": STATUS_FIXTURE_AMOUNT}]
	var marks: Dictionary = TileTooltip.mark_entries(board)
	for entry: Dictionary in TileTooltip.build_entries(board, STATUS_FIXTURE_TILE, marks, {}, {}):
		_icon("board-tile-tooltip", "meteorfall-mark", str(entry.get("icon", "")))
		_copy("board-tile-tooltip", "meteorfall-mark", str(entry.get("description", "")))
	_copy("umbra-indicator", "eclipse", Combat.umbra_stage_display_name("eclipse"), true)
	# Legacy-only receipts are checked separately from shipped producers.
	var legacy_gains: Dictionary = {"freeze": STATUS_FIXTURE_AMOUNT, "petrify": STATUS_FIXTURE_AMOUNT, "chilled": STATUS_FIXTURE_AMOUNT}
	var forecast_inks: Dictionary = {"health": Palette.GOLD_BRIGHT}
	for row: Dictionary in Forecast.rows({"status_gains": legacy_gains}, [], forecast_inks) + [Forecast.turn_skipped_row(STATUS_FIXTURE_AMOUNT)]:
		for part: Dictionary in row["parts"]:
			_icon("pass-forecast-legacy", "legacy-status-receipt", str(part.get("icon", "")))
			_copy("pass-forecast-legacy", "legacy-status-receipt", str(part.get("text", "")))
	board.free()


func _combat_fixture(engine: RefCounted) -> Dictionary:
	var grid: Array = []
	for y: int in range(COMBAT_FIXTURE_SIZE):
		var row: Array = []
		row.resize(COMBAT_FIXTURE_SIZE)
		row.fill("floor")
		grid.append(row)
	return engine.create_combat(COMBAT_FIXTURE_SEED, {
		"name": "VRB02", "coord": Vector2i.ZERO, "type": "combat", "depth": 1,
		"umbra_stage": "clear", "grid": grid, "player_start": COMBAT_FIXTURE_HERO,
		"enemies": [], "terrain": [], "traps": [], "loot": [],
	}, {"hp": COMBAT_FIXTURE_HP, "max_hp": COMBAT_FIXTURE_HP,
		"deck_cards": ["guarded_step"], "relics": [], "hand_size": 1, "heal_bonus": 0})
