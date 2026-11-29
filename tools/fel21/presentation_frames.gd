extends RefCounted
## Record submitted state before the probe sends its next interaction. For
## CanvasServer-drawn actors and popups, label the host plus the draw key.

const Trace = preload("res://tools/fel21/await_trace.gd")

const BOARD_FIELDS := ["effect", "effect_progress", "trap_effects", "impact_decals",
	"combat_feel_flash", "impact_progress", "impact_actor_keys", "surface_feedback_events", "surface_feedback_progress",
	"terrain_destruction_units", "en01_burst", "path_tiles", "focus_tiles", "focus_actor_keys",
	"attack_tiles", "confirmation_target_tiles", "ability_tiles", "intent_callouts"]
const DEAD_TIME_MS := 100.0
const FADE_SOURCE := "scripts/floating_combat_text.gd:_animate_damage_entry / _animate_effect_entry"

var frames: Array[Dictionary]
var sources: Dictionary
var _previous: Dictionary
var _state: Dictionary
var _tweens: Dictionary


func sample(scene: Control, now: int, origin: int) -> void:
	var started: int = Time.get_ticks_usec()
	_state = {}
	_tweens = {}
	var board: Control = scene.board_view
	var board_path: String = _path(scene, board)
	var layer: CanvasLayer = board.get_parent()
	var p: Dictionary = board.presentation
	_board(scene, board, p, board_path)
	_board_tweens(scene, board)
	_put("camera", _path(scene, layer), [layer.transform, board.position, board._navigation_zoom, board._navigation_pan],
		"scripts/combat_board_view.gd:_apply_camera_kick / set_navigation_zoom; scripts/run_scene.gd:_sync_board_view_rect")
	_tween(board._camera_kick_tween, _path(scene, layer), "scripts/combat_board_view.gd:_update_impact_camera_shake")
	_tween(scene._board_centering_tween, board_path, "scripts/run_scene.gd:_sync_board_view_rect")
	_caption(scene)
	_hand_and_rail(scene)
	var audio: Array[int]
	for tween: Tween in [scene._music_tween, scene._music_duck_tween, scene._ambient_fade_tween]:
		if is_instance_valid(tween): audio.append(tween.get_instance_id())
	var unbound: Array[int]
	for tween: Tween in scene.get_tree().get_processed_tweens():
		var id: int = tween.get_instance_id()
		if not tween.is_running() or id in audio or _tweens.has(id): continue
		var binding: Dictionary = Trace.tween_source(id)
		if not binding.is_empty():
			var target: Object = binding["target"].get_ref()
			if target is CanvasItem and _visible(target):
				_tween(tween, _path(scene, target), binding["site"])
		else:
			unbound.append(id)
	var changed: Array
	if not frames.is_empty():
		for key: String in _state:
			if not _previous.has(key) or _state[key] != _previous[key]: changed.append(key)
		for key: String in _previous:
			if not _state.has(key): changed.append(key)
	frames.append({"ms": (now - origin) / 1000.0, "frame": Engine.get_process_frames(),
		"locked": scene._animation_lock, "changed": changed, "present": _state.keys(),
		"tweens": _tweens.values(), "unbound_tween_ids": unbound,
		"sample_usec": Time.get_ticks_usec() - started})
	_previous = _state


