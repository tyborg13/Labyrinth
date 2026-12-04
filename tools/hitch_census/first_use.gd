extends RefCounted
## Sparse renderer ledger fed by the census observer's existing frame boundaries.
const Span = preload("res://tools/perf173/spans.gd")
const Work = preload("res://tools/perf173/draw_work.gd")
const PerfTrace = preload("res://tools/perf173/trace.gd")
const SLOW_MS: float = 50.0
const FREEZE_MS: float = 100.0
const RUN_PHASES: Array[String] = ["room", "pre_battle", "combat", "reward", "event", "campfire",
	"treasure", "escape", "victory", "defeat", "embrace"]
const OVERLAYS: Dictionary = {"_run_end_recap": "recap", "_large_map_scrim": "map",
	"_event_view": "event", "_settings_panel": "settings", "_grimoire_scrim": "grimoire",
	"_upgrade_scrim": "character", "_pile_scrim": "pile", "_menu_scrim": "menu",
	"_scavenger_shop_view": "scavenger", "_graftwright_view": "graftwright"}
const TOUR_FIGHTS: Dictionary = {"craghide": "guardian", "guardian": "guardian",
	"dragon": "dragon", "tharokh": "dragon", "boss": "boss"}

var step: String = ""
var step_phase: String = ""
var tour_stop: String = ""
var beats: Array[Dictionary]
var observations: Array[Dictionary]
var snapshot: Dictionary
var cover_times_ms: Dictionary
var cover_max_game_ms: Dictionary
var _native: bool
var _cache_seen: Dictionary
var _startup_cache: PackedStringArray
var _room_key: Array
var _room_metadata: Dictionary
var _tour_setup: bool

func _init(native: bool) -> void:
	_native = native
	Work.first_session = true
	Work.active = native
	Span.active = true
	if native:
		var baseline_path: String = OS.get_environment("LABYRINTH_FIRST_SESSION_CACHE_BASELINE")
		_cache_seen = JSON.parse_string(FileAccess.get_file_as_string(baseline_path))
		_startup_cache = _cache_diff()

func mark(action: String, phase: String) -> void:
	if phase.begins_with("fixture_"):
		tour_stop = action
		set_step("", "")
		_tour_setup = phase != "fixture_revealed"
	elif phase == "tour_open" or phase == "tour":
		tour_stop = action
	if phase == "enemy_round" or phase == "round_complete":
		set_step(str(TOUR_FIGHTS.get(tour_stop, "combat")), phase)

func set_step(scene_phase: String, action: String) -> void:
	step_phase = scene_phase
	step = action

func register(node: Node) -> void:
	if _native and node is CanvasItem:
		node.draw.connect(Work.observe_item.bind(node))

