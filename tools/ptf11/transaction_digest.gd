extends SceneTree
# Reproduce the ptf-10 review snapshot and serialization.
const Rules = preload("res://scripts/event_rules.gd")
const Data = preload("res://scripts/game_data.gd")
const Run = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const Fixtures = preload("res://tests/suites/event_view_suite.gd")
const EXPECTED_CASES: int = 256

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_compare_transactions.call_deferred()

func _compare_transactions() -> void:
	var engine := Run.new()
	var template: Dictionary = engine.create_new_run(Fixtures.FIXTURE_SEED, Store.default_data())
	var all_ids: Array = Data.events().keys()
	all_ids.sort()
	var snapshot: Array
	var count: int = 0
	var blocked: int = 0
	var drift: int = 0
	for id: String in all_ids:
		for rich: bool in [false, true]:
			var state: Dictionary = Fixtures.fixture(id, rich, template)
			for choice: Dictionary in Data.event_def(id)["choices"]:
				var choice_id: String = choice["id"]
				var seed_a: RandomNumberGenerator = Rules.rng_for(state, "choice|" + choice_id)
				var seed_b: RandomNumberGenerator = Rules.rng_for(state, "choice|" + choice_id)
				var before: Dictionary = state.duplicate(true)
				var transaction_a: Dictionary = Rules.apply_effects(state, choice["effects"], seed_a, engine)
				var commit_a: Dictionary = engine.resolve_map_event(state, choice_id)
				var enabled: bool = Rules.choice_available(state, id, choice_id)
				Rules.preview_lines(state, id, choice_id)
				var lines: Array[Dictionary] = Rules.preview_lines(state, id, choice_id)
				var transaction_b: Dictionary = Rules.apply_effects(state, choice["effects"], seed_b, engine)
				var commit_b: Dictionary = engine.resolve_map_event(state, choice_id)
				var receipt_a: Dictionary = commit_a.get("event_state", {})
				var receipt_b: Dictionary = commit_b.get("event_state", {})
				if before != state or seed_a.state != seed_b.state or transaction_a != transaction_b or receipt_a != receipt_b or lines.size() != choice["effects"].size(): drift += 1
				if not enabled: blocked += 1
				snapshot.append([id, rich, choice_id, enabled, str(seed_a.state), transaction_a["effect_outcomes"], receipt_a])
				count += 1
	print("REVIEW TRANSACTIONS cases=%d blocked=%d drift=%d sha256=%s" % [count, blocked, drift, JSON.stringify(snapshot, "", true).sha256_text()])
	quit(0 if count == EXPECTED_CASES and drift == 0 else 1)
