extends RefCounted

const ShockRules = preload("res://scripts/shock_rules.gd")
const LANDING: Dictionary = {"type": "icefall_land"}
const TileGlow = preload("res://scripts/tile_glow.gd")

const Icons = preload("res://scripts/action_icon_library.gd")
const Biomes = preload("res://scripts/biome_library.gd")
const TileBurstFx = preload("res://scripts/tile_burst_fx.gd")
const Sfx = preload("res://scripts/attack_sfx_library.gd")
const FloatingText = preload("res://scripts/floating_combat_text.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Marks = preload("res://scripts/enemy_mechanics/marked_strike.gd")
const Warband = preload("res://scripts/warband_combat_rules.gd")
const Data = preload("res://scripts/game_data.gd")
const BadgeGroups = preload("res://scripts/mark_badge_groups.gd")

const TINT := Color("9cc8e6")
const FALL_SECONDS: float = 0.18
const PUFF_SECONDS: float = 0.30

# Created on first use: a static initializer runs while CombatEngine may still be loading (grel21 dragon test).
static var _preview_engine_instance: RefCounted = null

static func _preview_engine() -> RefCounted:
	if _preview_engine_instance == null: _preview_engine_instance = Combat.new()
	return _preview_engine_instance

static func pillar_tooltip(terrain: Dictionary) -> String:
	return Icons.tooltip("ice_pillar") + "\n%d turns left" % int(terrain.get("rounds_left", 0))

static func marks(view: Control) -> Dictionary:
	var result: Dictionary = {}
	for enemy: Dictionary in view.combat_state.get("enemies", []):
		for tile: Vector2i in held_tiles(view.combat_state, enemy):
			result[tile] = enemy
	return result

static func held_tiles(state: Dictionary, enemy: Dictionary) -> Array:
	var held: Array = enemy.get("icefall_tiles", [])
	if held.is_empty() or int(enemy.get("hp", 0)) <= 0: return []
	if ShockRules.has_activation_status(enemy) and not ShockRules.landing_allowed(enemy, LANDING, state): return []
	return held

static func draw_tile(view: Control, tile: Vector2i) -> void:
	if not marks(view).has(tile): return
	TileGlow.draw_wash(view, view._tile_polygon(tile), TINT, 0.20)

static func landing_damage(state: Dictionary, enemy: Dictionary) -> int:
	# Held marks keep the revealed landing action. The marking move can also
	# be inspected before a landing is revealed, so scale its follow-up once.
	for action: Dictionary in enemy.get("intent", {}).get("actions", []):
		if str(action.get("type", "")) == "icefall_land":
			return Marks.icefall_damage(Warband.action(state, enemy, action))
	var base: Dictionary = _preview_engine()._intent_by_id(Data.enemy_property("hoarfrost_seer", "intents", []), "icefall_land")
	var scaled: Dictionary = _preview_engine()._scale_enemy_intent(base, int(state.get("room_depth", 1)), state, enemy)
	return Marks.icefall_damage(Warband.action(state, enemy, scaled["actions"][0]))

static func presentation_action(state: Dictionary, enemy: Dictionary, action: Dictionary) -> Dictionary:
	if str(action.get("type", "")) != "icefall_mark": return action
	var shown: Dictionary = action.duplicate(false)
	shown["impact_damage"] = landing_damage(state, enemy)
	return shown

static func mark_tooltip(amount: int, standing: bool) -> String:
	return Icons.tooltip("icefall") + "\n%d damage.%s" % [amount, "\nYou are standing on it." if standing else ""]

static func draw_badges(view: Control) -> void:
	var icon: Texture2D = Icons.icon_texture("icefall")
	var font: Font = view.get_theme_default_font()
	var state: Dictionary = view.combat_state
	var player_tile: Vector2i = state.get("player", {}).get("pos", Vector2i(-1, -1))
	for enemy: Dictionary in state.get("enemies", []):
		var held: Array = enemy.get("icefall_tiles", [])
		if held.is_empty() or int(enemy.get("hp", 0)) <= 0: continue
		if ShockRules.has_activation_status(enemy) and not ShockRules.landing_allowed(enemy, LANDING, state): continue
		var amount: int = landing_damage(state, enemy)
		var numbers_by_tile: Dictionary = {}
		for tile: Vector2i in held: numbers_by_tile[tile] = amount
		for group: Dictionary in BadgeGroups.groups(view, numbers_by_tile):
			_draw_badge(view, group["anchor"], amount, player_tile in group["tiles"], icon, font)

static func _draw_badge(view: Control, tile: Vector2i, amount: int, standing: bool, icon: Texture2D, font: Font) -> void:
	view._drew_mark_group_badge = true
	var size: float = clampf(view._tile_width() * 0.22, 24.0, 40.0)
	var radius: float = size * 0.62
	var center: Vector2 = view._tile_center(tile) + Vector2(-view._tile_width() * 0.16, view._tile_height() * 0.22)
	view.draw_circle(center + Vector2(0, 2), radius + 2, Color(0, 0, 0, 0.40))
	view.draw_circle(center, radius, view.COLLISION_MARKER_FILL)
	view.draw_arc(center, radius - 1, 0, TAU, 32, TINT, 2, true)
	var rect := Rect2(center - Vector2.ONE * size * 0.5, Vector2.ONE * size)
	if icon != null: view.draw_texture_rect(icon, rect, false)
	var tooltip: String = mark_tooltip(amount, standing)
	if view.has_method("_register_tile_tooltip"): view._register_tile_tooltip(rect, tooltip, tile)
	else: view._register_tooltip(rect, tooltip)
	if font == null: return
	var font_size: int = int(round(clampf(size * 0.50, 14.0, 20.0)))
	var text: String = str(amount)
	var text_width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := Vector2(center.x + radius * 0.60, center.y + radius * 0.95)
	view._draw_tile_damage_numeral(font, baseline, text, text_width + 4, font_size, TINT.lightened(0.45), Color(0.06, 0.02, 0.01, 0.98), 2)
	if view.has_method("_register_tile_tooltip"): view._register_tile_tooltip(Rect2(baseline - Vector2(0, font_size), Vector2(text_width + 4, font_size + 4)), tooltip, tile)
	else: view._register_tooltip(Rect2(baseline - Vector2(0, font_size), Vector2(text_width + 4, font_size + 4)), tooltip)

static func draw_pillar(view: Control, terrain: Dictionary, obstructions: Array) -> bool:
	if str(terrain.get("kind", "")) != "ice_pillar": return false
	var tile: Vector2i = terrain["pos"]
	if not view._board_tile_is_visible_to_player(tile): return true
	# The approved Iskaldra biome has pillar.png; retain its existing fitting.
	var texture: Texture2D = Biomes.trimmed_pillar_texture("iskaldra")
	var rect: Rect2 = view._prop_draw_rect(texture, view._prop_rect_for_tile(tile))
	var tint: Color = view._foreground_blocker_tint("terrain", tile, rect, obstructions)
	if view.has_method("_occlusion_reveal_tint"): tint = view._occlusion_reveal_tint("terrain", tile, tint)
	view._draw_rect_ground_shadow(tile, rect, 0.70, 0.24, 0.16)
	view._draw_pillar_body(texture, rect, tint)
	if view.has_method("_register_tile_tooltip"): view._register_tile_tooltip(rect, pillar_tooltip(terrain), tile)
	else: view._register_tooltip(rect, pillar_tooltip(terrain))
	return true

static func handles_landing(effect: Dictionary) -> bool:
	return effect.get("en02_mechanic") == "icefall_land"

## The production Seer submits the fall through its cutout's own contact pose.
static func cutout_strike(step: Dictionary, before: Dictionary, actor: Dictionary, reduced: bool) -> Dictionary:
	if not handles_landing(step): return {}
	var action: Script = preload("res://scripts/maquette_cutout_runtime/action.gd")
	var clip: String = action.clip_for(step, actor)
	var definition: Dictionary = action.data_for(actor["type"])["clips"][clip]
	var frames: int = 1 if reduced else action.frames_for(actor["type"], clip)
	var seconds: float = 0.0 if reduced else float(definition["seconds"]) / frames
	var cue: TileBurstFx.StrikeCue = TileBurstFx.strike_frame_cue(step, ceili(float(definition["contact"]) * frames), seconds, reduced)
	if cue == null: return {}
	return {"cue": cue, "before": before.duplicate(true), "frames": frames, "seconds": seconds}

static func animate(scene: Control, state: Dictionary, step: Dictionary) -> void:
	var before: Dictionary = state.duplicate(true)
	var landing: bool = handles_landing(step)
	var strike: TileBurstFx.StrikeCue
	if landing:
		var reduced: bool = scene._reduced_motion_enabled()
		strike = TileBurstFx.strike_cue(step, roundi(FALL_SECONDS * 1000000.0), reduced)
		var puff_seconds: float = PUFF_SECONDS
		step["icefall_puff_seconds"] = puff_seconds
		scene._play_sfx(Sfx.entry_for_enemy_step(step))
		if not reduced:
			step["icefall_phase"] = "fall"
			await scene._play_strike_animation_frames(scene.ATTACK_FRAMES, FALL_SECONDS / float(scene.ATTACK_FRAMES), func(frame: int) -> void:
				var progress: float = (float(frame) / float(scene.ATTACK_FRAMES)) * FALL_SECONDS / (FALL_SECONDS + puff_seconds)
				scene._render_board_state(state, {"effect": step, "effect_progress": progress})
				scene.board_view.present_sky_strike(strike, false, before, state)
			, strike)
	state.clear()
	state.merge(step["en02_state_after"].duplicate(true), true)
	if landing:
		scene._enemy_impact_ground.begin_break(scene, state, step)
		step["icefall_phase"] = "puff"
		var reduced: bool = scene._reduced_motion_enabled()
		var puff_seconds: float = float(step["icefall_puff_seconds"])
		var texts: Array[Dictionary] = preload("res://scripts/enemy_mechanics/wind_view.gd").damage_texts(scene, step)
		await scene._play_strike_animation_frames(1 if reduced else scene.ATTACK_FRAMES, 0.0 if reduced else puff_seconds / float(scene.ATTACK_FRAMES), func(frame: int) -> void:
			var t: float = float(frame) / float(1 if reduced else scene.ATTACK_FRAMES)
			var progress: float = (FALL_SECONDS + t * puff_seconds) / (FALL_SECONDS + puff_seconds)
			var feedback: Dictionary = {"effect": step, "effect_progress": progress, "floating_texts": FloatingText.animate_entries(texts, t * puff_seconds, reduced)}
			scene._render_board_state(state, scene._attack_feedback_death_hold_presentation(before, state, feedback))
			scene.board_view.present_sky_strike(strike, true, before, state)
		, strike)
		if not texts.is_empty(): await scene._animate_floating_text_presentation(state, scene._death_hold_presentation(before, state, {"floating_texts": texts}), puff_seconds)
	if landing: await scene._animate_turn_order_alongside_defeats(before, state)
	scene._render_board_state(state, {})
	scene._refresh_battlefield_rule_hud(state)