func _board(scene: Control, board: Control, p: Dictionary, path: String) -> void:
	for field: String in BOARD_FIELDS:
		if p.has(field) and (not (p[field] is Array or p[field] is Dictionary) or not p[field].is_empty()):
			_put("board", path + " [" + field + "]", p[field],
				"scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation; scripts/combat_pacing.gd:decorate")
	_put("board", path + " [targeting]", [board.move_tiles, board.attack_tiles, board.selected_tile],
		"scripts/run_scene.gd:_render_board_state / targeting cleanup")
	var popup_host: String = _path(scene, board._hud_render_layer) if is_instance_valid(board._hud_render_layer) else path
	var popups: Dictionary
	for popup: Dictionary in p.get("floating_texts", []):
		if float(popup.get("alpha", 1.0)) <= 0.0: continue
		var label: String = str(popup.get("text", ""))
		var base: String = "%s @ %s" % [label, popup.get("tile", "")]
		popups[base] = int(popups.get(base, 0)) + 1
		var key: String = "%s #%d" % [base, popups[base]]
		_put("popup", popup_host + " [" + key + "]",
			[popup.get("alpha", 1.0), popup.get("font_scale", 1.0), popup.get("motion_offset", Vector2.ZERO),
			popup.get("font_size", 0), popup.get("icon", ""), popup.get("color")], FADE_SOURCE)
	for unit: Dictionary in board._visible_units():
		var key: String = str(unit.get("key", ""))
		var position: Variant = p.get("unit_world_positions", {}).get(key, unit.get("pos"))
		_put("unit placement", path + " [" + key + "]", [position, unit.get("pos"), unit.get("hp"),
			unit.get("block"), unit.get("death_frame"), unit.get("death_progress"),
			p.get("unit_draw_tiles", {}).get(key), p.get("combat_feel_flash", {}).get(key)],
			"scripts/run_scene.gd:_animate_actor_along_path / _animate_defeats_and_terrain_destruction; scripts/combat_pacing.gd:decorate")
		if bool(unit.get("death_animation", false)) and float(unit.get("death_progress", 0.0)) == 0.0:
			_put("held body", path + " [" + key + "]", true, "scripts/run_scene.gd:_death_hold_presentation")
		var renderer: Node = board.unit_cutout_renderer(unit)
		if not is_instance_valid(renderer): continue
		var signature: Variant
		if "_render_signature" in renderer: signature = renderer.get("_render_signature")
		elif "_pose_signature" in renderer: signature = renderer.get("_pose_signature")
		elif renderer.has_method("snapshot"): signature = renderer.call("snapshot")
		if signature != null:
			_put("unit pose", _path(scene, renderer), signature, _script(renderer) + " pose submission")
	for actor: Variant in board._idle_frame_by_source:
		_put("unit sprite frame", path + " [" + str(actor) + "]", board._idle_frame_by_source[actor],
			"scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source")
	for dissolve: Control in board._enemy_shadow_dissolve_effects_by_key.values():
		if _visible(dissolve):
			_put("board dissolve", _path(scene, dissolve), _control(dissolve),
				"scripts/combat_board_view.gd:_sync_enemy_shadow_dissolve_effects")
	var shot: Variant = board._single_shot_fx
	if shot != null:
		for stamp: Node2D in Array(shot._heads) + Array(shot._hits) + [shot._shadow, shot._links, shot._reflected_head]:
			if _visible(stamp):
				_put("shot stamp", _path(scene, stamp), [stamp._frame_rect, stamp._span, stamp.transform],
					"scripts/shot_fx.gd:advance / Stamp.show_frame")
	for fx: Variant in [board._tile_bursts, board._self_bursts] + Array(board._burst_players):
		if not is_instance_valid(fx): continue
		for stamp: Node2D in fx._stamps:
			if _visible(stamp):
				_put("board stamp", _path(scene, stamp), [stamp.sample, stamp.transform],
					"scripts/tile_burst_fx.gd:_sample / Stamp.present")


func _board_tweens(scene: Control, board: Control) -> void:
	var aim: Variant = board._aim_focus
	var source := "scripts/board_aim_focus.gd:_present"
	for record: Dictionary in aim.canvases.values():
		var canvas: Variant = record["canvas"]
		if not _visible(canvas): continue
		_put("aim dim", _path(scene, canvas), [canvas.self_modulate, canvas.modulate], source)
		_tween(canvas.get_meta("rd03_tween") if canvas.has_meta("rd03_tween") else null, _path(scene, canvas), source)
		for child: Node in canvas.get_children():
			if child is Control and str(child.name).begins_with("IntentTab_") and _visible(child):
				_put("intent tab", _path(scene, child), [child.size.x, child.modulate], "scripts/intent_badges.gd:TabWindow.configure")
				_tween(child.motion, _path(scene, child), "scripts/intent_badges.gd:TabWindow.configure")
	var outlines: Node2D = board._occlusion_silhouettes
	if _visible(outlines):
		for key: String in aim._outline_tweens:
			var path: String = _path(scene, outlines) + " [" + key + "]"
			_put("unit outline", path, outlines.supplied_alpha_multiplier(key), source)
			_tween(aim._outline_tweens[key], path, source)


func _caption(scene: Control) -> void:
	var caption: Label = scene.action_banner
	if not _visible(caption) or caption.text.is_empty(): return
	_put("caption", _path(scene, caption), [caption.text, _control(caption)],
		"scripts/run_scene.gd:_set_action_banner")


