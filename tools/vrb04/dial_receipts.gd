extends SceneTree

const Combat = preload("res://scripts/combat_engine.gd")
const Surface = preload("res://scripts/board_surface_rules.gd")
const Fixture = preload("res://tests/suites/surface_relic_suite.gd")
const CardPlay = preload("res://tests/suites/relic_u8_suite.gd")
const Dial = preload("res://scripts/surface_variety_relic_rules.gd")
const Expend = preload("res://scripts/surface_expend_rules.gd")

const HERO_TILE := Vector2i(2, 3)
const ADJACENT_TILE := Vector2i(3, 3)
const ENEMY_TILE := Vector2i(4, 3)
const FIGHTS: Dictionary = {
	"spike_mantle": {"fuel": "rubble", "tile": ADJACENT_TILE, "reason": "consume", "expend": true},
	"grounding": {"fuel": "electrified", "tile": ADJACENT_TILE, "reason": "consume", "expend": true},
	"cinder_patch": {"fuel": "fire", "tile": HERO_TILE, "reason": "clear", "expend": true},
	"dust_devil": {"fuel": "rubble", "tile": ADJACENT_TILE, "reason": "detonate", "expend": false},
	"magma_vent": {"fuel": "rubble", "tile": ENEMY_TILE, "reason": "detonate", "expend": false},
}

func _initialize() -> void:
	var engine := Combat.new()
	var hashes: Array[String]
	var failures: int
	for id: String in FIGHTS:
		var fight: Dictionary = FIGHTS[id]
		var state: Dictionary = Fixture.fixture(engine, ["black_sun_dial"])
		state["deck"]["hand"] = [id]
		Surface.place(state, fight["tile"], fight["fuel"])
		var before: int = int(state.get("surface_event_sequence", 0))
		var after: Dictionary = CardPlay.play(engine, state, id, fight["tile"])
		var events: Array[Dictionary]
		var matching_removals: int
		var pending: int = Dial.pending_dial_damage(after)
		for event: Dictionary in after.get("surface_events", []):
			if int(event["sequence"]) <= before: continue
			events.append(event)
			if event["kind"] != "surface_removed" or event["tile"] != fight["tile"]: continue
			var source: Dictionary = event["source"]
			print("DIAL removal %s reason=%s expend=%s burst=%s damage_added=%s" % [
				id, event["reason"], source.get(Expend.KEYWORD, false), source.get("burst", false), event.get("damage_added", "missing"),
			])
			if event["reason"] == fight["reason"] and bool(source.get(Expend.KEYWORD, false)) == fight["expend"] and int(event.get("damage_added", 0)) == 3:
				matching_removals += 1
		if matching_removals != 1 or pending != 3: failures += 1
		var digest: String = var_to_str(events).sha256_text()
		print("DIAL receipt %s events=%d pending=%d sha256=%s" % [id, events.size(), pending, digest])
		hashes.append(digest)
	print("DIAL digest fights=%d failures=%d sha256=%s" % [FIGHTS.size(), failures, "\n".join(hashes).sha256_text()])
	quit(0 if failures == 0 else 1)
