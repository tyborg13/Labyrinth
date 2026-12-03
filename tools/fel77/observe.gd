extends RefCounted
## Read the live frame submissions and production cue-bank playback signal.
const Geometry = preload("res://tools/fel77/geometry.gd")
const Measure = preload("res://tools/fel78/measure.gd")
const Review = preload("res://tools/fel78/round1.gd")
const Frames = preload("res://tools/fel77/frames.gd")
const FloatText = preload("res://scripts/floating_combat_text.gd")
const Paths = preload("res://scripts/path_utils.gd")
const LEAD := 8
const POST_ROLL := 60
const ANCHOR_TOLERANCE := Measure.TILE_TOLERANCE_PX

var done: bool
var failure: String
var _scene: Node
var _board: Control
var _recipe: Dictionary
var _collision_direction: Vector2i
var _mover: String
var _from: Vector2i
var _to: Vector2i
var _unit: Dictionary
var _from_world: Vector2
var _to_world: Vector2
var _frames := Frames.new()
var _dry: bool
var _samples: Array[Dictionary]
var _origin_frame: int = -1
var _start: int = -1
var _departure: int = -1
var _impact: int = -1
var _rest: int = -1
var _rest_confirmed: bool
var _second: int = -1
var _seq: int
var _events: Dictionary
var _sound: Array[Dictionary]
var _second_from: Vector2 = Vector2.INF
var _waypoint_world: Vector2 = Vector2.INF
var _waypoint_frame: int = -1
var _has_audio_hook: bool
var _bank: Node
var _burst_rows: Dictionary
var _collision_kick_count: int
var _review := Review.new()
var _comparison: String = OS.get_environment("FEL78_COMPARE")

func begin(scene: Node, board: Control, recipe: Dictionary, output: String, dry: bool) -> void:
	_scene = scene
	_board = board
	_recipe = recipe
	_dry = dry
	_mover = recipe.get("mover", "enemy_1")
	var initial: Dictionary = scene.get("_combat_state")
	_seq = int(initial.get("surface_event_sequence", 0))
	_unit = Geometry.actor(initial, _mover)
	_from = _unit["pos"]
	_to = recipe["end"]
	_from_world = board.call("world_position_for_unit_origin", _unit, _from)
	_to_world = board.call("world_position_for_unit_origin", _unit, _to)
	if recipe.has("second_end"):
		var second: Dictionary = Geometry.actor(initial, "enemy_2")
		_second_from = _world_position(second, {}, "enemy_2")
		if recipe.has("waypoint"): _waypoint_world = board.call("world_position_for_unit_origin", second, recipe["waypoint"])
	_frames.begin(board, recipe, _unit, output, _from, _to)
	_bank = scene.get("_sfx_bank")
	_has_audio_hook = is_instance_valid(_bank) and _bank.has_signal("cue_requested")
	if _has_audio_hook: _bank.connect("cue_requested", _on_sound)
	if dry: board.get_tree().process_frame.connect(_sample)
	else: RenderingServer.frame_post_draw.connect(_sample)

func has_movement() -> bool:
	return _start >= 0

func stop() -> void:
	if _dry: _board.get_tree().process_frame.disconnect(_sample)
	else: RenderingServer.frame_post_draw.disconnect(_sample)
	if _has_audio_hook: _bank.disconnect("cue_requested", _on_sound)

func _on_sound(cue_id: String, result: String) -> void:
	if _origin_frame < 0: return
	_sound.append({"cue": cue_id, "result": result, "process_frame": Engine.get_process_frames()})

