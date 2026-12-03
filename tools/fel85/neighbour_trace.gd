extends "fixture.gd"
## Compare real GUI button ownership with the topmost painted hand surface.

const GREY_INDEX := 0
const PLAY_INDEX := 2
const SAMPLE_STEP := 5
const TRACE_LIMIT := 3

var mismatches: int = 0
var traced: int = 0

func _run() -> void:
	if await _start():
		await _trace()
	print("FEL85 NEIGHBOUR presses=%d mismatches=%d" % [traced, mismatches])
	if not OS.get_cmdline_user_args().has("--baseline"):
		_check(mismatches == 0, "the press never goes to a different hand card")
	await _finish()

func _trace() -> void:
	await _load(_run_with_hand(FULL_HAND))
	_check(not scene._card_play_options_for_index(GREY_INDEX).get("any_playable", true), "left card is grey")
	var point: Vector2 = _card_point(GREY_INDEX)
	_motion(point)
	_press("grey painted face", point)
	await _wait(_hand_at_rest)
	_trace_painted_overlap("raised painted overlap")
	var points: Array[Vector2] = _overlap_points()
	print("FEL85 NEIGHBOUR raised overlap candidates=", points.size())
	for sample: Vector2 in points.slice(0, TRACE_LIMIT):
		_press("raised overlap", sample)
		if scene._selected_card_index >= 0:
			await scene._on_cancel_requested()
			break
	_motion(PARKED_POINTER, point)
	await scene._on_card_pressed(PLAY_INDEX)
	_check(scene._selected_card_index == PLAY_INDEX, "targetless card selected for real play")
	_play()
	if not _check(await _wait(_play_reflow_open), "hand is actionable during the actual post-play re-fan"): return
	var grey: int = 0
	point = _card_point(grey)
	_motion(point)
	_press("post-play grey face", point)
	_trace_painted_overlap("post-play painted overlap")
	for sample: Vector2 in _overlap_points().slice(0, TRACE_LIMIT):
		_press("post-play overlap", sample)

func _play() -> void:
	await scene._on_confirm_card_play_pressed()

func _hand_at_rest() -> bool:
	return not scene.hand_box.is_emphasis_moving() and not scene.hand_box.is_sliding()

func _play_reflow_open() -> bool:
	return scene._combat_state["deck"]["hand"][PLAY_INDEX] != FULL_HAND[PLAY_INDEX] and not scene._hero_input_blocked()

func _trace_painted_overlap(stage: String) -> void:
	var grey: CardWidget = _card(GREY_INDEX)
	var neighbour: CardWidget = _card(GREY_INDEX + 1)
	var inverse_grey: Transform2D = grey.get_global_transform_with_canvas().affine_inverse()
	var inverse_neighbour: Transform2D = neighbour.get_global_transform_with_canvas().affine_inverse()
	var grey_rect := Rect2(Vector2.ZERO, grey.size)
	var neighbour_rect := Rect2(Vector2.ZERO, neighbour.size)
	var bounds: Rect2 = (grey.get_global_transform_with_canvas() * grey_rect).intersection(canvas.get_visible_rect())
	for y: int in range(ceili(bounds.position.y), floori(bounds.end.y), SAMPLE_STEP):
		for x: int in range(ceili(bounds.position.x), floori(bounds.end.x), SAMPLE_STEP):
			var point := Vector2(x, y)
			if grey_rect.has_point(inverse_grey * point) and neighbour_rect.has_point(inverse_neighbour * point):
				_press(stage, point)
				return
	print("FEL85 NEIGHBOUR %s has no intersecting painted faces" % stage)

func _overlap_points() -> Array[Vector2]:
	var samples: Array[Vector2]
	var card: CardWidget = _card(GREY_INDEX)
	var fan: HandFanContainer = scene.hand_box
	var focus_owner: Control = fan.pointer_hover_card
	if focus_owner != card: return samples
	var viewport_rect: Rect2 = canvas.get_visible_rect()
	for y: int in range(ceili(viewport_rect.end.y) - 1, floori(_card_point(GREY_INDEX).y), -SAMPLE_STEP):
		for x: int in range(0, ceili(viewport_rect.end.x), SAMPLE_STEP):
			var point := Vector2(x, y)
			var drawn: Control = fan.surface_at_point(point, false)
			if drawn != null and drawn != card and fan.surface_at_point(point) == card:
				samples.append(point)
	return samples

func _press(stage: String, point: Vector2) -> void:
	var fan: HandFanContainer = scene.hand_box
	var drawn: int = fan.card_index_at_point(point, false)
	var preferred: int = fan.card_index_at_point(point)
	var sliding: bool = fan.is_sliding()
	_button(point, true)
	var owner: CardWidget = fan.pointer_press_card as CardWidget
	var pressed: int = scene._hand_card_index_for_widget(owner)
	_button(point, false)
	traced += 1
	if drawn != pressed: mismatches += 1
	print("FEL85 NEIGHBOUR %s point=%s drawn=%d preferred=%d pressed=%d selected=%d sliding=%s" %
		[stage, point, drawn, preferred, pressed, scene._selected_card_index, sliding])
