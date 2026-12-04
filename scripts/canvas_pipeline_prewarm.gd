extends Node
## Samples belong to an idle or covered window. The loading transition joins
## available release baseline within its reveal deadline. Optional work
## cancels with its window.

const Recipes = preload("res://scripts/canvas_pipeline_recipes.gd")
const Sample = preload("res://scripts/canvas_pipeline_sample.gd")
const NODE_NAME := "CanvasPipelinePrewarm"
const VIEWPORT_SIZE := Vector2i(64, 48)
# Leave one slot for an unrelated live canvas pipeline. Each recipe is
# charged for its draw-command variants, including antialias passes.
const PIPELINE_SLOTS_PER_FRAME := 3
const FRAME_ALLOWANCE_USEC := 700000
const MAX_ATOMIC_DRAW_USEC := 1100000
# Keep one nominal presentation interval free before the reveal deadline.
const DEADLINE_FRAME_GUARD_USEC := 16000
# At any title dwell, unbilled cover work is release's remainder. Only the
# measured paid draws add covered work. Native-1203g spent 1,259 ms on the
# four paid rows alone, before trails escaped billing. The 1,500 ms
# admission allowance leaves 300 ms below the native A/B target for
# draw-cost variance and frame overhead.
const COVER_ALLOWANCE_USEC := 1500000
const COVER_RESERVED_META := &"labyrinth_canvas_cover_reserved_usec"
const COVER_SPILL_BILLED_META := &"labyrinth_canvas_cover_spill_billed"
const COVER_SPENT_META := &"labyrinth_canvas_cover_usec"
const COVER_EXHAUSTED_META := &"labyrinth_canvas_cover_exhausted"
const SUBMITTED_FRAME_META := &"labyrinth_canvas_submission_frame"
const SLOW_PIPELINE_USEC_META := &"labyrinth_canvas_slow_pipeline_usec"
const FAILED_META := &"labyrinth_canvas_failed_samples"
const SAMPLE_TEXTURE_META := &"labyrinth_canvas_sample_texture"
const WARMED_META := &"labyrinth_warmed_canvas_pipelines"
const ACTIVE_GROUP := &"labyrinth_canvas_pipeline_workers"
const DEPARTURE_CHECK_META := &"labyrinth_pipeline_departure_check"

var _source: Viewport
var _budget_root: Window
var _viewport: SubViewport
var _recipes: Array[Dictionary]
var _retry_when_cached: Array[Dictionary]
var _paid_order: Dictionary
var _batch: Dictionary
var _batch_slots: int
var _batch_recipe_name: String
var _slow_draws: Dictionary
var _warmed: Dictionary
var _failed: Dictionary
var _sample_texture: Texture2D
var _rendered: bool
var _headless: bool
var _stopped: bool
var _submission_allowed: Callable
var _idle_dependency_status: Callable
var _bill_cover: bool
var _first_run_cover: bool
var _release_batches: bool
var _quick_start_work_usec: int
var _batch_reserved_usec: int
var _deadline_usec: int
var _last_present_usec: int
var _batch_begin_usec: int
var _batch_setup_started_usec: int
var _batch_setup_usec: int
var _cover_setup_usec: int
var _cover_setup_started_usec: int
var _batch_estimate_usec: int
var _draw_started: int
var _pipeline_start: int

static func departure_requested(tree: SceneTree) -> bool:
	var check: Callable = tree.root.get_meta(DEPARTURE_CHECK_META, Callable())
	return check.is_valid() and bool(check.call())

