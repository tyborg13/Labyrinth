extends "res://tools/fel33/observation.gd"

const Sources = preload("res://scripts/board_occlusion_sources.gd")

var _busiest: Vector3i = Vector3i(-1, -1, -1)

func observe(scene: Node, key: String, output: String) -> Dictionary:
	var board: Control = scene.board_view
	var overlay: Node = board.get("_occlusion_silhouettes")
	if not is_instance_valid(overlay): return {}
	if overlay.coverage_dirty: overlay.sync_coverage()
	var result: Dictionary = super.observe(scene, key, output)
	var rims: Dictionary = _units(board, overlay)
	var outlines: Array = []
	var outline_context: Dictionary = {}
	var shown: Dictionary = board.presentation
	var preview_actors: Array = shown.get("focus_actor_keys", []).duplicate() if not shown.get("effect", {}).is_empty() else []
	if shown.get("effect", {}).has("actor_key"): preview_actors.append(str(shown["effect"]["actor_key"]))
	var sources: Array[Dictionary] = overlay.current_sources()
	var live_sources: Array[Dictionary]
	for source: Dictionary in sources:
		if source["kind"] not in ["unit", "attack_body"]: continue
		var key_name: String = source["key"]
		if (source["kind"] == "attack_body" or not source["eligible"] or Sources.is_action_pose(source)
				or shown.get("unit_world_positions", {}).has(key_name) or shown.get("unit_throw_ground_positions", {}).has(key_name)
				or shown.get("unit_footprint_world_positions", {}).has(key_name) or shown.get("unit_texture_origins", {}).has(key_name)
				or preview_actors.has(key_name)):
			live_sources.append(source)
	for source: Dictionary in sources:
		if not source.get("attack_active", false): continue
		var area: Rect2 = source["rect"]
		var tile_name: String = str(source["tile"])
		for item: Dictionary in live_sources:
			if area.intersects(item["rect"]):
				outline_context.get_or_add(tile_name, []).append(item["key"])
	for tile: Vector2i in _unit_layer(overlay).tiles:
		var entry: Dictionary = _unit_layer(overlay).tiles[tile]
		if not entry["on"]: continue
		var rows: Array = []
		for row: Dictionary in entry["rows"]:
			var source: Dictionary = row["source"]
			rows.append([source.get("key", source.get("prop_kind", "")), str(source["rect"]),
				row["paint"], row["moving"], source.get("mask_flip", false)])
			if (row["moving"] or source["kind"] == "attack_body"
					or source.get("data", {}).get("kind") in ["crag_outcrop", "dragon_spire"]
					or (source.get("prop_kind") == "door" and not shown.get("door_opening", {}).is_empty())):
				outline_context.get_or_add(str(tile), []).append(source.get("key", source.get("prop_kind", source["kind"])))
		outlines.append([str(tile), str(entry["paint"]), rows])
	outlines.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var bodies: int = overlay.current_sources().filter(func(source: Dictionary) -> bool: return source["kind"] == "unit").size()
	var active: int = rims.values().filter(func(row: Dictionary) -> bool: return row["on"] and row["cause"] != "").size()
	var busy := Vector3i(active, bodies, overlay._content_tiles.size())
	if key.contains("-player_turn-") and _busier(busy):
		_busiest = busy
		var fixture := FileAccess.open(output.path_join("timing.bin"), FileAccess.WRITE)
		var marker := FileAccess.open(output.path_join("timing.json"), FileAccess.WRITE)
		if fixture == null or marker == null: return {}
		fixture.store_var({"key": key, "state": board.combat_state, "presentation": board.presentation,
			"exit_tiles": board.exit_tiles, "exit_icons": board.exit_icon_ids, "moves": board.move_tiles,
			"attacks": board.attack_tiles, "selected": board.selected_tile})
		marker.store_string(JSON.stringify({"key": key, "busy": [busy.x, busy.y, busy.z]}))
	result.merge({"rims": rims, "outlines": outlines, "outline_context": outline_context})
	return result


func _busier(busy: Vector3i) -> bool:
	if busy.x != _busiest.x: return busy.x > _busiest.x
	if busy.y != _busiest.y: return busy.y > _busiest.y
	return busy.z > _busiest.z


