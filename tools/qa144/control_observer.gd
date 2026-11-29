extends "res://scripts/run_scene.gd"
## Capture production call arguments and direct results in the focused cases.

var qa144_emit: Callable

func _animate_turn_order_transition(
	before_order: Array[Dictionary],
	after_order: Array[Dictionary],
	defeated_actor_keys: Dictionary = {}
) -> void:
	if qa144_emit.is_valid() and not defeated_actor_keys.is_empty():
		qa144_emit.call("rail_transition", {"frame": Engine.get_process_frames(),
			"defeated": defeated_actor_keys.keys(), "victory_visible": _post_combat_victory_overlay.visible,
			"before": before_order.map(_actor_key_for_observation), "after": after_order.map(_actor_key_for_observation)})
	await super._animate_turn_order_transition(before_order, after_order, defeated_actor_keys)

func _persist_run_state_snapshot(run_state: Dictionary, hold_for_animation: bool, boundary: String) -> Dictionary:
	var result: Dictionary = super._persist_run_state_snapshot(run_state, hold_for_animation, boundary)
	if qa144_emit.is_valid() and run_state.get("mode") in ["reward", "treasure"]:
		qa144_emit.call("snapshot_return", {"frame": Engine.get_process_frames(), "boundary": boundary,
			"saved": result.get("saved"), "mode": run_state.get("mode")})
	return result

func _actor_key_for_observation(entry: Dictionary) -> String:
	return str(entry.get("actor_key", ""))
