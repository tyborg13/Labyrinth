extends SceneTree

const Fixture = preload("res://tools/skl03/fixture.gd")
const FPS := 10
const BODY_CROP := Rect2i(244, 266, 1428, 702)
const FIRESTORM := "firestorm"
const OUTPUT_ENV := "SKL03_CAPTURE_DIR"
const SETTLE_SECONDS := 0.35
var _viewport: SubViewport
var _out: String
var _failed := false
var _headless: bool
var _stills: int
var _strip_frames: int

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	_headless = DisplayServer.get_name() == "headless"
	_out = OS.get_environment(OUTPUT_ENV)
	if not _headless and (_out.is_empty() or DirAccess.make_dir_recursive_absolute(_out) != OK):
		push_error("SKL03 set SKL03_CAPTURE_DIR to an absolute output directory.")
		quit(1)
		return
	OS.set_environment("LABYRINTH_DEMO", "0")
	_viewport = Fixture.setup(self)
	var scene: Node = await _install(Fixture.profile())
	if scene == null:
		quit(1)
		return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	_focus_firestorm(view)
	await _save_frame("A_rest")
	Fixture.accept_button(view.plate.reset)
	_check(view.confirmation_open() and view.plate.keep.has_focus(), "B opens the panel with Keep focused")
	await _save_frame("B_confirm")
	await _retire(scene)

	scene = await _install(Fixture.profile(Fixture.MID_BUILD, 0))
	if scene != null:
		view = scene.get("_skill_tree_view")
		_focus_firestorm(view)
		_check(view.plate.reset.disabled, "C shows disabled Reset")
		await _save_frame("C_no_moltshard")
		await _retire(scene)

	scene = await _install(Fixture.profile({}), false, true)
	if scene != null:
		view = scene.get("_skill_tree_view")
		_check(view.plate.migration_notice.is_visible_in_tree(), "D shows the migration strip")
		await _save_frame("D_refund_notice")
		await _retire(scene)

	scene = await _install(Fixture.profile(Fixture.MID_BUILD, Fixture.SHARDS, Fixture.LEVEL - 1), false, false, true)
	if scene != null:
		view = scene.get("_skill_tree_view")
		_focus_firestorm(view)
		await _save_frame("campfire_A_rest")
		await _retire(scene)

	scene = await _install(Fixture.profile())
	if scene != null:
		view = scene.get("_skill_tree_view")
		view.grab_tree_focus()
		_press_joy(JOY_BUTTON_DPAD_UP)
		_check(view.sigil.sockets["kindling"].shows_navigation_focus(), "controller D-pad shows Kindling's dashed focus ring")
		await _save_frame("controller_socket")
		view.plate.reset.grab_focus()
		_press_joy(JOY_BUTTON_A)
		_check(view.plate.keep.has_focus(), "controller Confirm opens Keep")
		await _save_frame("controller_keep")
		await _retire(scene)

	for reduced: bool in [false, true]:
		await _motion_strip(false, reduced)
		await _motion_strip(true, reduced)
	if _headless:
		_check(_stills == 7 and _strip_frames == 20, "all still and strip fixtures completed")
		print("SKL03 CAPTURE SMOKE %s stills=%d strip_frames=%d" % ["FAIL" if _failed else "PASS", _stills, _strip_frames])
	else:
		print(_out)
		print("SKL03 CAPTURE %s" % ("FAIL" if _failed else "PASS"))
	_viewport.queue_free()
	await process_frame
	quit(1 if _failed else 0)

