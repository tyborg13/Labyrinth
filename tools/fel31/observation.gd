extends RefCounted
## Geometry witness for the original fel-30 moment keys. Occupancy uses the
## original tile diamond and standing prop union, independent of unit bodies.

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Layers = preload("res://scripts/board_layer_slices.gd")
const BoardSources = preload("res://scripts/board_occlusion_sources.gd")
const THRESHOLD: float = 0.40
const SETTLE_TIMEOUT_FRAMES := 300
const SETTLE_STABLE_FRAMES := 2
var most_windows: int = -1
var _native_identity := preload("res://tools/fel31/pixel_parity.gd").new()

func settle(scene: Node, turn: int, expected: Array) -> Dictionary:
	var stable: int = 0
	var reason: String = ""
	var last_blocker: String = "settle conditions did not hold on consecutive frames"
	var missing: Array = expected.duplicate()
	for waited: int in range(SETTLE_TIMEOUT_FRAMES + 1):
		reason = _settle_reason(scene, turn)
		if reason.is_empty() and not expected.is_empty():
			var geometry: Dictionary = _selected_geometry(scene, expected)
			missing = geometry["missing"]
			if not missing.is_empty(): reason = "current floor preview lacks expected tiles"
			elif not geometry["invalid"].is_empty(): reason = "expected tiles lack prop coverage or checker ink: %s" % str(geometry["invalid"])
		stable = stable + 1 if reason.is_empty() else 0
		if not reason.is_empty(): last_blocker = reason
		if stable >= SETTLE_STABLE_FRAMES:
			return {"ready": true, "frames": waited, "reason": "", "missing": missing}
		if waited < SETTLE_TIMEOUT_FRAMES: await RenderingServer.frame_post_draw
	return {"ready": false, "frames": SETTLE_TIMEOUT_FRAMES, "reason": last_blocker, "missing": missing}


func _settle_reason(scene: Node, turn: int) -> String:
	if not is_instance_valid(scene) or not scene.is_inside_tree(): return "combat scene retired"
	var board: Control = scene.board_view
	var banner: Control = scene.get("_turn_banner")
	if is_instance_valid(banner) and banner.is_visible_in_tree(): return "turn or phase banner visible"
	if scene._animation_lock or scene._frame_sliced_ui_refresh_active: return "player-turn handoff active"
	if int(scene._combat_state.get("turn", -1)) != turn or int(board.combat_state.get("turn", -1)) != turn:
		return "board has not submitted the current turn"
	if scene._intent_path_geometry_revision != scene._combat_preview_revision or scene._rest_pass_disc_refresh_queued or scene._hover_red_refresh_queued:
		return "intent or floor preview submission pending"
	# A floating pickup can keep unrelated checker geometry dirty while the
	# committed turn and its floor preview are already ready for inspection.
	if not is_instance_valid(board.get("_occlusion_silhouettes")): return "checker renderer unavailable"
	return ""


func observe(scene: Node, key: String, output: String) -> Dictionary:
	var board: Control = scene.board_view
	var overlay: Node = board.get("_occlusion_silhouettes")
	if not is_instance_valid(overlay): return {}
	if overlay.coverage_dirty: overlay.sync_coverage()
	var result: Dictionary = _attacks(board, overlay)
	var windows: int = overlay._content_tiles.size()
	if windows > most_windows and OS.get_environment("FEL31_SIDE") == "branch":
		most_windows = windows
		var file := FileAccess.open(output.path_join("max-windows.bin"), FileAccess.WRITE)
		if file == null: return {}
		file.store_var({"key": key, "windows": windows, "state": board.combat_state,
			"presentation": board.presentation, "exit_tiles": board.exit_tiles,
			"exit_icons": board.exit_icon_ids, "moves": board.move_tiles,
			"attacks": board.attack_tiles, "selected": board.selected_tile})
	result["windows"] = windows
	result["attack_windows"] = overlay._content_tiles.values().filter(
		func(screen: Dictionary) -> bool: return screen.get("attack_layer", -1) >= 0).size()
	var inputs: Array = _content_inputs(overlay)
	result["content_digest"] = str(inputs).sha256_text()
	result["content_inputs"] = inputs
	return result


