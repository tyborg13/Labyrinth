extends "res://tools/fel19/scene_probe.gd"

var action_returns: int
var round_starts: int
var closed_enemy_frame: int = -1
var death_frames: Array[int]
var last_death_frames: Dictionary = {}
var expected_death_frames: Dictionary = {}
const FixedPacing = preload("res://tools/fel22/fixed_pacing.gd")

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		_combat_pacing.free()
		_combat_pacing = FixedPacing.new()
	super._ready()

func _hold_committed_run_state(state: Dictionary, boundary: String = "") -> Dictionary:
	# Sample the actual persistence path with a fixed accumulated play clock.
	# Wall time between independent Continues is not part of the state witness.
	if DisplayServer.get_name() == "headless":
		_run_play_clock.reset_play_time()
	return super._hold_committed_run_state(state, boundary)

func _begin_hero_playback(before: Dictionary, after: Dictionary, on_ready: Callable) -> HeroActionPlayback:
	if OS.get_environment("FEL22_BASELINE") == "1":
		return null
	return super._begin_hero_playback(before, after, on_ready)

func _play_player_card(index: int, resolved: Dictionary, actions: Array, targets: Array[Vector2i]) -> void:
	await super._play_player_card(index, resolved, actions, targets)
	action_returns += 1

func _commit_player_movement(tile: Vector2i) -> void:
	await super._commit_player_movement(tile)
	action_returns += 1

func _resolve_enemy_round(reason: String = "auto") -> void:
	round_starts += 1
	closed_enemy_frame = Engine.get_process_frames()
	await super._resolve_enemy_round(reason)
	action_returns += 1

func _render_board_state(state: Dictionary, presentation: Dictionary, stable: bool = false) -> void:
	super._render_board_state(state, presentation, stable)
	for unit: Dictionary in board_view.presentation.get("death_animation_units", []):
		var frame: int = int(unit.get("death_frame", -1))
		var key: String = str(unit.get("key", ""))
		last_death_frames[key] = frame
		expected_death_frames[key] = _enemy_death_frame_count_for_unit(unit) - 1
		if frame >= 0 and (death_frames.is_empty() or death_frames.back() != frame):
			death_frames.append(frame)
