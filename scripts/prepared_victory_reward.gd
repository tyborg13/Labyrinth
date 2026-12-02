extends RefCounted

# Prepare only the already-committed offer, under its final hidden host. Reveal
# changes visibility/process inheritance without re-entering hundreds of nodes.
# No engine roll, state commit, animation delay or speculative gameplay occurs.
const Frames = preload("res://scripts/encounter_asset_preparation.gd")
const Glyphs = preload("res://scripts/ui_glyph_preparation.gd")
const Sequence = preload("res://scripts/post_combat_reward_sequence.gd")
var _revision: int = 0
var _stack: VBoxContainer
var _inputs: Dictionary = {}
var _ready: bool = false
var _title: String = ""

func cancel() -> void:
	_revision += 1
	_ready = false
	_title = ""
	_inputs.clear()
	if is_instance_valid(_stack):
		if _stack.get_parent() != null: _stack.get_parent().remove_child(_stack)
		_stack.queue_free()
	_stack = null

func schedule(scene: Control, state: Dictionary) -> void:
	cancel()
	if str(state.get("mode", "")) != "reward": return
	_prepare.call_deferred(weakref(scene), state, _revision)

func can_adopt(scene: Control) -> bool:
	return _ready and is_instance_valid(_stack) and not _stack.is_queued_for_deletion() and _stack.get_parent() == scene._relic_choice_bar and str(scene._run_state.get("mode", "")) == "reward" and _inputs == inputs_for(scene, scene._run_state)

func adopt(scene: Control, _destination: Control) -> bool:
	if not can_adopt(scene):
		cancel()
		return false
	_stack.process_mode = Node.PROCESS_MODE_INHERIT
	_stack.show()
	_stack = null
	cancel()
	return true

func title_prepared(scene: Control, title: String) -> bool:
	return _title == title and can_adopt(scene)

static func inputs_for(scene: Control, state: Dictionary) -> Dictionary:
	if scene._run_engine.is_dragon_reward(state):
		return {"dragon": (state["pending_reward"] as Dictionary).duplicate(true),
			"size": scene.get_viewport_rect().size, "scale": scene.get_window().content_scale_factor}
	var reward: Dictionary = state.get("pending_reward", {})
	var cards: Array = reward.get("cards", [])
	var current_definitions: Dictionary = {}
	var ownership: Dictionary = {}
	for card_id: String in cards:
		current_definitions[card_id] = scene._card_def(card_id).duplicate(true)
		ownership[card_id] = scene._reward_card_choice_context(card_id, state)
	return {
		"cards": cards.duplicate(true), "definitions": current_definitions, "ownership": ownership,
		"deck_element": scene._reward_deck_caption_element(state),
		"heal": maxi(0, int(reward.get("heal_amount", 0))),
		"hp": int(state.get("player_hp", 0)), "max_hp": int(state.get("player_max_hp", 0)),
		"viewport": scene.get_viewport_rect().size,
		"card_size": scene._reward_choice_card_size(cards.size(), int(reward.get("heal_amount", 0)) > 0),
		"scale": scene.get_window().content_scale_factor,
		"oversampling": scene.get_viewport().get_oversampling(),
		"settings": scene._settings.duplicate(true), "skin": scene._ui_skin,
		"ui_root": scene.ui_root, "theme": scene.ui_root.theme,
	}

func _active(owner: WeakRef, revision: int) -> bool:
	var scene: Variant = owner.get_ref()
	return revision == _revision and is_instance_valid(scene) and scene.is_inside_tree() and not scene.is_queued_for_deletion() and (_stack == null or (is_instance_valid(_stack) and not _stack.is_queued_for_deletion()))

func _prepare(owner: WeakRef, state: Dictionary, revision: int) -> void:
	if not _active(owner, revision): return
	var scene: Control = owner.get_ref()
	var tree: SceneTree = scene.get_tree()
	await Frames.present_frame(tree)
	if not _active(owner, revision): return
	var dragon: bool = scene._run_engine.is_dragon_reward(state)
	var reward: Dictionary = state.get("pending_reward", {})
	if not dragon and reward.get("cards", []).is_empty() and int(reward.get("heal_amount", 0)) <= 0: return
	_inputs = inputs_for(scene, state)
	var jobs: Array[Callable]
	_stack = scene._build_dragon_reward_stack(state, true) if dragon else scene._build_reward_choice_stack(scene._relic_choice_bar, state, jobs, _inputs["definitions"])
	_stack.process_mode = Node.PROCESS_MODE_DISABLED
	for job: Callable in jobs:
		await Frames.present_frame(tree)
		if not _active(owner, revision): return
		var started: int = Time.get_ticks_usec() if scene._runtime_performance_instrumentation_enabled else 0
		job.call()
		scene._record_runtime_performance_phase("victory_reward_preparation", started)
	if not _active(owner, revision): return
	var row: Control = _stack.get_node_or_null("RewardCardRow")
	if row != null:
		for slot: Control in row.get_children():
			if not slot.get_meta("reward_reveal_prepared", false): Sequence.prepare_card_slot(slot, scene.CARD_BACK_TEXTURE_PATH)
	var actions: Control = _stack.find_child("RewardSecondaryActions", true, false)
	if actions != null and not actions.get_meta("reward_reveal_prepared", false): Sequence.prepare_secondary_actions(actions)
	# The shared overlay stays hidden during VICTORY. Compose the title and
	# its glyphs before the reveal uses it, along with the scheduled cards.
	_title = "DRAGON VANQUISHED" if dragon else scene.REWARD_CHOICE_TITLE_TEXT
	if not scene._relic_choice_overlay.visible:
		scene._set_relic_choice_title(_title, "reward")
	else:
		_title = ""
	_ready = true
	await Glyphs.prepare_hidden_controls_for(scene, scene._relic_choice_overlay,
		Frames.present_frame.bind(tree), _active.bind(owner, revision), true, "preparation:victory_reward")
