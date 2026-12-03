extends RefCounted
## Frame witnesses for the first review, including the matched legacy runs.
const Surface = preload("res://scripts/board_surface_rules.gd")
const Measure = preload("res://tools/fel78/measure.gd")
const POST_REST_ALPHA_FRAMES := 30
const CROWDED_CASE := "crowded-push"
const DEPTH_CASES := ["push-wall", "millstone-wall", "large-2x2", "reduced-wall"]
const OPAQUE_ALPHA := 0.99999

var _movers: Dictionary
var _hud_calls: int
var _hud_usec: int

func sample(board: Control, state: Dictionary, shown: Dictionary, recipe: Dictionary, locked: bool, frame: int, slide_frame: int) -> Dictionary:
	var reveal: Node = board.get("_occlusion_reveal")
	var exempt: Dictionary = reveal.get("_displaced_units") if "_displaced_units" in reveal else {}
	for key: String in exempt:
		if not _movers.has(key): _movers[key] = frame
	var mover: String = recipe.get("mover", "enemy_1")
	var alphas: Dictionary = {mover: reveal.unit_alpha(mover)}
	for key: String in _movers: alphas[key] = reveal.unit_alpha(key)
	var callouts: Array[String]
	for entry: Dictionary in board.get("_hud_layout_entries_cache"):
		var key: String = entry["actor_key"]
		if not entry.get("layout", {}).get("line_rects", []).is_empty() and not board.get("_closed_enemy_move_text_keys").has(key):
			callouts.append(key)
	var hud: Dictionary
	if recipe["id"] == CROWDED_CASE:
		var timing: Dictionary = board.submission_performance_instrumentation_snapshot().get("hud_layout", {})
		var calls: int = timing.get("count", 0)
		var total: int = timing.get("total_usec", 0)
		hud = {"calls": calls - _hud_calls, "usec": total - _hud_usec}
		_hud_calls = calls
		_hud_usec = total
	var terrain: Dictionary
	var bystanders: Dictionary
	if recipe.has("props"):
		for tile: Vector2i in recipe["props"]: terrain[Surface.tile_key(tile)] = 0
		for piece: Dictionary in state.get("terrain", []):
			var key: String = Surface.tile_key(piece["pos"])
			if terrain.has(key): terrain[key] = int(piece["hp"])
		for actor: Dictionary in state.get("enemies", []):
			var key: String = "enemy_%d" % actor["id"]
			if key != mover: bystanders[key] = actor["hp"]
	return {"occlusion_alpha": alphas, "intent_callouts": callouts, "input_locked": locked, "hud_build": hud,
		"terrain_hp": terrain, "bystander_hp": bystanders,
		"terrain_destruction": shown.get("terrain_destruction_units", []).map(func(piece: Dictionary) -> Variant: return piece.get("key")),
		"rubble": recipe["id"] == "millstone-wall" and Surface.has_rubble(state, recipe["end"]),
		"forced_frame": slide_frame, "forced_active": shown.get("forced_slide_actors", []),
		"forced_resting": shown.get("forced_resting_actors", []),
		"depth": _sample_depth(board, shown, recipe, mover) if recipe["id"] in DEPTH_CASES else {}}

static func _sample_depth(board: Control, shown: Dictionary, recipe: Dictionary, key: String) -> Dictionary:
	var outlines: Node = board.get("_occlusion_silhouettes")
	var body: Control = outlines.team.bodies.get(key)
	if not is_instance_valid(body): return {}
	var unit: Dictionary = body.get("_unit_outline_actor")
	var origin: Vector2i = unit.get("pos", Vector2i(-1, -1))
	var layer: Control = body.get_parent()
	var tile: Vector2i = layer.get("_render_layer_tile")
	var standing_tile: Vector2i = board.draw_tile_for_unit_origin(unit, recipe["end"])
	var sources: Array = outlines.latest_sources
	var source_index: int = sources.find_custom(func(source: Dictionary) -> bool: return source.get("key") == key)
	var prop_index: int = sources.find_custom(func(source: Dictionary) -> bool:
		return source.get("tile") == recipe["wall"] and source.get("prop_kind") in ["pillar", "wall"])
	var rim: Dictionary = outlines.entries.get(key, {})
	var center: Vector2 = board._unit_center(unit)
	var paint_center: Vector2 = body._unit_center(unit)
	var body_order: Vector3i = outlines.body_order(key)
	var prop_layer: Control = board.get("_scene_render_layers_by_tile").get(recipe["wall"])
	return {"origin": [origin.x, origin.y], "host": [tile.x, tile.y], "standing_host": [standing_tile.x, standing_tile.y],
		"body_order": [body_order.x, body_order.y, body_order.z],
		"prop_layer": prop_layer.get_index() if is_instance_valid(prop_layer) else -1,
		"source_index": source_index, "prop_index": prop_index,
		"xray_on": rim.get("on", false), "xray_alpha": outlines.xray_opacity(key),
		"coverage": rim.get("coverage", 0.0), "reveal_alpha": board.get("_occlusion_reveal").prop_alpha("pillar", recipe["wall"]),
		"body_center": [center.x, center.y], "paint_center": [paint_center.x, paint_center.y],
		"world_override": shown.get("unit_world_positions", {}).has(key),
		"draw_override": shown.get("unit_draw_tiles", {}).has(key)}

