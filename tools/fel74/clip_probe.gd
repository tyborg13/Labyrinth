extends "res://tests/fix18/real_fight_capture_probe.gd"

const FIGHT_SEED: int = 7262032
const FIGHT_ROOM := Vector2i(1, -1)
const HERO_START := Vector2i(4, 7)
const MOVE_TO := Vector2i(4, 5)
const KILL_TILE := Vector2i(3, 5)
const KILL_ENEMY: int = 2
const KILL_CARD: String = "quick_stab"
const METEOR_CARD: String = "meteorfall"
const REFRACTION_CARD: String = "refraction"
const REFRACTION_ILLUSION_TILE := Vector2i(3, 6)
const PROOF_ILLUSION_HEALTH: int = 4
const Floating = preload("res://scripts/floating_combat_text.gd")
const SurfaceCards = preload("res://scripts/surface_card_rules.gd")
const Reflect = preload("res://scripts/enemy_mechanics/reflect.gd")
const START_DELAY: float = 0.6
const PREVIEW_HOLD: float = 0.5
const END_HOLD: float = 0.8
const CLIP_FPS: float = 60.0
const INPUT_TIMEOUT_SECONDS: float = 12.0
const PARKED_CURSOR := Vector2(1700, 120)
var _victim_id: int = KILL_ENEMY
var _victim_tile: Vector2i = KILL_TILE
var _proof_card: String = KILL_CARD
var _refraction_target: Vector2i
var _resume_meteorfall: bool = false

func _initialize() -> void:
	if OS.get_cmdline_user_args().has("--validate-only") and DisplayServer.get_name() == "headless":
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	super._initialize()

func _build_run_state(scenario: String, progression: Dictionary) -> Dictionary:
	var run: Dictionary = super._build_run_state(scenario, progression)
	if _failed: return run
	var battle: Dictionary = run.get("combat_state", {})
	var clip_case: String = OS.get_environment("FEL74_CASE")
	if clip_case == "refraction":
		_refraction_target = battle["enemies"][0]["pos"]
		_victim_id = battle["enemies"][1]["id"]
		_victim_tile = battle["enemies"][1]["pos"]
		_proof_card = REFRACTION_CARD
		battle = _combat_engine._create_illusion(battle, REFRACTION_ILLUSION_TILE, PROOF_ILLUSION_HEALTH)
		run["combat_state"] = battle
		var refraction: Dictionary = _combat_engine.card_play_actions(REFRACTION_CARD, battle)[0]
		var hit: Dictionary = _combat_engine.apply_player_action(battle, refraction, _refraction_target)
		var receipts: Array = hit.get("death_rewards", [])
		_check(Reflect.bounces_between(battle, hit).size() == 1 and receipts.size() == 1 and receipts[0]["enemy_id"] == _victim_id and receipts[0]["card_plays"] == 1, "Fixture reflects the primary Refraction shot and credits the secondary kill")
		return run
	if clip_case in ["meteorfall", "continue-meteorfall"]:
		var victim: Dictionary = battle["enemies"][0]
		_victim_id = victim["id"]
		_victim_tile = victim["pos"]
		_proof_card = METEOR_CARD
		_check(_proof_card in battle["deck"]["hand"] and battle["enemies"].size() > 1, "Meteorfall fixture has the card and a surviving enemy")
		var damage: int = GameData.card_def(METEOR_CARD)["actions"][0]["damage"]
		_check(_victim_tile != battle["player"]["pos"] and victim["hp"] <= damage, "Meteorfall fixture has a separate, low-health victim")
		_resume_meteorfall = clip_case == "continue-meteorfall"
		if _resume_meteorfall:
			var index: int = battle["deck"]["hand"].find(METEOR_CARD)
			if index < 0: return run
			var prepared: Dictionary = _combat_engine.prepare_player_card(battle, index)
			var action: Dictionary = _combat_engine.card_play_actions(METEOR_CARD, prepared)[0]
			# Aim west from the victim to keep the hero east of the marked line.
			action["orientation"] = Vector2i.LEFT
			var marked: Dictionary = _combat_engine.apply_player_action(prepared, action, _victim_tile)
			_check(SurfaceCards.meteor_mark_tiles(_combat_engine, marked).has(_victim_tile), "The pending save retains the live Meteorfall marks")
			run["combat_state"] = _combat_engine.finish_player_activation(_combat_engine.finish_player_card(marked, index))
			run["pending_combat_checkpoints"] = [{"boundary": "enemy_phase_continue", "resume_enemy_phase": true}]
		return run
	var roster: Dictionary = {}
	for enemy: Dictionary in battle.get("enemies", []):
		roster[enemy["pos"]] = enemy["type"]
	_check(_options["seed"] == FIGHT_SEED and run["current_room"] == FIGHT_ROOM and battle["player"]["pos"] == HERO_START, "Expected Section I fight and hero entry tile")
	_check(roster == {Vector2i(4, 3): "ash_hound", KILL_TILE: "ash_hound", Vector2i(7, 6): "crawler"}, "Expected generated Section I roster and spawn positions")
	var moved: Dictionary = _combat_engine.apply_player_movement(battle, MOVE_TO)
	var actions: Array = _combat_engine.card_play_actions(KILL_CARD, moved)
	var defeated: Dictionary = _combat_engine.apply_player_action(moved, actions[0], KILL_TILE)
	var rewards: Array = defeated.get("death_rewards", [])
	_check(rewards.size() == 1 and rewards[0]["enemy_id"] == KILL_ENEMY and rewards[0]["tile"] == KILL_TILE and rewards[0]["card_plays"] == 1, "Expected a real Quick Stab defeat and one Card Play")
	return run