func _hand_and_rail(scene: Control) -> void:
	var hand: Control = scene.hand_box
	for index: int in range(hand.get_child_count()):
		var widget: Control = scene._hand_card_control(index)
		if not _visible(widget): continue
		var path: String = _path(scene, widget)
		_put("hand card", path, _control(widget), "scripts/card_widget.gd:_update_pose / play_ready_wave")
		_tween(widget._pose_tween, path, "scripts/card_widget.gd:_update_pose")
		_tween(widget._ready_wave_tween, path, "scripts/card_widget.gd:play_ready_wave")
		var seal: Control = widget._empower_seal
		if _visible(seal):
			var seal_path: String = _path(scene, seal)
			_put("Empower seal", seal_path, [seal.scale, seal._flare], "scripts/card_empower_seal.gd:configure")
			_tween(seal._charge_tween, seal_path, "scripts/card_empower_seal.gd:configure")
	var rail: Control = scene._turn_order_bar
	for counter: Control in [scene._play_meter, scene._play_meter_count, scene.stats_label]:
		if _visible(counter):
			_put("counter", _path(scene, counter), _control(counter),
				"scripts/run_scene.gd:_animate_card_play_reward; scripts/ember_reward_feedback.gd:play")
	if _visible(hand):
		_control_children(scene, hand, "hand", "scripts/hand_fan_container.gd:_process / scripts/run_scene.gd:_refresh_hand_panel / _begin_hand_close_slide")
		_tween(hand._emphasis_tween, _path(scene, hand), "scripts/hand_fan_container.gd hand emphasis")
		_tween(scene._hand_lock_tint._tween, _path(scene, hand), "scripts/hand_lock_tint.gd locked tint")
		var cache: Variant = scene._locked_hand_render_cache
		if _visible(cache._texture):
			_put("locked hand snapshot", _path(scene, cache._texture), cache._texture.transform,
				"scripts/locked_hand_render_cache.gd:capture / restore")
	if _visible(rail):
		var source: String = "scripts/run_scene.gd:_animate_turn_order_transition / _animate_turn_order_shadow_dissolves"
		_control_children(scene, rail, "rail", source)
		for slot: Node in rail.get_children():
			var edge: Control = slot.get_node_or_null("TurnOrderSlashEdge") as Control
			if _visible(edge):
				var edge_path: String = _path(scene, edge)
				_put("rail edge", edge_path, edge.get("color"), "scripts/board_rail_highlight.gd:apply")
				_tween(edge.get_meta("rd04_rail_tween") if edge.has_meta("rd04_rail_tween") else null, edge_path, "scripts/board_rail_highlight.gd:apply")
			var dissolve: Control = slot.get_node_or_null("TurnOrderShadowDissolve") as Control
			if _visible(dissolve):
				_put("rail dissolve", _path(scene, dissolve), _control(dissolve), source)
		for tween: Tween in scene._turn_order_motion_tweens:
			_tween(tween, _path(scene, rail), "scripts/run_scene.gd:_turn_order_motion_tween")
	var landing: Control = scene._turn_order_landing_strip
	if _visible(landing):
		_put("landing strip", _path(scene, landing), _control(landing), "scripts/turn_order_landing_strip.gd:present")
		_tween(landing._fade, _path(scene, landing), "scripts/turn_order_landing_strip.gd:present")
	for proxy: Node in scene._card_fx_layer.get_children():
		if not proxy is Control or not _visible(proxy): continue
		var path: String = _path(scene, proxy)
		if proxy is Label:
			_put("reward label", path, _control(proxy), "scripts/ember_reward_feedback.gd:_spawn_gain_label")
		else:
			_put("card proxy", path, _control(proxy), "scripts/run_scene.gd:_apply_card_proxy_arc_progress")
		if proxy.has_meta("active_card_proxy_tween"):
			_tween(proxy.get_meta("active_card_proxy_tween"), path, "scripts/run_scene.gd:_start_card_proxy_arc")


func _control_children(scene: Control, root: Control, category: String, source: String) -> void:
	_put(category, _path(scene, root), _control(root), source)
	for child: Node in root.get_children():
		if child is Control and _visible(child):
			_put(category, _path(scene, child), _control(child), source)


func _control(node: Control) -> Array:
	var fields: Array = [node.global_position, node.size, node.scale, node.rotation, node.modulate, node.self_modulate]
	if node is Label: fields.append(node.text)
	if node is TextureRect: fields.append(node.texture)
	if "_progress" in node: fields.append(node.get("_progress"))
	if "_ready_wave_progress" in node: fields.append(node.get("_ready_wave_progress"))
	if node.has_meta("card_id"): fields.append(node.get_meta("card_id"))
	if node.has_meta("turn_order_actor_key"): fields.append(node.get_meta("turn_order_actor_key"))
	return fields


func _tween(tween: Variant, path: String, source: String) -> void:
	if not is_instance_valid(tween) or not tween.is_running(): return
	var key: String = "tween | " + path + " [" + source + "]"
	sources[key] = source
	_tweens[tween.get_instance_id()] = key


func _put(category: String, path: String, value: Variant, source: String) -> void:
	var key: String = category + " | " + path
	if not sources.has(key): sources[key] = source
	_state[key] = hash(value)


func _visible(node: Variant) -> bool:
	return is_instance_valid(node) and node.is_visible_in_tree() and node.modulate.a > 0.0 and node.self_modulate.a > 0.0


func _path(scene: Control, node: Node) -> String:
	return str(scene.get_path_to(node))


func _script(node: Node) -> String:
	return (node.get_script() as Script).resource_path.trim_prefix("res://")


func dead_intervals(fade: Variant, ready: float) -> Array:
	var result: Array
	if fade == null: return result
	var still_since: float = float(fade)
	for row: Dictionary in frames:
		if row["ms"] <= fade: continue
		if not row["changed"].is_empty():
			if row["ms"] - still_since >= DEAD_TIME_MS: result.append([still_since, row["ms"]])
			still_since = row["ms"]
	if ready - still_since >= DEAD_TIME_MS: result.append([still_since, ready])
	return result