func summarize(row: Dictionary, recipe: Dictionary, samples: Array[Dictionary], before: bool) -> Dictionary:
	var start: int = row["start_frame"]
	var rest: int = row["rest_frame"]
	var impact: int = row["impact_frame"]
	var mover: String = row["mover"]
	var id: String = recipe["id"]
	var report: Dictionary = {"alpha": {}, "issues": []}
	var issues: Array = report["issues"]
	if start >= 0 and rest >= start:
		var actors: Dictionary = {mover: start}
		actors.merge(_movers)
		for key: String in actors:
			var first: int = actors[key]
			if not before and key == mover: first = mini(first, start)
			var actor_rest: int = rest
			for index: int in range(first, samples.size()):
				if samples[index]["round1"]["forced_resting"].has(key):
					actor_rest = index
					break
			var values: Array[float]
			for index: int in range(first, mini(samples.size(), actor_rest + POST_REST_ALPHA_FRAMES + 1)):
				values.append(samples[index]["round1"]["occlusion_alpha"].get(key, 1.0))
			var recovery: Dictionary = alpha_recovery(values)
			report["alpha"][key] = {"first": first, "rest": actor_rest, "values": values, "recovery": recovery}
			if before: continue
			if recovery["dipped"]: issues.append("%s occlusion alpha dipped during displacement" % key)
			elif not recovery["complete"]: issues.append("%s occlusion alpha did not recover within the advancing-frame budget" % key)
	if id in DEPTH_CASES and rest >= 0:
		report["depth"] = {"rest": samples[rest]["round1"]["depth"], "last": samples.back()["round1"]["depth"],
			"last_frame": samples.back()["frame"]}
		if not before: _check_wall_depth(samples, mini(impact, rest), rest, issues)
	if id == CROWDED_CASE and start >= 0 and rest >= start:
		var frames: Array = []
		for index: int in range(start, rest + 1):
			frames.append(samples[index]["round1"]["hud_build"])
		report["hud_build"] = frames
	if id == "lethal-wall":
		var calls: Dictionary
		var new_during_playback: Array[int]
		var allowed: Array = []
		for sample: Dictionary in samples:
			var seen: Dictionary = sample["round1"]
			var visible: Array = seen["intent_callouts"]
			if not visible.is_empty(): calls[str(sample["frame"])] = visible
			if not seen["input_locked"]: allowed = visible
			elif visible.any(func(key: String) -> bool: return not allowed.has(key)):
				new_during_playback.append(sample["frame"])
		report["intent_callout_frames"] = calls
		report["new_intent_callout_frames"] = new_during_playback
		if not before and not new_during_playback.is_empty(): issues.append("a new intent callout opened during lethal Collision playback")
	if start < 0 or impact < 0: return report
	match id:
		"enemy-walk-air-trap":
			var trigger: int = event_frame(row, "trap_triggered")
			report["trap_frame"] = trigger
			if not before and trigger != start: issues.append("Air wake missed the enemy's trap landing frame")
		"yoke-blocked-3":
			var contacts: Dictionary
			var starts: Dictionary
			for record: Dictionary in row["events"]:
				var event: Dictionary = record["event"]
				if event.get("kind") == "force_collision":
					contacts[event["actor_key"]] = record["presented"]
			for key: String in _movers: starts[key] = _movers[key]
			report["contacts"] = contacts
			report["starts"] = starts
			if not before:
				for index: int in range(1, 3):
					if starts.get("enemy_%d" % (index + 1), -1) != contacts.get("enemy_%d" % index, -2):
						issues.append("blocked Yoke did not start its next bump on the preceding contact")
		"keg-chain-crate":
			var blasts: Array[int]
			var centers: Array[int]
			for record: Dictionary in row["events"]:
				var event: Dictionary = record["event"]
				if event.get("kind") != "powder_keg_burst": continue
				blasts.append(record["presented"])
				var tile: Vector2i = event["tile"]
				centers.append(samples.find_custom(func(sample: Dictionary) -> bool:
					return sample["bursts"].any(func(stamp: Dictionary) -> bool:
						return stamp["kind"] == "impact" and stamp["tile"] == [tile.x, tile.y])))
			var first_loss: int = -1
			var source_terrain: Dictionary = samples[maxi(0, start - 1)]["round1"]["terrain_hp"]
			var bystanders: Dictionary = samples[maxi(0, start - 1)]["round1"]["bystander_hp"]
			var bystander_loss: int = samples.find_custom(func(sample: Dictionary) -> bool:
				return sample["round1"]["bystander_hp"] != bystanders)
			var destruction: int = samples.find_custom(func(sample: Dictionary) -> bool:
				return not sample["round1"]["terrain_destruction"].is_empty())
			for sample: Dictionary in samples:
				if sample["round1"]["terrain_hp"] != source_terrain:
					first_loss = sample["frame"]
					break
			report["blast_frames"] = blasts
			report["blast_center_frames"] = centers
			report["first_terrain_loss"] = first_loss
			report["first_destruction_frame"] = destruction
			report["bystander_loss_frame"] = bystander_loss
			if not before and (blasts.size() != 2 or blasts[0] != impact or first_loss != impact):
				issues.append("Keg chain terrain damage and first blast must wait for contact")
			if not before and (centers.size() != 2 or centers[0] != impact or centers[1] <= centers[0]):
				issues.append("Keg chain did not retain the delayed stamp on the second center")
			if not before and ((destruction >= 0 and destruction < impact) or bystander_loss < impact):
				issues.append("Keg chain changed a bystander or played destruction before contact")
		"millstone-wall":
			var rubble: int = samples.find_custom(func(sample: Dictionary) -> bool: return sample["round1"]["rubble"])
			report["rubble_frame"] = rubble
			if not before and rubble != impact: issues.append("Millstone Rubble must appear at contact")
	return report

