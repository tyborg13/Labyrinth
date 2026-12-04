extends RefCounted

const Arc = preload("res://scripts/threat_connector_arc.gd")
const Areas = preload("res://scripts/boss_area_rules.gd")
const HoverActor = preload("res://scripts/board_hover_actor.gd")
const Badges = preload("res://scripts/intent_badges.gd")
const Cases = preload("res://tools/fel89/connector_review_cases.gd")
const Connectors = preload("res://scripts/board_threat_connectors.gd")
const Data = preload("res://scripts/game_data.gd")
const Isolation = preload("res://scripts/board_threat_isolation.gd")
const Lob = preload("res://scripts/enemy_mechanics/lob_view.gd")
const Style = preload("res://scripts/threat_connector_style.gd")
const Kinds = preload("res://scripts/threat_intent_kinds.gd")
const Threats = preload("res://scripts/threat_tiles.gd")
const BurrowRules = preload("res://scripts/enemy_mechanics/burrow.gd")
const MarkedRules = preload("res://scripts/enemy_mechanics/marked_strike.gd")
const Tooltip = preload("res://scripts/board_tile_tooltip.gd")
const Store = preload("res://scripts/progression_store.gd")
const DEFERRAL_SAVE := "user://fel89c-deferral.save"
const STALE_STAMP_SAVE := "user://fel89c-stale-stamps.save"
const BurrowView = preload("res://scripts/enemy_mechanics/burrow_view.gd")
const Warnings = preload("res://scripts/warning_declarations.gd")
const Slots = preload("res://scripts/turn_order_slots.gd")
const RailColumn = preload("res://scripts/combat_hud_right_column.gd")
const LiveFight = preload("res://tools/grd11/fight_fixture.gd")
const AreaFixture = preload("res://tests/suites/boss_area_rules_suite.gd")
const Settings = preload("res://scripts/settings_store.gd")
const POINTER_INPUT := "1:pointer"
const OTHER_POINTER_INPUT := "2:pointer"
const FOCUS_INPUT := "3:focus"
const LIVE_RAIL_READY_FRAMES := 12
const LIVE_RAIL_SETTLE_FRAMES := 20
const LIVE_RAIL_UNLOCK_FRAMES := 3
const LIVE_RAIL_LETHAL_DAMAGE := 99999
const KINDLE_SOURCE := Vector2i(3, 3)
const KINDLE_HERO := Vector2i(2, 6)
const KINDLE_FOOTPRINT_MARKS := [Vector2i(3, 5), Vector2i(4, 5)]
const FOOTPRINT_OFFSETS := [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]

static func held_declarations(probe: SceneTree, state: Dictionary) -> void:
	var boss: Dictionary = state["enemies"][0]
	var held: Array[Vector2i]
	held.assign([Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1)])
	var intent: Dictionary = Cases._intent("iskaldra", "shatterstorm")
	var declaration: Dictionary
	for action: Dictionary in intent["actions"]:
		if Areas.area_action(action):
			declaration = action
			break
	declaration["declared_tiles"] = held
	boss["intent"] = Areas.freeze(probe._engine, state, boss, intent)
	probe._expect(declaration.get(Areas.DECLARING_INTENT_ID) == "shatterstorm", "Shatterstorm stores its intent on announcement")

	intent.erase("id")
	_expect_held(probe, state, held, "self", "Shatterstorm with its current intent ID erased")
	intent["id"] = "raking_flame"
	_expect_held(probe, state, held, "self", "Shatterstorm with its current intent ID changed")
	declaration.erase(Areas.DECLARING_INTENT_ID)
	probe._expect(Areas.declaring_intent_id(boss, declaration) == "shatterstorm", "The old held mechanic identifies Shatterstorm")
	Areas.migrate_combat(state)
	probe._expect(declaration.get(Areas.DECLARING_INTENT_ID) == "shatterstorm", "Loading an old payload recovers Shatterstorm's ID")
	_expect_held(probe, state, held, "self", "Shatterstorm in a legacy save")

	boss["type"] = "briar_weaver"
	boss["footprint"] = Vector2i.ONE
	boss["intent"] = {}
	boss["upheaval_pending"] = {"marks": held, "dials": {"health": 3}, "area_fixed": true, Areas.DECLARING_INTENT_ID: "thornwall"}
	_expect_held(probe, state, held, "shot", "Pending Thornwall with an empty intent")
	boss["upheaval_pending"].erase(Areas.DECLARING_INTENT_ID)
	_expect_held(probe, state, held, "shot", "Pending Thornwall in a legacy save")
	print("FEL89 T1 Shatterstorm erased=none changed=none legacy=none; Thornwall empty=shot legacy=shot")
	_legacy_declarations(probe)

static func _legacy_declarations(probe: SceneTree) -> void:
	var count: int = 0
	for type: String in Areas.MOVES:
		for intent: Dictionary in Data.enemy_def(type)["intents"]:
			if not Areas.MOVES[type].has(intent["id"]): continue
			var enemy: Dictionary = {"type": type, "intent": {"actions": intent["actions"]}}
			for action: Dictionary in intent["actions"]:
				if not Areas.area_action(action): continue
				probe._expect(Areas.declaring_intent_id(enemy, action) == intent["id"],
					"The legacy mechanic identifies %s's %s" % [type, intent["id"]])
				count += 1
	print("FEL89 T1 LEGACY: declaring IDs checked for %d authored held actions" % count)

static func _expect_held(probe: SceneTree, state: Dictionary, held: Array[Vector2i], kind: String, label: String) -> void:
	var rest: Dictionary = Badges.build(probe._engine, state, state)
	var shown: Dictionary = {Threats.REST_KEY: rest}
	if rest.has(Badges.FLOOR_KEY): shown[Badges.FLOOR_KEY] = rest[Badges.FLOOR_KEY]
	probe._send(state, shown)
	var parts: Array = probe._board._threat_connectors.parts_by_key.get("enemy_1", [])
	if kind == "self":
		probe._expect(parts.is_empty() and probe._no_floor_connectors(), label + " draws no connector")
		for tile: Vector2i in held:
			probe._expect(probe._board._floor_threat_coverage["owners"].get(tile, []).has("enemy_1"),
				label + " retains held floor paint on " + str(tile))
		return
	probe._expect(parts.size() == 1 and parts[0]["kind"] == kind and parts[0]["tiles"] == held,
		label + " publishes exactly the held tiles with their declaring kind. Got " + str(parts.map(func(part: Dictionary) -> Array:
			return [part["kind"], part["tiles"]])))

