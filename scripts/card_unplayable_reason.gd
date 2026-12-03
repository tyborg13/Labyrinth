extends RefCounted
## Explain a rejected hand play using the same information-safe preview as selection.

static func resolve(engine: RefCounted, state: Dictionary, index: int, preview_for_state: Callable) -> String:
	# Rules queries and counterfactuals share a snapshot, never the committed hand.
	var snapshot: Dictionary = state.duplicate(true)
	if not engine.hand_card_has_play_budget(snapshot, index):
		return "Frozen" if bool(snapshot.get("player_turn_restrictions", {}).get("frozen", false)) else "No Card Plays left"
	var preview: Dictionary = preview_for_state.call(snapshot, index)
	if bool(preview.get("playable", false)):
		return ""
	var actions: Array = preview.get("actions", [])
	if preview.get("reason") == "shocked" or engine.player_card_blocked_by_shock(snapshot, actions):
		return "Shocked: can't attack"
	if bool(snapshot.get("player_turn_restrictions", {}).get("immobilized", false)):
		var mobile: Dictionary = snapshot.duplicate(true)
		mobile["player_turn_restrictions"].erase("immobilized")
		var mobile_preview: Dictionary = preview_for_state.call(mobile, index)
		if bool(mobile_preview.get("playable", false)):
			return "Immobilized: can't move"
	if (preview.get("target_tiles", []) as Array).is_empty():
		for action: Dictionary in actions:
			if engine.player_action_needs_target(action):
				return "No target"
	return "No effect"
