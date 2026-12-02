extends "res://scripts/run_scene.gd"
## Observe the production board boundary and inject a single skipped-sample case.
const Lob = preload("res://scripts/enemy_mechanics/lob_view.gd")
const Action = preload("res://scripts/maquette_cutout_runtime/action.gd")
const SurfaceField = preload("res://scripts/board_pixel_surface_field.gd")
const Bursts = preload("res://scripts/tile_burst_fx.gd")

var witness: String
var landing_tiles: Dictionary
var center: Vector2i
var installs: int
var validations: int
var samples: int
var full_ground: bool = true
var held_death: bool
var fall_seen: bool
var falling_stamp_seen: bool
var landed_stamp_seen: bool
var puff_submissions: int
var _hitch_cue: Bursts.StrikeCue
var _sampling: bool
var _tail_checked: bool
var _last_surface_map: Dictionary

func observe_landing(kind: String, tiles: Dictionary, target: Vector2i) -> void:
	witness = kind
	landing_tiles = tiles
	center = target
	installs = 0
	validations = 0
	samples = 0
	full_ground = true
	held_death = false
	fall_seen = false
	falling_stamp_seen = false
	landed_stamp_seen = false
	puff_submissions = 0
	_hitch_cue = null
	_tail_checked = false
	_last_surface_map = {}

func _play_timed_animation_frames(count: int, seconds: float, render_frame: Callable) -> void:
	var step: Dictionary = _hero_facing.enemy_step
	if witness == "hitch" and not fall_seen and step.get("en02_mechanic") == "icefall_land" and count > 1:
		var clip: Dictionary = Action.data_for("hoarfrost_seer")["clips"]["land"]
		var last_fall: int = maxi(1, ceili(float(clip["contact"]) * count) - 1)
		_hitch_cue = _icefall_cutout_strike["cue"]
		# Keep production cue setup and the real stamp clock. Drop intermediate
		# submissions as if playback had skipped past the whole puff window.
		await super._play_timed_animation_frames(count, seconds, func(frame: int) -> void:
			if not fall_seen: render_frame.call(last_fall)
			if frame != count: return
			falling_stamp_seen = _hitch_stamp_at_contact_or_later(false)
			_sampling = true
			render_frame.call(count)
			_sampling = false)
		return
	if witness != "lethal":
		await super._play_timed_animation_frames(count, seconds, render_frame)
		return
	await super._play_timed_animation_frames(count, seconds, func(frame: int) -> void:
		_sampling = true
		render_frame.call(frame)
		_sampling = false)

func _render_board_state(state: Dictionary, shown: Dictionary, stable: bool = false) -> void:
	if witness.is_empty():
		super._render_board_state(state, shown, stable)
		return
	var effect: Dictionary = shown.get("effect", {})
	var lob_contact: bool = witness == "lethal" and _sampling and effect.get("en04_mechanic") == "lob_land" and float(shown.get("effect_progress", 0.0)) >= Lob.CONTACT_PROGRESS
	var hitch_contact: bool = witness == "hitch" and _sampling
	var revision: int = board_view._submission_state_revision
	super._render_board_state(state, shown, stable)
	if witness == "hitch" and effect.get("en02_mechanic") == "icefall_land" and effect.get("icefall_phase") == "fall":
		fall_seen = true
	if lob_contact or hitch_contact:
		samples += 1
		validations += board_view._submission_state_revision - revision
		full_ground = full_ground and _all_ground_submitted()
		held_death = held_death or not (shown.get("death_animation_units", []) as Array).is_empty()
		if hitch_contact:
			if effect.get("icefall_phase") == "puff": puff_submissions += 1
			landed_stamp_seen = _hitch_stamp_at_contact_or_later(true)
	if lob_contact or (witness == "lethal" and samples > 0 and not _sampling and not _tail_checked):
		var surface_map: Dictionary = state.get("surfaces", {})
		if not is_same(_last_surface_map, surface_map) and preload("res://scripts/board_surface_rules.gd").element_at(state, center) == "fire":
			installs += 1
			_last_surface_map = surface_map
		if not _sampling and effect.is_empty(): _tail_checked = true

func hitch_strike_landed() -> bool:
	return _hitch_cue != null and _hitch_cue.contact_usec >= 0

func hitch_stamps_left() -> bool:
	if _hitch_cue == null: return false
	for stamp: Bursts.Stamp in board_view._sky_strikes._stamps:
		if stamp.strike == _hitch_cue: return true
	return false

func _hitch_stamp_at_contact_or_later(landed: bool) -> bool:
	for stamp: Bursts.Stamp in board_view._sky_strikes._stamps:
		if stamp.strike == _hitch_cue and stamp.is_visible_in_tree() and (stamp.sample.x >= _hitch_cue.contact_frame) == landed:
			return true
	return false

func _all_ground_submitted() -> bool:
	var ground: Node2D = board_view._pixel_ground
	if not is_instance_valid(ground) or not ground.is_visible_in_tree(): return false
	for tile: Vector2i in landing_tiles:
		var flags: int = ground.field.tiles.get(tile, 0)
		for kind: String in landing_tiles[tile]:
			if not SurfaceField.tile_kind(flags, SurfaceField.ELEMENT_IDS[kind]): return false
	return true
