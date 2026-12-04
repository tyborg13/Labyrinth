extends SceneTree
## Differential witness for real Lightning rooms, stored marks and the hero hand.

const Rooms = preload("storm_rooms.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const IntentBadges = preload("res://scripts/intent_badges.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const RunScene = preload("res://scripts/run_scene.gd")
const RuleView = preload("res://scripts/battlefield_rule_view.gd")
const LobView = preload("res://scripts/enemy_mechanics/lob_view.gd")
const WindView = preload("res://scripts/enemy_mechanics/wind_view.gd")
const Tooltips = preload("res://scripts/board_tile_tooltip.gd")
const Store = preload("res://scripts/progression_store.gd")
const Mortar = preload("res://tests/suites/en04_enemies_suite.gd")
const ActorTime := 0
const HeroTime := 1
const OtherActorTime := 100
const OpenSightRadius := 99
const HeroHealGap := 8
const IllusionHealth := 3
const PreparedCharge := 2
const DischargeCharge := 3
const SkyboltCard := "skybolt"
const SurvivingTargetHealth := 16
const StatusDuration := 1
const Run = preload("res://scripts/run_engine.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Title = preload("res://tools/fix19/title_flow.gd")
const BoardSize := Vector2i(1920, 1080)
const ExtraCards := ["patch_up", "guarded_step", "caltrops", "quick_stab", "chain_lock", "smelling_salts", "waning_pulse", "changing_winds"]

var engine := Combat.new()
var badges := IntentBadges.new()
var scene: Node
var board: Control
var _save_dir: String
var _native: bool

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_native = DisplayServer.get_name() != "headless"
	_save_dir = OS.get_environment("QA163_OUTPUT")
	if not _save_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(_save_dir)
		Store.set_storage_path(_save_dir.path_join("profile.json"))
		Store.set_run_storage_path(_save_dir.path_join("run.save"))
		Settings.set_storage_path(_save_dir.path_join("settings.json"))
		Analytics.set_storage_dir(_save_dir.path_join("analytics"))
		var settings: Dictionary = Settings.default_settings()
		settings["ui_scale"] = 1.0
		settings["display_mode"] = Settings.DISPLAY_WINDOWED
		Settings.save_settings(settings)
	if not _native:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	root.size = BoardSize
	root.content_scale_size = BoardSize
	root.content_scale_factor = 1.0
	_run.call_deferred()

func _run() -> void:
	scene = RunScene.new()
	scene.set("_combat_engine", engine)
	board = Board.new()
	var rooms: Dictionary = Rooms.collect(engine)
	for id: String in Rooms.StormUnits:
		if not rooms.has(id):
			_emit("missing_room", {"unit": id})
			continue
		var room: Dictionary = rooms[id]
		var run: Dictionary = room["run"]
		var index: int = room["index"]
		var battle: Dictionary = run["combat_state"]
		_emit("room", {"unit": id, "seed": room["seed"], "coord": str(room["coord"]),
			"depth": room["depth"], "kind": room["kind"], "encounter": room["encounter"],
			"roster": battle["enemies"].map(func(enemy: Dictionary) -> String: return enemy["type"])})
		for intent: Dictionary in Data.enemy_def(id)["intents"]:
			_intent_case(battle, index, room, intent)
		_apply_authored_shock(battle, index, room)
		if id == "arc_thrall": _hand(battle, index)
	await _marks(rooms.get("arc_thrall", {}).get("run", {}))
	_wind()
	board.free()
	scene.free()
	print("QA163 SHOCK COMPLETE rooms=%d/%d" % [rooms.size(), Rooms.StormUnits.size()])
	quit(0 if rooms.size() == Rooms.StormUnits.size() else 1)

func _apply_authored_shock(original: Dictionary, index: int, room: Dictionary) -> void:
	var state: Dictionary = original.duplicate(true)
	state["umbra"] = (state.get("umbra", {}) as Dictionary).duplicate(true)
	state["umbra"]["radius"] = OpenSightRadius
	state["current_actor"] = engine._player_actor_entry(ActorTime, 0)
	state["player_turn_restrictions"]["shocked"] = false
	var owner: Dictionary = state["enemies"][index]
	# A Wisp must survive the authored hit so its next activation can be observed.
	owner["hp"] = maxi(int(owner["hp"]), SurvivingTargetHealth)
	owner["max_hp"] = maxi(int(owner["max_hp"]), SurvivingTargetHealth)
	if owner.get("type") in ["arc_thrall", "storm_capacitor", "lightning_wisp"]:
		_move_hero_to_contact(state, owner)
	if owner.get("type") == "storm_capacitor": owner["charge"] = DischargeCharge
	var action: Dictionary = engine.card_play_actions(SkyboltCard, state)[0]
	var target_legal: bool = engine.valid_targets_for_player_action(state, action).has(owner["pos"])
	var hit: Dictionary = engine.apply_player_action(state, action, owner["pos"])
	var target: Dictionary = hit["enemies"][index]
	_emit("shock_application", {"unit": owner["type"], "turn": state.get("turn"),
		"from": SkyboltCard, "legal": target_legal, "hp": [owner["hp"], target["hp"]], "shock": target.get("shock"),
		"charge": [owner.get("charge"), target.get("charge")], "intent": target.get("intent", {}).get("id"),
		"immunities": Data.enemy_status_immunities(str(owner["type"]))})
	if int(target["hp"]) > 0: _sample(hit, index, "after_skybolt", room)

func _intent_case(original: Dictionary, index: int, room: Dictionary, intent: Dictionary) -> void:
	var neutral: Dictionary = original.duplicate(true)
	var owner: Dictionary = neutral["enemies"][index]
	# Keep native arena and scaling. Lift concealment so each forecast is public.
	neutral["umbra"]["radius"] = OpenSightRadius
	owner["intent"] = engine._surface_prepare_enemy_intent(neutral, owner, intent.duplicate(true))
	if owner["type"] in ["arc_thrall", "lightning_wisp", "storm_capacitor"]:
		_move_hero_to_contact(neutral, owner)
	if owner["type"] == "storm_capacitor" and intent["id"] == "discharge":
		owner["charge"] = PreparedCharge
	if intent["id"] in ["call_the_spark", "last_eclipse"]:
		# Leave an empty helper slot to exercise a successful summon.
		for helper: Dictionary in neutral["enemies"]:
			if helper["id"] != owner["id"]: helper["hp"] = 0
	if intent["id"] in ["peal", "tempest_breath", "blinding_arc", "discharge"]:
		engine.BoardSurfaceRules.place(neutral, neutral["player"]["pos"], "electrified")
		if intent["id"] == "discharge":
			for tile: Vector2i in [owner["pos"], owner["pos"] + Vector2i.RIGHT, owner["pos"] + Vector2i.LEFT]:
				engine.BoardSurfaceRules.place(neutral, tile, "electrified")
	for status: String in ["normal", "shock"]:
		var trial: Dictionary = neutral.duplicate(true)
		var injected_immune: bool = status == "shock" and owner["type"] == "zekarion"
		if status == "shock" and not injected_immune: trial["enemies"][index]["shock"] = StatusDuration
		_sample(trial, index, "immune_control" if injected_immune else status, room)
		if status == "shock":
			# Read the actual next rolled intent rather than reinstalling this one.
			var after: Dictionary = engine.resolve_enemy_turn_with_steps(trial, index)["state"]
			if int(after["player"]["hp"]) > 0 and int(after["enemies"][index]["hp"]) > 0:
				_sample(after, index, "after_shock", room)

func _move_hero_to_contact(state: Dictionary, owner: Dictionary) -> void:
	for delta: Vector2i in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
		var tile: Vector2i = owner["pos"] + delta
		if not engine.PathUtils.is_passable(state["grid"], tile): continue
		if state["enemies"].any(func(enemy: Dictionary) -> bool: return enemy["pos"] == tile): continue
		state["player"]["pos"] = tile
		return

func _sample(state: Dictionary, index: int, label: String, room: Dictionary) -> void:
	var owner: Dictionary = state["enemies"][index]
	var promise: Dictionary = _promise(state, index)
	var direct: Dictionary = engine.resolve_enemy_turn_with_steps(state, index)
	var after: Dictionary = direct["state"]
	var live: Dictionary = after["enemies"][index]
	var isolated: Dictionary = state.duplicate(true)
	var queue: Array[Dictionary]
	for entry: Dictionary in isolated.get("turn_queue", []):
		if entry.get("kind") == "player": continue
		entry["time"] = ActorTime if int(entry.get("enemy_id", -1)) == int(owner["id"]) else OtherActorTime
		queue.append(entry)
	queue.append(engine._player_actor_entry(HeroTime, 0))
	isolated["turn_queue"] = queue
	isolated["current_actor"] = {}
	var forecast: Dictionary = engine.preview_revealed_enemy_actions_before_player_turn_with_steps(isolated, true)
	var summary: Dictionary = scene.call("_pass_preview_summary_for_phase_result", isolated, forecast)
	var forecast_entries: Array = scene.call("_pass_preview_forecast_entries", summary)
	var replay: Dictionary = engine.advance_to_next_player_turn_with_steps(isolated)
	_emit("activation", {"unit": owner["type"], "seed": room.get("seed"), "depth": room.get("depth"),
		"turn": state.get("turn"), "case": label, "intent": owner.get("intent", {}).get("id"),
		"hero_tile": str(state["player"]["pos"]), "visible": engine.is_enemy_visible_to_player(state, owner),
		"promised": promise, "landed": _steps(direct["steps"]),
		"hp_loss": int(state["player"]["hp"]) - int(after["player"]["hp"]),
		"move": [str(owner["pos"]), str(live["pos"])], "charge": [owner.get("charge"), live.get("charge")],
		"enemy_count": [state["enemies"].size(), after["enemies"].size()],
		"living_enemies": [state["enemies"].filter(_is_alive).size(), after["enemies"].filter(_is_alive).size()], "pass": _steps(forecast["steps"]),
		"pass_hp": forecast["state"]["player"]["hp"], "queue_hp": replay["state"]["player"]["hp"],
		"queue_landed": _steps(replay["steps"]), "pass_entries": forecast_entries.map(func(entry: Dictionary) -> Variant: return entry.get("text")),
		"end_hero": str(after["player"]["pos"]), "shock_after": live.get("shock"), "wind_after": str(after.get("wind", {}))})

func _promise(state: Dictionary, index: int) -> Dictionary:
	board.set("combat_state", state)
	var visible: Array = scene.call("_visible_enemy_threat_previews", state)
	var ids: Array[int]
	for owner: Dictionary in state["enemies"]:
		if engine.is_enemy_visible_to_player(state, owner): ids.append(owner["id"])
	var compasses: Dictionary = scene.call("_enemy_intent_compass_descriptors", state, ids)
	board.set("presentation", {"enemy_threat_previews": visible, "enemy_intent_compasses": compasses,
		"show_all_enemy_intents": true})
	var owner: Dictionary = state["enemies"][index]
	var actor: String = "enemy_%d" % owner["id"]
	var unit: Dictionary = owner
	for shown: Dictionary in board.call("_visible_units"):
		if shown.get("key") == actor:
			unit = shown
			break
	var threats: Dictionary = engine.enemy_threat_tiles(state, index)
	var rows: Array = board.call("_intent_rows_for_unit", unit, unit.get("intent", {}))
	var tokens: Array
	for row: Array in rows:
		for token: Dictionary in row:
			tokens.append([token.get("icon"), token.get("text"), token.get("value")])
	var wind: Dictionary = WindView.forecast(board)
	var rest: Dictionary = badges.presentation_for_state(engine, state, state)
	var badge: Dictionary = {}
	for shown: Dictionary in rest.get("badges", []):
		if shown.get("key") != actor: continue
		badge = {"icon": shown.get("icon"), "number": shown.get("number"), "cancelled": shown.get("cancelled"),
			"danger": shown.get("danger"), "rule_icon": shown.get("rule_icon")}
		break
	var painted_compass: Array = board.call("_intent_compass_paint_descriptor", unit, board.get("presentation"))
	return {"rest_badge": badge, "details_compass": painted_compass, "compass": compasses.get(actor), "wind": str(wind.get("wind", {})), "red": str(threats.get("projected_attack", [])), "reach": str(threats.get("attack", [])),
		"destination": str(threats.get("projected_destination", "")), "summons": str(threats.get("summon", [])),
		"rows": tokens, "tooltip": board.enemy_intent_tooltip(actor), "bound": str(RuleView._due_tiles(state)),
		"lob": str(LobView.marks(board).keys()), "tile_tips": str(Tooltips.mark_entries(board).keys())}

func _is_alive(unit: Dictionary) -> bool:
	return int(unit.get("hp", 0)) > 0

func _steps(steps: Array) -> Array:
	var result: Array
	for step: Dictionary in steps:
		result.append([step.get("kind"), step.get("action_type"), step.get("intent_id"),
			step.get("no_action_reason"), step.get("direct_hit"), step.get("damage")])
	return result

func _hand(battle: Dictionary, index: int) -> void:
	var cards: Array = (battle["deck"]["hand"] as Array).duplicate()
	for extra: String in ExtraCards:
		if not cards.has(extra): cards.append(extra)
	var contact: Dictionary = battle.duplicate(true)
	var thrall: Dictionary = contact["enemies"][index]
	_move_hero_to_contact(contact, thrall)
	for intent: Dictionary in Data.enemy_def("arc_thrall")["intents"]:
		if intent["id"] == "arc_jab":
			thrall["intent"] = engine._surface_prepare_enemy_intent(contact, thrall, intent)
			break
	var hit: Dictionary = engine.resolve_enemy_turn_with_steps(contact, index)["state"]
	_emit("hero_shock_source", {"unit": "arc_thrall", "turn": contact.get("turn"),
		"hp_before": contact["player"]["hp"], "hp_after": hit["player"]["hp"], "shock": hit["player"].get("shock")})
	var next: Dictionary = engine.prepare_next_player_turn(hit)
	for card: String in next["deck"]["hand"]:
		if not cards.has(card): cards.append(card)
	for card: String in cards:
		var trial: Dictionary = next.duplicate(true)
		if card == "changing_winds":
			for tile: Vector2i in engine.PathUtils.reachable_tiles(trial["grid"], trial["player"]["pos"], 1):
				if trial["enemies"].any(func(enemy: Dictionary) -> bool: return enemy["pos"] == tile): continue
				trial = engine._create_illusion(trial, tile, IllusionHealth)
				break
		trial["umbra"]["radius"] = OpenSightRadius
		trial["player"]["hp"] = maxi(1, int(trial["player"]["max_hp"]) - HeroHealGap)
		trial["deck"]["hand"] = [card]
		trial["deck"].erase(engine.HandInstances.UIDS)
		var clean: Dictionary = trial.duplicate(true)
		clean["player"]["shock"] = 0
		clean["player_turn_restrictions"]["shocked"] = false
		var unshocked: Dictionary = _play(clean, index, card)
		var shocked: Dictionary = _play(trial, index, card)
		_emit("hand", {"card": card, "turn": trial.get("turn"), "normal": unshocked, "shock": shocked})

func _play(state: Dictionary, index: int, card: String) -> Dictionary:
	var hand: Dictionary = scene.call("_card_playability_for_state", state, 0)
	var playable: bool = bool(hand.get("printed_playable", false))
	var prepared: Dictionary = engine.prepare_player_card(state, 0)
	var actions: Array = engine.card_play_actions(card, prepared)
	var results: Array
	if playable:
		for action: Dictionary in actions:
			if not engine.player_action_can_resolve(prepared, action):
				results.append([action.get("type"), "cannot resolve"])
				continue
			var target := Vector2i(-1, -1)
			if engine.player_action_needs_target(action):
				var tiles: Array[Vector2i] = engine.valid_targets_for_player_action(prepared, action)
				if tiles.is_empty():
					results.append([action.get("type"), "no target"])
					continue
				var enemy: Vector2i = prepared["enemies"][index]["pos"]
				target = enemy if tiles.has(enemy) else tiles.front()
			prepared = engine.apply_player_action(prepared, action, target)
			results.append([action.get("type"), str(target)])
		prepared = engine.finish_player_card(prepared, 0)
	return {"playable": playable, "resolutions": results, "hp": prepared["player"]["hp"],
		"block": prepared["player"]["block"], "pos": str(prepared["player"]["pos"]),
		"shock_restriction": prepared["player_turn_restrictions"].get("shocked"),
		"enemy_hp": prepared["enemies"][index]["hp"], "hand": prepared["deck"]["hand"]}

func _marks(run: Dictionary) -> void:
	var start: Dictionary = Mortar.fixture(engine, "slag_mortar")
	start["enemies"][0]["intent"] = Mortar.intent("slag_mortar", "lob_slag")
	var prevented: Dictionary = start.duplicate(true)
	prevented["enemies"][0]["shock"] = StatusDuration
	_sample(prevented, 0, "shock_before_declaration", {})
	var skipped_declaration: Dictionary = engine.resolve_enemy_turn_with_steps(prevented, 0)["state"]
	var armed: Dictionary = engine.resolve_enemy_turn_with_steps(start, 0)["state"]
	_apply_authored_shock(armed, 0, {})
	_emit("declaration", {"turn": start.get("turn"), "normal": str(armed["enemies"][0].get("lob_tiles", [])),
		"shock": str(skipped_declaration["enemies"][0].get("lob_tiles", []))})
	for status: String in ["shock", "freeze", "petrify"]:
		var trial: Dictionary = armed.duplicate(true)
		trial["enemies"][0][status] = StatusDuration
		_sample(trial, 0, "waiting_" + status, {})
		if status == "shock" and not run.is_empty() and not _save_dir.is_empty(): await _save_round_trip(run, trial)
		var waited: Dictionary = engine.resolve_enemy_turn_with_steps(trial, 0)["state"]
		_sample(waited, 0, "landing_after_" + status, {})

func _wind() -> void:
	const En02 = preload("res://tests/suites/en02_enemies_suite.gd")
	var ready: Dictionary = En02.fixture(engine, "gale_herald")
	ready["enemies"][0]["intent"] = En02.intent("gale_herald", "call_the_wind")
	var trial: Dictionary = ready.duplicate(true)
	trial["enemies"][0]["shock"] = StatusDuration
	_sample(ready, 0, "wind_call_normal", {})
	_sample(trial, 0, "wind_call_shocked", {})
	var active: Dictionary = engine.resolve_enemy_turn_with_steps(ready, 0)["state"]
	active["enemies"][0]["intent"] = En02.intent("gale_herald", "still_air")
	_apply_authored_shock(active, 0, {})
	active["enemies"][0]["shock"] = StatusDuration
	_sample(active, 0, "active_wind_shocked_owner", {})

func _save_round_trip(source: Dictionary, battle: Dictionary) -> void:
	var run: Dictionary = source.duplicate(true)
	run["player_hp"] = battle["player"]["hp"]
	run["player_max_hp"] = battle["player"]["max_hp"]
	run["current_room_layout"] = Run.new()._room_layout_from_combat_state(battle)
	run["combat_state"] = battle.duplicate(true)
	run["combat_state"]["player"]["shock"] = StatusDuration
	run["combat_state"]["player_turn_restrictions"]["shocked"] = true
	run["combat_state"]["deck"]["hand"] = ["patch_up", "guarded_step", "quick_stab"]
	run["combat_state"]["deck"].erase(engine.HandInstances.UIDS)
	Store.save_data(run["progression"])
	var live: Node = load("res://scenes/run_scene.tscn").instantiate()
	root.add_child(live)
	current_scene = live
	await process_frame
	live.call("_load_run_state", run)
	live.call("_close_dialogue")
	await process_frame
	live.call("_on_save_and_quit_pressed")
	var title: Node = await Title.wait_for_scene(self, "main_menu.tscn")
	var left: bool = is_instance_valid(title)
	var loaded: Dictionary = Store.load_checkpoint_for_resume()
	var disk: Dictionary = loaded.get("combat_state", {})
	var pressed: bool = await Title.continue_from_title(self, title) if left else false
	var restored: bool = is_instance_valid(await Title.wait_for_scene(self, "run_scene.tscn")) if pressed else false
	var resumed: Dictionary = current_scene.get("_combat_state") if restored else {}
	var units: Array = resumed.get("enemies", [])
	var owner: Dictionary = units[0] if not units.is_empty() else {}
	_emit("save", {"left": left, "validated_checkpoint": not disk.is_empty(), "pressed_continue": pressed,
		"restored": restored, "hero_shock": resumed.get("player", {}).get("shock"),
		"hero_restriction": resumed.get("player_turn_restrictions", {}).get("shocked"),
		"mortar_shock": owner.get("shock"), "marks_before": str(battle["enemies"][0].get("lob_tiles")),
		"marks_after": str(owner.get("lob_tiles"))})
	if not owner.is_empty():
		_sample(resumed, 0, "saved_waiting_shock", {})
		if _native:
			await _capture("shock-waiting")
			current_scene.call("_set_show_all_enemy_intents", true)
			await _capture("shock-waiting-details")
			var due: Dictionary = engine.resolve_enemy_turn_with_steps(resumed, 0)["state"]
			current_scene.set("_combat_state", due)
			current_scene.call("_refresh_stage_view_with_state", due)
			await _capture("shock-due")
	if is_instance_valid(current_scene):
		var instance: Node = current_scene
		current_scene = null
		instance.queue_free()
		await process_frame

func _emit(kind: String, message: Dictionary) -> void:
	message["event"] = kind
	print("QA163 " + JSON.stringify(message))

func _capture(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _save_dir.path_join(label + ".png")
	if image == null or image.get_size() != BoardSize or image.save_png(path) != OK:
		push_error("QA163 could not save " + path)
	else:
		print(path)
