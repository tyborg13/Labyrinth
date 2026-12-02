extends RefCounted
## Ground handoff for enemy landings. The effect owner keeps its own
## contact clock, burst and number playback.

const Lob = preload("res://scripts/enemy_mechanics/lob_view.gd")
const Icefall = preload("res://scripts/enemy_mechanics/icefall_view.gd")
const OutcomeFeedback = preload("res://scripts/combat_outcome_feedback.gd")
const Art = preload("res://scripts/board_surface_presentation.gd")
const Ground = preload("res://scripts/board_surface_rules.gd")
const BurstView = preload("res://scripts/enemy_mechanics/death_burst_view.gd")
const BREAKS: String = "landing_ground_breaks"
# The same ground beat duration as RunScene._animate_surface_change.
const GROUND_FEEDBACK_SECONDS: float = 0.36

var leaving_floor: CanvasGroup
var burst_landing_tiles: PackedStringArray
var _burst_baseline: int
var _contact_ground: Variant

func prepare(scene: Control, before: Dictionary, step: Dictionary) -> void:
	finish_burst()
	var marked_landing: bool = step.get("en04_mechanic") == "lob_land" or step.get("en02_mechanic") == "icefall_land"
	# Only marked landings own a dissolve overlay: other contact adapters can
	# install the Burst journal without running the dissolve that clears it.
	if not marked_landing: return
	var landing: Dictionary = step.get("en04_state_after", step.get("en02_state_after", {}))
	_burst_baseline = (before.get("death_burst_events", []) as Array).size()
	if (landing.get("death_burst_events", []) as Array).size() > _burst_baseline:
		# Placement can be a no-op when the Burst already laid the same element.
		for tile: Vector2i in step["tiles"]:
			burst_landing_tiles.append(Ground.tile_key(tile))
	var breaks: Array[Dictionary]
	for event: Dictionary in scene._surface_events_between(before, landing):
		var old_ground: String = OutcomeFeedback.broken_surface(event)
		if not old_ground.is_empty():
			breaks.append({"tile": event["tile"], "break_surface": old_ground})
	step[BREAKS] = breaks

func tiles_for_dissolve(before: Dictionary) -> PackedStringArray:
	if burst_landing_tiles.is_empty() or (before.get("death_burst_events", []) as Array).size() != _burst_baseline:
		return PackedStringArray()
	return burst_landing_tiles

func before_burst(state: Dictionary, shown: Dictionary) -> Dictionary:
	if shown.has("burst_playback_count"): return state
	var events: Array = state.get("death_burst_events", [])
	if events.size() <= _burst_baseline: return state
	var settled: Dictionary = state["surfaces"]
	if _contact_ground == null:
		var ground: Dictionary = BurstView.landing_ground(state, events[_burst_baseline]["before"], burst_landing_tiles)
		_contact_ground = settled if ground == settled else ground
	if is_same(_contact_ground, settled): return state
	var frame: Dictionary = state.duplicate(false)
	frame["surfaces"] = _contact_ground
	return frame

func finish_burst() -> void:
	burst_landing_tiles.clear()
	_contact_ground = null

func begin_break(scene: Control, state: Dictionary, step: Dictionary, elapsed: float = 0.0) -> void:
	var breaks: Array = step.get(BREAKS, [])
	if breaks.is_empty() or scene._reduced_motion_enabled() or elapsed >= GROUND_FEEDBACK_SECONDS * Art.BREAK_FADE_END:
		return
	leaving_floor = Art.retain_leaving_pixel_ground(scene.board_view, breaks,
		func(tile: Vector2i) -> bool: return scene._combat_engine.is_tile_visible_to_player(state, tile))

func present(scene: Control, shown: Dictionary) -> void:
	if not shown.has("effect"):
		clear()
		return
	var effect: Dictionary = shown["effect"]
	var effect_progress: float = float(shown.get("effect_progress", 0.0))
	var elapsed: float
	if effect.get("en04_mechanic") == "lob_land":
		if effect_progress < Lob.CONTACT_PROGRESS: return
		elapsed = (effect_progress - Lob.CONTACT_PROGRESS) * (Lob.ARC_SECONDS + Lob.SPLASH_SECONDS)
	elif effect.get("en02_mechanic") == "icefall_land" and effect.get("icefall_phase") == "puff":
		elapsed = effect_progress * (Icefall.FALL_SECONDS + Icefall.PUFF_SECONDS) - Icefall.FALL_SECONDS
	else:
		clear()
		return
	if not effect.has(BREAKS): return
	var breaks: Array = effect[BREAKS]
	if not breaks.is_empty():
		# Feed only the outgoing ground to the existing surface fade. The
		# landing effect already owns the eruption and all its cues.
		shown["surface_feedback_events"] = breaks
		var progress: float = 1.0 if scene._reduced_motion_enabled() else clampf(elapsed / GROUND_FEEDBACK_SECONDS, 0.0, 1.0)
		shown["surface_feedback_progress"] = progress
		var alpha: float = 1.0 - smoothstep(0.0, Art.BREAK_FADE_END, progress)
		if alpha <= 0.0:
			clear()
		elif is_instance_valid(leaving_floor):
			leaving_floor.self_modulate.a = alpha

func clear() -> void:
	if not is_instance_valid(leaving_floor): return
	leaving_floor.hide()
	leaving_floor.queue_free()
	leaving_floor = null
