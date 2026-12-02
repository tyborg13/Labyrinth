extends "res://tests/fix18/real_fight_capture_probe.gd"

# The director runner handles movie capture. This probe supplies only fixture
# setup and ordinary card, tile, confirmation and Pass input.
const LobView = preload("res://scripts/enemy_mechanics/lob_view.gd")
const BEAT_HOLD_SECONDS: float = 0.8
const CRAWLER_CHIP_HOLD_SECONDS: float = 2.0
const OPENING_ENEMY_TIME: int = 1
const MORTAR_FIRST_LANDING_TIME: int = 10
const CRAWLER_FIRST_STRIKE_TIME: int = 10
const GUARD_DESTINATION := Vector2i(4, 5)
const NO_TARGET := Vector2i(-1, -1)

var _clip_case: String
var _draw: String
var _beat_index: int = 0

func _parse_capture_args(args: PackedStringArray) -> Dictionary:
	var forwarded: PackedStringArray
	var cursor: int = 0
	while cursor < args.size():
		var flag: String = args[cursor]
		if flag in ["--clip-case", "--draw"] and cursor + 1 < args.size():
			if flag == "--clip-case": _clip_case = args[cursor + 1]
			else: _draw = args[cursor + 1]
			cursor += 2
		else:
			forwarded.append(flag)
			cursor += 1
	if not forwarded.has("--label"): forwarded.append_array(PackedStringArray(["--label", "clip"]))
	var result: Dictionary = super._parse_capture_args(forwarded)
	if not _draw.is_empty(): result["draw"] = _draw
	_check(_clip_case in ["thrall", "capacitor", "mortar", "crawler"], "Use --clip-case thrall, capacitor, mortar or crawler")
	return result

func _build_run_state(scenario: String, progression: Dictionary) -> Dictionary:
	var run: Dictionary = super._build_run_state(scenario, progression)
	if _failed: return run
	var battle: Dictionary = run["combat_state"]
	var cleared: Array[Vector2i]
	cleared.append(battle["player"]["pos"])
	cleared.append(battle["enemies"][0]["pos"])
	if _clip_case == "thrall": cleared.append(GUARD_DESTINATION)
	for tile: Vector2i in cleared: battle["grid"][tile.y][tile.x] = "stone"
	battle = _clear_fixture_occupant_tiles(battle, cleared)
	if _clip_case == "mortar":
		# Use the real marking action to prepare its saved follow-up geometry.
		battle = _combat_engine.resolve_enemy_turn_with_steps(battle, 0)["state"]
		battle["current_actor"] = _combat_engine._player_actor_entry(int(battle["initiative_clock"]), int(battle["activation_seq"]))
		_check(battle["enemies"][0].get("intent", {}).get("id") == "slag_lands", "Fixture opens with held Slag Lands")
	# Place the advertised first intent before the hero's first post-Pass turn
	# without changing the intent's printed cost or later repeat scheduling.
	var first_enemy_time: int = OPENING_ENEMY_TIME
	match _clip_case:
		"mortar": first_enemy_time = MORTAR_FIRST_LANDING_TIME
		"crawler": first_enemy_time = CRAWLER_FIRST_STRIKE_TIME
	for entry: Dictionary in battle["turn_queue"]:
		if entry.get("kind") == "enemy": entry["time"] = first_enemy_time
	run["combat_state"] = battle
	return run

func _sample_frames() -> void:
	await super._sample_frames()
	if not _validate_only: await create_timer(BEAT_HOLD_SECONDS).timeout
	print("REAL FIGHT CLIP START_FRAME=%d" % Engine.get_frames_drawn())
	var receipts: Array[Dictionary]
	match _clip_case:
		"thrall": await _thrall_clip(receipts)
		"mortar": await _mortar_clip(receipts)
		"crawler": await _crawler_clip(receipts)
		_: await _capacitor_clip(receipts)
	_manifest["shock_witness"] = receipts
	if not _validate_only: await create_timer(BEAT_HOLD_SECONDS).timeout
	print("REAL FIGHT CLIP END_FRAME=%d" % Engine.get_frames_drawn())