static func public_lob(probe: SceneTree, state: Dictionary) -> void:
	var source: Dictionary = state["enemies"][1]
	source["type"] = "slag_mortar"
	source["intent"] = {}
	state["umbra"] = {"stage": "deep"}
	state["player"]["pos"] = Vector2i(7, 5)
	state["current_actor"] = {"kind": "player"}
	var mark := Vector2i(7, 6)
	source["lob_tiles"] = [mark]
	source["lob_center"] = mark
	var host: Node = probe._hover_fixture
	host._combat_state = state
	host._hovered_board_tile = mark
	var visible: Array[int] = probe._engine.visible_enemy_ids(state)
	var shown: Dictionary = {"visible_enemy_ids": visible, "reduced_motion": true}
	var rest: Dictionary = {"threats": [{"key": "enemy_3", "tiles": [Vector2i(7, 4)], "area_announced": true}]}
	probe._expect(not visible.has(2) and visible.has(3), "Deep Umbra conceals the Mortar and keeps the other source visible")
	probe._expect(probe._engine.is_tile_visible_to_player(state, mark) and not probe._engine.is_tile_visible_to_player(state, source["pos"]),
		"The held mark is public while the Mortar's tile is concealed")
	Isolation.decorate(host, state, shown, mark, state, rest)
	probe._send(state, shown)
	var floor: Dictionary = Lob.floor_marks(probe._board)
	var core: Dictionary = probe._board._threat_connectors.air._sources[Connectors.CORE]
	probe._expect(floor.has(mark) and shown.get("isolated_enemy_actor_keys") == ["enemy_2"] and core.has("enemy_2") and core["enemy_2"].modulate.a == 1.0,
		"Reverse hover isolates the mounted arc of the held Lob mark")
	probe._expect(core.has("enemy_3") and core["enemy_3"].modulate.a == 0.0, "The other shot goes dark")
	probe._expect(Isolation.resolve(host, state, source["pos"], rest, true, shown).is_empty(), "The concealed tile remains unselectable")
	probe._expect(not shown.get("expanded_enemy_actor_keys", []).has("enemy_2") and Isolation.enemy_at_tile(probe._board, source["pos"]).is_empty(),
		"Public isolation cannot expand the concealed source or draw its body")
	var unknown_present: bool = false
	for entry: Dictionary in probe._engine.current_turn_order(state):
		if entry.get("actor_key") != "enemy_2": continue
		unknown_present = true
		probe._expect(bool(entry.get("hidden_by_umbra")) and entry["type"] == "umbra_presence" and entry["pos"] == Vector2i(-1, -1),
			"The rail retains only its anonymous presence")
	probe._expect(unknown_present, "The concealed Mortar is represented by an anonymous presence in the fixture")
	print("FEL89 T2 public Lob focus=%s concealed tile/body/rail identity remain hidden" % str(shown.get("isolated_enemy_actor_keys")))

class RailHost extends "res://scripts/run_scene.gd":
	var stage_refreshes: int
	var forecast_refreshes: int

	func _refresh_stage_view() -> void:
		stage_refreshes += 1

	func _refresh_turn_order_hover_forecast() -> void:
		forecast_refreshes += 1

static func rail_input(probe: SceneTree, state: Dictionary) -> void:
	var host := RailHost.new()
	host._combat_state = state
	var earlier: Vector2i = state["enemies"][1]["pos"]
	var later: Vector2i = state["enemies"][2]["pos"]
	host._on_turn_order_enemy_hovered(earlier, "enemy_2", true, POINTER_INPUT)
	host._on_turn_order_enemy_hovered(later, "enemy_3", true, OTHER_POINTER_INPUT)
	host._on_turn_order_enemy_hovered(later, "enemy_3", true, OTHER_POINTER_INPUT)
	host._on_turn_order_enemy_unhovered(earlier, "enemy_2", POINTER_INPUT)
	host._on_turn_order_enemy_hovered(later, "enemy_3", true, FOCUS_INPUT)
	host._on_turn_order_enemy_unhovered(later, "enemy_3", OTHER_POINTER_INPUT)
	probe._expect(host.stage_refreshes == 2 and host.forecast_refreshes == 2
		and host._hovered_board_tile == later, "Duplicate enter and stale/non-effective exits request no refresh")
	host._on_turn_order_enemy_hovered(later, "enemy_3", true, OTHER_POINTER_INPUT)
	host._on_turn_order_enemy_unhovered(later, "enemy_3", OTHER_POINTER_INPUT)
	probe._expect(host.stage_refreshes == 2 and host.forecast_refreshes == 2 and host._hovered_board_tile == later
		and host._turn_order_hovered_enemy_key == "enemy_3", "Pointer exit keeps the focused portrait and forecast")
	host._on_turn_order_enemy_hovered(earlier, "enemy_2", false, POINTER_INPUT)
	host._on_turn_order_enemy_unhovered(earlier, "enemy_2", POINTER_INPUT)
	probe._expect(host.stage_refreshes == 4 and host.forecast_refreshes == 4
		and host._hovered_board_tile == later and host._turn_order_hover_shows_light,
		"Leaving another portrait restores the focused target and its light setting once")
	host._on_turn_order_enemy_unhovered(later, "enemy_3", FOCUS_INPUT)
	probe._expect(host.stage_refreshes == 5 and host.forecast_refreshes == 5 and host._turn_order_hovered_enemy_key.is_empty()
		and host._hovered_board_tile == Vector2i(-1, -1), "The last input clears hover exactly once")
	host._on_turn_order_enemy_hovered(later, "enemy_3", true, FOCUS_INPUT)
	host._on_turn_order_enemy_hovered(earlier, "enemy_2", false, POINTER_INPUT)
	host._on_turn_order_enemy_unhovered(later, "enemy_3", FOCUS_INPUT)
	probe._expect(host.stage_refreshes == 7 and host.forecast_refreshes == 7 and host._hovered_board_tile == earlier,
		"Focus exit also leaves a still-hovered portrait in control")
	HoverActor.set_board_hover_active(host, true)
	probe._expect(host._turn_order_hovered_enemy_key.is_empty(), "Board hover retains targeting precedence")
	HoverActor.set_board_hover_active(host, false)
	probe._expect(host._turn_order_hovered_enemy_key == "enemy_2", "Leaving the board restores an active rail target")
	host.free()
	print("FEL89 C5 duplicate/stale refreshes=0 same portrait pointer exit=0 other portrait restores focus=1 final exit=1")

class ProofRailColumn extends RailColumn:
	var visible_slots: int = 2

	func _fit_plan(_scene: Node, _count: int, _height: float) -> Dictionary:
		return {"width": 180.0, "height": 160.0, "visible": visible_slots, "sizes": [], "positions": []}

class ProofRailDetails extends Button:
	func set_rail_docked(_docked: bool) -> void:
		pass

class OverflowHost extends RailHost:
	var column := ProofRailColumn.new()
	var board_target: String
	var forecast_target: Vector2i

	func _layout_turn_order_anchor() -> void:
		column.layout(self)

	func _refresh_enemy_intent_toggle() -> void:
		# The detached rail fixture has no device router.
		pass

	func _combat_pile_dock_rect() -> Rect2:
		return Rect2(0, 580, 200, 80)

	func _refresh_stage_view() -> void:
		super()
		board_target = _turn_order_hovered_enemy_key

	func _refresh_turn_order_hover_forecast() -> void:
		super()
		forecast_target = _hovered_board_tile

	func prepare(state: Dictionary) -> void:
		_combat_state = state
		_run_state = {"mode": "combat"}
		ui_root = Control.new()
		add_child(ui_root)
		_turn_order_anchor = Control.new()
		ui_root.add_child(_turn_order_anchor)
		_turn_order_panel = PanelContainer.new()
		_turn_order_anchor.add_child(_turn_order_panel)
		_turn_order_bar = Control.new()
		_turn_order_panel.add_child(_turn_order_bar)
		_turn_order_header_host = Control.new()
		_turn_order_panel.add_child(_turn_order_header_host)
		var margin := MarginContainer.new()
		_turn_order_panel.add_child(margin)
		_enemy_intent_toggle_button = ProofRailDetails.new()
		margin.add_child(_enemy_intent_toggle_button)

