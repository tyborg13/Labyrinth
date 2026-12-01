extends "res://tools/vrb02/capture.gd"

const EYE_COPY: String = "Vaeloryx moves away before Eye of the Storm. Leave the area or move closer to take less damage."
const RING_MARKUP: String = "@pattern(ring_2:5) "
const TOPIC: String = "combat:hollow_gale"
const ROUND_TWO_FRAMES: int = 2

func _run() -> void:
	_plan_only = "--plan-only" in OS.get_cmdline_user_args()
	_setup()
	if _plan_only:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.gui_embed_subwindows = true
	if not _plan_only:
		_expect(OS.get_environment("LABYRINTH_CEL_LOOK") == "all", "Cel look is enabled")

	var state: Dictionary = _state("vaeloryx", "eye_of_storm")
	(state["combat_state"]["enemies"] as Array).resize(1)
	var scene: Node = await _new_scene(state)
	var actor_key: String = _expand(scene)
	var board: Control = scene.board_view
	var tip: String = board.enemy_intent_tooltip(actor_key)
	_expect(tip.split("\n").has(RING_MARKUP + EYE_COPY), "The live intent help binds the approved copy and ring")
	var popup: Control = board._make_custom_tooltip(tip)
	_place(popup, HOVER_ORIGIN)
	var tooltip_renders_ring: bool = false
	if popup != null:
		for label: RichTextLabel in popup.find_children("*", "RichTextLabel", true, false):
			if label.get_meta("inline_pattern_count", 0) == 1 and label.get_parsed_text().contains(EYE_COPY):
				tooltip_renders_ring = true
	_expect(tooltip_renders_ring, "The live intent help lays out the ring and approved copy")
	await _snapshot("round2_eye_of_the_storm_intent_help")
	_clear()

	var discoveries: Array[String]
	discoveries.assign([TOPIC])
	scene.call("_unlock_grimoire_entries", discoveries)
	scene.call("_open_grimoire_overlay")
	await _settle()
	scene.call("_on_grimoire_entry_pressed", TOPIC)
	await _settle()
	var body: RichTextLabel = scene.get("_grimoire_detail_body")
	_expect(body != null and body.get_meta("inline_pattern_count", 0) == 2 and body.get_parsed_text().contains(EYE_COPY), "The opened Grimoire topic lays out Hollow Gale and Eye diagrams with the new copy")
	await _snapshot("round2_vaeloryx_grimoire")
	scene.call("_close_grimoire_overlay")
	await _settle()
	scene.queue_free()
	await _settle()

	_expect(_captures == ROUND_TWO_FRAMES, "Both proof states were reached")
	print("VRB02 VAELORYX %s: %d states at 1920x1080, UI scale 1.0" % ["PLAN" if _plan_only else "PASS", _captures])
	if not _plan_only:
		print("VRB02_PROOF_DIR=" + ProjectSettings.globalize_path(OUTPUT))
	quit(1 if _failed else 0)
