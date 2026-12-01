extends "res://tools/fel55/pair.gd"
## Exercise the detached enemy reason through real departure boundaries.

const Shutdown = preload("res://scripts/application_shutdown.gd")
const Persistence = preload("res://scripts/run_persistence.gd")
const EXIT_CASES := ["defeat", "victory", "room", "reload", "scene_exit"]
const DEPARTURE_CASES := ["window_close", "save_and_quit", "quit_to_menu"]
const DEPARTURE_START_SECONDS: float = 1.05
const FOLLOW_UP_SECONDS: float = 1.5
const OLD_TITLE := "Tunnel Crawler: Lunge"

var _played: bool

class HeldMenuHandoff extends "res://scripts/run_scene.gd":
	var pending_scene: String = ""

	func _change_scene_to_file(path: String) -> void:
		pending_scene = path

	func release_handoff() -> void:
		if not pending_scene.is_empty(): super._change_scene_to_file(pending_scene)

func _run() -> void:
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	Settings.apply_settings(settings, root, false)
	root.size = Size
	root.content_scale_size = Size
	root.content_scale_factor = 1.0
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--departure"):
		var exit_case: String = args[args.find("--departure") + 1]
		await _run_departure(exit_case, args.has("--boss"))
		return
	_canvas = SubViewport.new()
	_canvas.size = Size
	root.add_child(_canvas)
	await _new_scene()
	var passed: bool = true
	for boss: bool in [false, true]:
		for exit_case: String in EXIT_CASES:
			var ok: bool = await _exercise(exit_case, boss)
			passed = passed and ok
	var restored: bool = await _exercise("natural_expiry", true)
	print("FEL55 EXPIRY title_untouched=%s" % ("PASS" if restored else "FAIL"))
	passed = passed and restored
	_scene.queue_free()
	await process_frame
	quit(0 if passed else 1)

func _new_scene(hold_menu_handoff: bool = false) -> void:
	_scene = load("res://scenes/run_scene.tscn").instantiate()
	if hold_menu_handoff: _scene.set_script(HeldMenuHandoff)
	if _canvas == null:
		root.add_child(_scene)
		current_scene = _scene
	else:
		_canvas.add_child(_scene)
	await _settle()
	_scene.call("_load_run_state", Run.new().create_new_run(Suite.FIXTURE_SEED, Store.default_data()))
	await _settle()
	_banner = _scene.get("action_banner")

func _start_reason(boss: bool) -> bool:
	var state: Dictionary = Suite.state_for(_combat, "immobilized" if boss else "out_of_range")
	if boss: state["enemies"][0]["type"] = BOSS_TYPE
	var run: Dictionary = (_scene.get("_run_state") as Dictionary).duplicate(true)
	run.merge({"mode": "combat", "current_room": Vector2i(1, 0), "current_room_layout": Suite.layout(), "combat_state": state}, true)
	_scene.set("_run_state", run)
	_scene.set("_combat_state", state.duplicate(true))
	_scene.set("_animation_lock", true)
	_scene.call("_mark_combat_preview_state_changed")
	_scene.call("_refresh_ui")
	await _settle()
	_scene.get("_hero_facing").set("enemy_step", {"actor_key": OTHER_ACTOR if boss else "enemy_1"})
	_scene.call("_set_action_banner", OLD_TITLE)
	var entries: Array[Dictionary] = Suite.entries(Suite.callout_steps(_combat, state, Suite.resolve(_combat, state)))
	if entries.size() != 1:
		push_error("FEL55 cancellation fixture requires one resolved reason")
		return false
	_played = false
	_play_reason(state, entries[0])
	_reason = Callouts.overlay(_scene)
	if _reason == null or not _reason.is_visible_in_tree() or _banner.text != OLD_TITLE:
		push_error("FEL55 cancellation fixture requires a visible reason")
		return false
	return true

func _exercise(exit_case: String, boss: bool) -> bool:
	if not await _start_reason(boss): return false
	var run: Dictionary = _scene.get("_run_state")
	match exit_case:
		"defeat": _scene.get("_combat_state")["player"]["hp"] = 0
		"victory": _scene.get("_combat_state")["enemies"][0]["hp"] = 0
		"room": _scene.get("_run_state")["mode"] = "room"
		"reload": _scene.call("_load_run_state", run.duplicate(true))
		"scene_exit": _canvas.remove_child(_scene)
	await process_frame
	var clear_after: bool = not _reason.visible
	await create_timer(FOLLOW_UP_SECONDS, true, false, true).timeout
	if exit_case == "natural_expiry":
		return _played and _banner.is_visible_in_tree() and _banner.text == OLD_TITLE and not _reason.visible
	print("FEL55 CANCEL exit=%s reason=%s reason_after=%s reason_after_1_5s=%s" % [
		exit_case, "boss_immobilized" if boss else "normal", not clear_after, _reason.visible])
	var passed: bool = clear_after and not _reason.visible and _played
	if exit_case == "scene_exit":
		_scene.free()
		await _new_scene()
	return passed

func _run_departure(exit_case: String, boss: bool) -> void:
	if not DEPARTURE_CASES.has(exit_case):
		push_error("Unknown departure case " + exit_case)
		quit(1)
		return
	var menu: bool = exit_case == "quit_to_menu"
	await _new_scene(menu)
	if not await _start_reason(boss):
		quit(1)
		return
	await create_timer(DEPARTURE_START_SECONDS, true, false, true).timeout
	if not _reason.is_visible_in_tree() or _reason.layout.is_empty():
		push_error("Departure fixture missed the drawn reason")
		quit(1)
		return
	# Hold the existing save barrier through the observation. The terminal
	# Back to Menu handler saves synchronously, so that case holds its handoff.
	if not menu: _scene.set("_save_in_progress", true)
	match exit_case:
		"window_close":
			Shutdown.install(root)
			root.close_requested.emit()
		"save_and_quit":
			_scene.call("_open_menu_overlay")
			_scene.call("_on_save_and_quit_pressed")
		"quit_to_menu":
			_scene.call("_on_back_to_menu_pressed")
	var deadline: int = Time.get_ticks_usec() + int(FOLLOW_UP_SECONDS * 1000000.0)
	await process_frame
	var departed: bool = Shutdown.departure_requested(self)
	if not menu: departed = departed and _scene.has_meta(Persistence.DEPARTURE_META)
	else: departed = departed and not (_scene as HeldMenuHandoff).pending_scene.is_empty()
	var after: String = _banner.text
	var reason_after: bool = _reason.visible
	var clean: bool = not reason_after and after == OLD_TITLE
	while Time.get_ticks_usec() < deadline:
		clean = clean and _banner.text == OLD_TITLE and not _reason.visible
		await process_frame
	var later: String = _banner.text
	print("FEL55 CANCEL exit=%s reason=%s reason_after_one_frame=%s reason_after_1_5s=%s title_after=%s title_after_1_5s=%s title_untouched=%s" % [
		exit_case, "boss_immobilized" if boss else "normal", reason_after, _reason.visible, JSON.stringify(after), JSON.stringify(later), clean])
	var passed: bool = departed and clean and _played and later == OLD_TITLE and not _reason.visible
	var status: int = 0 if passed else 1
	if exit_case == "window_close":
		root.get_meta(Shutdown.STATE_META).exit_code = status
		_scene.set("_save_in_progress", false)
		return
	if menu: (_scene as HeldMenuHandoff).release_handoff()
	else: _scene.set("_save_in_progress", false)
	await scene_changed
	quit(status)

func _play_reason(state: Dictionary, entry: Dictionary) -> void:
	await Callouts.play(_scene, state, entry)
	_played = true
