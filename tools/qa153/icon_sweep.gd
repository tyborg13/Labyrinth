extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Display = preload("res://scripts/card_display_overrides.gd")
const CardState = preload("res://scripts/card_display_state.gd")
const Keywords = preload("res://scripts/card_keyword_rules.gd")
const BossAreas = preload("res://scripts/boss_area_rules.gd")
const GuardianRules = preload("res://scripts/guardian_combat_rules.gd")
const Lob = preload("res://scripts/enemy_mechanics/marked_strike.gd")
const CARD_DAMAGE_OPTION_TYPES: Array = [
	"melee", "ranged", "aoe", "detonate", "convert_surface", "discharge",
	"all_enemies", "meteor_marks", "destroy_illusion", "burst_terrain", "push", "pull",
]

var _actions: int = 0
var _misses: int = 0
var _board: Control
var _engine := Combat.new()
var _card_state: Dictionary = CardState.normalise({})

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	_board = Board.new()
	# Populate the same key inventory and textures as CombatBoardView._load_assets.
	for key: String in Icons.all_icon_keys():
		_board._load_keyword_icon_asset(key)
	_sweep_enemy_intents()
	_sweep_cards()
	_board.free()
	print("QA153 ICON_SWEEP misses=%d actions=%d" % [_misses, _actions])
	quit(0 if _misses == 0 else 1)

func _sweep_enemy_intents() -> void:
	# The shared enemy catalog includes Guardians, dragons and summoned units.
	for id: String in Data.enemies():
		var definition: Dictionary = Data.enemy_def(id)
		var intents: Array = definition.get("intents", [])
		for intent: Dictionary in intents:
			var shown: Dictionary = BossAreas.presentation_intent(id, intent)
			_sweep_actions(id + "/" + str(intent["id"]), shown["actions"])
		var guardian_intents: Array = GuardianRules.encounter_intents({"room_type": "guardian"}, {"type": id}, intents)
		for index: int in range(guardian_intents.size()):
			var intent: Dictionary = guardian_intents[index]
			if intent != intents[index]:
				_sweep_actions(id + "/guardian/" + str(intent["id"]), intent["actions"])

func _sweep_cards() -> void:
	for id: String in Data.cards():
		var card: Dictionary = Data._scale_card_fixed_point(Data.cards()[id])
		_sweep_card(id, card)
		if Data.LegacyStarterCards.DEFINITIONS.has(id):
			_sweep_card(id + "/legacy", Data.card_def(id, true))

func _sweep_card(id: String, card: Dictionary) -> void:
	_sweep_actions(id, card.get("actions", []))
	for keyword: String in ["follow_up", "empower"]:
		if card.has(keyword):
			var options: Dictionary = {"follow_up": keyword == "follow_up", "empowered": keyword == "empower"}
			_sweep_actions(id + "/" + keyword, Keywords.actions_with_modifiers(card, options))

func _sweep_actions(source: String, actions: Array) -> void:
	for index: int in range(actions.size()):
		_sweep_action("%s#%d" % [source, index], actions[index])

func _sweep_action(source: String, action: Dictionary) -> void:
	_actions += 1
	var action_type: String = str(action["type"])
	if Lob.is_lob(action):
		# LobView resolves the current landing damage before handing the mark to
		# the token builder. Target placement does not affect its texture keys.
		action = Lob.presentation_action(_engine, {}, {}, action)
	var enemy_options: Dictionary = {"actor_kind": "enemy"}
	if action_type == "summon_minions":
		enemy_options["summon_arrivals"] = int(action.get("count", 1))
		enemy_options["granted_card_play"] = true
	var missing: Dictionary = {}
	_collect_missing(Icons.tokens_for_action(action, enemy_options), missing)
	_collect_missing(Icons.tokens_for_action(action, _card_options(action, action_type)), missing)
	_collect_missing(Icons.tokens_for_surface_bonus(action), missing)
	_collect_missing(Icons.keyword_rider_rows(action), missing)
	for key: String in missing:
		_misses += 1
		print("QA153 ICON_SWEEP MISS key=%s source=%s action=%s" % [key, source, action_type])

func _card_options(action: Dictionary, action_type: String) -> Dictionary:
	if not CARD_DAMAGE_OPTION_TYPES.has(action_type): return {}
	var damage_action: Dictionary = _engine.blast_action_for_player_action(action)
	if damage_action.is_empty(): damage_action = action
	var damage: int = _engine.final_damage_for_player_action(_card_state, damage_action)
	var modifiers: Array[Dictionary] = _engine.damage_modifiers_for_player_action(_card_state, damage_action)
	return {"final_damage": damage, "tone_base_damage": Display._damage_tone_base_excluding_modifiers(damage, modifiers, damage_action),
		"damage_modifiers": modifiers}

func _collect_missing(value: Variant, missing: Dictionary) -> void:
	if value is Array:
		for child: Variant in value:
			_collect_missing(child, missing)
	elif value is Dictionary:
		# Text and area diagrams have dedicated paint paths before icon lookup.
		if value.has("icon") and value.get("kind", "") not in ["text", "aoe_pattern"]:
			var key: String = str(value["icon"])
			if _board._keyword_icon_textures.get(key) == null: missing[key] = true
		for child: Variant in value.values():
			_collect_missing(child, missing)
