extends "res://tests/pre_battle_fixture.gd"
## One semantic walk for headless proof and the native PNG run.

const Catalog = preload("res://tools/txt47/catalog_proof.gd")
const Dragon = preload("res://tools/dragon_boss_inspection.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Event = preload("res://scripts/event_view.gd")
const EventFixtures = preload("res://tests/suites/event_view_suite.gd")
const EventRewards = preload("res://scripts/event_reward_preview.gd")
const Menus = preload("res://tools/txt47/menu_proof.gd")
const Omens = preload("res://scripts/omen_rules.gd")
const Rites = preload("res://scripts/rite_rules.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Inline = preload("res://scripts/inline_icon_text.gd")

const RITE_ID := "rite_of_hoarfrost"
const RITE_DESCRIPTION := "When one of your Ice cards Staggers an enemy, gain 3 Block and Draw 1."
const RITE_DURATION := "Lasts for the rest of combat."
const DRAGON_OPTIONS := {"dragon_id": "iskaldra", "dragon_depth": 4, "dragon_case": "pre_battle"}
const MOVE_TITLE := "Shatterstorm"
const MOVE_TEXT := "Move 1 · Melee 7 · Range 1, +1 per Crystal Mantle · removes all Crystal Mantle"
const WHITEOUT_TITLE := "Whiteout Lance"
const WHITEOUT_TEXT := "Melee 6 · Range 3 · Ice · On Ice: also Stagger 6"
const EVENT_ID := "whispering_well"
const EVENT_CHOICE := "drink"
const EVENT_PREVIEW := "Bane: Dread. Start each combat with 3 Expose. (3 combats)"
const EVENT_RESULT := "Bane: Dread (3 combats)."
const RELIC_COPY := {
	"changelings_rattle": "that enemy gains Stagger 3 and Expose 2.",
	"widow_thread": "your attacks also give Expose 1.",
	"glassway_compass": "to Swap with that Illusion, skipping the tiles between.",
}
const UI_SCALE := 1.0
const TOOLTIP_GAP := Vector2(12, 12)
const TOOLTIP_Z := 2201
const SETTLE_FRAMES := 4

var _output: String
var _dry: bool
var _states: PackedStringArray

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_index: int = args.find("--out")
	_output = args[out_index + 1] if out_index >= 0 and out_index + 1 < args.size() else ""
	_dry = DisplayServer.get_name() == "headless"
	if not _output.is_absolute_path() or DirAccess.make_dir_recursive_absolute(_output) != OK:
		_fail("Supply a writable absolute --out path.")
		quit(1)
		return
	_setup()
	_viewport.gui_embed_subwindows = true
	Settings.set_storage_path("user://txt47-settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["reduced_motion"] = true
	settings["ui_scale"] = UI_SCALE
	Settings.save_settings(settings)
	Settings.apply_settings(settings, null, false)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = PROBE_VIEWPORT
	root.content_scale_factor = UI_SCALE
	root.mode = Window.MODE_WINDOWED
	if _dry:
		root.size = PROBE_VIEWPORT
		# Some production presentation paths wait for a renderer frame barrier.
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Catalog.check_singular_omen(self)
	Catalog.check_rite_bodies(self)
	await _event()
	await _battle()
	var contract: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/txt47/proof.json"))
	_expect(_states.size() == int(contract["min_images"]), "Every contracted surface was reached.")
	var manifest := FileAccess.open(_output.path_join("states.txt"), FileAccess.WRITE)
	_expect(manifest != null, "Write the proof state manifest.")
	if manifest != null:
		manifest.store_string("\n".join(_states) + "\n")
	print("TXT47 SURFACES %s: %d states at 1920x1080, 100%% UI scale (%s)" %
		["FAIL" if _failed else "PASS", _states.size(), "headless semantics" if _dry else "native PNGs"])
	quit(int(_failed))

func _event() -> void:
	var state: Dictionary = EventFixtures.fixture(EVENT_ID)
	var view := Event.new()
	_viewport.add_child(view)
	view.present(state, true)
	view.finish_animation_for_test()
	var preview: String = ""
	for choice: Button in view.choices:
		if choice.choice_id != EVENT_CHOICE: continue
		for row: RichTextLabel in choice.rows:
			var text: String = Inline.plain_text(row.get_meta("event_source_text", ""))
			if text.begins_with("Bane: Dread") and row.is_visible_in_tree():
				preview = text
	await capture_state("event_choice", view, preview == EVENT_PREVIEW, preview)
	var reward: Control = EventRewards.build(EventRewards.outcome_line({"type": "omen", "id": "dread"}), state)
	_viewport.add_child(reward)
	var reward_duration: PackedStringArray = visible_words(reward).split("\n", false)
	_expect(reward_duration.has("3 combats"), "The omen reward plate displays 3 combats.")
	reward.free()
	view.present(RunEngine.new().resolve_map_event(state, EVENT_CHOICE), true)
	view.finish_animation_for_test()
	await capture_state("event_result", view, visible_words(view).contains(EVENT_RESULT), EVENT_RESULT)
	view.queue_free()
	await process_frame

func _battle() -> void:
	var profile: Dictionary = Tutorial.dismiss_tutorial(ProgressionStore.default_data())
	for id: String in Tutorial.prompt_ids():
		profile = Tutorial.resolve_progression(profile, id)
	var engine := RunEngine.new()
	var base: Dictionary = engine.create_new_run(Dragon.seed_for_options(DRAGON_OPTIONS), profile)
	var pre_battle: Dictionary = Dragon.build(engine, Combat.new(), base, DRAGON_OPTIONS)
	var combat: Dictionary = engine.begin_pre_battle_combat(Omens.add(pre_battle, "leaden_limbs"))
	combat["relics"] = RELIC_COPY.keys()
	combat["combat_state"]["relics"] = RELIC_COPY.keys()
	_expect(Rites.start(combat["combat_state"], RITE_ID, GameData.card_def(RITE_ID)), "Stage an active Rite in a real combat checkpoint.")
	_expect(ProgressionStore.save_run_state(combat), "Save the isolated active Rite checkpoint.")
	var resumed: Dictionary = ProgressionStore.load_saved_run()
	var rites: Array = Rites.active_rites(resumed.get("combat_state", {}))
	_expect(not rites.is_empty() and str(rites[0]["description"]).begins_with("Rite: "), "Checkpoint preserves the stored Rite prefix.")
	var scene: Node = await _instance(resumed)
	scene._close_large_map()
	await _settle()

	var badge := scene.find_child("Omen_leaden_limbs", true, false) as Control
	if badge == null:
		_fail("Combat has no Leaden Limbs badge.")
	else:
		badge.grab_focus()
		await _settle()
		var omen: Control = badge.get("_focus_tooltip")
		var words: String = visible_words(omen)
		await capture_state("omen_badge", omen, badge.tooltip_text.ends_with("3 combats left") and
			words.contains("1 less Movement.") and words.contains("3 combats left"), words)
		badge.release_focus()

	var rite := scene.find_child("ActiveRite_0", true, false) as Control
	if rite == null:
		_fail("Combat has no active Rite badge after checkpoint resume.")
	else:
		var panel := rite.call("_make_custom_tooltip", rite.tooltip_text) as Control
		await place_tooltip(panel, rite)
		var expected: String = "Rite of Hoarfrost\n%s\n%s" % [RITE_DESCRIPTION, RITE_DURATION]
		var words: String = visible_words(panel)
		var visible: String = "RITE OF HOARFROST\n%s\n%s" % [RITE_DESCRIPTION, RITE_DURATION]
		await capture_state("active_rite", panel, rite.tooltip_text == expected and words.contains(visible), words)
		panel.queue_free()

	await _relics(scene)
	await Catalog.pages(self, scene)
	await scene._load_run_state(pre_battle)
	await _settle()
	await _known_moves(scene)
	await Menus.run(self, scene, engine, base)
	scene.queue_free()
	await process_frame

func _relics(scene: Node) -> void:
	for id: String in RELIC_COPY:
		var badge: Control
		for child: Node in scene._relic_icon_grid.get_children():
			if child.get_meta("relic_id", "") == id:
				badge = child as Control
				break
		if not is_instance_valid(badge):
			_fail("Missing owned relic badge: " + id)
			continue
		badge.grab_focus()
		var stack: Control = scene._card_focus_tooltip_stack
		await _settle()
		var words: String = visible_words(stack)
		await capture_state("relic_" + id, stack, stack.get("_follow_target") == badge and
			words.contains(str(GameData.relic_def(id)["name"]).to_upper()) and words.contains(RELIC_COPY[id]), words)
		badge.release_focus()

func _known_moves(scene: Node) -> void:
	var roster: Array = scene._pre_battle_preview_run_state.get("combat_state", {}).get("enemies", [])
	for enemy: Dictionary in roster:
		if enemy.get("type") != DRAGON_OPTIONS["dragon_id"]: continue
		scene._open_pinned_pre_battle_inspection("enemy", DRAGON_OPTIONS["dragon_id"], null, enemy)
		await _settle()
		var panel: Control = scene._pinned_tooltip_panel
		var moves := panel.find_child("PreBattleKnownMoves", true, false) if panel != null else null
		if moves != null:
			var shatterstorm: Control
			var whiteout: Control
			for row: Control in moves.get_children():
				var words: String = visible_words(row)
				if words.begins_with(MOVE_TITLE + "\n"): shatterstorm = row
				if words.begins_with(WHITEOUT_TITLE + "\n"): whiteout = row
			var valid: bool = _known_move_effect(shatterstorm, MOVE_TEXT) and _known_move_effect(whiteout, WHITEOUT_TEXT)
			await capture_state("iskaldra_known_moves", shatterstorm, valid, visible_words(shatterstorm) + "\n" + visible_words(whiteout))
			return
	_fail("Could not open Iskaldra's Shatterstorm row from pre-battle.")

func _known_move_effect(row: Control, text: String) -> bool:
	if row == null or not row.is_visible_in_tree(): return false
	var effect := row.find_child("PreBattleMoveEffect", true, false) as Label
	return effect != null and effect.text == text and effect.get_parent().get_child(0).has_meta("inline_pattern_count")

func place_tooltip(panel: Control, anchor: Control) -> void:
	panel.top_level = true
	panel.z_as_relative = false
	panel.z_index = TOOLTIP_Z
	anchor.add_child(panel)
	await _settle()
	var point: Vector2 = anchor.get_global_rect().end + TOOLTIP_GAP
	panel.global_position = point.clamp(Vector2.ZERO, Vector2(PROBE_VIEWPORT) - panel.size)

func capture_state(id: String, owner: Control, valid: bool, copy: String) -> void:
	await _settle()
	if not valid or not is_instance_valid(owner) or not owner.is_visible_in_tree() or _viewport.size != PROBE_VIEWPORT or not is_equal_approx(Typography.ui_scale(owner), UI_SCALE):
		_fail(id + " did not expose the expected 1920x1080 control. Text: " + copy)
		return
	var bounds: Rect2 = owner.get_global_rect()
	if not bounds.has_area() or not _viewport.get_visible_rect().grow(1.0).encloses(bounds):
		_fail("%s control is clipped in the proof viewport: %s." % [id, bounds])
		return
	var path: String = _output.path_join(id + ".png")
	if not _dry:
		await _capture(path)
		if not FileAccess.file_exists(path):
			return
	_states.append(("would capture " if _dry else "captured ") + path)
	print("TXT47 %s PASS %s" % [id, JSON.stringify(copy)])
	print(_states[-1])

func visible_words(owner: Node) -> String:
	if not is_instance_valid(owner): return ""
	var words := PackedStringArray()
	for child: Node in owner.find_children("*", "Control", true, false):
		if not child.is_visible_in_tree(): continue
		if child is Label: words.append(child.text)
		if child is RichTextLabel: words.append(child.get_parsed_text())
	var text: String = "\n".join(words).replace("\u00a0", " ").replace("\ufffc", "")
	while text.contains("  "):
		text = text.replace("  ", " ")
	return text

func _settle() -> void:
	for frame: int in range(SETTLE_FRAMES):
		await process_frame
