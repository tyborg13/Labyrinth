extends RefCounted

## Catch up interpolation without discarding a discrete playback state. Each
## required sample gets its own process/draw boundary, even past the deadline;
## the absolute authored clock is never restarted or slowed down.
signal finished

var _schedule: Array
var _hold_end_usec: int
var _required: Array[int]
var _render: Callable
var _record: Callable
var _origin: int
var _index: int
var _rendered: int
var _terminal_submitted: bool
var _next_frame: Signal
var _next_sample: Callable
var _hero_playback: WeakRef

func _init(schedule: Array, hold_end_usec: int, required: Array[int], render: Callable, record: Callable) -> void:
	_schedule = schedule
	_hold_end_usec = hold_end_usec
	_required = required
	_render = render
	_record = record

func play(pacing: Node, hero_playback: RefCounted = null) -> Variant:
	_origin = pacing.presentation_usec()
	if hero_playback != null:
		if hero_playback.finishing:
			return null
		_hero_playback = weakref(hero_playback)
		hero_playback.retain_sampler(self)
		hero_playback.interrupted.connect(_finish_now, CONNECT_ONE_SHOT)
	return finished if _advance(pacing) else null

func _finish_now() -> void:
	_disconnect_frame()
	if _index < _schedule.size():
		_render.call(_schedule.size() - 1)
		_rendered += 1
	_finish()

func _advance(pacing: Node) -> bool:
	if _terminal_submitted:
		_finish()
		return false
	var elapsed: int = pacing.presentation_usec() - _origin
	var due: int = _index
	while due + 1 < _schedule.size() and int(_schedule[due + 1]) <= elapsed: due += 1
	for boundary: int in _required:
		if boundary >= _index and boundary < due:
			due = boundary
			break
	var submitted: bool = due < _schedule.size() and int(_schedule[due]) <= elapsed
	if submitted:
		_render.call(due)
		_rendered += 1
		_index = due + 1
	if elapsed >= _hold_end_usec and _index >= _schedule.size():
		# Required terminal samples still get their own draw boundary.
		if not submitted or not _required.has(due):
			_finish()
			return false
		_terminal_submitted = true
	# Keep the sampler alive only while the scene owns a pending frame.
	var frame: Signal = pacing.next_playback_frame()
	if _hero_playback != null and _hero_playback.get_ref() != null:
		# The hero scope owns this sampler. A bound method needs no closure
		# capturing self, and can be disconnected on either kind of exit.
		_next_frame = frame
		_next_sample = _advance.bind(pacing)
		frame.connect(_next_sample, CONNECT_ONE_SHOT)
	else:
		var playback: RefCounted = self
		frame.connect(func() -> void: playback._advance(pacing), CONNECT_ONE_SHOT)
	return true

func _disconnect_frame() -> void:
	if _next_frame.get_object() != null and _next_frame.is_connected(_next_sample):
		_next_frame.disconnect(_next_sample)
	_next_sample = Callable()

func _release_scope() -> void:
	var scope: RefCounted = _hero_playback.get_ref() if _hero_playback != null else null
	if scope != null:
		if scope.interrupted.is_connected(_finish_now):
			scope.interrupted.disconnect(_finish_now)
		scope.release_sampler(self)
	_hero_playback = null

func _finish() -> void:
	var _keep_alive: RefCounted = self
	_next_sample = Callable()
	_record.call(_rendered)
	finished.emit()
	_release_scope()

func abandon() -> void:
	_disconnect_frame()
	_render = Callable()
	_record = Callable()
	finished.emit()
	_release_scope()