static func start(owner: Node, phase: Recipes.Phase, continuing: bool = false, submission_allowed: Callable = Callable(), destination_mode: String = "", element: String = "", idle_dependency_status: Callable = Callable(), first_run_plan: Variant = null, deadline_usec: int = 0) -> void:
	stop(owner)
	if departure_requested(owner.get_tree()): return
	var source := owner.get_viewport()
	var budget_root := owner.get_tree().root
	var bill_cover: bool = phase == Recipes.Phase.LOADING_COVER or phase == Recipes.Phase.ROOM_ENTRY
	var exhausted: bool = bill_cover and bool(budget_root.get_meta(COVER_EXHAUSTED_META, false))
	var warmed: Dictionary = source.get_meta(WARMED_META, {})
	var failed: Dictionary = source.get_meta(FAILED_META, {})
	var pending: Array[Dictionary] = preload("res://scripts/typed_arrays.gd").dictionaries([])
	var uses_coverage: bool = uses_portrait_coverage(source)
	var candidates := Recipes.for_phase(phase, continuing, destination_mode, element)
	if phase == Recipes.Phase.FIRST_RUN_COVER and first_run_plan is Array: candidates.assign(first_run_plan)
	for recipe: Dictionary in candidates:
		if recipe.get("smoothing_off", false) and not uses_coverage: continue
		if exhausted and recipe.get("paid_cover", false): continue
		var key := _key(source, recipe)
		var failures: int = int(failed.get(key, 0))
		if warmed.has(key) or failures >= 2: continue
		if failures == 0 or Sample.dependencies_cached(recipe): pending.append(recipe)
	if pending.is_empty(): return
	source.set_meta(WARMED_META, warmed)
	source.set_meta(FAILED_META, failed)
	var setup_started_usec: int = Time.get_ticks_usec()
	var worker := new()
	worker.name = NODE_NAME
	worker._source = source
	worker._recipes = pending
	worker._warmed = warmed
	worker._failed = failed
	worker._budget_root = budget_root
	worker._slow_draws = source.get_meta(SLOW_PIPELINE_USEC_META, {})
	source.set_meta(SLOW_PIPELINE_USEC_META, worker._slow_draws)
	worker._submission_allowed = submission_allowed
	worker._first_run_cover = phase == Recipes.Phase.FIRST_RUN_COVER
	worker._release_batches = phase == Recipes.Phase.TITLE_IDLE or (
		phase == Recipes.Phase.LOADING_COVER and not continuing and destination_mode.is_empty())
	worker._deadline_usec = deadline_usec
	if phase == Recipes.Phase.TITLE_IDLE: worker._idle_dependency_status = idle_dependency_status
	for index: int in pending.size():
		if pending[index].get("paid_cover", false): worker._paid_order[pending[index]["name"]] = index
	worker._bill_cover = bill_cover
	if phase == Recipes.Phase.LOADING_COVER and not continuing \
			and not budget_root.has_meta(COVER_SPILL_BILLED_META) \
			and not warmed.has(_key(source, {"name": "tile contact burst"})):
		var work: Variant = Recipes.cost_data().get("quick_start_cover_work")
		if work is Dictionary and Recipes._valid_usec(work.get("usec")):
			worker._quick_start_work_usec = int(work["usec"])
	owner.add_child(worker)
	worker._cover_setup_started_usec = setup_started_usec
	worker._cover_setup_usec = Time.get_ticks_usec() - setup_started_usec
	if not worker._headless:
		RenderingServer.frame_pre_draw.connect(worker._verify_draw_window)
	# A prepared title can present in the same frame as _ready. Submit known
	# cover materials immediately so even the direct-title path primes them.
	if phase == Recipes.Phase.COVER_INTRO or phase == Recipes.Phase.ROOM_ENTRY: worker._process(0.0)

static func stop(owner: Node) -> void:
	var worker := owner.get_node_or_null(NODE_NAME)
	if worker == null: return
	worker.cancel()
	# Remove the name immediately so a replacement can claim the same window.
	owner.remove_child(worker)

# Inspect the shader RID submitted by a completed source-target recipe.
static func prepared_source_target_shader(source: Viewport, recipe_name: String) -> Shader:
	if source == null: return null
	var warmed: Dictionary = source.get_meta(WARMED_META, {})
	var material: ShaderMaterial = warmed.get(_key(source, {"name": recipe_name}))
	return material.shader if material != null else null

static func finish_before(owner: Node, deadline_usec: int) -> void:
	var worker := owner.get_node_or_null(NODE_NAME) as Node
	if worker != null: worker._deadline_usec = deadline_usec

static func cover_remaining(root: Window) -> int:
	return maxi(0, COVER_ALLOWANCE_USEC - int(root.get_meta(COVER_SPENT_META, 0)) \
		- int(root.get_meta(COVER_RESERVED_META, 0)))

