extends SceneTree

const Warm = preload("res://scripts/canvas_pipeline_prewarm.gd")
const FRAME_LIMIT := 120
const Menu = preload("res://scenes/main_menu.tscn")
const Run = preload("res://scenes/run_scene.tscn")
const Board = preload("res://scripts/combat_board_view.gd")
const Silhouettes = preload("res://scripts/board_occlusion_silhouettes.gd")
var _failures: Array[String]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_expect(Warm.fits_frame(470000, 230000), "Frame admits work up to the cost cap")
	_expect(not Warm.fits_frame(470000, 470000), "Cold singleton pipelines cannot share an over-cap frame")
	_expect(not Warm.fits_frame(700001, 1), "A frame over the cost cap cannot admit further work")
	_expect(not Warm.fits_frame(0, 1100001), "An expensive indivisible draw stays off the queue")
	root.msaa_2d = Viewport.MSAA_DISABLED
	var owner := Node.new()
	root.add_child(owner)
	_check_no_title_frames(owner)
	Warm.start(owner, Warm.Recipes.Phase.LOADING_COVER, true)
	var worker := owner.get_node_or_null(Warm.NODE_NAME)
	if worker == null:
		push_error("Prewarm did not create an owner")
		quit(1)
		return
	var viewport: SubViewport = worker.get_node("OffscreenSamples")
	var viewport_id := viewport.get_instance_id()
	var sample_texture: Texture2D = worker._sample_texture
	_expect(viewport.world_2d != root.world_2d, "Offscreen viewport owns a separate canvas")
	_expect(viewport.gui_disable_input and viewport.size == Warm.VIEWPORT_SIZE, "Offscreen viewport is small and input-disabled")
	await process_frame
	Warm.stop(owner)
	await process_frame
	_expect(not is_instance_id_valid(viewport_id), "Cancellation frees the offscreen viewport")
	_expect(root.get_meta(Warm.WARMED_META, {}).is_empty(), "Cancellation before a completed draw marks no variants")
	Warm.start(owner, Warm.Recipes.Phase.LOADING_COVER, true)
	worker = owner.get_node(Warm.NODE_NAME)
	viewport_id = worker.get_node("OffscreenSamples").get_instance_id()
	_expect(worker._sample_texture == sample_texture, "Consecutive workers reuse the same sample texture")
	for frame: int in FRAME_LIMIT:
		if not is_instance_id_valid(viewport_id): break
		await process_frame
		if is_instance_valid(worker):
			_expect(worker._batch_slots <= Warm.PIPELINE_SLOTS_PER_FRAME, "Batch fits the pipeline slot cap")
	_expect(not is_instance_id_valid(viewport_id), "Completed warmup frees the offscreen viewport")
	var warmed: Dictionary = root.get_meta(Warm.WARMED_META, {})
	var applicable: int = Warm.Recipes.for_phase(Warm.Recipes.Phase.LOADING_COVER, true).size()
	_expect(warmed.size() == applicable, "Complete cover runs every applicable recipe")
	Warm.start(owner, Warm.Recipes.Phase.LOADING_COVER, true)
	_expect(not owner.has_node(Warm.NODE_NAME), "An identical repeat creates no viewport")
	root.msaa_2d = Viewport.MSAA_4X
	Warm.start(owner, Warm.Recipes.Phase.TITLE_IDLE)
	_expect(owner.has_node(Warm.NODE_NAME), "A different render-target sample count can warm again")
	worker = owner.get_node(Warm.NODE_NAME)
	viewport_id = worker.get_node("OffscreenSamples").get_instance_id()
	owner.queue_free()
	await process_frame
	_expect(not is_instance_id_valid(viewport_id), "Owner teardown frees unfinished work")
	await _check_live_state()
	await _check_board_pair()
	await _check_attachment_cancel()
	await _check_cover_allowance()
	await _check_quick_start_admission()
	print("PERF165 LIFECYCLE: %s (%d failures; %d warmed recipes)" % ["PASS" if _failures.is_empty() else "FAIL", _failures.size(), warmed.size()])
	quit(0 if _failures.is_empty() else 1)