static func event_frame(row: Dictionary, kind: String) -> int:
	for record: Dictionary in row["events"]:
		if record["event"].get("kind") == kind: return record["presented"]
	return -1

static func _check_wall_depth(samples: Array[Dictionary], contact: int, rest: int, issues: Array) -> void:
	var standing: Dictionary = samples.back()["round1"]["depth"]
	if standing.is_empty():
		issues.append("wall case never supplied a final body registration")
		return
	for index: int in range(contact, samples.size()):
		var depth: Dictionary = samples[index]["round1"]["depth"]
		if depth.is_empty() or depth["host"] != standing["standing_host"] or depth["body_order"] != standing["body_order"]:
			issues.append("wall case body left its standing draw slot on frame %d" % index)
			return
		if index >= rest and (depth["world_override"] or depth["draw_override"] or depth["xray_on"] or depth["xray_alpha"] > 0.0):
			issues.append("wall case retained a bump override or x-ray at rest on frame %d" % index)
			return

static func alpha_recovery(values: Array[float]) -> Dictionary:
	var advances: int = 0
	var dipped: bool = false
	for index: int in range(1, values.size()):
		if values[index] < values[index - 1]: dipped = true
		elif values[index] > values[index - 1]: advances += 1
	var fade_out: float = preload("res://scripts/board_occlusion_reveal.gd").FADE_OUT
	var limit: int = ceili(fade_out * 60.0) + Measure.FRAME_TOLERANCE
	return {"advances": advances, "dipped": dipped,
		"complete": not values.is_empty() and values.back() >= OPAQUE_ALPHA and advances <= limit}

