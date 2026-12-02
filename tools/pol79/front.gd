extends RefCounted

const ChronicleFixture = preload("res://tests/chronicle_probe.gd")
const Store = preload("res://scripts/progression_store.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Route = preload("res://tools/scn02/entry_route.gd")
const Objective = preload("res://scripts/combat_objective_rules.gd")
const EngineRules = preload("res://scripts/run_engine.gd")
const DEPTH_UNLOCK := 1
const PRIOR_DESCENTS := 1
const SECTION_INDEX := 0

static func run(t) -> void:
	await title(t)
	if t._failed: return
	await start(t)
	if t._failed: return
	await pre_battle(t)

static func title(t) -> void:
	var fresh: Dictionary = Store.default_data()
	t.begin("title_fresh", "Title, fresh profile", "Boot MainMenu with a new isolated profile and no checkpoint.")
	await t.menu(fresh)
	if not await t.frame(t.shown(t.scene.start_button) and t.scene.continue_button.disabled and not t.shown(t.scene.resume_panel)): return

	t.begin("title_continue", "Title, Continue available", "Save a seeded in-progress descent, then boot MainMenu and let it read the checkpoint.")
	await t.menu(fresh, t._run_engine.create_new_run(t.SEED, fresh))
	if not await t.frame(t.shown(t.scene.continue_button) and not t.scene.continue_button.disabled): return

	for heading: String in ["AUDIO", "DISPLAY", "ACCESSIBILITY", "CONTROLS"]:
		t.begin("title_settings_" + heading.to_lower(), "Title Settings, " + heading.capitalize(), "Open Settings from MainMenu and scroll its own ScrollContainer to the " + heading + " heading.")
		if heading == "AUDIO":
			t.scene._on_settings_button_pressed()
			await t.settle()
		var panel: Control = t.scene.settings_panel
		var scroll := panel.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
		var label: Label
		for child: Node in scroll.find_children("*", "Label", true, false):
			if child.text == heading:
				label = child
				break
		if not t.require_state(label != null and panel.visible, "Settings heading was not found."): return
		var head_y: float = label.get_global_rect().position.y - scroll.get_global_rect().position.y
		scroll.scroll_vertical = roundi(float(scroll.scroll_vertical) + head_y)
		await t.settle()
		if not await t.frame(scroll.get_global_rect().encloses(label.get_global_rect())): return

	t.begin("title_chronicle_empty", "Chronicle, no records", "Boot a fresh title and open Chronicle through its menu action.")
	await t.menu(fresh)
	t.scene._on_chronicle_button_pressed()
	await t.settle()
	if not await t.frame(t.shown(t.scene._chronicle.find_child("ChronicleEmpty", true, false))): return

	t.begin("title_chronicle_three", "Chronicle, three records", "Boot with the existing Chronicle fixture profile and open Chronicle from the title.")
	var source: Array[Dictionary] = Store.chronicle_records(ChronicleFixture.seeded_profile())
	var recorded: Dictionary = fresh
	for index: int in [2, 1, 0]:
		recorded = Store.record_chronicle(recorded, source[index])
	await t.menu(recorded)
	t.scene._on_chronicle_button_pressed()
	await t.settle()
	if not await t.frame(t.shown(t.scene._chronicle) and t.scene._chronicle.records.size() == 3 and not t.shown(t.scene._chronicle.find_child("ChronicleEmpty", true, false))): return

	t.begin("title_grimoire", "Grimoire from the title", "Open the title Grimoire using the MainMenu button handler.")
	await t.menu(fresh)
	t.scene._on_grimoire_button_pressed()
	await t.settle()
	if await t.frame(t.shown(t.scene._grimoire)):
		t.scene._grimoire.close()
		await t.settle()

static func start(t) -> void:
	t.begin("start_new_descent", "New Descent", "Use New Descent from a profile with one unlocked Umbra Depth.")
	var unlocked: Dictionary = t.profile.duplicate(true)
	unlocked[Store.UMBRA_DEPTH_UNLOCKED_KEY] = DEPTH_UNLOCK
	await t.menu(unlocked)
	t.scene._on_start_button_pressed()
	await t.settle()
	if not await t.frame(t.shown(t.scene._new_descent_panel)): return

	t.begin("start_opening_boon", "Opening boon", "Boot a new run on an awakened profile at the normal new-game entry point, then speak to the Emaciated Man.")
	var awakened: Dictionary = t.profile.duplicate(true)
	awakened[Store.EMACIATED_AWAKENING_SEEN_KEY] = true
	awakened["run_counter"] = PRIOR_DESCENTS
	await t.menu(awakened)
	if not await t.new_run(): return
	t.scene._speak_to_emaciated_man()
	await t.settle()
	if not await t.frame(t.shown(t.scene._opening_boon_flow.overlay)): return

	t.begin("start_section_map", "First section map", "Decline the opening boon, close its response dialogue, and follow the entrance map handoff.")
	var decline := t.scene.find_child("DeclineOpeningBoon", true, false) as Button
	if not t.press(decline): return
	await t.settle()
	t.scene._close_dialogue()
	if not await t.wait_for(func() -> bool: return t.shown(t.scene._large_map_scrim)):
		t.scene._open_large_map()
	await t.settle()
	if not await t.frame(t.shown(t.scene._large_map_scrim) and t.scene._run_state["current_room"] == Vector2i.ZERO): return

	t.begin("start_mid_section_map", "Mid-section map with visited rooms", "Follow the generated section route through an encounter and its reward, resume before a subsequent room, and open the map.")
	var initial: Dictionary = t.scene._run_state
	var visited: Dictionary = {}
	for room: Dictionary in initial["rooms"].values():
		if int(room.get("section_index", -1)) != SECTION_INDEX or int(room.get("depth", 0)) < 3: continue
		visited = Route.before_last(t._run_engine, initial, Route.find(initial, room["coord"]))
		if not visited.is_empty(): break
	if not await t.resume(visited): return
	if not t.shown(t.scene._large_map_scrim): t.scene._open_large_map()
	await t.settle()
	var count: int = 0
	for room: Dictionary in t.scene._run_state["rooms"].values():
		if bool(room.get("visited", false)): count += 1
	await t.frame(t.shown(t.scene._large_map_scrim) and count > 1)

static func pre_battle(t) -> void:
	t.begin("pre_normal", "Normal fight preview", "Take an available generated combat-room door through move_to_pre_battle and resume its inspection report.")
	var initial: Dictionary = t._run_engine.create_new_run(t.SEED, t.profile)
	var coord: Vector2i = t._first_available_room_coord_of_type(initial, "combat")
	var ordinary: Dictionary = t._run_engine.move_to_pre_battle(initial, coord)
	if not await show_preview(t, ordinary, Objective.KILL_ALL): return

	t.begin("pre_equip", "Pre-battle Equip", "Activate PreBattleEquipButton from the normal encounter report.")
	var equip := t.scene.find_child("PreBattleEquipButton", true, false) as Button
	if not t.press(equip): return
	await t.settle()
	if not await t.frame(t.shown(t.scene._upgrade_scrim) and t.scene._progression_overlay_mode == "equipment"): return

	t.begin("pre_objective", "Objective fight preview", "Follow the generated route to a named alternative objective and enter via move_to_pre_battle.")
	var other: Dictionary = {}
	var expected: String = ""
	for room: Dictionary in initial["rooms"].values():
		if int(room.get("section_index", -1)) != SECTION_INDEX or str(room.get("type", "")) not in ["combat", "special"]: continue
		var kind: String = Objective.build_for_room(t.SEED, room, Vector2i.RIGHT)["type"]
		if kind == Objective.KILL_ALL: continue
		coord = room["coord"]
		var before: Dictionary = Route.before_last(t._run_engine, initial, Route.find(initial, coord))
		if before.is_empty(): continue
		other = t._run_engine.move_to_pre_battle(before, coord)
		var preview: Dictionary = t._run_engine.pre_battle_preview_state(other, t._run_engine.prepare_pre_battle_combat(other))
		expected = str(preview.get("combat_state", {}).get("objective", {}).get("type", ""))
		if not expected.is_empty() and expected != Objective.KILL_ALL: break
		other = {}
	if not await show_preview(t, other, expected): return

	t.begin("pre_guardian", "Guardian preview", "Resume the existing Ashen Reaver pre-battle inspection fixture.")
	if not await show_preview(t, t.run_fixture("guardian", {"guardian_case": "pre_battle"}), Objective.KILL_LEADER): return

	t.begin("pre_dragon", "Dragon preview", "Resume the existing depth-4 Vyraketh pre-battle inspection fixture.")
	await show_preview(t, t.run_fixture("dragon", {"dragon_case": "pre_battle"}), Objective.KILL_LEADER)

static func show_preview(t, state: Dictionary, objective: String) -> bool:
	if not await t.resume(state): return false
	var actual: Dictionary = t.scene._pre_battle_preview_for_current_room()
	var objective_type: String = str(actual.get("combat_state", {}).get("objective", {}).get("type", ""))
	if not t.require_state(t.mode() == EngineRules.MODE_PRE_BATTLE and t.shown(t.scene._pre_battle_scrim), "Encounter report did not open in pre_battle (mode %s)." % t.mode()): return false
	if not t.require_state(objective_type == objective, "Expected %s objective, got %s." % [objective, objective_type]): return false
	return await t.frame(true)