func _attacks(board: Control, overlay: Node) -> Dictionary:
	var lob: Dictionary = board.LobView.floor_marks(board)
	var floor: Dictionary = board._floor_threat_coverage
	if floor.is_empty(): return {"attacks": []}
	var sources: Array = overlay.current_sources()
	var targets: Dictionary = {}
	var props: Array[Dictionary]
	var props_sampled: Dictionary = {}
	var occupied: Dictionary = {}
	for source: Dictionary in sources:
		match source["kind"]:
			"danger": targets[source["tile"]] = source
			"prop", "terrain", "attack_prop":
				if _standing_prop(source):
					props.append(BoardSources.static_content_geometry(board, source, overlay.alpha_masks))
					if source.has("prop_kind"): props_sampled[source["tile"]] = true
			"unit":
				var unit: Dictionary = source["data"]
				if unit.get("hp", 0) <= 0: continue
				var footprint: Vector2i = unit.get("footprint", Vector2i.ONE)
				for y: int in footprint.y:
					for x: int in footprint.x:
						occupied[source["tile"] + Vector2i(x, y)] = true
	var tiles: Dictionary = floor["alphas"].merged(lob)
	var attacks: Array[Dictionary]
	var grid: Array = board.combat_state.get("grid", [])
	for tile: Vector2i in board._rendered_tiles_in_draw_order():
		if props_sampled.has(tile) or board._board_tile_is_visible_to_player(tile) or not board.PathUtils.is_in_bounds(grid, tile): continue
		var stone: Dictionary = BoardSources.attack_only_stone(board, grid, tile)
		if stone.is_empty(): continue
		stone["mask"] = overlay.alpha_masks.mask_for(stone)
		props.append(BoardSources.static_content_geometry(board, stone, overlay.alpha_masks))
	var enemy_rule: bool = board.combat_state.get("battlefield_rule", {}).get("source", {}).get("kind") == "enemy"
	for tile: Vector2i in tiles:
		if not board._board_tile_is_visible_to_player(tile) or not board.PathUtils.is_passable(grid, tile): continue
		var owners: Array = floor["owners"].get(tile, [])
		if not lob.has(tile) and not owners.any(func(owner: String) -> bool:
			return owner.begins_with("enemy_") or (enemy_rule and owner == "battlefield_rule")): continue
		var paint: Dictionary = Layers.threat_paint(board, tile, {"lob_marks": lob})
		if paint.is_empty() or paint["alpha"] <= 0.0: continue
		var target: Dictionary = targets.get(tile, {})
		# A standalone lob has no legacy danger row, but uses the same diamond.
		if target.is_empty():
			var diamond: PackedVector2Array = board._tile_polygon(tile)
			var bounds := Rect2(diamond[0], Vector2.ZERO)
			for point: Vector2 in diamond: bounds = bounds.expand(point)
			target = {"rect": bounds, "diamond": diamond, "parts": [], "key": "probe:%s" % tile}
			target["mask"] = overlay.alpha_masks.floor_mask(target)
		var blockers: Array[Dictionary]
		for prop: Dictionary in props:
			if prop["tile"] != tile and (target["rect"] as Rect2).intersects(prop["rect"]): blockers.append(prop)
		var covered: float = Alpha.coverage(target, blockers)
		var screen: Dictionary = overlay._content_tiles.get(tile, {})
		var restore: float = _restored_outline(screen, paint)
		var unrestored: float = _unrestored_coverage(target, blockers, screen) if restore > 0.0 else covered
		var bounds: Rect2 = board.get_global_transform_with_canvas() * (target["rect"] as Rect2)
		attacks.append({"tile": [tile.x, tile.y], "occupied": occupied.has(tile), "covered": covered,
			"restored_outline": restore, "unrestored": unrestored,
			"rect": [bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y]})
	return {"attacks": attacks}


static func _standing_prop(source: Dictionary) -> bool:
	var kind: String = source.get("prop_kind", source.get("data", {}).get("kind", ""))
	return kind in ["pillar", "door", "wooden_crate", "wooden_box"]


