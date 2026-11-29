extends "res://tools/run_hunt.gd"
## Observe the seeded production hunt without replacing gameplay or persistence.
const Observe = preload("res://tools/qa144/victory_watch.gd")
const Census = preload("res://tools/qa144/growth.gd")
const Hover = preload("res://tools/qa144/hover_watch.gd")

var _watch := Observe.new()
var _hover := Hover.new()
var _sections_seen: Dictionary = {}
var _combat_sections_seen: Dictionary = {}
var _last_action: Dictionary = {}
var _reduced: bool = false

func _initialize() -> void:
	_reduced = OS.get_environment("QA144_REDUCED") == "1"
	super._initialize()
	if transcript == null: return
	root.mode = Window.MODE_WINDOWED
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.size = Hover.BOARD_SIZE
	root.content_scale_size = Hover.BOARD_SIZE
	root.gui_embed_subwindows = true
	Engine.max_fps = 0 if "--fixed-fps" in OS.get_cmdline_args() else SAMPLE_FPS
	if _reduced:
		var settings: Dictionary = Settings.load_settings()
		settings["reduced_motion"] = true
		Settings.save_settings(settings)
	RenderingServer.frame_post_draw.connect(_observe)

func _enter_scene(resume: bool) -> void:
	super._enter_scene(resume)
	_watch.attach(scene)
	_hover.attach(scene)

func _record(action: Dictionary) -> void:
	super._record(action)
	_last_action = action.duplicate(false)
	_last_action["decision"] = decision

func _check_room_leaks(_sample: Dictionary) -> void:
	# Compare like boundaries with full pool and ownable-rig counts.
	var key: String = _section_key()
	if _sections_seen.has(key): return
	_sections_seen[key] = true
	_emit("qa144_growth", Census.sample(self, "entry"))

func _section_key() -> String:
	return "%s:%s" % [scene._run_state.get("run_index"), _context()["section"]]

func _tick() -> void:
	if is_instance_valid(scene) and not busy and not scene._animation_lock and settle_frames == 0 and scene._run_state.get("mode") == "combat":
		var key: String = _section_key()
		if not _combat_sections_seen.has(key):
			_combat_sections_seen[key] = true
			_emit("qa144_growth", Census.sample(self, "first_combat"))
		if _hover.can_start(scene) and not scene._dialogue_active and policy.side_actions_available(scene) and not policy.browsing(scene):
			busy = true
			await _hover.sweep(self)
			busy = false
			return
	super._tick()

func _run_side(kind: String) -> void:
	if _reduced and kind == "reduced_motion":
		busy = false
		return
	await super._run_side(kind)

func _observe() -> void:
	if finished or not is_instance_valid(scene) or scene.board_view == null: return
	_watch.sample(self)
	_hover.during_action(self)