static func rail_overflow(probe: SceneTree, state: Dictionary) -> void:
	var host := OverflowHost.new()
	host.prepare(state)
	var entries: Array[Dictionary]
	for index: int in [1, 2]:
		var enemy: Dictionary = state["enemies"][index]
		entries.append({"kind": "enemy", "actor_key": "enemy_%d" % int(enemy["id"]), "type": enemy["type"], "pos": enemy["pos"]})
	host.column.present(host, entries)
	var a: Control = host._turn_order_bar.get_child(0)
	var b: Control = host._turn_order_bar.get_child(1)
	host._on_turn_order_enemy_hovered(entries[0]["pos"], entries[0]["actor_key"], true, "%d:focus" % a.get_instance_id())
	host._on_turn_order_enemy_hovered(entries[1]["pos"], entries[1]["actor_key"], true, "%d:pointer" % b.get_instance_id())
	probe._expect(host.board_target == entries[1]["actor_key"] and host.forecast_target == entries[1]["pos"], "Pointer initially owns both views")
	var stage_before: int = host.stage_refreshes
	var forecast_before: int = host.forecast_refreshes
	host.column.visible_slots = 1
	host.column.layout(host)
	probe._expect(host._turn_order_bar.get_child(0) == a and host._turn_order_bar.has_node("TurnOrderOverflowEntry"), "The fitted rail retains A and moves B into overflow")
	probe._expect(host.board_target == entries[0]["actor_key"] and host.forecast_target == entries[0]["pos"], "Rail reconciliation submits focus A to the board and forecast")
	host.column.layout(host)
	probe._expect(host.stage_refreshes - stage_before == 1 and host.forecast_refreshes - forecast_before == 1,
		"The overflow reconciliation refreshes both views once")
	print("FEL89 D4 overflow board_target=%s forecast_target=%s stage_refreshes=%d forecast_refreshes=%d" %
		[host.board_target, host.forecast_target, host.stage_refreshes - stage_before, host.forecast_refreshes - forecast_before])
	host.free()

static func rail_retirements(probe: SceneTree, state: Dictionary) -> void:
	var host := OverflowHost.new()
	host.prepare(state)
	var a: Dictionary = state["enemies"][1]
	var b: Dictionary = state["enemies"][2]
	var entries: Array[Dictionary]
	for enemy: Dictionary in [a, b]:
		entries.append({"kind": "enemy", "actor_key": "enemy_%d" % int(enemy["id"]), "type": enemy["type"], "pos": enemy["pos"]})
	host.column.present(host, entries)
	host._on_turn_order_enemy_hovered(a["pos"], "enemy_2", true, FOCUS_INPUT)
	host._on_turn_order_enemy_hovered(b["pos"], "enemy_3", true, POINTER_INPUT)
	host._animation_lock = true
	b["hp"] = 0
	Slots.retire_defeated_interactions(host, host._turn_order_bar)
	Slots.retire_defeated_interactions(host, host._turn_order_bar)
	probe._expect(host._turn_order_hovered_enemy_key == "enemy_2" and host.board_target == "enemy_3"
		and host.stage_refreshes == 2 and host.forecast_refreshes == 2, "Death retires B and defers both views while locked")
	host._animation_lock = false
	await probe.process_frame
	probe._expect(host.stage_refreshes == 3 and host.forecast_refreshes == 3 and host.board_target == "enemy_2"
		and host.forecast_target == a["pos"], "Unlock publishes A exactly once after B dies")
	host._animation_lock = true
	host._run_state["mode"] = "defeat"
	host._refresh_turn_order_bar()
	host._refresh_turn_order_bar()
	probe._expect(host._turn_order_hovered_enemy_key.is_empty() and host.stage_refreshes == 3 and host.forecast_refreshes == 3,
		"Combat end retires the remaining owner during the lock")
	host._animation_lock = false
	await probe.process_frame
	probe._expect(host.stage_refreshes == 4 and host.forecast_refreshes == 4 and host.board_target.is_empty()
		and host.forecast_target == Vector2i(-1, -1), "Combat end also publishes its cleared target exactly once")
	print("FEL89 E4 death and combat-end retirement: one board and one forecast refresh each after unlock")
	host.free()

class LiveRailScene extends "res://scripts/run_scene.gd":
	var record_rail_publications := false
	var board_owners: Array
	var forecast_targets: Array[Vector2i]

	func _refresh_stage_view() -> void:
		super()
		if record_rail_publications: board_owners.append(board_view.presentation.get("isolated_enemy_actor_keys", []))

	func _refresh_selected_card_forecast() -> void:
		super()
		if record_rail_publications: forecast_targets.append(_hovered_board_tile)

static func live_rail_death(probe: SceneTree) -> void:
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["reduced_motion"] = false
	Settings.set_storage_path("user://fel89c-live-rail-settings.json")
	Settings.save_settings(settings)
	Store.set_storage_path("user://fel89c-live-rail-progress.json")
	Store.set_run_storage_path("user://fel89c-live-rail-run.save")
	var scene: Control = LiveFight.Run.instantiate()
	scene.set_script(LiveRailScene)
	probe.root.add_child(scene)
	for i: int in LIVE_RAIL_READY_FRAMES: await probe.process_frame
	LiveFight.configure(scene, false)
	for i: int in LIVE_RAIL_SETTLE_FRAMES: await probe.process_frame
	scene._begin_player_movement_selection()
	probe._expect(scene._player_movement_selected, "The live rail fixture activates the hover-sensitive forecast")
	var portraits: Dictionary
	for slot: Control in scene._turn_order_bar.get_children():
		if slot.has_meta("rail_hover_entry"):
			var entry: Array = slot.get_meta("rail_hover_entry")
			portraits.get_or_add(entry[1], slot)
	probe._expect(portraits.size() >= 2 and not scene._reduced_motion_enabled(), "Live rail has two visible portraits and full motion")
	if portraits.size() < 2:
		scene.queue_free()
		return
	var a: Control = portraits.values()[0]
	var b: Control = portraits.values()[1]
	var a_entry: Array = a.get_meta("rail_hover_entry")
	var b_entry: Array = b.get_meta("rail_hover_entry")
	var a_instance: int = a.get_instance_id()
	scene._controller_set_focus_candidate(scene._controller_candidate_for_control(a), true)
	b.mouse_entered.emit()
	probe._expect(a.has_focus() and scene._turn_order_hovered_enemy_key == b_entry[1], "Live rail starts with controller focus on A and pointer owner B")
	var state: Dictionary = scene._combat_state
	var before: Array[Dictionary] = scene._turn_order_entries_from_state(state)
	var defeated_id: int = int(b_entry[1].trim_prefix("enemy_"))
	var defeated_index: int = probe._engine._enemy_index_for_id(state, defeated_id)
	var after_state: Dictionary = probe._engine._damage_enemy(state.duplicate(true), defeated_index, LIVE_RAIL_LETHAL_DAMAGE, false, true)
	var after: Array[Dictionary] = scene._turn_order_entries_from_state(after_state)
	scene._animation_lock = true
	scene._combat_state = after_state
	await scene._animate_turn_order_transition(before, after, {"enemy:%s" % b_entry[1]: true})
	scene.record_rail_publications = true
	scene._animation_lock = false
	for i: int in LIVE_RAIL_UNLOCK_FRAMES: await probe.process_frame
	var replacement: Control = probe.root.gui_get_focus_owner()
	var surviving_focus: bool = replacement != null and replacement.get_instance_id() != a_instance \
		and (replacement.get_meta("rail_hover_entry", []) as Array) == a_entry
	var board_owners: Array = scene.board_owners
	var forecasts: Array[Vector2i] = scene.forecast_targets
	print("FEL89 F1 live death expected_owner=%s expected_target=%s replacement_focus=%s board=%s forecast=%s" %
		[a_entry[1], a_entry[0], surviving_focus, board_owners, forecasts])
	probe._expect(surviving_focus and scene._turn_order_hovered_enemy_key == a_entry[1], "Focus follows the surviving portrait replacement")
	probe._expect(scene._controller_focus_candidate.get("control") == replacement, "Controller navigation follows the replacement")
	probe._expect(board_owners == [[a_entry[1]]] and forecasts == [a_entry[0]], "Unlock publishes A to the real board and forecast once each")
	scene.free()

