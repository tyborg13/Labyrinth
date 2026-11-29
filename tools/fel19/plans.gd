extends RefCounted
## Each group gets a fresh Continue. The two cards in 8 share one activation.

const GameData = preload("res://scripts/game_data.gd")
const Rites = preload("res://scripts/rite_rules.gd")
const Typed = preload("res://scripts/typed_arrays.gd")
const WALK_RITE := "rite_of_tailwinds"
const WALK_RITE_COPIES := 2
const CASES := {
	"02": [
		[{"id": "4", "next_card": "patch_up", "kind": "kill", "card": "quick_stab", "source": "draw", "tile": Vector2i(4, 3), "limit": 1400}],
		[{"id": "8a", "kind": "self", "card": "patch_up"},
		 {"id": "8b", "kind": "area", "card": "whirlwind_slash"}],
	],
	"05": [
		[{"id": "2", "next_card": "patch_up", "kind": "ranged", "card": "dull_bolt", "source": "draw", "tile": Vector2i(6, 3), "limit": 900}],
		[{"id": "6", "next_card": "patch_up", "kind": "card move", "card": "guarded_step", "tile": Vector2i(5, 3), "limit": 1400}],
	],
	"07": [[{"id": "5", "next_card": "guarded_step", "kind": "self", "card": "brace", "limit": 900}]],
	"11": [
		[{"id": "7a", "next_card": "cinder_patch", "kind": "walk", "tile": Vector2i(2, 6), "tiles": 1, "limit": 900}],
		[{"id": "7b", "next_card": "cinder_patch", "kind": "walk", "tile": Vector2i(6, 7), "tiles": 4, "limit": 1400}],
	],
	"12": [
		[{"id": "1", "next_card": "brace", "kind": "melee", "card": "quick_stab", "source": "draw", "tile": Vector2i(3, 7), "limit": 900}],
		[{"id": "3", "next_card": "brace", "kind": "area", "card": "whirlwind_slash", "limit": 1400}],
	],
}


static func setup(scene: Control, plan: Dictionary) -> String:
	var state: Dictionary = scene._combat_state
	var deck: Dictionary = state["deck"]
	var source: String = plan.get("source", "")
	if not source.is_empty():
		var card: String = plan["card"]
		var index: int = deck[source].find(card)
		if index < 0: return "missing %s in %s" % [card, source]
		# Swap one card with the draw pile. Preserve pile sizes and the inventory.
		var hand: Array[String] = Typed.strings(deck["hand"])
		var draw: Array[String] = Typed.strings(deck[source])
		var replaced: String = hand[0]
		hand[0] = card
		draw[index] = replaced
		deck["hand"] = hand
		deck[source] = draw
		plan["setup"] = "Hand set: %s swapped with %s from draw" % [replaced, card]
	if int(plan.get("tiles", 0)) == 4:
		for count: int in range(WALK_RITE_COPIES):
			if not Rites.start(state, WALK_RITE, GameData.card_def(WALK_RITE)):
				return "could not stage authored movement bonus"
		state["player_movement_capacity"] = scene._combat_engine.player_movement_capacity(state)
		state["player_movement_remaining"] = state["player_movement_capacity"]
		if state["player_movement_remaining"] != plan["tiles"]:
			return "staged movement pool does not match the four-tile walk"
		plan["setup"] = "Movement pool 2 → 4 via two active Rites of Tailwinds"
	if plan.has("setup"):
		scene._invalidate_preview_derived_caches()
		scene._refresh_ui()
	return ""


static func outcome(scene: Control, plan: Dictionary, before: Dictionary, after: Dictionary) -> Dictionary:
	var hit_ids: Array[int]
	var killed_ids: Array[int]
	var enemies_after: Dictionary = {}
	for enemy: Dictionary in after.get("enemies", []):
		enemies_after[enemy["id"]] = enemy
	for enemy: Dictionary in before.get("enemies", []):
		var final: Dictionary = enemies_after.get(enemy["id"], {})
		if int(enemy["hp"]) <= 0: continue
		if int(final.get("hp", 0)) < int(enemy["hp"]) or int(final.get("block", 0)) < int(enemy.get("block", 0)):
			hit_ids.append(int(enemy["id"]))
		if int(final.get("hp", 0)) <= 0: killed_ids.append(int(enemy["id"]))
	var kind: String = plan["kind"]
	var action_types: Array[String]
	for action: Dictionary in scene._combat_engine.card_play_actions(plan.get("card", ""), before):
		action_types.append(str(action.get("type", "")))
	var card_committed: bool = before["deck"]["hand"].count(plan.get("card", "")) > after["deck"]["hand"].count(plan.get("card", ""))
	var hero_before: Dictionary = before["player"]
	var hero_after: Dictionary = after["player"]
	var evidence: String = ""
	match kind:
		"melee", "ranged":
			if card_committed and action_types == [kind] and hit_ids.size() == 1 and killed_ids.is_empty():
				evidence = "%s hit enemy %d" % [kind, hit_ids[0]]
		"area":
			if card_committed and action_types == ["aoe"] and hit_ids.size() >= 2:
				evidence = "area hit enemies %s" % str(hit_ids)
		"kill":
			if card_committed and hit_ids.size() == 1 and killed_ids.size() == 1:
				evidence = "enemy %d died" % killed_ids[0]
		"self":
			var block: int = int(hero_after.get("block", 0)) - int(hero_before.get("block", 0))
			if card_committed and action_types == ["block"] and block > 0:
				evidence = "hero Block increased"
		"card move":
			if card_committed and action_types.has("move") and hero_before["pos"] != hero_after["pos"] and hero_after["pos"] == plan["tile"]:
				evidence = "card moved hero %s → %s" % [hero_before["pos"], hero_after["pos"]]
		"walk":
			var move: Dictionary = after.get("last_player_movement", {})
			var path: Array[Vector2i] = scene._combat_engine.path_for_player_action(before, scene._combat_engine.player_movement_action(before), plan["tile"])
			var segments: Array[Dictionary] = scene.player_move_segments(before, path, {})
			if move.get("action_type") == "move" and move.get("spent") == plan["tiles"] and hero_after["pos"] == plan["tile"] and path.size() == int(plan["tiles"]) + 1 and segments.size() == 1 and segments[0].has("walk"):
				evidence = "walked %d tile(s) %s" % [plan["tiles"], str(path)]
	return {"evidence": evidence, "hits": hit_ids, "kills": killed_ids}