func _check_board_pair() -> void:
	const PAIR := ["board floor composite", "board atmosphere"]
	if Warm.Recipes.baseline_pair_usec(PAIR[0], PAIR[1]) == 0: return
	var owner := Node.new()
	root.add_child(owner)
	await process_frame
	var pending: Array[Dictionary] = preload("res://scripts/typed_arrays.gd").dictionaries([])
	var warmed: Dictionary = root.get_meta(Warm.WARMED_META, {})
	for recipe: Dictionary in Warm.Recipes.for_phase(Warm.Recipes.Phase.LOADING_COVER, false):
		if recipe["name"] not in PAIR: continue
		warmed.erase(Warm._key(root, recipe))
		pending.append(recipe)
	Warm.start(owner, Warm.Recipes.Phase.LOADING_COVER)
	var worker: Node = owner.get_node_or_null(Warm.NODE_NAME)
	worker._recipes = pending
	worker._process(0.0)
	var names: Array = worker._batch.values().map(func(entry: Dictionary) -> String: return entry["recipe"]["name"])
	var paired: bool = names == PAIR
	_expect(paired, "The measured floor composite and atmosphere pair shares a baseline frame when both are ready")
	print("PERF174B BASELINE PAIR: %s" % ["PASS" if paired else "FAIL"])
	Warm.stop(owner)
	owner.queue_free()

func _fixture_event_recipe() -> Array[Dictionary]:
	var result: Array[Dictionary] = preload("res://scripts/typed_arrays.gd").dictionaries([])
	for recipe: Dictionary in Warm.Recipes.for_phase(Warm.Recipes.Phase.ROOM_ENTRY, false, "event"):
		if recipe["name"] == "event reward silhouette": result.append(recipe)
	return result

func _check_attachment_cancel() -> void:
	const STARTING_SPEND_USEC := 1200000
	const INJECTED_ATTACHMENT_MSEC := 60
	var before: int = _failures.size()
	root.set_meta(Warm.COVER_SPENT_META, STARTING_SPEND_USEC)
	var owner := Node.new()
	root.add_child(owner)
	await process_frame
	Warm.start(owner, Warm.Recipes.Phase.LOADING_COVER, false, Callable(), "event")
	var worker: Node = owner.get_node(Warm.NODE_NAME)
	worker._headless = false
	worker._quick_start_work_usec = 0
	worker._last_present_usec = Time.get_ticks_usec()
	worker._recipes = _fixture_event_recipe()
	var viewport: SubViewport = worker.get_node("OffscreenSamples")
	var reserved := [false]
	viewport.child_entered_tree.connect(func(_child: Node) -> void:
		reserved[0] = root.get_meta(Warm.COVER_RESERVED_META, 0) == Warm.Recipes.estimated_compile_usec(worker._recipes[0])
		OS.delay_msec(INJECTED_ATTACHMENT_MSEC)
		worker.cancel(), CONNECT_ONE_SHOT)
	worker._process(0.0)
	var billed: int = int(root.get_meta(Warm.COVER_SPENT_META))
	_expect(reserved[0] and not root.has_meta(Warm.COVER_RESERVED_META), "Attachment cancellation settles its reservation")
	_expect(billed >= STARTING_SPEND_USEC + INJECTED_ATTACHMENT_MSEC * 1000 and billed <= 1800000,
		"The injected attachment delay is billed on cancellation")
	print("PERF174B ATTACHMENT CANCEL: %s (attachment_us=%d billed_us=%d)" % [
		"PASS" if _failures.size() == before else "FAIL", billed - STARTING_SPEND_USEC, billed])
	owner.queue_free()

func _check_quick_start_admission() -> void:
	const STARTING_SPEND_USEC := 900000
	var before: int = _failures.size()
	root.remove_meta(Warm.COVER_EXHAUSTED_META)
	root.set_meta(Warm.COVER_SPENT_META, STARTING_SPEND_USEC)
	var owner := Node.new()
	root.add_child(owner)
	await process_frame
	Warm.start(owner, Warm.Recipes.Phase.LOADING_COVER, false, Callable(), "event")
	var worker: Node = owner.get_node(Warm.NODE_NAME)
	worker._headless = false
	worker._last_present_usec = Time.get_ticks_usec()
	worker._quick_start_work_usec = int(Warm.Recipes.cost_data()["quick_start_cover_work"]["usec"])
	var recipes := _fixture_event_recipe()
	var warmed: Dictionary = root.get_meta(Warm.WARMED_META)
	warmed.erase(Warm._key(root, recipes[0]))
	worker._recipes = recipes
	worker._process(0.0)
	_expect(worker._batch.is_empty() and not root.has_meta(Warm.COVER_RESERVED_META),
		"Measured quick-start work closes admission before the next optional sample")
	print("PERF174B QUICK-START ADMISSION: %s" % ["PASS" if _failures.size() == before else "FAIL"])
	owner.queue_free()