static func own_footprint_connector(probe: SceneTree, state: Dictionary) -> void:
	var source: Dictionary = state["enemies"][0]
	source["type"] = "slag_mortar"
	source["intent"] = {"id": "lob_slag"}
	source["footprint"] = Vector2i(2, 2)
	var target: Vector2i = source["pos"]
	var rest: Dictionary = {"threats": [{"key": "enemy_1", "tiles": [target], "area_announced": true}]}
	probe._send(state, {Threats.REST_KEY: rest})
	var parts: Array = probe._board._threat_connectors.parts_by_key.get("enemy_1", [])
	probe._expect(parts.is_empty() and probe._no_floor_connectors(), "A projected 2x2 own-footprint target retains no connector")
	var air: Dictionary = probe._board._threat_connectors.air._sources[Connectors.CORE]
	probe._expect(not air.has("enemy_1"), "The own-footprint attack has no flying arc")
	print("FEL89 E2 2x2 own-footprint target: connector=absent arc=absent")

static func pushed_kindle_ground(probe: SceneTree) -> void:
	var state: Dictionary = AreaFixture.fixture("vyraketh")
	state["enemies"][0]["pos"] = KINDLE_SOURCE
	state["enemies"][0]["footprint"] = Vector2i(2, 2)
	state["player"]["pos"] = KINDLE_HERO
	AreaFixture.declare(probe._engine, state, "kindle_ground")
	var id: int = state["enemies"][0]["id"]
	var moved: Dictionary = probe._engine._force_move_actor(state, "enemy", id, Vector2i.DOWN, 1, {}, true)
	probe._expect(moved["enemies"][0]["pos"] == KINDLE_SOURCE + Vector2i.DOWN, "The push moves Vyraketh over the marks")
	var rest: Dictionary = Badges.build(probe._engine, moved, moved)
	var shown: Dictionary = {Threats.REST_KEY: rest}
	if rest.has(Badges.FLOOR_KEY): shown[Badges.FLOOR_KEY] = rest[Badges.FLOOR_KEY]
	probe._send(moved, shown)
	var cache: RefCounted = probe._board._threat_connectors
	var key: String = "enemy_%d" % id
	var parts: Array = cache.parts_by_key.get(key, [])
	for part: Dictionary in parts:
		probe._expect(part["kind"] in Style.CONNECTOR_KINDS and not AreaFixture.same(part["tiles"], KINDLE_FOOTPRINT_MARKS),
			"Pushed Kindle Ground retains only arcs outside the footprint")
	for tile: Vector2i in KINDLE_FOOTPRINT_MARKS:
		probe._expect(probe._board._floor_threat_coverage["owners"].get(tile, []).has(key) and probe._no_floor_connectors(),
			"Each footprint mark keeps area paint without a connector canvas")
	print("FEL89 F2 pushed Kindle Ground source=%s pushed=%s marks=%s floor_chevrons=0" %
		[KINDLE_SOURCE, moved["enemies"][0]["pos"], KINDLE_FOOTPRINT_MARKS])

static func footprint_sweep(probe: SceneTree, state: Dictionary) -> void:
	probe._send(state, {})
	var board: Control = probe._board
	var projection: Transform2D = _floor_projection(board._tile_width())
	var inverse: Transform2D = projection.affine_inverse()
	var grid: Array = state["grid"]
	var positions: int = 0
	var checked: Dictionary
	for y: int in range(grid.size() - 1):
		for x: int in range(grid[y].size() - 1):
			var origin := Vector2i(x, y)
			if not FOOTPRINT_OFFSETS.all(func(offset: Vector2i) -> bool: return board._scene_render_layers_by_tile.has(origin + offset)):
				continue
			positions += 1
			for mask: int in range(1, 1 << FOOTPRINT_OFFSETS.size()):
				var tiles: Dictionary
				for index: int in FOOTPRINT_OFFSETS.size():
					if mask & (1 << index): tiles[origin + FOOTPRINT_OFFSETS[index]] = 1.0
				# Exercise each individually visible connected part, including all four edge tiles.
				if Connectors.connected_parts(tiles).size() != 1: continue
				for kind: String in Kinds.TRAVEL_KINDS:
					if kind == Kinds.NONE: continue
					_check_floor_part(probe, origin, kind, tiles, projection, inverse)
					checked[kind] = int(checked.get(kind, 0)) + 1
	probe._expect(positions == (grid.size() - 1) * (grid[0].size() - 1) and checked.size() == Kinds.TRAVEL_KINDS.size() - 1,
		"The floor sweep visits every 2x2 origin and all attack travel kinds")
	print("FEL89 F2 floor sweep positions=%d visible_parts=%d by_kind=%s" %
		[positions, checked.values().reduce(func(total: int, count: int) -> int: return total + count, 0), checked])

static func self_ring_sweep(probe: SceneTree) -> void:
	var projection: Transform2D = _floor_projection(probe._board._tile_width())
	var inverse: Transform2D = projection.affine_inverse()
	var origin := Vector2i(4, 4)
	var checked: int = 0
	for size: int in [1, 2]:
		for y: int in range(-2, size + 2):
			for x: int in range(-2, size + 2):
				if x >= 0 and x < size and y >= 0 and y < size: continue
				var tiles: Dictionary = {origin + Vector2i(x, y): 1.0}
				var count: int = _self_shapes(probe, origin, size, tiles, projection, inverse)
				probe._expect(count == 0, "A self tile at %s around a %dx%d caster has no connector" % [Vector2i(x, y), size, size])
				checked += 1
	var bloom: Dictionary = {}
	for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]: bloom[origin + step] = 1.0
	var bloom_count: int = _self_shapes(probe, origin, 1, bloom, projection, inverse)
	probe._expect(bloom_count == 0, "Cinder Bloom has no radial connector")
	print("FEL89 F2b self ring sweep tiles=%d cinder_bloom_chevrons=%d" % [checked, bloom_count])

static func _self_shapes(probe: SceneTree, origin: Vector2i, size: int, tiles: Dictionary,
		projection: Transform2D, inverse: Transform2D) -> int:
	var cache := Connectors.new()
	var air: Array = Connectors._passes()
	var group := {"position": origin, "footprint": Vector2i(size, size), "hidden": false, "tiles_by_kind": {"self": tiles}}
	cache._build_group(probe._board, "enemy_1", group, "self", projection, inverse, probe._board._navigation_zoom, air)
	var count: int = 0
	for part: Dictionary in cache.parts_by_key.get("enemy_1", []): count += part["shapes"].size()
	return count

static func _floor_projection(width: float) -> Transform2D:
	return Transform2D(Vector2(width * 0.5, width * 0.25), Vector2(-width * 0.5, width * 0.25), Vector2.ZERO)

static func _check_floor_part(probe: SceneTree, origin: Vector2i, kind: String, tiles: Dictionary,
		projection: Transform2D, inverse: Transform2D) -> void:
	var cache := Connectors.new()
	var air: Array = Connectors._passes()
	var group := {"position": origin, "footprint": Vector2i(2, 2), "hidden": false, "tiles_by_kind": {kind: tiles}}
	cache._build_group(probe._board, "enemy_1", group, kind, projection, inverse, probe._board._navigation_zoom, air)
	probe._expect(cache.parts_by_key.is_empty() and air.all(func(commands: Array) -> bool: return commands.is_empty()),
		"No footprint part emits a connector. %s %s %s" % [origin, kind, tiles.keys()])

