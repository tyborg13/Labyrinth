extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const RunScene = preload("res://scripts/run_scene.gd")
const Cases = preload("res://tools/fix19/intent_cases.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Lob = preload("res://scripts/enemy_mechanics/lob_view.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Badges = preload("res://scripts/intent_badges.gd")
const CACHE_REDRAWS := 100

var _failures: int

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	preload("res://tests/suites/enemy_intent_compass_suite.gd").run(_expect)
	preload("res://tests/suites/enemy_intent_preview_suite.gd").run(_expect)
	preload("res://tests/suites/enemy_intent_continuity_suite.gd").run(_expect)
	_status_changes()
	_cancelled_intents()
	await _greyscale_cache()
	print("FIX19 INTENT SUITES AND STATUS CACHE: %s (%d failures)" % [
		"PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)

func _status_changes() -> void:
	var scene := RunScene.new()
	var board := Board.new()
	var enemy: Dictionary = {"role": "enemy", "id": 1, "key": "enemy_1", "hp": 1}
	var state: Dictionary = {"enemies": [enemy]}
	enemy["intent"] = {"actions": [{"type": "ranged", "damage": 1}, {"type": "move_away"}]}
	_expect(_paint(scene, board, state, enemy) == ["attack", ""], "Unrestricted ranged plan")
	enemy["shock"] = 1
	_expect(_paint(scene, board, state, enemy).is_empty(), "Status invalidates a cached attack with only movement left")
	enemy.erase("shock")
	_expect(_paint(scene, board, state, enemy) == ["attack", ""], "Clearing the status restores the same cached intent")
	enemy["intent"] = {"actions": [{"type": "veil_blink"}]}
	_expect(_paint(scene, board, state, enemy) == ["support", ""], "Unrestricted Fade keeps its support compass")
	enemy["shock"] = 1
	_expect(_paint(scene, board, state, enemy).is_empty(), "Shocked Fade only moves")
	enemy.erase("shock")
	enemy["intent"] = {"actions": [{"type": "burrow"}]}
	_expect(_paint(scene, board, state, enemy) == ["attack", ""], "Unrestricted Burrow wrapper")
	enemy["shock"] = 1
	_expect(_paint(scene, board, state, enemy) == ["attack", "", true], "Blocked Burrow uses its cancelled original compass")
	enemy["intent"] = {"actions": [{"type": "kindle", "amount": 1}]}
	_expect(_paint(scene, board, state, enemy) == ["support", ""], "Kindle support survives Shock")
	enemy["freeze"] = 1
	_expect(_paint(scene, board, state, enemy) == ["support", "", true], "Frozen Kindle uses a cancelled support compass")
	enemy.erase("freeze")
	enemy["petrify"] = 1
	_expect(_paint(scene, board, state, enemy) == ["support", "", true], "Petrified Kindle uses a cancelled support compass")
	board.free()
	scene.free()

func _cancelled_intents() -> void:
	var board := Board.new()
	var scene := RunScene.new()
	var engine := Combat.new()
	var held: Dictionary = Cases.build("mortar-unshocked-details")
	var control_rows: Array
	for label: String in ["mortar-unshocked-details", "shock-waiting-details", "capacitor-shocked-details", "petrified-mover-details"]:
		var battle: Dictionary = held.duplicate(true) if label == "shock-waiting-details" else Cases.build(label)
		var raw: Dictionary = battle["enemies"][0]
		if label == "shock-waiting-details": raw["shock"] = Cases.STATUS_DURATION
		var unit: Dictionary = raw.merged({"role": "enemy", "key": "enemy_1"}, true)
		var intent: Dictionary = unit["intent"]
		board.combat_state = battle
		board.presentation = {"show_all_enemy_intents": true}
		var rows: Array = board._enemy_intent_rows_for_display(unit, intent)
		var cancelled: Array = rows.map(board._intent_row_cancelled)
		var title_cancelled: bool = board._intent_title_cancelled(rows)
		var tooltip: String = board._move_cancellation_tooltip(unit, rows)
		var compass: Array = _paint(scene, board, battle, unit)
		var red: Array = engine.enemy_threat_tiles(battle, 0).get("projected_attack", [])
		var badge_input: Dictionary = Badges.build(engine, battle, battle, "", battle, {"enemy_1": PackedStringArray(["1"])})
		var badge: Dictionary = badge_input["badges"][0] if not badge_input["badges"].is_empty() else {}
		match label:
			"mortar-unshocked-details":
				control_rows = board._move_rows_for_unit(unit, intent)
				var tiles: Array = raw["lob_tiles"]
				_expect(rows == control_rows and cancelled == [false] and not title_cancelled and tooltip.is_empty(), "Unrestricted held Lob matches the round 1 rows")
				_expect(compass == ["attack", ""] and Lob.floor_marks(board).size() == tiles.size() and not red.is_empty(), "Unrestricted Lob retains the attack compass and red marks")
				_expect(not badge.get("cancelled", true) and not str(badge.get("number", "")).is_empty(), "Unrestricted Lob retains its rest badge number")
			"shock-waiting-details":
				_expect(cancelled == [true] and title_cancelled and compass == ["attack", "", true], "Shocked held Lob restores its crossed-out move")
				_expect(rows[0].size() == control_rows[0].size() and rows[0].back().get("value") == control_rows[0].back().get("value"), "Crossed-out Lob keeps its full row and original value")
				var hud_units: Array[Dictionary]
				hud_units.append(unit)
				_expect(board._hud_projected_move_row_inputs(hud_units).get("enemy_1", []) == rows, "Retained HUD keys on the full cancelled Lob row")
				_expect(red.is_empty() and Lob.floor_marks(board).is_empty() and raw["lob_tiles"] == held["enemies"][0]["lob_tiles"], "Shocked Lob keeps the held marks without restoring red tiles")
				_expect(badge.get("cancelled", false) and str(badge.get("number", "")).is_empty(), "Shocked Lob still has an unnumbered cancelled rest badge")
				_expect(tooltip == board.enemy_intent_tooltip("enemy_1"), "Cancelled Lob uses the existing status tooltip")
			"capacitor-shocked-details":
				_expect(cancelled == [true, false] and not title_cancelled and compass == ["support", ""], "Shocked Arc Lash crosses its attack and keeps the support row and compass")
				_expect(rows[1][0].get("icon") == "charge" and red.is_empty(), "Surviving support is the Charge reset")
				_expect(Board._intent_row_has_text(rows[0]), "Arc Lash icon and prose use the text strike height")
			"petrified-mover-details":
				_expect(cancelled == [true, true] and title_cancelled and compass == ["attack", "", true], "Petrified Crawler crosses out movement and attack")
				_expect(rows[0][0].get("icon") == "move" and tooltip == engine.ManeuverRules.petrified_tooltip(true), "Petrified movement has the existing skip tooltip")
				_expect(rows.all(func(row: Array) -> bool: return not Board._intent_row_has_text(row)), "Numeric movement and attack captions keep the icon strike height")
				_full_skip_coverage(engine, battle)
		print("FIX19 R3 CASE %s rows=%s title_cancelled=%s compass=%s red=%d badge_cancelled=%s" % [
			label, cancelled, title_cancelled, compass, red.size(), badge.get("cancelled")])
	board.free()
	scene.free()

func _full_skip_coverage(engine: RefCounted, petrified: Dictionary) -> void:
	var control: Dictionary = Cases.build("petrified-mover-details", false)
	var original: Dictionary = engine.enemy_threat_tiles(control, 0)
	_expect(not original["move"].is_empty() and not original["attack"].is_empty(), "Skitter Strike control has move and attack reach")
	var enemy: Dictionary = petrified["enemies"][0]
	var intent: Dictionary = enemy["intent"]
	var stopped_plan: Dictionary = engine.enemy_intent_plan(petrified, 0, intent, true, true)
	var blockers: Dictionary = engine._enemy_threat_path_blockers(petrified, enemy, true, true)
	var old_coverage: Dictionary = engine._compute_threat_coverage(petrified, enemy, intent, stopped_plan, blockers)
	print("FIX19 R2 COVERAGE REPLAY: cancelled_plan_attacks=%d move=%d attack=%d" % [
		stopped_plan.get("projected_attack", []).size(), old_coverage["move"].size(), old_coverage["attack"].size()])
	var frozen: Dictionary = control.duplicate(true)
	frozen["enemies"][0]["freeze"] = Cases.STATUS_DURATION
	for battle: Dictionary in [petrified, frozen]:
		var threat: Dictionary = engine.enemy_threat_tiles(battle, 0)
		for key: String in ["move", "attack", "projected_attack"]:
			_expect(threat.get(key, []).is_empty(), "A fully skipped activation has no " + key)
		_expect(threat.get("projected_path", []) == [enemy["pos"]], "A fully skipped activation has no path beyond the current tile")
		_expect(engine.enemy_planned_attack_tiles(battle, 0, true).is_empty(), "A fully skipped activation has no planned attack tiles")
	print("FIX19 FULL SKIP REACH: control_move=%d control_attack=%d petrified=%s frozen=%s" % [
		original["move"].size(), original["attack"].size(), engine.enemy_threat_tiles(petrified, 0), engine.enemy_threat_tiles(frozen, 0)])

func _greyscale_cache() -> void:
	var keys: Array[String]
	keys.assign(["lob", "chain", "melee", "move"])
	var before: int = Icons._greyscale_textures.size()
	var originals: Dictionary = {}
	for key: String in keys:
		var source: Texture2D = Icons.icon_texture(key)
		var texture: Texture2D = Icons.greyscale_texture(key, source)
		_expect(texture != null and texture != source, key + " creates a separate greyscale texture")
		if texture == null: continue
		originals[key] = texture
		var source_image: Image = source.get_image()
		var variant: Image = texture.get_image()
		_expect(source_image.get_size() == variant.get_size(), key + " preserves source dimensions")
		var alpha_and_luminance: bool = true
		for y: int in range(variant.get_height()):
			for x: int in range(variant.get_width()):
				var rgb: Color = variant.get_pixel(x, y)
				var original: Color = source_image.get_pixel(x, y)
				alpha_and_luminance = alpha_and_luminance and rgb.r == rgb.g and rgb.g == rgb.b and is_equal_approx(rgb.a, original.a)
				alpha_and_luminance = alpha_and_luminance and absf(rgb.r - original.get_luminance()) <= 1.0 / 255.0
		_expect(alpha_and_luminance, key + " keeps alpha and uses only luminance")
	var canvas := Control.new()
	var painted: Dictionary = {"count": 0}
	canvas.draw.connect(func() -> void:
		for key: String in keys:
			var texture: Texture2D = Icons.greyscale_texture(key, Icons.icon_texture(key))
			_expect(texture != null and is_same(texture, originals.get(key)), key + " keeps its cached texture")
			if texture != null: canvas.draw_texture(texture, Vector2.ZERO)
		painted["count"] += 1)
	root.add_child(canvas)
	canvas.queue_redraw()
	for redraw: int in range(CACHE_REDRAWS):
		await canvas.draw
		if redraw + 1 < CACHE_REDRAWS:
			await process_frame
			canvas.queue_redraw()
	canvas.queue_free()
	var created: int = Icons._greyscale_textures.size() - before
	_expect(created == keys.size(), "One cached greyscale texture per icon key")
	_expect(painted["count"] == CACHE_REDRAWS, "Canvas redraw count")
	print("FIX19 GREYSCALE CACHE keys=%d textures_created=%d redraws_per_key=%d" % [keys.size(), created, painted["count"]])

func _paint(scene: Node, board: Control, state: Dictionary, enemy: Dictionary) -> Array:
	return board._intent_compass_paint_descriptor(enemy, {
		"show_all_enemy_intents": true,
		"enemy_intent_compasses": scene._enemy_intent_compass_descriptors(state, [enemy["id"]]),
	})

func _expect(condition: bool, message: String) -> void:
	if condition: return
	_failures += 1
	print("FIX19 INTENT FAIL: " + message)