func _settle_capture() -> void:
	if _resume_meteorfall:
		# The Continue handoff owns this beat. Capture it before the usual idle
		# baseline sampling has time to settle past the reward.
		var start: int = _frame_number()
		print("REAL FIGHT CLIP START_FRAME=%d" % start)
		await _sample_kill(start, null, Color.WHITE)
		return
	await super._settle_capture()

func _sample_frames() -> void:
	if _resume_meteorfall:
		await create_timer(END_HOLD).timeout
		print("REAL FIGHT CLIP END_FRAME=%d" % _frame_number())
		return
	if OS.get_environment("FEL74_REDUCED_MOTION") == "1":
		_capture_scene.get("_settings")["reduced_motion"] = true
	await super._sample_frames()
	if not _validate_only: Input.warp_mouse(PARKED_CURSOR)
	var start: int = _frame_number()
	print("REAL FIGHT CLIP START_FRAME=%d" % start)
	await create_timer(START_DELAY).timeout
	if _proof_card == KILL_CARD:
		_capture_scene.call("_begin_player_movement_selection")
		await _capture_scene.call("_on_board_tile_clicked", MOVE_TO)
		_check(_capture_scene.get("_combat_state")["player"]["pos"] == MOVE_TO, "Normal movement completed")
	var state: Dictionary = _capture_scene.get("_combat_state")
	var card_index: int = state["deck"]["hand"].find(_proof_card)
	_check(card_index >= 0, "%s is in hand" % _proof_card)
	if card_index < 0: return
	await _capture_scene.call("_on_card_pressed", card_index)
	var aim: Vector2i = _refraction_target if _proof_card == REFRACTION_CARD else _victim_tile
	_capture_scene.call("_on_board_tile_hovered", aim)
	await create_timer(PREVIEW_HOLD).timeout
	var meter: Label = _capture_scene.get("_play_meter_count")
	var idle_color: Color = meter.get_theme_color("font_color")
	if _proof_card == METEOR_CARD:
		await _capture_scene.call("_on_board_tile_clicked", _victim_tile)
		if _capture_scene.call("_pending_card_requires_confirmation"):
			await _capture_scene.call("_on_confirm_card_play_pressed")
		_check(SurfaceCards.meteor_mark_tiles(_combat_engine, _capture_scene.get("_combat_state")).has(_victim_tile), "Meteorfall marks the victim before Pass")
		_capture_scene.call("_on_pass_turn_pressed")
	else:
		_capture_scene.call("_on_board_tile_clicked", aim)
	await _sample_kill(start, meter, idle_color)
	await create_timer(END_HOLD).timeout
	if OS.get_environment("FEL74_CASE") in ["meteorfall", "pass-mid-chip"]:
		var deadline: int = Time.get_ticks_msec() + roundi(INPUT_TIMEOUT_SECONDS * 1000.0)
		while bool(_capture_scene.get("_animation_lock")) and Time.get_ticks_msec() < deadline: await _next_frame()
		_check(not bool(_capture_scene.get("_animation_lock")), "Enemy playback settles before clip teardown")
	print("REAL FIGHT CLIP END_FRAME=%d" % _frame_number())