func capture(tree: SceneTree) -> void:
	var scene: Node = tree.current_scene
	var scene_phase: String = "unknown"
	var visibility: String = "unknown"
	var room: String = ""
	var room_depth: Variant = null
	var room_type: String = ""
	var phase_marker: String = ""
	var cover: Dictionary = {}
	if is_instance_valid(scene):
		match scene.scene_file_path.get_file():
			"startup.tscn":
				scene_phase = "startup"
				phase_marker = str(scene.get("phase"))
				cover = _cover_evidence(scene.get_node_or_null("Black"), "loading_cover")
				visibility = "loading_cover" if cover["active"] else "visible"
			"main_menu.tscn":
				scene_phase = "title"
				visibility = "title"
				var title_scope: Control = scene.call("_controller_repeat_scope")
				if _visible(scene.get("settings_panel")):
					scene_phase = "settings"
					visibility = "visible"
				elif _visible(scene.get("_chronicle")):
					scene_phase = "chronicle"
					visibility = "visible"
				elif not scene.menu_column.visible and not _visible(title_scope):
					scene_phase = "title_flow"
					visibility = "visible"
				elif title_scope != scene and _visible(title_scope):
					visibility = "visible"
					if title_scope == scene.get("_new_descent_panel"): scene_phase = "difficulty_table"
					elif title_scope == scene.get("_grimoire"): scene_phase = "grimoire"
					elif title_scope == scene.get("_starter_deck_picker"): scene_phase = "starter_deck"
					else: scene_phase = "replacement_confirmation"
			_:
				if scene.has_method("_committed_run_state"):
					var state: Dictionary = scene.get("_run_state")
					var mode: String = str(state.get("mode", ""))
					var coord: Variant = state.get("current_room")
					if coord is Vector2i:
						room = str(coord)
						var key: Array = [scene.get_instance_id(), coord]
						if _room_key != key:
							_room_key = key
							_room_metadata = scene.get("_run_engine").room_metadata(state, coord)
						room_depth = _room_metadata.get("depth")
						room_type = str(_room_metadata.get("type", ""))
					if mode in RUN_PHASES and scene.is_visible_in_tree():
						scene_phase = mode
						visibility = "visible"
					for property: String in OVERLAYS:
						if _visible(scene.get(property)):
							scene_phase = OVERLAYS[property]
							visibility = "visible"
							break
					var entry: RefCounted = scene.get("_room_entry")
					phase_marker = entry.get("phase")
					# Room entry dips the board and room HUD. A visible modal
					# still counts as visible while it sits over the dipped room.
					if Work.room_surfaces_covered(scene) and scene_phase == mode:
						cover = {"kind": "room_dip", "node": str(scene.board_view.get_path()),
							"active": true, "board_alpha": scene.board_view.modulate.a}
						visibility = "door_cover"
					if bool(scene.get("_pre_battle_start_pending")) and mode == "combat" and step != "play":
						set_step("combat", "begin_combat")
					if scene_phase == "combat":
						scene_phase = str(TOUR_FIGHTS.get(tour_stop, scene_phase))
					var section: CanvasLayer = scene.get("_section_transition")
					if is_instance_valid(section):
						var black: Dictionary = _cover_evidence(section.get("_black"), "door_cover")
						if black["active"]:
							cover = black
							scene_phase = "section_transition"
							visibility = "door_cover"
	var transition: Node = tree.root.get_node_or_null("MenuRunTransition")
	if is_instance_valid(transition):
		var surface: CanvasItem = transition.get("_surface")
		if _visible(surface):
			phase_marker = str(transition.get("phase"))
			cover = _cover_evidence(surface, "loading_cover")
			if cover["active"]:
				scene_phase = "loading"
				visibility = "loading_cover"
			elif phase_marker == "revealing" and _visible(transition.get("destination")):
				scene_phase = "loading"
				visibility = "visible"
	var driver_step: String = step if scene_phase == step_phase else _default_step(scene_phase)
	snapshot = {"beat": scene_phase + "/" + driver_step, "scene_phase": scene_phase,
		"driver_step": driver_step, "phase_marker": phase_marker, "visibility": visibility,
		"room": room, "room_depth": room_depth, "room_type": room_type, "tour_stop": tour_stop,
		"cover": cover, "measured": not _tour_setup}

func _default_step(scene_phase: String) -> String:
	match scene_phase:
		"startup", "title": return "launch"
		"loading": return "prepare"
		"room", "escape": return "traverse"
		"combat": return "play"
		"guardian", "dragon", "boss": return "begin"
		"section_transition": return "prepare"
		"unknown": return "unknown"
		_: return "open"

static func _visible(item: Variant) -> bool:
	return is_instance_valid(item) and item is CanvasItem and item.is_visible_in_tree()

static func _cover_evidence(item: CanvasItem, kind: String) -> Dictionary:
	if not _visible(item): return {"kind": kind, "active": false, "visible": false}
	var alpha: float = item.self_modulate.a
	if item is ColorRect: alpha *= item.color.a
	var parent: CanvasItem = item
	while parent != null:
		alpha *= parent.modulate.a
		parent = parent.get_parent() as CanvasItem
	return {"kind": kind, "node": str(item.get_path()), "visible": true,
		"alpha": alpha, "active": alpha >= 1.0}

