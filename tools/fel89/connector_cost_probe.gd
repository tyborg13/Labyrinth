extends "res://tools/fel86/realtime_probe.gd"
## The crowded native harness payload, with connector-side command counts on
## headless Godot. The harness intentionally alternates hover every 30 frames.

const UNCHANGED_FRAMES := 120
const MAX_EXTRA_COMMANDS := 20
const MAX_EXTRA_TRIANGLES := 3000
const Callouts = preload("res://scripts/intent_callouts.gd")
const BadgeView = preload("res://scripts/intent_badges.gd")
const RailInk = preload("res://scripts/turn_order_ink.gd")
const RailHighlight = preload("res://scripts/board_rail_highlight.gd")

class AnimationHost extends Control:
	var stage_root: Control
	var action_banner: Label
	var _boss_health_overlay: Control

var _intent_text_draws: int

func _run() -> void:
	Runtime.apply_from_environment()
	if DisplayServer.get_name() == "headless":
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(REFERENCE))
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	Settings.apply_settings(settings, root, false)
	root.size = WINDOW
	root.content_scale_size = WINDOW
	root.content_scale_factor = 1.0
	var board: Control = Board.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(board)
	var state: Dictionary = _state(data)
	var shown: Dictionary = _presentation(data, state)
	shown["show_all_enemy_intents"] = true
	_submit(board, state, shown)
	await _settle()
	var cache: RefCounted = board._threat_connectors
	var counts: Dictionary = _counts(cache, board)
	print("FEL89 COST all=%s" % JSON.stringify(counts))
	print("FEL89 COST group kinds=%s" % JSON.stringify(_kind_shapes(cache)))
	var total := Vector3i.ZERO
	for pass_counts: Vector3i in cache.air.submitted_geometry(): total += pass_counts
	print("FEL89 CROWDED per_frame commands=%d vertices=%d triangles=%d" % [total.x, total.y, total.z])
	if not _floor_layers(board).is_empty() or cache.parts_by_key.size() != 3 or total.x > MAX_EXTRA_COMMANDS or total.z > MAX_EXTRA_TRIANGLES:
		_fail("Crowded fixture must have three arcs inside the connector geometry budget")
		return
	# tools/fel93/cost_check.gd owns the exact command count and lifted-arc budget.
	var rebuilds: int = cache.rebuilds
	var before: Dictionary = cache.draw_submissions.duplicate()
	var next: Dictionary = shown.duplicate(false)
	next["show_all_enemy_intents"] = false
	next["isolated_enemy_actor_keys"] = ["enemy_1"]
	_submit(board, state, next)
	for frame: int in HOVER_BLOCK_FRAMES: await process_frame
	print("FEL89 COST isolated=%s rebuilds=%d submissions=%d" % [
		JSON.stringify(_counts(cache, board)), cache.rebuilds - rebuilds, _submission_delta(cache, before, true)])
	if cache.rebuilds != rebuilds or cache.draw_submissions != before:
		_fail("Hover transition must reuse every connector command")
		return
	if not await _animated_idle(board, state, shown): return
	print("FEL89 COST PROBE: PASS")
	quit()

