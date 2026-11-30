extends "res://tools/fel31/observation.gd"

var _max_unit_windows: int = -1

func _unit_layer(overlay: Node) -> Node:
	return overlay.board.get_node_or_null("UnitAttackShowThrough")

func _unit_attacks(board: Control, overlay: Node, settled_projection: bool = false) -> Dictionary:
	var sources: Array[Dictionary] = overlay.current_sources()
	var blockers: Array[Dictionary]
	var shown: Dictionary = board.presentation
	for source: Dictionary in sources:
		if source["mask"].is_empty(): continue
		if source["kind"] in ["prop", "attack_prop", "terrain"]:
			blockers.append({"source": source, "cause": ""})
			continue
		if source["kind"] != "unit" or not source["eligible"]: continue
		var key: String = source["key"]
		var data: Dictionary = source["data"]
		if shown.get("unit_world_positions", {}).has(key) or shown.get("unit_throw_ground_positions", {}).has(key): continue
		if str(source["mask_pose"]).get_slice(":", 2) not in ["idle", "rest"]: continue
		if not shown.get("effect", {}).is_empty() and (key == shown["effect"].get("actor_key", "") or key in shown.get("focus_actor_keys", [])): continue
		var cause: String = "dragon" if data.get("footprint", Vector2i.ONE) == Vector2i(2, 2) else "unit"
		blockers.append({"source": source, "cause": cause})
	blockers.reverse()
	var layer: Node = _unit_layer(overlay)
	var results: Dictionary = {}
	var lob: Dictionary = board.LobView.floor_marks(board)
	var grid: Array = board.combat_state.get("grid", [])
	for source: Dictionary in sources:
		var tile: Vector2i = source["tile"]
		if not source.get("attack_active", false) or not board.PathUtils.is_passable(grid, tile): continue
		var rect: Rect2 = source["rect"]
		var nearby: Array[Dictionary]
		var has_body: bool = false
		for item: Dictionary in blockers:
			var body: Dictionary = item["source"]
			if not rect.intersects(body["rect"]): continue
			nearby.append(item)
			has_body = has_body or (not item["cause"].is_empty() and body["tile"] != tile)
		var entry: Dictionary = layer.tiles.get(tile, {}) if is_instance_valid(layer) else {}
		var paint: Dictionary = Layers.threat_paint(board, tile, {"lob_marks": lob})
		var checker: Dictionary = _outline_witness(entry, paint, settled_projection)
		var counts: Dictionary = _coverage_by_cause(source, nearby, checker.get("actors", {})) if has_body else {}
		var bounds: Rect2 = board.get_global_transform_with_canvas() * rect
		results[tile] = {"tile": [tile.x, tile.y], "unit": counts.get("unit", 0.0), "dragon": counts.get("dragon", 0.0),
			"unit_remaining": counts.get("unit_remaining", 0.0), "dragon_remaining": counts.get("dragon_remaining", 0.0),
			"unit_ink": checker.get("unit", 0), "dragon_ink": checker.get("dragon", 0),
			"rect": [bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y]}
	return results

func _coverage_by_cause(target: Dictionary, blockers: Array[Dictionary], restored: Dictionary) -> Dictionary:
	var hits := {"unit": 0, "dragon": 0, "unit_remaining": 0, "dragon_remaining": 0}
	var rect: Rect2 = target["rect"]
	var points: PackedVector2Array = target["mask"]["points"]
	for uv: Vector2 in points:
		var point: Vector2 = rect.position + uv * rect.size
		for blocker: Dictionary in blockers:
			var source: Dictionary = blocker["source"]
			if not Alpha.opaque_at(source, point): continue
			var cause: String = blocker["cause"]
			if not cause.is_empty() and source["tile"] != target["tile"]:
				hits[cause] += 1
				if not restored.has(source["key"]): hits[cause + "_remaining"] += 1
			break
	for cause: String in hits:
		hits[cause] = float(hits[cause]) / float(points.size())
	return hits

func _outline_witness(entry: Dictionary, paint: Dictionary, settled_projection: bool) -> Dictionary:
	if entry.is_empty() or not entry["on"]: return {}
	if entry["canvas"].paint != paint or paint.is_empty() or not entry.has("grid"): return {}
	var canvas: Node = entry["canvas"]
	if not settled_projection and not canvas.is_visible_in_tree(): return {}
	if canvas.material.get_shader_parameter("body_rows") == null: return {}
	var grid: Vector4 = entry["grid"]
	var result := {"unit": 0, "dragon": 0, "actors": {}}
	var outline: PackedVector2Array = paint["inner"]
	for edge: int in outline.size():
		var a: Vector2 = outline[edge]
		var b: Vector2 = outline[(edge + 1) % outline.size()]
		var samples: int = ceili(a.distance_to(b))
		for sample: int in samples:
			var point: Vector2 = a.lerp(b, (float(sample) + 0.5) / float(samples))
			var cell: Vector2 = ((point - Vector2(grid.x, grid.y)) / Vector2(grid.z, grid.w)).floor()
			if posmod(int(cell.x + cell.y), 2) != 0: continue
			for row: Dictionary in entry["rows"]:
				var body: Dictionary = row["source"]
				if row["moving"] or not Alpha.opaque_at(body, point): continue
				if row["paint"] and (settled_projection or entry["strengths"].get(body["key"], 0.0) > 0.0):
					var cause: String = "dragon" if body["data"].get("footprint", Vector2i.ONE) == Vector2i(2, 2) else "unit"
					result[cause] += 1
					result["actors"][body["key"]] = true
				break
	return result

