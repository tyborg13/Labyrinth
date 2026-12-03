extends SceneTree

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const CelLook = preload("res://scripts/cel_look.gd")
const Run = preload("res://scripts/run_engine.gd")
const Boons = preload("res://scripts/opening_boon_rules.gd")
const SeedCode = preload("res://scripts/seed_code.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Menu = preload("res://scenes/main_menu.tscn")
const RunScene = preload("res://scenes/run_scene.tscn")
const DESKTOP := Vector2i(1920, 1080)
const PROOF_SEED: int = 83
const PROOF_DEPTH: int = 2
const FULL_SINGLE_COLUMN_DEPTH: int = 10
const NOTE_LINES := [
	"Seeded descents can't unlock Depths or set best scores.",
	"Your heirloom, lost Embers and waiting relics stay for your next unseeded descent."
]
const SETTLE_FRAMES: int = 4
const UI_SCALE: float = 1.0
const OUTPUT_DIR: String = "/private/tmp/labyrinth_codex/seed-01/native"

var _failed: bool = false
var _dry_run: bool = false

func _initialize() -> void:
	Runtime.apply_from_environment()
	_dry_run = OS.get_cmdline_user_args().has("--dry-run")
	_run.call_deferred()

func _run() -> void:
	if not _require((DisplayServer.get_name() == "headless") == _dry_run, "headless is allowed only with --dry-run") or not _require(CelLook.mode == "all" and not CelLook._files.is_empty() and not CelLook._warned, "approved cel variants must be available"):
		_finish()
		return
	Store.set_storage_path("user://seed01-native-profile.json")
	Store.set_run_storage_path("user://seed01-native-run.save")
	Settings.set_storage_path("user://seed01-native-settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = UI_SCALE
	Settings.save_settings(settings)
	var profile: Dictionary = Store.default_data()
	profile[Store.UMBRA_DEPTH_UNLOCKED_KEY] = PROOF_DEPTH
	profile[Store.UMBRA_DEPTH_SELECTED_KEY] = PROOF_DEPTH
	Store.save_data(profile)
	root.content_scale_size = DESKTOP
	root.content_scale_factor = UI_SCALE
	await _capture_menu()
	await _capture_recap_and_chronicle(profile)
	_require(not CelLook._warned, "no requested cel variants fell back to source art")
	_finish()

func _capture_menu() -> void:
	var canvas: SubViewport = _viewport(DESKTOP)
	var router: Node = root.get_node("InputRouter")
	router.call("set_forced_state_for_test", "pointer", "steam_deck")
	var menu: Control = Menu.instantiate()
	canvas.add_child(menu)
	await _settle()
	menu._on_start_button_pressed()
	var picker: Control = menu.get("_new_descent_panel")
	if not _require(picker != null, "New Descent opened through the menu"):
		canvas.free()
		return
	var field: LineEdit = picker.get_node("DepthDialog/SeedInput")
	_require(field.get_rect() == Rect2(64, 688, 160, 40), "seed field is in the approved footer rect")
	var hint: Label = picker.get_node("DepthDialog/DepthUnlockHint")
	var note: Label = picker.get_node("DepthDialog/SeedNote")
	_require(field.text.is_empty() and field.placeholder_text == "Random seed", "empty seed shows approved placeholder")
	_require(hint.is_visible_in_tree() and hint.text == "Escape at Depth %d to unlock Depth %d." % [PROOF_DEPTH, PROOF_DEPTH + 1] and not note.visible, "empty seed retains the depth unlock hint")
	var hint_rect: Rect2 = hint.get_rect()
	var hint_text: String = hint.text
	await _capture(canvas, "new_descent_empty.png")
	field.grab_focus()
	field.edit()
	for character: String in SeedCode.encode(PROOF_SEED):
		var key := InputEventKey.new()
		key.unicode = character.unicode_at(0)
		key.pressed = true
		canvas.push_input(key, true)
		await process_frame
	_require(field.has_focus() and picker.typed_seed() == PROOF_SEED, "typed code stays in the focused field")
	await _capture(canvas, "new_descent_typed.png")
	field.unedit()
	picker.focus_begin()
	var note_font: Font = note.get_theme_font("font")
	var note_size: int = note.get_theme_font_size("font_size")
	var line_width: float = note_font.get_string_size(NOTE_LINES[1], HORIZONTAL_ALIGNMENT_LEFT, -1, note_size).x
	print("SEED01 R1 NOTE WIDTH: %.2f / %.0f px at %d px" % [line_width, note.size.x, note_size])
	_require(picker.typed_seed() == PROOF_SEED and note.is_visible_in_tree() and not hint.visible, "typed footer shows the note in place of the hint")
	_require(note.text == "\n".join(NOTE_LINES) and note.autowrap_mode == TextServer.AUTOWRAP_OFF and note.focus_mode == Control.FOCUS_NONE, "note has exactly two explicit lines and cannot take focus")
	_require(note.get_rect() == Rect2(64, 616, 732, 52) and note.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT, "note has the approved geometry and alignment")
	_require(note_font == Typography.text_font() and note_size == 17 and note.get_theme_color("font_color") == Palette.TEXT_3 and line_width <= note.size.x, "note fits the approved 17 px caption style")
	await _capture(canvas, "new_descent_typed_note.png")
	router.call("set_forced_state_for_test", "controller", "steam_deck")
	field.unedit()
	field.grab_focus()
	_require(canvas.gui_get_focus_owner() == field and bool(router.call("using_controller")), "controller focuses seed field")
	await _capture(canvas, "new_descent_controller.png")
	var profile: Dictionary = Store.load_data()
	profile[Store.UMBRA_DEPTH_UNLOCKED_KEY] = FULL_SINGLE_COLUMN_DEPTH
	picker.configure(profile, FULL_SINGLE_COLUMN_DEPTH)
	var modifiers: Control = picker.get_node("DepthDialog/DepthModifiers")
	_require(modifiers.get_rect().end.y <= note.position.y, "the full single-column list stops above the note")
	picker.configure(Store.load_data(), PROOF_DEPTH)
	field.edit()
	field.select_all()
	var backspace := InputEventKey.new()
	backspace.keycode = KEY_BACKSPACE
	backspace.pressed = true
	canvas.push_input(backspace, true)
	await process_frame
	_require(field.text.is_empty() and not note.visible and hint.visible and hint.get_rect() == hint_rect and hint.text == hint_text, "clearing the field restores the original hint and layout")
	await _remove_canvas(canvas)

func _capture_recap_and_chronicle(profile: Dictionary) -> void:
	var canvas: SubViewport = _viewport(DESKTOP)
	var router: Node = root.get_node("InputRouter")
	router.call("set_forced_state_for_test", "pointer", "steam_deck")
	var scene: Control = RunScene.instantiate()
	canvas.add_child(scene)
	await _settle()
	var engine := Run.new()
	var state: Dictionary = engine.create_new_run(PROOF_SEED, profile, true, PROOF_DEPTH, {}, "steel", true)
	var moves: Array[Vector2i] = engine.available_moves(state)
	state = engine.move_to_pre_battle(state, moves[0])
	state = engine.begin_pre_battle_combat(state)
	var combat: Dictionary = state["combat_state"].duplicate(true)
	combat["player"]["hp"] = 0
	state = Boons.leave_heirloom(engine.finish_combat(state, combat), "")
	scene.set("_progression", profile)
	scene.call("_load_run_state", state)
	await _settle()
	var recap: Control = scene.get("_run_end_recap")
	if not _require(recap != null and recap.visible, "terminal battlefield shows its real recap"):
		canvas.free()
		return
	recap.call("seek_presentation", recap.call("presentation_duration"))
	scene.call("_seek_run_end_board_reframe", 1.0)
	var code_label: Label = recap.find_child("RunSeed", true, false)
	var score: Label = recap.find_child("ScoreValue", true, false)
	_require_seed_label(canvas, code_label, score)
	var bank: Control = recap.find_child("EmberResult", true, false)
	_require(bank.position.y > (code_label.global_position.y - bank.get_parent().global_position.y) + code_label.size.y, "recap seed stays above the Embers line")
	await _capture(canvas, "run_end_recap.png")
	recap.call("_open_chronicle")
	await _settle()
	var chronicle: Control = recap.find_child("RunEndChronicle", true, false)
	var chip: PanelContainer = chronicle.find_child("ChronicleSeeded", true, false)
	_require(chip != null and chip.get_child(0).text == "Seeded", "Chronicle uses its existing chip for seeded entries")
	_require_seed_label(canvas, chronicle.find_child("ChronicleSeed", true, false), chronicle.find_child("ChronicleScore", true, false))
	await _capture(canvas, "chronicle_seeded.png")
	var legacy: Dictionary = Store.load_data()
	legacy[Store.CHRONICLE_RECORDS_KEY][0].erase("seed")
	legacy[Store.CHRONICLE_RECORDS_KEY][0].erase("seeded")
	chronicle.open(legacy, false)
	await _settle()
	_require(chronicle.find_child("ChronicleSeed", true, false) == null, "legacy entry with no stored seed omits the line")
	legacy[Store.CHRONICLE_RECORDS_KEY][0]["seed"] = SeedCode.MAX_SEED + 1
	legacy[Store.CHRONICLE_RECORDS_KEY][0]["seeded"] = true
	chronicle.open(legacy, false)
	await _settle()
	_require(chronicle.find_child("ChronicleSeed", true, false) == null and chronicle.find_child("ChronicleSeeded", true, false) == null, "out-of-range record omits both code and chip")
	await _remove_canvas(canvas)

func _require_seed_label(canvas: SubViewport, label: Label, score: Label) -> void:
	if not _require(label != null and score != null, "score and seed are present"):
		return
	_require(label.is_visible_in_tree() and label.text == "Seed " + SeedCode.encode(PROOF_SEED), "seed displays canonical code")
	_require(label.get_global_rect().position.y >= score.get_global_rect().end.y, "seed is on its own line below score")
	_require(canvas.get_visible_rect().encloses(label.get_global_rect()), "seed caption fits the exact viewport")

func _viewport(resolution: Vector2i) -> SubViewport:
	var canvas := SubViewport.new()
	canvas.size = resolution
	canvas.msaa_2d = root.msaa_2d
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	canvas.gui_embed_subwindows = true
	root.add_child(canvas)
	canvas.notify_mouse_entered()
	return canvas

func _remove_canvas(canvas: SubViewport) -> void:
	canvas.queue_free()
	await process_frame
	await process_frame

func _settle() -> void:
	for frame: int in range(SETTLE_FRAMES): await process_frame
	if not _dry_run: await RenderingServer.frame_post_draw

func _capture(canvas: SubViewport, filename: String) -> void:
	await _settle()
	_require(root.content_scale_factor == UI_SCALE and Settings.load_settings()["ui_scale"] == UI_SCALE, "proof holds 100% UI scale")
	var resolution: String = "%dx%d" % [canvas.size.x, canvas.size.y]
	var output: String = OUTPUT_DIR.path_join(resolution).path_join(filename)
	if not _dry_run:
		var image: Image = canvas.get_texture().get_image()
		if not _require(image != null and image.get_size() == canvas.size, "render target is exact without resampling"):
			return
		DirAccess.make_dir_recursive_absolute(output.get_base_dir())
		_require(image.save_png(output) == OK, "write capture " + output)
	print(output)

func _require(condition: bool, message: String) -> bool:
	if not condition:
		_failed = true
		printerr("SEED01 PROBE ASSERTION: ", message)
	return condition

func _finish() -> void:
	print("SEED01 NATIVE PROBE %s: %s" % ["DRY RUN" if _dry_run else "CAPTURE", "FAIL" if _failed else "PASS"])
	quit(1 if _failed else 0)