func _sample() -> void:
	if done or not failure.is_empty(): return
	if _origin_frame < 0: _origin_frame = Engine.get_process_frames()
	var frame: int = _samples.size()
	var state: Dictionary = _board.get("combat_state")
	var shown: Dictionary = _board.get("presentation")
	var slide_sample := Vector3i(-1, 0, 0)
	if shown.has("forced_slide_actors") and "_forced_slide_submission_sample" in _scene:
		slide_sample = _scene.get("_forced_slide_submission_sample")
	var committed: Dictionary = _scene.get("_combat_state")
	for event: Dictionary in committed.get("surface_events", []): _record_event(event, frame, false)
	for event: Dictionary in state.get("surface_events", []): _record_event(event, frame, false)
	var shown_collision: bool = false
	for event: Dictionary in shown.get("surface_feedback_events", []):
		_record_event(event, frame, true)
		if _is_collision(event): shown_collision = true
	var effect: Dictionary = shown.get("effect", {})
	var unit: Dictionary = Geometry.actor(state, _mover)
	var submission: Dictionary = Geometry.sample(_board, shown, _mover)
	var world: Vector2 = _world_position(unit, shown, _mover)
	var number: bool = _damage_number(shown)
	var flash: bool = not unit.is_empty() and float(_board.call("_unit_impact_strength", unit)) > 0.0
	var camera: Variant = _board.get_parent()
	var camera_offset: Vector2 = camera.offset if camera is CanvasLayer else Vector2.ZERO
	var shake: bool = not camera_offset.is_zero_approx()
	var kick_count: int = _board.get("_forced_collision_kick_count") if "_forced_collision_kick_count" in _board else 0
	var collision_kick: bool = kick_count > _collision_kick_count
	_collision_kick_count = kick_count
	shake = shake or (not unit.is_empty() and float(_board.call("_unit_impact_shake_strength", unit)) > 0.0)
	var stamps: Array = _burst_stamps()
	var actual_collision: bool = _recipe["stop"] in ["wall", "enemy", "wooden_crate", "powder_keg"]
	var arrival: bool = not unit.is_empty() and unit["pos"] == _to and world.distance_to(_to_world) <= ANCHOR_TOLERANCE
	# A zero-tile collision has no departure. Use the first presented
	# collision event or mover hit when the resolver confirms the contact.
	var relocating: bool = _recipe.get("reduced", false)
	var sliding: bool = shown.get("forced_slide_actors", []).has(_mover)
	var collision_contact: bool = shown.get("forced_collision_events", []).any(_is_collision)
	var settled: bool = not sliding or relocating or shown.get("forced_resting_actors", []).has(_mover)
	var contact: bool = collision_contact if actual_collision else arrival and settled and _from != _to
	if _comparison.begins_with("fel77") and actual_collision: contact = shown_collision
	if relocating and arrival and _from != _to and _rest < 0: _rest = frame
	if not _collision().is_empty(): _collision_direction = _collision()["direction"]
	if _departure < 0 and world != Vector2.INF and _from_world.distance_to(world) > ANCHOR_TOLERANCE:
		_departure = frame
	if _start < 0 and world != Vector2.INF and (_departure >= 0 or contact or sliding):
		_start = frame
	if contact and _impact < 0: _impact = frame
	if (_impact >= 0 or relocating) and not _rest_confirmed:
		# Path anchors exclude local hit recoil and camera kick. The first of
		# two consecutive landing samples is the rest frame.
		if arrival and settled:
			if _rest < 0: _rest = frame
			elif frame > _rest: _rest_confirmed = true
		else: _rest = -1
	if _recipe.has("second_end") and (_second < 0 or (_recipe.has("waypoint") and _waypoint_frame < 0)):
		var second: Dictionary = Geometry.actor(state, "enemy_2")
		var second_world: Vector2 = _world_position(second, shown, "enemy_2")
		if _second < 0 and second_world != Vector2.INF and second_world.distance_to(_second_from) > ANCHOR_TOLERANCE: _second = frame
		if _waypoint_frame < 0 and second_world.is_equal_approx(_waypoint_world): _waypoint_frame = frame
	if _recipe.has("chain_burst") and _second < 0:
		if stamps.any(func(stamp: Dictionary) -> bool: return stamp["tile"] == tile_json(_recipe["prop"]) and stamp["kind"] == "impact"):
			_second = frame
		elif _dry and shown.get("surface_feedback_events", []).any(
				func(event: Dictionary) -> bool: return event.get("kind") == "powder_keg_burst"):
			_second = frame
	_samples.append({"frame": frame, "process_frame": Engine.get_process_frames(), "draw_frame": Engine.get_frames_drawn(),
		"world": [] if world == Vector2.INF else vec_json(world), "tile": [] if unit.is_empty() else tile_json(unit["pos"]),
		"geometry": submission, "hit_flash": flash, "damage_number": number, "shake": shake,
		"collision_event": shown_collision, "collision_camera_kick": collision_kick, "collision_flash": shown.get("forced_contacts", {}).has(_mover) and flash,
		"collision_number": _damage_number(shown, true), "hp": unit.get("hp") if not unit.is_empty() else null,
		"numbers": _visible_damage_numbers(shown),
		"round1": _review.sample(_board, state, shown, _recipe, bool(_scene.get("_animation_lock")), frame, slide_sample.x),
		"forced_render_calls": slide_sample.y, "forced_extra_render_calls": slide_sample.z,
		"death_playback": shown.get("death_animation_units", []).any(func(row: Dictionary) -> bool:
			return row.get("key") == _mover and float(row.get("death_progress", 0.0)) > 0.0),
		"blink_exchange": effect.get("kind") == "blink" and effect.has("exchange_from"),
		"camera_offset": vec_json(camera_offset), "bursts": stamps,
		"surface_feedback": shown.get("surface_feedback_events", []).map(func(event: Dictionary) -> String: return str(event.get("kind", ""))),
		"trap_effect": not shown.get("trap_effects", []).is_empty(),
		"surface_effect": shown.get("surface_feedback_events", []).any(func(event: Dictionary) -> bool:
			return (event.get("tile") in [_from, _to] and not str(event.get("feedback_element", "")).is_empty()
				and not event.has("contact_burst_replaced")))
			and (shown.get("reduced_motion", false) or float(shown.get("surface_feedback_progress", 0.0)) < 1.0),
		"effect": str(effect.get("kind", "")) if not effect.get("preview", false) else "",
		"intent": str(effect.get("intent_id", ""))})
	if not _dry:
		failure = _frames.capture(frame, _start, _impact == frame)
	if _rest_confirmed and frame >= _rest + POST_ROLL and not bool(_scene.get("_animation_lock")):
		done = true

