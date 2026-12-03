extends RefCounted
## Measure board submissions and displayed anchors. Timing thresholds are proof-only.
const FPS := 60
const TILE_TOLERANCE_PX := 0.2
const HUD_TOLERANCE_PX := 2.0
const FRAME_TOLERANCE := 1
const BUMP_TOLERANCE_TILE := 0.015
const HUD_FIELDS := ["health", "block", "intent", "callout", "status"]

static func slide(case: Dictionary, samples: Array[Dictionary], mover: String, from: Vector2, to: Vector2,
		step: Vector2, start: int, rest: int, collision: Dictionary, sounds: Array) -> Dictionary:
	var collision_frame: Variant = null
	var travel_end: int = -1
	var peak: float = 0.0
	var first_feedback: Variant = null
	var first_number: Variant = null
	var first_flash: Variant = null
	var first_kick: Variant = null
	var render_calls: int = 0
	var extra_render_calls: int = 0
	var last: int = mini(samples.size() - 1, rest + (1 + FRAME_TOLERANCE if case.get("reduced", false) else 0))
	for index: int in range(start, last + 1):
		var sample: Dictionary = samples[index]
		if sample["world"].is_empty(): continue
		var position := Vector2(float(sample["world"][0]), float(sample["world"][1]))
		var bump: float = (position - to).dot(step) / step.length_squared() if step != Vector2.ZERO else 0.0
		if travel_end < 0 and (position.is_equal_approx(to) or bump > 0.0):
			travel_end = index
		if bump > peak:
			peak = bump
			collision_frame = index
		if first_feedback == null and sample["collision_event"]: first_feedback = index
		if first_flash == null and sample["collision_flash"]: first_flash = index
		if first_number == null and sample["collision_number"]: first_number = index
		if first_kick == null and sample["collision_camera_kick"]: first_kick = index
		render_calls = maxi(render_calls, int(sample["forced_render_calls"]))
		extra_render_calls = maxi(extra_render_calls, int(sample["forced_extra_render_calls"]))
	var sound_start: Variant = _cue(sounds, "push.slide")
	var collision_sound: Variant = _cue(sounds, "push.collision")
	var blink_sound: Variant = _cue(sounds, "move.blink")
	var drift: Dictionary
	for field: String in HUD_FIELDS:
		drift[field] = _drift(samples, start, rest, field)
	var distance: int = absi(case["end"].x - case["from"].x) + absi(case["end"].y - case["from"].y)
	var expected: int = mini(20, 5 + 3 * distance) if distance > 0 else 0
	var travel: int = travel_end - start if travel_end >= 0 else rest - start
	var issues: Array[String]
	if case["kind"] == "swap":
		if blink_sound == null or not samples.any(func(sample: Dictionary) -> bool: return sample["blink_exchange"]):
			issues.append("Swap did not submit an exchange Blink and its cue")
	elif case.get("reduced", false):
		if start != rest or peak > 0.0 or sound_start != null or samples.any(func(sample: Dictionary) -> bool: return sample["shake"]):
			issues.append("reduced motion must relocate in one frame without bump or slide cue")
		# The headless observer may see beat zero twice. Require the source
		# number at beat zero and the Collision on the very next authored beat.
		if (first_feedback == null or first_feedback <= start or first_feedback != collision_sound
				or first_number != first_feedback or not samples[start]["damage_number"]
				or samples[start]["collision_number"] or samples[start]["round1"]["forced_frame"] != 0
				or samples[int(first_feedback)]["round1"]["forced_frame"] != 1):
			issues.append("reduced Collision must follow relocation")
	elif case["id"] != "gust":
		if absi(travel - expected) > FRAME_TOLERANCE: issues.append("travel expected %d, observed %d" % [expected, travel])
		if sound_start == null or absi(int(sound_start) - start) > FRAME_TOLERANCE: issues.append("push.slide is outside start ±1 frame")
		if not collision.is_empty():
			if collision_frame == null or absf(peak - 0.25) > BUMP_TOLERANCE_TILE:
				issues.append("did not observe the quarter-tile contact peak")
			else:
				for onset: Variant in [first_feedback, first_number, first_flash, collision_sound, first_kick]:
					if onset == null or int(onset) not in [int(collision_frame), int(collision_frame) + 1]:
						issues.append("Collision event, flash, damage, cue and camera onsets must match contact")
						break
				if abs(int(collision_frame) - start - expected - 2) > FRAME_TOLERANCE:
					issues.append("the Collision peak is outside the two-frame bump")
				if abs(rest - int(collision_frame) - 5) > FRAME_TOLERANCE:
					issues.append("the Collision return is outside five frames")
				if samples[start]["hp"] <= samples[int(first_feedback) if first_feedback != null else int(collision_frame)]["hp"]:
					issues.append("mover health did not fall separately at Collision")
	if case["kind"] != "swap" and not case.get("reduced", false):
		for field: String in drift:
			if float(drift[field]) > HUD_TOLERANCE_PX: issues.append("%s HUD drifts %.2f px" % [field, drift[field]])
	return {"mover": mover, "travel_frames": travel, "expected_travel_frames": expected, "contact_frame": collision_frame,
		"bump_tiles": peak, "collision_feedback_frame": first_feedback, "collision_number_frame": first_number,
		"collision_flash_frame": first_flash, "collision_cue_frame": collision_sound, "collision_camera_frame": first_kick,
		"slide_cue_frame": sound_start, "blink_cue_frame": blink_sound, "hud_offset_change_px": drift,
		"slide_render_calls": render_calls, "extra_render_calls": extra_render_calls, "issues": issues}

static func _cue(rows: Array, id: String) -> Variant:
	for row: Dictionary in rows:
		if row["cue"] == id and row["result"] == "played": return row["frame"]
	return null

static func _drift(samples: Array[Dictionary], start: int, rest: int, field: String) -> float:
	var anchors: Dictionary
	var maximum: float = 0.0
	for index: int in range(start, rest + 1):
		var geometry: Dictionary = samples[index]["geometry"]
		if not geometry.has("center"): continue
		var center := Vector2(float(geometry["center"][0]), float(geometry["center"][1]))
		var rects: Array = geometry.get(field, [])
		for item: int in rects.size():
			var rect: Array = rects[item]
			var offset := Vector2(float(rect[0]), float(rect[1])) - center
			if not anchors.has(item): anchors[item] = offset
			maximum = maxf(maximum, offset.distance_to(anchors[item]))
	return maximum
