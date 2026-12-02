extends RefCounted
## Weapons retain the rendered pose history; contact claws and jaw references
## use the authored sampler. Area rakes stay in each target depth layer.
const TypedArrays = preload("res://scripts/typed_arrays.gd")
const Points = preload("res://scripts/enemy_strike_points.gd")
const Trail = preload("res://scripts/strike_trail_fx.gd")
const Pixel = preload("res://scripts/pixel_fx_layer.gd")
const ClawMarks = preload("res://scripts/enemy_claw_marks.gd")
const Dragon = preload("res://scripts/dragon_presentation.gd")
const Wind = preload("res://scripts/vaeloryx_cutout/wind_feedback.gd")
const Geometry = preload("res://scripts/enemy_strike_geometry.gd")
const SourceCache = preload("res://scripts/enemy_strike_cache.gd")
const Live = preload("res://scripts/enemy_strike_live.gd")
const SwingWindow = preload("res://scripts/enemy_strike_window.gd")
# Thrust tips that already land on the target art keep their streak at the
# tip instead of travelling to the hit point (director decision, fx-10).
const STREAK_LANDS_AT_TIP: Array = ["frostglass_lancer", "harrier"]
var _source_cache: RefCounted = SourceCache.new()
var _live: RefCounted = Live.new()
var _contact := Trail.ContactEvent.new()
var _swing_window: RefCounted = SwingWindow.new()
var resolved: Dictionary = {}
var sample_build_count: int:
	get: return _source_cache.sample_build_count
var resolution_build_count: int:
	get: return _source_cache.resolution_build_count

static func actor(board: Control, effect: Dictionary) -> Dictionary:
	var key: String = str(effect.get("actor_key", ""))
	for enemy: Dictionary in board.combat_state.get("enemies", []):
		if key == "enemy_%d" % int(enemy.get("id", -1)):
			var result: Dictionary = enemy.duplicate(false)
			result["key"] = key
			return result
	return {"type":str(effect.get("enemy_type", "")), "key":key, "pos":effect.get("from", Vector2i.ZERO)}

static func handles(board: Control, effect: Dictionary) -> bool:
	return not _context(board,effect).is_empty()

static func _context(board: Control, effect: Dictionary) -> Dictionary:
	if bool(effect.get("protagonist_melee",false)) or bool(effect.get("illusion_echo",false)) or bool(effect.get("preview",false)):
		return {}
	var kind: String = str(effect.get("kind",""))
	if kind not in ["melee","aoe","push","pull"]: return {}
	if kind in ["push","pull"]:
		var from: Vector2i = effect.get("umbra_original_from",effect.get("from",Vector2i(-1,-1)))
		var to: Vector2i = effect.get("umbra_original_to",effect.get("to",Vector2i(-1,-1)))
		if from.x < 0 or to.x < 0 or absi(to.x-from.x)+absi(to.y-from.y) > 1 or Wind.handles(effect): return {}
	var source: Dictionary = actor(board,effect)
	var settings: Dictionary = Points.settings(str(source["type"]),effect)
	# Registry opt-ins add an attacker path without changing per-tile rakes.
	var area_strike: bool = str(effect.get("intent_id", "")) in settings.get("area_strike_intents", [])
	if str(settings["kind"]) == "bespoke" or (kind == "aoe" and not area_strike and (kind not in settings["actions"] or physical_area(effect))): return {}
	return {"actor":source,"settings":settings}

static func physical_area(effect: Dictionary) -> bool:
	return str(effect.get("kind", "")) == "aoe" and str(Dragon.profile(effect).get("geometry", "")) == "physical" and str(effect.get("enemy_type", "")) != "vyraketh"