func _units(board: Control, overlay: Node) -> Dictionary:
	var sources: Array[Dictionary] = overlay.current_sources()
	var result: Dictionary = {}
	for index: int in sources.size():
		var target: Dictionary = sources[index]
		if target["kind"] != "unit" or not target["eligible"] or target["mask"].is_empty(): continue
		var key: String = target["key"]
		var entry: Dictionary = overlay.entries.get(key, {})
		var later: Array[Dictionary]
		for front_index: int in range(sources.size() - 1, index, -1):
			var front: Dictionary = sources[front_index]
			if Alpha.blocks(target, front) and (target["rect"] as Rect2).intersects(front["rect"]) and not front["mask"].is_empty():
				later.append(front)
		if later.is_empty() and entry.is_empty(): continue
		result[key] = _unit_witness(board, target, later, entry, overlay.UNIT_ON)
	return result


func _unit_witness(board: Control, target: Dictionary, later: Array[Dictionary], entry: Dictionary,
		threshold: float) -> Dictionary:
	var source_rect: Rect2 = target["rect"]
	var counts := {"prop": 0, "unit": 0, "dragon": 0}
	var bindings: int = 0
	if not entry.is_empty():
		var rows: PackedFloat32Array = entry.get("body_binding", PackedFloat32Array())
		var material: ShaderMaterial = entry["sprite"].material
		var submitted: Variant = material.get_shader_parameter("body_count")
		if submitted != null and material.get_shader_parameter("body_rows") != null:
			bindings = mini(int(submitted), int(rows.size() / 12.0))
	var on: bool = entry.get("on", false)
	var prop_rows: Array = entry.get("fill_blockers", [])
	var prop_projection: Array = []
	for row: Dictionary in prop_rows:
		prop_projection.append([str(row["rect"]), row["category"], str(row["tile"]), row["min_alpha"]])
	var has_prop: bool = false
	var points: PackedVector2Array = target["mask"]["points"]
	for uv: Vector2 in points:
		if target.get("mask_flip", false): uv.x = 1.0 - uv.x
		var point: Vector2 = source_rect.position + uv * source_rect.size
		for front: Dictionary in later:
			if not Alpha.opaque_at(front, point): continue
			var cause: String = _cause(front)
			counts[cause] += 1
			if cause == "prop": has_prop = true
			break
	var total: int = counts["unit"] + counts["dragon"] + counts["prop"]
	var coverage: float = float(total) / maxf(1.0, points.size())
	var body: int = counts["unit"] + counts["dragon"]
	var cause: String = ""
	if coverage >= threshold:
		if body == 0: cause = "prop"
		elif counts["prop"] > 0: cause = "mixed"
		elif counts["dragon"] >= counts["unit"]: cause = "dragon"
		else: cause = "unit"
	var bound: Rect2 = source_rect
	if not entry.is_empty() and entry.has("pose_signature"): bound = bound.merge(entry["pose_signature"][1])
	var rect: Rect2 = board.get_global_transform_with_canvas() * bound
	return {"key": target["key"], "cause": cause, "on": on,
		"coverage": coverage, "body": body, "prop": has_prop,
		"bindings": bindings, "gate_coverage": entry.get("coverage", 0.0), "alpha": entry.get("alpha", 0.0),
		"rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
		"prop_projection": prop_projection}


func _selected_geometry(scene: Node, expected: Array, pixel_census: bool = false) -> Dictionary:
	var board: Control = scene.board_view
	var overlay: Node = board.get("_occlusion_silhouettes")
	var units: Dictionary = _units(board, overlay)
	var crops: Array = []
	var missing: Array = []
	var invalid: Array = []
	var branch: bool = OS.get_environment("FEL31_SIDE") == "branch"
	for key: String in expected:
		var row: Dictionary = units.get(key, {})
		if row.is_empty() or row["cause"] not in ["unit", "dragon", "mixed"]:
			missing.append(key)
			continue
		var faded: bool = row["alpha"] <= 0.0 if pixel_census else row["alpha"] < 1.0
		if branch and (not row["on"] or row["bindings"] == 0 or faded): invalid.append(row)
		crops.append(row)
	return {"crops": crops, "missing": missing, "invalid": invalid}


func _cause(source: Dictionary) -> String:
	if source["kind"] != "unit": return "prop"
	return "dragon" if source["data"].get("footprint", Vector2i.ONE) == Vector2i(2, 2) else "unit"


func native_geometry(scene: Node, selected: Dictionary, filename: String) -> bool:
	var geometry: Dictionary = _selected_geometry(scene, selected["expected_units"], selected.get("pixel_census", false))
	if not geometry["missing"].is_empty() or not geometry["invalid"].is_empty():
		push_error("FEL35 expected hidden unit missing: %s" % str(geometry))
		return false
	if DisplayServer.get_name() != "headless" and OS.get_environment("FEL31_SIDE") == "branch":
		if not _verify_native_ink(scene, geometry["crops"], selected["key"], filename): return false
	var file := FileAccess.open(filename + ".json", FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(geometry["crops"]))
	return true


