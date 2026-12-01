extends Control
const Preview = preload("res://scripts/event_reward_preview.gd")
const Separation = preload("res://scripts/event_reward_separation.gd")
const Tooltips = preload("res://scripts/event_reward_tooltips.gd")
const PAINTING_BRIGHTNESS: float = 0.70
var view: Control
var cache: Dictionary = {}
var current: Control
var current_line: Dictionary = {}
var preserve_painting: bool = false # The result receipt owns tone after a reward choice.
var _fade: Tween
var _pending_index: int = -1
var _pending_line: Dictionary = {}
var _pointer_refresh_queued: bool = false
var _pointer_position: Vector2
var _preparation_revision: int = 0
var _preparation_viewport: SubViewport
var _preparing: bool = false
var _builds: Array[Dictionary]
var _preparation_start_frame: int = 0
var _preparation_draws: int = 0
var _preparation_objects: int = 0
var _preparation_phase: String = "idle"
var _last_build_usec: int = 0
var _ready_cards: Array[Dictionary]
# Internal render preparation: allow container sorts, glyph uploads and shader
# pipelines to run before returning the existing controls to the hover layer.
const PREPARATION_DRAW_FRAMES: int = 2

func _ready() -> void:
	name = "EventHoverPreview"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_layout_preview, CONNECT_DEFERRED)
	set_process(false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		# A scene can be retired between object builds, before these roots have
		# entered the warm-up viewport. Node references do not own detached nodes.
		for reward: Control in cache.values():
			if is_instance_valid(reward) and reward.get_parent() == null: reward.free()

func prepare() -> void:
	if view.page != "choices": return
	for choice: Button in view.choices:
		if not choice.available: continue
		_queue_preview(Preview.hover_line(view.cached_preview_lines(choice.choice_id)))
		for row: RichTextLabel in choice.rows:
			_queue_preview(Preview.row_hover_line(row.get_meta("event_preview", {})))
	if _builds.is_empty() or _preparing: return
	_preparing = true
	_preparation_revision += 1
	_prepare_rendering(_preparation_revision)

func _queue_preview(line: Dictionary) -> void:
	var key: int = hash(line)
	if cache.has(key) or not Preview.can_build_hover_line(line): return
	var work: Dictionary = Preview.begin_build(line, view.run_state, false, true)
	_builds.append(work)
	cache[key] = work.stage

func _input(event: InputEvent) -> void:
	if not event is InputEventMouseMotion or not view.is_visible_in_tree() or view.page != "choices": return
	_pointer_position = event.position
	if _pointer_refresh_queued: return
	_pointer_refresh_queued = true
	# EventView routes choice hover and Godot finds the live GUI target first.
	_show_pointer_row.call_deferred()

func _show_pointer_row() -> void:
	_pointer_refresh_queued = false
	if not view.is_visible_in_tree() or view._closing or view._preview_input != view.PreviewInput.POINTER: return
	var choice: Control = get_viewport().gui_get_hovered_control()
	# The pointer can rest on non-choice controls (the art backdrop); the typed find rejects them.
	var index: int = view.choices.find(choice) if choice is Button else -1
	if index >= 0:
		show_choice(index, Preview.row_hover_line(choice.preview_row_at(_pointer_position)))

func _prepare_rendering(revision: int) -> void:
	# An undisplayed viewport exercises the actual cached nodes at their native
	# size. Hidden/alpha-zero nodes in the event canvas would skip first draw.
	_preparation_viewport = SubViewport.new()
	_preparation_viewport.name = "EventPreviewWarmup"
	# Attach first so cancellation owns the viewport even during configuration.
	add_child(_preparation_viewport)
	_preparation_viewport.world_2d = World2D.new()
	_preparation_viewport.disable_3d = true
	_preparation_viewport.gui_disable_input = true
	_preparation_viewport.transparent_bg = true
	_preparation_viewport.msaa_2d = get_viewport().msaa_2d
	_preparation_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var extent := Vector2(Preview.MAX_WIDTH, view.ART_RECT.size.y)
	_preparation_viewport.size = Vector2i((extent + Vector2.ONE * Separation.POOL_MARGIN * 2.0).ceil())
	# Keep the small render target, but initialize typography/layout against the
	# event's logical viewport. Reparenting preserves card size and screen inset,
	# so their guards cannot repair metrics cached at a different UI scale.
	_preparation_viewport.size_2d_override = Vector2i(get_viewport_rect().size)
	_preparation_phase = "building"
	_preparation_draws = 0
	_preparation_objects = 0
	_last_build_usec = 0
	if DisplayServer.get_name() == "headless":
		# Exercise real property assignments, attachment and disposal in logic
		# tests too. Only GPU draws are omitted by Godot's dummy renderer.
		while not _advance_preparation(): pass
		_finish_preparation(revision)
	else:
		# Do not add a card build to the load/open frame itself. Each later frame
		# owns one object (including _ready, shaping and its first texture upload).
		_preparation_start_frame = Engine.get_process_frames() + 1
		set_process(true)

func _process(_delta: float) -> void:
	if not _preparing: return
	if Engine.get_process_frames() < _preparation_start_frame: return
	if _advance_preparation():
		set_process(false)
		_warm_draws(_preparation_revision, RenderingServer.frame_post_draw)

func _advance_preparation() -> bool:
	if _builds.is_empty(): return true
	var started: int = Time.get_ticks_usec()
	var work: Dictionary = _builds[0]
	if Preview.build_next(work):
		var reward: Control = work.stage
		_restore_ready_cards(reward)
		var tooltips: Control = Tooltips.build(reward)
		if tooltips != null:
			for tooltip: Control in tooltips.get_children():
				tooltip.minimum_size_changed.connect(_layout_preview, CONNECT_DEFERRED)
		reward.get_node("Rewards").minimum_size_changed.connect(_layout_preview, CONNECT_DEFERRED)
		_preparation_viewport.add_child(reward)
		reward.position = Vector2.ONE * Separation.POOL_MARGIN
		_builds.pop_front()
	else:
		_preparation_objects += 1
		# Run the expensive CardWidget _ready for this one object now, retaining
		# its original 250x352 parent geometry. Other labels stay detached until
		# the original fit has been measured. The same card is restored, not cloned.
		var object: Control = work.last_object
		var card: Control = object.find_child("CardWidget", true, false) as Control
		if card != null and not card.is_node_ready():
			var parent: Control = card.get_parent() as Control
			var host := Control.new()
			_preparation_viewport.add_child(host)
			host.position = Vector2.ONE * Separation.POOL_MARGIN
			host.size = parent.size
			host.scale = parent.scale
			card.reparent(host, false)
			Preview.ignore_input(card)
			# Deferred title/summary fits need a live canvas between build frames.
			_ready_cards.append({"stage": work.stage, "card": card, "parent": parent, "host": host})
	_last_build_usec = Time.get_ticks_usec() - started
	return _builds.is_empty()

func _restore_ready_cards(stage: Control) -> void:
	for index: int in range(_ready_cards.size() - 1, -1, -1):
		var ready: Dictionary = _ready_cards[index]
		if ready.stage != stage: continue
		var card: Control = ready.card
		card.reparent(ready.parent, false)
		var factor: float = 1.0
		var ancestor: Control = ready.parent
		while ancestor != stage:
			factor *= ancestor.scale.x
			ancestor = ancestor.get_parent() as Control
		# The detached fit could not visit cards held on their live ready canvas.
		Separation.decorate(card, factor)
		(ready.host as Control).queue_free()
		_ready_cards.remove_at(index)

func _warm_draws(revision: int, rendered_frame: Signal) -> void:
	_preparation_phase = "drawing"
	for frame: int in range(PREPARATION_DRAW_FRAMES):
		await rendered_frame
		if revision != _preparation_revision: return
		_preparation_draws += 1
	_finish_preparation(revision)

func _finish_preparation(revision: int) -> void:
	if revision != _preparation_revision: return
	for reward: Control in cache.values():
		if reward.get_parent() != _preparation_viewport: continue
		reward.hide()
		reward.reparent(self, false)
		reward.position = view.ART_RECT.get_center() - reward.size * 0.5
	_preparation_viewport.queue_free()
	_preparation_viewport = null
	_preparing = false
	_preparation_phase = "ready"
	show_pending()

## Debug/proof counters only; no analytics or saved state.
func preparation_snapshot() -> Dictionary:
	return {"active": _preparing, "phase": _preparation_phase, "pending_previews": _builds.size(), "objects_built": _preparation_objects, "draws": _preparation_draws, "last_build_ms": float(_last_build_usec) / 1000.0, "viewport_owned": is_instance_valid(_preparation_viewport) and _preparation_viewport.get_parent() == self}

func show_choice(index: int, row_line: Dictionary = {}) -> void:
	if view.page != "choices" or index < 0 or index >= view.choices.size() or not view.choices[index].available:
		conceal()
		return
	if bool(view.get("_busy")) or _preparing:
		_pending_index = index
		_pending_line = row_line
		return
	var line: Dictionary = row_line if not row_line.is_empty() else Preview.hover_line(view.cached_preview_lines(view.choices[index].choice_id))
	if line == current_line and current != null and current.visible: return
	var key: int = hash(line)
	if line.is_empty() or not cache.has(key): conceal(); return
	if _fade != null: _fade.kill()
	if current != null: current.hide()
	current = cache[key]
	current_line = line
	current.show()
	_layout_preview()
	current.modulate.a = 0 if not view.reduced_motion else 1
	if view.reduced_motion:
		view.set_hover_preview_brightness(PAINTING_BRIGHTNESS)
	else:
		_fade = create_tween().set_parallel(true)
		_fade.tween_property(current, "modulate:a", 1.0, Separation.FADE_IN_SECONDS)
		_fade.tween_method(view.set_hover_preview_brightness, view.preview_brightness, PAINTING_BRIGHTNESS, Separation.FADE_IN_SECONDS)

func _layout_preview() -> void:
	if not is_instance_valid(current) or not current.is_visible_in_tree(): return
	Preview.refit(current)
	current.scale = Vector2.ONE
	current.position = view.ART_RECT.get_center() - current.size * 0.5
	var tooltips: Control = current.get_node_or_null("EventRewardTooltips")
	var art_bounds: Rect2 = view.ART_RECT
	art_bounds.end.x = minf(art_bounds.end.x, view.column.position.x - Tooltips.GAP)
	Tooltips.place(current, tooltips, art_bounds, current.get_node("Rewards").scale.x)

func conceal(instant: bool = false) -> void:
	_pending_index = -1
	_pending_line = {}
	if not instant and not view.reduced_motion and current_line.is_empty(): return
	if _fade != null: _fade.kill()
	current_line = {}
	if current == null or instant or view.reduced_motion:
		if current != null: current.hide()
		if not preserve_painting: view.set_hover_preview_brightness(1)
		return
	var previous: Control = current
	_fade = create_tween().set_parallel(true)
	_fade.tween_property(previous, "modulate:a", 0.0, Separation.FADE_OUT_SECONDS)
	if not preserve_painting: _fade.tween_method(view.set_hover_preview_brightness, view.preview_brightness, 1.0, Separation.FADE_OUT_SECONDS)
	_fade.chain().tween_callback(previous.hide)

func show_pending() -> void:
	var index: int = _pending_index
	var line: Dictionary = _pending_line
	_pending_index = -1
	_pending_line = {}
	if index >= 0: show_choice(index, line)

func clear() -> void:
	_preparation_revision += 1
	_preparing = false
	set_process(false)
	_builds.clear()
	_ready_cards.clear()
	_preparation_phase = "idle"
	conceal(true)
	for reward: Control in cache.values():
		if is_instance_valid(reward) and reward.get_parent() == null: reward.free()
	for child: Node in get_children(): remove_child(child); child.free()
	cache.clear()
	current = null
	_preparation_viewport = null
