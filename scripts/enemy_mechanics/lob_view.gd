extends RefCounted

const ShockRules = preload("res://scripts/shock_rules.gd")
const LANDING: Dictionary = {"type": "lob_land"}
const MARKING: Dictionary = {"type": "lob_mark"}
const Rules = preload("res://scripts/enemy_mechanics/marked_strike.gd")
const CombatScript = preload("res://scripts/combat_engine.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Shot = preload("res://scripts/shot_fx.gd")
const Bursts = preload("res://scripts/tile_burst_fx.gd")
const Sfx = preload("res://scripts/attack_sfx_library.gd")
const FloatingText = preload("res://scripts/floating_combat_text.gd")
const DangerTiles = preload("res://scripts/threat_tiles.gd")
const BadgeGroups = preload("res://scripts/mark_badge_groups.gd")
const Data = preload("res://scripts/game_data.gd")
const ARC_SECONDS: float = 0.45
const SPLASH_SECONDS: float = 0.25
const APEX_TILES: float = 2.2
const CONTACT_PROGRESS: float = ARC_SECONDS / (ARC_SECONDS + SPLASH_SECONDS)
const LOB_CONTACT: StringName = &"lob_contact_effect"
const LOB_FLIGHT: StringName = &"lob_flight"
# Measured kiln centre in the registered approved sprite, refreshed by the
# asset processor. This is a source landmark, not a new camera/layout choice.
const KILN_SOURCE_POINT := Vector2(168, 53)
# Lob uses the current roster, navigation, sight, objective and damage inputs.
# Card payment and turn-order bookkeeping do not move a committed warning.
const LOOKUP_FIELDS: PackedStringArray = ["enemies", "grid", "terrain", "traps", "illusions", "surfaces",
	"surface_revision", "surface_rule_overrides", "objective", "umbra", "guardian_braziers", "relics", "active_rites",
	"skill_ids", "skill_flags", "snare_pressure", "room_depth", "section_index", "umbra_depth", "difficulty_stats", "rng_state",
	"_movement_trade_search", "_movement_allowed_endpoints"]
static var _preview_engine: RefCounted

static func _engine() -> RefCounted:
	# Board presentation can be loaded while CombatEngine is still loading.
	if _preview_engine == null:
		_preview_engine = CombatScript.new()
	return _preview_engine

class Flight extends Node:
	var board: Control
	var sample: Callable

	func _process(_delta: float) -> void:
		var shown: Dictionary = board.presentation
		var effect: Dictionary = shown.get("effect", {})
		var progress: float = float(shown.get("effect_progress", 1.0))
		if effect.get("en04_mechanic") != "lob_land" or progress >= CONTACT_PROGRESS or shown.get("reduced_motion", false):
			set_process(false)
			return
		# The board may install a new shot atlas between authored lob frames.
		# Resample after the board clock, even when the overlay is retained.
		sample.call(board, effect, progress)

static func rows(view: Control, unit: Dictionary, intent: Dictionary) -> Array:
	var result: Array
	for action: Dictionary in intent.get("actions", []):
		if not Rules.is_lob(action) or (ShockRules.has_activation_status(unit) and not ShockRules.landing_allowed(unit, action, view.combat_state)): continue
		result.append(Icons.tokens_for_action(Rules.presentation_action(_engine(), view.combat_state, unit, action)))
	return result

static func marks(view: Control) -> Dictionary:
	return _retained_marks(view, view.combat_state)

static func floor_marks(view: Control) -> Dictionary:
	return floor_marks_for(view, view.combat_state, view.presentation)

static func floor_marks_for(view: Control, state: Dictionary, shown: Dictionary) -> Dictionary:
	if shown.has(DangerTiles.LOB_AIM_KEY): return shown[DangerTiles.LOB_AIM_KEY]
	return _retained_marks(view, state)

static func preview_changes_lookup(committed: Dictionary, preview: Dictionary) -> bool:
	if is_same(committed, preview) or not (has_lob(committed) or has_lob(preview)): return false
	if committed.get("player", {}).get("pos") != preview.get("player", {}).get("pos"): return true
	for field: String in LOOKUP_FIELDS:
		if committed.get(field) != preview.get(field): return true
	return false

# The marker, overlay, and retained HUD layers belong to one board. Own the
# exact inputs so mutable submissions invalidate the lookup as well.
static func _retained_marks(view: Control, state: Dictionary) -> Dictionary:
	var owner: Control = view._render_instrumentation_owner if is_instance_valid(view._render_instrumentation_owner) else view
	var cache: Dictionary = owner._lob_mark_cache
	if not has_lob(state):
		cache.clear()
		return {}
	var mortar: Dictionary = Data.enemies().get("slag_mortar", {})
	# Sight can change through depth or visibility rules outside the snapshot.
	# Only aimers without a stored landing mark need a sight query.
	var visible_aimers: Dictionary = _visible_aimers(state)
	if not cache.is_empty() and cache["state"] == state and cache["mortar"] == mortar and cache["visible_aimers"] == visible_aimers:
		return cache["marks"]
	var snapshot: Dictionary = state.duplicate(true)
	var result: Dictionary = _marks(snapshot, visible_aimers)
	owner._lob_mark_cache = {"state": snapshot, "mortar": mortar.duplicate(true), "visible_aimers": visible_aimers, "marks": result}
	return result

static func has_lob(state: Dictionary) -> bool:
	for enemy: Dictionary in state.get("enemies", []):
		if int(enemy.get("hp", 0)) <= 0: continue
		if not (enemy.get("lob_tiles", []) as Array).is_empty(): return true
		if (enemy.get("intent", {}).get("actions", []) as Array).any(_aims_lob): return true
	return false

static func _aims_lob(action: Dictionary) -> bool:
	return str(action.get("type", "")) == "lob_mark"

static func _visible_aimers(state: Dictionary) -> Dictionary:
	var visible: Dictionary = {}
	for enemy: Dictionary in state.get("enemies", []):
		if not (enemy.get("lob_tiles", []) as Array).is_empty(): continue
		if not (enemy.get("intent", {}).get("actions", []) as Array).any(_aims_lob): continue
		if ShockRules.has_activation_status(enemy) and not ShockRules.landing_allowed(enemy, MARKING, state): continue
		if _engine().is_enemy_visible_to_player(state, enemy): visible[enemy["id"]] = true
	return visible

static func _marks(state: Dictionary, visible_aimers: Variant = null) -> Dictionary:
	var result: Dictionary = {}
	var engine := _engine()
	var aimers: Dictionary = _visible_aimers(state) if visible_aimers == null else visible_aimers
	for enemy: Dictionary in state.get("enemies", []):
		if int(enemy.get("hp", 0)) <= 0: continue
		if not add_held_marks(result, engine, state, enemy) and aimers.has(enemy["id"]):
			var forecast: Dictionary = Rules.aiming_forecast(engine, state, enemy)
			_add_marks(result, engine, state, enemy, forecast.get("tiles", []), forecast.get("centers", []))
	return result

# Use the already-resolved single-board plan for aiming. Stored landing marks
# belong to the same previewed enemy snapshot as the rest of the warning.
static func add_aim_marks(result: Dictionary, engine: RefCounted, state: Dictionary, enemy: Dictionary, plan: Dictionary) -> void:
	if str(plan.get("projected_attack_action", {}).get("type", "")) != "lob_mark": return
	if ShockRules.has_activation_status(enemy) and not ShockRules.landing_allowed(enemy, MARKING, state): return
	var affected: Array = plan.get("projected_attack", [])
	if affected.is_empty() or int(enemy.get("hp", 0)) <= 0: return
	var attacker: Dictionary = enemy.duplicate(false)
	attacker["pos"] = plan["projected_destination"]
	_add_marks(result, engine, state, enemy, affected, Rules.centers(engine, state, attacker))

static func add_held_marks(result: Dictionary, engine: RefCounted, state: Dictionary, enemy: Dictionary) -> bool:
	var affected: Array = enemy.get("lob_tiles", [])
	if affected.is_empty() or int(enemy.get("hp", 0)) <= 0: return false
	if ShockRules.has_activation_status(enemy) and not ShockRules.landing_allowed(enemy, LANDING, state): return false
	var centers: Array[Vector2i] = engine._vector2i_values(enemy.get("lob_centers", [enemy.get("lob_center", Vector2i(-1, -1))]))
	_add_marks(result, engine, state, enemy, affected, centers)
	return true

static func _add_marks(result: Dictionary, engine: RefCounted, state: Dictionary, enemy: Dictionary, affected: Array, centers: Array) -> void:
	if affected.is_empty(): return
	var action: Dictionary = Rules.landing_action(engine, state, enemy)
	for tile: Vector2i in engine._vector2i_values(affected):
		var center: bool = centers.has(tile)
		var mark: Dictionary = {"enemy": enemy, "damage": int(action["center_damage"] if center else action["arm_damage"]), "center": center}
		var prior: Dictionary = result.get(tile, {})
		var owners: Array = prior.get("owners", [])
		var intent_ids: Dictionary = prior.get("intent_ids", {})
		var id: int = int(enemy["id"])
		if not owners.has(id): owners.append(id)
		intent_ids[id] = Rules.warning_intent_id(enemy, true)
		if prior.is_empty() or int(mark["damage"]) > int(prior["damage"]):
			mark["owners"] = owners
			mark["intent_ids"] = intent_ids
			result[tile] = mark

static func action_text(state: Dictionary, enemy: Dictionary, action: Dictionary) -> String:
	return Icons.marked_move_text(Rules.presentation_action(_engine(), state, enemy, action))

static func mark_tooltip(state: Dictionary, enemy: Dictionary) -> String:
	for action: Dictionary in enemy.get("intent", {}).get("actions", []):
		if Rules.is_lob(action): return action_text(state, enemy, action)
	return action_text(state, enemy, Rules.landing_action(_engine(), state, enemy))

static func draw_tile(view: Control, tile: Vector2i, cached_marks: Variant = null) -> bool:
	var held: Dictionary = marks(view) if cached_marks == null else cached_marks
	if not held.has(tile): return false
	var alpha: float = float(view.get("_rest_threat_tile_alphas").get(tile, 1.0))
	# Reuse the existing danger diamond and its stronger fill for each centre.
	# This replaces the generic overlay on this tile, avoiding a doubled fill.
	DangerTiles.draw_tile(view, tile, view._tile_polygon(tile), {tile: alpha}, tile if bool(held[tile]["center"]) else Vector2i(-1, -1), bool(view.presentation.get("reduced_motion", false)))
	return true

static func callout(state: Dictionary, actor_key: String, fallback: String) -> String:
	for enemy: Dictionary in state.get("enemies", []):
		if "enemy_%d" % int(enemy.get("id", -1)) != actor_key: continue
		for action: Dictionary in enemy.get("intent", {}).get("actions", []):
			if Rules.is_lob(action): return Icons.lob_text(Rules.presentation_action(_engine(), state, enemy, action))
	return fallback

# Carry resolved lob geometry onto the intent before pacing consumes it.
# RunScene supplies the shared move title when the step has no status caption.
static func caption_steps(steps: Array) -> Array[Dictionary]:
	var result: Array[Dictionary]
	var pending: Dictionary = {}
	for original: Dictionary in steps:
		var step: Dictionary = original.duplicate(false)
		result.append(step)
		# The rig submits its effect before impact. Leave the generic adapter
		# plan empty and let the lob's own presentation submit at contact.
		if step.get("en04_mechanic") == "lob_land": step["burst_tiles"] = []
		var actor: String = str(step.get("actor_key", ""))
		if str(step.get("kind", "")) == "intent":
			pending[actor] = step
		elif str(step.get("kind", "")) == "intent_refresh":
			pending.erase(actor)
		elif step.has("lob_geometry") and pending.has(actor):
			var geometry: Dictionary = step["lob_geometry"]
			if (geometry.get("tiles", []) as Array).is_empty(): continue
			var intent_step: Dictionary = pending[actor]
			intent_step["lob_geometry"] = geometry.duplicate(true)
	return result

static func draw_badges(view: Control, isolated_enemy: Dictionary = {}) -> void:
	var icon: Texture2D = Icons.icon_texture("lob")
	var state: Dictionary = view.combat_state
	var held: Dictionary
	if isolated_enemy.is_empty() or view.presentation.has(DangerTiles.LOB_AIM_KEY):
		held = floor_marks(view)
	else:
		# Retain the individual announced badges. A scoped draw should not
		# replace the shared committed lookup with a one-enemy snapshot.
		state = state.duplicate(false)
		state["enemies"] = [isolated_enemy]
		held = _marks(state)
	var numbers_by_enemy: Dictionary = {}
	for tile: Vector2i in held:
		var enemy: Dictionary = held[tile]["enemy"]
		if not isolated_enemy.is_empty() and enemy.get("id") != isolated_enemy.get("id"): continue
		var id: int = int(enemy["id"])
		if not numbers_by_enemy.has(id): numbers_by_enemy[id] = {}
		numbers_by_enemy[id][tile] = held[tile]["damage"]
	for numbers_by_tile: Dictionary in numbers_by_enemy.values():
		for anchor: Vector2i in BadgeGroups.anchors(view, numbers_by_tile):
			var enemy: Dictionary = held[anchor]["enemy"]
			draw_mark_badge(view, anchor, icon, mark_tooltip(state, enemy), held[anchor]["damage"])

static func draw_mark_badge(view: Control, tile: Vector2i, icon: Texture2D, tooltip: String, damage: Variant = null) -> void:
	view._drew_mark_group_badge = true
	var font: Font = view.get_theme_default_font()
	var size: float = clampf(view._tile_width() * 0.22, 24.0, 40.0)
	var radius: float = size * 0.62
	var center: Vector2 = view._tile_center(tile) + Vector2(-view._tile_width() * 0.16, view._tile_height() * 0.22)
	view.draw_circle(center + Vector2(0, 2), radius + 2, Color(0, 0, 0, 0.40))
	view.draw_circle(center, radius, view.COLLISION_MARKER_FILL)
	view.draw_arc(center, radius - 1, 0, TAU, 32, view.COLLISION_MARKER_RING, 2, true)
	var rect := Rect2(center - Vector2.ONE * size * 0.5, Vector2.ONE * size)
	if icon != null: view.draw_texture_rect(icon, rect, false)

	if view.has_method("_register_tile_tooltip"): view._register_tile_tooltip(rect, tooltip, tile)
	else: view._register_tooltip(rect, tooltip)
	if font == null or damage == null: return
	var font_size: int = int(round(clampf(size * 0.50, 14.0, 20.0)))
	var text: String = str(damage)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := Vector2(center.x + radius * 0.60, center.y + radius * 0.95)
	view._draw_tile_damage_numeral(font, baseline, text, width + 4, font_size, view.COLLISION_MARKER_RING.lightened(0.45), Color(0.06, 0.02, 0.01, 0.98), 2)
	if view.has_method("_register_tile_tooltip"): view._register_tile_tooltip(Rect2(baseline - Vector2(0, font_size), Vector2(width + 4, font_size + 4)), tooltip, tile)
	else: view._register_tooltip(Rect2(baseline - Vector2(0, font_size), Vector2(width + 4, font_size + 4)), tooltip)

static func arc_point(start: Vector2, end: Vector2, tile_height: float, progress: float) -> Vector2:
	return start.lerp(end, progress) - Vector2(0, 4.0 * progress * (1.0 - progress) * tile_height * APEX_TILES)

static func launch_point(view: Control, effect: Dictionary) -> Vector2:
	for unit: Dictionary in view.combat_state["enemies"]:
		if "enemy_%d" % int(unit["id"]) != str(effect["actor_key"]): continue
		var rect: Rect2 = view._unit_draw_rect_for_center(unit, view._unit_center(unit))
		return rect.position + KILN_SOURCE_POINT * rect.size / 255.0
	return Vector2.INF

static func draw_effect(view: Control, effect: Dictionary, progress: float) -> bool:
	if str(effect.get("en04_mechanic", "")) == "lob_mark": return true
	if str(effect.get("en04_mechanic", "")) != "lob_land": return false
	var board: Control = view._render_instrumentation_owner if is_instance_valid(view._render_instrumentation_owner) else view
	var reduced: bool = bool(view.presentation.get("reduced_motion", false))
	if not reduced and progress < CONTACT_PROGRESS:
		var flight: Flight
		if board.has_meta(LOB_FLIGHT): flight = board.get_meta(LOB_FLIGHT)
		if flight == null:
			flight = Flight.new()
			flight.board = board
			flight.sample = _sample_flight
			board.add_child(flight)
			board.set_meta(LOB_FLIGHT, flight)
		flight.set_process(true)
		_sample_flight(board, effect, progress)
	else:
		var player: RefCounted = board._single_shot_fx
		if player != null: player._heads[0].hide()
		if progress >= CONTACT_PROGRESS: _present_contact(board, effect)
	return true

static func _sample_flight(board: Control, effect: Dictionary, progress: float) -> void:
	var start: Vector2 = launch_point(board, effect)
	if start == Vector2.INF: return
	var end: Vector2 = board._tile_center(effect["to"])
	var height: float = board._tile_height()
	var t: float = progress / CONTACT_PROGRESS
	Shot.present_arc_head(board._single_shot_fx, "ember", arc_point(start, end, height, t),
		Shot.tangent(start, end, height * APEX_TILES, t), t * ARC_SECONDS, t)

static func _present_contact(board: Control, effect: Dictionary) -> void:
	var scene: Node = board.owner
	if scene == null or not scene.has_method("_tile_burst_contact"): return
	if is_same(board.get_meta(LOB_CONTACT, {}), effect): return
	board.set_meta(LOB_CONTACT, effect)
	var before: Dictionary = scene._resolved_contact_bursts._before
	var spec: Dictionary = {"name": Bursts.for_element("fire"), "center": effect["to"],
		"tiles": effect["tiles"], "simultaneous": true, "arrival": true}
	# The reservation uses full resolved visibility. The retained player also
	# checks the board's current presentation visibility when creating stamps.
	var contact: Callable = scene._tile_burst_contact([spec], before, board.combat_state)
	if contact.is_valid(): contact.call()

static func animate(scene: Control, state: Dictionary, step: Dictionary) -> void:
	if str(step["en04_mechanic"]) == "lob_mark":
		scene._apply_animation_step(state, step)
		scene._render_board_state(state, {})
		return
	var before: Dictionary = state.duplicate(true)
	var reduced: bool = scene._reduced_motion_enabled()
	scene._play_sfx(Sfx.entry_for_enemy_step(step))
	var land: Callable = func() -> void:
		scene._apply_animation_step(state, step)
		scene._enemy_impact_ground.begin_break(scene, state, step)
	if reduced:
		land.call()
	else:
		await scene._play_timed_animation_frames(scene.ATTACK_FRAMES, ARC_SECONDS / float(scene.ATTACK_FRAMES), func(frame: int) -> void:
			var shown: Dictionary = {"effect": step, "effect_progress": float(frame) / float(scene.ATTACK_FRAMES) * CONTACT_PROGRESS}
			# The arc's final sample is already the eruption trigger.
			if frame == scene.ATTACK_FRAMES:
				land.call()
				shown = scene._attack_feedback_death_hold_presentation(before, state, shown)
			scene._render_board_state(state, shown))
	var texts: Array[Dictionary] = preload("res://scripts/enemy_mechanics/wind_view.gd").damage_texts(scene, step)
	await scene._play_timed_animation_frames(1 if reduced else scene.ATTACK_FRAMES, 0.0 if reduced else SPLASH_SECONDS / float(scene.ATTACK_FRAMES), func(frame: int) -> void:
		var t: float = float(frame) / float(1 if reduced else scene.ATTACK_FRAMES)
		var feedback: Dictionary = {"effect": step, "effect_progress": (ARC_SECONDS + t * SPLASH_SECONDS) / (ARC_SECONDS + SPLASH_SECONDS), "floating_texts": FloatingText.animate_entries(texts, t * SPLASH_SECONDS, reduced)}
		scene._render_board_state(state, scene._attack_feedback_death_hold_presentation(before, state, feedback)))
	if not texts.is_empty(): await scene._animate_floating_text_presentation(state, scene._death_hold_presentation(before, state, {"floating_texts": texts}), SPLASH_SECONDS)
	await scene._animate_turn_order_alongside_defeats(before, state)
	scene._render_board_state(state, {})