func prepare(board: Control, effect: Dictionary, progress: float) -> Array[Dictionary]:
	var empty: Array[Dictionary]
	resolved = {}
	if bool(board.presentation.get("reduced_motion",false)):
		_live.clear()
		_contact.clear()
		return empty
	var context: Dictionary = _context(board,effect)
	if context.is_empty():
		_live.clear()
		_contact.clear()
		return empty
	var source: Dictionary = context["actor"]
	var settings: Dictionary = context["settings"]
	var boundary: float = Points.contact(effect)
	var window: Vector2 = Points.window_for(settings,boundary)
	settings["window"] = window
	var kind: String = settings["kind"]
	var renderer: Node = board.unit_cutout_renderer(source)
	if kind != "rake" and bool(settings.get("requires_rig", false)) and not is_instance_valid(renderer): return empty
	var swing: Dictionary = {}
	if bool(settings.get("live_weapon",false)) and is_instance_valid(renderer) and board.presentation.has("strike_trail_effect"):
		swing = _swing_window.profile(renderer,source,effect,settings,boundary)
		if not swing.is_empty():
			window = swing["window"]
			settings["window"] = window
			settings["contact_tail"] = swing["contact_tail"]
	var sweep_clock: Dictionary = {}
	if kind == "sweep":
		sweep_clock = SwingWindow.sweep_clock(source, effect, board.presentation, boundary, window, swing)
		window = sweep_clock["window"]
		settings["window"] = window
		settings.erase("contact_tail")
	var visual_boundary: float = Trail.CONTACT if kind == "arc" else boundary
	var frame_count: int = int(board.presentation.get("effect_frame_count", 0))
	var peak_progress: float = sweep_clock.get("peak", Trail.sampled_contact(boundary, frame_count))
	var replay: bool = _contact.replay(effect, progress, peak_progress, boundary)
	if replay: progress = float(sweep_clock.get("peak", visual_boundary))
	_live.begin(renderer,effect,progress)
	var preliminary: Vector2 = window
	if kind == "arc": preliminary = Geometry.ARC_WINDOW
	elif kind == "rake": preliminary.x = ClawMarks.REVEAL.x
	if not bool(settings.get("live_weapon",false)) and Trail.envelope(progress,preliminary,Trail.CONTACT if kind == "arc" else boundary) <= 0.0: return empty
	var from: Vector2i = effect.get("from",Vector2i(-1,-1))
	var to: Vector2i = effect.get("to",Vector2i(-1,-1))
	if from.x < 0 or to.x < 0: return empty
	var scale: float = Geometry.size_scale(board,source)
	var samples: Array[Dictionary]
	var target_tile: Vector2i = strike_target_tile(board, effect)
	var target_body: Dictionary = Trail.target_body(board, target_tile)
	if kind == "rake":
		window.x = ClawMarks.REVEAL.x
		resolved = _contact_claws(board, source, renderer, effect, settings, boundary, scale, target_tile, target_body)
		kind = "claw_marks"
		samples = TypedArrays.dictionaries(resolved["samples"])
	elif kind == "arc" or not is_instance_valid(renderer):
		kind = "arc"
		var body: Rect2 = Live.body_rect(board,source,renderer) if is_instance_valid(renderer) else board.call("_unit_draw_rect_for_center",source,board.call("_unit_center",source))
		var hand: Vector2 = Live.project_point(Points.weapon_hand(renderer),body)
		samples = Geometry.hand_arc_samples(hand,board.world_position_for_tile(to)-board.world_position_for_tile(from),scale)
		resolved = {"kind":kind,"fallback":false,"hand_anchor":hand}
	elif bool(settings.get("live_weapon",false)):
		var body: Rect2 = Live.body_rect(board,source,renderer)
		var contact_point: Vector2 = Vector2.ZERO
		var contact_sample: Dictionary = {}
		if kind == "streak" or replay:
			var delta: Vector2i = Points.direction(effect,source,board.combat_state.get("player",{}).get("pos",to))
			var entry_value: Dictionary = _source_cache.entry(renderer,source,effect,delta,settings,boundary,kind == "sweep")
			if not entry_value.is_empty():
				var authored: Dictionary = Trail.sample_at(TypedArrays.dictionaries(entry_value["raw"]), boundary)
				contact_point = Live.project_point(authored["tip"],body)
				if replay: contact_sample = authored
			elif not replay:
				return empty
		var target: Vector2 = target_center(board,target_tile,target_body)
		var reach_test: Dictionary = Geometry.screen_reach_test(board,contact_point,target) if kind=="streak" else {}
		if kind=="streak" and str(source["type"]) in STREAK_LANDS_AT_TIP:
			reach_test["reaches_target"] = false
			reach_test["preserved_reference"] = true
		resolved = _live.weapon(renderer,settings,progress,boundary,body,
			target,reach_test,scale,contact_point,contact_sample)
		if resolved.is_empty(): return empty
		samples = TypedArrays.dictionaries(resolved["samples"])
	else:
		var delta: Vector2i = Points.direction(effect,source,board.combat_state.get("player",{}).get("pos",to))
		var entry_value: Dictionary = _source_cache.entry(renderer,source,effect,delta,settings,boundary)
		if entry_value.is_empty(): return empty
		var body: Rect2 = board.call("_unit_draw_rect_for_center",source,board.call("_unit_center",source))
		var unit_scale: float = body.size.x/255.0
		var source_result: Dictionary = _source_cache.resolve_entry(entry_value,settings,boundary,scale/unit_scale,
			(target_center(board,to)-body.position)/unit_scale,float(board.call("_tile_width"))/unit_scale)
		kind = source_result["kind"]
		if kind == "arc":
			window = Geometry.ARC_WINDOW if sweep_clock.is_empty() else Vector2(maxf(window.x, Geometry.ARC_WINDOW.x), Geometry.ARC_WINDOW.y)
			if Trail.envelope(progress, window) <= 0.0: return empty
		resolved = _source_cache.project(entry_value,source_result,body,board.world_position_for_tile(from),board.world_position_for_tile(to),scale)
		samples = TypedArrays.dictionaries(resolved["samples"])
	if not sweep_clock.is_empty():
		var peak: float = sweep_clock["peak"]
		var attacker: Vector2 = board.call("_unit_center", source)
		var target: Vector2 = target_body.get("contact", target_center(board, target_tile, target_body))
		var axis: Vector2 = (board.world_position_for_tile(target_tile) - board.world_position_for_tile(from)).normalized()
		if axis.is_zero_approx(): axis = (target - attacker).normalized()
		if axis.is_zero_approx(): axis = Vector2.RIGHT
		var body: Rect2 = board.call("_unit_draw_rect_for_center", source, attacker)
		var center: Vector2 = body.get_center()
		var forward: Array[Dictionary] = Geometry.forward_sweep(samples, center, axis)
		var authored_contact: Vector2 = Live.project_point(swing["contact_tip"], Live.body_rect(board, source, renderer)) if not swing.is_empty() else Vector2.INF
		var backswing_contact: bool = authored_contact != Vector2.INF and (authored_contact - center).dot(axis) <= 0.0
		var progress_window := Vector2(SwingWindow.visual_progress(window.x, peak), SwingWindow.visual_progress(window.y, peak))
		if kind == "arc" or backswing_contact or (progress >= peak and forward.size() < 2):
			# A held or short path can lack a usable forward sweep. Keep the
			# approved arc construction and place it at the actual target.
			samples = Geometry.anchored_arc(target, axis, scale, Trail.CONTACT, progress_window)
			resolved["fallback"] = true
		else:
			samples = forward
			for sample: Dictionary in samples:
				sample["progress"] = SwingWindow.visual_progress(sample["progress"], peak)
		if not resolved.has("glint_anchor") and not (resolved.get("samples", []) as Array).is_empty():
			resolved["glint_anchor"] = Trail.sample_at(TypedArrays.dictionaries(resolved["samples"]), peak)["tip"]
		progress = SwingWindow.visual_progress(progress, peak)
		window = progress_window
		boundary = Trail.CONTACT
		kind = "sweep"
		resolved["kind"] = kind
		resolved["visual_progress"] = progress
		resolved["samples"] = samples
	elif kind == "arc":
		boundary = Trail.CONTACT
		window = Geometry.ARC_WINDOW
	resolved["window"] = window
	resolved["visual_contact"] = boundary
	resolved.merge(swing,false)
	var batches: Array[Dictionary] = Trail.pixel_geometry(samples,kind,progress,boundary,window,str(effect.get("element","none")),scale,
		int(effect.get("seed",hash(effect))),float(settings.get("length",48.0)),-1.0,resolved.get("glint_anchor"),float(settings.get("contact_tail",-1.0)), resolved.get("claw_contact", {}))
	return Trail.with_knee_clip(batches, target_body)

