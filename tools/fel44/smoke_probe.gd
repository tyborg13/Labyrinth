extends "res://tools/smoke_recording/route.gd"
## Sample the real dry-run route at its named combat witnesses. Store
## checkpoint-shaped copies for replay of stable states only.

const Ownership = preload("ownership.gd")
const Fixture = preload("fixture_probe.gd")
const StatusLayout = preload("res://scripts/board_status_layout_cache.gd")

var _samples: Array[Dictionary]
var _captures: Dictionary = {}
var _captured: Dictionary = {}

func _run() -> void:
	if OS.has_environment("FEL45_ROUTE_CAPTURES"):
		var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("FEL45_ROUTE_CAPTURES")))
		if not plan is Array:
			quit(1)
			return
		for request: Dictionary in plan:
			if not _captures.has(request.board): _captures[request.board] = []
			_captures[request.board].append(request)
	await super._run()

func witness(detail: String) -> void:
	super.witness(detail)
	if not is_instance_valid(scene) or mode() != "combat": return
	var kind: String = detail.get_slice(" ", 0)
	var board: Control = scene.get("board_view")
	var tile: Vector2i = board._hover_tile
	var state: String = "rest"
	for unit: Dictionary in board._hud_layout_units():
		if unit.role == "enemy" and board._unit_footprint_tiles(unit).has(tile):
			state = "hover:" + str(unit.key)
			break
	var had_details: bool = board.presentation.has("show_all_enemy_intents")
	var previous: bool = board.presentation.get("show_all_enemy_intents", false)
	var original: RefCounted = board._status_plate_layout
	var shadow := StatusLayout.new()
	shadow.restore_groups(original.snapshot_groups())
	board._status_plate_layout = shadow
	board.presentation["show_all_enemy_intents"] = true
	var measured: Dictionary = Ownership.inspect(scene, board, state, false)
	var room: Vector2i = run_state().get("current_room", Vector2i.ZERO)
	var position: String = str(room.x).replace("-", "m") + "_" + str(room.y).replace("-", "m")
	var name: String = "smoke_%02d_%s_%s" % [_samples.size() + 1, position, kind]
	if _captures.has(name):
		_capture_details(board, measured, _captures[name])
	if had_details: board.presentation["show_all_enemy_intents"] = previous
	else: board.presentation.erase("show_all_enemy_intents")
	board._status_plate_layout = original
	measured["board"] = name
	measured["state"] = state
	measured["witness"] = detail
	measured["hover_tile"] = [tile.x, tile.y]
	measured["turn"] = battle().get("turn", 0)
	measured["replayable"] = combat_ready()
	if measured.replayable:
		var save: Dictionary = run_state().duplicate(true)
		save["combat_state"] = battle().duplicate(true)
		var file := FileAccess.open(output.path_join(name + ".save"), FileAccess.WRITE)
		if file != null:
			file.store_var(save, false)
			file.close()
		else:
			measured["error"] = "Could not write diagnostic smoke checkpoint for " + name
	_samples.append(measured)

func _capture_details(board: Control, measured: Dictionary, requests: Array) -> void:
	var image: Image
	if not dry_run:
		# Borrow the exact pose's HUD entries for this frame, then restore the
		# playback HUD before the route sends its next input.
		var retained: Control = board._hud_render_layer
		if not is_instance_valid(retained):
			require(false, "Details capture requires the retained HUD layer")
			return
		var previous: Array = retained.get("_hud_layout_entries_cache")
		var built: Dictionary = board._build_hud_layout_data(board._hud_layout_units())
		retained.set("_hud_layout_entries_cache", built.entries)
		retained.queue_redraw()
		RenderingServer.force_draw(false)
		image = root.get_texture().get_image()
		retained.set("_hud_layout_entries_cache", previous)
		retained.queue_redraw()
		if not require(image != null and image.get_size() == SIZE, "Capture the smoke witness at the proof resolution"): return
	for request: Dictionary in requests:
		var block: Dictionary = {}
		for item: Dictionary in measured.get("blocks", []):
			if item.owner == request.owner: block = item
		if not require(not block.is_empty() and measured.state == request.state and Fixture.close_rect(block.final_rect, request.final_rect)
			and Fixture.close_rect(block.body_rect, request.body_rect), "Replay geometry for " + str(request.key)):
			return
		var region: Rect2i = Fixture.crop_rect(block, SIZE)
		if not require(region.has_area(), "Nonempty crop for " + str(request.key)): return
		if not dry_run:
			if not require(image.save_png(request.frame) == OK and image.get_region(region).save_png(request.crop) == OK,
				"Write frame and crop for " + str(request.key)): return
			print(request.frame)
			print(request.crop)
		_captured[request.key] = true
		print("FEL44 REPLAY PASS ", request.key, " crop=", region)

func begin_battle() -> void:
	# The unchanged smoke path uses six frames here. At the dry-run cap
	# the animated preview can still own its focus when those frames finish.
	# Wait for the production panel and button, then use the same input path.
	if not await until(func() -> bool:
		if mode() != "pre_battle" or not scene.get("_pre_battle_scrim").visible: return false
		var panel: Control = scene.get("_pre_battle_panel")
		var start: Control = scene.find_child("PreBattleStartButton", true, false)
		return panel.focus_behavior_recursive != Control.FOCUS_BEHAVIOR_DISABLED and driver.usable(start),
		"Interactive pre-battle panel"): return
	await super.begin_battle()

func require(condition: bool, detail: String) -> bool:
	if not condition and not failed and is_instance_valid(scene):
		print("FEL44 ROUTE STATE ", JSON.stringify({
			"mode": mode(), "room": str(run_state().get("current_room")), "hand_count": hand().size(),
			"animation_lock": scene.get("_animation_lock"), "opening_draw": scene.get("_opening_hand_draw_in_progress"),
			"dialogue": scene.get("_dialogue_active"), "hovered": str(root.gui_get_hovered_control()),
		}))
	return super.require(condition, detail)

func finish() -> void:
	if finishing: return
	for requests: Array in _captures.values():
		for request: Dictionary in requests:
			if not _captured.has(request.key):
				failed = true
				push_error("FEL45 ROUTE CAPTURE: missing " + str(request.key))
	var metrics := FileAccess.open(output.path_join("metrics.json"), FileAccess.WRITE)
	if metrics != null:
		metrics.store_string(JSON.stringify(_samples))
		metrics.close()
	else:
		failed = true
	super.finish()