func _motion_strip(reset: bool, reduced: bool) -> void:
	var ranks: Dictionary = Fixture.MID_BUILD
	if reset:
		# Include a learned mastery so all four drain tiers appear in the strip.
		ranks = Fixture.MID_BUILD.duplicate()
		ranks[FIRESTORM] = 1
	var scene: Node = await _install(Fixture.profile(ranks), reduced)
	if scene == null: return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	if reset:
		Fixture.accept_button(view.plate.reset)
		Fixture.accept_button(view.plate.confirm)
		_check(view.is_reset_animating(), "reset strip starts the persisted transaction")
	else:
		_focus_firestorm(view)
		Fixture.accept_button(view.plate.learn)
		_check(Fixture.Store.skill_ranks(Fixture.Store.load_data()).get(FIRESTORM) == 1, "learn strip persists Firestorm")
	# Advance the production animations with a 10 Hz clock independent of render speed.
	view.set_process(false)
	var duration: float = view.RESET_FADE if reset and reduced else (view.RESET_TIME if reset else (view.LEARN_FADE if reduced else view.LEARN_TIME))
	var samples: int = ceili(duration * FPS) + 1
	var crop: Rect2i = BODY_CROP
	var strip: Image
	if not _headless:
		strip = Image.create_empty(crop.size.x * samples, crop.size.y, false, Image.FORMAT_RGBA8)
	var points: Label = scene.get("_progression_skill_points_label")
	for frame: int in range(samples):
		if frame > 0: view.advance_feedback(1.0 / FPS)
		if not reset:
			var changed: bool = reduced or frame == samples - 1
			_check(view.plate.state_line.text == ("Learned." if changed else "Ready to learn."), "learn strip card changes on the authored beat")
			_check(view.plate.learn.disabled == changed and points.text == ("1" if changed else "2"), "learn strip action and chip change with the card")
		_strip_frames += 1
		var image: Image = await _frame()
		if _headless: continue
		if image == null: break
		image.convert(Image.FORMAT_RGBA8)
		strip.blit_rect(image, crop, Vector2i(crop.size.x * frame, 0))
	var name: String = ("reset" if reset else "learn") + ("_reduced" if reduced else "") + "_10fps"
	if not _headless:
		_check(strip.save_png(_out.path_join(name + ".png")) == OK, "saved " + name)
	await _retire(scene)

func _install(profile: Dictionary, reduced: bool = false, legacy: bool = false, campfire: bool = false) -> Node:
	var scene: Node = await Fixture.install(_viewport, profile, reduced, legacy, campfire)
	_check(scene != null, "production scene installs with the proof profile")
	if scene != null:
		await create_timer(SETTLE_SECONDS).timeout
		await process_frame
		var view: SkillTreeView = scene.get("_skill_tree_view")
		_check(view.is_visible_in_tree(), "the real Skills host is open")
		_check(view.plate.migration_notice.is_visible_in_tree() == legacy, "the notice belongs only to the migrated fixture")
		var expected_sigil := Rect2(244, 266, 782, 702)
		var expected_plate := Rect2(1046, 266, 626, 702)
		var sigil_rect: Rect2 = view.sigil.get_global_rect()
		var plate_rect: Rect2 = view.plate.get_global_rect()
		_check(sigil_rect == expected_sigil and plate_rect == expected_plate, "mockup rectangles match at 1920×1080")
		_check(Rect2i(sigil_rect.merge(plate_rect)) == BODY_CROP, "each strip tile contains the whole Skills body")
	return scene

func _focus_firestorm(view: SkillTreeView) -> void:
	view.sigil.sockets[FIRESTORM].grab_focus()
	view.sigil.sockets[FIRESTORM].pressed.emit()

func _press_joy(button: int) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		_viewport.push_input(event, true)

func _frame() -> Image:
	await process_frame
	if _headless: return null
	await RenderingServer.frame_post_draw
	var image: Image = _viewport.get_texture().get_image()
	if image == null or image.get_size() != Fixture.SIZE:
		_check(false, "SubViewport must return a 1920x1080 frame")
		return null
	return image

func _save_frame(filename: String) -> void:
	_stills += 1
	var image: Image = await _frame()
	if image != null:
		_check(image.save_png(_out.path_join(filename + ".png")) == OK, "saved " + filename)

func _retire(scene: Node) -> void:
	scene.queue_free()
	await process_frame

func _check(condition: bool, failure: String) -> void:
	if condition: return
	_failed = true
	push_error(failure)