static func concealed_wall_text(probe: SceneTree, state: Dictionary) -> void:
	var source: Dictionary = state["enemies"][1]
	source["type"] = "briar_weaver"
	source["intent"] = {}
	source["upheaval_pending"] = {"marks": [Vector2i(5, 4), Vector2i(6, 4), Vector2i(7, 4)],
		"dials": {"health": 3}, "area_fixed": true}
	var visible: Array[int]
	probe._send(state, {"visible_enemy_ids": visible})
	var marks: Dictionary = Tooltip.mark_entries(probe._board)
	var mark: Dictionary = marks.get(Vector2i(6, 4), [{}])[0]
	var entry: Dictionary = mark.get("entry", {})
	probe._expect("Thornwall" in entry.get("title", "") and "3" in entry.get("description", "")
		and not entry.has("loop_source"), "Hidden Thornwall keeps its authored public name and numbers")
	print("FEL89 E3 concealed Thornwall public title=%s description=%s" % [entry.get("title", ""), entry.get("description", "")])

static func held_enemy_popup(probe: SceneTree, state: Dictionary) -> void:
	var source: Dictionary = state["enemies"][1]
	var id: int = source["id"]
	source["type"] = "slag_mortar"
	source["is_leader"] = true
	var visible: Array[int]
	visible.append(id)
	probe._send(state, {"visible_enemy_ids": visible, "reduced_motion": true})
	var board: Control = probe._board
	var intent_text: String = "Lob Slag"
	board._last_pointer_position = Vector2.ONE
	board._tooltip_loop_actor_key = "enemy_%d" % id
	board._tooltip_loop_source = preload("res://scripts/tooltip_loop_context.gd").enemy_unit(source)
	board._register_tooltip(Rect2(0, 0, 20, 20), intent_text, "lob")
	board._tooltip_loop_actor_key = ""
	board._tooltip_loop_source = {}
	var content: Control = board._make_custom_tooltip(intent_text)
	probe._expect(content != null and _mounted_loop(content) == "lob_slagmaster_barrage",
		"The held enemy-intent tooltip mounts its visible owner's clip")
	if content == null: return
	var popup := Window.new()
	popup.theme_type_variation = &"TooltipPanel"
	popup.set_flag(Window.FLAG_MOUSE_PASSTHROUGH, true)
	board.add_child(popup)
	popup.add_child(content)
	var concealed: Array[int]
	probe._send(state, {"visible_enemy_ids": concealed, "reduced_motion": true})
	probe._expect(not popup.visible and popup.is_queued_for_deletion(), "Visibility retirement closes the already-mounted private popup")
	print("FEL89 E3 held enemy-intent tooltip: visible loop=lob_slagmaster_barrage, concealed popup_closed=%s" %
		str(not popup.visible and popup.is_queued_for_deletion()))

static func concealed_tooltip(probe: SceneTree, state: Dictionary) -> void:
	var source: Dictionary = state["enemies"][1]
	source["type"] = "slag_mortar"
	source["is_leader"] = true
	source["intent"] = {}
	state["umbra"] = {"stage": "deep"}
	state["current_actor"] = {"kind": "player"}
	state["player"]["pos"] = Vector2i(7, 5)
	var mark := Vector2i(7, 6)
	source["lob_tiles"] = [mark]
	source["lob_center"] = mark
	var visible: Array[int] = probe._engine.visible_enemy_ids(state)
	probe._expect(not visible.has(int(source["id"])), "The Slagmaster is absent from the visible roster")
	var shown: Dictionary = {"visible_enemy_ids": visible, "reduced_motion": true}
	var host: Node = probe._hover_fixture
	host._combat_state = state
	host._hovered_board_tile = mark
	probe._send(state, shown)
	var rest: Array[Dictionary] = Tooltip.entries(probe._board, mark)
	var resting_loop: String = _tooltip_loop(rest)
	Isolation.decorate(host, state, shown, mark, state, {})
	probe._send(state, shown)
	var hovered: Array[Dictionary] = Tooltip.entries(probe._board, mark)
	var hover_loop: String = _tooltip_loop(hovered)
	visible = visible.duplicate()
	visible.append(int(source["id"]))
	probe._send(state, {"visible_enemy_ids": visible, "reduced_motion": true})
	var revealed: Array[Dictionary] = Tooltip.entries(probe._board, mark)
	var revealed_loop: String = _tooltip_loop(revealed)
	var text: String = Tooltip.plain_text(rest)
	probe._expect(text.begins_with("Lob Slag") and text == Tooltip.plain_text(hovered)
		and text == Tooltip.plain_text(revealed), "The same public warning text survives hover and visibility changes")
	probe._expect(resting_loop.is_empty() and hover_loop.is_empty() and not revealed_loop.is_empty(),
		"The source-specific clip mounts only for a visible owner")
	for entry: Dictionary in rest + hovered:
		probe._expect(not entry.has("loop_source") and not JSON.stringify(entry).contains("slagmaster"), "Hidden warning entries carry no source-specific content")
	print("FEL89 D3 concealed resting_loop=%s hovered_loop=%s visible_loop=%s public_text_equal=%s" %
		[str(resting_loop), str(hover_loop), revealed_loop, str(text == Tooltip.plain_text(revealed))])

static func _tooltip_loop(entries: Array[Dictionary]) -> String:
	var stack: VBoxContainer = Tooltip.make_stack(entries, Callable())
	var loop: String = _mounted_loop(stack)
	stack.free()
	return loop

static func _mounted_loop(node: Node) -> String:
	if node.has_meta("tooltip_loop_id"): return node.get_meta("tooltip_loop_id")
	for child: Node in node.get_children():
		var loop: String = _mounted_loop(child)
		if not loop.is_empty(): return loop
	return ""

