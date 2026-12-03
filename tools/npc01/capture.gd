extends SceneTree
## Real-renderer proof for the released greetings at the authored UI scale.
## Headless runs assert presentation and memory without saving images.

const Table = preload("res://scripts/npc_line_table.gd")
const Boons = preload("res://scripts/opening_boon_rules.gd")
const Profile = preload("res://scripts/progression_store.gd")
const Memory = preload("res://scripts/npc_line_memory.gd")
const Run = preload("res://scripts/run_engine.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Graft = preload("res://tests/suites/graftwright_suite.gd")
const Scene = preload("res://scenes/run_scene.tscn")

const SIZE := Vector2i(1920, 1080)
const OUTPUT: String = "res://output/npc-01"
const FIXTURE_SEED: int = 73491
const SETTLE_FRAMES: int = 5
const FIXTURE_GREETING: String = "Vyraketh"
const PAINT_SETTLE_SECONDS: float = 0.35
const THAROKH_RUN: int = 2
const SHOP_RUN: int = 3
const WORKSHOP_RUN: int = 6
const WORLD_SECTION_INDEX: int = 1
const SHOP_EMBERS: int = 120
const WORKSHOP_LEVEL: int = 3
const WORKSHOP_PREVIOUS_LEVEL: int = 2
const WORKSHOP_PREVIOUS_VISITS: int = 2
const LEGACY_IDS := ["em_awakening", "em_umbra_warning", "em_first_meeting", "em_return",
	"scavenger_default", "scavenger_shop_welcome", "graftwright_default"]

var _canvas: SubViewport
var _scene: Control
var _failed: bool = false
var _headless: bool = false

func _initialize() -> void:
	_headless = DisplayServer.get_name() == "headless"
	if _headless:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	_run.call_deferred()

func _run() -> void:
	Profile.set_storage_path("user://npc01_probe_profile.json")
	Profile.set_run_storage_path("user://npc01_probe_run.save")
	Settings.set_storage_path("user://npc01_probe_settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = 1.0
	Settings.save_settings(settings)
	root.content_scale_size = SIZE
	root.size = SIZE
	_canvas = SubViewport.new()
	_canvas.size = SIZE
	_canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_canvas)
	if not _headless: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var director_rows: Array = Table.entries()
	Table._entries = director_rows.filter(func(entry: Dictionary) -> bool: return entry["id"] in LEGACY_IDS)
	var engine := Run.new()
	var profile: Dictionary = Profile.prepare_for_new_run(Profile.default_data())
	Profile.save_data(profile)
	Profile.save_run_state(engine.create_new_run(FIXTURE_SEED, profile))
	root.set_meta("labyrinth_resume_saved_run", true)
	_scene = Scene.instantiate()
	_canvas.add_child(_scene)
	await _settle()

	var opening: Dictionary = _scene.get("_dialogue_script")
	_expect(opening.get("id") == "emaciated_first_meeting", "Entrance opens the migrated scene")
	_scene.call("_complete_current_dialogue_line")
	await _capture("emaciated_man.png")
	_scene.call("_close_dialogue")
	_scene.call("_close_large_map")

	var shop_run: Dictionary = _shop_fixture(engine, Profile.mark_emaciated_first_meeting_seen(profile))
	if not shop_run.is_empty():
		await _load(shop_run)
		await _check_panel("ScavengerDialogueBody", "scavenger", "scavenger_shop_welcome", "scavenger.png")
	else:
		_expect(false, "Scavenger proof seed has a shop")

	for spare: bool in [true, false]:
		var graft: Dictionary = Graft.fixture()
		if not spare: graft["equipment_inventory"] = []
		await _load(graft)
		await _check_panel("GraftwrightDialogueBody", "graftwright", "graftwright_default",
			"graftwright_spare.png" if spare else "graftwright_no_spare.png")
	Table._entries = director_rows
	await _capture_reactive(engine)
	preload("res://scripts/run_persistence.gd").flush(_scene)
	_scene.queue_free()
	await process_frame
	print("NPC01 GREETING PROBE: %s (%s)" % ["FAIL" if _failed else "PASS", "headless semantics" if _headless else "1920x1080 at 100%"])
	quit(1 if _failed else 0)

func _capture_reactive(engine: RefCounted) -> void:
	var fallen: Dictionary = _returning_profile(THAROKH_RUN)
	fallen = Profile.record_chronicle(fallen, {"run_id": "proof-tharokh", "outcome": "defeat",
		"section_index": WORLD_SECTION_INDEX, "killer_id": "tharokh", "killer_kind": "dragon"})
	var entrance: Dictionary = engine.create_new_run(FIXTURE_SEED, fallen)
	entrance.erase(Boons.STATE_KEY)
	await _load_reactive(entrance, "tharokh")
	var script: Dictionary = _scene.get("_dialogue_script")
	var pick: Dictionary = script.get("npc_line_pick", {})
	_expect(str(pick.get("id", "")).begins_with("em_killed_by_dragon_"), "Tharokh defeat picks the director's dragon greeting")
	var opening_body: RichTextLabel = _scene.get("_dialogue_text_label")
	_expect(opening_body.get_parsed_text().contains("Tharokh") and not opening_body.get_parsed_text().contains("{killer_name}")
		and not opening_body.get_parsed_text().contains("the Worldspine"), "Entrance renders Tharokh's short name")
	_scene.call("_complete_current_dialogue_line")
	print("NPC01 CAPTURE emaciated_man_tharokh.png pick=%s" % pick.get("id", ""))
	await _capture("emaciated_man_tharokh.png")

	var shop_profile: Dictionary = _returning_profile(SHOP_RUN)
	var shop: Dictionary = _shop_fixture(engine, shop_profile)
	if not shop.is_empty():
		shop["run_stats"]["dragons_slain"] = ["vyraketh"]
		shop = engine.set_held_embers(shop, SHOP_EMBERS)
		await _load_reactive(shop, "dragon_shop")
		await _check_panel("ScavengerDialogueBody", "scavenger", "sc_dragon_blood", "scavenger_dragon_blood.png")
	else:
		_expect(false, "Dragon proof seed has a shop")

	var veteran: Dictionary = _returning_profile(WORKSHOP_RUN)
	veteran["level"] = WORKSHOP_LEVEL
	veteran[Memory.KEY] = {"graftwright": {"times_met": WORKSHOP_PREVIOUS_VISITS, "last_met_run": WORKSHOP_RUN - 1,
		"last_met_level": WORKSHOP_PREVIOUS_LEVEL}}
	var graft: Dictionary = Graft.fixture()
	graft["run_index"] = WORKSHOP_RUN
	graft["progression"] = veteran
	await _load_reactive(graft, "steadier_workshop")
	await _check_panel("GraftwrightDialogueBody", "graftwright", "gw_steadier", "graftwright_steadier.png")

func _returning_profile(run_index: int) -> Dictionary:
	var profile: Dictionary = Profile.mark_emaciated_first_meeting_seen(Profile.default_data())
	profile["run_counter"] = run_index
	return profile

func _load_reactive(state: Dictionary, name: String) -> void:
	Profile.set_storage_path("user://npc01_probe_%s_profile.json" % name)
	Profile.set_run_storage_path("user://npc01_probe_%s_run.save" % name)
	Profile.save_data(state["progression"])
	await _load(state)

func _load(state: Dictionary) -> void:
	_scene.set("_progression", Profile.load_data())
	_scene.call("_load_run_state", state)
	await _settle()

func _check_panel(body_name: String, npc: String, expected_pick: String, filename: String) -> void:
	var body: Label = _scene.find_child(body_name, true, false) as Label
	_expect(body != null and body.is_visible_in_tree() and not body.text.is_empty(), body_name + " presents the greeting body")
	if npc == "graftwright" and body != null:
		var workshop: Control = _scene.get("_graftwright_view")
		if expected_pick == "gw_steadier":
			var greeting: String = workshop.get("_greeting")
			workshop.show_greeting("")
			var instruction: String = body.text
			workshop.show_greeting(greeting)
			_expect(not greeting.is_empty() and body.text == greeting + "\n\n" + instruction,
				"Director greeting precedes the unchanged workshop instruction")
		else:
			var instruction: String = body.text
			workshop.show_greeting(FIXTURE_GREETING)
			_expect(body.text == FIXTURE_GREETING + "\n\n" + instruction, "Workshop uses a blank line before its fixed instruction")
			workshop.show_greeting("")
	var profile: Dictionary = _scene.get("_progression")
	var memory: Dictionary = Memory.for_npc(profile, npc).duplicate(true)
	_expect(memory.get("presented_id") == expected_pick, npc + " commits its presented entry")
	_scene.call("_refresh_choice_bar")
	var refreshed: Dictionary = _scene.get("_progression")
	_expect(Memory.for_npc(refreshed, npc) == memory, npc + " rebuild does not consume a second pick")
	print("NPC01 CAPTURE %s pick=%s" % [filename, memory.get("presented_id", "")])
	await _capture(filename)

func _shop_fixture(engine: RefCounted, profile: Dictionary) -> Dictionary:
	var state: Dictionary = engine.create_new_run(FIXTURE_SEED, profile)
	for room: Dictionary in state.get("rooms", {}).values():
		if room.get("type") != "scavenger": continue
		room["revealed"] = true
		room["visited"] = true
		room["cleared"] = true
		state["current_room"] = room["coord"]
		state["current_room_layout"] = engine.call("_display_layout_for_room", FIXTURE_SEED, room, Vector2i.RIGHT)
		return state
	return {}

func _capture(filename: String) -> void:
	await _settle()
	if _headless: return
	await RenderingServer.frame_post_draw
	var path: String = OUTPUT.path_join(filename)
	var image: Image = _canvas.get_texture().get_image()
	_expect(image != null and not image.is_empty() and image.save_png(path) == OK, "Writes " + filename)
	print(ProjectSettings.globalize_path(path))

func _settle() -> void:
	for _frame: int in SETTLE_FRAMES: await process_frame
	if not _headless: await create_timer(PAINT_SETTLE_SECONDS).timeout

func _expect(ok: bool, message: String) -> void:
	if ok: return
	_failed = true
	push_error(message)
