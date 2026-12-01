extends RefCounted

const Run = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const HandInstances = preload("res://scripts/combat_hand_instances.gd")

# Deterministic first ordinary combat. Keep the actual layout and deck from RunEngine.
const SEED: int = 90211
const FIRST_FIGHT := Vector2i(1, -1)
const CARDS: Array[String] = Array(["shadow_step", "patch_up", "bloody_lunge"], TYPE_STRING, "", null)
const INVALID_TILE := Vector2i(-1, -1)

static func first_fight(engine: Run) -> Dictionary:
	var run: Dictionary = engine.create_new_run(SEED, Store.default_data())
	return engine.move_to_room(run, FIRST_FIGHT)

static func deal_review_hand(battle: Dictionary) -> bool:
	var deck: Dictionary = battle["deck"]
	var hand: Array = deck["hand"]
	var draw: Array = deck["draw"]
	if hand.size() < CARDS.size(): return false
	for index: int in range(CARDS.size()):
		var id: String = CARDS[index]
		var previous: String = hand[index]
		var other: int = hand.find(id)
		if other >= 0:
			hand[other] = previous
		else:
			other = draw.find(id)
			if other < 0: return false
			draw[other] = previous
		hand[index] = id
	HandInstances.replace_all(deck, hand)
	return true