func _restored_outline(screen: Dictionary, paint: Dictionary) -> float:
	var row: int = screen.get("attack_layer", -1)
	var painter: Control = screen.get("attack")
	if row < 0 or not is_instance_valid(painter) or not painter.is_visible_in_tree(): return 0.0
	if painter.get("_content_object_source").get("attack_paint") != paint: return 0.0
	if painter.material.get_shader_parameter("content_subject") != row: return 0.0
	var planes: Array = screen.get("fel30_planes", [])
	if planes.is_empty(): return 0.0
	var plane: Image = planes[row]
	var origin: Vector2 = (screen["bounds"] as Rect2).position
	var grid: Vector4 = screen["grid"]
	var inner: PackedVector2Array = paint["inner"]
	var seen: int = 0
	var covered: int = 0
	for edge: int in inner.size():
		var a: Vector2 = inner[edge]
		var b: Vector2 = inner[(edge + 1) % inner.size()]
		var samples: int = ceili(a.distance_to(b))
		for index: int in samples:
			var point: Vector2 = a.lerp(b, (float(index) + 0.5) / float(samples))
			var pixel := Vector2i((point - origin).floor())
			if not Rect2i(Vector2i.ZERO, plane.get_size()).has_point(pixel): continue
			if plane.get_pixelv(pixel).r <= 0.0: continue
			covered += 1
			var cell := Vector2i(((point - Vector2(grid.x, grid.y)) / Vector2(grid.z, grid.w)).floor())
			if posmod(cell.x + cell.y, 2) == 0: seen += 1
	return float(seen) / float(covered) if covered > 0 else 0.0


func _unrestored_coverage(target: Dictionary, blockers: Array[Dictionary], screen: Dictionary) -> float:
	var plane: Image = screen["fel30_planes"][screen["attack_layer"]]
	var bounds: Rect2 = screen["bounds"]
	var rect: Rect2 = target["rect"]
	var samples: PackedVector2Array = target["mask"]["points"]
	var lost: int = 0
	for uv: Vector2 in samples:
		var point: Vector2 = rect.position + uv * rect.size
		var pixel := Vector2i((point - bounds.position).floor())
		# Once the projected outline has on-cell ink, treat the checker as
		# a readable window. The intentional off-cells aren't new blockers.
		if bounds.has_point(point) and plane.get_pixelv(pixel).r > 0.0: continue
		for prop: Dictionary in blockers:
			if Alpha.opaque_at(prop, point):
				lost += 1
				break
	return float(lost) / float(samples.size()) if not samples.is_empty() else 0.0


func _content_inputs(overlay: Node) -> Array:
	var witness: Array = []
	for tile: Vector2i in overlay._content_order:
		# A fade can retire the canvas before the retained draw order refreshes.
		var screen: Dictionary = overlay._content_tiles.get(tile, {})
		if screen.is_empty(): continue
		var planes: Array = screen.get("fel30_planes", [])
		var factors: PackedFloat32Array = screen["factor_values"]
		var rows: Array = []
		for row: int in planes.size():
			var entry: Dictionary = screen["subjects"][row]
			var plane: Image = planes[row]
			rows.append([entry["source"]["kind"], plane.get_data().hex_encode().sha256_text(),
				factors[row], entry["on"]])
		witness.append([str(tile), str(screen.get("last_tile")), str(screen["bounds"]), rows])
	return witness


func _selected_geometry(scene: Node, expected: Array) -> Dictionary:
	var board: Control = scene.board_view
	var overlay: Node = board.get("_occlusion_silhouettes")
	var rows: Array = _attacks(board, overlay)["attacks"]
	var crops: Array = []
	var missing: Array = []
	var invalid: Array = []
	var branch: bool = OS.get_environment("FEL31_SIDE") == "branch"
	for tile: Array in expected:
		# JSON parses numbers as floats, while board coordinates are integers.
		var cell := Vector2i(int(tile[0]), int(tile[1]))
		var index: int = rows.find_custom(func(row: Dictionary) -> bool:
			return Vector2i(int(row["tile"][0]), int(row["tile"][1])) == cell)
		if index < 0:
			missing.append(cell)
			continue
		var row: Dictionary = rows[index]
		var window_ready: bool = true
		if branch:
			var screen: Dictionary = overlay._content_tiles.get(cell, {})
			var layer: int = screen.get("attack_layer", -1)
			window_ready = (row["restored_outline"] > 0.0 and layer >= 0
				and is_equal_approx(float(screen["subjects"][layer]["alpha"]), 1.0))
		if row["covered"] < THRESHOLD or not window_ready:
			invalid.append(row)
		crops.append(row)
	return {"crops": crops, "missing": missing, "invalid": invalid}


func native_geometry(scene: Node, selected: Dictionary, filename: String) -> bool:
	var geometry: Dictionary = _selected_geometry(scene, selected["expected_tiles"])
	if not geometry["missing"].is_empty() or not geometry["invalid"].is_empty():
		push_error("FEL31 settled geometry changed: %s" % str(geometry))
		return false
	var file := FileAccess.open(filename.get_basename() + ".json", FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(geometry["crops"]))
	return true


func native_parity(scene: Node, output: String) -> bool:
	return _native_identity.compare(scene, output)
