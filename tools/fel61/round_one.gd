extends RefCounted

const Floats = preload("res://scripts/floating_combat_text.gd")
const Navigation = preload("res://scripts/controller_navigation.gd")
const Keywords = preload("res://scripts/card_keyword_rules.gd")
const STILL_SECONDS: float = 3.0
const TERRAIN_KEY: String = "terrain_fel61_crate"
const PAN_DELTA := Vector2(1.0, 0.0)

var route
var board: Control
var scene: Node

func _init(owner: SceneTree) -> void:
	route = owner
	board = route.evidence.board
	scene = route.scene

func paths() -> void:
	var actor: Dictionary = _visible_enemies()[0]
	var key: String = actor["key"]
	await route.combat.aim(actor["pos"])
	if not await _hold_closed(actor): return
	# Stationary samples and stick noise are not fresh input.
	route.driver.motion(route.driver.position)
	_axis(Navigation.CURSOR_DEADZONE * 0.5)
	_button(false)
	await route.create_timer(STILL_SECONDS).timeout
	if not route.require(_closed(key) and route.evidence.move_text(key) == "HIDDEN", "Resting pointer after three seconds"): return
	print("FEL61 STILL resting_pointer=HIDDEN")

	var rail: Control
	for slot: Control in scene._turn_order_bar.get_children():
		if slot.get_meta("rd05_actor_key", "") == key and route.driver.usable(slot):
			rail = slot
			break
	if not route.require(is_instance_valid(rail), "Visible rail portrait"): return
	route.driver.motion(route.driver.point(rail))
	await route.frames(route.LAYOUT_FRAMES)
	if not route.require(scene._turn_order_hovered_enemy_key == key and _drawn(key), "Rail mouse enter reopens move text"): return

	route.driver.motion(route.POINTER_AWAY)
	await route.frames(route.LAYOUT_FRAMES)
	scene._set_show_all_enemy_intents(true)
	var card: int = route.hand().find("dull_bolt")
	scene._on_card_drag_started(card, route.combat.hand_point(card))
	if not await _hold_closed(actor): return
	await route.combat.aim(actor["pos"])
	if not route.require(scene._drag_targeting_active and _drawn(key), "RunScene card-drag hover reopens move text"): return
	scene._cancel_drag_play()
	await route.frames(route.LAYOUT_FRAMES)

	if not await _hold_closed(actor): return
	var pan := InputEventPanGesture.new()
	pan.position = route.combat.tile_point(actor["pos"])
	pan.delta = PAN_DELTA
	route.root.push_input(pan, true)
	await route.frames(route.LAYOUT_FRAMES)
	if not route.require(_drawn(key), "Trackpad pan reopens move text"): return
	board.reset_navigation()
	scene._set_show_all_enemy_intents(false)
	route.driver.motion(route.POINTER_AWAY)
	await route.frames(route.LAYOUT_FRAMES)

	# The opening schedule can have no empty threatening tile. Stage a held
	# mark on the same board and let normal reverse-hover resolution find it.
	var committed: Dictionary = route.battle()
	var marked: Dictionary = committed.duplicate(true)
	var marked_tile: Vector2i = _empty_board_tile()
	if not route.require(marked_tile.x >= 0, "An empty board tile for reverse threat inspection"): return
	for enemy: Dictionary in marked["enemies"]:
		if int(enemy["id"]) == int(actor["id"]): enemy["icefall_tiles"] = [marked_tile]
	scene._combat_state = marked
	scene._refresh_stage_view()
	if not await _hold_closed(actor): return
	await route.combat.aim(marked_tile)
	if not route.require((board.presentation.get("expanded_enemy_actor_keys", []) as Array).has(key) and _drawn(key), "Reverse threat hover reopens move text"): return
	scene._combat_state = committed
	scene._refresh_stage_view()

	scene._set_show_all_enemy_intents(true)
	if not await _hold_closed(actor): return
	route._send_focus_key()
	await route.frames(route.LAYOUT_FRAMES)
	if not route.require(_drawn(key), "Pressed key reopens move text"): return
	if not await _hold_closed(actor): return
	# Each axis under the deadzone, the stick past it (the review's diagonal case).
	_axis(0.2)
	_axis(0.2, JOY_AXIS_RIGHT_Y)
	await route.frames(route.LAYOUT_FRAMES)
	if not route.require(_drawn(key), "Diagonal stick past navigation deadzone reopens move text"): return
	_axis(0.0)
	_axis(0.0, JOY_AXIS_RIGHT_Y)
	if not await _hold_closed(actor): return
	_axis(1.0)
	await route.frames(route.LAYOUT_FRAMES)
	if not route.require(_drawn(key), "Stick past navigation deadzone reopens move text"): return
	_axis(0.0)
	if not await _hold_closed(actor): return
	_button(true)
	await route.frames(route.LAYOUT_FRAMES)
	if not route.require(_drawn(key), "Pressed joypad button reopens move text"): return
	_button(false)
	scene._set_show_all_enemy_intents(false)
	route.driver.motion(route.POINTER_AWAY)
	await route.frames(route.LAYOUT_FRAMES)
	print("FEL61 PATHS rail_hover=DRAWN card_drag_hover=DRAWN pan=DRAWN reverse_threat=DRAWN key=DRAWN joypad=DRAWN")