func observe(scene: Node, key: String, output: String) -> Dictionary:
	var board: Control = scene.board_view
	var overlay: Node = board.get("_occlusion_silhouettes")
	if not is_instance_valid(overlay): return {}
	if overlay.coverage_dirty: overlay.sync_coverage()
	var result: Dictionary = _attacks(board, overlay)
	var layer: Node = _unit_layer(overlay)
	var windows: int = 0
	if is_instance_valid(layer):
		for entry: Dictionary in layer.tiles.values():
			if entry["on"]: windows += 1
		if key.contains("-player_turn-") and windows > _max_unit_windows:
			_max_unit_windows = windows
			var file := FileAccess.open(output.path_join("max-unit-windows.bin"), FileAccess.WRITE)
			if file == null: return {}
			file.store_var({"key": key, "windows": windows, "state": board.combat_state,
				"presentation": board.presentation, "exit_tiles": board.exit_tiles,
				"exit_icons": board.exit_icon_ids, "moves": board.move_tiles,
				"attacks": board.attack_tiles, "selected": board.selected_tile})
			var marker := FileAccess.open(output.path_join("max-unit-windows.json"), FileAccess.WRITE)
			if marker == null: return {}
			marker.store_string(JSON.stringify({"key": key, "windows": windows}))
	result["unit_windows"] = windows
	result["visible_unit_windows"] = 0
	if is_instance_valid(layer):
		for entry: Dictionary in layer.tiles.values():
			if entry["canvas"].is_visible_in_tree(): result["visible_unit_windows"] += 1
	result["unit_attacks"] = _unit_attacks(board, overlay, true).values()
	result["content_inputs"] = _content_inputs(overlay)
	result["content_digest"] = str(result["content_inputs"]).sha256_text()
	return result

func _selected_geometry(scene: Node, expected: Array) -> Dictionary:
	var board: Control = scene.board_view
	var overlay: Node = board.get("_occlusion_silhouettes")
	var attacks: Dictionary = _unit_attacks(board, overlay)
	var layer: Node = _unit_layer(overlay)
	var crops: Array = []
	var missing: Array = []
	var invalid: Array = []
	for tile: Array in expected:
		var cell := Vector2i(int(tile[0]), int(tile[1]))
		var row: Dictionary = attacks.get(cell, {})
		if row.is_empty():
			missing.append(tile)
			continue
		var ready: bool = row["unit"] + row["dragon"] >= overlay.UNIT_ON
		if is_instance_valid(layer):
			var entry: Dictionary = layer.tiles.get(cell, {})
			ready = ready and row["unit_ink"] + row["dragon_ink"] > 0 and is_equal_approx(float(entry.get("alpha", 0.0)), 1.0)
		if not ready: invalid.append(row)
		crops.append(row)
	return {"crops": crops, "missing": missing, "invalid": invalid}

func native_parity(scene: Node, output: String) -> bool:
	var layer: Node = _unit_layer(scene.board_view.get("_occlusion_silhouettes"))
	if not is_instance_valid(layer): return false
	for entry: Dictionary in layer.tiles.values():
		if entry["canvas"].is_visible_in_tree(): return false
	var tree: SceneTree = scene.get_tree()
	var was_paused: bool = tree.paused
	var was_blocked: bool = RenderingServer.is_blocking_signals()
	tree.paused = true
	RenderingServer.set_block_signals(true)
	var branch: Image = _native_identity._read(scene.get_viewport())
	layer.hide()
	var base: Image = _native_identity._read(scene.get_viewport())
	layer.show()
	var control: Image = _native_identity._read(scene.get_viewport())
	RenderingServer.set_block_signals(was_blocked)
	tree.paused = was_paused
	if branch == null or base == null or control == null: return false
	if branch.get_data() != base.get_data() or branch.get_data() != control.get_data():
		branch.save_png(output + "-branch.png")
		base.save_png(output + "-base.png")
		control.save_png(output + "-control.png")
		return false
	print("FEL33 PIXEL_IDENTITY key=%s digests_equal=1" % output.get_file())
	if not FileAccess.file_exists(output.get_base_dir().path_join("parity-witness.png")):
		var witness: String = output.get_base_dir().path_join("parity-witness.png")
		if branch.save_png(witness) != OK: return false
		print(witness)
	return true
