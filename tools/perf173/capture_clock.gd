extends RefCounted
## Capture-only seeds and clocks are reset at the actual Pass input.
const FPS := 60
const SEED := 173
const STRIDE := 2
static var input_frame: int = -1

static func begin(scene: Node) -> void:
	input_frame = Engine.get_process_frames()
	seed(SEED)
	_reset_visuals(scene)
	var board: Control = scene.get("board_view")
	var art: RefCounted = board.get("_art_treatment")
	if art != null:
		art.set("_clock", 0.0)
		art.advance(0.0, bool(board.presentation.get("reduced_motion", false)))

static func _reset_visuals(node: Node) -> void:
	if node is CPUParticles2D:
		var particles: CPUParticles2D = node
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
