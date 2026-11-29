extends "res://tools/qa152/committed_lifetime.gd"
## Draw-emission orderings distilled from the qa-152 round-2 review.

const NO_DRAW_FRAMES := 4
const WARM_FRAMES := 60
const SLICE_PHASE := "pass_preview_warm_slice_total"

func _run() -> void:
	if not await _setup_fixture() or not await _prepare_next_turn():
		quit(2)
		return
	_scene.set_runtime_performance_instrumentation_enabled(true)
	Witness.hold_after_turn_setup(_scene._combat_engine)
	process_frame.disconnect(_headless_frame)
	_clear_forecasts()
	await _cancel_during_draw()
	await _replace_during_draw()
	await _cancel_without_draws()
	_scene.queue_free()
	for frame: int in range(RETIRE_FRAMES): await process_frame
	print("QA152 WARM RESULT: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)

func _cancel_during_draw() -> void:
	await process_frame
	_compete_then_change(false)
	_scene._schedule_pass_preview_cache_warm(true)
	RenderingServer.frame_post_draw.emit()
	_check_retired("after_cancel_pulse")
	for frame: int in range(NO_DRAW_FRAMES): await process_frame
	_check_retired("after_cancel_draws_stopped")
	_scene._cancel_pass_preview_cache_warm()

func _replace_during_draw() -> void:
	await process_frame
	_compete_then_change(true)
	_scene._schedule_pass_preview_cache_warm(true)
	RenderingServer.frame_post_draw.emit()
	var waiters: int = _waiters()
	var callbacks: int = _draw_callbacks()
	var cursor_empty: bool = _scene._pass_preview_warm_cursor.is_empty()
	print("QA152 WARM cancel_replace waiters=%d callbacks=%d cursor_empty=%s" % [waiters, callbacks, cursor_empty])
	if waiters != 1 or callbacks != 1 or not cursor_empty: _failures += 1

	var key: String = _scene._pass_preview_warm_key
	var pending: bool = false
	var max_slices: int = 0
	var duplicate_slices: int = 0
	for frame: int in range(WARM_FRAMES):
		await process_frame
		var before: int = _slice_count()
		RenderingServer.frame_post_draw.emit()
		var after: int = _slice_count()
		RenderingServer.frame_post_draw.emit()
		max_slices = maxi(max_slices, _slice_count() - before)
		duplicate_slices += _slice_count() - after
		pending = pending or not _pending_turn_ids(true).is_empty()
		if not _scene._pass_preview_warm_active: break

	var published: bool = _scene._pass_preview_cache.has(key)
	print("QA152 WARM same_frame max_slices=%d duplicate_slices=%d pending=%s published=%s" % [
		max_slices, duplicate_slices, pending, published])
	if max_slices != 1 or duplicate_slices != 0 or not pending or not published: _failures += 1
	_check_retired("replacement_completed")

func _cancel_without_draws() -> void:
	_clear_forecasts()
	_scene._schedule_pass_preview_cache_warm(true)
	var pending: bool = false
	for frame: int in range(WARM_FRAMES):
		await process_frame
		RenderingServer.frame_post_draw.emit()
		pending = not _pending_turn_ids(true).is_empty()
		if pending: break
	print("QA152 WARM draws_stopped pending_before_cancel=%s" % pending)
	if not pending: _failures += 1
	_scene._cancel_pass_preview_cache_warm()
	for frame: int in range(NO_DRAW_FRAMES): await process_frame
	_check_retired("cancelled_without_draws")

func _compete_then_change(replace: bool) -> void:
	await _scene._next_enemy_round_preparation_frame()
	_scene._cancel_pass_preview_cache_warm()
	if replace: _scene._schedule_pass_preview_cache_warm(true)

func _check_retired(label: String) -> void:
	var waiters: int = _waiters()
	var callbacks: int = _draw_callbacks()
	var active: bool = _scene._pass_preview_warm_active
	var cursor_empty: bool = _scene._pass_preview_warm_cursor.is_empty()
	print("QA152 WARM %s active=%s waiters=%d callbacks=%d cursor_empty=%s" % [
		label, active, waiters, callbacks, cursor_empty])
	if active or waiters != 0 or callbacks != 0 or not cursor_empty: _failures += 1

func _waiters() -> int:
	return _scene._pass_preview_warm_frame.get_connections().size()

func _draw_callbacks() -> int:
	var count: int = 0
	for connection: Dictionary in RenderingServer.frame_post_draw.get_connections():
		var callback: Callable = connection["callable"]
		if callback.get_object() == _scene and callback.get_method() == &"_resume_pass_preview_cache_warm":
			count += 1
	return count

func _slice_count() -> int:
	return _scene._runtime_performance_counts.get(SLICE_PHASE, 0)

func _clear_forecasts() -> void:
	_scene._pass_preview_cache.clear()
	_scene._pass_preview_cache_order.clear()
	_scene._combat_forecast_cache.clear()
