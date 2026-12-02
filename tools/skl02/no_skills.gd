extends SceneTree

const Combat = preload("res://scripts/combat_engine.gd")
const Fixture = preload("res://tools/skl02/fixture.gd")

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var engine := Combat.new()
	var state: Dictionary = Fixture.fire(engine, {})
	state = engine.apply_player_action(state, Fixture.burst(), Fixture.TARGET)
	state = engine.apply_player_action(state, Fixture.push(), Fixture.BLOCKER)
	state = engine.apply_player_action(state, {"type": "blink", "range": 3}, Fixture.HERO + Vector2i.UP)
	if not _finish(engine, state, "standard"):
		quit(1)
		return
	var terrain_fight: Dictionary = Fixture.board(engine, {})
	var tile: Vector2i = Fixture.TARGET + Vector2i.UP
	terrain_fight = engine.apply_player_action(terrain_fight, {"type": "outcrop", "range": 4, "health": 2}, tile)
	terrain_fight = engine.apply_player_action(terrain_fight, {"type": "burst_terrain", "range": 4, "damage": 0}, tile)
	if terrain_fight["terrain"].size() != 1 or int(terrain_fight["terrain"][0]["hp"]) > 0:
		push_error("Unskilled terrain fixture must raise and destroy its Outcrop.")
		quit(1)
		return
	if not _finish(engine, terrain_fight, "outcrop"):
		quit(1)
		return
	_directed_differences(engine)
	quit()

func _finish(engine: RefCounted, state: Dictionary, label: String) -> bool:
	state = engine.advance_to_next_player_turn_with_steps(engine.prepare_player_activation_end(state))["state"]
	for enemy: Dictionary in state["enemies"].duplicate(true):
		if int(enemy.get("hp", 0)) > 0:
			state = engine.apply_player_action(state, {"type": "aoe", "range": 12, "damage": 40, "pattern": [[0, 0]], "_card_id": "chain_bolt"}, enemy["pos"])
	if engine.combat_outcome(state) != "victory":
		push_error("Unskilled baseline fixture did not reach victory.")
		return false
	var digest: String = Marshalls.raw_to_base64(var_to_bytes(state)).sha256_text()
	print("SKL02 NO SKILLS %s %s outcome=%s turn=%d surface_events=%d" % [label, digest, engine.combat_outcome(state), state["turn"], state.get("surface_events", []).size()])
	return true

func _directed_differences(engine: RefCounted) -> void:
	var erupt: Dictionary = Fixture.board(engine)
	var landing: Vector2i = Fixture.TARGET + Vector2i.UP
	erupt["enemies"][0]["type"] = "burrow_grub"
	erupt["enemies"][0]["burrowed"] = true
	erupt["enemies"][0]["erupt_tile"] = landing
	Fixture.place(erupt, landing, "ice")
	erupt = engine._resolve_enemy_action(erupt, 0, {"type": "erupt", "damage": 0, "push": 0})
	_report_directed("erupt_ice", erupt)

	var trap: Dictionary = Fixture.board(engine)
	trap["enemies"][0]["hp"] = 1
	trap["grid"][Fixture.BLOCKER.y][Fixture.BLOCKER.x] = "wall"
	trap["traps"] = [{"type": "trap", "pos": Fixture.TARGET + Vector2i.LEFT, "element": "air", "damage": 1, "armed": true}]
	trap["damage_context"] = {"actor_kind": "player", "actor_id": -1, "source_kind": "direct_attack", "player_card": true}
	_report_directed("air_trap_wake", engine._trigger_trap_at_index(trap, 0))
	_report_directed("enemy_air_trap_wake", Fixture.enemy_air_trap(engine))

func _report_directed(label: String, state: Dictionary) -> void:
	# Record the full state so the base comparison can enumerate every delta.
	print("SKL02 DIRECTED %s %s" % [label, JSON.stringify(state)])
