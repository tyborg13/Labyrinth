extends RefCounted
## Proof-only timing control. Keep the real sliced resolver on its pending
## enemy turn after setup so the next process-frame sample can observe it.

static func hold_after_turn_setup(engine: RefCounted) -> void:
	engine.set_runtime_performance_instrumentation_enabled(true)
	engine.set_runtime_performance_interval_sink(_hold_slice.bind(engine.ENEMY_PREVIEW_BUDGET_USEC))

static func _hold_slice(phase: String, _started: int, _ended: int, _overhead: bool, budget_usec: int) -> void:
	if phase == "engine_enemy_turn_setup_total":
		OS.delay_usec(budget_usec)