func _sample_kill(start: int, meter: Label, idle_color: Color) -> void:
	var kill_frame: int = -1
	var reward_frame: int = -1
	var deadline: int = Time.get_ticks_msec() + roundi(INPUT_TIMEOUT_SECONDS * 1000.0)
	while (kill_frame < 0 or reward_frame < 0) and Time.get_ticks_msec() < deadline:
		await _next_frame()
		if kill_frame < 0 and not _capture_board.combat_state["enemies"].any(func(enemy: Dictionary) -> bool:
			return enemy["id"] == _victim_id and enemy["hp"] > 0):
			kill_frame = _frame_number() - start
		if reward_frame >= 0: continue
		var chips: Array = _reward_chips()
		if _proof_card in [METEOR_CARD, REFRACTION_CARD]:
			if chips.is_empty(): continue
		else:
			if meter.get_theme_color("font_color") == idle_color: continue
		reward_frame = _frame_number() - start
		var expected: int = int(OS.get_environment("FEL74_EXPECT_CHIP"))
		_check(chips.size() == expected, "Expected %d reward chips on the first feedback frame, found %d" % [expected, chips.size()])
		if chips.size() == 1:
			_check(chips[0]["tile"] == _victim_tile and chips[0]["text"] == "+1", "Reward chip is +1 on the defeated enemy's tile")
			_check(chips[0]["animation_reduced_motion"] == _capture_scene.call("_reduced_motion_enabled"), "Reward chip uses the active motion preference")
		_save_proof_frame("fel74_reward.png")
	_check(kill_frame >= 0 and reward_frame >= 0, "Normal input shows both the defeat and its reward")
	if _proof_card in [METEOR_CARD, REFRACTION_CARD]:
		_check(kill_frame == reward_frame, "The chip starts on the first submitted defeat frame")
	if OS.get_environment("FEL74_CASE") == "pass-mid-chip": await _pass_during_reward(start, deadline)
	_manifest["fel74"] = {"card": _proof_card, "kill_frame": kill_frame, "reward_frame": reward_frame}
	if _validate_only:
		print("FEL74 CLIP HEADLESS: card=%s kill_process_frame=%d reward_process_frame=%d" % [_proof_card, kill_frame, reward_frame])
	else:
		print("REAL FIGHT CLIP KILL card=%s frame=%d time=%.3fs reward_frame=%d reward_time=%.3fs" % [_proof_card, kill_frame, kill_frame / CLIP_FPS, reward_frame, reward_frame / CLIP_FPS])

func _pass_during_reward(start: int, deadline: int) -> void:
	while bool(_capture_scene.get("_animation_lock")) and Time.get_ticks_msec() < deadline:
		await _next_frame()
	var chips: Array = _reward_chips()
	_check(chips.size() == 1 and float(chips[0]["animation_progress"]) < Floating.ARC_APEX_PROGRESS, "Pass is available during the chip's rise")
	if chips.size() != 1: return
	var key: String = chips[0]["screen_layout_key"]
	print("REAL FIGHT CLIP PASS frame=%d" % (_frame_number() - start))
	_capture_scene.call("_on_pass_turn_pressed")
	await _next_frame()
	chips = _reward_chips()
	_check(chips.size() == 1 and chips[0]["screen_layout_key"] == key, "Next frame preserves the same chip through Pass")
	_save_proof_frame("fel74_pass.png")

func _reward_chips() -> Array:
	if _capture_board.get("death_reward_floating_texts") is Array:
		return _capture_board.get("death_reward_floating_texts")
	return _capture_board.presentation.get("floating_texts", []).filter(func(entry: Dictionary) -> bool:
		return entry.get("resource_kind") == "card_play")

func _save_proof_frame(filename: String) -> void:
	if _validate_only: return
	var path: String = _capture_output.path_join(filename)
	_check(root.get_texture().get_image().save_png(path) == OK, "Save the rendered frame " + filename)
	print(ProjectSettings.globalize_path(path))

func _next_frame() -> void:
	if _validate_only:
		await process_frame
	else:
		await RenderingServer.frame_post_draw

func _frame_number() -> int:
	return Engine.get_process_frames() if _validate_only else Engine.get_frames_drawn()
