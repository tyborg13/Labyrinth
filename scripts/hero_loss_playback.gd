extends RefCounted
## Presentation-only reconciliation at a completed turn; never changes resolved rules.

# atk-12: the first step past an enemy's completed turn: its intent refresh, or
# the rail's reschedule when the source has no next intent. The engine appends
# these only once the turn (and any battlefield beat it triggers) has resolved.
static func completion_step(steps: Array) -> Variant:
	var found: Variant = null
	for index: int in range(steps.size() - 1, -1, -1):
		var step: Dictionary = steps[index]
		var kind: String = str(step.get("kind", ""))
		if kind == "commit": continue
		if kind == "intent_refresh" or (kind == "turn_order" and str(step.get("label", "")) == "reschedule"):
			found = step
			continue
		break
	return found

# atk-12: a hero loss the engine dealt with no step of its own: a battlefield
# rule beat as its source's turn completes (Zekarion's Lightning Storm on
# Overload, Iskaldra's Frostbite on Rime Talon) or right after the hero's turn
# (a room's Frostbite). Playback has applied every step's loss; what the
# resolved state adds plays the existing hero-loss beat.
# `animated_state` is the shown state; its hero is updated.
static func present(scene: Node, animated_state: Dictionary, resolved_state: Dictionary, legacy_checkpoint: bool = false) -> void:
	var run_generation: int = scene._run_load_generation
	# Live Burst playback owns its own hero numbers. A legacy checkpoint has
	# only the resolved player, so it needs the complete loss and destination.
	if not legacy_checkpoint:
		resolved_state = preload("res://scripts/enemy_mechanics/burst_playback.gd").before_bursts(animated_state, resolved_state)
	var shown: Dictionary = animated_state.get("player", {})
	var resolved: Dictionary = resolved_state.get("player", {})
	var player: Dictionary = resolved.duplicate(true) if legacy_checkpoint else shown.duplicate(true)
	if not legacy_checkpoint:
		for field: String in ["hp", "block", "stoneskin"]:
			player[field] = mini(int(shown.get(field, 0)), int(resolved.get(field, 0)))
	var after_state: Dictionary = animated_state.duplicate(false)
	after_state["player"] = player
	if not scene._player_took_loss(animated_state, after_state):
		return
	if legacy_checkpoint:
		const Facing = preload("res://scripts/hero_facing_state.gd")
		after_state[Facing.KEY] = Facing.current(resolved_state)
		scene._hero_facing.reset(after_state, scene._hero_facing.enabled)
	await scene._animate_floating_text_presentation(after_state, scene._death_hold_presentation(animated_state, after_state, {
		"floating_texts": scene._player_loss_floating_texts(animated_state, after_state),
		"impact_actor_keys": ["player"]
	}))
	if run_generation != scene._run_load_generation: return
	animated_state["player"] = player


# Continue may own a compact activation receipt or just an older resolved
# checkpoint. Replay only the killing slice, before the terminal refresh.
static func present_checkpoint(scene: Node, checkpoint: Dictionary, receipt: Dictionary, generation: int) -> bool:
	var run_generation: int = scene._run_load_generation
	var before: Dictionary = receipt.get("lethal_before", scene._combat_state)
	var after: Dictionary = receipt.get("lethal_after", checkpoint)
	var animated: Dictionary = before.duplicate(true)
	var steps: Array = receipt.get("lethal_steps", [])
	scene._settled_playback_combat_state = after
	if not steps.is_empty():
		await scene._animate_enemy_phase_steps(animated, steps, after)
		if run_generation != scene._run_load_generation: return false
	if scene._hero_defeat.generation != generation or await scene._combat_departure_interrupts(): return false
	if run_generation != scene._run_load_generation: return false
	if not scene._hero_defeat.active():
		await present(scene, animated, after, steps.is_empty())
		if run_generation != scene._run_load_generation: return false
		if scene._hero_defeat.generation != generation: return false
		await scene._animate_defeats_and_terrain_destruction(before, after)
		if run_generation != scene._run_load_generation: return false
	if scene._hero_defeat.generation != generation: return false
	scene._settled_playback_combat_state = {}
	if not await scene._hero_defeat.wait_for_hold(scene, generation): return false
	if run_generation != scene._run_load_generation: return false
	return not await scene._combat_departure_interrupts()


