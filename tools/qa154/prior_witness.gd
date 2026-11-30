extends SceneTree
## Rebuild the two historical Pass states and replay them through the live
## facing adapter and the AREA02 release observer.
const Audit = preload("res://tools/atk13/rule_audit.gd")
const Cases = preload("res://tools/atk13/rule_cases.gd")
const LegacyObserver = preload("res://tools/atk13/rule_observer.gd")
const Commit = preload("res://scripts/battlefield_rules/committed.gd")
const Bot = preload("res://tools/encounter_bot.gd")
const Red = preload("res://scripts/pass_forecast_red_tiles.gd")
const ForecastPanel = preload("res://scripts/pass_forecast_focus_tooltip.gd")
const PRIOR_CLOCKS: Dictionary = {2: 301, 6: 430}

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var scene: Node = preload("res://scripts/run_scene.gd").new()
	var engine: RefCounted = scene.get("_combat_engine")
	var legacy := LegacyObserver.new()
	var witnessed: int = 0
	var passed: bool = true
	for sample: Dictionary in Cases.samples_for("prior", Audit.PROOF_SAMPLES):
		var seed_value: int = int(sample["seed"])
		if not PRIOR_CLOCKS.has(seed_value): continue
		var state: Dictionary = _find_pass(legacy, sample, int(PRIOR_CLOCKS[seed_value]))
		if state.is_empty():
			print("QA154 prior seed=%d clock=%d MISSING" % [seed_value, PRIOR_CLOCKS[seed_value]])
			passed = false
			continue
		witnessed += 1
		var agrees: bool = _check(scene, engine, legacy, state, seed_value)
		passed = passed and agrees
	scene.free()
	quit(0 if passed and witnessed == PRIOR_CLOCKS.size() else 1)

func _find_pass(engine: RefCounted, sample: Dictionary, clock: int) -> Dictionary:
	var seed_value: int = int(sample["seed"])
	var state: Dictionary = engine.create_combat(seed_value, sample["layout"], {
		"hp": Audit.PROOF_HEALTH, "max_hp": Audit.PROOF_HEALTH, "deck_cards": Bot.deck_presets()["3"],
		"equipped_equipment": Bot.Game.starting_equipped_equipment(), "relics": [],
	})
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for activation: int in range(Audit.PROOF_ACTIVATIONS):
		if engine.combat_outcome(state) != "": break
		var legal: Array[Vector2i] = engine.player_movement_targets(state)
		if not legal.is_empty() and rng.randf() < Audit.PROOF_MOVE_PROBABILITY:
			state = engine.apply_player_movement(state, legal[rng.randi_range(0, legal.size() - 1)])
		state["player_turn_time_spent"] = Audit.PROOF_SPENT_TIME
		if int(state["initiative_clock"]) == clock: return state
		state = _commit_pass(engine, state)["state"]
	return {}

func _commit_pass(engine: RefCounted, state: Dictionary) -> Dictionary:
	var moves: Array[Vector2i]
	var acolyte_hp_loss: int = 0
	for skipped: int in range(Audit.PROOF_FROZEN_SPAN_LIMIT):
		var advanced: Dictionary = Commit.advance_to_player(engine, Commit.finish_player_activation(engine, state))
		state = advanced["state"]
		for step: Dictionary in advanced["steps"]:
			if step.get("enemy_type") == "gloam_stalker" and step.get("action_type") == "veil_blink":
				moves.append(step["to"])
			if step.get("enemy_type") == "veilbound_acolyte":
				for loss: Dictionary in step.get("target_losses", []):
					if loss.get("kind") == "player": acolyte_hp_loss += int(loss.get("hp_loss", 0))
		if engine.combat_outcome(state) != "" or not bool(state.get("player_turn_restrictions", {}).get("frozen", false)): break
	return {"state": state, "stalker_blinks": moves, "acolyte_hp_loss": acolyte_hp_loss}

func _check(scene: Node, engine: RefCounted, legacy: RefCounted, before: Dictionary, seed_value: int) -> bool:
	scene.set("_combat_state", before)
	var source: Dictionary = scene.call("_build_pass_preview_source_state_for_tile", before["player"]["pos"], false)
	var phase: Dictionary = engine.preview_revealed_enemy_actions_before_player_turn_with_steps(Red.schedule(engine, source), true)
	var summary: Dictionary = scene.call("_pass_preview_summary_for_phase_result", source, phase)
	var live: Dictionary = _commit_pass(engine, before)
	var historical: Dictionary = _commit_pass(legacy, before)
	var starting_hp: int = int(before["player"]["hp"])
	var live_hp: int = int(live["state"]["player"]["hp"])
	var legacy_hp: int = int(historical["state"]["player"]["hp"])
	var forecast_hp: int = int(summary["projected_hp"])
	var shown_loss: int = int(ForecastPanel.row_losses(summary)["health"])
	var passed: bool = shown_loss == starting_hp - live_hp and forecast_hp == live_hp and live_hp != legacy_hp
	print("QA154 prior seed=%d clock=%d %s forecast=%d/%d live=%d/%d legacy=%d/%d" % [
		seed_value, before["initiative_clock"], "PASS" if passed else "FAIL", shown_loss, forecast_hp,
		starting_hp - live_hp, live_hp, starting_hp - legacy_hp, legacy_hp,
	])
	print("QA154 prior stalker_blinks live=%s legacy=%s acolyte_hp_loss live=%d legacy=%d" % [
		live["stalker_blinks"], historical["stalker_blinks"], live["acolyte_hp_loss"], historical["acolyte_hp_loss"],
	])
	return passed
