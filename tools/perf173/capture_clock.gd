extends RefCounted
## Capture-only seeds and clocks are reset at the actual Pass input.
const FPS := 60
const SEED := 173
const STRIDE := 2
static var input_frame: int = -1
static var staging_first_room: bool
static var first_reveal_frame: int = -1
static var first_room_load_phases: PackedStringArray
static var first_room_load_started_usec: int
static var first_room_load_finished_usec: int
static var first_room_extra_usec: int

static func first_room_load_phase(phase: StringName, extra_usec: int = 0) -> void:
	if not staging_first_room: return
	first_room_load_phases.append(str(phase))
	if phase == &"loading": first_room_load_started_usec = Time.get_ticks_usec()
	if phase == &"revealing":
		first_room_load_finished_usec = Time.get_ticks_usec()
		first_room_extra_usec = extra_usec

static func begin_first_room(scene: Node) -> void:
	first_reveal_frame = Engine.get_process_frames()
	begin(scene)

static func torch_mote_seconds(live: float) -> float:
	# The retained board may draw before reveal. Give those commands the
	# initial reveal pose, then derive each redraw from the reveal frame.
	if not staging_first_room: return live
	if first_reveal_frame < 0: return 0.0
	return float(Engine.get_process_frames() - first_reveal_frame) / FPS

static func exit_pulse_msec(live: int) -> int:
	# Retained exit commands can be drawn while the room is still covered.
	# Use the reveal clock from their first build in the first-frame probe.
	return 0 if staging_first_room else live

static func cursor_loading_phase(live: float, revolutions_per_second: float) -> float:
	if input_frame < 0: return live
	return fposmod(float(tick()) * revolutions_per_second / FPS, 1.0)

static func begin(scene: Node) -> void:
	input_frame = Engine.get_process_frames()
	seed(SEED)
	_reset_visuals(scene)
	var board: Control = scene.get("board_view")
	if board == null: return
	var art: RefCounted = board.get("_art_treatment")
	if art != null:
		art.set("_clock", 0.0)
		art.advance(0.0, bool(board.presentation.get("reduced_motion", false)))

static func _reset_visuals(node: Node) -> void:
	if node is CPUParticles2D or node is GPUParticles2D:
		var particles: Variant = node
		if particles.emitting:
			particles.use_fixed_seed = true
			particles.seed = SEED
			particles.fixed_fps = FPS
			particles.restart(true)
	if node.has_method("_sync_pool_to_board"):
		node.set("_sample_elapsed", 0.0)
		node.call("_sync_pool_to_board")
	if "_idle_seconds" in node and node.has_method("_apply_pose"):
		node.set("_idle_seconds", 0.0)
		node.call("_apply_pose")
	for child: Node in node.get_children():
		_reset_visuals(child)

static func tick() -> int:
	return Engine.get_process_frames() - input_frame

static func visual_msec(live: int) -> int:
	if input_frame < 0: return live
	return floori(float(tick()) * 1000.0 / FPS)
