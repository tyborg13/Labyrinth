extends "res://tools/fel18/probe.gd"

const Hover = preload("res://tools/qa144/hover_watch.gd")
const OUTGOING_SLOT: int = 1
const INCOMING_SLOT: int = 2
const FRAMES_BEFORE_CLICK: int = 3
const FRAMES_AFTER_CLICK: int = 3
const BODY_SAMPLE_GRID: int = 20

var _before_click: Array[Image]
var _click_taken: bool = false
var _crop := Rect2()


func _run_special() -> bool:
	_case = {"fight": "05", "size": 5, "interaction": "movie"}
	if not _movie or not await begin("release-click"):
		_abort("movie proof requires the fight 05 MovieWriter setup")
		return true
	var gestures := Gestures.new(self)
	var side: String = OS.get_environment("QA146_MOVIE_SIDE")
	var replay_path: String = OS.get_environment("QA146_MOVIE_REPLAY")
	var replay: Dictionary = {}
	if not replay_path.is_empty():
		replay = JSON.parse_string(FileAccess.get_file_as_string(replay_path))
	var hand: Control = _scene.hand_box
	var centers: Array[Vector2]
	for slot: Control in hand.get_children():
		centers.append(hand.resting_slot_rect(slot).get_center())
	var left: float = hand.resting_slot_rect(hand.get_child(0)).position.x - Gestures.SWEEP_MARGIN
	var right: float = hand.resting_slot_rect(hand.get_child(-1)).end.x + Gestures.SWEEP_MARGIN
	var prior_hover: int = -1
	await tick(EVIDENCE_LEAD)
	for frame: int in range(Gestures.MOVIE_PASS_FRAMES + 1):
		var x: float = lerpf(left, right, float(frame) / Gestures.MOVIE_PASS_FRAMES)
		point(Vector2(x, gestures._line_y(centers, x)))
		await tick()
		var active_hover: int = _scene._hovered_card_index
		var click := Vector2.INF
		if replay.is_empty() and prior_hover == OUTGOING_SLOT and active_hover == INCOMING_SLOT:
			click = _release_mismatch(gestures)
		elif not replay.is_empty() and frame == int(replay["sweep_frame"]):
			var endpoint: Array = replay["click"]
			click = Vector2(endpoint[0], endpoint[1])
		prior_hover = active_hover
		if click == Vector2.INF:
			continue
		await _click_and_play(side, gestures, click, frame)
		return true
	_abort("did not find the slot 1-to-2 transfer click")
	return true


func _release_mismatch(gestures: RefCounted) -> Vector2:
	var source: Control = _scene._hand_card_control(OUTGOING_SLOT)
	var transform: Transform2D = source.get_global_transform_with_canvas()
	for y: int in range(1, BODY_SAMPLE_GRID):
		for x: int in range(1, BODY_SAMPLE_GRID):
			var point: Vector2 = transform * (source.size * Vector2(x, y) / BODY_SAMPLE_GRID)
			if not Rect2(Vector2.ZERO, Vector2(Plan.SIZE)).has_point(point):
				continue
			var input_index: int = _scene.hand_box.card_index_at_point(point)
			if (input_index >= 0 and input_index != OUTGOING_SLOT
				and Hover.drawn_index(_scene, point, true) == OUTGOING_SLOT
				and bool(gestures._options(input_index).get("playable", false))):
				return point
	return Vector2.INF


func _click_and_play(side: String, gestures: RefCounted, click: Vector2, frame: int) -> void:
	var hand: Array = gestures._hand().duplicate()
	var drawn: int = Hover.drawn_index(_scene, click, true)
	var drawn_id: String = str(hand[drawn]) if drawn >= 0 else "none"
	var received: Array[int]
	var handlers: Dictionary = {}
	for index: int in range(hand.size()):
		var card: Control = _scene._hand_card_control(index)
		var handler: Callable = func() -> void: received.append(index)
		handlers[card] = handler
		card.activated.connect(handler)
	point(click)
	button(MOUSE_BUTTON_LEFT, true)
	button(MOUSE_BUTTON_LEFT, false)
	for card: Control in handlers:
		if is_instance_valid(card): card.activated.disconnect(handlers[card])
	_click_taken = true
	for image: Image in _before_click:
		_save_strip_frame(image)
	await tick(FRAMES_AFTER_CLICK)
	var played_id := "none"
	if received.size() == 1 and _scene._selected_card_index == received[0]:
		var index: int = received[0]
		var pending: Array[Vector2i] = gestures._targets(_scene._pending_target_tiles)
		var confirm: Vector2 = gestures._card_point(index) if pending.is_empty() else gestures._tile_point(pending.back())
		point(confirm)
		await tick()
		button(MOUSE_BUTTON_LEFT, true)
		button(MOUSE_BUTTON_LEFT, false)
		if await gestures._after_play(str(hand[index])):
			played_id = str(hand[index])
	var witness: String = "MOVIE SMOKE" if _dry else "NATIVE"
	print("QA146 %s %s clicked_drawn=%s played=%s" % [witness, side, drawn_id, played_id])
	var witnessed: bool = _movie_strip_frames == FRAMES_BEFORE_CLICK + FRAMES_AFTER_CLICK
	_json(_output.path_join("movie.json"), {
		"crop": [_crop.position.x, _crop.position.y, _crop.size.x, _crop.size.y],
		"sweep_frame": frame, "click": Observe.xy(click), "drawn": drawn_id, "played": played_id})
	if not witnessed or played_id == "none" or drawn != OUTGOING_SLOT or ((played_id == drawn_id) != (side == "branch")):
		_abort("movie click did not witness the requested release/branch play")


func _movie_sample() -> void:
	if not _dry:
		await RenderingServer.frame_post_draw
	if _click_taken and _movie_strip_frames >= FRAMES_BEFORE_CLICK + FRAMES_AFTER_CLICK:
		return
	var image: Image
	if not _dry:
		image = _viewport.get_texture().get_image()
		if image == null or image.get_size() != Plan.SIZE:
			_abort("movie frame was not 1920x1080")
			return
	for index: int in range(_scene.hand_box.get_child_count()):
		var card: Control = _scene._hand_card_control(index)
		var rect: Rect2 = card.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, card.size)
		_crop = _crop.merge(rect) if _crop.has_area() else rect
	if _click_taken:
		_save_strip_frame(image)
	else:
		_before_click.append(image)
		if _before_click.size() > FRAMES_BEFORE_CLICK:
			_before_click.pop_front()


func _save_strip_frame(image: Image) -> void:
	_movie_strip_frames += 1
	if _dry:
		return
	var path: String = _output.path_join("movie-%02d.png" % _movie_strip_frames)
	if image.save_png(path) != OK:
		_abort("could not save " + path)
	print(path)