func _contact_claws(board: Control, source: Dictionary, renderer: Node, effect: Dictionary,
		settings: Dictionary, boundary: float, scale: float, tile: Vector2i, target_body: Dictionary) -> Dictionary:
	var target: Vector2 = target_body.get("contact", target_center(board, tile, target_body))
	var direction: Vector2 = (target - (board.call("_unit_center",source) as Vector2)).normalized()
	if direction.is_zero_approx(): direction = Vector2.RIGHT
	var result: Dictionary = {}
	var samples: Array[Dictionary]
	if is_instance_valid(renderer):
		var delta: Vector2i = Points.direction(effect, source, tile)
		var entry_value: Dictionary = _source_cache.entry(renderer, source, effect, delta, settings, boundary) if Points.has_claw_point(renderer, settings, delta) else {}
		if not entry_value.is_empty():
			var body: Rect2 = board.call("_unit_draw_rect_for_center", source, board.call("_unit_center",source))
			var unit_scale: float = body.size.x / 255.0
			var source_result: Dictionary = _source_cache.resolve_entry(entry_value, settings, boundary, scale / unit_scale,
				(target - body.position) / unit_scale, float(board.call("_tile_width")) / unit_scale)
			result = _source_cache.project(entry_value, source_result, body, board.world_position_for_tile(effect["from"]),
				board.world_position_for_tile(tile), scale).duplicate(false)
			samples = TypedArrays.dictionaries(result["samples"])
			direction = result["direction"]
	var anchor: Vector2 = result.get("strike_point", target)
	var rect: Rect2 = target_body.get("rect", Rect2())
	if not rect.has_point(anchor) or anchor.y >= float(target_body.get("knee_y", -INF)):
		anchor = target
	var claw_contact: Dictionary = {"tip": anchor, "inner": anchor - direction * scale}
	# The contact marks and glint share the same anchor. Keep the original
	# sampled path for deterministic sparks when the renderer supplied one.
	if samples.is_empty():
		var window: Vector2 = settings["window"]
		samples.append(claw_contact.merged({"progress": ClawMarks.REVEAL.x}))
		samples.append(claw_contact.merged({"progress": window.y}))
	result.merge({"samples": samples, "kind": "claw_marks", "claw_contact": claw_contact,
		"fallback": anchor == target, "glint_anchor": anchor}, true)
	return result