func owners_and_lifetimes() -> void:
	var enemies: Array[Dictionary] = _visible_enemies()
	var actor: Dictionary = enemies[0]
	var neighbor: Dictionary = enemies[1]
	var key: String = actor["key"]
	var other_key: String = neighbor["key"]
	var saved: Dictionary = route.run_state().duplicate(true)
	var state: Dictionary = route.battle().duplicate(true)
	scene._set_show_all_enemy_intents(true)
	await route.frames(route.LAYOUT_FRAMES)
	var shown: Dictionary = board.presentation.duplicate()
	# An ally guard took effect before its recipient moved away. Another enemy
	# now occupies the number's old tile.
	var blocked: Array[Dictionary] = scene._floating_texts_for_step({"kind": "block",
		"actor_key": other_key, "targets": [{"actor_key": key, "tile": neighbor["pos"], "amount": route.SAMPLE_GAIN}]})
	route._submit(board, shown.merged({"floating_texts": blocked}, true))
	await route.frames(route.LAYOUT_FRAMES)
	if not route.require(blocked[0]["unit_anchor_key"] == key and board._closed_enemy_move_text_keys.keys() == [key]
		and route.evidence.move_text(key) == "HIDDEN" and _drawn(other_key), "Block belongs to the moved recipient"): return
	route._submit(board, shown)
	route._send_focus_key()
	var terrain: Array[Dictionary] = scene._floating_texts_for_terrain_losses([{"key": TERRAIN_KEY, "tile": neighbor["pos"], "hp_loss": route.SAMPLE_GAIN}])
	route._submit(board, shown.merged({"floating_texts": terrain}, true))
	await route.frames(route.LAYOUT_FRAMES)
	if not route.require(terrain[0]["unit_anchor_key"] == TERRAIN_KEY and _state_empty() and _drawn(other_key), "Terrain feedback keeps its terrain owner on an occupied tile"): return
	route._submit(board, shown)
	if not _check_producers(actor, state): return
	print("FEL61 OWNER block_after_move=%s terrain_on_occupied=%s" % [key, TERRAIN_KEY])

	var popup: Dictionary = _popup(actor)
	var live: Dictionary = shown.merged({"floating_texts": [popup]}, true)
	route._submit(board, live)
	if not route.require(board._live_enemy_number_keys.has(key), "Live key exists before leaving encounter"): return
	var room: Dictionary = state.duplicate(false)
	room.erase("fight_seed")
	room["enemies"] = []
	route._submit(board, live, room)
	if not route.require(_state_empty(), "Unseeded room drops all keys, even with a stale popup"): return
	route._submit(board, shown, state)
	if not await _hold_closed(actor): return
	scene._load_run_state(saved)
	scene._close_dialogue()
	await route.frames(route.LAYOUT_FRAMES)
	if not route.require(board.combat_state.get("fight_seed") == state.get("fight_seed") and _state_empty(), "Same-seed load drops the previous actor's key"): return
	shown = board.presentation.duplicate()
	var summoned: Dictionary = state.duplicate(true)
	var dead: Dictionary = summoned.duplicate(true)
	for enemy: Dictionary in dead["enemies"]:
		if int(enemy["id"]) == int(actor["id"]):
			enemy["hp"] = 0
			enemy["summoned"] = true
	for enemy: Dictionary in summoned["enemies"]:
		if int(enemy["id"]) == int(actor["id"]): enemy["summoned"] = true
	live = shown.merged({"floating_texts": [popup]}, true)
	route._submit(board, live, summoned)
	if not route.require(board._live_enemy_number_keys.has(key), "Living summon owns its popup"): return
	route._submit(board, live, dead)
	if not route.require(_state_empty(), "Dead summon is pruned on roster change with unchanged texts"): return
	route._submit(board, shown, state)
	scene._set_show_all_enemy_intents(false)
	print("FEL61 LEAK unseeded_room closed=0 same_seed_reload closed=0 dead_summons closed=0")