func _thrall_clip(receipts: Array[Dictionary]) -> void:
	var before: Dictionary = _battle()
	await _pass()
	var shocked: Dictionary = _battle()
	_record(receipts, "Arc Jab", shocked)
	_check(int(shocked["turn"]) == 2 and shocked["player"]["hp"] < before["player"]["hp"] and bool(shocked["player_turn_restrictions"].get("shocked", false)), "Arc Jab hits on the first Pass and Shocks hero turn 2")
	for blocked_id: String in ["quick_stab", "frost_circuit"]:
		var index: int = (shocked["deck"]["hand"] as Array).find(blocked_id)
		_check(index >= 0 and not bool(_capture_scene.call("_card_playability_for_state", shocked, index).get("printed_playable", false)), blocked_id + " stays greyed on Shocked turn 2")
	await _card("patch_up")
	var healed: Dictionary = _battle()
	_record(receipts, "Patch Up", healed)
	_check(healed["player"]["hp"] > shocked["player"]["hp"], "Patch Up restores Health on Shocked turn 2")
	await _card("guarded_step", GUARD_DESTINATION)
	var blocked: Dictionary = _battle()
	_record(receipts, "Guarded Step", blocked)
	_check(blocked["player"]["block"] > healed["player"]["block"], "Guarded Step gains Block on Shocked turn 2")

func _capacitor_clip(receipts: Array[Dictionary]) -> void:
	var before: Dictionary = _battle()
	await _card("skybolt", before["enemies"][0]["pos"])
	var shocked: Dictionary = _battle()
	_record(receipts, "Skybolt", shocked)
	_check(int(shocked["turn"]) == 1 and int(shocked["enemies"][0].get("shock", 0)) > 0, "Skybolt Shocks the Capacitor on hero turn 1")
	await _pass()
	var charged: Dictionary = _battle()
	_record(receipts, "Charge", charged)
	_check(int(charged["turn"]) == 2 and int(charged["enemies"][0].get("charge", 0)) == 1 and int(charged["enemies"][0].get("shock", 0)) == 0, "Capacitor resolves Charge during the first Pass while Shocked")

func _mortar_clip(receipts: Array[Dictionary]) -> void:
	var before: Dictionary = _battle()
	await _card("skybolt", before["enemies"][0]["pos"])
	var shocked: Dictionary = _battle()
	_record(receipts, "Skybolt suppresses Slag Lands warnings", shocked)
	_check(int(shocked["enemies"][0].get("shock", 0)) > 0 and LobView._marks(shocked).is_empty(), "Shocked Slag Lands has no floor markers or badges")
	await _pass()
	var skipped: Dictionary = _battle()
	_record(receipts, "Slag Lands waits", skipped)
	_check(skipped["player"]["hp"] == shocked["player"]["hp"] and skipped["enemies"][0].get("lob_tiles") == before["enemies"][0].get("lob_tiles") and not LobView._marks(skipped).is_empty(), "First Pass keeps the held crosses for the next unshocked activation")
	await _pass()
	var landed: Dictionary = _battle()
	_record(receipts, "Slag Lands hits", landed)
	_check(landed["player"]["hp"] < skipped["player"]["hp"] and not landed["enemies"][0].has("lob_tiles"), "Next activation lands the stored crosses")

