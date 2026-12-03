extends RefCounted
const Cases = preload("res://tools/fel79/cases.gd")
const Snapshot = preload("res://tools/fel79/snapshot.gd")
const Frames = preload("res://tools/fel79/frames.gd")

var inputs: RefCounted
var follow_inputs: RefCounted
var recipe: Dictionary
var row: Dictionary
var headless: bool
var snapshot: RefCounted
var capture: RefCounted
var bank: Node
var samples: Array[Dictionary]
var sounds: Array[Dictionary]
var milestones: Dictionary
var before: Dictionary
var previous: Dictionary
var failure: String
var running: bool
var input_frame: int
var dispatch_start: int
var previous_usec: int
var last_process: int = -1

func _init(scene: Control, board: Control, driver: RefCounted, case_data: Dictionary, meta: Dictionary, directory: String, dry: bool) -> void:
	inputs = driver
	recipe = case_data
	row = meta
	headless = dry
	snapshot = Snapshot.new(scene, board, inputs, recipe)
	bank = scene.get("_sfx_bank")
	if not is_instance_valid(bank) or not bank.has_signal("cue_requested"):
		failure = "production cue bank signal missing"
		return
	bank.cue_requested.connect(_sound)
	if not dry: capture = Frames.new(directory, row["tag"])

func start() -> void:
	before = previous
	running = true
	input_frame = Engine.get_process_frames()
	row["gate_before"] = before["gate"]
	row["input_process_frame"] = input_frame
	dispatch_start = Time.get_ticks_usec()

func end_dispatch() -> void:
	row["dispatch_ms"] = (Time.get_ticks_usec() - dispatch_start) / 1000.0

func _sound(cue: String, result: String) -> void:
	if not running: return
	var frame: int = Engine.get_process_frames() - input_frame
	# On native post-draw, already submitted pixels are immutable until next draw.
	# Apply the same boundary after the synthetic headless post-draw.
	if last_process == Engine.get_process_frames() - (1 if headless else 0):
		frame = maxi(frame, int(samples.back()["frame"]) + 1)
	sounds.append({"frame": frame, "cue": cue, "result": result, "process_frame": Engine.get_process_frames()})

func sample() -> void:
	if not failure.is_empty(): return
	var process: int = Engine.get_process_frames() - (1 if headless else 0)
	if process == last_process: return
	if not running and samples.size() >= Cases.LEAD: return
	var frame: int = process - input_frame if running else samples.size() - Cases.LEAD
	if running and frame < 0: return
	last_process = process
	var usec: int = Time.get_ticks_usec()
	var seen: Dictionary = snapshot.read(recipe)
	var visual_delta: Array[String]
	if not previous.is_empty():
		for key: String in seen["visual"]:
			if seen["visual"][key] != previous["visual"][key]: visual_delta.append(key)
	var beat: Dictionary = seen["phase"]
	if running:
		_mark("first_visual_submission", frame, not visual_delta.is_empty())
		_mark("main_event", frame, _main(seen))
		_mark("input_free", frame, bool(seen["gate"]["input_free"]))
		_mark("combat_free", frame, bool(seen["gate"]["combat_free"]))
		_mark("lock_seen", frame, bool(seen["gate"]["_animation_lock"]))
		_mark("caption", frame, not str(beat["handoff"]).is_empty())
		_mark("first_step_landed", frame, recipe["action"] == "move" and float(seen["hero_distance"]) >= snapshot.first_step_distance - Snapshot.POSITION_EPSILON)
		_mark("destination_presented", frame, recipe["action"] == "move" and bool(seen["hero_at_destination"]))
		_mark("draw_in_live_hand", frame, recipe["action"] == "draw" and bool(seen["hand_draw"]))
		_mark("draw_popup", frame, recipe["action"] == "draw" and "draw" in seen["resources"])
		_mark("rider_block", frame, recipe["action"] == "draw" and "block" in seen["resources"])
		_mark("draw_block_overlap", frame, recipe["action"] == "draw" and "draw" in seen["resources"] and "block" in seen["resources"])
		_mark("rider_cost", frame, recipe["action"] == "draw" and int(seen["hero_hp"]) < snapshot.initial_hero_hp)
		_mark("draw_motion_end", frame, bool(previous["phase"]["draw_tween"]) and not bool(beat["draw_tween"]))
		_mark("lift_end", frame, previous["phase"]["card_phase"] == "card lift tween" and beat["card_phase"] != "card lift tween")
		_mark("pile_start", frame, beat["card_phase"] == "pile flight tween")
		_mark("pile_end", frame, previous["phase"]["card_phase"] == "pile flight tween" and beat["card_phase"] != "pile flight tween")
		if follow_inputs != null: follow_inputs.record(frame, seen)
		_mark("enemy_banner_submitted", frame, recipe["action"] == "pass" and seen["turn"] == "ENEMY TURN")
		_mark("direct_cursor_sound", frame, seen["cursor_feedback"] != before["cursor_feedback"])
	var monitor: Dictionary = {"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"physics_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"wall_ms": (usec - previous_usec) / 1000.0 if previous_usec != 0 else null}
	samples.append({"frame": frame, "process_frame": process, "draw_frame": Engine.get_frames_drawn(),
		"gate": seen["gate"], "visual_delta": visual_delta, "phase": beat, "monitor": monitor})
	previous = seen
	previous_usec = usec
	if capture != null:
		var follow_frames: Dictionary = follow_inputs.receipt if follow_inputs != null else {}
		var exact: bool = frame >= 0 and frame in [follow_frames.get("response_frame"), follow_frames.get("execute_frame"), follow_frames.get("cancel_response_frame"), follow_frames.get("free_frame")]
		var free: bool = follow_frames.get("free_frame", -1) == frame if follow_inputs != null else milestones.get("input_free", -1) == frame
		capture.sample(inputs.window, frame, free, exact)
		failure = capture.failure

