extends SceneTree
## Headless semantic capture. Output is one prefixed JSON record per line.

const Lines = preload("res://tools/txt46/lines.gd")
const Cards = preload("res://tools/txt46/cards.gd")
const Encounters = preload("res://tools/txt46/encounters.gd")
const Offers = preload("res://tools/txt46/offers.gd")
const Data = preload("res://scripts/game_data.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Glossary = preload("res://scripts/glossary.gd")
const Skills = preload("res://scripts/skill_tree_library.gd")
const Book = preload("res://scripts/grimoire_panel.gd")
const Library = preload("res://scripts/grimoire_library.gd")
const Wording = preload("res://scripts/input_wording.gd")
const Preview = preload("res://scripts/item_preview_builders.gd")
const Popups = preload("res://scripts/card_focus_tooltip_stack.gd")
const Run = preload("res://scripts/run_engine.gd")
const Omens = preload("res://scripts/omen_rules.gd")
const OmenBadges = preload("res://scripts/omen_badges.gd")
const Store = preload("res://scripts/progression_store.gd")

const VIEW_SIZE := Vector2i(1920, 1080)
const RUN_SEED: int = 421
# These lore excerpts state a combat behavior before the usual behavior paragraph.
const CREATURE_OPENING_RULES: Dictionary = {
	"enemy:cinder_droplet": "A burning gobbet of slag, thrown off when a Cinder Ooze dies.",
	"enemy:lightning_wisp": "Zekarion calls Wisps down to fight for it.",
	"enemy:wick_shade": "The Last Lamplighter calls them out of the flames it snuffs.",
	"enemy:last_lamplighter": "Every flame it snuffs leaves the dark a little deeper.",
}

var out := Lines.new()
var host: Control
var cards: RefCounted


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = VIEW_SIZE
	root.add_child(viewport)
	host = Control.new()
	host.size = Vector2(VIEW_SIZE)
	viewport.add_child(host)
	cards = Cards.new(out, host)
	cards.collect()
	_collect_relics_and_skills()
	_collect_book()
	Encounters.new(out, host).collect()
	var engine := Run.new()
	var state: Dictionary = engine.create_new_run(RUN_SEED, Store.default_data())
	_collect_gear(state)
	Offers.new(out, host, cards, engine).collect(state)
	host.free()
	await process_frame
	await process_frame
	for row: Dictionary in out.records:
		print("TXT46_LINE " + JSON.stringify(row))
	print("TXT46_COMPLETE %d" % out.records.size())
	quit()


func _collect_relics_and_skills() -> void:
	var stack := Popups.new()
	var anchor := Control.new()
	host.add_child(anchor)
	host.add_child(stack)
	for id: String in Data.relic_ids():
		var relic: Dictionary = Data.relic_def(id)
		out.add("Relic", id, relic["description"])
		stack.show_relic(anchor, relic)
		var entries: Array = stack.get("_entries")
		out.entries("Relic keyword pop-up", id, entries.slice(1))
	anchor.free()
	stack.free()
	for id: String in Skills.visible_ids():
		out.add("Skill", id, Skills.description(id))
	for id: String in Data.omens():
		var state: Dictionary = Omens.add({}, id)
		var badge := OmenBadges.Badge.new()
		badge.update_entry(Omens.active(state)[0])
		out.tooltip("Status tooltip", "omen:" + id, badge.tooltip_text)
		badge.free()
	for entry: Dictionary in Glossary.all_entries():
		out.add("Keyword tooltip", entry["id"], Glossary.definition(entry["id"]))
	for id: String in Icons.all_icon_keys():
		if Glossary.lookup(id).is_empty():
			out.tooltip("Keyword tooltip", id, Icons.tooltip(id))


func _collect_book() -> void:
	var book := Book.new()
	# Match the in-run book callback. The title-screen fallback on this
	# revision assigns a missing property and never builds a card.
	var builder := Preview.new()
	builder.use_run_display = true
	book.card_preview = builder.card_preview
	host.add_child(book)
	book.build()
	for entry: Dictionary in Library.entries():
		var id: String = entry["id"]
		book.set("_grimoire_selected_entry", id)
		book.call("_refresh_grimoire_detail")
		var detail: Control = book.get("_grimoire_detail_content")
		for node: Node in detail.find_children("*", "Control", true, false):
			if node is CardWidget:
				var source: String = id if entry.has("card_id") else id + "/" + node.card_id
				cards.read_widget("Grimoire", source, node)
		if entry.has("card_id"): continue
		for controller: bool in [false, true]:
			var body: String = Wording.grimoire_body(entry, controller)
			var paragraphs: PackedStringArray = body.split("\n\n", false)
			# Creature lore opens with a description; its later paragraphs
			# describe combat behavior. Creature rows are collected below.
			if entry.has("enemy_id") and entry.has("lore") and not paragraphs.is_empty():
				var opening: String = paragraphs[0]
				paragraphs.remove_at(0)
				var rule: String = str(CREATURE_OPENING_RULES.get(id, ""))
				if not rule.is_empty() and rule in opening:
					out.add("Grimoire", id, rule)
			for paragraph: String in paragraphs:
				out.add("Grimoire", id, paragraph)
		if entry.has("enemy_id"):
			out.controls("Grimoire", id, detail, ["Battlefield Rule", "Traits", "Moves", "Base values"])
	book.free()


func _collect_gear(state: Dictionary) -> void:
	var builder := Preview.new()
	builder.state = state
	builder.use_run_display = true
	for id: String in Data.equipment_ids():
		var tooltip: Control = builder.equipment_tooltip(id)
		host.add_child(tooltip)
		for node: Node in tooltip.find_children("*", "Control", true, false):
			if node is CardWidget:
				cards.read_widget("Gear", id + "/" + node.card_id, node)
		tooltip.free()
	out.save("Gear", "board_pickup", Preview.BOARD_GEAR_CLAIM_TEXT)
