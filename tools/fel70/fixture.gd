extends RefCounted

const Run = preload("res://scripts/run_engine.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Commit = preload("res://scripts/battlefield_rules/committed.gd")
const Store = preload("res://scripts/progression_store.gd")
const Events = preload("res://scripts/event_rules.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")

const SEED := 1
const SIZE := Vector2i(1920, 1080)
const UI_SCALE := 1.0
const CRAGHIDE := Vector2i(-2, 1)
const THAROKH := Vector2i(4, 0)
const ROUTE := [
	Vector2i(1, 1), Vector2i(2, 2), CRAGHIDE, Vector2i(-1, -2), Vector2i(1, -2),
	Vector2i(3, 0), Vector2i(0, 3), Vector2i(-3, 0), Vector2i(-2, -3), THAROKH,
]
const MAX_PROOF_TURNS := 8

static func profile() -> Dictionary:
	return Tutorial.complete_tutorial(Store.default_data())

static func encounter(destination: Vector2i) -> Dictionary:
	var engine := Run.new()
	var run: Dictionary = engine.create_new_run(SEED, profile())
	for room: Vector2i in ROUTE:
		run["player_hp"] = run["player_max_hp"]
		run = engine.move_to_pre_battle(run, room)
		if run.get("current_room") != room: return {}
		if run.get("mode") == Run.MODE_PRE_BATTLE: run = engine.begin_pre_battle_combat(run)
		if room == destination: return run
		# Fast-forward the connecting rooms. Their generated encounter picks and
		# normal run transitions still determine the route and its checkpoints.
		if run.get("mode") == "combat":
			run["combat_state"]["objective"] = {}
			for enemy: Dictionary in run["combat_state"]["enemies"]: enemy["hp"] = 0
			run = engine.finish_combat(run, run["combat_state"])
		if run.get("mode") == "event":
			var choice: String = Events.first_available_choice_id(run)
			run = engine.resolve_map_event(engine.resolve_map_event(run, choice), "continue")
		match str(run.get("mode")):
			"reward": run = engine.skip_reward_for_heal(run)
			"campfire": run = engine.leave_campfire(run, engine.campfire_linger_heal(run))
			"treasure": run = engine.claim_relic(run, str(run["pending_relics"][0]))
		if run.get("mode") != "room":
			printerr("FEL70 fixture: route stopped at ", room, " in ", run.get("mode"))
			return {}
	return {}

static func owned_outcrops(state: Dictionary, enemy_type: String) -> Array[Dictionary]:
	var result: Array[Dictionary]
	var owners: Dictionary = {}
	for enemy: Dictionary in state.get("enemies", []):
		if enemy.get("type") == enemy_type: owners[enemy["id"]] = true
	for terrain: Dictionary in state.get("terrain", []):
		if terrain.get("kind") == "crag_outcrop" and terrain.get("owner_kind") == "enemy" and owners.has(terrain.get("owner_id")):
			result.append(terrain)
	return result

static func next_turn(engine: RefCounted, state: Dictionary) -> Dictionary:
	var scheduled: Dictionary = Commit.finish_player_activation(engine, state)
	return Commit.advance_to_player(engine, scheduled)["state"]

static func raised_encounter(destination: Vector2i, enemy_type: String, minimum: int) -> Dictionary:
	var run: Dictionary = encounter(destination)
	var state: Dictionary = run.get("combat_state", {})
	var engine := Combat.new()
	for _turn: int in MAX_PROOF_TURNS:
		if state.is_empty() or int(state["player"]["hp"]) <= 0: break
		if owned_outcrops(state, enemy_type).size() >= minimum:
			return Run.new().set_combat_state(run, state)
		state = next_turn(engine, state)
	return {}

# Release hands its body rect to the painter. The branch hands it the frame.
static func frame_for_draw_entry(board: Control, rect: Rect2) -> Rect2:
	if board.has_method("_terrain_health_bar_frame"): return rect
	var size: Vector2 = board.TERRAIN_HEALTH_BAR_SIZE
	var offset := Vector2(size.x * 0.5, board.TERRAIN_HEALTH_BAR_TOP_OFFSET)
	return Rect2(Vector2(rect.get_center().x, rect.position.y) - offset, size)