func done() -> bool:
	if follow_inputs != null:
		var receipt: Dictionary = follow_inputs.receipt
		if receipt.has("free_frame") and int(samples.back()["frame"]) >= int(receipt["free_frame"]) + Cases.FOLLOWUP: return true
		if receipt.has("input_frame") and not receipt.has("free_frame"): return false
	if not milestones.has("main_event") or not milestones.has("input_free"): return false
	if not milestones.has("first_visual_submission") and not milestones.has("direct_cursor_sound"):
		if not sounds.any(func(event: Dictionary) -> bool: return event["result"] == "played"): return false
	var last: int = maxi(milestones["main_event"], milestones["input_free"])
	return int(samples.back()["frame"]) >= last + Cases.FOLLOWUP

func _mark(key: String, frame: int, condition: bool) -> void:
	if condition and not milestones.has(key): milestones[key] = frame

func _main(seen: Dictionary) -> bool:
	match recipe["action"]:
		"hover": return seen["hover_index"] == inputs.slot and seen["visual"]["hand_pose"] != before["visual"]["hand_pose"]
		"select": return seen["selected_index"] == inputs.slot
		"aim": return seen["tile"] == recipe["tile"] and seen["aim_arrow"]
		"hit": return bool(seen["damage"]) or int(seen["target_hp"]) < int(before["target_hp"])
		"block": return "block" in seen["resources"]
		"draw": return bool(seen["draw_proxy"]) or bool(seen["hand_draw"])
		# The preview board can already display the predicted heal before its
		# confirmation. Compare the shown result to the committed opening HP.
		"heal": return "heal" in seen["resources"] and int(seen["hero_hp"]) > snapshot.initial_hero_hp
		"move": return float(seen["hero_distance"]) > Snapshot.POSITION_EPSILON
		"pass": return seen["turn"] == "ENEMY TURN" and float(seen["turn_alpha"]) > 0.0
		"open": return bool(seen["menu"])
		"close": return not bool(seen["menu"])
		"cancel": return seen["selected_index"] < 0 and not seen["aim_arrow"]
	return false

func finish() -> Dictionary:
	running = false
	if is_instance_valid(bank) and bank.cue_requested.is_connected(_sound): bank.cue_requested.disconnect(_sound)
	var audio: Dictionary
	for event: Dictionary in sounds:
		if event["result"] == "played":
			audio = event
			break
	row["first_sound"] = audio if not audio.is_empty() else null
	row["sounds"] = sounds
	row["milestones"] = milestones
	row["main_event"] = milestones.get("main_event")
	row["input_free"] = milestones.get("input_free")
	row["first_visual_submission"] = milestones.get("first_visual_submission")
	row["first_response"] = earlier(row["first_visual_submission"], audio.get("frame"))
	row["first_response"] = earlier(row["first_response"], milestones.get("direct_cursor_sound"))
	row["samples"] = samples
	row["found"] = failure.is_empty() and milestones.has("main_event") and (follow_inputs != null or milestones.has("input_free"))
	if follow_inputs != null:
		row["follow"] = follow_inputs.receipt
		row["follow"]["case"] = recipe["follow"]
		row["found"] = row["found"] and follow_inputs.result(sounds)
		row["input_free"] = row["follow"].get("free_frame")
	if not row["found"]:
		row["error"] = failure if not failure.is_empty() else "missing milestone(s). Observed %s %s" % [milestones, row.get("follow", {})]
	if capture != null:
		row["capture"] = capture.finish()
	return row

static func earlier(first: Variant, second: Variant) -> Variant:
	if first == null: return second
	if second == null: return first
	return mini(int(first), int(second))