func sample(timing: Dictionary, pipelines: int) -> void:
	var work: Dictionary = Work.take()
	var spans: Array[Dictionary] = Span.take()
	var prewarm: Dictionary = Work.take_prewarm()
	var changed: bool = beats.is_empty() or _key(beats.back()) != _key(snapshot)
	var slow: bool = timing["wall_ms"] > SLOW_MS
	var game_ms: float = timing["wall_ms"]
	for usec: int in timing["known_driver_us"].values(): game_ms -= float(usec) / 1000.0
	game_ms = maxf(0.0, game_ms)
	var cache_files: PackedStringArray
	if changed or slow or pipelines > 0:
		cache_files = _cache_diff()
	var at_start: bool = beats.is_empty()
	if changed:
		# At a transition, writes without a matching compile counter are
		# bounded by the previous phase and the current sample.
		if not at_start and pipelines == 0:
			beats.back()["phase_cache_files"].append_array(cache_files)
			cache_files.clear()
		var beat: Dictionary = snapshot.duplicate()
		beat.merge({"index": beats.size(), "frames": 0, "longest_ms": 0.0, "over_50_ms": 0,
			"over_100_ms": 0, "game_longest_ms": 0.0, "game_over_50_ms": 0, "game_over_100_ms": 0,
			"visible_game_longest_ms": 0.0,
			"canvas_pipelines": 0, "visibilities": {}, "phase_cache_files": PackedStringArray()})
		beats.append(beat)
	var row: Dictionary = beats.back()
	if at_start: row["phase_cache_files"].append_array(_startup_cache)
	row["phase_cache_files"].append_array(cache_files)
	row["frames"] += 1
	row["longest_ms"] = maxf(row["longest_ms"], timing["wall_ms"])
	row["over_50_ms"] += int(slow)
	row["over_100_ms"] += int(timing["wall_ms"] > FREEZE_MS)
	row["game_longest_ms"] = maxf(row["game_longest_ms"], game_ms)
	if snapshot["visibility"] == "visible":
		row["visible_game_longest_ms"] = maxf(row["visible_game_longest_ms"], game_ms)
	row["game_over_50_ms"] += int(game_ms > SLOW_MS)
	row["game_over_100_ms"] += int(game_ms > FREEZE_MS)
	row["canvas_pipelines"] += pipelines
	row["visibilities"][snapshot["visibility"]] = true
	var cover_kind: String = snapshot["visibility"]
	if cover_kind == "title":
		cover_max_game_ms["title"] = maxf(cover_max_game_ms.get("title", 0.0), game_ms)
		if "title_idle" in prewarm["active_phases"] or prewarm["events"].any(
				func(event: Dictionary) -> bool: return event["phase"] == "title_idle" and not event["cancelled"]):
			cover_kind = "title_idle"
	if cover_kind in ["title_idle", "loading_cover", "door_cover"]:
		cover_times_ms[cover_kind] = float(cover_times_ms.get(cover_kind, 0.0)) + game_ms
		cover_max_game_ms[cover_kind] = maxf(cover_max_game_ms.get(cover_kind, 0.0), game_ms)
		var beat_covered: Dictionary = row.get_or_add("cover_times_ms", {})
		beat_covered[cover_kind] = float(beat_covered.get(cover_kind, 0.0)) + game_ms
	if not slow and pipelines == 0 and cache_files.is_empty() and work["prewarm_submissions"].is_empty(): return
	var observation: Dictionary = snapshot.duplicate()
	observation.merge(timing)
	observation.merge(work)
	observation.merge({"beat_index": row["index"], "canvas_pipelines": pipelines,
		"new_shader_cache_files": cache_files, "prewarm": prewarm, "spans": spans,
		"cache_file_scope": "since previous inventory"})
	observations.append(observation)

static func _key(beat: Dictionary) -> Array:
	return [beat["beat"], beat["room"], beat["tour_stop"], beat["measured"]]

func _cache_diff() -> PackedStringArray:
	var additions := PackedStringArray()
	if not _native: return additions
	var inventory: Dictionary = PerfTrace.shader_cache_files("user://shader_cache")
	for path: String in inventory:
		if not _cache_seen.has(path): additions.append(path)
	_cache_seen.merge(inventory)
	return additions

func finish(path: String) -> void:
	Span.active = false
	Work.active = false
	if not beats.is_empty(): beats.back()["phase_cache_files"].append_array(_cache_diff())
	var recipe_script: Script = load("res://scripts/canvas_pipeline_recipes.gd")
	var recipes: Dictionary = recipe_script.call("catalog") if recipe_script.has_method("catalog") else {}
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify({"schema": 1, "native": _native,
		"frames": observations, "beats": beats, "recipe_catalog": recipes, "cover_times_ms": cover_times_ms, "cover_max_game_ms": cover_max_game_ms,
		"begin_to_first_reveal_ms": (Work.first_loading_reveal_us - Work.first_loading_begin_us) / 1000.0
			if Work.first_loading_reveal_us > 0 else null,
		"loading_prewarm_us": Work.loading_prewarm_us,
		"added_samples": Work.added_samples,
		"first_run_extra_us": Work.first_run_extra_us,
		"prewarm_guard": {"submissions": Work.prewarm_submission_counts, "uncovered": Work.uncovered_submissions}}))
	print("FIRST SESSION PREWARM GUARD: submissions=%s uncovered=%d" % [
		JSON.stringify(Work.prewarm_submission_counts), Work.uncovered_submissions.size()])