func _check_cover_allowance() -> void:
	const SPENT_BEFORE_DRAW_USEC := 1200000
	const INJECTED_DRAW_USEC := 900000
	var before: int = _failures.size()
	var owner := Node.new()
	root.add_child(owner)
	root.set_meta(Warm.COVER_SPENT_META, SPENT_BEFORE_DRAW_USEC)
	await process_frame
	Warm.start(owner, Warm.Recipes.Phase.LOADING_COVER, false, Callable(), "event")
	var worker: Node = owner.get_node_or_null(Warm.NODE_NAME)
	var event_recipes := _fixture_event_recipe()
	worker._recipes = event_recipes
	worker.set_process(false)
	worker._process(0.0)
	var estimate: int = Warm.Recipes.estimated_compile_usec(event_recipes[0])
	_expect(int(root.get_meta(Warm.COVER_RESERVED_META, 0)) == estimate, "Paid draw reserves its estimate at admission")
	worker._settle_reservation(INJECTED_DRAW_USEC)
	await process_frame
	worker._after_draw()
	_expect(Warm.prepared_source_target_shader(root, event_recipes[0]["name"]) != null,
		"Successful draw is retained after acknowledgement")
	var spent: int = int(root.get_meta(Warm.COVER_SPENT_META, 0))
	_expect(not root.has_meta(Warm.COVER_RESERVED_META), "Draw acknowledgement consumes the reservation")
	_expect(spent == SPENT_BEFORE_DRAW_USEC + INJECTED_DRAW_USEC, "Actual draw interval is charged once")
	_expect(spent <= Warm.COVER_ALLOWANCE_USEC + INJECTED_DRAW_USEC - estimate, "Only one draw can overrun the allowance")
	_expect(bool(root.get_meta(Warm.COVER_EXHAUSTED_META, false)), "Measured spend closes paid admission")
	Warm.stop(owner)
	await process_frame
	Warm.start(owner, Warm.Recipes.Phase.LOADING_COVER, false, Callable(), "event")
	worker = owner.get_node_or_null(Warm.NODE_NAME)
	_expect(worker == null or (worker._recipes.all(func(recipe: Dictionary) -> bool: return not recipe.get("paid_cover", false))
		and worker._batch.is_empty()), "Later covers queue no paid draw after the process allowance is exhausted")
	_expect(not root.has_meta(Warm.COVER_RESERVED_META), "Later cover has no paid reservation")
	_expect(int(root.get_meta(Warm.COVER_SPENT_META, 0)) == spent, "A new cover keeps the process spend")
	Warm.stop(owner)
	owner.queue_free()
	print("PERF174B COVER ALLOWANCE: %s (estimate_us=%d measured_us=%d charged_us=%d later_paid=0)" % [
		"PASS" if _failures.size() == before else "FAIL", estimate, INJECTED_DRAW_USEC, spent])

func _check_no_title_frames(owner: Node) -> void:
	# f9bda86f3's order. The compound content_floor draw is now split to
	# satisfy the per-frame slot limit. This list is independent of Recipes.
	var intro := ["loading stone text", "loading shade"]
	var title := ["section map fog", "section map routes", "opening dialogue portrait clip"]
	var ground := ["ground surface field", "ground FX sheet", "occluded ground surface field",
		"occluded ground FX sheet", "ground surface stamp", "ground contact shadow pool",
		"ground contact shadow mesh", "ground contact shadow fallback", "occluded ground floor art",
		"occluded ground floor edges", "tile contact burst"]
	var board := ["board cel colour rectangles", "board cel textured polygons", "board cel colour polygons",
		"board cel shadow mesh", "board cel ambient mesh", "board cel primitive", "board floor bake backdrop",
		"board floor bake tile art", "board floor bake shade and grid", "board floor composite", "board atmosphere"]
	var resume := ["card frame reflection", "card rarity gem", "card action context glow", "card hand cache composite",
		"card drawing in hand cache", "board targeting ink", "board unit occlusion and team ink", "turn-order polygon clip",
		"turn-order portrait ink", "turn-order portrait coverage", "board surface particles", "board electric surface",
		"pixel trail geometry", "pixel trail composite", "strike trail additive triangles", "atmosphere additive particles",
		"enemy shadow dissolve", "wisp straight alpha conversion"]
	var mode: String = OS.get_environment("LABYRINTH_GROUND_FX")
	OS.set_environment("LABYRINTH_GROUND_FX", "pixel")
	var before: int = _failures.size()
	Warm.start(owner, Warm.Recipes.Phase.TITLE_IDLE)
	_expect(root.get_meta(Warm.WARMED_META, {}).is_empty(), "Quick-start fixture never advanced title idle")
	Warm.start(owner, Warm.Recipes.Phase.LOADING_COVER)
	var worker: Node = owner.get_node_or_null(Warm.NODE_NAME)
	_expect(worker != null and _unbilled(worker._recipes) == intro + title + ground + board,
		"Zero-frame title leaves the entire release baseline to loading")
	_expect(_unbilled(Warm.Recipes.for_phase(Warm.Recipes.Phase.LOADING_COVER, true)) == intro + title + ground + board + resume,
		"Continue adds release's encounter baseline in order")
	_expect(_unbilled(Warm.Recipes.for_phase(Warm.Recipes.Phase.ROOM_ENTRY, false)) == ground,
		"Covered room entry retains the ground baseline")
	Warm.stop(owner)
	OS.set_environment("LABYRINTH_GROUND_FX", mode)
	print("PERF174B ZERO-FRAME TITLE COVERAGE: %s (New Run, Continue and room entry)" % [
		"PASS" if _failures.size() == before else "FAIL"])

