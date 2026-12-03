extends RefCounted
## Records panels after their first uncovered frame and dialogue after its
## fully revealed final line. Rebuilds and checkpoint resumes reuse their visit.

const Dialogue = preload("res://scripts/dialogue_engine.gd")
const Table = preload("res://scripts/npc_line_table.gd")
const Memory = preload("res://scripts/npc_line_memory.gd")
const Profile = preload("res://scripts/progression_store.gd")
const Shutdown = preload("res://scripts/application_shutdown.gd")

static func visit_key(state: Dictionary, npc: String) -> String:
	return "%d|%d|%s|%d|%s" % [int(state.get("run_index", 0)), int(state.get("seed", 0)),
		state.get("current_room", Vector2i.ZERO), int(state.get("turns_spent", 0)), npc]

var _covered: bool = false
var _resuming: bool = false
var _paint_pending: bool = false
var _queued: Dictionary = {}
var _dialogue: Dictionary = {}
var dialogue_recorded: bool = false
var _panels: Dictionary = {}

func cover() -> void:
	_covered = true

func resume_panels(resuming: bool) -> void:
	_resuming = resuming

func reveal(scene: Control) -> void:
	_covered = false
	_watch_paint(scene)

func reset_visit() -> void:
	_panels.clear()
	_queued.clear()
	forget_dialogue()

func forget_panel(npc: String) -> void:
	_panels.erase(npc)
	_queued.erase(npc)

func forget_dialogue() -> void:
	_dialogue.clear()
	_queued.erase("dialogue")
	dialogue_recorded = false

func prepare_dialogue(pick: Dictionary, state: Dictionary, automatic: bool, recorded: bool) -> void:
	forget_dialogue()
	dialogue_recorded = recorded
	if pick.is_empty() or recorded: return
	var key: String = visit_key(state, pick["npc"]) if automatic else ""
	_dialogue = {"pick": pick, "key": key}

func show_shop(scene: Control) -> void:
	var shop: Control = scene._scavenger_shop_view
	var pick: Dictionary = _panel_pick(scene, "scavenger", _panel_text_is_visible.bind(shop, &"_dialogue_words"), true)
	shop.show_dialogue(pick)

func show_workshop(scene: Control) -> void:
	var workshop: Control = scene._graftwright_view
	if not workshop.greeting_visible(): return
	var pick: Dictionary = _panel_pick(scene, "graftwright", _panel_text_is_visible.bind(workshop, &"_greeting_body"))
	workshop.show_greeting(Table.plain_text(pick.get("lines", [])))

static func _panel_text_is_visible(panel: Variant, field: StringName) -> bool:
	return is_instance_valid(panel) and text_is_visible(panel.get(field))

func _panel_pick(scene: Control, npc: String, visible: Callable, shop_panel: bool = false) -> Dictionary:
	var state: Dictionary = scene._run_state
	var key: String = visit_key(state, npc)
	var current: Dictionary = _panels.get(npc, {})
	if current.get("key") == key: return current["pick"]
	var pin: String = key if _resuming else ""
	var pick: Dictionary = Dialogue.greeting(npc, state, scene._progression, pin, shop_panel)
	_panels[npc] = {"key": key, "pick": pick}
	_queue(scene, npc, pick, key, visible)
	return pick

func final_line_ready(scene: Control, body: RichTextLabel) -> void:
	if _dialogue.is_empty(): return
	_queue(scene, "dialogue", _dialogue["pick"], _dialogue["key"], _final_line_is_visible.bind(body))
	_dialogue.clear()

static func _final_line_is_visible(body: Variant) -> bool:
	return text_is_visible(body) and body.visible_characters == -1 and not body.get_parsed_text().is_empty()

func _queue(scene: Control, slot: String, pick: Dictionary, key: String, visible: Callable) -> void:
	if pick.is_empty(): return
	_queued[slot] = {"pick": pick, "key": key, "visible": visible}
	_watch_paint(scene)

func _watch_paint(scene: Control) -> void:
	if _paint_pending or _covered or _queued.is_empty() or not scene.is_inside_tree(): return
	_paint_pending = true
	# The real renderer reports the frame with the eligible text. The
	# dummy renderer has no draw signal, so use the next frame in headless proof.
	if DisplayServer.get_name() == "headless":
		scene.get_tree().process_frame.connect(_painted.bind(weakref(scene)), CONNECT_ONE_SHOT)
	else:
		RenderingServer.frame_post_draw.connect(_painted.bind(weakref(scene)), CONNECT_ONE_SHOT)

