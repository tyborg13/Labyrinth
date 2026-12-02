extends RefCounted

const Cases = preload("res://tools/fel71/cases.gd")
const Progression = preload("res://scripts/progression_store.gd")
const PROFILE_PATH: String = "user://fel71_progression.json"
const RUN_PATH: String = "user://fel71_run.save"
const WAIT_MSEC: int = 8000
const REMOVAL_PHASE: float = 0.10
const REPLACEMENT_SEED: int = 85
const HELD_EMBERS: int = 31
const PUSH_TILE := Vector2i(2, 6)
const LABELS := ["reset_mid_frostbite", "board_freed_health_cost", "boardless_defeat_retry", "legacy_push_fire"]

class ProfileWriteFailure extends "res://scripts/run_scene.gd":
	var failed_terminal_write: bool = false
	var terminal_attempts: int = 0
	var blocked_path: String

	func _persist_run_state_snapshot(state: Dictionary, hold_for_animation: bool, boundary: String) -> Dictionary:
		if state.get("mode") != "defeat" or terminal_attempts > 0:
			return super._persist_run_state_snapshot(state, hold_for_animation, boundary)
		terminal_attempts += 1
		Progression.set_storage_path(blocked_path)
		var result: Dictionary = super._persist_run_state_snapshot(state, hold_for_animation, boundary)
		Progression.set_storage_path(PROFILE_PATH)
		failed_terminal_write = not bool(result.get("saved", true)) and Progression.load_saved_run().get("mode") == "defeat"
		return result

static func run(probe: SceneTree, label: String) -> bool:
	Progression.clear_saved_run()
	Progression.save_data(Progression.default_data())
	var scene: Node = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	if label == "boardless_defeat_retry":
		scene.set_script(ProfileWriteFailure)
		var blocker: String = "user://fel71_blocked_profile"
		var dir: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(blocker))
		if dir != OK:
			scene.free()
			return false
		scene.set("blocked_path", blocker)
	probe.root.add_child(scene)
	probe.current_scene = scene
	await probe.process_frame
	var ok: bool = false
	match label:
		"reset_mid_frostbite":
			ok = await _reset_mid_frostbite(probe, scene)
		"board_freed_health_cost", "boardless_defeat_retry":
			ok = await _boardless(probe, scene, label == "boardless_defeat_retry")
		"legacy_push_fire":
			ok = await _legacy_push_fire(probe, scene)
	print("FEL71 %s %s" % [label, "PASS" if ok else "FAIL"])
	await probe._release(scene)
	if label == "boardless_defeat_retry":
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://fel71_blocked_profile"))
	return ok

static func _resolve_pass(scene: Node, completion: Dictionary) -> void:
	await scene._on_pass_turn_pressed()
	completion["finished"] = true

static func _wait_for_fall(probe: SceneTree, scene: Node, max_phase: float = 1.0) -> bool:
	var board: Control = scene.board_view
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	while Time.get_ticks_msec() < deadline:
		await probe.process_frame
		var pose: Dictionary = board.protagonist_animation_snapshot()
		if pose.get("clip") == "death" and float(pose.get("phase", 1.0)) >= REMOVAL_PHASE:
			return float(pose["phase"]) < max_phase
	return false

static func _reset_mid_frostbite(probe: SceneTree, scene: Node) -> bool:
	Cases.install(scene, Cases.build("room_frostbite"))
	await probe.process_frame
	await probe.process_frame
	var completion: Dictionary = {"finished": false}
	_resolve_pass(scene, completion)
	if not await _wait_for_fall(probe, scene, 0.5): return false
	var replacement: Dictionary = scene._run_engine.create_new_run(REPLACEMENT_SEED, Progression.default_data())
	var fixture: Dictionary = Cases.build("melee")
	replacement["mode"] = "combat"
	replacement["current_room"] = Cases.ENEMY_ROOM
	replacement["current_room_layout"] = fixture["layout"]
	replacement["combat_state"] = fixture["state"]
	replacement["player_hp"] = fixture["hp"]
	scene._load_run_state(replacement)
	if not Progression.save_run_state(scene._run_state): return false
	var checkpoint: PackedByteArray = FileAccess.get_file_as_bytes(RUN_PATH)
	var combat: PackedByteArray = var_to_bytes(scene._combat_state)
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	while not completion["finished"] and Time.get_ticks_msec() < deadline:
		await probe.process_frame
	Progression.flush_pending_run_saves()
	var saved_matches: bool = not checkpoint.is_empty() and FileAccess.get_file_as_bytes(RUN_PATH) == checkpoint
	var combat_matches: bool = var_to_bytes(scene._combat_state) == combat
	print("ROUND2 FROSTBITE RESET finished=%s saved_bytes_equal=%s combat_bytes_equal=%s" % [completion["finished"], saved_matches, combat_matches])
	return completion["finished"] and saved_matches and combat_matches