static func public_overlap(probe: SceneTree, state: Dictionary) -> void:
	var source: Dictionary = state["enemies"][1]
	source["type"] = "slag_mortar"
	source["intent"] = {}
	state["umbra"] = {"stage": "deep"}
	state["current_actor"] = {"kind": "player"}
	state["player"]["pos"] = Vector2i(7, 5)
	var mark := Vector2i(6, 2)
	var public_neighbor: Vector2i = mark + Vector2i.DOWN
	source["lob_tiles"] = [mark]
	source["lob_center"] = mark
	var sight: Array[Vector2i]
	for y: int in state["grid"].size():
		for x: int in state["grid"][y].size():
			var tile := Vector2i(x, y)
			if probe._engine.is_tile_visible_to_player(state, tile): sight.append(tile)
	var rest: Dictionary = {"threats": [{"key": "enemy_1", "tiles": [mark, public_neighbor], "area_announced": true}]}
	var visible: Array[int] = probe._engine.visible_enemy_ids(state)
	var shown: Dictionary = {Threats.REST_KEY: rest, "umbra_visible_tiles": sight, "visible_enemy_ids": visible, "reduced_motion": true}
	var host: Node = probe._hover_fixture
	host._combat_state = state
	host._hovered_board_tile = mark
	probe._expect(not sight.has(mark) and not visible.has(2), "The overlap and the Mortar are both outside raw sight")
	probe._send(state, shown)
	var marks_before: Dictionary = Tooltip.mark_entries(probe._board)
	var rail := Control.new()
	host._turn_order_bar = rail
	var visible_slot: Control = _rail_entry(rail, "enemy_1", false)
	var hidden_slot: Control = _rail_entry(rail, "enemy_2", true)
	Isolation.decorate(host, state, shown, mark, state, rest)
	probe._send(state, shown)
	var owners: Array[String] = Isolation.tile_keys(probe._board, mark, true)
	var selected: Array = shown["isolated_enemy_actor_keys"]
	probe._expect(owners == ["enemy_1", "enemy_2"] and selected == owners, "Reverse hover selects both published owners")
	var parts: Dictionary = probe._board._threat_connectors.parts_by_key
	probe._expect(not parts.has("enemy_1") and parts.has("enemy_2")
		and parts["enemy_2"].size() == 1 and parts["enemy_2"][0]["kind"] == "shot"
		and parts["enemy_2"][0]["tiles"] == [mark]
		and probe._no_floor_connectors(), "The overlap retains the public Lob Slag arc only")
	var source_tile: Vector2i = source["pos"]
	probe._expect(not shown.get("expanded_enemy_actor_keys", []).has("enemy_2")
		and not probe._board._visible_units().any(func(unit: Dictionary) -> bool: return unit.get("key") == "enemy_2")
		and Isolation.enemy_at_tile(probe._board, source_tile).is_empty()
		and not Tooltip.mark_entries(probe._board).has(source_tile),
		"Isolation reveals no concealed source tile, body, expanded intent or source tooltip")
	for entry: Dictionary in probe._engine.current_turn_order(state):
		if entry.get("actor_key") != "enemy_2": continue
		probe._expect(entry.get("hidden_by_umbra", false) and entry["type"] == "umbra_presence", "Overlap leaves the rail anonymous")
	probe._expect(Tooltip.mark_entries(probe._board) == marks_before, "The public warning tooltip is unchanged by isolation")
	probe._expect(visible_slot.get_meta("threat_isolation_hovered") and not hidden_slot.get_meta("threat_isolation_hovered"),
		"Only the visible owner highlights on the rail")
	host._turn_order_bar = null
	rail.free()
	var unannounced: Dictionary = shown.merged({Threats.REST_KEY: {"threats": []}}, true)
	probe._send(state, unannounced)
	probe._expect(Isolation.tile_keys(probe._board, mark, true).is_empty() and Isolation.resolve(host, state, mark, {}, true, unannounced).is_empty(),
		"Without the announcement, neither board coverage nor hover publishes the shadowed Lob")
	probe._send(state, shown)
	print("FEL89 C4 Umbra overlap owners=%s reverse=%s concealed source stays anonymous" % [str(owners), str(selected)])

static func _rail_entry(rail: Control, key: String, hidden: bool) -> Control:
	var entry := Control.new()
	var edge := ColorRect.new()
	entry.add_child(edge)
	entry.set_meta("turn_order_actor_key", "enemy:" + key)
	entry.set_meta("turn_order_hidden_by_umbra", hidden)
	entry.set_meta("perf03_retained_parts", {"edge": edge})
	rail.add_child(entry)
	return entry

static func shock_deferral(probe: SceneTree, original: Dictionary) -> void:
	for id: String in ["kindle_ground", "cinder_maw", "cinderfall"]:
		var state: Dictionary = original.duplicate(true)
		var enemy: Dictionary = state["enemies"][0]
		enemy["type"] = "vyraketh"
		var move: String = "cinder_maw" if id == "cinderfall" else id
		var intent: Dictionary = Cases._intent("vyraketh", move)
		enemy["intent"] = Areas.freeze(probe._engine, state, enemy, intent)
		for action: Dictionary in intent["actions"]: action.erase(Areas.DECLARING_INTENT_ID)
		probe._expect(probe._engine._defer_held_enemy_attacks(state, 0, intent, {"shocked": true}), "The production Shock deferral holds Cinder Marks")
		enemy["intent"]["id"] = id
		var file := FileAccess.open(DEFERRAL_SAVE, FileAccess.WRITE)
		file.store_var({"mode": "combat", "combat_state": state, "combat_units_schema": 1, "surface_rules_version": 5})
		file.close()
		state = Store._load_run_dictionary(DEFERRAL_SAVE)["combat_state"]
		enemy = state["enemies"][0]
		var actions: Array = enemy["intent"]["actions"]
		var expected_id: String = "" if id == "cinderfall" else id
		var declaring: String = Areas.declaring_intent_id(enemy, actions[0])
		var kind: String = Areas.announced_travel_kind(enemy)
		probe._expect(actions.size() == 1 and actions[0]["type"] == "cinder_marks" and declaring == expected_id
			and kind == "shot", "Legacy Shock deferral validates IDs and uses the unanimous kind for ambiguity")
		_check_deferral_connector(probe, state, true)
		print("FEL89 C3 Shock save current=%s recovered=%s kind=%s tiles=%d" %
			[id, declaring, kind, Areas.shown(actions[0]).size()])
		if id != "cinderfall": continue
		# No authored retained signatures disagree in travel kind. Exercise the
		# conflict with a synthetic melee candidate in the in-memory fixture.
		var library: Dictionary = Data.enemies()["vyraketh"]
		var original_intents: Array = library["intents"]
		var synthetic: Dictionary = Cases._intent("vyraketh", "cinder_maw")
		synthetic["id"] = "rime_talon"
		var retained: Array = synthetic["actions"].filter(func(action: Dictionary) -> bool: return action["type"] == "cinder_marks")
		synthetic["actions"] = retained
		library["intents"] = original_intents + [synthetic]
		var candidates: Array[String] = Areas._declaring_candidates(enemy, actions[0])
		probe._expect(candidates.size() == 3 and candidates.has("rime_talon") and candidates.has("cinder_maw")
			and candidates.has("kindle_ground"), "One exact and two deferred candidates all survive")
		probe._expect(Areas.declaring_intent_id(enemy, actions[0]).is_empty() and Areas.announced_travel_kind(enemy).is_empty(),
			"Ambiguous conflicting kinds resolve neither an ID nor a kind")
		_check_deferral_connector(probe, state, false)
		var legacy: Dictionary = state.duplicate(true)
		var legacy_enemy: Dictionary = legacy["enemies"][0]
		var legacy_action: Dictionary = legacy_enemy["intent"]["actions"][0]
		legacy_action["declared_tiles"] = Areas.shown(legacy_action)
		for field: String in [Areas.FIELD, "area_targeting", "area_source_id", "area_planned_origin", "area_announcement_origin", "area_origin_basis"]:
			legacy_action.erase(field)
		Areas.migrate_combat(legacy)
		legacy_enemy = legacy["enemies"][0]
		legacy_action = legacy_enemy["intent"]["actions"][0]
		probe._expect(Areas.held(legacy_action) and Areas.relative(legacy_action)
			and not legacy_action.has(Areas.DECLARING_INTENT_ID) and Areas.announced_travel_kind(legacy_enemy).is_empty(),
			"Declared tiles use release's current-intent rules and stay presentation-ambiguous")
		_check_deferral_connector(probe, legacy, false)
		print("FEL89 E5 declared_tiles converted: targeting=%s connector=absent" % legacy_action.get("area_targeting", ""))
		library["intents"] = original_intents
		print("FEL89 D5 one exact melee and two deferred shots: candidates=%s connector=absent" % str(candidates))

static func _check_deferral_connector(probe: SceneTree, state: Dictionary, expected: bool) -> void:
	var rest: Dictionary = Badges.build(probe._engine, state, state)
	var shown: Dictionary = {Threats.REST_KEY: rest}
	if rest.has(Badges.FLOOR_KEY): shown[Badges.FLOOR_KEY] = rest[Badges.FLOOR_KEY]
	probe._send(state, shown)
	var parts: Array = probe._board._threat_connectors.parts_by_key.get("enemy_1", [])
	probe._expect(parts.is_empty() != expected and parts.all(func(part: Dictionary) -> bool: return part["kind"] == "shot"),
		"Published Cinder Marks draw a shot only when the legacy kind is known")

