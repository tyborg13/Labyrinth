extends "res://tests/pre_battle_fixture.gd"

const Fixtures = preload("res://tools/hitch_census/fixtures.gd")
const FIXTURE_SEED: int = 83
const DRAGON_DEPTH: int = 4
const WARBAND_TIER: int = 2
const UI_SCALE: float = 1.0
const OUTPUT: String = "user://probes/pol91"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_setup()
	Settings.set_storage_path("user://pol91-settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = UI_SCALE
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	if not Settings.save_settings(settings):
		_fail("Could not save the capture settings")
		quit(1)
		return
	var fixtures := Fixtures.new()
	var dragon: Dictionary = fixtures.make("dragon", FIXTURE_SEED, {
		"dragon_id": "iskaldra", "dragon_depth": DRAGON_DEPTH, "dragon_case": "pre_battle"})
	var warband: Dictionary = fixtures.make("warband", FIXTURE_SEED, {
		"warband_biome": "ice", "warband_tier": WARBAND_TIER, "warband_case": "pre_battle"})
	fixtures.free()
	await _capture_inspection(dragon, "iskaldra", 2)
	await _capture_inspection(warband, "hoarfrost_seer", 1)
	_viewport.queue_free()
	await process_frame
	print(ProjectSettings.globalize_path(OUTPUT))
	print("POL91 CAPTURE %s: %s" % [
		"HEADLESS DRY RUN" if DisplayServer.get_name() == "headless" else "WINDOWED",
		"FAIL" if _failed else "PASS"])
	quit(1 if _failed else 0)

func _capture_inspection(state: Dictionary, id: String, expected_pattern_rows: int) -> void:
	if state.is_empty():
		_fail("Missing pre-battle fixture for " + id)
		return
	var scene: Node = await _instance(state)
	_expect(_viewport.size == PROBE_VIEWPORT and is_equal_approx(root.content_scale_factor, UI_SCALE),
		id + " uses 1920x1080 at 100% UI scale")
	var panel: Control = scene.get("_pre_battle_panel")
	var flow: Control = panel.find_child("PreBattleEnemyFlow", true, false)
	var foe: Button
	for candidate: Node in flow.get_children():
		if candidate.get("enemy").get("type") == id:
			foe = candidate
			break
	if foe == null or not foe.is_visible_in_tree():
		_fail("Missing visible pre-battle foe " + id)
	else:
		foe.pressed.emit()
		await _settle()
		var inspection: Control = scene.get("_pinned_tooltip_panel")
		if inspection == null or not inspection.is_visible_in_tree():
			_fail("Could not pin pre-battle inspection for " + id)
		else:
			var effects: Array[Node] = inspection.find_children("PreBattleMoveEffect", "RichTextLabel", true, false)
			_expect(effects.size() == expected_pattern_rows, id + " has every expected inline move row")
			var viewport_rect: Rect2 = _viewport.get_visible_rect()
			for effect: RichTextLabel in effects:
				_expect(effect.is_visible_in_tree() and viewport_rect.encloses(effect.get_global_rect())
					and effect.size.y >= effect.get_content_height(), id + " pattern row fits in the capture")
			print("POL91 PINNED INSPECTION: %s, %d inline move rows" % [id, effects.size()])
			if DisplayServer.get_name() != "headless":
				await _capture(OUTPUT.path_join(id + "_pre_battle.png"))
	scene.queue_free()
	await process_frame
