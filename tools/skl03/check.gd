extends SceneTree

const Fixture = preload("res://tools/skl03/fixture.gd")
const Skills = preload("res://scripts/skill_tree_library.gd")
const Inline = preload("res://scripts/inline_icon_text.gd")
const Store = preload("res://scripts/progression_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Directions := ["left", "up", "right", "down"]
const DemoEnv := "LABYRINTH_DEMO"
var _viewport: SubViewport
var _checks: int
var _failures: Array[String]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	OS.set_environment(DemoEnv, "0")
	_viewport = Fixture.setup(self)
	await _check_build()
	await _check_button_press_identity()
	await _check_shift_enter()
	await _check_native_activation_parity(_unrelated_key_up, "unrelated Enter up during a mouse hold")
	await _check_native_activation_parity(_focus_loss_during_key_hold, "fresh Space tap after window focus loss")
	await _check_native_activation_parity(_focus_loss_during_mouse_hold, "synthetic mouse release on window focus loss")
	await _check_native_activation_parity(_release_off_face_without_motion, "off-face mouse-up without a motion event")
	await _check_accessibility_actions()
	await _check_stale_reset_press()
	await _check_accessibility_during_hold()
	await _check_modified_mouse_release()
	await _check_press_during_learn(false)
	await _check_press_during_learn(true)
	await _check_touch_learn()
	await _check_cancelled_press()
	await _check_learn_handoff()
	await _check_reduced_learn_publish()
	await _check_reset_decision_sound()
	await _check_dismissed_reset_hold()
	await _check_confirm_scope(false)
	await _check_confirm_scope(true)
	_check_spec_status()
	await _check_unavailable()
	await _check_refund(true)
	await _check_refund(false)
	await _check_campfire(false)
	await _check_campfire(true)
	_viewport.queue_free()
	await process_frame
	for failure: String in _failures:
		push_error(failure)
	print("SKL03 CHECK %s checks=%d failures=%d" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func _check_build() -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile(), false)
	if not _expect(scene != null, "mid-build run fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	_expect(view.focused_skill_id() == "reavers_edge" and view.sigil.sockets["reavers_edge"].has_focus(), "mid build defaults to available Edge")
	_check_geometry(view)
	await _check_card_rhythm(view)
	_check_cards(view)
	_check_focus(view, scene.find_child("CharacterSkillsTab", true, false))
	_check_default_and_demo(view)
	_check_pointer_and_controller(view)
	_check_socket_paint(view)

	var original: Dictionary = Store.load_data()
	var events: int = _reset_event_count()
	Fixture.accept_button(view.plate.reset)
	_expect(view.confirmation_open() and view.plate.keep.has_focus(), "reset opens in place with Keep focused")
	_expect(not view.sigil.sockets["kindling"].shows_navigation_focus(), "reset confirm suppresses the dashed focus ring")
	var locked_ring: TextureRect = view.sigil.sockets["thunderhead"].get_node("Ring")
	_expect(is_equal_approx(locked_ring.self_modulate.r, 0.55 * 0.45), "confirm dim multiplies the locked ring brightness")
	_expect(not view.plate.reset.is_visible_in_tree() and not view.sigil.sockets["kindling"].interactive, "confirm hides Reset skills and freezes socket input")
	_expect(scene.get("_progression_moltshards_label").get_parent().get_node_or_null("SkillResetChipGlow") != null, "confirm decorates the real Moltshards chip")
	_push_key(KEY_ESCAPE)
	_expect(not view.confirmation_open() and view.plate.reset.is_visible_in_tree(), "Escape returns from Keep to rest")
	_expect(Store.load_data() == original and _reset_event_count() == events, "Keep preserves disk and analytics")
	Fixture.accept_button(view.plate.reset)
	Fixture.accept_button(view.plate.confirm)
	view.plate.confirm.pressed.emit()
	scene.call("_confirm_skill_reset")
	var after: Dictionary = Store.load_data()
	_expect(Store.moltshard_count(after) == Fixture.SHARDS - 1 and Store.skill_ranks(after).is_empty(), "Reset consumes exactly one shard and clears ranks")
	_expect(Store.unspent_skill_points(after) == Fixture.LEVEL - 1 and _reset_event_count() == events + 1, "Reset restores earned points and emits once")
	_expect(view.is_reset_animating() and scene.get("_progression_skill_points_label").text == "0", "normal motion begins at zero visible points")
	view.set_process(false)
	view.advance_feedback(0.1)
	_expect(scene.get("_progression_moltshards_label").text == "1", "shard chip drops at 0.1 seconds")
	view.advance_feedback(0.5)
	_expect(scene.get("_progression_skill_points_label").text == "6", "points chip counts halfway at 0.6 seconds")
	_push_key(KEY_ESCAPE)
	_expect(not view.is_reset_animating() and scene.get("_upgrade_scrim").visible, "input skips reset without also closing Skills")
	_expect(view.focused_skill_id() == "reavers_edge" and view.sigil.sockets["reavers_edge"].has_focus(), "reset finishes on the default socket")
	_expect(view.plate.reset.disabled and view.plate.reset_reason.text == "Learn a skill before resetting.", "empty build has the exact reset reason")
	_expect(view.plate._progress_text.text == "689 / 2340 Embers to Level 14", "reset retains the live held Ember display")
	_expect(int(Store.load_saved_run().get("progression", {}).get("moltshards", -1)) == 1, "run checkpoint records the committed reset")
	await _retire(scene)

func _check_geometry(view: SkillTreeView) -> void:
	for entry: Array in [[view.sigil, Rect2(244, 266, 782, 702)], [view.plate, Rect2(1046, 266, 626, 702)]]:
		var actual: Rect2 = entry[0].get_global_rect()
		var target: Rect2 = entry[1]
		print("SKL03 RECT %s %s" % [entry[0].name, actual])
		_expect(actual.position.distance_to(target.position) <= 4.0 and actual.size.distance_to(target.size) <= 4.0, "mockup body rectangle for %s" % entry[0].name)

func _check_card_rhythm(view: SkillTreeView) -> void:
	view.sigil.sockets["firestorm"].grab_focus()
	await process_frame
	await process_frame
	var divider: Control = view.plate.find_child("SkillCardRule", true, false)
	var card: Control = view.plate.find_child("SkillCard", true, false)
	var learn: Rect2 = view.plate.learn.get_global_rect()
	var rules: RichTextLabel = view.plate.rules
	var font: Font = rules.get_theme_font("normal_font")
	var font_size: int = rules.get_theme_font_size("normal_font_size")
	var first_line: float = rules.get_global_rect().position.y + rules.get_line_offset(0) + font.get_height(font_size) * 0.5
	var coordinates := Vector4(divider.get_global_rect().get_center().y, first_line, view.plate.state_line.get_global_rect().get_center().y, card.get_global_rect().end.y)
	print("SKL03 CARD RHYTHM divider/rules/state/bottom=%s Learn=%s" % [coordinates, learn])
	var expected := Vector4(470, 497, 563, 592)
	for index: int in 4:
		_expect(absf(coordinates[index] - expected[index]) <= 4.0, "card rhythm coordinate %d is within 4 px" % index)
	_expect(absf(learn.position.y - 613.0) <= 4.0 and learn.size.y == 54.0 and absf(learn.end.y - 667.0) <= 4.0, "Learn sits at y613–667 with its exact 54 px face")

func _check_cards(view: SkillTreeView) -> void:
	var expected_rules := RichTextLabel.new()
	var paths: Dictionary = {null: "CENTRE"}
	for path: Dictionary in Skills.paths(): paths[path["id"]] = str(path["name"]).to_upper()
	for id: String in Skills.ordered_ids():
		view.sigil.sockets[id].grab_focus()
		var definition: Dictionary = Skills.definition(id)
		var rank: int = Skills.rank(Fixture.MID_BUILD, id)
		var status: Dictionary = Skills.can_learn(Fixture.MID_BUILD, Fixture.LEVEL, id)
		var kind: String = str(definition["kind"])
		var next: int = mini(Skills.max_rank(id), rank + 1)
		var expected_eyebrow: String = "%s · %s" % [paths[definition["path"]], kind.to_upper()]
		if kind == "dial": expected_eyebrow += " · RANK %d OF 3" % rank
		if kind == "mastery": expected_eyebrow += " · ONE PER BUILD"
		var expected_state: String = status["reason"]
		if status["allowed"]:
			expected_state = "Ready to learn." if rank == 0 else "Next rank: +%d." % Skills.rank_value(id, next)
		_expect(view.plate.eyebrow.text == expected_eyebrow, id + " eyebrow")
		_expect(view.plate.state_line.text == expected_state, id + " state: " + view.plate.state_line.text)
		_expect(view.plate.learn.disabled == (not status["allowed"]), id + " learn enablement")
		var description: String = Skills.description(id, next)
		Inline.apply_to(expected_rules, description)
		_expect(view.plate.rules.get_parsed_text() == expected_rules.get_parsed_text() and view.plate.rules.get_meta("inline_concept_keys") == Inline.concept_keys(description), id + " token-rendered rules and next rank")
		print("SKL03 CARD %s | %s | %s | enabled=%s" % [id, expected_eyebrow, expected_state, not view.plate.learn.disabled])

	expected_rules.free()

func _check_focus(view: SkillTreeView, tab: Button) -> void:
	var bearings: Dictionary = {"left": 180.0, "up": -90.0, "right": 0.0, "down": 90.0}
	var keys: Dictionary = {"left": KEY_LEFT, "up": KEY_UP, "right": KEY_RIGHT, "down": KEY_DOWN}
	print("SKL03 FOCUS origin | left | up | right | down")
	for id: String in Skills.ordered_ids():
		var targets := PackedStringArray()
		for direction: String in Directions:
			var start: Button = view.sigil.sockets[id]
			start.grab_focus()
			var origin: Vector2 = start.get_global_rect().get_center()
			var distance: float = INF
			var target: Control = start
			for candidate: String in Skills.ordered_ids():
				if candidate == id: continue
				var socket: Button = view.sigil.sockets[candidate]
				var offset: Vector2 = socket.get_global_rect().get_center() - origin
				if absf(wrapf(rad_to_deg(offset.angle()) - bearings[direction], -180.0, 180.0)) > 45.001: continue
				if offset.length() < distance - 0.001:
					distance = offset.length()
					target = socket
			if target == start and direction == "right":
				target = view.plate.reset if view.plate.learn.disabled else view.plate.learn
			elif target == start and direction == "up":
				target = tab
			_push_key(keys[direction])
			var actual: Control = _viewport.gui_get_focus_owner()
			_expect(actual == target, "%s %s expected %s got %s" % [id, direction, target.name, actual.name])
			targets.append(str(actual.name).trim_prefix("Skill_"))
			if target in [view.plate.reset, view.plate.learn]:
				_push_key(KEY_LEFT)
				_expect(start.has_focus(), id + " Left from plate returns to last socket")
		print("SKL03 FOCUS %s | %s" % [id, " | ".join(targets)])
	view.sigil.sockets["reavers_edge"].grab_focus()
	_push_key(KEY_ENTER)
	_expect(view.plate.learn.has_focus() and view.sigil.sockets["reavers_edge"].selected, "Confirm pins socket and moves focus to Learn")
	_push_key(KEY_TAB)
	_expect(view.plate.reset.has_focus(), "forward Tab reaches Reset after Learn")
	_push_key(KEY_TAB)
	_expect(tab.has_focus(), "forward Tab reaches the Skills tab after Reset")
	_push_key(KEY_TAB)
	_expect(view.sigil.sockets["reavers_edge"].has_focus(), "forward Tab cycles from Skills to the last socket")
	_push_key(KEY_TAB, true)
	_expect(tab.has_focus(), "Shift+Tab from the socket reaches the Skills tab")
	_push_key(KEY_TAB, true)
	_expect(view.plate.reset.has_focus(), "Shift+Tab from the Skills tab reaches Reset")
	_push_key(KEY_TAB, true)
	_expect(view.plate.learn.has_focus(), "Shift+Tab from Reset reaches Learn")
	view.sigil.sockets["firestorm"].grab_focus()
	_push_joy(JOY_BUTTON_DPAD_UP)
	_expect(tab.has_focus(), "D-pad Up at the top of the sigil reaches the Skills tab")

func _check_default_and_demo(view: SkillTreeView) -> void:
	var original: Dictionary = view.get("_options").duplicate(true)
	var options: Dictionary = original.duplicate(true)
	options["skill_ranks"] = {"reavers_edge": 3}
	view.configure(options)
	_expect(view.default_skill_id() == "kindling", "maxed Edge defaults to first learnable dial")
	options["level"] = 4
	view.configure(options)
	_expect(view.default_skill_id() == "reavers_edge", "no available skills falls back to the Edge")
	options["level"] = 20
	options["level_cost"] = 0
	view.configure(options)
	_expect(view.plate._progress_text.text == "Max level" and not view.plate._progress_bar.visible, "maximum level removes the progress meter")
	OS.set_environment(DemoEnv, "1")
	view.configure(original)
	view.sigil.sockets["firestorm"].grab_focus()
	_expect(view.plate.state_line.text == "Full game" and view.plate.learn.disabled, "demo locks Firestorm with the authored reason")
	var caption: Label = view.sigil.sockets["firestorm"].get_node_or_null("DemoKeystoneCaption")
	_expect(caption != null and caption.visible and caption.text == "Full game", "demo lock uses the existing caption")
	OS.set_environment(DemoEnv, "0")
	view.configure(original)

func _check_pointer_and_controller(view: SkillTreeView) -> void:
	view.sigil.sockets["reavers_edge"].grab_focus()
	_push_joy(JOY_BUTTON_DPAD_UP)
	_expect(view.sigil.sockets["kindling"].has_focus(), "controller D-pad uses the native sigil links")
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 1.0
	_viewport.push_input(stick, true)
	_expect(view.sigil.sockets["conductor"].has_focus(), "controller stick uses the same native links")
	stick.axis_value = 0.0
	_viewport.push_input(stick, true)
	var point: Vector2 = view.sigil.sockets["firestorm"].get_global_rect().get_center()
	var mouse := InputEventMouseMotion.new()
	mouse.position = point
	_viewport.push_input(mouse, true)
	_expect(view.focused_skill_id() == "firestorm", "hover previews Firestorm without pinning it")
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = point
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		_viewport.push_input(click, true)
	_expect(view.sigil.sockets["firestorm"].selected and view.plate.learn.has_focus(), "pointer click pins Firestorm and focuses Learn")

func _push_joy(button: int) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		_viewport.push_input(event, true)

func _check_socket_paint(view: SkillTreeView) -> void:
	var kindling: Button = view.sigil.sockets["kindling"]
	view.sigil.sockets["reavers_edge"].grab_focus()
	_push_joy(JOY_BUTTON_DPAD_UP)
	_expect(kindling.shows_navigation_focus(), "controller focus shows the dashed ring against a learned Fire socket")
	_push_key(KEY_DOWN)
	_push_key(KEY_UP)
	_expect(kindling.shows_navigation_focus(), "keyboard focus shows the dashed ring on Kindling")
	kindling.selected = true
	_expect(kindling.shows_navigation_focus() and kindling.selected, "pin and navigation focus coexist")
	var pointer := InputEventMouseMotion.new()
	pointer.position = kindling.get_global_rect().get_center()
	pointer.relative = Vector2(3, 1)
	_viewport.push_input(pointer, true)
	_expect(not kindling.shows_navigation_focus() and kindling.selected, "mouse hover leaves the inner pin without a dashed ring")
	var locked_ring: TextureRect = view.sigil.sockets["thunderhead"].get_node("Ring")
	_expect(locked_ring.material != null and is_equal_approx(locked_ring.material.get_shader_parameter("saturation"), 0.15) and is_equal_approx(locked_ring.self_modulate.r, 0.55), "an unavailable unlearned socket uses 15 percent saturation and 55 percent brightness")
	for id: String in ["reavers_edge", "firestorm", "kindling"]:
		var ring: TextureRect = view.sigil.sockets[id].get_node("Ring")
		_expect(ring.material == null and ring.self_modulate == Color.WHITE, "%s keeps its existing ring" % id)

func _check_button_press_identity() -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile({"kindling": 1}), false)
	if not _expect(scene != null, "press identity fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	var kindling: Button = view.sigil.sockets["kindling"]
	var conductor: Button = view.sigil.sockets["conductor"]
	_hover(kindling)
	view.plate.learn.grab_focus()
	var feedback: Node = root.get_node("CursorFeedback")
	var sound: int = feedback.feedback_counts().get("valid", 0)
	_key_event(KEY_ENTER, true)
	view.sigil.socket_exited.emit("kindling")
	_expect(view.focused_skill_id() == "kindling", "held Learn freezes hover-exit on the previewed card")
	_hover(conductor)
	_expect(view.focused_skill_id() == "kindling", "held Learn freezes hover on the skill shown at key down")
	_key_event(KEY_ENTER, false)
	_expect(Store.skill_ranks(Store.load_data()) == {"kindling": 2}, "key release learns the skill shown at key down")
	_expect(int(feedback.feedback_counts().get("valid", 0)) == sound + 1, "valid Learn sounds immediately once as travel begins")
	view.finish_motion()
	await process_frame

	kindling.grab_focus()
	var learn: Button = view.plate.learn
	learn.grab_focus()
	_hover(learn)
	var learn_point: Vector2 = learn.get_global_rect().get_center()
	_mouse_button(learn_point, true)
	_expect(view.focused_skill_id() == "kindling" and learn.is_pressed(), "native Learn hold begins on Kindling")
	view._show_card("conductor")
	_expect(view.focused_skill_id() == "conductor" and not learn.disabled and learn.has_focus() and learn.is_pressed(), "learnable Conductor is shown while Learn keeps focus and its native hold")
	var native_presses: Array[int] = [0]
	learn.pressed.connect(func() -> void: native_presses[0] += 1, CONNECT_ONE_SHOT)
	sound = feedback.feedback_counts().get("valid", 0)
	_mouse_button(learn_point, false)
	_expect(native_presses[0] == 1, "mouse release on the changed card emits native pressed")
	_expect(Store.skill_ranks(Store.load_data()) == {"kindling": 2}, "native Learn release with a changed card spends nothing")
	_expect(int(feedback.feedback_counts().get("valid", 0)) == sound, "native Learn release with a changed card plays no activation cue")
	view.finish_motion()
	await process_frame

	conductor.grab_focus()
	view.plate.reset.grab_focus()
	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	_viewport.push_input(press, true)
	_hover(kindling)
	_expect(view.focused_skill_id() == "conductor", "held controller Reset freezes socket hover")
	press.pressed = false
	_viewport.push_input(press, true)
	_expect(view.confirmation_open(), "controller release opens the unchanged Reset selection")
	view.close_confirmation()
	await _retire(scene)

func _check_shift_enter() -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile({"kindling": 1}), false)
	if not _expect(scene != null, "Shift+Enter fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	var kindling: Button = view.sigil.sockets["kindling"]
	var conductor: Button = view.sigil.sockets["conductor"]
	kindling.grab_focus()
	kindling.pressed.emit()
	var before: Dictionary = Store.load_data()
	var feedback: Node = root.get_node("CursorFeedback")
	var valid: int = feedback.feedback_counts()["valid"]
	_push_key(KEY_ENTER, true)
	_hover(conductor)
	_expect(Store.load_data() == before and feedback.feedback_counts()["valid"] == valid, "Shift+Enter neither learns nor sounds")
	_expect(view.focused_skill_id() == "conductor", "Shift+Enter leaves socket hover responsive")
	await _retire(scene)

func _check_native_activation_parity(sequence: Callable, label: String) -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile({"kindling": 1}), false)
	if not _expect(scene != null, "%s fixture installs" % label): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	view.sigil.sockets["kindling"].grab_focus()
	var learn: Button = view.plate.learn
	var plain := Button.new()
	plain.name = "PlainButton"
	view.plate.add_child(plain)
	plain.global_position = learn.global_position
	plain.size = learn.size
	var native_presses: Array[int] = [0]
	plain.pressed.connect(func() -> void: native_presses[0] += 1)
	var native_steps: Array[int] = sequence.call(plain, func() -> int: return native_presses[0])
	plain.free()
	var before: int = _saved_skill_points()
	var learn_steps: Array[int] = sequence.call(learn, func() -> int: return before - _saved_skill_points())
	print("SKL03 NATIVE %s | Learn %s | Button %s" % [label, learn_steps, native_steps])
	_expect(learn_steps == native_steps, "%s matches a plain Button at each step (Learn %s, Button %s)" % [label, learn_steps, native_steps])
	_expect(Skills.rank(Store.skill_ranks(Store.load_data()), "kindling") == 1 + native_presses[0], "%s purchases one rank per native activation" % label)
	await _retire(scene)

func _unrelated_key_up(button: Button, count: Callable) -> Array[int]:
	button.grab_focus()
	_hover(button)
	var point: Vector2 = button.get_global_rect().get_center()
	_key_event(KEY_SHIFT, true)
	_key_event(KEY_ENTER, true, true)
	_mouse_button(point, true, false, true)
	_expect(button.is_pressed(), "%s starts the unrelated key-up sequence with a native mouse hold" % button.name)
	_key_event(KEY_SHIFT, false)
	_key_event(KEY_ENTER, false)
	var on_key_up: int = count.call()
	_mouse_button(point, false)
	return [on_key_up, count.call()]

func _focus_loss_during_key_hold(button: Button, count: Callable) -> Array[int]:
	button.grab_focus()
	_key_event(KEY_SPACE, true)
	_expect(button.is_pressed(), "%s starts the focus loss sequence with a native Space hold" % button.name)
	# Keep the release outside this viewport, then send a fresh tap.
	_viewport.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	var on_focus_out: int = count.call()
	_key_event(KEY_SPACE, true)
	var on_fresh_down: int = count.call()
	_key_event(KEY_SPACE, false)
	return [on_focus_out, on_fresh_down, count.call()]

func _focus_loss_during_mouse_hold(button: Button, count: Callable) -> Array[int]:
	_hover(button)
	var point: Vector2 = button.get_global_rect().get_center()
	_mouse_button(point, true)
	_expect(button.is_pressed(), "%s starts the focus loss sequence with a native pointer hold" % button.name)
	_push_key(KEY_ENTER, true)
	_viewport.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	var on_focus_out: int = count.call()
	_mouse_button(point, false)
	return [on_focus_out, count.call()]

func _release_off_face_without_motion(button: Button, count: Callable) -> Array[int]:
	_hover(button)
	var face: Rect2 = button.get_global_rect()
	_mouse_button(face.get_center(), true)
	_expect(button.is_pressed(), "%s starts the off-face sequence with a native pointer hold" % button.name)
	var on_down: int = count.call()
	_mouse_button(Vector2(face.end.x, face.get_center().y), false)
	return [on_down, count.call()]

func _saved_skill_points() -> int:
	return Store.unspent_skill_points(Store.load_data())

func _check_accessibility_actions() -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile({"kindling": 1}), false)
	if not _expect(scene != null, "accessibility fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	view.sigil.sockets["kindling"].grab_focus()
	var feedback: Node = root.get_node("CursorFeedback")
	var valid: int = feedback.feedback_counts()["valid"]
	# BaseButton's accessibility default action emits pressed directly.
	view.plate.learn.pressed.emit()
	_expect(Store.skill_ranks(Store.load_data()) == {"kindling": 2} and feedback.feedback_counts()["valid"] == valid + 1, "standalone Learn activation learns and sounds once")
	view.finish_motion()
	view.plate.reset.pressed.emit()
	_expect(view.confirmation_open() and feedback.feedback_counts()["valid"] == valid + 2, "standalone Reset skills activation opens and sounds once")
	view.plate.keep.pressed.emit()
	_expect(not view.confirmation_open() and Store.moltshard_count(Store.load_data()) == Fixture.SHARDS and feedback.feedback_counts()["valid"] == valid + 3, "standalone Keep activation closes and sounds once")
	view.plate.reset.pressed.emit()
	view.plate.confirm.pressed.emit()
	_expect(Store.moltshard_count(Store.load_data()) == Fixture.SHARDS - 1 and Store.skill_ranks(Store.load_data()).is_empty() and feedback.feedback_counts()["valid"] == valid + 5, "standalone Reset confirm activation spends and sounds once")
	await _retire(scene)

func _check_stale_reset_press() -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile({"kindling": 1}), false)
	if not _expect(scene != null, "stale Reset skills press fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	var reset: Button = view.plate.reset
	view.sigil.sockets["conductor"].grab_focus()
	reset.grab_focus()
	_expect(view.focused_skill_id() == "conductor" and not reset.is_pressed(), "stale press fixture shows Conductor with Reset skills idle")
	# Model Godot clearing a touch-scroll hold without emitting button_up.
	view._plate_press_cards[reset] = "kindling"
	reset.pressed.emit()
	_expect(view.confirmation_open(), "stale press does not block accessibility Reset skills")
	_expect(not view._plate_press_cards.has(reset), "accessibility activation drops the stale press card")
	view.close_confirmation()
	view._plate_press_cards[reset] = "kindling"
	_push_key(KEY_SPACE)
	_expect(view.confirmation_open(), "stale press does not block the first fresh Space tap on Reset skills")
	await _retire(scene)

func _check_accessibility_during_hold() -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile({"kindling": 1}), false)
	if not _expect(scene != null, "accessibility during a pointer hold fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	view.sigil.sockets["kindling"].grab_focus()
	var learn: Button = view.plate.learn
	var point: Vector2 = learn.get_global_rect().get_center()
	var before: int = _saved_skill_points()
	_hover(learn)
	_mouse_button(point, true)
	_expect(learn.is_pressed() and _saved_skill_points() == before, "pointer down alone spends no points")
	learn.pressed.emit()
	_expect(_saved_skill_points() == before - 1, "accessibility activation during a hold immediately spends one point")
	view.finish_motion()
	_expect(_saved_skill_points() == before - 1, "Learn completion spends no additional points")
	_mouse_button(point, false, true)
	_expect(_saved_skill_points() == before - 2 and Skills.rank(Store.skill_ranks(Store.load_data()), "kindling") == 3, "the native cancelled release after completion spends one more point")
	await _retire(scene)

func _check_modified_mouse_release() -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile({"kindling": 1}), false)
	if not _expect(scene != null, "modified mouse fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	view.sigil.sockets["kindling"].grab_focus()
	var learn: Button = view.plate.learn
	var point: Vector2 = learn.get_global_rect().get_center()
	_hover(learn)
	_mouse_button(point, true)
	_key_event(KEY_SHIFT, true)
	_mouse_button(point, false, false, true)
	_key_event(KEY_SHIFT, false)
	_expect(Store.skill_ranks(Store.load_data()) == {"kindling": 2}, "changing Shift during a mouse hold still learns once")
	await _retire(scene)

func _check_press_during_learn(reduced: bool) -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile({"kindling": 1}), reduced)
	if not _expect(scene != null, "held Space fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	view.sigil.sockets["kindling"].grab_focus()
	Fixture.accept_button(view.plate.learn)
	view.set_process(false)
	_key_event(KEY_SPACE, true)
	_expect(Store.skill_ranks(Store.load_data()) == {"kindling": 2}, "Space held during Learn does not spend early")
	view.advance_feedback(view.LEARN_FADE if reduced else view.LEARN_TIME)
	_key_event(KEY_SPACE, false)
	_expect(Store.skill_ranks(Store.load_data()) == {"kindling": 3}, "Space pressed during %s motion learns on release after completion" % ("reduced" if reduced else "normal"))
	await _retire(scene)

func _check_touch_learn() -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile({"kindling": 1}), false)
	if not _expect(scene != null, "touch emulation fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	view.sigil.sockets["kindling"].grab_focus()
	var learn: Button = view.plate.learn
	_hover(learn)
	# Godot delivers touch-to-mouse emulation as mouse events on this device.
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.device = InputEvent.DEVICE_ID_EMULATION
		event.position = learn.get_global_rect().get_center()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		_viewport.push_input(event, true)
	_expect(Store.skill_ranks(Store.load_data()) == {"kindling": 2}, "Godot touch-to-mouse emulation learns once")
	await _retire(scene)

func _check_cancelled_press() -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile({"kindling": 1}), false)
	if not _expect(scene != null, "cancelled press fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	var socket: Button = view.sigil.sockets["kindling"]
	socket.grab_focus()
	socket.pressed.emit()
	var learn: Button = view.plate.learn
	var point: Vector2 = learn.get_global_rect().get_center()
	var feedback: Node = root.get_node("CursorFeedback")
	var sounds: Dictionary = feedback.feedback_counts()
	_mouse_button(point, true)
	_mouse_button(point, false, true)
	_expect(Store.skill_ranks(Store.load_data()) == {"kindling": 2}, "native cancelled pointer release learns once")
	_expect(feedback.feedback_counts()["valid"] == sounds["valid"] + 1, "native cancelled pointer release plays one activation cue")
	view.finish_motion()
	await process_frame

	var after_cancel: Dictionary = Store.load_data()
	_mouse_button(point, true)
	_hover(view.sigil.sockets["conductor"])
	_mouse_button(view.sigil.sockets["conductor"].get_global_rect().get_center(), false)
	_expect(Store.load_data() == after_cancel, "dragging off Learn before release does not learn")
	await process_frame
	point = learn.get_global_rect().get_center()
	_mouse_button(point, true)
	_mouse_button(point, false)
	_expect(Skills.rank(Store.skill_ranks(Store.load_data()), "kindling") == 3, "the next completed pointer click learns exactly one rank")
	await _retire(scene)

func _check_reduced_learn_publish() -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile({"kindling": 2}), true)
	if not _expect(scene != null, "reduced Learn fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	var kindling: Button = view.sigil.sockets["kindling"]
	var points: Label = scene.get("_progression_skill_points_label")
	kindling.grab_focus()
	kindling.pressed.emit()
	var publishes: Dictionary = {"card": 0, "completion": 0}
	view.skill_focused.connect(func(_id: String) -> void: publishes["card"] += 1)
	view.learn_presentation_finished.connect(func() -> void: publishes["completion"] += 1)
	var previous_points: int = int(points.text)
	_push_key(KEY_ENTER)
	view.set_process(false)
	_expect(publishes["card"] == 1 and int(points.text) == previous_points - 1 and kindling.get("_rank") == 2, "reduced Learn publishes the card and points while the socket starts fading")
	view.advance_feedback(view.LEARN_FADE)
	_expect(kindling.has_focus() and view.plate.learn.disabled, "maxed rank restores focus to its socket")
	_expect(kindling.get("_rank") == 3 and publishes == {"card": 1, "completion": 0} and int(points.text) == previous_points - 1, "reduced Learn completes without publishing a second card or header")
	await _retire(scene)

func _check_reset_decision_sound() -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile(), false)
	if not _expect(scene != null, "reset sound fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	var feedback: Node = root.get_node("CursorFeedback")
	view.plate.reset.grab_focus()
	_push_key(KEY_ENTER)
	var sounds: Dictionary = feedback.feedback_counts()
	_push_key(KEY_ENTER)
	_expect(not view.confirmation_open() and feedback.feedback_counts()["valid"] == sounds["valid"] + 1, "Keep has one sound immediately after opening Reset")
	view.plate.reset.grab_focus()
	_push_joy(JOY_BUTTON_A)
	sounds = feedback.feedback_counts()
	_push_joy(JOY_BUTTON_DPAD_RIGHT)
	_push_joy(JOY_BUTTON_A)
	_expect(view.is_reset_animating() and feedback.feedback_counts()["valid"] == sounds["valid"] + 1, "committed controller Reset has one sound immediately after opening")
	await _retire(scene)

func _check_dismissed_reset_hold() -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile(), false)
	if not _expect(scene != null, "dismissed Reset hold fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	var before: Dictionary = Store.load_data()
	var feedback: Node = root.get_node("CursorFeedback")
	var events: int = _reset_event_count()
	Fixture.accept_button(view.plate.reset)
	await process_frame
	var confirm: Button = view.plate.confirm
	_hover(confirm)
	var point: Vector2 = confirm.get_global_rect().get_center()
	_mouse_button(point, true)
	_expect(confirm.is_pressed(), "Reset confirmation has a native pointer hold before Escape")
	_push_key(KEY_ESCAPE)
	_expect(not view.confirmation_open(), "Escape dismisses the held Reset confirmation")
	_push_key(KEY_ENTER)
	_expect(view.confirmation_open(), "Enter reopens Reset confirmation before the old mouse-up")
	_mouse_button(point, false)
	await process_frame
	_expect(view.confirmation_open() and Store.load_data() == before and _reset_event_count() == events, "the dismissed confirmation never spends a Moltshard")
	var valid: int = feedback.feedback_counts()["valid"]
	_hover(confirm)
	point = confirm.get_global_rect().get_center()
	_mouse_button(point, true)
	_mouse_button(point, false)
	_expect(view.is_reset_animating() and Store.moltshard_count(Store.load_data()) == Fixture.SHARDS - 1 and _reset_event_count() == events + 1, "a fresh Reset confirmation spends exactly one Moltshard")
	_expect(feedback.feedback_counts()["valid"] == valid + 1, "a fresh Reset confirmation plays its own cue once")
	await _retire(scene)

func _check_learn_handoff() -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile({"kindling": 1}), false)
	if not _expect(scene != null, "learn handoff fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	var kindling: Button = view.sigil.sockets["kindling"]
	var gear: Button = scene.find_child("CharacterEquipmentTab", true, false)
	var points: Label = scene.get("_progression_skill_points_label")
	kindling.grab_focus()
	kindling.pressed.emit()
	var previous_card: String = view.plate.eyebrow.text
	var previous_state: String = view.plate.state_line.text
	var previous_points: String = points.text
	_push_key(KEY_ENTER)
	view.set_process(false)
	_expect(view.plate.eyebrow.text == previous_card and view.plate.state_line.text == previous_state and not view.plate.learn.disabled and points.text == previous_points, "normal Learn holds card, action and chip during travel")
	view.advance_feedback(view.LEARN_TIME * 0.5)
	_expect(kindling.get("_rank") == 1 and points.text == previous_points, "normal Learn keeps the old rank and chip halfway through travel")
	gear.grab_focus()
	view.advance_feedback(view.LEARN_TIME * 0.5)
	_expect(gear.has_focus(), "learn completion leaves focus outside the Skills view alone")
	_expect(kindling.get("_rank") == 2 and points.text == str(int(previous_points) - 1) and view.plate.eyebrow.text != previous_card and view.plate.state_line.text != previous_state, "normal Learn presents the new rank, card and chip together")
	view.plate.learn.grab_focus()
	_push_key(KEY_ENTER)
	view.set_process(false)
	scene.call("_switch_character_overlay_mode", "equipment")
	await process_frame
	var gear_dialog: Control = scene.get("_upgrade_dialog")
	var gear_focus: Control = gear_dialog.find_child("CharacterEquipmentTab", true, false)
	gear_focus.grab_focus()
	var gear_points: Label = scene.get("_progression_skill_points_label")
	var gear_controls: Array[Node] = gear_dialog.find_children("*", "Control", true, false)
	var refreshed: Dictionary = {"card": 0, "completion": 0}
	view.skill_focused.connect(func(_id: String) -> void: refreshed["card"] += 1)
	view.learn_presentation_finished.connect(func() -> void: refreshed["completion"] += 1)
	view.advance_feedback(view.LEARN_TIME)
	_expect(not view.is_visible_in_tree() and gear_focus.has_focus(), "hidden Skills completion preserves active Gear focus")
	_expect(gear_dialog == scene.get("_upgrade_dialog") and gear_controls == gear_dialog.find_children("*", "Control", true, false), "hidden Skills completion leaves Gear controls intact")
	_expect(gear_points == scene.get("_progression_skill_points_label") and int(gear_points.text) == Store.unspent_skill_points(Store.load_data()), "Gear shows committed Skill Points")
	_expect(refreshed == {"card": 0, "completion": 0}, "hidden Skills completion skips the obsolete card and header publication")
	scene.call("_switch_character_overlay_mode", "skills")
	_expect(view.is_visible_in_tree() and kindling.get("_rank") == 3, "returning to Skills presents the committed rank")
	await _retire(scene)

func _check_confirm_scope(campfire: bool) -> void:
	var level: int = Fixture.LEVEL - 1 if campfire else Fixture.LEVEL
	var scene: Node = await Fixture.install(_viewport, Fixture.profile(Fixture.MID_BUILD, Fixture.SHARDS, level), true, false, campfire)
	if not _expect(scene != null, "reset scope fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	var gear: Button = scene.find_child("CharacterEquipmentTab", true, false)
	var close: Button = scene.find_child("CloseCharacterOverlay", true, false)
	Fixture.accept_button(view.plate.reset)
	for control: Button in [gear, close]:
		var point: Vector2 = control.get_global_rect().get_center()
		_mouse_button(point, true)
		_mouse_button(point, false)
		_expect(control.get_focus_mode_with_override() == Control.FOCUS_NONE and view.confirmation_open() and view.plate.keep.has_focus(), "%s reset ignores clicks and focus on %s" % ["campfire" if campfire else "map", control.name])
	_push_key(KEY_TAB)
	_expect(view.plate.confirm.has_focus(), "Tab stays inside reset confirmation in every host")
	_push_key(KEY_ESCAPE)
	_expect(not view.confirmation_open() and scene.get("_upgrade_scrim").visible, "Escape dismisses reset in every host")
	gear.grab_focus()
	_expect(gear.has_focus(), "header focus works again after Keep")
	await _retire(scene)

func _check_spec_status() -> void:
	var spec: PackedStringArray = FileAccess.get_file_as_string("res://spec/meta_leveling.md").split("\n")
	_expect(spec.size() > 2 and spec[2] == "Status: complete through skl-06: ranked rules (skl-01, skl-02, skl-04), the Skills screen (skl-03, skl-05), Moltshard delivery (emb-01, emb-02) and art (skl-06).", "spec records the assembled skill tree through skl-06")

func _hover(control: Control) -> void:
	var event := InputEventMouseMotion.new()
	event.position = control.get_global_rect().get_center()
	_viewport.push_input(event, true)

func _mouse_button(point: Vector2, down: bool, canceled: bool = false, shift: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.canceled = canceled
	event.shift_pressed = shift
	_viewport.push_input(event, true)

func _check_unavailable() -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile(Fixture.MID_BUILD, 0), false)
	if not _expect(scene != null, "zero-shard fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	_expect(view.plate.reset.disabled and view.plate.reset_reason.text == "Defeat the first boss of a run to earn a Moltshard.", "no-shard build has the exact reset reason")
	view.plate.reset.pressed.emit()
	_expect(not view.confirmation_open(), "disabled reset cannot open confirmation")
	var tab: Button = scene.find_child("CharacterSkillsTab", true, false)
	view.sigil.sockets["kindling"].grab_focus()
	_expect(view.plate.learn.disabled and view.plate.reset.disabled, "maxed Kindling with no shards disables both actions")
	_push_key(KEY_TAB)
	_expect(tab.has_focus(), "forward Tab reaches Skills with both actions disabled")
	_push_key(KEY_TAB, true)
	_expect(view.sigil.sockets["kindling"].has_focus(), "Shift+Tab returns to the socket with both actions disabled")
	await _retire(scene)

func _check_refund(learn: bool) -> void:
	var scene: Node = await Fixture.install(_viewport, Fixture.profile({}), true, true)
	if not _expect(scene != null, "legacy fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	_expect(view.plate.migration_notice.is_visible_in_tree(), "migrated profile shows the pending notice in Skills")
	_expect(Store.load_data().has(Store.SKILL_MIGRATION_NOTICE_KEY), "painting does not consume the pending notice")
	if learn:
		Fixture.accept_button(view.plate.learn)
		_expect(not view.plate.migration_notice.visible and Store.skill_ranks(Store.load_data()).get("reavers_edge") == 1, "learn saves a rank and hides the notice")
		_expect(view._motion_time == view.LEARN_FADE and view.sigil.sockets["reavers_edge"].get("_rank") == 0, "reduced learn starts the rank fade from the prior socket")
		view.advance_feedback(view.LEARN_FADE * 0.5)
		_expect(view.sigil.sockets["reavers_edge"].get("_next_arc") == 0.5, "reduced learn fades the pending arc")
		view.advance_feedback(view.LEARN_FADE * 0.5)
		_expect(view.sigil.sockets["reavers_edge"].get("_rank") == 1, "reduced learn lands on the new rank")
		Fixture.accept_button(view.plate.reset)
		Fixture.accept_button(view.plate.confirm)
		_expect(view.is_reset_animating() and scene.get("_progression_skill_points_label").text == "12" and scene.get("_progression_moltshards_label").text == "1", "reduced reset switches both numbers immediately")
		view.advance_feedback(view.RESET_FADE)
		_expect(not view.is_reset_animating() and view.plate.reset.disabled, "reduced reset finishes within 0.2 seconds")
	else:
		scene.call("_close_card_upgrade_overlay")
		scene.call("_open_character_overlay", "skills")
		_expect(not view.plate.migration_notice.visible, "close clears the notice before reopening")
	_expect(not Store.load_data().has(Store.SKILL_MIGRATION_NOTICE_KEY), "notice ticket cleared on disk")
	await _retire(scene)

func _check_campfire(legacy: bool) -> void:
	var ranks: Dictionary = {} if legacy else Fixture.MID_BUILD
	var scene: Node = await Fixture.install(_viewport, Fixture.profile(ranks, Fixture.SHARDS, Fixture.LEVEL - 1), true, legacy, true)
	if not _expect(scene != null, "campfire fixture installs"): return
	var view: SkillTreeView = scene.get("_skill_tree_view")
	_expect(view.is_visible_in_tree() and Store.load_data()["level"] == Fixture.LEVEL, "production campfire purchase opens the shared Skills body")
	_check_geometry(view)
	if legacy:
		_expect(view.plate.migration_notice.is_visible_in_tree() and Store.load_data().has(Store.SKILL_MIGRATION_NOTICE_KEY), "the campfire can be the first host for the pending strip")
		scene.call("_close_card_upgrade_overlay")
		_expect(not Store.load_data().has(Store.SKILL_MIGRATION_NOTICE_KEY), "closing the campfire host clears the ticket")
	await _retire(scene)

func _push_key(key: int, shift: bool = false) -> void:
	for down: bool in [true, false]:
		_key_event(key, down, shift)

func _key_event(key: int, down: bool, shift: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.shift_pressed = shift
	event.pressed = down
	_viewport.push_input(event, true)

func _reset_event_count() -> int:
	var count: int = 0
	for event: Dictionary in Analytics.load_all_events():
		if event.get("event_type") == "progression_skill_reset": count += 1
	return count

func _expect(passes: bool, message: String) -> bool:
	_checks += 1
	if not passes: _failures.append(message)
	return passes

func _retire(scene: Node) -> void:
	scene.queue_free()
	await process_frame