func _check_producers(actor: Dictionary, state: Dictionary) -> bool:
	var key: String = actor["key"]
	for kind: String in ["block", "stoneskin", "heal", "status"]:
		var entries: Array[Dictionary] = scene._floating_texts_for_step({"kind": kind, "actor_key": key,
			"tile": actor["pos"], "amount": route.SAMPLE_GAIN, "text": "+%d" % route.SAMPLE_GAIN})
		if not route.require(entries.size() == 1 and entries[0].get("unit_anchor_key") == key, kind + " popup owns its enemy"): return false
	var before: Dictionary = state.duplicate(false)
	before["turn_flags"] = {}
	var after: Dictionary = before.merged({"turn_flags": {Keywords.STAGGER_TURN_FLAG: {str(actor["id"]): route.SAMPLE_GAIN}}}, true)
	var staggers: Array[Dictionary] = scene._stagger_floating_texts(before, after)
	if not route.require(staggers.size() == 1 and staggers[0].get("unit_anchor_key") == key, "Stagger popup owns its enemy"): return false
	var sequence: int = int(before.get("surface_event_sequence", 0)) + 1
	var mantle_after: Dictionary = before.merged({"surface_events": [{"kind": "crystal_mantle_broken", "id": int(actor["id"]),
		"tile": actor["pos"], "prevented_damage": 7, "layers_remaining": 1, "sequence": sequence}]}, true)
	var mantle: Array[Dictionary]
	for entry: Dictionary in scene._player_action_floating_texts(before, mantle_after):
		if str(entry.get("text", "")).begins_with("Mantle") or str(entry.get("text", "")).ends_with("prevented"): mantle.append(entry)
	if not route.require(mantle.size() == 2 and mantle.all(func(entry: Dictionary) -> bool: return entry.get("unit_anchor_key") == key), "Mantle popups own their dragon"): return false
	var capacitor: Dictionary = {"id": int(actor["id"]), "type": "storm_capacitor", "pos": actor["pos"], "grounded_seq": 0}
	var grounded: Array[Dictionary] = preload("res://scripts/enemy_mechanics/capacitor_view.gd").grounded_texts({"enemies": [capacitor]},
		{"enemies": [capacitor.merged({"grounded_seq": 1}, true)]})
	return route.require(grounded.size() == 1 and grounded[0].get("unit_anchor_key") == key, "Grounded popup owns its enemy")

func _hold_closed(actor: Dictionary) -> bool:
	var shown: Dictionary = board.presentation.duplicate()
	route._submit(board, shown.merged({"floating_texts": [_popup(actor)]}, true))
	await route.frames(route.LAYOUT_FRAMES)
	route._submit(board, shown)
	await route.frames(route.LAYOUT_FRAMES)
	return route.require(_closed(actor["key"]) and route.evidence.move_text(actor["key"]) == "HIDDEN", "Popup has ended and text stays closed before fresh input")

func _popup(actor: Dictionary) -> Dictionary:
	return Floats.resource_entry("heal", actor["pos"], route.SAMPLE_GAIN, {"unit_anchor_key": actor["key"]})

func _visible_enemies() -> Array[Dictionary]:
	var result: Array[Dictionary]
	for unit: Dictionary in board._visible_units():
		if unit.get("role") == "enemy" and not (unit.get("intent", {}) as Dictionary).is_empty():
			result.append(unit)
	return result

func _empty_board_tile() -> Vector2i:
	for tile: Vector2i in board.controller_navigable_tiles():
		if tile != route.battle()["player"]["pos"] and not scene._state_has_visible_enemy_at_tile(route.battle(), tile):
			return tile
	return Vector2i(-1, -1)

func _axis(value: float, axis: JoyAxis = JOY_AXIS_RIGHT_X) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	route.root.push_input(event, true)

func _button(pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_GUIDE
	event.pressed = pressed
	route.root.push_input(event, true)

func _closed(key: String) -> bool:
	return board._closed_enemy_move_text_keys.has(key) and not board._live_enemy_number_keys.has(key)

func _drawn(key: String) -> bool:
	return not board._closed_enemy_move_text_keys.has(key) and route.evidence.move_text(key) == "DRAWN"

func _state_empty() -> bool:
	return board._closed_enemy_move_text_keys.is_empty() and board._live_enemy_number_keys.is_empty()
