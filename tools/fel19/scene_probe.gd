extends "res://scripts/run_scene.gd"
## Observe coroutine ownership without changing production clocks or input gates.

var trace
var card_commits: int = 0
var move_commits: int = 0
var first_waypoint: Vector2 = Vector2.INF
var walk_origin: Vector2 = Vector2.INF
var first_draw_tile: Vector2i = Vector2i(-1, -1)
var _serial: int = 0


func _ready() -> void:
	# The scene's original script installed its pacing child in _init().
	if _combat_pacing.get_parent() == null: _combat_pacing.install(self)
	super._ready()
	_combat_pacing.hit_stop.stop_started.connect(_stop_started)
	_combat_pacing.hit_stop.stop_ended.connect(_stop_ended)


func _span(beat: String, source: String, details: Dictionary = {}) -> String:
	if trace == null or not trace.active(): return ""
	_serial += 1
	var id: String = "hero:%d" % _serial
	trace.begin(beat, id, source, details)
	return id


func _end_span(id: String) -> void:
	if not id.is_empty() and trace.active(): trace.end(id)


func _play_player_card(hand_index: int, resolved_state: Dictionary, actions: Array, selected_targets: Array[Vector2i]) -> void:
	card_commits += 1
	await super._play_player_card(hand_index, resolved_state, actions, selected_targets)


func _commit_player_movement(target_tile: Vector2i) -> void:
	var started_locked: bool = _animation_lock
	if not started_locked and _player_movement_selected and _player_movement_target_tiles.has(target_tile):
		move_commits += 1
	await super._commit_player_movement(target_tile)


func _begin_locked_hand_render_cache() -> void:
	var id: String = _span("locked hand capture", "scripts/run_scene.gd:10207")
	await super._begin_locked_hand_render_cache()
	_end_span(id)


func _animate_card_play_fx(card_id: String, source_rect: Rect2, size_hint: Vector2, title_source: CardWidget = null) -> Control:
	var id: String = _span("card launch and hold", "scripts/run_scene.gd:22259")
	var proxy: Control = await super._animate_card_play_fx(card_id, source_rect, size_hint, title_source)
	_end_span(id)
	return proxy


func _animate_card_to_pile_fx(card_id: String, pile_kind: String, size_hint: Vector2, staged_proxy = null) -> void:
	var id: String = _span("card flight to pile", "scripts/run_scene.gd:22300")
	await super._animate_card_to_pile_fx(card_id, pile_kind, size_hint, staged_proxy)
	_end_span(id)


func _animate_player_card_resolution(animated_state: Dictionary, card_id: String, actions: Array, selected_targets: Array[Vector2i]) -> void:
	if trace.active(): trace.end("card departure lead")
	await super._animate_player_card_resolution(animated_state, card_id, actions, selected_targets)
	if trace.active(): trace.end("card resolution settle")


func _animate_card_to_pile_fx_and_complete(card_id: String, pile_kind: String, size_hint: Vector2, staged_proxy, completion: Dictionary) -> void:
	if trace.active(): trace.begin("card departure lead", "card departure lead", "scripts/run_scene.gd:22151")
	await super._animate_card_to_pile_fx_and_complete(card_id, pile_kind, size_hint, staged_proxy, completion)


func _animate_player_action_step(before_state: Dictionary, after_state: Dictionary, card_id: String, action: Dictionary, target_tile: Vector2i, chain_hits: Array = [], movement_bump: Dictionary = {}, caption_action: Dictionary = {}) -> void:
	var id: String = _span("action", "scripts/run_scene.gd:23816", {"kind": action.get("type", "")})
	await super._animate_player_action_step(before_state, after_state, card_id, action, target_tile, chain_hits, movement_bump, caption_action)
	_end_span(id)


func _play_sampled_animation_frames(frame_count: int, frame_seconds: float, render_frame: Callable, sample_clock: Callable, strike: TileBurstFx.StrikeCue = null) -> void:
	var id: String = _span("sampled playback", "scripts/run_scene.gd:23073", {"frames": frame_count, "authored_ms": frame_count * frame_seconds * 1000.0})
	await super._play_sampled_animation_frames(frame_count, frame_seconds, render_frame, sample_clock, strike)
	_end_span(id)


func _animate_actor_along_path(display_state: Dictionary, actor_key: String, path: Array[Vector2i], base_presentation: Dictionary) -> void:
	var id: String = ""
	if trace.active() and actor_key == "player" and path.size() > 1:
		id = _span("unit move", "scripts/run_scene.gd:25660", {"tiles": path.size() - 1})
		walk_origin = board_view.world_position_for_unit_origin(display_state["player"], path[0])
		first_draw_tile = board_view.draw_tile_for_unit_origin(display_state["player"], path[1])
		first_waypoint = board_view.world_position_for_unit_origin(display_state["player"], path[1])
	await super._animate_actor_along_path(display_state, actor_key, path, base_presentation)
	_end_span(id)


func _animate_floating_text_presentation(display_state: Dictionary, base_presentation: Dictionary, initial_elapsed_seconds: float = 0.0, overlap_with_next_action: bool = false, companion_completion: Dictionary = {}, on_contact: Callable = Callable()) -> void:
	var id: String = _span("floating feedback", "scripts/run_scene.gd:22848", {"numbers": base_presentation.get("floating_texts", []).size()})
	await super._animate_floating_text_presentation(display_state, base_presentation, initial_elapsed_seconds, overlap_with_next_action, companion_completion, on_contact)
	_end_span(id)


func _finish_player_popup_timeline(display_state: Dictionary) -> void:
	var id: String = _span("feedback deadline", "scripts/run_scene.gd:22835")
	await super._finish_player_popup_timeline(display_state)
	_end_span(id)
	if trace.active(): trace.begin("post-action settle", "card resolution settle", "scripts/run_scene.gd:23435")


func _animate_defeats_and_terrain_destruction(before_state: Dictionary, after_state: Dictionary, base_presentation: Dictionary = {}, skip_terrain_destruction: bool = false) -> void:
	var id: String = _span("defeat playback", "scripts/run_scene.gd:23123")
	await super._animate_defeats_and_terrain_destruction(before_state, after_state, base_presentation, skip_terrain_destruction)
	_end_span(id)


func _animate_turn_order_transition(before_order: Array[Dictionary], after_order: Array[Dictionary], defeated_actor_keys: Dictionary = {}) -> void:
	var id: String = ""
	if trace != null and trace.active() and _turn_order_signature(before_order) != _turn_order_signature(after_order):
		id = _span("turn-order rail", "scripts/run_scene.gd:12727")
	await super._animate_turn_order_transition(before_order, after_order, defeated_actor_keys)
	_end_span(id)


func _refresh_hand_panel(handoff: Dictionary = {}) -> void:
	var id: String = _span("hand refresh", "scripts/run_scene.gd:16330")
	super._refresh_hand_panel(handoff)
	_end_span(id)


func _animate_draw_cards_fx(draw_entries: Array, source_rect_override: Rect2 = Rect2(), draw_sfx_count: int = -1, hand_transition: Dictionary = {}) -> void:
	var id: String = ""
	if not draw_entries.is_empty(): id = _span("hand draw", "scripts/run_scene.gd:22362")
	await super._animate_draw_cards_fx(draw_entries, source_rect_override, draw_sfx_count, hand_transition)
	_end_span(id)


func _stop_started(duration_ms: float) -> void:
	if trace.active(): trace.begin("hit stop", "hit stop", "scripts/combat_hit_stop.gd:39", {"requested_ms": duration_ms})


func _stop_ended() -> void:
	if trace.active(): trace.end("hit stop")
