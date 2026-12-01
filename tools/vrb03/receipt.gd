extends SceneTree
## Same fixture and raw serialization as the vrb-02 review.
const Combat = preload("res://scripts/combat_engine.gd")
const Fixture = preload("res://tests/suites/enemy_surface_acceptance_suite.gd")
const HERO_TILE := Vector2i(5, 3)

func _initialize() -> void:
	var engine := Combat.new()
	var state: Dictionary = Fixture._state(engine, "vaeloryx")
	state["player"]["pos"] = HERO_TILE
	state["enemies"][0]["intent"] = Fixture._intent(engine, "vaeloryx", "eye_of_storm")
	var result: Dictionary = engine.resolve_enemy_turn_with_steps(state, 0)
	var raw: String = var_to_str(result["steps"])
	print("EDGE EYE receipt=", raw.sha256_text(), " rule_help=", raw.contains("rule_help"),
		" known_summary=", raw.contains("known_summary"), " steps=", result["steps"].size(),
		" rng=", result["state"]["rng_state"], " hero_hp=", result["state"]["player"]["hp"])
	quit()
