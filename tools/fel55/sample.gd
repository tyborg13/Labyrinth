extends "res://spec/peer_benchmark/director_tools/real_fight_clip_probe.gd"
## Sample the unchanged three-round director fixtures on either revision.

const CaptionPixels = preload("res://tools/fel55/caption_pixels.gd")
const OUTPUT_FOLDER := "user://probes/fel55"
const OVERLAY_PATH := "BoardUnderlay/EnemyReasonOverlay"

var _banner: Label
var _samples: Array[Dictionary]
var _live: Dictionary
var _saved_witnesses: Dictionary = {}
var _callouts: Script
var _release_draw: Dictionary
var _title_trace: Array
var _pixels := CaptionPixels.new()

func _parse_capture_args(args: PackedStringArray) -> Dictionary:
	_capture_output = OUTPUT_FOLDER
	return super._parse_capture_args(args)

func _check_actor_footing(_actor: Dictionary, _native_renderer: bool) -> void:
	pass

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		process_frame.connect(RenderingServer.frame_post_draw.emit)
	super._initialize()

func _settle_capture() -> void:
	await super._settle_capture()
	if OS.get_environment("FEL55_REDUCED_MOTION") == "1":
		var settings: Dictionary = _capture_scene.get("_settings").duplicate(true)
		settings["reduced_motion"] = true
		_capture_scene.call("_on_settings_changed", settings)

func _sample_frames() -> void:
	_banner = _capture_scene.get("action_banner")
	_callouts = load("res://scripts/intent_callouts.gd")
	var owner: Control = _capture_board.get("_hud_render_layer")
	if owner == null: owner = _capture_board
	owner.connect("intent_callout_drawn", _observe_release_draw.bind(owner))
	if _validate_only:
		process_frame.connect(_sample)
	else:
		_check(_pixels.load_reference(), "Load the release caption scrim")
		if _pixels.release_scrim != null: _pixels.install(self, _banner)
		RenderingServer.frame_post_draw.connect(_sample)
	await super._sample_frames()
	_finish_reason()
	if _validate_only:
		process_frame.disconnect(_sample)
	else:
		RenderingServer.frame_post_draw.disconnect(_sample)
	_pixels.close()
	_manifest["fel55"] = {"callouts": _samples, "title_trace": _title_trace,
		"title_pixels": null if _validate_only else (_pixels.identical and _pixels.frames > 0),
		"title_pixel_trace": _pixels.pixel_trace}
	print("FEL55 FIXTURE %s rounds=%s callouts=%d title_states=%d" % [
		_capture_label, OS.get_environment("CLIP_ROUNDS"), _samples.size(), _title_trace.size()])
	if _samples.is_empty(): print("FEL55 NO CALLOUT fixture=" + _capture_label)

func _observe_release_draw(layout: Dictionary, owner: Control) -> void:
	_release_draw = {"entry": layout["entry"], "rect": _capture_canvas_transform(owner) * (layout["rect"] as Rect2)}

func _sample() -> void:
	var title_rect: Rect2 = _capture_canvas_transform(_banner) * Rect2(Vector2.ZERO, _banner.size)
	var scrim: Control = _banner.get_node("ActionCaptionScrim")
	var scrim_rect: Rect2 = _capture_canvas_transform(scrim) * scrim.caption_scrim_rect()
	var title: Array = [_banner.text, _banner.is_visible_in_tree(), _rect_json(title_rect), _rect_json(scrim_rect)]
	if _title_trace.is_empty() or _title_trace.back() != title: _title_trace.append(title)
	var overlay: Control = _capture_scene.get_node_or_null(OVERLAY_PATH)
	var witness: Dictionary = _reason_witness(overlay)
	if witness.is_empty():
		_finish_reason()
		if _banner.visible: _save_witness("rest")
		return
	var entry: Dictionary = witness["entry"]
	var rect: Rect2 = witness["rect"]
	var key: Array = [entry.get("actor_key", ""), entry["text"]]
	if _live.get("key", []) != key:
		_finish_reason()
		_live = {"key": key, "frames": 0, "title_overlap": 0, "max_frame_step_px": 0.0, "covered": 0}
		if overlay != null:
			var body: Rect2 = witness["body"]
			var anchor: Rect2 = witness["anchor"]
			_live.merge({"above_gap_px": anchor.position.y - rect.end.y,
				"centre_dx_px": rect.get_center().x - body.get_center().x, "clamps": witness["clamps"]})
	if not _banner.text.is_empty() and _banner.is_visible_in_tree() and rect.intersects(title_rect):
		_live["title_overlap"] += 1
	if _live.has("previous"):
		_live["max_frame_step_px"] = maxf(_live["max_frame_step_px"], rect.position.distance_to(_live["previous"]))
	_live["previous"] = rect.position
	_live["frames"] += 1
	if overlay == null:
		if _release_sprite_overlap(rect): _live["covered"] += 1
	else:
		var over_board: bool = overlay.get_parent() == _capture_board.get_parent() and overlay.get_index() > _capture_board.get_index() and overlay.z_index == RenderingServer.CANVAS_ITEM_Z_MAX and not overlay.z_as_relative
		var under_ui: bool = _canvas_layer(overlay) < _canvas_layer(_banner)
		if not over_board: _live["covered"] += 1
		_check(over_board and under_ui, "Reason paints above the board and below UI chrome")
		_check(not _banner.is_visible_in_tree() or not rect.intersects(scrim_rect), "Reason clears the caption scrim")
	_save_witness(str(entry["text"]).to_lower().replace(" ", "_") + "_reason")

func _reason_witness(overlay: Control) -> Dictionary:
	if overlay != null:
		if not overlay.is_visible_in_tree(): return {}
		var layout: Dictionary = overlay.get("layout").duplicate(false)
		if layout.is_empty(): return {}
		var transform: Transform2D = _capture_canvas_transform(overlay)
		for field: String in ["rect", "anchor", "body"]: layout[field] = transform * (layout[field] as Rect2)
		return layout
	var entries: Array = _capture_board.presentation.get("intent_callouts", [])
	if entries.is_empty(): return {}
	if not _release_draw.is_empty() and _release_draw["entry"] == entries[0]: return _release_draw
	for layout: Dictionary in _callouts.layouts(_capture_board, entries):
		return {"entry": layout["entry"], "rect": _capture_canvas_transform(_capture_board) * (layout["rect"] as Rect2)}
	return {}

func _release_sprite_overlap(rect: Rect2) -> bool:
	var transform: Transform2D = _capture_canvas_transform(_capture_board)
	for sprite: Rect2 in _capture_board.call("rendered_visual_rects", false, true):
		if rect.intersects(transform * sprite): return true
	return false

func _canvas_layer(item: Node) -> int:
	while item != null:
		if item is CanvasLayer: return item.layer
		item = item.get_parent()
	return 0

func _finish_reason() -> void:
	if _live.is_empty(): return
	_live.erase("previous")
	_samples.append(_live)
	_live = {}

func _save_witness(kind: String) -> void:
	if _validate_only or _saved_witnesses.has(kind): return
	_saved_witnesses[kind] = true
	var image: Image = root.get_texture().get_image()
	var path: String = _capture_output.path_join("%s_%s.png" % [_capture_label, kind])
	_check(image != null and image.get_size() == FRAME_SIZE and image.save_png(path) == OK, "Save 1920×1080 " + kind + " frame")
	print(ProjectSettings.globalize_path(path))