static func death_retires_stamps(probe: SceneTree, original: Dictionary) -> void:
	var mark: Vector2i = original["player"]["pos"]
	var pending: Dictionary = {"marks": [mark], Areas.DECLARING_INTENT_ID: "thornwall"}
	var cases := {
		"held_area": {},
		"pending_thornwall": {"type": "briar_weaver", "upheaval_pending": pending},
		"burrow": {"type": "burrow_grub", "erupt_tile": mark, BurrowRules.DECLARING_INTENT: "burrow"},
		"lob": {"type": "slag_mortar", "lob_tiles": [mark], MarkedRules.LOB_DECLARING_INTENT: "lob_slag"},
		"icefall": {"type": "hoarfrost_seer", "icefall_tiles": [mark], MarkedRules.ICEFALL_DECLARING_INTENT: "icefall"},
	}
	for label: String in cases:
		var state: Dictionary = original.duplicate(true)
		var enemy: Dictionary = state["enemies"][0]
		enemy["intent"] = {}
		enemy.merge(cases[label], true)
		if label == "held_area":
			var intent: Dictionary = Cases._intent("iskaldra", "shatterstorm")
			enemy["intent"] = Areas.freeze(probe._engine, state, enemy, intent)
		probe._expect(_has_declaration(enemy), label + " has a declaring stamp before death")
		state = probe._engine._damage_enemy(state, 0, int(enemy["hp"]), false, true, false)
		enemy = state["enemies"][0]
		probe._expect(enemy["hp"] == 0 and not _has_declaration(enemy) and not enemy.has("erupt_tile"),
			label + " retires its stamp on lethal damage")
		Areas.migrate_combat(state)
		probe._expect(not _has_declaration(state["enemies"][0]), label + " stays retired after legacy migration")
	print("FEL89 C6 five death cases: held area, pending Thornwall, Burrow, Lob and Icefall stamps retired")

static func _has_declaration(enemy: Dictionary) -> bool:
	for field: String in [BurrowRules.DECLARING_INTENT, MarkedRules.LOB_DECLARING_INTENT, MarkedRules.ICEFALL_DECLARING_INTENT]:
		if enemy.has(field): return true
	if enemy.get("upheaval_pending", {}).has(Areas.DECLARING_INTENT_ID): return true
	return (enemy.get("intent", {}).get("actions", []) as Array).any(func(action: Dictionary) -> bool:
		return action.has(Areas.DECLARING_INTENT_ID))

static func snapshot_retirement(probe: SceneTree, original: Dictionary) -> void:
	var state: Dictionary = original.duplicate(true)
	var grub: Dictionary = state["enemies"][0]
	grub["type"] = "burrow_grub"
	grub["intent"] = {}
	grub["burrowed"] = true
	grub["erupt_tile"] = state["player"]["pos"]
	grub[BurrowRules.DECLARING_INTENT] = "burrow"
	grub[MarkedRules.LOB_DECLARING_INTENT] = "lob_slag"
	grub[MarkedRules.ICEFALL_DECLARING_INTENT] = "icefall"
	grub["upheaval_pending"] = {Areas.DECLARING_INTENT_ID: "thornwall"}
	var held := {Areas.DECLARING_INTENT_ID: "shatterstorm", Areas.FIELD: [state["player"]["pos"]]}
	grub["intent"] = {"actions": [held]}
	state["enemies"] = [grub]
	var erupted: Dictionary = BurrowView.rise_state(state, {"actor_key": "enemy_1", "to": state["player"]["pos"]})["enemies"][0]
	probe._expect(not erupted.has("erupt_tile") and not erupted.has(BurrowRules.DECLARING_INTENT)
		and grub.has(BurrowRules.DECLARING_INTENT), "The eruption snapshot retires the Burrow warning on its owned copy")
	state["objective"] = {"type": "reach_exit", "special_type": "umbral_snare",
		"exits": [{"target_tile": state["player"]["pos"]}]}
	probe._expect(probe._engine.combat_outcome(state) == "victory", "The hero escaped the Snare")
	var escape: Dictionary = probe._engine.post_combat_board_state(state)
	var retained: Dictionary = escape["enemies"][0]
	probe._expect(retained["hp"] == grub["hp"] and retained["burrowed"] and retained["erupt_tile"] == grub["erupt_tile"]
		and not _has_declaration(retained), "The escape snapshot retires stamps and keeps the living Grub's rules fields")
	var defeat: Dictionary = state.duplicate(true)
	defeat["player"]["hp"] = 0
	var defeated_board: Dictionary = Warnings.defeat_snapshot(defeat)
	var defeated_grub: Dictionary = defeated_board["enemies"][0]
	probe._expect(_has_declaration(defeat["enemies"][0]) and not _has_declaration(defeated_grub)
		and defeated_grub["erupt_tile"] == grub["erupt_tile"] and defeated_grub["hp"] == grub["hp"],
		"The live defeat snapshot scrubs only stamps on an owned copy")
	print("FEL89 E6 live defeat scrubbed living stamps; erupt_tile=%s hp=%d" % [str(defeated_grub["erupt_tile"]), int(defeated_grub["hp"])])
	grub["hp"] = 0
	state["objective"] = {}
	var terminal: Dictionary = probe._engine.post_combat_board_state(state)
	probe._expect(not _has_declaration(terminal["enemies"][0]) and _has_declaration(grub), "A terminal snapshot scrubs stamps from already-dead records")
	var file := FileAccess.open(STALE_STAMP_SAVE, FileAccess.WRITE)
	file.store_var({"mode": "combat", "combat_state": state, "combat_units_schema": 1, "surface_rules_version": 5,
		"pending_escape": {"board_state": state}, "pending_reward": {"board_state": state}})
	file.close()
	var loaded: Dictionary = Store._load_run_dictionary(STALE_STAMP_SAVE)
	probe._expect(not _has_declaration(loaded["combat_state"]["enemies"][0])
		and not _has_declaration(loaded["pending_escape"]["board_state"]["enemies"][0])
		and not _has_declaration(loaded["pending_reward"]["board_state"]["enemies"][0]), "Loading scrubs dead records and saved terminal boards")
	print("FEL89 D6 eruption, preserved Snare victory, terminal snapshots and stale dead saves checked")

static func null_save_shapes(probe: SceneTree) -> void:
	var no_enemies := {"grid": [], "enemies": null}
	var enemy := {"hp": 0, "intent": null, "upheaval_pending": null, BurrowRules.DECLARING_INTENT: "burrow"}
	var partial_action := {Areas.DECLARING_INTENT_ID: "thornwall", "type": "upheaval_mark"}
	var partial := {"hp": 0, "intent": {"actions": [null, "legacy", partial_action]},
		"upheaval_pending": {Areas.DECLARING_INTENT_ID: "thornwall", "marks": null}}
	var mixed := {"grid": [], "enemies": [null, "legacy", enemy, partial]}
	var file := FileAccess.open(STALE_STAMP_SAVE, FileAccess.WRITE)
	file.store_var({"mode": "reward", "pending_escape": {"board_state": no_enemies}, "pending_reward": {"board_state": mixed}})
	file.close()
	var loaded: Dictionary = Store._load_run_dictionary(STALE_STAMP_SAVE)
	var boards: Dictionary = loaded["pending_reward"]["board_state"]
	probe._expect(loaded["pending_escape"]["board_state"]["enemies"] == null and boards["enemies"][0] == null
		and boards["enemies"][1] == "legacy" and boards["enemies"][2] == {"hp": 0, "intent": null, "upheaval_pending": null},
		"Terminal save scrub accepts null rosters, null intents and scalar enemy records")
	var loaded_partial: Dictionary = boards["enemies"][3]
	probe._expect(loaded_partial["intent"]["actions"] == [null, "legacy", {"type": "upheaval_mark"}]
		and loaded_partial["upheaval_pending"] == {"marks": null}, "Null and scalar action records survive stamp cleanup")
	Areas.migrate_combat(no_enemies)
	Areas.migrate_combat(mixed)
	probe._expect(not enemy.has(BurrowRules.DECLARING_INTENT) and not partial_action.has(Areas.DECLARING_INTENT_ID),
		"Area migration safely scrubs valid stamps alongside malformed records")
	print("FEL89 E7 null and scalar save containers preserved; valid stale stamps scrubbed")