## The hero falls on the first displayed zero-Health state. The shared defeat
## sequence still owns its existing HUD fade, enemy dissolves and Burst cues.
class Defeat:
	const Motion = preload("res://scripts/protagonist_cutout/motion.gd")
	const Clock = preload("res://scripts/presentation_clock.gd")
	const HOLD_USEC: int = 350000
	const FINAL_DRAW_WAIT_USEC: int = 500000

	var generation: int = 0
	var _player: Dictionary = {}
	var _unit: Dictionary = {}
	var _motion: Dictionary = {}
	var _started: int = -1
	var _final_pose: int = -1
	var _phase: float = 0.0
	var _death_progress: float = 0.0

	func active() -> bool:
		return _started >= 0

	func reset() -> void:
		generation += 1
		_player = {}
		_death_progress = 0.0
		_started = -1
		_final_pose = -1
		_unit.clear()
		_motion.clear()
		_phase = 0.0

	func retain_player(state: Dictionary) -> Dictionary:
		if not active() or int(state.get("player", {}).get("hp", 1)) <= 0:
			return state
		var display: Dictionary = state.duplicate(false)
		display["player"] = _player
		return display

	func present(board: Control, player: Dictionary, presentation: Dictionary) -> void:
		if player.is_empty() or int(player.get("hp", 1)) > 0:
			return
		var units: Array = (presentation.get("death_animation_units", []) as Array).duplicate(false)
		var legacy: Dictionary = {}
		var slot: int = units.size()
		for index: int in range(units.size()):
			if units[index].get("key") == "player":
				legacy = units[index]
				slot = index
				break
		if not active():
			_started = Clock.ticks_usec(false)
			board.present_hero_defeat_bar_progress(0.0)
			_player = player.duplicate(true)
			_unit = {
				"key": "player", "role": "player", "type": "player",
				"pos": legacy.get("pos", player.get("pos", Vector2i.ZERO)),
				"max_hp": player.get("max_hp", 1), "death_animation": true,
				"hero_defeat_pose": true,
			}
			_motion = presentation.get("protagonist_motion", {}).duplicate(false)
			_motion["clip"] = "death"
			if bool(presentation.get("reduced_motion", false)):
				_phase = 1.0
			_advance(board, generation)
		var body: Dictionary = _unit.duplicate(false)
		# Shared cleanup may restart or omit this descriptor. Retain the furthest
		# submitted fade so a second pass cannot bring the Health bar back.
		_death_progress = maxf(_death_progress, float(legacy.get("death_progress", 0.0)))
		body["death_progress"] = _death_progress
		if slot == units.size(): units.append(body)
		else: units[slot] = body
		presentation["death_animation_units"] = units
		presentation["protagonist_motion"] = _motion_at_phase()

	func _motion_at_phase() -> Dictionary:
		var motion: Dictionary = _motion.duplicate(false)
		motion["phase"] = _phase
		return motion

	func _advance(board: Control, playback_generation: int) -> void:
		var tree: SceneTree = board.get_tree()
		var duration_usec: float = float(Motion.CLIP_SPECS["death"]["duration"]) * 1000000.0
		# Start after the impact submission reaches the board. First-use work
		# in that submission must not eat any of the authored fall.
		await tree.process_frame
		if generation != playback_generation: return
		var impact_frame_usec: int = Clock.ticks_usec(false)
		while _phase < 1.0:
			await tree.process_frame
			if generation != playback_generation: return
			_phase = clampf(float(Clock.ticks_usec(false) - impact_frame_usec) / duration_usec, 0.0, 1.0)
			# A detached board skips pose updates. The clock still completes
			# so terminal resolution can reach the recap.
			if is_instance_valid(board) and board.is_inside_tree():
				board.present_hero_defeat_phase(_motion_at_phase())
		# The last pose is submitted, but the renderer may still be suspended.
		# Start the hold at its draw receipt, with a bound for headless or hidden boards.
		var on_draw: Callable = _confirm_final_pose_draw.bind(board, playback_generation)
		var deadline: int = Time.get_ticks_usec() + FINAL_DRAW_WAIT_USEC
		RenderingServer.frame_post_draw.connect(on_draw)
		while generation == playback_generation and _final_pose < 0 and is_instance_valid(board) \
				and board.is_inside_tree() and Time.get_ticks_usec() < deadline:
			await tree.process_frame
		RenderingServer.frame_post_draw.disconnect(on_draw)
		if generation == playback_generation and _final_pose < 0: _final_pose = Clock.ticks_usec(false)

	func _confirm_final_pose_draw(board: Variant, playback_generation: int) -> void:
		if generation != playback_generation or _final_pose >= 0 or not is_instance_valid(board): return
		if not board.is_inside_tree() or not board.is_visible_in_tree(): return
		var shown: Dictionary = board.protagonist_animation_snapshot()
		if shown.get("clip") == "death" and shown.get("phase") == 1.0 and int(shown.get("texture_id", 0)) != 0:
			_final_pose = Clock.ticks_usec(false)

	func hold_complete() -> bool:
		return _death_progress >= 1.0 and _final_pose >= 0 and Clock.ticks_usec(false) - _final_pose >= HOLD_USEC

	func wait_for_hold(owner: Node, playback_generation: int) -> bool:
		if not owner.is_inside_tree(): return false
		var tree: SceneTree = owner.get_tree()
		var fade_start_usec: int = -1
		var fade_start_progress: float = 0.0
		var fade_duration_usec: float = 0.0
		while generation == playback_generation and is_instance_valid(owner) and owner.is_inside_tree() and not owner.is_queued_for_deletion():
			if not active() or hold_complete(): return true
			if _death_progress < 1.0:
				# Some activation-end losses never run shared cleanup. Reuse
				# its own final alpha curve and clock for the HUD at handoff.
				if owner._defeat_board_available():
					var board: Control = owner.board_view
					var now: int = Clock.ticks_usec(false)
					if fade_start_usec < 0:
						fade_start_usec = now
						fade_start_progress = maxf(_death_progress, board.DEATH_ALPHA_FADE_START)
						var frames: int = maxi(owner.ENEMY_DEATH_MIN_FRAMES, owner._enemy_death_frame_count_for_unit(_unit))
						var seconds: float = owner._enemy_death_frame_seconds_for_unit(_unit)
						fade_duration_usec = (frames - 1) * seconds * (1.0 - fade_start_progress) * 1000000.0
					_death_progress = lerpf(fade_start_progress, 1.0, clampf(float(now - fade_start_usec) / maxf(1.0, fade_duration_usec), 0.0, 1.0))
					board.present_hero_defeat_bar_progress(_death_progress)
				else:
					_death_progress = 1.0
			await tree.process_frame
		return false
