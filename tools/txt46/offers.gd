extends RefCounted

const Data = preload("res://scripts/game_data.gd")
const EventFixture = preload("res://tests/suites/event_view_suite.gd")
const Events = preload("res://scripts/event_rules.gd")
const EventView = preload("res://scripts/event_view.gd")
const Shop = preload("res://scripts/scavenger_shop_view.gd")
const Rewards = preload("res://scripts/event_reward_preview.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Graft = preload("res://scripts/graftwright_view.gd")
const Rules = preload("res://scripts/graftwright_rules.gd")
const Display = preload("res://scripts/card_display_overrides.gd")
# These sentences specify explicit results in the narrative above the receipt.
const RULE_EVENT_EXCERPTS: Dictionary = {
	"tinkers_cart": "A painted sign says TAKE ONE, LEAVE ONE.",
}
const RULE_RESULT_SENTENCES: Dictionary = {
	"moth_library/search": "Three spells survive your searching.",
	"mirror_of_skins/hand": "When you step back, one of your spells has changed.",
	"ash_confessional/some": "One of your spells no longer works quite the way you remember.",
}

var out: RefCounted
var host: Node
var cards: RefCounted
var engine: RefCounted


func _init(collector: RefCounted, parent: Node, card_collector: RefCounted, run: RefCounted) -> void:
	out = collector
	host = parent
	cards = card_collector
	engine = run


func collect(state: Dictionary) -> void:
	_events(state)
	_scavenger(state)
	_graftwright(state)


func _events(base: Dictionary) -> void:
	var view := EventView.new()
	host.add_child(view)
	for event: String in Data.events():
		for rich: bool in [false, true]:
			var state: Dictionary = EventFixture.fixture(event, rich, base)
			view.present(state, true)
			var body: RichTextLabel = view.find_child("EventBody", true, false)
			var body_rule: String = str(RULE_EVENT_EXCERPTS.get(event, ""))
			if body != null and not body_rule.is_empty() and body_rule in body.get_parsed_text():
				out.save("Event choice preview", event + "/body", body_rule)
			for button: Button in view.choices:
				var id: String = event + "/" + button.choice_id
				out.save("Event choice preview", id, button.choice_label)
				for row: RichTextLabel in button.rows:
					out.add("Event choice preview", id, row.get_meta("event_source_text"))
					var preview: Dictionary = row.get_meta("event_preview", {})
					out.add("Event choice preview", id, str(preview.get("controller_text", "")))
				if not button.available: continue
				_event_rewards("Event choice preview", id, state, Rewards.hover_line(view.cached_preview_lines(button.choice_id)))
				var result: Dictionary = engine.resolve_map_event(state, button.choice_id)
				for words: String in Events.outcome_lines(result):
					out.add("Event result", id, words)
				for outcome: Dictionary in result.get("event_state", {}).get("outcomes", []):
					_event_rewards("Event result", id, result, Rewards.outcome_line(outcome))
				var narrative: String = str(result["event_state"]["result_text"])
				var rule: String = str(RULE_RESULT_SENTENCES.get(id, ""))
				if not rule.is_empty() and rule in narrative:
					out.add("Event result", id + "/narrative", rule)
	view.free()


func _event_rewards(surface: String, id: String, state: Dictionary, reward: Dictionary) -> void:
	if not Rewards.can_build_hover_line(reward): return
	var stage: Control = Rewards.build(reward, state)
	host.add_child(stage)
	for node: Node in stage.find_children("*", "Control", true, false):
		if node is CardWidget:
			cards.read_widget(surface, id + "/" + node.card_id, node)
	stage.free()


func _scavenger(state: Dictionary) -> void:
	var shop := Shop.new()
	shop.set("_run_engine", engine)
	shop.set("_run_state", state)
	for kind: String in [engine.MERCHANT_ITEM_KIND_MAGIC, engine.MERCHANT_ITEM_KIND_GEAR, engine.MERCHANT_ITEM_KIND_ITEM]:
		for id: String in engine.call("_available_merchant_offer_ids", {}, kind, []):
			for affordable: bool in [true, false]:
				out.tooltip("Scavenger offer", id, shop.call("_offer_tooltip", id, false, affordable))
			if kind == engine.MERCHANT_ITEM_KIND_GEAR:
				for card: String in Data.equipment_cards(id, state):
					cards.face("Scavenger offer", id + "/" + card, card, state, "Scavenger keyword pop-up")
			else:
				cards.face("Scavenger offer", id, id, state, "Scavenger keyword pop-up")
	shop.free()


func _graftwright(base: Dictionary) -> void:
	var state: Dictionary = base.duplicate(true)
	state["mode"] = "graftwright"
	for room: Dictionary in state["rooms"].values():
		if room.get("type") == "graftwright":
			state["current_room"] = room["coord"]
			break
	# The generated fixture need not roll a Graftwright room.
	var room: Dictionary = Graph.room(state, state["current_room"])
	room["type"] = "graftwright"
	room["graft_used"] = false
	state["equipment_inventory"] = Data.equipment_ids()
	var view := Graft.new()
	host.add_child(view)
	view.configure(state, true)
	var dialogue: Label = view.find_child("GraftwrightDialogueBody", true, false)
	if dialogue != null: out.save("Graftwright offer", "graftwright/intro", dialogue.text)
	view.begin_work()
	var selected_slots: Dictionary = {}
	for id: String in Rules.owned(state):
		var donors: Array[String] = Rules.donors(state, id)
		if donors.is_empty(): continue
		for card: String in Data.equipment_cards(id, state):
			var source: String = id + "/" + card
			cards.face("Graftwright offer", source, card, state, "Graftwright keyword pop-up")
			out.add("Graftwright inspection", source, Display.resolved_rules_text(card, state))
		var slot: String = Data.equipment_slot(id)
		if selected_slots.has(slot): continue
		selected_slots[slot] = true
		view.select_recipient(id)
		view.select_donor(donors[0])
		out.controls("Graftwright offer", "graftwright/" + slot, view.get("_content"))
	view.free()
