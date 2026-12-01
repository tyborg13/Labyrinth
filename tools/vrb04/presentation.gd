extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Hover = preload("res://scripts/card_keyword_hover.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Inline = preload("res://scripts/inline_icon_text.gd")
const Skills = preload("res://scripts/skill_tree_library.gd")
const Specials = preload("res://tests/suites/special_encounter_suite.gd")
const Catalog := "res://data/special_encounters.json"

func _initialize() -> void:
	for id: String in ["capacitor", "charged_orb", "whetstone"]:
		var panels: Array[Dictionary] = Hover.entries_for_card(id, Icons.rows_for_card(Data.card_def(id)))
		var details: Array = panels.map(func(panel: Dictionary) -> Array:
			return [panel["icon"], panel["title"], panel["description"]])
		print("PANELS ", id, " ", JSON.stringify(details))
	for id: String in ["iron_lung", "quartermasters_ledger"]:
		print("RELIC COPY ", id, " ", Data.relic_def(id)["description"])
	var total: int
	for id: String in Skills.ordered_ids():
		var keys: Array[String] = Inline.icon_keys(Skills.description(id))
		total += keys.size()
		print("ABILITY ", id, " ", JSON.stringify(keys))
	print("ABILITY ICON COUNT ", total)
	print("TEXT TERMS ", JSON.stringify(Inline.invalid_icon_keys("@kw(turns) @kw(item) @kw(outcrop) @kw(movement)")))
	var approved: PackedByteArray = Specials.approved_catalog_text().to_utf8_buffer()
	var live: PackedByteArray = FileAccess.get_file_as_bytes(Catalog)
	print("CATALOG byte match=", approved == live, " staged=", approved.size(), " live=", live.size())
	if approved != live:
		var old_lines: PackedStringArray = approved.get_string_from_utf8().split("\n")
		var new_lines: PackedStringArray = live.get_string_from_utf8().split("\n")
		if old_lines.size() == new_lines.size():
			for index: int in range(old_lines.size()):
				if old_lines[index] == new_lines[index]: continue
				print("CATALOG line ", index + 1, " -", old_lines[index])
				print("CATALOG line ", index + 1, " +", new_lines[index])
		else:
			print("CATALOG line counts staged=", old_lines.size(), " live=", new_lines.size())
	quit()
