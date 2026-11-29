extends RefCounted

static func sample(hunt: SceneTree, boundary: String) -> Dictionary:
	var board: Control = hunt.scene.board_view
	var census := {"viewports": 0, "subviewports": 0}
	_count_viewports(hunt.root, census)
	return {"context": hunt._context(), "run": hunt.scene._run_state.get("run_index"),
		"boundary": boundary, "nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"tree_nodes": hunt._tree_count(hunt.root), "orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"texture_bytes": int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)),
		"crawler_rigs": board._crawler_renderers.keys(), "crawler_waiting": _waiting(board),
		"viewports": census, "pools": _pools(board)}

static func _waiting(board: Control) -> Array[String]:
	var result: Array[String]
	for key: String in board._crawler_renderers:
		var rig: Node = board._crawler_renderers[key]
		if is_instance_valid(rig) and rig.has_meta(&"crawler_death_handoff"): result.append(key)
	return result

static func _count_viewports(node: Node, census: Dictionary) -> void:
	if node is Viewport: census["viewports"] += 1
	if node is SubViewport: census["subviewports"] += 1
	for child: Node in node.get_children(true): _count_viewports(child, census)

static func _pools(board: Control) -> Dictionary:
	var result := {"trail_layers": 0, "trail_runs": 0, "trail_cell_layers": 0, "tile_burst": 0, "self_burst": 0, "shot": 0}
	var hosts: Array = board._retained_render_layers().duplicate()
	hosts.append(board)
	var seen: Dictionary = {}
	for host: Node in hosts:
		var trail: Node = host.get("_strike_trail_layer")
		if not is_instance_valid(trail) or seen.has(trail): continue
		seen[trail] = true
		result["trail_layers"] += 1
		if not trail.has_method("pixel_snapshot"): continue
		var pixels: Node = trail.get("_pixels")
		result["trail_runs"] += (pixels.get("_runs") as Array).size()
		result["trail_cell_layers"] += int(is_instance_valid(pixels.get("_cell_drawing")))
	for key: String in ["tile_burst", "self_burst"]:
		var burst: RefCounted = board.get("_" + key + "s")
		if burst != null: result[key] = (burst.get("_stamps") as Array).size()
	var shot: RefCounted = board.get("_single_shot_fx")
	if shot != null:
		result["shot"] = (shot.get("_heads") as Array).size() + (shot.get("_hits") as Array).size()
		result["shot"] += int(is_instance_valid(shot.get("_shadow"))) + int(is_instance_valid(shot.get("_links")))
	return result