static func _boardless(probe: SceneTree, scene: Node, force_profile_failure: bool) -> bool:
	var fixture: Dictionary = Cases.build("fire_start" if force_profile_failure else "health_cost")
	Cases.install(scene, fixture)
	await probe.process_frame
	await probe.process_frame
	if force_profile_failure:
		scene._run_state = scene._run_engine.set_held_embers(scene._run_state, HELD_EMBERS)
	Cases.start(scene, fixture)
	if not await _wait_for_fall(probe, scene): return false
	var board: Control = scene.board_view
	board.get_parent().remove_child(board)
	if not force_profile_failure: board.queue_free()
	var recap: Control = scene._run_end_recap
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	while not recap.visible and Time.get_ticks_msec() < deadline:
		await probe.process_frame
	var ok: bool = recap.visible and scene._run_state.get("mode") == "defeat"
	if force_profile_failure:
		var profile: Dictionary = Progression.load_data()
		var loss: int = int(recap.recap_model().get("ember_amount", 0))
		var marker: int = int(Progression.recovery_marker(profile).get("amount", 0))
		var completed: bool = Progression.has_completed_run(profile, scene._run_state)
		scene._refresh_ui()
		var settled_once: bool = Progression.load_data() == profile
		print("ROUND2 BOARDLESS RETRY failed_terminal_write=%s recap=%s lost=%d recovery=%d completed=%s settled_once=%s" % [
			scene.failed_terminal_write, recap.visible, loss, marker, completed, settled_once])
		ok = ok and scene.failed_terminal_write and loss == HELD_EMBERS and marker == HELD_EMBERS and completed and settled_once
		board.queue_free()
	else:
		print("ROUND2 CARD BOARDLESS mode=%s recap=%s" % [scene._run_state.get("mode"), recap.visible])
	return ok

static func _legacy_push_fire(probe: SceneTree, scene: Node) -> bool:
	var fixture: Dictionary = Cases.build("continued_legacy_checkpoint")
	var state: Dictionary = fixture["state"]
	state["enemies"][0]["intent"]["actions"] = [{"type": "melee", "damage": 0, "range": 1, "push": 1}]
	Cases.Ground.place(state, PUSH_TILE, "fire")
	var resolved: Dictionary = Cases.resolve(fixture)["state"]
	if resolved["player"]["hp"] != 0 or resolved["player"]["pos"] != PUSH_TILE:
		print("ROUND2 LEGACY PUSH invalid resolver witness: ", resolved["player"])
		return false
	Cases.install(scene, fixture)
	var fallen_tile := Vector2i(-1, -1)
	var recap: Control = scene._run_end_recap
	var board: Control = scene.board_view
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	while not recap.visible and Time.get_ticks_msec() < deadline:
		await probe.process_frame
		if fallen_tile.x >= 0 or board.protagonist_animation_snapshot().get("clip") != "death": continue
		for unit: Dictionary in board._visible_units():
			if unit.get("key") == "player" and unit.get("death_animation", false):
				fallen_tile = unit["pos"]
				break
	var recap_tile: Vector2i = scene._run_end_death_tile()
	print("ROUND2 LEGACY PUSH resolver_tile=%s fall_tile=%s recap_tile=%s recap=%s" % [PUSH_TILE, fallen_tile, recap_tile, recap.visible])
	return recap.visible and fallen_tile == PUSH_TILE and recap_tile == PUSH_TILE
