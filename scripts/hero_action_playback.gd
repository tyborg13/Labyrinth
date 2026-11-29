extends RefCounted

const FloatingText = preload("res://scripts/floating_combat_text.gd")
const FINISH_TWEEN_STEP_SECONDS := 60.0

signal interrupted
signal rail_interrupted

var ready: bool = false
var finishing: bool = false
var abandoned: bool = false
var armed: bool = false
var final_step: bool = false
var arm_on_feedback: bool = false
var rail_finished: bool = false
var saw_number: bool = false
var last_numeric_burst: int = 0
var _shown_bursts: int = 0
var _numbers: Dictionary = {}
var _waiting_for_new_numbers: bool = false
var on_ready: Callable
var board: Dictionary = {}
var stage: Dictionary = {}
var _action_marks: Dictionary = {}
var _tweens: Array[Tween]
var _waits: Array[Wait]
var _samplers: Array[RefCounted]

# Hold only feedback over the interactive stage. Geometry, targets and
# inspection data still come from the stage's committed combat state.
const BOARD_FIELDS := [
	"death_animation_units", "terrain_destruction_units", "floating_texts",
	"combat_feel_flash", "combat_feel_flash_actor_keys", "combat_feel_surface_frames",
	"surface_feedback_events", "surface_feedback_progress", "impact_decals",
	"impact_progress", "trap_effects", "burst_effects", "throw_surface_frames",
]

const ACTION_FIELDS := ["effect", "effect_progress", "focus_tiles", "focus_color",
	"focus_actor_keys", "focus_actor_color", "protagonist_motion"]

func board_over(aiming: bool) -> Dictionary:
	if aiming: return board
	var shown: Dictionary = board.duplicate()
	shown.merge(_action_marks, true)
	return shown

func retain(presentation: Dictionary) -> void:
	board.clear()
	_action_marks.clear()
	for field: String in ACTION_FIELDS:
		if presentation.has(field):
			_action_marks[field] = presentation[field]
	for field: String in BOARD_FIELDS:
		if presentation.has(field):
			board[field] = presentation[field]

func expect_numbers(entries: Array) -> void:
	for popup: Dictionary in entries:
		if numeric(popup):
			_numbers.get_or_add(_popup_key(popup), false)

func observe(texts: Array, shown_bursts: int) -> void:
	_shown_bursts = maxi(_shown_bursts, shown_bursts)
	for popup: Dictionary in texts:
		if not numeric(popup):
			continue
		var id: Variant = _popup_key(popup)
		saw_number = true
		_waiting_for_new_numbers = false
		var threshold: float = FloatingText.DAMAGE_REDUCED_FADE_START if popup.get("animation_reduced_motion", false) else FloatingText.DAMAGE_FADE_START
		var progress: float = float(popup.get("animation_progress", -1.0))
		var fading: bool = progress > threshold if progress >= 0.0 else float(popup.get("alpha", 1.0)) < 1.0
		_numbers[id] = fading or bool(_numbers.get(id, false))
	check()

static func _popup_key(popup: Dictionary) -> Variant:
	return popup.get("screen_layout_key", popup.get("screen_layout_id", popup.get("text")))

static func numeric(popup: Dictionary) -> bool:
	for character: String in str(popup.get("text", "")):
		if character.is_valid_int():
			return true
	return false

func arm(allow_no_number: bool = true) -> void:
	armed = true
	if allow_no_number and not saw_number and not _waiting_for_new_numbers and last_numeric_burst == 0:
		make_ready()
	else:
		check()

func arm_for_new_numbers() -> void:
	_waiting_for_new_numbers = true
	armed = true

func check() -> void:
	if armed and saw_number and _shown_bursts >= last_numeric_burst and not _waiting_for_new_numbers and not _numbers.values().has(false):
		make_ready()

func make_ready() -> void:
	if ready or finishing or not on_ready.is_valid():
		return
	ready = true
	var adopt: Callable = on_ready
	on_ready = Callable()
	adopt.call()

func track(tween: Tween) -> void:
	if tween == null:
		return
	if abandoned:
		tween.kill()
	elif finishing:
		tween.custom_step(FINISH_TWEEN_STEP_SECONDS)
	elif not _tweens.has(tween):
		_tweens.append(tween)

func finish() -> void:
	if finishing:
		return
	finishing = true
	board.clear()
	for tween: Tween in _tweens:
		if tween.is_valid():
			tween.custom_step(FINISH_TWEEN_STEP_SECONDS)
	_tweens.clear()
	interrupted.emit()

func retain_sampler(sampler: RefCounted) -> void:
	_samplers.append(sampler)

func release_sampler(sampler: RefCounted) -> void:
	_samplers.erase(sampler)

# A departing scene has no recipient for terminal frames or completion cues.
# Unwind suspended work with abandoned set, releasing its coroutine locals.
func abandon() -> void:
	abandoned = true
	finishing = true
	on_ready = Callable()
	for sampler: RefCounted in _samplers.duplicate():
		sampler.abandon()
	_samplers.clear()
	for gate: Wait in _waits.duplicate():
		gate.complete()
	_waits.clear()
	for tween: Tween in _tweens:
		if tween.is_valid(): tween.kill()
	_tweens.clear()
	board.clear()
	stage.clear()
	_action_marks.clear()

func wait_for(source: Signal, rail: bool = false) -> void:
	if finishing or (rail and rail_finished):
		return
	var interrupt: Signal = rail_interrupted if rail else interrupted
	var gate := Wait.new(source, interrupt)
	_waits.append(gate)
	await gate.finished
	_waits.erase(gate)

class Wait extends RefCounted:
	signal finished

	var _source: Signal
	var _interrupt: Signal

	func _init(source: Signal, interrupt: Signal) -> void:
		_source = source
		_interrupt = interrupt
		_source.connect(complete, CONNECT_ONE_SHOT)
		_interrupt.connect(complete, CONNECT_ONE_SHOT)

	func _disconnect_inputs() -> void:
		if _source.get_object() != null and _source.is_connected(complete):
			_source.disconnect(complete)
		if _interrupt.get_object() != null and _interrupt.is_connected(complete):
			_interrupt.disconnect(complete)

	func complete() -> void:
		_disconnect_inputs()
		finished.emit()
