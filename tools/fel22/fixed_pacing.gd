extends "res://scripts/combat_pacing.gd"
## A fixed simulation frame is the timing unit in the headless A/B.

const FRAME_USEC := 1000000.0 / 60.0
var _last_frame: int = -1

func _sync_clock() -> void:
	var frame: int = Engine.get_process_frames()
	if _last_frame >= 0 and (not is_inside_tree() or not get_tree().paused):
		_clock_usec += (frame - _last_frame) * FRAME_USEC * Engine.time_scale
	_last_frame = frame

func install(owner_scene: Node) -> void:
	super.install(owner_scene)
	hit_stop.free()
	hit_stop = FixedHitStop.new()
	hit_stop.name = "CombatHitStop"
	hit_stop.restore_scale = current_scale
	hit_stop.scale_changing.connect(_sync_clock)
	hit_stop.stop_ended.connect(_release_flashes)
	add_child(hit_stop)

class FixedHitStop extends CombatHitStop:
	func request(damage: int, killed: bool = false, hero: bool = false, reduced: bool = false, allowed: bool = true, now_usec: int = -1) -> bool:
		return super.request(damage, killed, hero, reduced, allowed, _time(now_usec))

	func poll(now_usec: int = -1) -> void:
		super.poll(_time(now_usec))

	func _time(explicit_usec: int) -> int:
		return explicit_usec if explicit_usec >= 0 else roundi(Engine.get_process_frames() * FRAME_USEC)