static func strike_target_tile(board: Control, effect: Dictionary) -> Vector2i:
	var to: Vector2i = effect.get("to", Vector2i(-1, -1))
	var player: Vector2i = board.combat_state.get("player", {}).get("pos", Vector2i(-1, -1))
	if effect.get("kind") == "aoe" and (player in effect.get("tiles", []) or effect.has("guardian_board_after")):
		return player
	return to

static func target_center(board: Control, tile: Vector2i, body: Dictionary = {}) -> Vector2:
	if body.is_empty(): body = Trail.target_body(board, tile)
	if body.has("rect"): return (body["rect"] as Rect2).get_center()
	return board.world_position_for_tile(tile) - Vector2(0,Trail.ARC_BODY_HEIGHT * board.protagonist_source_pixel_scale())

static func area_rake(board: Control, effect: Dictionary, tile: Vector2i, progress: float) -> Array[Dictionary]:
	var empty: Array[Dictionary]
	if not physical_area(effect) or not Dragon.tiles(effect).has(tile):
		return empty
	var source: Dictionary = actor(board, effect)
	var scale: float = Geometry.size_scale(board, source)
	if bool(board.presentation.get("reduced_motion", false)):
		var target: Vector2 = board.world_position_for_tile(tile)
		var anchor: Vector2 = target - Vector2(0, Trail.ARC_BODY_HEIGHT * scale)
		var direction: Vector2 = target - board.world_position_for_tile(effect["from"])
		var ramp: PackedColorArray = Pixel.ramp_for(Pixel.trail_ramp_id(str(effect.get("element", "none"))))
		var mark: Dictionary = ClawMarks.geometry(anchor, direction, ramp, 1.0, scale, ClawMarks.REVEAL.y, true)
		if not mark.is_empty(): empty.append(mark)
		return empty
	var window := Vector2(0.30, 0.60)
	if Trail.envelope(progress,window) <= 0.0: return empty
	var samples_value: Array[Dictionary] = Trail.arc_samples(board.world_position_for_tile(effect["from"]), board.world_position_for_tile(tile), scale, window)
	var batches: Array[Dictionary] = Trail.pixel_geometry(samples_value, "rake", progress, Trail.CONTACT, window, str(effect.get("element", "none")), scale,
		int(effect.get("seed", hash(effect))) ^ (tile.x * 101 + tile.y * 307))
	return Trail.with_knee_clip(batches, Trail.target_body(board, tile))
