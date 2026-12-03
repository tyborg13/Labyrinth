extends RefCounted
## Runs real viewport inputs at sampled boundaries of the previous card play.
const Cases = preload("res://tools/fel79/cases.gd")
const Inputs = preload("res://tools/fel79/inputs.gd")

var driver: RefCounted
var host: Control
var recipe: Dictionary
var receipt: Dictionary = {}
var lead_uid: int
var next_slot: int
var next_uid: int
var before_step: int = -1
var queued_step: int = -1
var checked_early: bool = false
var initial_hover_pose: Array

func _init(inputs: RefCounted, case_data: Dictionary) -> void:
	driver = inputs
	host = inputs.scene
	recipe = case_data
	var deck: Dictionary = host.get("_combat_state")["deck"]
	var next_card: String = "pale_spark" if recipe["follow"] in ["aim", "cancel", "target-confirm", "cancelled", "illegal"] else "brace"
	next_slot = deck["hand"].find(next_card)
	next_uid = deck["hand_uids"][next_slot]
	lead_uid = deck["hand_uids"][driver.slot]

func record(frame: int, seen: Dictionary) -> void:
	var live: Dictionary = host.get("_combat_state")
	var hand: Array = live["deck"]["hand_uids"]
	var follow: RefCounted = host.get("_card_follow_through")
	var name: String = recipe["follow"]
	var no_execute: bool = name in ["cancelled", "illegal"]
	if receipt.has("input_frame") and not hand.has(lead_uid) and not receipt.has("free_frame"):
		receipt["free_frame"] = frame
	if receipt.has("input_frame") and not receipt.has("response_frame"):
		var responded: bool = false
		match name:
			"hover": responded = seen["hover_index"] == next_slot and seen["visual"]["hand_pose"] != initial_hover_pose
			"board-hover": responded = seen["tile"] == Cases.ADJACENT and seen["enemy_hover"]
			"select-click", "select-key": responded = seen["selected_index"] == next_slot
			"aim": responded = seen["tile"] == Cases.ADJACENT and seen["aim_arrow"]
			"cancel": responded = seen["selected_index"] < 0 and not seen["aim_arrow"]
			"grimoire", "character": responded = seen["menu"]
			_: responded = follow != null and not (follow.get("commit") as Dictionary).is_empty()
		if responded:
			receipt["response_frame"] = frame
			if name in ["confirm", "target-confirm", "cancelled", "illegal"]:
				receipt["selection_retained"] = seen["selected_index"] == next_slot
			if name in ["target-confirm", "cancelled", "illegal"]: receipt["aim_retained"] = seen["aim_arrow"]
	if name in ["confirm", "target-confirm", "cancelled", "illegal"] and not hand.has(lead_uid):
		if not hand.has(next_uid) or int(host.get("_animating_hand_card_index")) == hand.find(next_uid) and host.get("_animation_lock"):
			receipt.get_or_add("execute_frame", frame)
	if name in ["move", "latest"] and float(seen["hero_distance"]) > 0.25:
		receipt.get_or_add("move_frame", frame)
		if name == "move": receipt.get_or_add("execute_frame", frame)
	if name in ["pass-click", "pass-key", "latest"] and host.get("_combat_pacing").get("enemies_active"):
		receipt.get_or_add("execute_frame", frame)
	if name == "cancelled" and receipt.has("cancel_frame") and seen["selected_index"] < 0 and not seen["aim_arrow"]:
		receipt.get_or_add("cancel_response_frame", frame)
	if no_execute and receipt.has("free_frame") and frame >= receipt["free_frame"] + Cases.FOLLOWUP:
		receipt["stayed_unexecuted"] = not receipt.has("execute_frame") and hand.has(next_uid)

func drive(frame: int, seen: Dictionary) -> void:
	var name: String = recipe["follow"]
	if not checked_early and seen["phase"]["hit_stop"] and name == "select-key":
		checked_early = true
		press_next()
		receipt["hit_stop_ignored"] = host.get("_selected_card_index") == driver.slot
	if not bool(host.call("_card_follow_through_open")):
		return
	if receipt.has("input_frame"):
		if frame <= int(receipt["input_frame"]): return
		if name == "cancelled" and not receipt.has("cancel_frame"):
			receipt["cancel_frame"] = frame
			click_at(driver.tile(Cases.ADJACENT), MOUSE_BUTTON_RIGHT)
		if name == "latest" and not receipt.has("latest_frame"):
			receipt["latest_frame"] = frame
			press(KEY_P)
		return
	if name in ["aim", "cancel", "confirm", "target-confirm", "move", "latest", "cancelled", "illegal"] and before_step < 0:
		before_step = frame
		if name in ["move", "latest"]:
			click_at(driver.tile(Cases.HERO))
		else:
			press_next()
		return
	if name in ["cancel", "target-confirm", "cancelled", "illegal"] and queued_step < 0:
		queued_step = frame
		driver.motion(driver.tile(Cases.ADJACENT))
		return
	receipt["input_frame"] = frame
	receipt["within_window"] = true
	match name:
		"hover":
			initial_hover_pose = seen["visual"]["hand_pose"]
			driver.motion(driver.center(driver.card(next_slot)))
		"board-hover", "aim": driver.motion(driver.tile(Cases.ADJACENT))
		"select-click": click_at(driver.center(driver.card(next_slot)))
		"select-key", "confirm": press_next()
		"cancel": press(KEY_ESCAPE)
		"move", "latest": click_at(driver.tile(Cases.WALK_FIRST))
		"pass-click": click_at(driver.center(host.call("_selected_card_forecast_chip")))
		"pass-key": press(KEY_P)
		"target-confirm", "cancelled", "illegal": click_at(driver.tile(Cases.ADJACENT))
		"grimoire", "character": click_at(driver.center(host.get("grimoire_button" if name == "grimoire" else "loadout_button")))

func press_next() -> void:
	press((KEY_1 + next_slot) as Key)

func press(key: Key) -> void:
	var input := Inputs.new(host, driver.board, driver.window)
	input.set_key(key)
	input.deliver()

func click_at(point: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	driver.motion(point)
	driver.click(point, button)

func result(sounds: Array) -> bool:
	if not receipt.has("input_frame") or not receipt.has("response_frame") or not receipt.has("free_frame"): return false
	if int(receipt["response_frame"]) - int(receipt["input_frame"]) > 1 or receipt["input_frame"] >= receipt["free_frame"]: return false
	if receipt.get("selection_retained") == false or receipt.get("aim_retained") == false: return false
	match recipe["follow"]:
		"select-key": return receipt.get("hit_stop_ignored", false)
		"cancelled": return receipt.has("cancel_response_frame") and receipt.get("stayed_unexecuted", false)
		"illegal":
			return receipt.get("stayed_unexecuted", false) and sounds.any(
				func(cue: Dictionary) -> bool: return cue["cue"] == "card.invalid" and abs(int(cue["frame"]) - int(receipt["free_frame"])) <= 1)
		"confirm", "target-confirm", "move", "pass-click", "pass-key", "latest":
			return receipt.get("execute_frame", -1) == receipt["free_frame"] and (recipe["follow"] != "latest" or not receipt.has("move_frame"))
	return true
