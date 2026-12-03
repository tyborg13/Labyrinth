extends RefCounted
## Read the same states the encounter submits to the HUD and board renderer.
const FloatText = preload("res://scripts/floating_combat_text.gd")
const AttackFx = preload("res://scripts/attack_fx_library.gd")
const ShotFx = preload("res://scripts/shot_fx.gd")
const Inputs = preload("res://tools/fel79/inputs.gd")
const Cases = preload("res://tools/fel79/cases.gd")
const POSITION_EPSILON := 0.25

var scene: Control
var board: Control
var inputs: RefCounted
var target_id: int
var origin: Vector2
var first_step_distance: float
var step_destination: Vector2
var draw_id: String
var initial_hero_hp: int

func _init(host: Control, field: Control, input: RefCounted, recipe: Dictionary) -> void:
	scene = host
	board = field
	inputs = input
	var state: Dictionary = scene.get("_combat_state")
	target_id = int(state["enemies"][0]["id"])
	var hero: Dictionary = state["player"]
	initial_hero_hp = int(hero["hp"])
	origin = board.call("world_position_for_unit_origin", hero, Cases.HERO)
	step_destination = board.call("world_position_for_unit_origin", hero, Cases.WALK_FIRST)
	first_step_distance = origin.distance_to(step_destination)
	if recipe["action"] == "draw":
		var pile: Array = state["deck"]["draw"]
		if not pile.is_empty(): draw_id = str(pile.back())