static func charge_reveal_wait(root: Window, usec: int) -> void:
	_charge_cover(root, usec)

static func baseline_pending(owner: Node) -> bool:
	var worker := owner.get_node_or_null(NODE_NAME) as Node
	if worker == null or worker._stopped: return false
	if not worker._rendered and not worker._batch.is_empty() and worker._batch_reserved_usec == 0: return true
	for recipe: Dictionary in worker._recipes:
		if not recipe.get("paid_cover", false) and not worker._failed.has(_key(worker._source, recipe)): return true
	return false

static func uses_portrait_coverage(source: Viewport) -> bool:
	return source.msaa_2d == Viewport.MSAA_DISABLED and not source.transparent_bg and not source.use_hdr_2d

static func _key(source: Viewport, recipe: Dictionary) -> String:
	return "%s/%d/%s/%s/%d" % [recipe["name"], _msaa(source, recipe), _hdr(source, recipe),
		_transparent(source, recipe), _filter(source, recipe)]

static func _transparent(source: Viewport, recipe: Dictionary) -> bool:
	return source.transparent_bg or recipe.has("target")

static func _msaa(source: Viewport, recipe: Dictionary) -> Viewport.MSAA:
	return Viewport.MSAA_DISABLED if recipe.get("target") in ["no_msaa_alpha", "dragon_rig"] else source.msaa_2d

static func _hdr(source: Viewport, recipe: Dictionary) -> bool:
	return source.use_hdr_2d and recipe.get("target") not in ["event_preview", "dragon_rig"]

static func _filter(source: Viewport, recipe: Dictionary) -> Viewport.DefaultCanvasItemTextureFilter:
	if recipe.get("target") in ["event_preview", "dragon_rig"]:
		return Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	return source.canvas_item_default_texture_filter

func _verify_draw_window() -> void:
	if _stopped or _batch.is_empty() or _rendered: return
	if not _fits_deadline(_batch_estimate_usec) or (_submission_allowed.is_valid() and not bool(_submission_allowed.call())):
		cancel()
		return
	_pipeline_start = _canvas_pipelines()
	_draw_started = Time.get_ticks_usec()

static func _canvas_pipelines() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS)

static func fits_frame(committed_usec: int, estimated_usec: int) -> bool:
	# An indivisible draw can use a frame on its own. Never place a
	# second draw beside it if the estimate crosses the soft limit.
	return estimated_usec <= MAX_ATOMIC_DRAW_USEC and (
		committed_usec == 0 or committed_usec + estimated_usec <= FRAME_ALLOWANCE_USEC)

func _ready() -> void:
	add_to_group(ACTIVE_GROUP)
	_headless = DisplayServer.get_name() == "headless"
	_last_present_usec = Time.get_ticks_usec()
	_viewport = SubViewport.new()
	_viewport.name = "OffscreenSamples"
	_viewport.size = VIEWPORT_SIZE
	_viewport.world_2d = World2D.new()
	_viewport.disable_3d = true
	_viewport.gui_disable_input = true
	_viewport.handle_input_locally = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	if _source.has_meta(SAMPLE_TEXTURE_META):
		_sample_texture = _source.get_meta(SAMPLE_TEXTURE_META) as Texture2D
	else:
		_sample_texture = Sample.texture_for_samples()
		_source.set_meta(SAMPLE_TEXTURE_META, _sample_texture)

func _fits_deadline(estimate_usec: int) -> bool:
	return _deadline_usec == 0 or Time.get_ticks_usec() + estimate_usec + DEADLINE_FRAME_GUARD_USEC <= _deadline_usec

