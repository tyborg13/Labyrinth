extends RefCounted

const Skills = preload("res://scripts/skill_tree_library.gd")
const Floating = preload("res://scripts/floating_combat_text.gd")
const Lightning = preload("res://scripts/battlefield_rules/playback.gd")

# The relic trigger in this revision supplies an audio cue. The board's
# existing effect popup supplies the closest available stand-in icon flash.
const TODO_DESIGN_RELIC_TRIGGER_FLASH: String = Floating.KIND_EFFECT

var revision: int = 0
var groups: Array[Dictionary]
var started_usec: int = 0

func reset(state: Dictionary = {}) -> void:
	revision = int(state.get("skill_event_revision", 0))
	groups.clear()
	started_usec = 0

# Reuse the existing icon popup renderer and combat presentation clock.
# Read resolved display snapshots so preview simulations never submit feedback.
func decorate(scene: Node, state: Dictionary, presentation: Dictionary) -> void:
	var latest: int = int(state.get("skill_event_revision", 0))
	if latest <= revision and groups.is_empty():
		return
	var now: int = scene._combat_pacing.presentation_usec()
	if groups.is_empty():
		started_usec = now
	var elapsed: float = float(now - started_usec) / 1000000.0
	if latest > revision:
		var entries: Array[Dictionary]
		for event: Dictionary in state.get("skill_events", []):
			if int(event.get("revision", 0)) <= revision or str(event.get("activation", "")) != "triggered":
				continue
			var id: String = str(event["skill_id"])
			entries.append({"kind": TODO_DESIGN_RELIC_TRIGGER_FLASH, "tile": state["player"]["pos"], "unit_anchor_key": "player", "icon": Skills.icon_key(id), "text": "", "skill_id": id})
			print_verbose("SKL02 SKILL_FLASH %s %d" % [id, event["revision"]])
		revision = latest
		if not entries.is_empty():
			groups.append(Floating.timeline_group(entries, elapsed))
	if elapsed >= Floating.timeline_duration(groups):
		groups.clear()
		return
	var texts: Array = (presentation.get("floating_texts", []) as Array).duplicate()
	texts.append_array(Floating.animate_timeline(groups, elapsed, scene._reduced_motion_enabled()))
	presentation["floating_texts"] = texts

static func animate_turn_start(scene: Node, animated: Dictionary, step: Dictionary) -> void:
	var run_generation: int = scene._run_load_generation
	var before: Dictionary = step["before"]
	var after: Dictionary = step["after"]
	if step["skill_id"] == "stormwall":
		await scene._animate_player_action_step(before, after, "", step["action"], step["target"])
		if run_generation != scene._run_load_generation: return
		animated.assign(after.duplicate(true))
		return
	scene._burst_playback.prepare(before, after)
	if step["skill_id"] == "thunderhead" and not (step["tiles"] as Array).is_empty():
		await Lightning.animate_lightning(scene, before, after, step)
	else:
		await scene._animate_surface_change(before, after)
	if run_generation != scene._run_load_generation: return
	await scene._animate_defeats_and_terrain_destruction(before, after)
	if run_generation != scene._run_load_generation: return
	animated.assign(after.duplicate(true))