func _world_position(unit: Dictionary, shown: Dictionary, key: String) -> Vector2:
	if unit.is_empty(): return Vector2.INF
	var positions: Dictionary = shown.get("unit_world_positions", {})
	if positions.has(key): return positions[key]
	return _board.call("world_position_for_unit_origin", unit, unit["pos"])

func _visible_damage_numbers(shown: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary]
	for entry: Dictionary in shown.get("floating_texts", []):
		if entry.get("reaction_actor_key") != _mover or not FloatText.is_damage_entry(entry) or float(entry.get("alpha", 1.0)) <= 0.0: continue
		result.append({"text": entry["text"], "icon": entry.get("icon", ""), "scheduled": entry.get("forced_feedback", false)})
	return result

func _damage_number(shown: Dictionary, contact_only: bool = false) -> bool:
	var entries: Array = shown.get("floating_texts", [])
	var layer: Control = _board.get("_effects_render_layer")
	if not contact_only and not _dry and is_instance_valid(layer):
		entries = []
		for layout: Dictionary in layer.get("_floating_text_last_layout"):
			if (layout.get("natural_rect", Rect2()) as Rect2).has_area(): entries.append(layout.get("entry", {}))
	for entry: Dictionary in entries:
		if contact_only and not entry.get("forced_feedback", false): continue
		if str(entry.get("reaction_actor_key", "")) != _mover and entry.get("tile") not in [_from, _to]: continue
		if FloatText.is_damage_entry(entry) and float(entry.get("alpha", 1.0)) > 0.0: return true
	return false

