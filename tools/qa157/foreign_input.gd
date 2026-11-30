extends "res://tools/smoke_recording/route.gd"
## Exercise the production route through its first connecting room.

const RouteCombat = preload("res://tools/smoke_recording/route_combat.gd")
const FOREIGN_OFFSET := Vector2(200, 0)
const DIAGNOSTIC_CLICK_CARD: String = "pale_spark"

class WrongHandCombat:
	extends "res://tools/smoke_recording/route_combat.gd"

	func hand_point(_index: int) -> Vector2:
		return super.hand_point(route.hand().find(DIAGNOSTIC_CLICK_CARD))

class ForeignMotion:
	extends Node

	var armed: bool
	var injected: bool
	var between_press_and_release: bool

	func arm() -> void:
		armed = true
		injected = false
		between_press_and_release = false

	func _input(event: InputEvent) -> void:
		if not armed or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.pressed:
			_inject.call_deferred(event.position)
		else:
			between_press_and_release = injected
			armed = false

	func _inject(from: Vector2) -> void:
		var event := InputEventMouseMotion.new()
		event.position = from + FOREIGN_OFFSET
		event.global_position = event.position
		event.relative = FOREIGN_OFFSET
		# An OS move with no physical button held carries an empty mask.
		get_viewport().push_input(event, true)
		injected = true

var injector: ForeignMotion
var probing_hand: bool
var probing_travel: bool
var matches_expectations: bool = true
var filter_enabled: bool = "--filter=off" not in OS.get_cmdline_user_args()

func install_input_filter() -> void:
	if filter_enabled: super.install_input_filter()

func begin_battle() -> void:
	await super.begin_battle()
	if failed or run_state().get("current_room") != OPENING_FIGHT: return
	var driver_combat := RouteCombat.new(self)
	var index: int = hand().find(RouteCombat.OPENING_ATTACK)
	if not require(index >= 0, "Probe opening attack in hand"): return
	if "--force-hand-failure" in OS.get_cmdline_user_args():
		var wrong_click_index: int = hand().find(DIAGNOSTIC_CLICK_CARD)
		if not require(wrong_click_index >= 0 and wrong_click_index != index, "Probe can click a different hand card"): return
		var diagnostic_combat := WrongHandCombat.new(self)
		if await diagnostic_combat.select_mouse(index):
			require(false, "Forced diagnostic failure did not select the other card")
		return
	injector = ForeignMotion.new()
	root.add_child(injector)
	injector.arm()
	probing_hand = true
	var selected_ok: bool = await driver_combat.select_mouse(index)
	probing_hand = false
	var actual: int = driver_combat.selected()
	print_case("hand_select", actual, selected_ok)
	matches_expectations = injector.between_press_and_release and actual == (index if filter_enabled else -1)
	if selected_ok: await driver_combat.cancel_mouse()

func enter_room(destination: Vector2i) -> void:
	probing_travel = destination == TO_CRAGHIDE[0]
	await super.enter_room(destination)
	if not probing_travel or failed: return
	var actual: Vector2i = run_state()["current_room"]
	var arrived: bool = actual == destination
	print_case("map_travel", actual, arrived)
	var expected: Vector2i = destination if filter_enabled else OPENING_FIGHT
	matches_expectations = matches_expectations and injector.between_press_and_release and actual == expected
	print("QA157 %s" % ("PASS" if matches_expectations else "FAIL"))
	failed = true # Stop the parent route after the probe's final case.
	combat = null
	change_scene_to_file("res://scenes/main_menu.tscn")
	await scene_changed
	if not timing.finish(output):
		push_error("QA157 could not write frame cohort receipt")
		quit(1)
		return
	preload("res://scripts/presentation_clock.gd").release_shutdown_callables()
	quit(0 if matches_expectations else 1)

func open_map() -> Control:
	var map: Control = await super.open_map()
	if probing_travel and map != null:
		injector.arm()
	return map

func require(condition: bool, detail: String) -> bool:
	# Record the two expected assertion failures without aborting the route
	# before both cases have run. All other failures remain fatal.
	if not condition and injector != null and injector.between_press_and_release:
		if probing_hand and detail.begins_with("Mouse selected hand card "):
			return false
		if probing_travel and detail.begins_with("Travel to %s timed out" % str(TO_CRAGHIDE[0])):
			return false
	return super.require(condition, detail)

func print_case(case_name: String, actual: Variant, succeeded: bool) -> void:
	if not injector.between_press_and_release:
		push_error("QA157 motion was not injected between press and release: " + case_name)
	print("QA157 FOREIGN case=%s filter=%s result=%s %s" % [
		case_name, "on" if filter_enabled else "off", actual, "PASS" if succeeded else "FAIL"])