func _animated_idle(board: Control, state: Dictionary, shown: Dictionary) -> bool:
	# Keep Shatterstorm area paint active during the animated-idle exercise.
	state = state.duplicate(true)
	shown = shown.duplicate(true)
	var boss: Dictionary = state["enemies"][0]
	for intent: Dictionary in Data.enemy_def(boss["type"])["intents"]:
		if intent["id"] == "shatterstorm": boss["intent"] = intent.duplicate(true)
	var spitter: Dictionary = state["enemies"][1]
	var badge: Dictionary = BadgeView.descriptor(BadgeView.primary_action(spitter["intent"]), spitter["intent"])
	badge.merge({"key": "enemy_2", "acting": true, "danger": true, "order": "1"})
	shown["threats_at_rest"]["badges"] = [badge]
	_submit(board, state, shown)
	await _settle()

	var host := AnimationHost.new()
	host.stage_root = host
	host.size = WINDOW
	root.add_child(host)
	var reason := Callouts.ReasonOverlay.new()
	host.add_child(reason)
	reason.reason_drawn.connect(func(_layout: Dictionary) -> void: _intent_text_draws += 1)
	var entry: Dictionary = {"actor_key": "enemy_2", "text": "Redirected"}
	reason.present(host, board, entry)
	var rail_slot := Control.new()
	rail_slot.size = Vector2(116, 87)
	host.add_child(rail_slot)
	var edge := RailInk.SlashEdge.new()
	edge.name = "TurnOrderSlashEdge"
	edge.size = rail_slot.size
	rail_slot.add_child(edge)
	rail_slot.set_meta("rd07_resting_edge", edge.color)

	var cache: RefCounted = board._threat_connectors
	var before: Dictionary = cache.draw_submissions.duplicate()
	var rebuilt: int = cache.rebuilds
	var old_overlay_draws: int = _layer_draws(board._overlay_render_layer)
	var text_alpha_changes: int
	var rail_color_changes: int
	for frame: int in UNCHANGED_FRAMES:
		var last_alpha: float = reason.modulate.a
		var last_color: Color = edge.color
		var clock: float = float(frame % HOVER_BLOCK_FRAMES) / float(HOVER_BLOCK_FRAMES) * Callouts.REDIRECT_DURATION_SECONDS
		reason.set_opacity(float(Callouts.frame(entry, clock, false)["alpha"]))
		if not is_equal_approx(last_alpha, reason.modulate.a): text_alpha_changes += 1
		if frame % HOVER_BLOCK_FRAMES == 0:
			rail_slot.set_meta("threat_isolation_hovered", true)
			RailHighlight.apply(rail_slot, board.plate_visibility)
			rail_slot.set_meta("threat_isolation_hovered", false)
			RailHighlight.apply(rail_slot, board.plate_visibility)
		await process_frame
		if last_color != edge.color: rail_color_changes += 1

	var air: int = _submission_delta(cache, before, true)
	var floor: int = _submission_delta(cache, before, false)
	var rebuilds: int = cache.rebuilds - rebuilt
	var overlay_draws: int = _layer_draws(board._overlay_render_layer) - old_overlay_draws
	print("FEL89 ANIMATED IDLE frames=%d rebuilds=%d air_submissions=%d floor_submissions=%d floor_layers=%d hero_draws=%d intent_text_draws=%d intent_alpha_changes=%d rail_color_changes=%d" %
		[UNCHANGED_FRAMES, rebuilds, air, floor, _floor_layers(board).size(), overlay_draws, _intent_text_draws, text_alpha_changes, rail_color_changes])
	var active: bool = _floor_layers(board).is_empty() and board._threat_overlay_needs_pulse()
	active = active and overlay_draws > 0 and _intent_text_draws > 0 and text_alpha_changes > 0 and rail_color_changes > 0
	if not active or rebuilds != 0 or air != 0 or floor != 0:
		_fail("120 animated HUD frames must retain arcs and submit no floor connectors")
		return false
	return true

func _layer_draws(layer: Control) -> int:
	var draws: int = layer._dynamic_draw_count
	for canvas: Control in layer._layer_slices.canvases: draws += canvas._dynamic_draw_count
	return draws

func _submission_delta(cache: RefCounted, before: Dictionary, air: bool) -> int:
	var count: int
	for layer: Variant in cache.draw_submissions:
		if (layer is String) == air:
			count += int(cache.draw_submissions[layer]) - int(before.get(layer, 0))
	return count

func _submit(board: Control, state: Dictionary, shown: Dictionary) -> void:
	board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, shown, true)

func _settle() -> void:
	for frame: int in SETTLE_FRAMES: await process_frame

func _kind_shapes(cache: RefCounted) -> Dictionary:
	var groups: Dictionary = {}
	for key: String in cache.parts_by_key:
		for part: Dictionary in cache.parts_by_key[key]:
			groups[key] = [part["kind"], part["shapes"].size()]
	return groups

func _counts(cache: RefCounted, board: Control) -> Dictionary:
	var result: Dictionary = {"air": _pass_counts(cache.air), "floor": {}}
	for slot: Node2D in _floor_layers(board): result["floor"][str(slot.get_path())] = _pass_counts(slot)
	return result

func _floor_layers(board: Control) -> Array[Node]:
	return board.find_children("ThreatConnectorFloor", "", true, false)

func _pass_counts(slot: Node2D) -> Array:
	var result: Array
	for counts: Vector3i in slot.submitted_geometry():
		result.append([counts.x, counts.y, counts.z])
	return result