func _burst_stamps() -> Array:
	var active: Array = []
	for burst: Variant in _board.get("_burst_players"):
		var data: Dictionary = burst.get("_catalog").get("data", {})
		if data.is_empty(): continue
		var burst_id: int = burst.get_instance_id()
		if not _burst_rows.has(burst_id):
			var names: Dictionary
			for name: String in data["rows"]:
				names[int(data["rows"][name])] = name.trim_suffix("_front").trim_suffix("_rear").trim_suffix("_hit").trim_suffix("_floor")
			_burst_rows[burst_id] = names
		for stamp: Node2D in burst.get("_stamps"):
			if not is_instance_valid(stamp) or not stamp.is_visible_in_tree(): continue
			var sample: Vector3i = stamp.get("sample")
			var name: String = _burst_rows[burst_id].get(sample.y, "")
			active.append({"tile": tile_json(stamp.get("tile")), "kind": name, "cell": sample.x, "front": stamp.get("front")})
	return active

func _record_event(event: Dictionary, frame: int, presentation: bool) -> void:
	var seq: int = int(event.get("sequence", 0))
	if seq <= _seq: return
	if not _events.has(seq):
		_events[seq] = {"event": event, "observed": frame, "presented": -1}
	if presentation and _events[seq]["presented"] < 0:
		_events[seq]["presented"] = frame

func _is_collision(event: Dictionary) -> bool:
	return event.get("kind") == "force_collision" and event.get("actor_key") == _mover

func _collision() -> Dictionary:
	for observation: Dictionary in _events.values():
		if _is_collision(observation["event"]): return observation["event"]
	return {}

func _verify() -> String:
	if not done:
		var unit: Dictionary = Geometry.actor(_scene.get("_combat_state"), _mover)
		return "no completed movement | expected %s, committed %s | start=%d impact=%d rest=%d | events=%s" % [
			_to, unit.get("pos", "absent"), _start, _impact, _rest,
			_events.values().map(func(record: Dictionary) -> Array:
				var event: Dictionary = record["event"]
				return [event.get("kind"), event.get("tile"), event.get("blocker_kind")])]
	var shown: Dictionary = _board.get("presentation")
	if shown.get("biome_id") != _recipe["biome"] or shown.get("reduced_motion", false) != (_recipe["id"] == "reduced-wall"):
		return "wrong biome or motion setting"
	var collision: Dictionary = _collision()
	var stop_reason: String = _recipe["stop"]
	if stop_reason in ["wall", "enemy", "wooden_crate", "powder_keg"]:
		var blocker: Dictionary = collision.get("blockers", []).front() if not collision.get("blockers", []).is_empty() else {}
		if blocker.get("terrain_kind", blocker.get("kind", "")) != stop_reason: return "wrong Collision blocker: %s" % collision
		if int(collision.get("damage", 0)) <= 0: return "mover took no Collision damage"
		if stop_reason != "wall" and int(blocker.get("damage", 0)) <= 0: return "blocker took no Collision damage"
	elif not collision.is_empty(): return "unexpected mover Collision: %s" % collision
	for field: String in ["trap", "headwind", "chain_burst"]:
		if not _recipe.has(field): continue
		var event_kind: String = {"trap": "trap_triggered", "headwind": "battlefield_rule_fired", "chain_burst": "powder_keg_burst"}[field]
		if not _events.values().any(func(record: Dictionary) -> bool:
			var event: Dictionary = record["event"]
			return event.get("kind") == event_kind and (field != "trap" or event.get("element") == _recipe[field])):
			return "missing " + event_kind
	if _recipe.has("second_end"):
		var second: Dictionary = Geometry.actor(_scene.get("_combat_state"), "enemy_2")
		if _second < 0 or second.get("pos") != _recipe["second_end"]:
			return "the blocker did not complete the second displacement"
	if _recipe.has("surface"):
		var surface: String = _recipe["surface"]
		var kind: String = "status_applied" if surface == "ice" else "surface_damage"
		if not _events.values().any(func(record: Dictionary) -> bool:
			var event: Dictionary = record["event"]
			return event.get("kind") == kind and event.get("surface") == surface and event.get("trigger") == "entry" and event.get("actor_key") == _mover):
			return surface + " did not resolve on entry"
	if _recipe.has("intent") and _recipe["id"] != "enemy-walk-air-trap" and not _samples.any(func(sample: Dictionary) -> bool: return sample["intent"] == _recipe["intent"]):
		return "requested intent was never presented"
	if _recipe["kind"] in ["swap", "area pull"]:
		var kind: String = "swap" if _recipe["kind"] == "swap" else "force_area"
		if not _events.values().any(func(record: Dictionary) -> bool: return record["event"].get("kind") == kind):
			return "missing " + kind
	if _dry and _recipe.has("chain_burst") and _second < 0: return "no submitted keg Burst boundary"
	if _recipe["group"] == "large" and _board.call("_resolved_unit_footprint", _unit) != Vector2i(2, 2):
		return "mover is not 2x2"
	return ""