static func nonnumeric_health_save(probe: SceneTree) -> void:
	var state: Dictionary = AreaFixture.fixture("iskaldra")
	AreaFixture.declare(probe._engine, state, "shatterstorm")
	var living: Dictionary = state["enemies"][0]
	var held: Dictionary
	for action: Dictionary in living["intent"]["actions"]:
		if Areas.held(action):
			held = action
			break
	probe._expect(held.has(Areas.DECLARING_INTENT_ID), "The save fixture starts with an authored held warning")
	held.erase(Areas.DECLARING_INTENT_ID)
	var null_hp := {"id": 2, "type": "burrow_grub", "hp": null, "intent": {},
		BurrowRules.DECLARING_INTENT: "burrow"}
	var scalar_hp := {"id": 3, "type": "slag_mortar", "hp": "legacy", "intent": {},
		MarkedRules.LOB_DECLARING_INTENT: "lob_slag"}
	var dead := {"id": 4, "type": "briar_weaver", "hp": 0, "intent": {},
		"upheaval_pending": {Areas.DECLARING_INTENT_ID: "thornwall"}}
	state["enemies"] = [null_hp, scalar_hp, dead, living]
	var file := FileAccess.open(STALE_STAMP_SAVE, FileAccess.WRITE)
	file.store_var({"mode": "combat", "combat_state": state, "combat_units_schema": 1, "surface_rules_version": 5})
	file.close()
	var loaded: Dictionary = Store._load_run_dictionary(STALE_STAMP_SAVE)
	var enemies: Array = loaded.get("combat_state", {}).get("enemies", [])
	probe._expect(enemies.size() == 4, "A combat save loads all four enemy records")
	if enemies.size() != 4: return
	var scrubbed: bool = not _has_declaration(enemies[0]) and not _has_declaration(enemies[1]) and not _has_declaration(enemies[2])
	var recovered: String = ""
	for action: Dictionary in enemies[3]["intent"]["actions"]:
		if Areas.held(action):
			recovered = action.get(Areas.DECLARING_INTENT_ID, "")
			break
	probe._expect(scrubbed and recovered == "shatterstorm", "A malformed HP does not stop later scrubs or recovery")
	probe._expect(enemies[0]["hp"] == null and enemies[1]["hp"] == "legacy" and enemies[2]["hp"] == 0
		and enemies[3]["hp"] == living["hp"], "Presentation migration preserves the saved HP values")
	print("FEL89 F3 save loaded records=%d hp_null=%s hp_scalar=%s scrubbed=%s later_recovered=%s" %
		[enemies.size(), enemies[0]["hp"] == null, enemies[1]["hp"], scrubbed, recovered])

static func thornwall_identity(probe: SceneTree, state: Dictionary) -> void:
	var weaver: Dictionary = state["enemies"][0]
	weaver["type"] = "briar_weaver"
	weaver["footprint"] = Vector2i.ONE
	var intent: Dictionary = Cases._intent("briar_weaver", "thornwall")
	weaver["intent"] = Areas.freeze(probe._engine, state, weaver, intent)
	var action: Dictionary = intent["actions"][0]
	var result: Dictionary = probe._engine.BrambleRules.resolve(probe._engine, state.duplicate(true), 0, action)
	var clean: Dictionary = result["enemies"][0]["upheaval_pending"]
	var mismatched: Dictionary = action.duplicate(true)
	mismatched[Areas.DECLARING_INTENT_ID] = "rime_talon"
	result = probe._engine.BrambleRules.resolve(probe._engine, state.duplicate(true), 0, mismatched)
	var pending: Dictionary = result["enemies"][0]["upheaval_pending"]
	probe._expect(not pending["marks"].is_empty() and pending == clean and pending[Areas.DECLARING_INTENT_ID] == "thornwall",
		"Thornwall stores its known identity independently of incoming stamps")
	print("FEL89 D7 Thornwall stamp=%s resolved_marks=%d identical_for_conflicting_stamp=%s" %
		[pending[Areas.DECLARING_INTENT_ID], pending["marks"].size(), str(pending == clean)])

static func burrow_arc(probe: SceneTree, state: Dictionary) -> void:
	var grub: Dictionary = state["enemies"][1]
	grub["type"] = "burrow_grub"
	grub["pos"] = Vector2i(7, 6)
	grub["footprint"] = Vector2i.ONE
	grub["intent"] = Cases._intent("burrow_grub", "burrow")
	state["enemies"] = [grub]
	state["player"]["pos"] = Vector2i(2, 2)
	probe._board._navigation_zoom = 1.0
	var shown: Dictionary = {"visible_enemy_ids": [int(grub["id"])], "reduced_motion": true}
	probe._send(state, shown)
	BurrowRules.resolve(probe._engine, state, 0, grub["intent"]["actions"][0])
	state["player"]["pos"] = Vector2i(2, 3)
	var start: int = Time.get_ticks_usec()
	probe._send(state, shown)
	var elapsed: int = Time.get_ticks_usec() - start
	var parts: Array = probe._board._threat_connectors.parts_by_key.get("enemy_2", [])
	probe._expect(parts.size() == 1 and parts[0]["tiles"] == [Vector2i(2, 2)], "Burrow marks the original hero tile")
	if parts.is_empty(): return
	var shapes: Array = parts[0]["shapes"]
	probe._expect(shapes.size() > 1 and is_zero_approx(shapes[0]["arc_from"]), "Burrow retains the first dash at the lifted origin")
	print("FEL89 C1 Burrow board submission: %.3fms dashes=%d first=%.3fpx clearance=%.6fpx" %
		[elapsed / 1000.0, shapes.size() - 1, shapes[0]["arc_from"], check_arc(probe, shapes, 1.0)])

static func check_arc(probe: SceneTree, shapes: Array, zoom: float) -> float:
	probe._expect(shapes.size() > 1, "The arc includes strokes as well as its head")
	for i: int in range(shapes.size() - 1):
		var length: float = shapes[i]["arc_to"] - shapes[i]["arc_from"]
		probe._expect(length <= Style.DASH_LENGTH_PX * zoom + 0.00001, "The dash stays within its authored maximum")
	var minimum: float = INF
	for i: int in range(shapes.size() - 1):
		var separation: float = Arc.polygon_clearance(shapes[i]["polygon"], shapes[-1]["polygon"])
		probe._expect(separation >= Style.DASH_POLYGON_CLEARANCE_PX - 0.00001, "The dash polygon clears the head by at least one screen pixel")
		if i > 0:
			var piece_clearance: float = Arc.polygon_clearance(shapes[i]["polygon"], shapes[i - 1]["polygon"])
			probe._expect(piece_clearance >= Style.DASH_POLYGON_CLEARANCE_PX - 0.00001, "Consecutive dash polygons clear each other")
		minimum = minf(minimum, separation)
	return minimum