func _painted(scene_ref: WeakRef) -> void:
	_paint_pending = false
	var scene: Control = scene_ref.get_ref()
	if not is_instance_valid(scene) or not scene.is_inside_tree() or scene.is_queued_for_deletion(): return
	if scene._leaving_tree or scene._initial_loading_cancelled or Shutdown.departure_requested(scene.get_tree()): return
	if not _covered and not is_instance_valid(scene._section_transition) and scene._room_entry.phase.is_empty():
		for slot: String in _queued.keys():
			if slot != "dialogue" and scene._controller_modal_visible(slot == "graftwright"): continue
			var pending: Dictionary = _queued[slot]
			if pending["visible"].call():
				_queued.erase(slot)
				var saved: bool = shown(scene, pending["pick"], pending["key"])
				if slot == "dialogue": dialogue_recorded = saved
		_resuming = false
	# Bind the next draw outside the one-shot draw signal currently emitting.
	_retry_paint.call_deferred(scene_ref)

func _retry_paint(scene_ref: WeakRef) -> void:
	var scene: Control = scene_ref.get_ref()
	if scene != null: _watch_paint(scene)

static func text_is_visible(body: Variant) -> bool:
	if not is_instance_valid(body) or not body.is_visible_in_tree() or body.self_modulate.a <= 0.0:
		return false
	var item: CanvasItem = body
	while item != null:
		if item.modulate.a <= 0.0: return false
		item = item.get_parent() as CanvasItem
	return true

static func shown(scene: Control, pick: Dictionary, key: String = "") -> bool:
	if pick.is_empty(): return false
	var profile: Dictionary = scene._progression
	var state: Dictionary = scene._run_state
	var run_index: int = int(state.get("run_index", profile.get("run_counter", 0)))
	var level: int = int(profile.get("level", 1))
	var effects: Dictionary = _effect_fields(Table.owned_effects(pick))
	var saved: bool = _save(scene, effects, Memory.shown_fields.bind(pick, run_index, level, key))
	if effects.has(Profile.UMBRA_WARNING_SEEN_KEY):
		# A failed warning profile write can still be recovered from the
		# committed run checkpoint, as in the released warning path.
		if not saved: _install(scene, effects)
		scene._persist_committed_boundary("umbra_warning_seen")
	elif saved and effects.has(Profile.EMACIATED_AWAKENING_SEEN_KEY):
		scene._persist_committed_boundary("emaciated_awakening_seen")
	elif saved and effects.has(Profile.EMACIATED_FIRST_MEETING_SEEN_KEY):
		scene._persist_committed_boundary("emaciated_first_meeting_seen")
	return saved

static func _effect_fields(effects: Array) -> Dictionary:
	var fields: Dictionary = {}
	for effect: String in effects:
		match effect:
			"mark_emaciated_awakening_seen": fields[Profile.EMACIATED_AWAKENING_SEEN_KEY] = true
			"mark_emaciated_first_meeting_seen": fields[Profile.EMACIATED_FIRST_MEETING_SEEN_KEY] = true
			"mark_umbra_warning_seen":
				fields[Profile.UMBRA_WARNING_AVAILABLE_RUN_KEY] = 0
				fields[Profile.UMBRA_WARNING_SEEN_KEY] = true
	return fields

static func _save(scene: Control, fields: Dictionary, derive: Callable) -> bool:
	var state: Dictionary = scene._run_state
	if not state.get("progression") is Dictionary: return false
	var updated: Dictionary = fields.duplicate()
	if bool(state.get("debug_boss_run", false)):
		updated.merge(derive.call(scene._progression), true)
	elif not scene._save_live_profile_fields(fields, "", _derive.bind(derive, updated)):
		return false
	_install(scene, updated)
	return true

static func _derive(profile: Dictionary, derive: Callable, updated: Dictionary) -> Dictionary:
	var fields: Dictionary = derive.call(profile)
	updated.merge(fields, true)
	return fields

static func _install(scene: Control, fields: Dictionary) -> void:
	scene._progression.merge(fields.duplicate(true), true)
	if scene._run_state.get("progression") is Dictionary:
		scene._run_state["progression"].merge(fields.duplicate(true), true)
