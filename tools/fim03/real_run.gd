extends RefCounted
## Case A drives a new descent from the title. The CAP09 policy reads snapshots
## and commits its choices through the production viewport controls.

const RouteInput = preload("res://tools/smoke_recording/route_input.gd")
const RouteCombat = preload("res://tools/smoke_recording/route_combat.gd")
const TypedArrays = preload("res://scripts/typed_arrays.gd")
const Data = preload("res://scripts/game_data.gd")
const SEED: int = 2
const ROOM := Vector2i(1, 1)
const LAYOUT_FRAMES: int = 6
const ACTION_TIMEOUT_FRAMES: int = 1800
const STARTUP_TIMEOUT_FRAMES: int = 5400

var owner: SceneTree
var scene: Node
var driver: RefCounted
var combat: RefCounted
var failed: bool = false

func _init(session: SceneTree) -> void:
	owner = session
	driver = RouteInput.new(owner, false)
	combat = RouteCombat.new(owner)

var root: Window:
	get: return owner.root

func play(reduced: bool = false) -> Dictionary:
	root.set_meta("labyrinth_performance_probe_seed", SEED)
	await owner.start(reduced, true)
	if not await until(func() -> bool: return driver.usable(owner.current_scene.find_child("StartButton", true, false)) if owner.current_scene != null else false, "title Start", STARTUP_TIMEOUT_FRAMES):
		return {}
	await click_named(owner.current_scene, "StartButton")
	if not await until(func() -> bool:
		return is_instance_valid(owner.current_scene) and owner.current_scene.has_method("initial_presentation_is_ready") \
			and owner.current_scene.initial_presentation_is_ready(), "new run", STARTUP_TIMEOUT_FRAMES):
		return {}
	scene = owner.current_scene
	owner.scene = scene
	if not require(scene._run_state.get("seed") == SEED, "production title installed the chosen seed"):
		return {}
	if not await _enter_first_fight():
		return {}
	await owner.still("combat")
	var loot: Dictionary = _find_gear()
	if not require(not loot.is_empty(), "occupied-slot pickup on the generated board"):
		return {}
	var id: String = loot["equipment_id"]
	var slot: String = Data.equipment_slot(id)
	print("FIM03 REAL_RUN seed=%d room=%s gear=%s slot=%s" % [SEED, ROOM, id, slot])
	if not await combat.move_hero(loot["pos"]):
		return {}
	if not require((battle().get("collected_equipment", []) as Array).has(id) and owner.prompt() == null,
			"walk collects generated gear during the fight"):
		return {}
	await owner.still("picked_up")
	owner.process_frame.connect(_observe_victory)
	await combat.finish_fight()
	owner.process_frame.disconnect(_observe_victory)
	if not require(not failed and mode() == "reward" and saw_victory, "real fight reached rewards after its victory beat"):
		return {}
	if not await owner.close_rewards():
		return {}
	return {"equipment_id": id, "slot": slot}

func _enter_first_fight() -> bool:
	while scene._dialogue_active:
		var bar: Control = scene._dialogue_choice_bar
		if scene._dialogue_text_complete and bar.is_visible_in_tree() and bar.get_child_count() > 0:
			await driver.click(driver.point(bar.get_child(0)))
		else:
			var overlay: Control = scene._dialogue_overlay
			await driver.click(overlay.get_global_transform_with_canvas() * Vector2(16, 16))
		await frames(LAYOUT_FRAMES)
	if not scene._large_map_scrim.visible:
		await driver.click(driver.point(scene._section_map_hud_button))
	if not await until(func() -> bool: return scene._large_map_scrim.visible, "opening map"):
		return false
	await frames(LAYOUT_FRAMES)
	var map: Control = scene._large_map_view
	var rects: Dictionary = map.selectable_room_global_rects(TypedArrays.vector2i([ROOM]))
	if not require(map.can_activate_room(ROOM) and rects.has(ROOM), "chosen opening fight is reachable through the map"):
		return false
	await driver.click((rects[ROOM] as Rect2).get_center())
	if not await until(func() -> bool: return mode() == "pre_battle" and scene._pre_battle_scrim.visible, "pre-battle dossier"):
		return false
	await frames(LAYOUT_FRAMES)
	await click_named(scene, "PreBattleStartButton")
	return await until(combat_ready, "initial hand")

func _find_gear() -> Dictionary:
	var targets: Array[Vector2i] = scene._combat_engine.player_movement_targets(battle())
	for loot: Dictionary in battle().get("loot", []):
		if loot.get("kind") != "equipment" or not targets.has(loot["pos"]): continue
		var slot: String = Data.equipment_slot(loot["equipment_id"])
		if not str(scene._run_state["equipped_equipment"].get(slot, "")).is_empty():
			return loot
	return {}

var saw_victory: bool = false

func _observe_victory() -> void:
	if not saw_victory and scene._post_combat_victory_overlay.visible:
		saw_victory = true
		await owner.still("victory")

func require(condition: bool, detail: String) -> bool:
	if not condition and not failed:
		failed = true
		owner.check(false, detail)
	return condition

func frames(count: int) -> void:
	for _frame: int in range(count):
		await owner.process_frame

func until(predicate: Callable, detail: String, limit: int = ACTION_TIMEOUT_FRAMES) -> bool:
	for _frame: int in range(limit):
		if failed: return false
		if predicate.call(): return true
		await owner.process_frame
	return require(false, "timed out waiting for " + detail)

func click_named(parent: Node, node_name: String) -> void:
	var target: Control = parent.find_child(node_name, true, false) as Control
	if require(driver.usable(target), "input target " + node_name):
		await driver.click(driver.point(target))

func mode() -> String:
	return str(scene._run_state.get("mode", ""))

func battle() -> Dictionary:
	return scene._combat_state

func hand() -> Array:
	return battle().get("deck", {}).get("hand", [])

func combat_ready() -> bool:
	return mode() == "combat" and not scene._animation_lock and not scene._opening_hand_draw_in_progress \
		and not scene._dialogue_active and scene._hand_layout_pending_revision < 0 \
		and scene._combat_engine.is_player_turn(battle())
