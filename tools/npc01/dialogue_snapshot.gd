extends SceneTree
## Run on the release and task project. The row payloads include literal BBCode.

const Dialogue = preload("res://scripts/dialogue_engine.gd")
const Profile = preload("res://scripts/progression_store.gd")
const Shop = preload("res://scripts/scavenger_shop_view.gd")
const Workshop = preload("res://scripts/graftwright_view.gd")
const GraftSuite = preload("res://tests/suites/graftwright_suite.gd")
const Run = preload("res://scripts/run_engine.gd")

const FIXTURE_RUN: int = 3
const FIXTURE_SEED: int = 1

func _initialize() -> void:
	_capture.call_deferred()

func _capture() -> void:
	# Compare the migrated legacy cases, independent of later director rows.
	# On the release the dialogue engine still owns these lines directly.
	if FileAccess.file_exists("res://data/npc_lines.json"):
		var table: Script = load("res://scripts/npc_line_table.gd")
		var migrated_ids := ["em_awakening", "em_umbra_warning", "em_first_meeting", "em_return",
			"scavenger_default", "scavenger_shop_welcome", "graftwright_default"]
		table.set("_entries", table.call("entries").filter(func(row: Dictionary) -> bool: return row["id"] in migrated_ids))
	var fresh: Dictionary = Profile.default_data()
	var returned: Dictionary = Profile.mark_emaciated_first_meeting_seen(fresh)
	var awakening: Dictionary = returned.duplicate(true)
	awakening["moltshards"] = 1
	var warning: Dictionary = Profile.record_first_umbra_reach(returned, FIXTURE_RUN - 1)
	var mouth: Dictionary = {"coord": Vector2i.ZERO, "npcs": [{"id": "emaciated_man"}]}
	var engine := Dialogue.new()
	var state: Dictionary = {"run_index": FIXTURE_RUN}
	_row("fresh", engine.build_room_dialogue(mouth, state, fresh))
	_row("first_meeting_seen", engine.build_room_dialogue(mouth, state, returned))
	_row("awakening_due", engine.build_room_dialogue(mouth, state, awakening))
	_row("umbra_warning_due", engine.build_room_dialogue(mouth, state, warning))
	_row("ordinary_return", engine.build_room_dialogue(mouth, state, Profile.mark_umbra_warning_seen(Profile.mark_emaciated_awakening_seen(returned))))
	_row("scavenger_room", engine.build_room_dialogue({"coord": Vector2i.ONE, "npcs": [{"id": "scavenger"}]}, state, returned))
	var shop := Shop.new()
	root.add_child(shop)
	shop.configure(Run.new().create_new_run(FIXTURE_SEED, returned, false), Run.new(), true)
	_row("scavenger_shop", (shop.find_child("ScavengerDialogueBody", true, false) as Label).text)
	shop.queue_free()
	for has_spare: bool in [true, false]:
		var workshop := Workshop.new()
		root.add_child(workshop)
		var graft: Dictionary = GraftSuite.fixture()
		if not has_spare: graft["equipment_inventory"] = []
		workshop.configure(graft, true)
		_row("graftwright_spare" if has_spare else "graftwright_no_spare",
			(workshop.find_child("GraftwrightDialogueBody", true, false) as Label).text)
		workshop.queue_free()
	await process_frame
	quit()

func _row(name: String, value: Variant) -> void:
	if value is Dictionary:
		value = value.duplicate(true)
		# Selection receipts are internal. The legacy id and marker flags are compared.
		value.erase("npc_line_pick")
	print("NPC01 DIALOGUE ", name, " ", JSON.stringify(value))