func _process(_delta: float) -> void:
	if _stopped: return
	if departure_requested(get_tree()):
		cancel()
		return
	if _submission_allowed.is_valid() and not bool(_submission_allowed.call()): return
	if not _batch.is_empty():
		if _headless: _after_draw()
		if not _rendered: return
		_batch.clear()
		_batch_slots = 0
		for child: Node in _viewport.get_children():
			_viewport.remove_child(child)
			child.queue_free()
	var baseline_waiting := false
	for index: int in range(_retry_when_cached.size() - 1, -1, -1):
		var recipe: Dictionary = _retry_when_cached[index]
		var status := _dependency_status(recipe)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			baseline_waiting = baseline_waiting or not recipe.get("paid_cover", false)
			continue
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_resume_sample(recipe)
		else:
			_fail_sample(_key(_source, recipe), recipe, false)
		_retry_when_cached.remove_at(index)
	if _recipes.is_empty():
		if _retry_when_cached.is_empty(): cancel()
		return
	if int(_source.get_meta(SUBMITTED_FRAME_META, -1)) == Engine.get_process_frames(): return
	_rendered = false
	# Pending resources use no draw slots or covered budget. Use one
	# render-target configuration per batch.
	var next: Array[Dictionary] = preload("res://scripts/typed_arrays.gd").dictionaries([])
	var frame_usec: int = 0
	var setup_started_usec: int = Time.get_ticks_usec()
	var exhausted: bool = bool(_budget_root.get_meta(COVER_EXHAUSTED_META, false))
	var defer_paid: bool = exhausted
	var defer_added: bool = false
	for recipe: Dictionary in _recipes:
		var key := _key(_source, recipe)
		var failures: int = int(_failed.get(key, 0))
		if _warmed.has(key) or failures >= 2: continue
		var added: bool = recipe.get("paid_cover", false)
		var paid: bool = _bill_cover and added
		if not Sample.dependencies_cached(recipe):
			if _first_run_cover: break
			var status := _dependency_status(recipe)
			if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				_retry_when_cached.append(recipe)
				baseline_waiting = baseline_waiting or not added
				continue
			if status != ResourceLoader.THREAD_LOAD_LOADED:
				_fail_sample(key, recipe, false)
				continue
		var cost: int = Recipes.pipeline_slots(recipe)
		var estimate := _compile_estimate(recipe, added)
		if estimate > MAX_ATOMIC_DRAW_USEC:
			continue
		var combined_usec: int = frame_usec + estimate
		if not added and _batch.size() == 1 and _batch_reserved_usec == 0 \
				and not _slow_draws.has(_batch_recipe_name) and not _slow_draws.has(recipe["name"]):
			# Preserve release's observed floor-composite/atmosphere batch.
			var pair_usec: int = Recipes.baseline_pair_usec(_batch_recipe_name, recipe["name"])
			if pair_usec > 0: combined_usec = maxi(pair_usec, maxi(frame_usec, estimate))
		var waiting_for_baseline: bool = baseline_waiting and _idle_dependency_status.is_valid()
		if _first_run_cover and _batch.is_empty() and not _fits_deadline(estimate): break
		if not _fits_deadline(combined_usec) or (added and (defer_added or waiting_for_baseline)):
			defer_added = true
			next.append(recipe)
			continue
		if paid:
			# The reveal join belongs exclusively to baseline work. Its full
			# elapsed interval is charged separately by the transition.
			if _deadline_usec > 0: continue
			if defer_paid:
				if not exhausted: next.append(recipe)
				continue
			# Paid recipes own the frame so the measured interval can be
			# assigned to that recipe. Re-evaluate after the preceding draw.
			var reserved_usec: int = int(_budget_root.get_meta(COVER_RESERVED_META, 0))
			if not _batch.is_empty() or reserved_usec > 0:
				next.append(recipe)
				defer_paid = true
				continue
			var spent_usec: int = int(_budget_root.get_meta(COVER_SPENT_META, 0))
			var frame_elapsed_usec: int = Time.get_ticks_usec() - _last_present_usec \
				if not _headless and _quick_start_work_usec > 0 else 0
			var added_work_usec: int = _quick_start_work_usec if not _headless and not _budget_root.has_meta(COVER_SPILL_BILLED_META) else 0
			if spent_usec + reserved_usec + estimate + frame_elapsed_usec + added_work_usec > COVER_ALLOWANCE_USEC:
				if Recipes.cost_data()["defer_when_budget_short"].has(recipe["name"]): continue
				exhausted = true
				_budget_root.set_meta(COVER_EXHAUSTED_META, true)
				defer_paid = true
				continue
		if _batch_slots + cost > PIPELINE_SLOTS_PER_FRAME or not fits_frame(frame_usec, combined_usec - frame_usec) \
				or (not _batch.is_empty() and (_deadline_usec > 0 or not _matches_target(recipe) or _batch_reserved_usec > 0)):
			next.append(recipe)
			if paid: defer_paid = true
			defer_added = true
			continue
		var build_started_usec: int = Time.get_ticks_usec()
		var sample := Sample.build(recipe, _sample_texture)
		if not Sample.valid(sample, recipe):
			if sample != null: sample.free()
			if _first_run_cover:
				_fail_sample(key, recipe, false)
				break
			_fail_sample(key, recipe)
			if paid and not _headless:
				_charge_cover(_budget_root, Time.get_ticks_usec() - build_started_usec)
			continue
		if _batch.is_empty():
			_apply_target(recipe)
			_batch_recipe_name = recipe["name"]
		if sample.material != null: sample.material.resource_name = recipe["name"]
		Sample.watch_completion(sample)
		if paid:
			_bill_quick_start_work()
			_batch_begin_usec = _last_present_usec
			_batch_setup_started_usec = setup_started_usec
			_batch_reserved_usec = estimate
			_budget_root.set_meta(COVER_RESERVED_META, estimate)
		_viewport.add_child(sample)
		# Tree callbacks can request departure during add_child itself.
		if _stopped: return
		_batch[key] = {"sample": sample, "recipe": recipe}
		if paid:
			_batch_setup_usec = Time.get_ticks_usec() - _batch_setup_started_usec
			_batch_setup_started_usec = 0
		_batch_slots += cost
		frame_usec = combined_usec
	_recipes = next
	if not _batch.is_empty():
		_batch_estimate_usec = frame_usec
		_source.set_meta(SUBMITTED_FRAME_META, Engine.get_process_frames())
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _compile_estimate(recipe: Dictionary, added: bool) -> int:
	if _first_run_cover: return Recipes.first_run_usec(recipe)
	var estimate := Recipes.release_compile_usec(recipe) if _release_batches and (not added or _bill_cover) \
		else Recipes.estimated_compile_usec(recipe)
	return maxi(estimate, int(_slow_draws.get(recipe["name"], 0)))

