extends RefCounted

const Shock = preload("res://scripts/shock_rules.gd")
const Compass = preload("res://scripts/enemy_intent_compass.gd")

static func sample(state: Dictionary, owner: Dictionary, label: String) -> void:
	var actions: Array = Shock.warning_actions(owner, owner.get("intent", {}), state)
	actions = actions.filter(func(action: Dictionary) -> bool:
		return action.get("type") not in Compass.MOVEMENT_TYPES and action.get("type") != "veil_blink")
	var status: Array[String]
	for key: String in ["shock", "freeze", "petrify"]:
		if int(owner.get(key, 0)) > 0: status.append(key)
	print("FIX19 COMPASS " + JSON.stringify({
		"unit": owner.get("type"), "case": label, "status": status, "landing": actions,
	}))

static func verify_details_capture(scene: Node) -> bool:
	var board: Control = scene.get("board_view")
	var shown: Dictionary = board.get("presentation")
	for unit: Dictionary in board.call("_visible_units"):
		if unit.get("type") != "slag_mortar" or int(unit.get("shock", 0)) <= 0: continue
		var compass: Array = board.call("_intent_compass_paint_descriptor", unit, shown)
		if bool(shown.get("show_all_enemy_intents", false)) and compass == ["attack", "", true]:
			print("FIX19 DETAILS CAPTURE: Shocked Slag Mortar has the cancelled attack compass")
			return true
	push_error("FIX19 DETAILS CAPTURE: expected the cancelled attack compass for the visible Shocked Slag Mortar.")
	return false
