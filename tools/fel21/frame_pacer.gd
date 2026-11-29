extends RefCounted
## Fixed engine delta alone runs headless without pacing wall time. Production
## samples Time.get_ticks_usec(), so allow one wall-time slot per process frame.
const FPS := 60
const USEC_PER_SECOND := 1000000
var _next_usec: int


func pace() -> void:
	var now: int = Time.get_ticks_usec()
	if _next_usec == 0: _next_usec = now
	if _next_usec > now: OS.delay_usec(_next_usec - now)
	_next_usec = maxi(_next_usec + roundi(float(USEC_PER_SECOND) / FPS), now)