func _matches_target(recipe: Dictionary) -> bool:
	return _msaa(_source, recipe) == _viewport.msaa_2d and _transparent(_source, recipe) == _viewport.transparent_bg \
		and _hdr(_source, recipe) == _viewport.use_hdr_2d and _filter(_source, recipe) == _viewport.canvas_item_default_texture_filter

func _apply_target(recipe: Dictionary) -> void:
	_viewport.msaa_2d = _msaa(_source, recipe)
	_viewport.use_hdr_2d = _hdr(_source, recipe)
	_viewport.transparent_bg = _transparent(_source, recipe)
	_viewport.canvas_item_default_texture_filter = _filter(_source, recipe)
	_viewport.canvas_item_default_texture_repeat = _source.canvas_item_default_texture_repeat
	_viewport.snap_2d_vertices_to_pixel = _source.snap_2d_vertices_to_pixel
	_viewport.snap_2d_transforms_to_pixel = _source.snap_2d_transforms_to_pixel

# ApplicationShutdown acknowledges the real draw before it emits the
# preparation signal that can stop and free this worker during reveal.
func _after_draw() -> void:
	var presented_usec: int = Time.get_ticks_usec()
	_last_present_usec = presented_usec
	if _batch.is_empty() or _stopped or _rendered: return
	_rendered = true
	var draw_usec: int = 0
	var frame_usec: int = 0
	if not _headless and _draw_started > 0:
		var compiled: int = _canvas_pipelines() - _pipeline_start
		draw_usec = presented_usec - _draw_started
		frame_usec = presented_usec - _batch_begin_usec
		# A shared draw cannot identify which recipe caused a slow compile.
		if compiled > 0 and _batch.size() == 1 and draw_usec > FRAME_ALLOWANCE_USEC:
			_slow_draws[_batch_recipe_name] = maxi(draw_usec, int(_slow_draws.get(_batch_recipe_name, 0)))
	_settle_reservation(draw_usec, frame_usec)
	_draw_started = 0
	# A presented frame alone cannot prove that a sample ran its draw.
	for key: String in _batch:
		var entry: Dictionary = _batch[key]
		if not is_instance_valid(entry["sample"]):
			_fail_sample(key, entry["recipe"])
			continue
		var sample: CanvasItem = entry["sample"]
		if Sample.draw_completed(sample):
			_warmed[key] = sample.material
			if _first_run_cover and entry["recipe"]["draw"] == "masked_exit":
				for name: String in Recipes.FIRST_RUN_EXIT_COMPONENTS:
					_warmed[_key(_source, {"name": name})] = sample.material
		else:
			_fail_sample(key, entry["recipe"])

