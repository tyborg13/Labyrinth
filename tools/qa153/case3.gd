extends "res://tools/qa153/probe.gd"

const Data = preload("res://scripts/game_data.gd")
const Display = preload("res://scripts/card_display_overrides.gd")
const Bindings = preload("res://scripts/card_display_bindings.gd")
const Snuff = preload("res://scripts/enemy_mechanics/snuff.gd")
const LastLight = preload("res://tests/suites/last_light_suite.gd")
const LAST_LIGHT_SEED: int = 83
const LAST_LIGHT_TIER: int = 1
const LAST_LIGHT_BIOME: String = "earth"
const HERO_TILE := Vector2i(3, 7)
const SHADE_INDEX: int = 0
const BRAZIER_ID: int = 2
const DRAW_CARDS: Array[String] = ["quick_stab", "pale_spark"]

func _prove() -> void:
	var scene: Control = await _new_run(LAST_LIGHT_SEED)
	var combat: RefCounted = scene._combat_engine
	var layout: Dictionary = LastLight.layout_for(LAST_LIGHT_BIOME, LAST_LIGHT_TIER, LAST_LIGHT_SEED)
	var state: Dictionary = LastLight.combat_for(layout, LAST_LIGHT_SEED)
	state["relics"] = ["sunlit_edge"]
	if not combat.player_movement_targets(state).has(HERO_TILE):
		await _finish(3, false, false, "Last Light hero destination is not legal")
		return
	state = combat.apply_player_movement(state, HERO_TILE)
	state["deck"]["draw"] = DRAW_CARDS.duplicate()
	var shade: Dictionary = state["enemies"][SHADE_INDEX]
	var intent: Dictionary = Snuff.declare(state, shade, combat._intent_by_id(Data.enemy_def("wick_shade")["intents"], "snuff"))
	if shade.get("type") != "wick_shade" or shade.get("id") != 1 or intent["actions"][0].get("brazier_id") != BRAZIER_ID:
		await _finish(3, false, false, "Snuff did not target brazier 2 from Wick Shade 1")
		return
	shade["intent"] = intent
	var dark: Dictionary = Snuff.resolve(combat, state.duplicate(true), SHADE_INDEX, intent["actions"][0], {})
	var lit_display: Dictionary = Display.for_card(DRAW_CARDS[0], state)
	var dark_display: Dictionary = Display.for_card(DRAW_CARDS[0], dark)
	var expected_before: String = lit_display["summary_bbcode"]
	var expected_after: String = dark_display["summary_bbcode"]
	_install_combat(scene, state, layout)
	await _settle()
	scene._open_pile_view("draw")
	await _settle()
	var before: Dictionary = _face(scene)
	var lit_key: Dictionary = scene._pile_dialog_content_source.duplicate(true)
	await _capture("case3-lit")
	scene._close_pile_view()
	_install_combat(scene, dark, layout)
	await _settle()
	scene._open_pile_view("draw")
	await _settle()
	var after: Dictionary = _face(scene)
	var key_changed: bool = scene._pile_dialog_content_source != lit_key
	await _capture("case3-snuffed")
	scene._close_pile_view()
	await _settle()
	var same_face: bool = not before.is_empty() and before.get("id") == after.get("id")
	var valid: bool = same_face and combat._light_source_covers_tile(state, HERO_TILE) and not combat._light_source_covers_tile(dark, HERO_TILE)
	var passed: bool = before.get("rows") == lit_display["summary_rows"] and after.get("rows") == dark_display["summary_rows"] and key_changed
	await _finish(3, valid and expected_before == "Pierce 6" and expected_after == "Melee 6", passed,
		"producer=%s -> %s draw=%s -> %s pooled=%s key_changed=%s" % [expected_before, expected_after, before.get("summary"), after.get("summary"), same_face, key_changed])

func _face(scene: Control) -> Dictionary:
	for entry: Dictionary in scene._pile_dialog_card_pool:
		if entry.get("card_id") != DRAW_CARDS[0] or not entry["button"].is_visible_in_tree(): continue
		var face: Control = entry["widget"]
		var binding: Dictionary = face.get_meta(Bindings.ENTRY_META, {})
		return {
			"id": face.get_instance_id(), "rows": face.display_summary_rows(),
			"summary": binding.get("applied", {}).get("display", {}).get("summary_bbcode", ""),
		}
	return {}
