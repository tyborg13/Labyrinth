extends RefCounted
## CanvasItems retain their parents, z-order and layout during a room swap.
## The backdrop and top bar are outside the set of room-owned surfaces.

const OUT_SECONDS: float = 0.12
const IN_SECONDS: float = 0.16
signal fade_finished(completed: bool)

var phase: String = ""
var alpha: float = 1.0
var building_modal: bool = false
var _base_alpha: Dictionary
var _tween: Tween

func room_surfaces_covered(scene: Control) -> bool:
	# The door dip hides the room-owned canvas items. The backdrop and
	# top bar stay in place, so a phase name alone is not a cover witness.
	var board: CanvasItem = scene.board_view
	return is_instance_valid(board) and board.is_visible_in_tree() and _base_alpha.has(board) \
		and board.modulate.a == 0.0 and alpha == 0.0 \
		and scene._controller_focus_scope() == scene.ui_root

func cover(scene: Control) -> void:
	release_opacity()
	var surfaces: Array[Control] = scene._fight_hud_controls()
	surfaces.append_array([
		scene.board_view, scene.action_banner, scene.mini_map_overlay,
		scene._context_choice_overlay, scene._relic_choice_overlay,
	])
	for surface: Control in surfaces:
		if is_instance_valid(surface): _base_alpha[surface] = surface.modulate.a
	if phase != "preview_out": phase = "dark"
	_set_alpha(0.0)

func restore() -> void:
	release_opacity()
	cancel()

func cancel() -> void:
	phase = ""
	if _tween == null: return
	_tween.kill()
	_tween = null
	fade_finished.emit(false)

func release_opacity() -> void:
	_set_alpha(1.0)
	_base_alpha.clear()

func fade_out(scene: Control) -> void:
	cover(scene)
	_fade(scene, 1.0, 0.0, OUT_SECONDS, Tween.EASE_IN, "room_out")

func fade_preview(scene: Control) -> void:
	var scrim: CanvasItem = scene._pre_battle_scrim
	if not scrim.visible or scene._reduced_motion_enabled(): return
	phase = "preview_out"
	_tween = scene.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.tween_property(scrim, "modulate:a", 0.0, OUT_SECONDS)
	_tween.tween_callback(_finish_fade.bind("dark"))

func fade_in(scene: Control) -> void:
	_fade(scene, 0.0, 1.0, IN_SECONDS, Tween.EASE_OUT, "room_in")

func _fade(scene: Control, from: float, to: float, seconds: float, ease: Tween.EaseType, label: String) -> void:
	var end_phase: String = "dark" if to == 0.0 else ""
	if scene._reduced_motion_enabled():
		_set_alpha(to)
		phase = end_phase
		return
	phase = label
	_set_alpha(from)
	_tween = scene.create_tween().set_trans(Tween.TRANS_SINE).set_ease(ease)
	_tween.tween_method(_set_alpha, from, to, seconds)
	_tween.tween_callback(_finish_fade.bind(end_phase))

func _finish_fade(end_phase: String) -> void:
	# Drop our reference before waking the RunScene waiter. The helper never
	# suspends on a tween that holds a callable back to the helper.
	_tween = null
	phase = end_phase
	fade_finished.emit(true)

func _set_alpha(value: float) -> void:
	alpha = value
	for surface: CanvasItem in _base_alpha:
		if is_instance_valid(surface): surface.modulate.a = float(_base_alpha[surface]) * value

static func presented_frame(scene: Control) -> void:
	if DisplayServer.get_name() == "headless": await scene.get_tree().process_frame
	else: await RenderingServer.frame_post_draw

func reveal(scene: Control) -> void:
	phase = ""
	scene._sync_board_view_rect()
	var slide: Tween = scene._board_centering_tween
	if not scene._reduced_motion_enabled() and slide != null and slide.is_valid():
		release_opacity()
		slide.play()
	else:
		fade_in(scene)
