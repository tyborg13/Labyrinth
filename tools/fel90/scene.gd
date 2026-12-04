extends RefCounted
## Shared full RunScene host for measurement and capture.

const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const RunScene = preload("res://scenes/run_scene.tscn")
const VIEW := Vector2i(1920, 1080)
const UI_SCALE := 1.0
const SETTLE_FRAMES := 5
const NO_HOVER := Vector2(-100, -100)
const WITNESS_FIELDS := ["turn", "room_coord", "player", "enemies", "grid", "terrain", "current_actor", "turn_queue", "battlefield_rule"]

var canvas: Viewport
var scene: Node
var board: Control
var _tree: SceneTree

func mount(tree: SceneTree, initial_run: Dictionary, window_input: bool = false) -> bool:
	_tree = tree
	if DisplayServer.get_name() == "headless":
		_tree.process_frame.connect(_release_headless_frame_waits)
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = UI_SCALE
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	Settings.save_settings(settings)
	_tree.root.size = VIEW
	_tree.root.content_scale_size = VIEW
	Settings.apply_settings(settings, _tree.root, false)
	var profile: Dictionary = Tutorial.complete_tutorial(Store.default_data())
	if not Store.save_data(profile) or not Store.save_run_state(initial_run): return false
	_tree.root.set_meta("labyrinth_resume_saved_run", true)
	_tree.root.get_node("InputRouter").call("set_forced_state_for_test", "pointer", "xbox")
	if window_input:
		canvas = _tree.root
	else:
		var offscreen := SubViewport.new()
		offscreen.size = VIEW
		offscreen.gui_embed_subwindows = true
		offscreen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_tree.root.add_child(offscreen)
		offscreen.notify_mouse_entered()
		canvas = offscreen
	if DisplayServer.get_name() != "headless":
		var preview := TextureRect.new()
		preview.texture = canvas.get_texture()
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tree.root.add_child(preview)
	scene = RunScene.instantiate()
	canvas.add_child(scene)
	board = scene.get("board_view")
	await settle()
	return scene.call("has_installed_run") and is_instance_valid(board)

func _release_headless_frame_waits() -> void:
	# Headless has no renderer to release the production frame-fence waiters.
	RenderingServer.frame_post_draw.emit()

func install(run: Dictionary, exact: Dictionary, new_fight: bool) -> bool:
	if new_fight:
		var checkpoint: Dictionary = run.duplicate(false)
		checkpoint["combat_state"] = exact
		scene.call("_load_run_state", checkpoint)
	# The production loader restores the scene shell and rendering context.
	# Its save migrations need not round-trip a live recording, so submit the
	# native turn through the same committed refresh used by RunScene.
	var current: Dictionary = scene.get("_run_state")
	current["combat_state"] = exact
	scene.set("_combat_state", exact.duplicate(true))
	scene.call("_mark_combat_preview_state_changed")
	scene.call("_refresh_ui")
	await settle()
	# Board paint adds presentation data to the combat snapshot. Check the
	# original snapshot in the scene and combat-bearing fields on the board.
	var changes: Array = _changed_fields(exact, scene.get("_combat_state"))
	# The ordinary UI attaches a session-local analytics envelope.
	changes.erase("analytics")
	if not changes.is_empty():
		print("FEL90 install scene differs: ", changes)
		return false
	var painted: Dictionary = board.get("combat_state")
	for field: String in WITNESS_FIELDS:
		if painted.get(field) != exact.get(field):
			print("FEL90 install board field differs: ", field)
			var before: Variant = exact.get(field)
			var after: Variant = painted.get(field)
			if before is Dictionary and after is Dictionary:
				print("changed top-level keys: ", _changed_fields(before, after))
			elif before is Array and after is Array and not before.is_empty() and not after.is_empty() and before[0] is Dictionary and after[0] is Dictionary:
				print("changed first entry keys: ", _changed_fields(before[0], after[0]))
			return false
	return Vector2i(canvas.get_visible_rect().size) == VIEW and is_equal_approx(_tree.root.content_scale_factor, UI_SCALE)

func settle() -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = NO_HOVER
	canvas.push_input(motion)
	await _settle_frames()

func hover_tile(tile: Vector2i) -> void:
	# Drive the board's input receiver so the same tile-hover signal reaches
	# RunScene even if the probe's viewport routes motion to a targeting HUD.
	var motion := InputEventMouseMotion.new()
	motion.position = board.world_position_for_tile(tile) if tile.x >= 0 else NO_HOVER
	motion.global_position = board.get_global_transform_with_canvas() * motion.position
	board.call("_gui_input", motion)
	await _settle_frames()

func move_pointer(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	canvas.push_input(motion, true)
	await _settle_frames()

func _settle_frames() -> void:
	for frame: int in SETTLE_FRAMES: await _tree.process_frame

func clear() -> void:
	_tree.root.get_node("InputRouter").call("clear_forced_state_for_test")
	if canvas == _tree.root: scene.queue_free()
	else: canvas.queue_free()
	await _tree.process_frame

static func _changed_fields(before: Dictionary, after: Dictionary) -> Array:
	return before.merged(after, true).keys().filter(func(key: Variant) -> bool: return before.get(key) != after.get(key))