func _span(key: String) -> Variant:
	var observed: Array = []
	for sample: Dictionary in _samples:
		if sample[key]: observed.append(sample["frame"])
	return null if observed.is_empty() else [observed.front(), observed.back()]

func _impact_at(sample: Dictionary) -> bool:
	var tiles: Array = [tile_json(_from), tile_json(_to)]
	for field: String in ["prop", "trap_tile", "extra_tile"]:
		if _recipe.has(field): tiles.append(tile_json(_recipe[field]))
	for stamp: Dictionary in sample["bursts"]:
		if tiles.has(stamp["tile"]): return true
	return sample["trap_effect"] or sample["surface_effect"]

func _sounds() -> Variant:
	if not _has_audio_hook: return "not measured"
	var frame_by_process: Dictionary
	for sample: Dictionary in _samples: frame_by_process[sample["process_frame"]] = sample["frame"]
	var result: Array = []
	for sound: Dictionary in _sound:
		var tick: int = sound["process_frame"]
		# Native playback occurs before the draw in the same process tick.
		# Headless samples occur at process_frame, before callbacks for that tick.
		sound["frame"] = frame_by_process.get(tick + (1 if _dry else 0), null)
		result.append(sound)
	return result

func finish() -> Dictionary:
	if failure.is_empty(): failure = _verify()
	if not _comparison.is_empty():
		var comparison: Dictionary = {"case_id": _recipe["id"], "start_frame": _start, "impact_frame": _impact, "rest_frame": _rest,
			"mover": _mover, "events": _events.values(), "frames": _samples, "failure": failure}
		comparison["round1"] = _review.summarize(comparison, _recipe, _samples, true)
		return comparison
	if not failure.is_empty(): return {}
	var impact_fx: Array = []
	for sample: Dictionary in _samples:
		if _impact_at(sample): impact_fx.append(sample["frame"])
	var first: int = _start - Frames.PRE
	var last: int = _rest + Frames.POST
	if first < 0 or last >= _samples.size():
		failure = "incomplete strip window"
		return {}
	var images: Dictionary = _frames.finish(first, last, _impact, _dry)
	if images.is_empty():
		failure = _frames.failure
		return {}
	var collision: Dictionary = _collision()
	var row: Dictionary = {"case_id": _recipe["id"], "group": _recipe["group"], "source": _recipe["source"],
		"source_id": _recipe["source_id"], "reduced_motion": _recipe.get("reduced", false), "mover": _mover, "mover_type": _unit["type"],
		"biome": _recipe["biome"], "kind": _recipe["kind"], "requested_distance": _recipe["amount"],
		"distance": Paths.manhattan(_from, _to), "stop": _recipe["stop"], "from": tile_json(_from), "to": tile_json(_to),
		"from_world": vec_json(_from_world), "to_world": vec_json(_to_world), "rest_frame": _rest,
		"start_frame": _start, "impact_frame": _impact, "second_frame": null if _second < 0 else _second,
		"chain": _recipe.get("chain_burst", false) or (_recipe.has("second_end") and not _recipe.has("wave")), "collision": not collision.is_empty(),
		"feedback_basis": "headless submissions" if _dry else "post-draw submissions; visual review pending",
		"hit_flash": _span("hit_flash"), "damage_number": _span("damage_number"), "shake": _span("shake"),
		"impact_effect": null if impact_fx.is_empty() else [impact_fx.front(), impact_fx.back()],
		"sounds": _sounds(), "events": _events.values(), "frames": _samples}
	row.merge(images)
	var recipe: Dictionary = _recipe.duplicate(false)
	recipe["from"] = _from
	var step: Vector2 = _board.call("_tile_center", _to + _collision_direction) - Vector2(_board.call("_tile_center", _to))
	row["clock"] = Measure.slide(recipe, _samples, _mover, _from_world, _to_world, step, _start, _rest, collision, row["sounds"])
	row["round1"] = _review.summarize(row, _recipe, _samples, false)
	row["clock"]["issues"].append_array(row["round1"]["issues"])
	match _recipe.get("wave", ""):
		"parallel":
			# Both bodies can hold the centred start sample across a clock tick.
			# Compare the first position change to the first position change.
			row["clock"]["first_departure_frame"] = _departure
			var second_start: int = row["round1"]["alpha"].get("enemy_2", {}).get("first", -1)
			if _departure < 0 or _second != _departure or second_start != _start:
				row["clock"]["issues"].append("the two Vortex bodies did not start together")
		"blocker", "wake":
			var other_contact: int = -1
			for receipt: Dictionary in _events.values():
				if receipt["event"].get("kind") == "force_collision" and receipt["event"].get("actor_key") == "enemy_2":
					other_contact = receipt["presented"]
			row["clock"]["dependent_contact_frame"] = other_contact
			if other_contact < _rest:
				row["clock"]["issues"].append("the follower contacted the Vortex blocker before it rested")
			if _recipe["wave"] == "wake":
				row["clock"]["waypoint_frame"] = _waypoint_frame
				# The start sample is still centred at the departure tile.
				# The reveal exemption witnesses that sample even if a clock
				# hold delays the first position change by one extra draw.
				var wake_start: int = row["round1"]["alpha"].get("enemy_2", {}).get("first", -1)
				row["clock"]["waypoint_slide_start"] = wake_start
				if wake_start != _rest or absi(_waypoint_frame - wake_start - 8) > Measure.FRAME_TOLERANCE or absi(other_contact - _waypoint_frame - 10) > Measure.FRAME_TOLERANCE:
					row["clock"]["issues"].append("the wake and return slides missed their separate travel clocks")
		_:
			if _recipe.get("chain_burst", false) or _recipe.has("second_end"):
				var clock_contact: Variant = row["clock"]["contact_frame"]
				if clock_contact == null or _second < int(clock_contact) or _second > int(clock_contact) + Measure.FRAME_TOLERANCE:
					row["clock"]["issues"].append("second chain event is outside contact +0/+1")
	if _recipe.get("lethal", false):
		var death: int = _samples.find_custom(func(sample: Dictionary) -> bool: return sample["death_playback"])
		row["clock"]["death_frame"] = death
		if _samples[_start]["hp"] != 1 or _samples[_impact]["hp"] != 0 or death <= _impact:
			row["clock"]["issues"].append("lethal Collision did not split the source loss and defer death playback")
	for receipt: Dictionary in _events.values():
		var event: Dictionary = receipt["event"]
		if event.get("tile") != _to: continue
		var arrival: bool = (event.get("trigger") == "entry" and event.get("actor_key") == _mover) or event.get("kind") == "trap_triggered"
		if arrival and _recipe["id"] != "air-trap" and (int(receipt["presented"]) < _rest or int(receipt["presented"]) > _rest + Measure.FRAME_TOLERANCE):
			row["clock"]["issues"].append("%s was not presented at rest" % event.get("kind"))
	return row

static func tile_json(tile: Vector2i) -> Array:
	return [tile.x, tile.y]

static func vec_json(point: Vector2) -> Array:
	return [point.x, point.y]

static func write_json(path: String, contents: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(contents, "\t") + "\n")
	return true
