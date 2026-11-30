extends "res://tools/fel59/replay.gd"
## Exercise the draw paths for arrivals and private deaths in the real RunScene.

const NEW_ID: int = 998
const OPEN_TILE := Vector2i(7, 6)
const SHADOW_TILE := Vector2i(7, 7)
const PILLAR_SUBJECT_TILE := Vector2i(3, 5)
const RIM_SETTLE_FRAMES: int = 15
const REVERSE_SAMPLES: int = 16
const FINAL_SAMPLES: int = 4

var _cases: Dictionary
var _watched: String
var _rim_samples: Array[float]
var _engine: CombatEngine

func _sample_frames() -> void:
	_overlay = _capture_board.get("_occlusion_silhouettes")
	_engine = _capture_scene.get("_combat_engine")
	var settings: Dictionary = _capture_scene.get("_settings").duplicate()
	settings["board_health_bars"] = CaptureSettings.BOARD_HEALTH_ALWAYS
	CaptureSettings.apply_settings(settings, root, false)
	_capture_scene.call("_on_settings_changed", settings)
	var state: Dictionary = _capture_scene.get("_combat_state").duplicate(true)

	var wave: Dictionary = state.duplicate(true)
	wave["objective"] = {"type": "survive", "rounds": 3}
	var crawler: Dictionary = _engine._spawned_enemy_entry(wave, "crawler", NEW_ID, OPEN_TILE, false)
	await _reverse_spawn("arrival_reinforcement", wave, crawler)

	var summon: Dictionary = _engine._spawned_enemy_entry(state, "ember_tick", NEW_ID, OPEN_TILE, true)
	var summon_state: Dictionary = state.duplicate(true)
	await _show_state(summon_state)
	var start: int = _watch(summon)
	var step: Dictionary = {"kind": "summon", "spawned_enemies": [summon]}
	await _capture_scene.call("_summon_prelude", summon_state, step)
	_capture_scene.call("_apply_animation_step", summon_state, step)
	_capture_scene.call("_render_board_state", summon_state, {})
	await _record("live_summon", start)
	await _reverse_spawn("arrival_summon", state.duplicate(true), summon)

	var split_before: Dictionary = state.duplicate(true)
	var ooze: Dictionary = _engine._spawned_enemy_entry(split_before, "cinder_ooze", NEW_ID, OPEN_TILE, false)
	split_before["enemies"].append(ooze)
	var split_after: Dictionary = _engine._trigger_enemy_death_spawn(state.duplicate(true), ooze)
	var droplet: Dictionary = _enemy_of_type(split_after, "cinder_droplet")
	if droplet.is_empty():
		_check(false, "Production split did not spawn a droplet")
		return
	await _show_state(split_before)
	start = _watch(droplet)
	await _capture_scene.call("_animate_defeats_and_terrain_destruction", split_before, split_after)
	await _record("live_split", start)
	await _reverse_spawn("arrival_split", state.duplicate(true), droplet)

	await _hidden_death(state.duplicate(true))
	await _visible_eclipse_death(state.duplicate(true))
	await _rim_arrival(state.duplicate(true))
	_manifest["fel59_r1"] = _cases

func _reverse_spawn(label: String, state: Dictionary, newborn: Dictionary) -> void:
	await _show_state(state)
	var after: Dictionary = state.duplicate(true)
	after["enemies"].append(newborn)
	var start: int = _watch(newborn)
	await _capture_scene.call("_animate_reinforcement_spawn", state, {"state": after, "spawned_enemies": [newborn]})
	await _record(label, start)

func _hidden_death(state: Dictionary) -> void:
	state["umbra"] = {"stage": "eclipse"}
	state["player"]["pos"] = Vector2i(1, 1)
	var mite: Dictionary = _enemy_of_type(state, "stoneback_mite")
	mite["pos"] = SHADOW_TILE
	var after: Dictionary = _without(state, mite)
	await _show_state(state)
	_check(not _capture_board.presentation["visible_enemy_ids"].has(mite["id"]), "Hidden enemy fails roster visibility")
	_check(not _capture_board._board_tile_is_visible_to_player(SHADOW_TILE), "Hidden tile fails tile visibility")
	var start: int = _watch(mite)
	await _capture_scene.call("_animate_defeats_and_terrain_destruction", state, after)
	await _record("hidden_death", start)

func _visible_eclipse_death(state: Dictionary) -> void:
	state["umbra"] = {"stage": "eclipse"}
	var mite: Dictionary = _enemy_of_type(state, "stoneback_mite")
	mite["pos"] = PILLAR_SUBJECT_TILE
	var after: Dictionary = _without(state, mite)
	await _show_state(state)
	_check(_capture_board.presentation["visible_enemy_ids"].has(mite["id"]), "Visible Eclipse enemy has a living roster ID")
	var start: int = _watch(mite)
	_check(_rim_alpha() > 0.0, "Visible Eclipse enemy starts with a rim")
	await _capture_scene.call("_animate_defeats_and_terrain_destruction", state, after)
	await _record("visible_eclipse_death", start)

func _rim_arrival(state: Dictionary) -> void:
	var mite: Dictionary = _enemy_of_type(state, "stoneback_mite")
	mite["pos"] = PILLAR_SUBJECT_TILE
	await _show_state(state)
	var start: int = _watch(mite)
	_check(_rim_alpha() > 0.0, "The pillar fixture must begin with a visible rim")
	var arrival: Dictionary = mite.duplicate(true)
	arrival.merge({"key": _watched, "arrival_animation": true}, true)
	var without_mite: Dictionary = _without(state, mite)
	for index: int in REVERSE_SAMPLES:
		arrival["death_progress"] = 1.0 - float(index) / (REVERSE_SAMPLES - 1)
		_capture_scene.call("_render_board_state", without_mite, {"death_animation_units": [arrival.duplicate(true)]})
		await RenderingServer.frame_post_draw
	_capture_scene.call("_render_board_state", state, {})
	await _record("rim_arrival", start)

func _enemy_of_type(state: Dictionary, type: String) -> Dictionary:
	for enemy: Dictionary in state["enemies"]:
		if enemy["type"] == type: return enemy
	return {}

func _without(state: Dictionary, enemy: Dictionary) -> Dictionary:
	var after: Dictionary = state.duplicate(true)
	after["enemies"] = (after["enemies"] as Array).filter(func(unit: Dictionary) -> bool: return unit["id"] != enemy["id"])
	return after

func _show_state(state: Dictionary) -> void:
	_capture_scene.call("_render_board_state", state, {})
	for frame: int in RIM_SETTLE_FRAMES: await RenderingServer.frame_post_draw

func _watch(enemy: Dictionary) -> int:
	_watched = "enemy_%d" % enemy["id"]
	_rim_samples.clear()
	RenderingServer.frame_post_draw.connect(_sample_rim)
	return Engine.get_process_frames()

func _rim_alpha() -> float:
	var sprite: Sprite2D = _overlay.entries.get(_watched, {}).get("sprite")
	return sprite.self_modulate.a if is_instance_valid(sprite) and sprite.visible and sprite.texture != null else 0.0

func _sample_rim() -> void:
	_rim_samples.append(_rim_alpha())

func _record(label: String, start: int) -> void:
	for frame: int in FINAL_SAMPLES: await RenderingServer.frame_post_draw
	RenderingServer.frame_post_draw.disconnect(_sample_rim)
	var bars: Array[Dictionary]
	for frame: int in range(start, Engine.get_process_frames() + 1):
		bars.append(Trace.bars.get(frame, {}).get(_watched, {}))
	_cases[label] = {"bars": bars, "rim": _rim_samples.duplicate()}
