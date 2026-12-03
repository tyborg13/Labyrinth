extends RefCounted

const KeyBindings = preload("res://scripts/key_bindings.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Router = preload("res://scripts/input_router.gd")
const Glyph = preload("res://scripts/input_glyph.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Transition = preload("res://scripts/section_transition.gd")
const Intro = preload("res://scripts/section_map_intro.gd")
const Run = preload("res://scripts/run_engine.gd")
const TypedArrays = preload("res://scripts/typed_arrays.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const DEPARTURE_PRESENTATION_KEY: String = "departure_room_presentation"

# Later section thresholds currently have no NPC/narration. The owner supplies
# any opening script here; an empty script preserves their existing map handoff.
const TODO_DESIGN_SECTION_START_NARRATION: Dictionary = {}
const PATH_HINT: String = "Choose your path on the map"
const HINT_ACTION_ROW_GAP: float = 16.0
const HINT_BOTTOM_GAP: float = 72.0
const HINT_FONT_SIZE: int = 17

class MapHintGlyph extends Glyph:
	func _ready() -> void:
		super._ready()
		var router: Node = get_node_or_null("/root/InputRouter")
		if router != null: router.controller_family_changed.connect(_refresh_family)
	func _refresh_family(next_family: String) -> void:
		configure(Router.ACTION_MAP, next_family)

var _opening_dialogue: bool = false
var _pending_visit: String = ""
var _presented_visits: Dictionary = {}
var _hint_visit: String = ""
var _hint: PanelContainer
var _hint_row: HBoxContainer
var _label: Label
var _glyph: Control
var _intro: Node
var _resume_presentation: Dictionary = {}

func reset() -> void:
	if is_instance_valid(_intro): _intro.cancel()
	_intro = null
	_opening_dialogue = false
	_pending_visit = ""
	_presented_visits.clear()
	_hint_visit = ""
	_resume_presentation.clear()
	if is_instance_valid(_hint): _hint.hide()

func capture_departure(host: Node, state: Dictionary) -> void:
	if str(state.get("mode", "")) != "room": return
	var scrim: Control = host.get("_large_map_scrim")
	if Graph.enabled(state) and scrim != null and scrim.visible:
		state[DEPARTURE_PRESENTATION_KEY] = {"map_open": true}
	elif host.get("_dialogue_active") and host.get("_dialogue_automatic"):
		var dialogue: Dictionary = host.get("_dialogue_script")
		var id: String = str(dialogue.get("id", ""))
		var line: int = host.get("_dialogue_line_index")
		if not id.is_empty() and line >= 0:
			var presentation: Dictionary = {"dialogue_id": id, "line_index": line}
			var entry: String = str(dialogue.get("npc_line_pick", {}).get("id", ""))
			if not entry.is_empty():
				presentation["npc_line_id"] = entry
				presentation["npc_line_recorded"] = host.get("_npc_greeting").dialogue_recorded
			state[DEPARTURE_PRESENTATION_KEY] = presentation

func load_departure(state: Dictionary) -> void:
	var presentation: Variant = state.get(DEPARTURE_PRESENTATION_KEY)
	state.erase(DEPARTURE_PRESENTATION_KEY)
	if presentation is Dictionary: _resume_presentation = presentation

func take_resume_presentation() -> Dictionary:
	var presentation := _resume_presentation
	_resume_presentation = {}
	return presentation

func resume_entry(presentation: Dictionary, coord: Vector2i) -> String:
	if presentation.has("npc_line_id"): return str(presentation["npc_line_id"])
	var room_id: String = "room_%d_%d" % [coord.x, coord.y]
	var released: String = str(presentation.get("dialogue_id", ""))
	match released:
		"emaciated_awakening": return "em_awakening"
		"emaciated_first_meeting": return "em_first_meeting"
	if released == room_id + "_emaciated_man": return "em_return"
	if released == room_id + "_scavenger": return "scavenger_default"
	if released == room_id + "_emaciated_man_umbra_warning": return "em_umbra_warning"
	return ""

func resumes_dialogue(presentation: Dictionary, dialogue: Dictionary) -> bool:
	var entry: String = str(presentation.get("npc_line_id", ""))
	return not entry.is_empty() and dialogue.get("npc_line_pick", {}).get("id") == entry

func resumed_dialogue_line(presentation: Dictionary, dialogue: Dictionary) -> int:
	if not resumes_dialogue(presentation, dialogue): return 0
	var line: Variant = presentation.get("line_index")
	return line if line is int and line >= 0 and line < (dialogue.get("lines", []) as Array).size() else 0

func opening_dialogue(room: Dictionary, dialogue: Dictionary) -> Dictionary:
	return TODO_DESIGN_SECTION_START_NARRATION if dialogue.is_empty() and str(room.get("type", "")) == "start" else dialogue

func dialogue_started(host: Node, dialogue: Dictionary) -> void:
	_opening_dialogue = str(dialogue.get("npc_id", "")) == "emaciated_man" and _first_visit(host)
	refresh_hint(host)

func dialogue_closed(host: Node) -> void:
	if not _opening_dialogue: return
	_opening_dialogue = false
	_pending_visit = _visit(host)
	# A deliberate new conversation/service can follow a dismissed map. It is
	# another handoff; ordinary refreshes still cannot repeat the consumed request.
	host.set("_section_map_presented_key", "")
	host.call("_queue_section_map_presentation")

func allows_auto_open(host: Node, prospective: Dictionary = {}) -> bool:
	var state: Dictionary = host.get("_run_state") if prospective.is_empty() else prospective
	if next_section_destination(state, host.get("_run_engine")) != Graph.INVALID: return false
	if not _first_visit_state(state): return true
	# The generic post-encounter scheduler must not open behind narration or
	# bypass the service overlay. Its existing modal gate handles level-up.
	for npc: Dictionary in host.get("_run_engine").room_metadata(state, state.get("current_room")).get("npcs", []):
		if str(npc.get("id", "")) == "emaciated_man":
			return _pending_visit == _visit_state(state)
	return true

# Predict only presentation eligibility; do not move, claim or save the run.
func transition_opens_map(host: Node, destination: Vector2i) -> bool:
	var prospective: Dictionary = Transition.claimed_state(host.get("_run_state"))
	prospective["current_room"] = destination
	return allows_auto_open(host, prospective)

func present_transition_map(host: Node) -> void:
	_present_map(host, true)

func resume_open_map(host: Node) -> void:
	# The section was consumed when this map first opened. The normal open
	# path restores the centered, unlocked view and refreshes tutorial input.
	_present_map(host, false)

func _present_map(host: Node, after_transition: bool) -> void:
	var state: Dictionary = host.get("_run_state")
	host.set("_section_map_presented_key", "%s:%s" % [str(state.get("current_room")), str(state.get("mode"))])
	map_presented(host)
	host.call("_open_large_map", false, after_transition)

func begin_intro(host: Control, after_transition: bool) -> void:
	var state: Dictionary = host.get("_run_state")
	if not Graph.enabled(state) or not state.has(Run.MAP_INTRO_SECTIONS_KEY): return
	var section_index: int = Graph.active_section(state)
	var seen: Array[int] = TypedArrays.integers(state[Run.MAP_INTRO_SECTIONS_KEY])
	if seen.has(section_index): return
	var panel: Control = host.get("_large_map_view")
	var info: Dictionary = Graph.section(state, section_index)
	if panel == null or info.is_empty(): return
	# Opening consumes the introduction even if the run is saved before it ends.
	seen.append(section_index)
	state[Run.MAP_INTRO_SECTIONS_KEY] = seen
	_intro = Intro.new()
	_intro.name = "SectionMapIntro"
	panel.add_child(_intro)
	_intro.begin(host, panel, info, after_transition, _finish_intro.bind(host))

func refresh_open_map(host: Node) -> void:
	if str(host.get("_guided_tutorial_phase_id")) == Tutorial.PHASE_CHOOSE_PATH:
		host.call("_refresh_contextual_combat_tutorial")
	refresh_hint(host)
	var panel: Control = host.get("_large_map_view")
	if panel != null and panel.call("intro_input_locked"):
		var navigation_hint: Control = host.get("_large_map_navigation_hint")
		if navigation_hint != null: navigation_hint.hide()
		return
	host.call("_refresh_large_map_navigation_hint")
	host.call_deferred("_focus_large_map_for_controller", int(host.get("_combat_focus_input_revision")))

func _finish_intro(payload: Dictionary, host: Node) -> void:
	var context: Dictionary = host.call("_analytics_context_from_states", host.get("_run_state"), host.get("_combat_state"))
	host.get("_analytics_store").write_event("section_map_intro", context, payload)
	refresh_open_map(host)
	host.call("_schedule_controller_modal_refresh")

# A claimed dragon milestone is already durable in the cleared boss room.
# Resume uses the same destination check without consuming/reissuing rewards.
static func next_section_destination(state: Dictionary, engine: RefCounted) -> Vector2i:
	# Recover saves written after the older failure path had already restored an
	# empty reward screen. The cleared-boss and unentered-section gates below
	# still validate the actual continuation before any migration or movement.
	var empty_reward: bool = str(state.get("mode", "")) == "reward" and (state.get("pending_reward", {}) as Dictionary).is_empty()
	var claimed: Dictionary = Transition.claimed_state(state) if state.has(Transition.CLAIMED_REWARD_KEY) or empty_reward else state
	if not Graph.enabled(claimed) or str(claimed.get("mode", "")) != "room": return Graph.INVALID
	var current: Dictionary = Graph.room(state, state.get("current_room", Graph.INVALID))
	if str(current.get("type", "")) != "boss" or not bool(current.get("cleared", false)): return Graph.INVALID
	var index: int = int(current.get("section_index", -1)) + 1
	var info: Dictionary = Graph.section(state, index)
	if info.is_empty() or bool(info.get("entered", false)): return Graph.INVALID
	var destination: Vector2i = info.get("entry", Graph.INVALID)
	return destination if engine.available_moves(claimed).has(destination) else Graph.INVALID

static func transition_entry(state: Dictionary, engine: RefCounted, destination: Vector2i, entry: String) -> Dictionary:
	if destination == Graph.INVALID or destination != next_section_destination(state, engine): return state.duplicate(true)
	var next: Dictionary = engine.move_to_room(Transition.claimed_state(state), destination)
	next.erase(Transition.CLAIMED_REWARD_KEY)
	# Annotate the newly staged event before the normal save/JSONL boundary.
	for event: Dictionary in next.get("map_events", []):
		if int(event.get("revision", 0)) <= int(state.get("map_event_revision", 0)): continue
		if str(event.get("type", "")) == "section_entered": event["payload"]["entry"] = entry
	return next

func map_presented(host: Node) -> void:
	if not _first_visit(host): return
	_presented_visits[_visit(host)] = true
	_pending_visit = ""

func map_closed(host: Node, was_visible: bool) -> void:
	if was_visible and _first_visit(host) and _presented_visits.has(_visit(host)):
		_hint_visit = _visit(host)
	refresh_hint(host)

func refresh_hint(host: Node) -> void:
	var show_hint: bool = _hint_visit == _visit(host) and _first_visit(host) and not bool(host.get("_dialogue_active")) and not bool(host.get("_animation_lock")) and not host.get("_large_map_scrim").visible
	if not show_hint:
		if is_instance_valid(_hint): _hint.hide()
		return
	if not is_instance_valid(_hint):
		_hint = PanelContainer.new()
		_hint.name = "StartRoomMapHint"
		_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var prompt_plate = preload("res://scripts/controller_prompt_bar.gd")
		_hint.add_theme_stylebox_override("panel", prompt_plate._panel_style())
		var margin := MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side: String in ["left", "top", "right", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, prompt_plate.PLATE_MARGIN_X if side in ["left", "right"] else prompt_plate.PLATE_MARGIN_Y)
		_hint.add_child(margin)
		_hint_row = HBoxContainer.new()
		_hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
		_hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_child(_hint_row)
		_label = Label.new()
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.add_theme_font_override("font", Typography.text_font())
		Typography.set_label_size(_label, HINT_FONT_SIZE)
		_label.add_theme_color_override("font_color", Palette.TEXT_2)
		_hint_row.add_child(_label)
		_glyph = MapHintGlyph.new()
		_hint_row.add_child(_glyph)
		host.get("ui_root").add_child(_hint)
		var layout: Callable = func() -> void: _layout_hint(host)
		_hint.resized.connect(layout)
		host.get("ui_root").resized.connect(layout)
		host.get("_context_choice_bar").item_rect_changed.connect(layout)
		host.get("_context_choice_overlay").item_rect_changed.connect(layout)
	var router: Node = host.get_node_or_null("/root/InputRouter")
	var controller: bool = router != null and bool(router.call("using_controller"))
	_label.text = PATH_HINT if controller else KeyBindings.with_mark(PATH_HINT, KeyBindings.MAP)
	_glyph.visible = controller
	if controller: _glyph.configure(Router.ACTION_MAP, str(router.call("controller_family")))
	_hint.show()
	_layout_hint(host)
	# Native containers settle their button and glyph rectangles after refresh.
	call_deferred("_layout_hint", host)

func _layout_hint(host: Node) -> void:
	if not is_instance_valid(_hint) or not _hint.visible or not is_instance_valid(host) or not host.is_inside_tree(): return
	var viewport: Rect2 = host.get_viewport().get_visible_rect()
	var action_row: Rect2 = action_row_rect(host)
	var bottom: float = action_row.position.y - HINT_ACTION_ROW_GAP if action_row.has_area() else viewport.end.y - HINT_BOTTOM_GAP
	_hint.size = _hint.get_combined_minimum_size()
	_hint.global_position = Vector2(viewport.get_center().x - _hint.size.x * 0.5, bottom - _hint.size.y)

func action_row_rect(host: Node) -> Rect2:
	var row: Control = host.get("_context_choice_bar")
	var bounds := Rect2()
	if row == null or not row.is_visible_in_tree(): return bounds
	for child: Node in row.get_children():
		if child is BaseButton and not child.is_queued_for_deletion() and child.is_visible_in_tree():
			var rect: Rect2 = child.get_global_rect()
			bounds = bounds.merge(rect) if bounds.has_area() else rect
	return bounds

func _room(host: Node) -> Dictionary:
	return host.get("_run_engine").room_metadata(host.get("_run_state"), host.get("_run_state").get("current_room", Vector2i.ZERO))

func _visit(host: Node) -> String:
	return _visit_state(host.get("_run_state"))

func _visit_state(state: Dictionary) -> String:
	return "%s:%s:%d" % [str(state.get("run_result_id", state.get("seed", ""))), str(state.get("current_room", Vector2i.ZERO)), int(state.get("turns_spent", 0))]

func _first_visit(host: Node) -> bool:
	return _first_visit_state(host.get("_run_state"))

func _first_visit_state(state: Dictionary) -> bool:
	if not Graph.enabled(state) or str(state.get("mode", "")) != "room" or str(Graph.room(state, state.get("current_room", Graph.INVALID)).get("type", "")) != "start": return false
	var current: Vector2i = state.get("current_room", Vector2i.ZERO)
	for event: Dictionary in state.get("map_events", []):
		if str(event.get("type", "")) == "route_choice_committed" and event.get("payload", {}).get("origin") == current: return false
	return true