func _unbilled(recipes: Array[Dictionary]) -> Array[String]:
	var names: Array[String]
	for recipe: Dictionary in recipes:
		if not recipe.get("paid_cover", false): names.append(recipe["name"])
	return names

func _check_live_state() -> void:
	root.msaa_2d = Viewport.MSAA_DISABLED
	var owner := Node.new()
	root.add_child(owner)
	var board := Board.new()
	board._is_dynamic_render_layer = true
	board._ensure_art_treatment()
	board.hide()
	owner.add_child(board)
	var manager := Silhouettes.new()
	manager.board = board
	var exit := Vector2i(4, 8)
	var screen: Dictionary
	manager._create_content_tile(exit, board, screen)
	var highlight: Control = screen["painter"]
	highlight.set("exit_tiles", {exit: true})
	highlight.set("presentation", {"pulse_exit_tiles": true})
	var cursor: Node = root.get_node("CursorFeedback")
	cursor.set_process(false)
	var glyph: Control = cursor.glyph_for_test()
	glyph.set_process(false)
	glyph.call("set_cursor_state", "loading")
	glyph.call("set_animation_phase", 0.375)
	var before: Array = _live_snapshot(board, highlight, glyph) + [_material_snapshot(screen["floor"].material)]
	for phase: Warm.Recipes.Phase in [Warm.Recipes.Phase.COVER_INTRO, Warm.Recipes.Phase.TITLE_IDLE,
			Warm.Recipes.Phase.LOADING_COVER, Warm.Recipes.Phase.ROOM_ENTRY]:
		root.remove_meta(Warm.WARMED_META)
		await process_frame
		Warm.start(owner, phase, false, Callable(), "combat")
		for frame: int in FRAME_LIMIT:
			if owner.get_node_or_null(Warm.NODE_NAME) == null: break
			await process_frame
		_expect(owner.get_node_or_null(Warm.NODE_NAME) == null, "Isolation phase finishes")
		_expect(not root.get_meta(Warm.WARMED_META, {}).is_empty(), "Isolation phase submitted samples")
		_expect(_live_snapshot(board, highlight, glyph) + [_material_snapshot(screen["floor"].material)] == before,
			"Prewarm changed the live exit, flash material, or cursor in phase %d" % phase)
	manager.free()
	owner.free()
	print("PERF174 PREWARM ISOLATION: %s (all 4 phases)" % ["PASS" if _failures.is_empty() else "FAIL"])

func _live_snapshot(board: CanvasItem, highlight: Control, glyph: Control) -> Array:
	return [_material_snapshot(board.material), _material_snapshot(highlight.material),
		highlight.get("exit_tiles").duplicate(true), highlight.get("presentation").duplicate(true),
		highlight.get_transform(),
		highlight.visible, highlight.modulate, highlight.get_parent(),
		glyph.visible, glyph.position, glyph.get("cursor_state"), glyph.get("animation_phase"),
		glyph.get("press_depth"), glyph.get("rebound_phase"), glyph.get("rebound_strength"),
		glyph.get("drag_direction"), glyph.get("drag_energy")]

func _material_snapshot(ink: ShaderMaterial) -> Array:
	var parameters: Dictionary
	for uniform: Dictionary in ink.shader.get_shader_uniform_list():
		parameters[uniform["name"]] = ink.get_shader_parameter(uniform["name"])
	return [ink, ink.shader, ink.shader.code, parameters, ink.resource_name]

func _expect(value: bool, message: String) -> void:
	if value: return
	_failures.append(message)
	push_error(message)
