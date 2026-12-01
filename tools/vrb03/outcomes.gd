extends SceneTree
## Reproduce the review's deterministic 256-case player transaction digest.
const Combat = preload("res://scripts/combat_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const Fixture = preload("res://tests/suites/relic_u8_suite.gd")
const CASE_COUNT := 256
const FIRST_SEED := 10000
const LEDGER_INTERVAL := 3
const TOOL_INTERVAL := 5
const CARDS: Array = [
	"throwing_net", "crimson_draught", "bone_ward_charm", "skate",
	"cinder_dance", "brace", "patch_up", "whetstone",
]
const LOG_KEYS: Array = ["log", "last_steps", "animation_steps", "last_action_steps"]

func _initialize() -> void:
	var engine := Combat.new()
	var outcomes: Array[String]
	var full_states: Array[String]
	var receipts: Array[String]
	for case_index: int in range(CASE_COUNT):
		var card: String = CARDS[case_index % CARDS.size()]
		if Data.card_def(card).is_empty(): card = "brace"
		var relics: Array = ["quartermasters_ledger"] if case_index % LEDGER_INTERVAL == 0 else []
		var state: Dictionary = Fixture.state(engine, relics, [card])
		state["rng_state"] = FIRST_SEED + case_index
		if case_index % TOOL_INTERVAL == 0:
			state["skill_ids"] = ["makeshift_tool"]
			state = engine.arm_makeshift_tool(state)
		var target: Vector2i = Fixture.TARGET if card == "throwing_net" else Fixture.NONE
		var outcome: Dictionary = Fixture.play(engine, state, card, target)
		var log_rows: Array = []
		for key: String in LOG_KEYS:
			if outcome.has(key): log_rows.append([key, outcome[key]])
		receipts.append(var_to_str(log_rows).sha256_text())
		full_states.append(var_to_str(outcome).sha256_text())
		for row: Array in log_rows:
			outcome.erase(row[0])
		outcomes.append(var_to_str(outcome).sha256_text())
	print("AB digest cases=", CASE_COUNT, " outcomes=", "\n".join(outcomes).sha256_text(),
		" log_steps=", "\n".join(receipts).sha256_text(), " full=", "\n".join(full_states).sha256_text())
	quit()