func read(recipe: Dictionary) -> Dictionary:
	var shown: Dictionary = board.get("presentation")
	var state: Dictionary = board.get("combat_state")
	var live: Dictionary = scene.get("_combat_state")
	var player: Dictionary = state.get("player", {})
	var actor_world: Dictionary = shown.get("unit_world_positions", {})
	var player_world: Vector2 = actor_world.get("player", board.call("world_position_for_unit_origin", player, player.get("pos", Cases.HERO)))
	var effect: Dictionary = shown.get("effect", {})
	var preview: bool = bool(effect.get("preview", false))
	var effect_kind: String = "" if preview else str(effect.get("kind", ""))
	var effect_progress: float = float(shown.get("effect_progress", 0.0))
	var actor_motions: Dictionary = shown.get("protagonist_motion", {})
	var clip: String = str(actor_motions.get("clip", ""))
	var target_hp: int = -1
	for enemy: Dictionary in state.get("enemies", []):
		if int(enemy["id"]) == target_id: target_hp = int(enemy["hp"])
	var resources: Array[String]
	var damage: bool = false
	var float_ink: Array
	for entry: Dictionary in shown.get("floating_texts", []):
		if float(entry.get("alpha", 1.0)) <= 0.0: continue
		var resource: String = str(entry.get("resource_kind", ""))
		if not resource.is_empty(): resources.append(resource)
		damage = damage or FloatText.is_damage_entry(entry)
		float_ink.append([entry.get("text", ""), entry.get("alpha", 1.0), entry.get("offset", 0.0), entry.get("font_size", 0)])
	var hud: Label = scene.get("action_banner")
	var turn: Control = scene.get("_turn_banner")
	var turn_alpha: float = turn.modulate.a if Inputs.available(turn) else 0.0
	var turn_label: Label = turn.get("_label") if Inputs.available(turn) else null
	var turn_text: String = turn_label.text if turn_label != null else ""
	var slot: int = live["deck"]["hand"].find("brace") if recipe.get("follow") == "hover" else inputs.slot
	var hand_slot: Control = inputs.card(maxi(slot, 0))
	var grimoire: Control = inputs.menu("grimoire")
	var character: Control = inputs.menu("character")
	var dialog: Control = scene.get("_upgrade_dialog")
	var proxies: Dictionary = proxy_state()
	var playback: RefCounted = scene.get("_hero_playback")
	var pacing: Node = scene.get("_combat_pacing")
	var hit_stop: Node = pacing.get("hit_stop")
	var charge: bool = clip in ["cast", "shoot"] and effect_kind.is_empty()
	var ranged_travel: bool = false
	if not preview and (effect_kind == "ranged" or ShotFx.is_ranged_area(effect)):
		var release: float = ShotFx.release_for(AttackFx.style_for_effect(effect))
		ranged_travel = effect_progress >= release and effect_progress < ShotFx.contact_for(effect)
	var pass_chip: Button = scene.call("_selected_card_forecast_chip")
	var pass_disabled: bool = pass_chip != null and pass_chip.disabled
	var mode: String = str((scene.get("_run_state") as Dictionary).get("mode", ""))
	var engine: RefCounted = scene.get("_combat_engine")
	var fixture_menu: bool = Inputs.available(grimoire if recipe.get("menu") == "grimoire" else character)
	var cursor: Node = scene.get_node_or_null("/root/CursorFeedback")
	var glyph: Control = cursor.get("_glyph") if cursor != null else null
	var combat_free: bool = mode == "combat" and engine.is_player_turn(live) and not bool(scene.get("_animation_lock")) and not bool(scene.call("_controller_modal_visible")) and not bool(scene.get("_pending_umbra_commit_locked"))
	var input_free: bool = combat_free
	if recipe["action"] == "open" and fixture_menu:
		var close: Button = Inputs.close_button(grimoire if recipe.get("menu") == "grimoire" else character, recipe["menu"])
		input_free = Inputs.available(close) and not close.disabled
	return {
		"gate": {"_animation_lock": bool(scene.get("_animation_lock")), "player_turn": engine.is_player_turn(live),
			"modal": bool(scene.call("_controller_modal_visible")), "_pending_umbra_commit_locked": bool(scene.get("_pending_umbra_commit_locked")),
			"mode": mode, "combat_free": combat_free, "input_free": input_free},
		"hover_index": int(scene.get("_hovered_card_index")), "selected_index": int(scene.get("_selected_card_index")),
		"tile": scene.get("_hovered_board_tile"), "aim_pointer": scene.get("_card_targeting_pointer_position"),
		"aim_arrow": Inputs.available(scene.get("_drag_overlay")), "menu": fixture_menu,
		"hero_distance": player_world.distance_to(origin), "hero_at_destination": player.get("pos") == recipe.get("tile"),
		"hero_hp": int(player.get("hp", 0)),
		"target_hp": target_hp, "damage": damage, "resources": resources,
		"enemy_hover": not (shown.get("enemy_threat_previews", []) as Array).is_empty(),
		"draw_proxy": proxies["draw"], "hand_draw": not draw_id.is_empty() and (live.get("deck", {}).get("hand", []) as Array).has(draw_id),
		"draw_id": draw_id, "turn": turn_text, "turn_alpha": turn_alpha,
		"cursor_feedback": (cursor.get("_feedback_counts") as Dictionary).duplicate() if cursor != null else {},
		"phase": {"card_phase": proxies["stage"], "charge": charge, "ranged_travel": ranged_travel,
			"effect": effect_kind, "effect_progress": effect_progress, "clip": clip,
			"hit_stop": is_instance_valid(hit_stop) and bool(hit_stop.get("active")),
			"playback_ready": playback != null and bool(playback.get("ready")),
			"handoff": str(hud.text) if Inputs.available(hud) else "",
			"floating": not float_ink.is_empty(), "character_tween": scene.get("_character_menu_arrival_tween") != null,
			"draw_tween": proxies["draw_moving"]},
		"visual": {"hand_pose": pose(hand_slot), "aim": [Inputs.available(scene.get("_drag_overlay")), scene.get("_card_targeting_pointer_position"), shown.get("focus_tiles", []), shown.get("path_tiles", [])],
			"menus": [Inputs.available(grimoire), Inputs.available(character), dialog.modulate.a if Inputs.available(character) else 0.0],
			"turn_banner": [turn_text, turn_alpha], "action_caption": str(hud.text) if Inputs.available(hud) else "",
			"pass_chip": pass_disabled, "card_proxy": proxies["pose"], "actor": player_world,
			"target_hp": target_hp, "popups": float_ink, "effect": [effect_kind, effect_progress, clip, actor_motions.get("phase", 0.0)],
			"cursor": [pose(glyph), str(glyph.get("cursor_state"))] if Inputs.available(glyph) else []},
	}

func proxy_state() -> Dictionary:
	var fx: Control = scene.get("_card_fx_layer")
	var result: Dictionary = {"stage": "", "draw": false, "draw_moving": false, "pose": []}
	if not is_instance_valid(fx): return result
	for node: Node in fx.get_children():
		if not node is Control or not Inputs.available(node) or node.get_child_count() == 0: continue
		var widget: Control = node.get_child(0) as Control
		if not is_instance_valid(widget) or not "card_id" in widget: continue
		var tween: Tween = node.get_meta("active_card_proxy_tween") if node.has_meta("active_card_proxy_tween") else null
		var moving: bool = tween != null and tween.is_running()
		if node.z_index == 1500: result["stage"] = "card lift tween" if moving else "center-card hold"
		elif node.z_index == 1490: result["stage"] = "pile flight tween"
		if not draw_id.is_empty() and widget.get("card_id") == draw_id:
			result["draw"] = true
			result["draw_moving"] = moving
		result["pose"].append([node.get_instance_id(), pose(node)])
	return result

static func pose(control: Control) -> Array:
	if not Inputs.available(control): return []
	var transform: Transform2D = control.get_global_transform_with_canvas()
	return [transform.origin.snapped(Vector2.ONE * POSITION_EPSILON), transform.get_scale().snapped(Vector2.ONE * 0.005),
		snappedf(transform.get_rotation(), 0.005), snappedf(control.modulate.a, 0.01)]
