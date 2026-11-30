extends "res://scripts/run_scene.gd"
## Observe the live dispatcher without substituting a banner or an action adapter.

const LobView = preload("res://scripts/enemy_mechanics/lob_view.gd")
const MORTAR: String = "slag_mortar"

var round_index: int = 0
var titles: Array[Dictionary]
var mortar_steps: Array[Dictionary]
var intent_count: int = 0
var capture_intent: Callable
var _slice_state: Dictionary = {}
var _last_title_step: Dictionary = {}

func _animate_enemy_phase_steps(animated_state: Dictionary, steps: Array, resolved_state: Dictionary = {}, player_turn_before_state: Dictionary = {}) -> void:
	var previous: Dictionary = _slice_state
	_slice_state = animated_state
	for step: Dictionary in LobView.caption_steps(steps):
		var kind: String = str(step.get("kind", ""))
		if kind == "intent": intent_count += 1
		var actor: Dictionary = _animation_actor_unit(animated_state, str(step.get("source_actor_key", step.get("actor_key", ""))))
		if actor.get("type") != MORTAR: continue
		mortar_steps.append({
			"round": round_index, "kind": kind, "label": step.get("label", ""),
			"mechanic": step.get("en04_mechanic", ""), "geometry": step.get("lob_geometry", {}),
			"burst_tiles": step.get("burst_tiles"),
		})
	await super._animate_enemy_phase_steps(animated_state, steps, resolved_state, player_turn_before_state)
	_slice_state = previous

func _set_action_banner(text: String) -> void:
	super._set_action_banner(text)
	var step: Dictionary = _hero_facing.enemy_step
	if _slice_state.is_empty() or step.get("kind") != "intent" or is_same(step, _last_title_step): return
	_last_title_step = step
	var actor_key: String = str(step.get("actor_key", ""))
	var actor: Dictionary = _animation_actor_unit(_slice_state, actor_key)
	var type: String = str(actor.get("type", ""))
	var intent: String = str(step.get("intent_id", actor.get("intent", {}).get("id", "")))
	var row: Dictionary = {"round": round_index, "actor": type, "actor_key": actor_key, "intent": intent, "title": action_banner.text}
	if type == MORTAR: row["geometry"] = step.get("lob_geometry", {})
	titles.append(row)
	print("FEL56 TITLE actor=%s intent=%s title=%s" % [type, intent, JSON.stringify(action_banner.text)])
	if type == MORTAR and capture_intent.is_valid(): capture_intent.call(intent, action_banner.text)