func _verify_native_ink(scene: Node, crops: Array, moment: String, filename: String) -> bool:
	var tree: SceneTree = scene.get_tree()
	var viewport: Viewport = scene.get_viewport()
	var overlay: Node = scene.board_view.get_node("OcclusionSilhouettes")
	var was_paused: bool = tree.paused
	var was_blocked: bool = RenderingServer.is_blocking_signals()
	tree.paused = true
	RenderingServer.set_block_signals(true)
	var with_ink: Image = _native_identity._read(viewport)
	var readback_ok: bool = with_ink != null
	var blockers: Dictionary = {}
	for row: Dictionary in crops:
		if not readback_ok: break
		var key: String = row["key"]
		var fill: ShaderMaterial = overlay.entries[key]["sprite"].material
		var count: int = fill.get_shader_parameter("body_count")
		fill.set_shader_parameter("body_count", 0)
		var without_body: Image = _native_identity._read(viewport)
		fill.set_shader_parameter("body_count", count)
		if without_body == null:
			readback_ok = false
			break
		var bounds: Array = row["rect"]
		var top := Vector2(bounds[0], bounds[1])
		var bottom: Vector2 = top + Vector2(bounds[2], bounds[3])
		var crop := Rect2i(Vector2i(top.floor()), Vector2i(bottom.ceil() - top.floor()))
		crop = crop.intersection(Rect2i(Vector2i.ZERO, with_ink.get_size()))
		var pixels: int = _checker_delta(with_ink, without_body, crop)
		var prop_count: int = fill.get_shader_parameter("fill_count")
		var controls: Dictionary = {"body-disabled": without_body}
		row["checker_evidence"] = "body_delta"
		if pixels == 0 and prop_count > 0 and crop.has_area():
			# The shader combines blocker opacity with max(). A prop can
			# already supply every body checker pixel in the natural frame.
			fill.set_shader_parameter("fill_count", 0)
			var body_only: Image = _native_identity._read(viewport)
			fill.set_shader_parameter("body_count", 0)
			var neither: Image = _native_identity._read(viewport)
			fill.set_shader_parameter("body_count", count)
			fill.set_shader_parameter("fill_count", prop_count)
			if body_only == null or neither == null:
				readback_ok = false
				break
			# Count only body-supported pixels with visible checker ink in
			# the unchanged frame. An isolated checker alone cannot pass.
			pixels = _checker_delta(with_ink, neither, crop, body_only)
			row["checker_evidence"] = "shared_fill"
			if pixels > 0:
				print("FEL35 SHARED_CHECKER key=%s actor=%s pixels=%d" % [moment, key, pixels])
			controls.merge({"body-only": body_only, "no-checker": neither})
		row["checker_pixels"] = pixels
		if pixels == 0:
			controls["enabled"] = with_ink
			blockers[key] = controls
	var restored: Image = _native_identity._read(viewport)
	RenderingServer.set_block_signals(was_blocked)
	tree.paused = was_paused
	if not readback_ok or restored == null or with_ink.get_data() != restored.get_data():
		push_error("FEL35 checker readback or restoration failed at " + moment)
		return false
	for actor: String in blockers:
		var prefix: String = filename.get_basename() + "-checker-" + actor + "-"
		var blocked_frames: Dictionary = blockers[actor]
		for label: String in blocked_frames:
			var image: Image = blocked_frames[label]
			if image.save_png(prefix + label + ".png") != OK:
				push_error("FEL35 could not save checker witness " + prefix + label + ".png")
				return false
		# Keep the selected frame and its zero in the census. The final gate
		# rejects any zero after the full roster has been captured.
		print("BLOCKER_checker %s actor=%s frame=%senabled.png" % [moment, actor, prefix])
	return true


static func _checker_delta(enabled: Image, disabled: Image, crop: Rect2i, body_only: Image = null) -> int:
	if not crop.has_area(): return 0
	var a: PackedByteArray = enabled.get_region(crop).get_data()
	var b: PackedByteArray = disabled.get_region(crop).get_data()
	var support: PackedByteArray = body_only.get_region(crop).get_data() if body_only != null else a
	var pixels: int = 0
	for offset: int in range(0, a.size(), 4):
		if _pixel_differs(a, b, offset) and _pixel_differs(support, b, offset):
			pixels += 1
	return pixels


static func _pixel_differs(a: PackedByteArray, b: PackedByteArray, offset: int) -> bool:
	return (a[offset] != b[offset] or a[offset + 1] != b[offset + 1]
		or a[offset + 2] != b[offset + 2] or a[offset + 3] != b[offset + 3])
