extends "res://tools/fel81/capture.gd"

const Combat = preload("res://scripts/combat_engine.gd")
const FrostFixture = preload("res://tests/suites/en02_enemies_suite.gd")
const PassRed = preload("res://scripts/pass_forecast_red_tiles.gd")
const Rules = preload("res://scripts/battlefield_rules/dispatcher.gd")
const Surfaces = preload("res://scripts/board_surface_rules.gd")
const SOURCE_TIME := 18

var _sampled_frames: int
var _enabled_frames: int
var _open_frames: int
var _open_block_frames: int
var _mismatches: Array[String]

func _run() -> void:
	dry = DisplayServer.get_name() == "headless"
	if not _configure():
		await _finish("Brace proof fixture could not set up")
		return
	var base: Dictionary = Fixture.ordinary_fight()
	if not await _mount(base):
		print("FEL86 BRACE mount ready=%s mode=%s locked=%s" % [
			scene.initial_presentation_is_ready(), scene._run_state.get("mode"), scene._animation_lock])
		await _finish("Ordinary combat could not resume")
		return
	var engine := Combat.new()
	var state: Dictionary = FrostFixture.fixture(engine, "iskaldra")
	var boss: Dictionary = state["enemies"][0]
	boss["hp"] = int(boss["max_hp"]) / 2
	state["battlefield_rule"] = Rules.instance_for("iskaldra", 1)
	Rules.HalfHealth.check(state)
	state["battlefield_rule"]["counter"] = 1
	state["initiative_clock"] = 0
	state["current_actor"] = {"kind": "player", "time": 0, "seq": 0}
	state["turn_queue"] = [{"kind": "enemy", "enemy_id": 1, "time": SOURCE_TIME, "seq": 1}]
	Surfaces.place(state, state["player"]["pos"], "ice")
	Surfaces.place(state, Vector2i(4, 4), "ice")
	state["room_coord"] = base["current_room"]
	base["combat_state"] = state
	if not await _load(base, "brace"):
		await _finish("Brace combat could not resume")
		return
	var chip: Button = scene._selected_card_forecast_chip()
	if not is_instance_valid(chip):
		await _finish("Pass chip is absent")
		return
	chip.set_meta("pass_pointer_hover", true)
	scene._refresh_selected_card_forecast()
	scene._refresh_stage_view()
	var before: Dictionary = chip.get_meta("pass_forecast_summary", {})
	if not _check(PassRed.rule_contacts(before.get("hero_red_contacts", {})).has(state["player"]["pos"]), "Brace fixture has committed Frostbite contact"):
		await _finish("Brace fixture has no Frostbite")
		return
	await scene._on_card_pressed(0)
	RenderingServer.frame_post_draw.connect(_sample)
	scene._on_confirm_card_play_pressed()
	var settled: bool = await _wait(func() -> bool:
		return not scene._animation_lock and not scene._combat_state["deck"]["hand"].has("brace"))
	await _settle()
	RenderingServer.frame_post_draw.disconnect(_sample)
	print("FEL86 BRACE frames=%d enabled_with_forecast=%d open=%d open_block=%d mismatches=%d" % [
		_sampled_frames, _enabled_frames, _open_frames, _open_block_frames, _mismatches.size()])
	for failure: String in _mismatches: printerr(failure)
	var passed: bool = settled and _open_block_frames > 0 and _mismatches.is_empty()
	await _finish("" if passed else "Brace follow-through must open with Block and match Pass on every enabled frame")

func _sample() -> void:
	_sampled_frames += 1
	var chip: Button = scene._selected_card_forecast_chip()
	var follow: bool = scene._card_follow_through_open()
	if follow: _open_frames += 1
	if not is_instance_valid(chip) or chip.disabled or not chip.is_visible_in_tree(): return
	var summary: Dictionary = chip.get_meta("pass_forecast_summary", {})
	if summary.is_empty(): return
	_enabled_frames += 1
	var board: Control = scene.board_view
	if follow and int(board.combat_state["player"].get("block", 0)) == 6: _open_block_frames += 1
	var contacts: Dictionary = PassRed.rule_contacts(summary.get("hero_red_contacts", {}))
	var expected: Dictionary = contacts.duplicate()
	var display_hero: Vector2i = board.combat_state["player"]["pos"]
	var hero_tiles: Dictionary = {display_hero: true, summary[PassRed.BATTLEFIELD_HERO_TILE]: true}
	for beat: Dictionary in summary.get(PassRed.BATTLEFIELD_BEAT_FIRED, []):
		hero_tiles[beat["hero_tile"]] = true
	var painted: Dictionary = board._floor_threat_coverage.get("rule_region", {})
	var actual: Dictionary = {}
	for tile: Vector2i in hero_tiles.merged(contacts):
		if painted.has(tile): actual[tile] = true
	if actual != expected:
		_mismatches.append("Brace frame %d follow=%s board=%s Pass=%s" % [_sampled_frames, follow, actual, expected])
