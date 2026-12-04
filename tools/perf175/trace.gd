extends Node
## Same boundaries as hitch_census/trace.gd. Native frame_post_draw is a
## CPU submission boundary. Headless process ends at the last-priority node.
const Ledger = preload("res://tools/perf175/ledger.gd")

var native: bool
var active: bool
var rows: Array[Dictionary]
var scene: Node
var previous_us: int
var physics_us: int
var process_us: int
var process_end_us: int
var pre_draw_us: int
var door_step: int = -1

func _ready() -> void:
	native = DisplayServer.get_name() != "headless"
	process_priority = 2147483647
	get_tree().physics_frame.connect(_physics_boundary)
	get_tree().process_frame.connect(_process_boundary)
	if native:
		RenderingServer.frame_pre_draw.connect(_pre_draw)
		RenderingServer.frame_post_draw.connect(_sample)

func start(host: Node) -> void:
	scene = host
	rows.clear()
	Ledger.drain()
	Ledger.active = true
	active = true

func stop() -> Dictionary:
	active = false
	Ledger.active = false
	var ranked: Array[Dictionary] = rows.duplicate()
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.wall_us > b.wall_us)
	var counts: Dictionary = {}
	for row: Dictionary in rows:
		for span: Dictionary in row.spans:
			var key: String = span.name + " @ " + span.site
			if not counts.has(key):
				counts[key] = {"calls": 0, "total_us": 0, "max_us": 0}
			counts[key].calls += 1
			counts[key].total_us += span.us
			counts[key].max_us = maxi(counts[key].max_us, span.us)
	return {"frames": rows.duplicate(), "top5": ranked.slice(0, 5), "counts": counts}

func _physics_boundary() -> void:
	if physics_us == 0: physics_us = Time.get_ticks_usec()

func _process_boundary() -> void:
	var now: int = Time.get_ticks_usec()
	if not native:
		_sample(now)
		previous_us = now
		physics_us = 0
	process_us = now
	process_end_us = 0

func _process(_delta: float) -> void:
	if not native: process_end_us = Time.get_ticks_usec()

func _pre_draw() -> void:
	pre_draw_us = Time.get_ticks_usec()

func _sample(boundary: int = 0) -> void:
	var now: int = boundary if boundary > 0 else Time.get_ticks_usec()
	if active:
		var found: Dictionary = Ledger.drain()
		var split_start: int = pre_draw_us if native else process_end_us
		var board: Node = scene.get("board_view") if is_instance_valid(scene) else null
		var step: int = -1
		if is_instance_valid(board):
			step = int(board.presentation.get("door_opening", {}).get("frame", -1))
		var state: Dictionary = scene.get("_run_state") if is_instance_valid(scene) else {}
		rows.append({"frame": Engine.get_process_frames(), "wall_us": now - previous_us,
			"previous_boundary_us": previous_us, "first_physics_us": physics_us,
			"process_start_us": process_us, "pre_draw_us": pre_draw_us, "boundary_us": now,
			"process_us": split_start - process_us if process_us >= previous_us and split_start >= process_us else null,
			"draw_us": now - pre_draw_us if native and pre_draw_us > 0 else null,
			"focused": DisplayServer.window_is_focused() if native else null,
			"mode": state.get("mode", ""), "room": str(state.get("current_room")),
			"door_step": step, "door_step_changed": door_step != step,
			"spans": found.spans, "builds": found.builds})
		door_step = step
	if native:
		previous_us = now
		physics_us = 0
		process_us = 0
		pre_draw_us = 0
