extends "res://tests/pre_battle_fixture.gd"

const Preview = preload("res://scripts/item_preview_builders.gd")
const OUTPUT := "user://probes/vrb04_panels"
const PROBE_ORIGIN := Vector2(320, 160)
const EXPECTED_PANELS: Dictionary = {
	"capacitor": ["block", "element_lightning", "chain"],
	"charged_orb": ["time", "element_lightning", "chain"],
	"whetstone": ["item", "pierce"],
}
const PANEL_TEXT: Dictionary = {
	"capacitor": [
		"Only a Lightning attack uses this bonus.",
		"After each hit, hit 1 new target within 2 tiles, with Electrified tiles as relays.",
	],
	"charged_orb": [
		"Only a Lightning attack uses this bonus.",
		"After each hit, hit 1 new target within 1 tile, with Electrified tiles as relays.",
	],
	"whetstone": ["Damage from this attack ignores Block and Stoneskin."],
}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_setup()
	var plan_only: bool = "--plan-only" in OS.get_cmdline_user_args()
	if plan_only: _viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var previews := Preview.new()
	for id: String in EXPECTED_PANELS:
		var preview: Control = previews.card_tooltip(id)
		_viewport.add_child(preview)
		preview.position = PROBE_ORIGIN
		await _settle()
		var panels: Control = preview.find_child("InspectionKeywordPanels", true, false) as Control
		_expect(panels != null, id + " mounts the real inspection keyword stack")
		if panels != null:
			var panel_ids: Array[String]
			for panel: Node in panels.get_children():
				panel_ids.append(str(panel.get_meta("semantic_key")).get_slice("\u001f", 0))
			_expect(panel_ids == EXPECTED_PANELS[id], id + " shows the exact panel stack")
		var labels: String = _labels_text(preview)
		for description: String in PANEL_TEXT[id]:
			_expect(labels.contains(description), id + " shows exact panel text: " + description)
		_expect(Rect2(Vector2.ZERO, Vector2(PROBE_VIEWPORT)).encloses(preview.get_global_rect()), id + " preview fits the capture")
		if not plan_only: await _capture("%s/%s.png" % [OUTPUT, id])
		preview.queue_free()
		await process_frame
	print("VRB04 PANELS %s: %d states at 1920x1080, UI scale 1.0" % ["FAIL" if _failed else ("PLAN PASS" if plan_only else "CAPTURE PASS"), EXPECTED_PANELS.size()])
	quit(1 if _failed else 0)
