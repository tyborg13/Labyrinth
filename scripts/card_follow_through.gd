extends RefCounted
## Keeps the card's presentation clock and the next input separate from combat state.
const HandInstances = preload("res://scripts/combat_hand_instances.gd")
const HeroPlayback = preload("res://scripts/hero_action_playback.gd")

const LEAD_SECONDS: float = 8.0 / 60.0
const RIDER_SECONDS: float = 12.0 / 60.0

signal reduced_lift_finished

var lift_finished: bool = false
var pile_finished: bool = false
var main_usec: int = -1
var first_main_seen: bool = false
var allow_input: bool = false
var open: bool = false
var has_next_beat: bool = false
var main_state: Dictionary
var display_state: Dictionary
var slide_state: Dictionary
var slide_presentation: Dictionary
var stage: Dictionary
var commit: Dictionary
var target_clicks: Array[Vector2i]
var resolving_tile: Vector2i = Vector2i(-1, -1)
var adopt_after_pile: Callable
var grimoire_seen: bool = false
var loadout_tabs_seen: Array[String]

func begin_beat(state: Dictionary, followed: bool) -> void:
	main_state = state
	main_usec = -1
	has_next_beat = followed

func mark_main(now_usec: int) -> void:
	if main_usec >= 0: return
	main_usec = now_usec
	first_main_seen = true

func retain_slide_sample(state: Dictionary, presentation: Dictionary) -> void:
	if not presentation.has("forced_slide_actors"):
		slide_state = {}
		slide_presentation = {}
		return
	slide_state = state
	slide_presentation = presentation.duplicate(false)
	# A hover or input refresh can reuse the pose, but cannot fire contact again.
	for field: String in ["forced_kick", "forced_feedback_events", "forced_sound_beat", "displacement_starts"]:
		slide_presentation.erase(field)

static func overlay_playback(interactive: Dictionary, rendered: Dictionary) -> void:
	interactive.merge(rendered, false)
	for field: String in HeroPlayback.BOARD_FIELDS:
		if rendered.has(field): interactive[field] = rendered[field]
	for field: String in HeroPlayback.ACTION_FIELDS:
		if rendered.has(field): interactive[field] = rendered[field]

func clear_selection() -> void:
	commit.clear()
	target_clicks.clear()

# Hand indices can shift when the previous card goes to the pile or draws.
func capture_input(scene: Control) -> Dictionary:
	if not open: return {}
	var uids: Array = HandInstances.uids(scene._combat_state["deck"])
	return {
		"selected": _uid_at(uids, scene._selected_card_index),
		"hovered": _uid_at(uids, scene._hovered_card_index),
		"movement": scene._player_movement_action.duplicate(true) if scene._player_movement_selected else {},
		"clicks": target_clicks.duplicate(),
		"hover_tile": scene._hovered_board_tile,
		"aoe_target": scene._aoe_aim_target_tile,
		"aoe": scene._aoe_aim_orientation,
		"force": scene._force_aim_index,
		"commit": commit.duplicate(),
	}

static func _uid_at(uids: Array, index: int) -> int:
	return int(uids[index]) if index >= 0 and index < uids.size() else -1

static func restore_input(scene: Control, input: Dictionary) -> void:
	if input.is_empty() or scene._combat_engine.player_turn_resources_exhausted(scene._combat_state):
		return
	var uids: Array = HandInstances.uids(scene._combat_state["deck"])
	var index: int = uids.find(input["selected"])
	var movement: Dictionary = input["movement"]
	if not movement.is_empty():
		scene._cancel_player_movement_selection(false)
		if movement.has("_illusion_id"):
			scene._begin_guardian_utility_selection(str(movement["type"]), int(movement["_illusion_id"]))
		else:
			scene._begin_player_movement_selection()
	if index >= 0 and scene._guided_tutorial_card_allowed(index) and scene._combat_engine.hand_card_has_play_budget(scene._combat_state, index):
		var options: Dictionary = scene._card_play_options_for_index(index)
		if bool(options.get("printed_playable", false)):
			scene._begin_card_preview(index, options.get("play", {}), "", false, false, false, false)
		if scene._selected_card_index == index:
			scene._restoring_buffered_aim = true
			for tile: Vector2i in input["clicks"]:
				scene._resolve_board_tile_click(tile, true)
			scene._restoring_buffered_aim = false
	else:
		var hovered: int = uids.find(input["hovered"])
		if hovered >= 0: scene._on_card_hover_started(hovered, not scene._controller_is_active(), false)
	var hover_tile: Vector2i = input["hover_tile"]
	if hover_tile.x >= 0: scene._on_board_tile_hovered(hover_tile)
	restore_orientation(scene, input["aoe_target"], input["aoe"], input["force"])
	if not input["commit"].is_empty():
		scene._buffered_hero_commit = input["commit"]
		# Leave the outgoing render callback before starting the next action.
		scene.call_deferred("_dispatch_buffered_hero_commit")

static func restore_orientation(scene: Control, target: Vector2i, direction: Vector2i, force_index: int) -> void:
	if target.x >= 0 and scene._current_action_supports_rotation():
		scene._aoe_aim_target_tile = target
		scene._aoe_aim_orientation = direction
		scene._refresh_pending_aoe_target_tiles()
		scene._mark_preview_selection_changed()
	if force_index != 0 and scene._pending_flow_has_force_aim():
		scene._force_aim_index = force_index
		scene._mark_force_aim_changed()

static func dispatch_commit(scene: Control) -> void:
	if scene._buffered_hero_commit.is_empty(): return
	var state: Dictionary = scene._combat_state
	if scene._leaving_tree or scene._run_state.get("mode") != "combat" or not scene._combat_engine.is_player_turn(state) or not scene._combat_engine.combat_outcome(state).is_empty():
		scene._buffered_hero_commit.clear()
		return
	if scene._animation_lock or scene._dialogue_active or scene._controller_modal_visible(): return
	var intent: Dictionary = scene._buffered_hero_commit
	scene._buffered_hero_commit = {}
	var tile: Vector2i = intent.get("tile", Vector2i(-1, -1))
	match intent["kind"]:
		"pass":
			if intent["controller"]: scene._on_controller_pass()
			else: scene._on_pass_turn_pressed(false)
		"move":
			if scene._player_movement_selected and scene._player_movement_target_tiles.has(tile):
				scene._commit_player_movement(tile)
			else:
				scene._reject_target_click(tile, state, scene._combat_engine.player_movement_action(state))
		"card":
			var can_confirm: bool = scene._pending_card_requires_confirmation()
			if scene._selected_card_index < 0 or can_confirm != bool(intent["confirm"]):
				scene._ensure_sfx_bank()
				scene._sfx_router.card_invalid()
			elif can_confirm:
				scene._on_confirm_card_play_pressed()
			else:
				scene._sync_force_aim_target(tile)
				restore_orientation(scene, tile, intent["aoe"], intent["force"])
				scene._resolve_board_tile_click(tile, true)

class DrawLanding extends RefCounted:
	signal landed

	var done: bool = false

	func finish() -> void:
		if done: return
		done = true
		landed.emit()
