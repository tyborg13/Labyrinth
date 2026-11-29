extends SceneTree
## Measure each real Label after container layout. Also supplies matched studio
## captures for the two fleeting card commits and for the release comparison.

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Prompt = preload("res://scripts/contextual_combat_prompt.gd")
const Router = preload("res://scripts/input_router.gd")

const SIZE := Vector2i(1920, 1080)
const UI_SCALE: float = 1.0
const SETTLE_FRAMES: int = 6
const CROP_MAGNIFICATION: int = 3
const MAX_VOICE_LINES: int = 3
const COMPARISON_PHASES := [Tutorial.PHASE_SELECT_PLAYER, Tutorial.PHASE_TURN_CLOCK, Tutorial.PHASE_COMPLETE]
const COMMIT_PHASES := [Tutorial.PHASE_FINISH_FIRST_CARD, Tutorial.PHASE_FINISH_KILL_CARD]

var _output: String
var _shot_mode: String
var _failed: bool
var _card_rects: Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	Runtime.apply_from_environment()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): _output = arg.trim_prefix("--out=")
		if arg.begins_with("--shots="): _shot_mode = arg.trim_prefix("--shots=")
	if DisplayServer.get_name() != "headless":
		root.mode = Window.MODE_WINDOWED
		DisplayServer.window_set_size(SIZE)
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_factor = UI_SCALE
	var prompt := Prompt.new()
	root.add_child(prompt)
	var input_router: Node = root.get_node("InputRouter")
	input_router.call("set_forced_state_for_test", Router.MODALITY_POINTER, Router.FAMILY_XBOX)
	var voiced: int = 0
	var maximum: int = 0
	var widest: int = 0
	for phase: String in Tutorial.phase_ids():
		var definition := Tutorial.phase_definition(phase)
		var voice: String = str(definition.get("voice", ""))
		if _shot_mode == "release":
			if COMPARISON_PHASES.has(phase):
				await _measure(prompt, definition)
				await _capture(prompt, phase, true)
			continue
		if voice.is_empty(): continue
		voiced += 1
		for map_open: bool in [false, true]:
			for legacy_starter: bool in [false, true]:
				var variant := Tutorial.phase_definition(phase, map_open, legacy_starter)
				if variant.is_empty() and legacy_starter and phase == Tutorial.PHASE_FLOOR_LOOT: continue
				_check(variant.get("voice") == voice, "%s must keep its voice in phase variants" % phase)
		await _measure(prompt, definition)
		var title: Label = prompt.get("_title")
		var card: Control = prompt.get("_callout")
		var lines: int = title.get_line_count()
		var card_size := Vector2i(card.size)
		maximum = maxi(maximum, lines)
		widest = maxi(widest, card_size.x)
		_check(title.text == voice and title.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART, "Show the approved voice as wrapped Label text for " + phase)
		var frame: Control = prompt.get("_icon_frame")
		var portrait: TextureRect = prompt.get("_portrait")
		_check(frame.size == Vector2(60, 60) and portrait.is_visible_in_tree() and portrait.texture != null
			and not (prompt.get("_icon") as Control).is_visible_in_tree(), "Use the painted bust in a 60x60 frame for " + phase)
		_check(lines <= MAX_VOICE_LINES, "TODO_DESIGN_voice_" + phase)
		print("FIM01 PHASE %s lines=%d card=%dx%d" % [phase, lines, card_size.x, card_size.y])
		if _shot_mode == "current" and (COMPARISON_PHASES.has(phase) or COMMIT_PHASES.has(phase)):
			await _capture(prompt, phase, COMPARISON_PHASES.has(phase))
	if _shot_mode != "release":
		await _measure(prompt, Tutorial.phase_definition(Tutorial.PHASE_UMBRA))
		var title: Label = prompt.get("_title")
		_check(title.text == Tutorial.phase_definition(Tutorial.PHASE_UMBRA)["title"] and title.autowrap_mode == TextServer.AUTOWRAP_OFF
			and not (prompt.get("_portrait") as Control).is_visible_in_tree(), "Unvoiced phases retain the lesson heading and icon")
		_check(voiced == 24, "Measure all 24 voiced phases")
		if not _failed:
			print("FIM01 VOICE phases=%d wrapped_max_lines=%d widest_card_px=%d PASS" % [voiced, maximum, widest])
	if not _shot_mode.is_empty():
		var receipt := FileAccess.open(_output.path_join("rects.json"), FileAccess.WRITE)
		if _check(receipt != null, "Open heading geometry receipt"):
			receipt.store_string(JSON.stringify(_card_rects, "\t"))
			receipt.close()
	quit(int(_failed))

func _measure(prompt: Control, definition: Dictionary) -> void:
	prompt.call("configure", definition)
	for _index: int in range(SETTLE_FRAMES):
		await process_frame

func _capture(prompt: Control, phase: String, crop: bool) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image.get_size() != SIZE:
		image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	_save(image, "studio-" + phase)
	var card: Control = prompt.get("_callout")
	var card_rect := Rect2i(card.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, card.size))
	_card_rects[phase] = [card_rect.position.x, card_rect.position.y, card_rect.size.x, card_rect.size.y]
	if crop:
		var heading: Control = prompt.find_child("GuidedActionHeading", true, false)
		# Release uses the original anonymous HBox, which still owns the same kicker.
		if heading == null:
			heading = prompt.get("_kicker").get_parent().get_parent()
		var rect := Rect2i(heading.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, heading.size))
		var detail: Image = image.get_region(rect)
		detail.resize(rect.size.x * CROP_MAGNIFICATION, rect.size.y * CROP_MAGNIFICATION, Image.INTERPOLATE_NEAREST)
		_save(detail, "heading-" + phase + "-3x")

func _save(image: Image, name: String) -> void:
	var path: String = _output.path_join(name + ".png")
	if _check(image.save_png(path) == OK, "Save " + path):
		if name.begins_with("studio-"): print(path)

func _check(condition: bool, message: String) -> bool:
	if not condition:
		_failed = true
		push_error("FIM01 HEADING: " + message)
	return condition