func _dependency_status(recipe: Dictionary) -> ResourceLoader.ThreadLoadStatus:
	if not _idle_dependency_status.is_valid():
		return ResourceLoader.THREAD_LOAD_LOADED if Sample.dependencies_cached(recipe) else ResourceLoader.THREAD_LOAD_IN_PROGRESS
	var status := ResourceLoader.THREAD_LOAD_LOADED
	for path: String in Sample.dependencies(recipe):
		var dependency: ResourceLoader.ThreadLoadStatus = _idle_dependency_status.call(path)
		if dependency == ResourceLoader.THREAD_LOAD_IN_PROGRESS: status = dependency
		elif dependency != ResourceLoader.THREAD_LOAD_LOADED: return dependency
	return status

func _resume_sample(recipe: Dictionary) -> void:
	var index: int = 0
	if recipe.get("paid_cover", false):
		var rank: int = _paid_order.get(recipe["name"], _paid_order.size())
		while index < _recipes.size() and _paid_order.get(_recipes[index]["name"], -1) < rank:
			index += 1
	_recipes.insert(index, recipe)

func _fail_sample(key: String, recipe: Dictionary, retry: bool = true) -> void:
	var failures: int = int(_failed.get(key, 0)) + 1
	_failed[key] = failures
	if failures != 1: return
	var name: String = recipe["name"]
	if not _failed.has(name):
		_failed[name] = true
		push_warning("Canvas prewarm sample failed: " + name)
	if retry: _retry_when_cached.append(recipe)

func _settle_reservation(draw_usec: int, frame_usec: int = 0) -> void:
	if _batch_reserved_usec == 0: return
	_batch_reserved_usec = 0
	_budget_root.remove_meta(COVER_RESERVED_META)
	var build_usec: int = 0
	if not _headless:
		build_usec = Time.get_ticks_usec() - _batch_setup_started_usec if _batch_setup_started_usec > 0 else _batch_setup_usec
	_batch_setup_started_usec = 0
	_batch_setup_usec = 0
	var worker_usec: int = _cover_setup_usec if not _headless else 0
	# Charge the entire occupied presentation interval and any setup outside
	# it. If a batch was cancelled before drawing, charge only its setup.
	var outside_usec: int = clampi(_batch_begin_usec - _cover_setup_started_usec, 0, worker_usec) \
		if frame_usec > 0 else worker_usec
	var setup_usec: int = build_usec + worker_usec
	_cover_setup_usec = 0
	var charged_usec: int = maxi(frame_usec + outside_usec, draw_usec + setup_usec)
	_charge_cover(_budget_root, charged_usec)

func _bill_quick_start_work() -> void:
	if _headless or _quick_start_work_usec == 0 or _budget_root.has_meta(COVER_SPILL_BILLED_META): return
	_budget_root.set_meta(COVER_SPILL_BILLED_META, true)
	_charge_cover(_budget_root, _quick_start_work_usec)

static func _charge_cover(root: Window, usec: int) -> void:
	if usec <= 0: return
	var spent_usec: int = int(root.get_meta(COVER_SPENT_META, 0)) + usec
	root.set_meta(COVER_SPENT_META, spent_usec)
	if spent_usec >= COVER_ALLOWANCE_USEC: root.set_meta(COVER_EXHAUSTED_META, true)

func _cancel_reservation() -> void:
	var now: int = Time.get_ticks_usec()
	var drawing: bool = _draw_started > 0 and not _rendered
	_settle_reservation(now - _draw_started if drawing else 0, now - _batch_begin_usec if drawing else 0)

func _exit_tree() -> void:
	_cancel_reservation()

func cancel() -> void:
	if _stopped: return
	_cancel_reservation()
	_stopped = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	set_process(false)
	queue_free()