func _crawler_clip(receipts: Array[Dictionary]) -> void:
	var before: Dictionary = _battle()
	var enemy: Dictionary = before["enemies"][0]
	var original: Dictionary = _enemy_badge(int(enemy["id"]))
	_check(enemy["intent"]["id"] == "skitter_strike" and original.get("number") == "5"
		and not original.get("cancelled", true), "Crawler opens with an uncrossed Skitter Strike for 5")
	await _card("skybolt", enemy["pos"], CRAWLER_CHIP_HOLD_SECONDS)
	var shocked: Dictionary = _battle()
	var crossed: Dictionary = _enemy_badge(int(enemy["id"]))
	_check(shocked["enemies"][0].get("shock", 0) > 0 and crossed.get("cancelled", false)
		and crossed.get("number") == "" and crossed.get("icon") == original.get("icon"),
		"Skybolt Shocks the Crawler and crosses out Skitter Strike with no damage number")
	_record(receipts, "Skybolt crosses out Skitter Strike", shocked, crossed)
	await _pass()
	var skipped: Dictionary = _battle()
	_record(receipts, "Skitter Strike skips its hit", skipped)
	_check(skipped["turn"] == 2 and skipped["player"]["hp"] == before["player"]["hp"]
		and skipped["enemies"][0].get("shock", 0) == 0, "First Pass consumes Shock and Skitter Strike deals no damage")

func _enemy_badge(enemy_id: int) -> Dictionary:
	var presentation: Dictionary = _capture_board.get("presentation")
	for badge: Dictionary in presentation.get("threats_at_rest", {}).get("badges", []):
		if badge.get("key") == "enemy_%d" % enemy_id: return badge
	return {}

func _card(card_id: String, target: Vector2i = NO_TARGET, hold: float = BEAT_HOLD_SECONDS) -> void:
	var index: int = (_battle()["deck"]["hand"] as Array).find(card_id)
	_check(index >= 0, "Proof hand contains " + card_id)
	if index < 0: return
	await _capture_scene.call("_on_card_pressed", index)
	if target != NO_TARGET: await _capture_scene.call("_on_board_tile_clicked", target)
	if bool(_capture_scene.call("_pending_card_requires_confirmation")):
		await _capture_scene.call("_on_confirm_card_play_pressed")
	await _settle_capture()
	if not _validate_only: await create_timer(hold).timeout

func _pass() -> void:
	if _validate_only:
		# Pass playback awaits frame_post_draw, which headless never emits.
		# Validate the same scheduled combat and hand with the production resolver.
		var engine: RefCounted = _capture_scene.get("_combat_engine")
		var scheduled: Dictionary = engine.finish_player_activation(_battle())
		var after: Dictionary = engine.advance_to_next_player_turn_with_steps(scheduled)["state"]
		_capture_scene.set("_combat_state", after)
		_capture_scene.call("_mark_combat_preview_state_changed")
		return
	await _capture_scene.call("_on_pass_turn_pressed")
	await _settle_capture()

func _battle() -> Dictionary:
	return (_capture_scene.get("_combat_state") as Dictionary).duplicate(true)

func _record(receipts: Array[Dictionary], beat: String, state: Dictionary, badge: Dictionary = {}) -> void:
	var receipt: Dictionary = {"beat": beat, "turn": state["turn"], "hp": state["player"]["hp"],
		"block": state["player"]["block"], "hero_shocked": state["player_turn_restrictions"].get("shocked", false),
		"enemy_shock": state["enemies"][0].get("shock", 0), "enemy_charge": state["enemies"][0].get("charge", 0)}
	if _clip_case == "mortar":
		receipt["marks"] = state["enemies"][0].get("lob_tiles", []).size()
		receipt["clock"] = state["initiative_clock"]
	if not badge.is_empty():
		receipt["intent_crossed"] = badge["cancelled"]
		receipt["intent_number"] = badge["number"]
	receipts.append(receipt)
	_beat_index += 1
	if not _validate_only:
		var frame: Image = root.get_texture().get_image()
		_check(frame.get_size() == FRAME_SIZE, "Beat screenshot is 1920x1080 at 100% UI scale")
		var path: String = _capture_output.path_join("clip_beat_%d.png" % _beat_index)
		if _prepare_output() and frame.get_size() == FRAME_SIZE:
			_check(frame.save_png(path) == OK, "Save beat screenshot")
			print(ProjectSettings.globalize_path(path))
	print("REAL FIGHT CLIP BEAT " + JSON.stringify(receipt))
