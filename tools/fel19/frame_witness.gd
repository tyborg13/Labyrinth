extends RefCounted
## Timestamp action-owned visual cues on the frame that submits them.

const FrameBeats = preload("res://tools/fel09/frame_beats.gd")
const Floating = preload("res://scripts/floating_combat_text.gd")
const ATTACKS := ["melee", "ranged", "aoe", "push", "pull"]
const FEEDBACK_FIELDS := ["focus_tiles", "focus_actor_keys", "path_tiles", "confirmation_target_tiles",
	"ability_tiles", "effect", "effect_progress", "unit_world_positions", "floating_texts",
	"impact_actor_keys", "surface_feedback_events", "protagonist_motion"]

var trace
var scene: Control
var first_usec: int = -1
var contact_usec: int = -1
var fade_usec: int = -1
var _windup_ms: float = -1.0
var _baseline: Array
var _rendered_baseline: Array
var _beats = FrameBeats.new()
var _popups: Dictionary = {}


func baseline(rendered_baseline: Array) -> void:
	_baseline = signature()
	_rendered_baseline = _baseline if rendered_baseline.is_empty() else rendered_baseline
	_beats.trace = trace


func sample(usec: int) -> void:
	var at: float = (usec - trace.origin_usec) / 1000.0
	_beats.sample(scene)
	if first_usec < 0:
		var shown: Array = signature()
		var board_changed: bool = shown[0] != _baseline[0] and shown[0] != _rendered_baseline[0]
		var hand_changed: bool = shown[1] != _baseline[1] and shown[1] != _rendered_baseline[1]
		if board_changed or hand_changed:
			first_usec = usec
			trace.mark("first feedback", "scripts/run_scene.gd:10092", {
				"board": board_changed, "hand": hand_changed,
			}, at)
	var board: Control = scene.board_view
	var presentation: Dictionary = board.presentation
	var effect: Dictionary = presentation.get("effect", {})
	var kind: String = effect.get("kind", "")
	var is_attack: bool = kind in ATTACKS and not bool(effect.get("preview", false))
	if is_attack and _windup_ms < 0:
		_windup_ms = at
		trace.mark("attack wind-up", "scripts/run_scene.gd:24049", {"kind": kind}, at)
	var contact: String = ""
	if is_attack and float(presentation.get("effect_progress", 0.0)) + 0.0001 >= scene._attack_feedback_start_progress(effect) and not scene._attack_feedback_waits_for_trap(effect):
		contact = "attack reached authored contact"
	if not presentation.get("impact_actor_keys", []).is_empty():
		contact = "impact targets on screen"
	if scene.first_waypoint != Vector2.INF:
		var position: Vector2 = presentation.get("unit_world_positions", {}).get("player", Vector2.INF)
		var draw_tile: Vector2i = presentation.get("unit_draw_tiles", {}).get("player", Vector2i(-1, -1))
		var leg: Vector2 = scene.first_waypoint - scene.walk_origin
		if position != Vector2.INF and (position.is_equal_approx(scene.first_waypoint) or (position - scene.walk_origin).dot(leg) >= leg.length_squared() or draw_tile != scene.first_draw_tile):
			contact = "hero reached first walk waypoint"
	var visible: Array = presentation.get("floating_texts", [])
	_observe_popups(visible, usec, at)
	if contact.is_empty() and visible.any(func(popup: Dictionary) -> bool: return float(popup.get("alpha", 1.0)) > 0.0):
		contact = "floating effect on screen"
	if contact_usec < 0 and not contact.is_empty():
		contact_usec = usec
		trace.mark("contact", "scripts/run_scene.gd:26195", {"evidence": contact}, at)
		if _windup_ms >= 0:
			trace.begin("wind-up to contact", "windup", "scripts/run_scene.gd:22998", {"derived": true}, _windup_ms)
			trace.end("windup", at)


func finish(at: float) -> void:
	for popup: Dictionary in _popups.values():
		if int(popup["fade"]) < 0:
			fade_usec = -1
			break
		fade_usec = maxi(fade_usec, int(popup["fade"]))
	trace.finish(at)
	# fel-09's interval helper groups by enemy step. Here each trace is one
	# hero input, so the popup tail belongs to this contact alone.
	var last_number_end: float = -1.0
	var complete: bool = true
	for event: Dictionary in trace.events:
		if event["type"] == "number on screen" and _has_digits(event["details"].get("text", "")):
			complete = complete and not bool(event.get("clipped", false))
			last_number_end = maxf(last_number_end, float(event["end_ms"]))
	if complete and contact_usec >= 0 and last_number_end >= 0.0:
		trace.begin("contact to last number gone", "number tail", "scripts/floating_combat_text.gd:24", {"derived": true}, (contact_usec - trace.origin_usec) / 1000.0)
		trace.end("number tail", last_number_end)


func fade_witness() -> String:
	if _popups.is_empty(): return "no number appeared"
	if fade_usec < 0: return "at least one number had no observed fade"
	return "last numeric popup entered its fade"


func _has_digits(value: String) -> bool:
	for character: String in value:
		if character.is_valid_int(): return true
	return false


func _observe_popups(visible: Array, usec: int, at: float) -> void:
	var instances: Dictionary = {}
	for popup: Dictionary in visible:
		if not _has_digits(popup.get("text", "")): continue
		var key: String = str(popup.get("screen_layout_key", popup.get("screen_layout_id", "")))
		if key.is_empty():
			var base: String = "%s:%s" % [popup.get("tile", ""), popup.get("text", "")]
			instances[base] = int(instances.get(base, 0)) + 1
			key = "%s:%d" % [base, instances[base]]
		if not _popups.has(key):
			if float(popup.get("alpha", 1.0)) <= 0.0: continue
			_popups[key] = {"fade": -1}
		var fade_start: float = Floating.DAMAGE_REDUCED_FADE_START if popup.get("animation_reduced_motion", false) else Floating.DAMAGE_FADE_START
		var progress: float = float(popup.get("animation_progress", -1.0))
		if int(_popups[key]["fade"]) < 0 and (progress > fade_start or (progress < 0.0 and float(popup.get("alpha", 1.0)) < 1.0)):
			_popups[key]["fade"] = usec
			trace.mark("number fade starts", "scripts/floating_combat_text.gd:525", {"text": popup.get("text", ""), "key": key}, at)


func signature() -> Array:
	var board: Control = scene.board_view
	var presentation: Dictionary = board.presentation
	var board_tokens: Array = [hash(board.move_tiles), hash(board.attack_tiles), board.selected_tile]
	for field: String in FEEDBACK_FIELDS:
		board_tokens.append(hash(presentation.get(field)))
	var hand_tokens: Array = []
	for slot: Control in scene.hand_box.get_children():
		hand_tokens.append([slot.visible, slot.position, slot.modulate, slot.self_modulate])
	for proxy: Node in scene._card_fx_layer.get_children():
		if proxy is Control and proxy.is_visible_in_tree():
			hand_tokens.append([proxy.position, proxy.scale, proxy.modulate])
	return [board_tokens, hand_tokens]
