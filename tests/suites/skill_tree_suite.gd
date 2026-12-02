extends RefCounted

const Skills = preload("res://scripts/skill_tree_library.gd")
const Store = preload("res://scripts/progression_store.gd")

static func run(expect: Callable) -> void:
	var profile: Dictionary = Store.default_data()
	profile["level"] = 10
	profile["moltshards"] = 1
	for id: String in ["kindling", "slow_burn", "kindling", "kindling", "reavers_edge", "reavers_edge", "reavers_edge", "granite", "firestorm"]:
		profile = Store.learn_skill(profile, id)
	expect.call(Skills.points_spent(profile["skill_ranks"]) == 9, "Each learned rank spends one point")
	expect.call(Skills.chosen_mastery(profile["skill_ranks"]) == "firestorm", "Eligible mastery can spend the last free point")
	expect.call(Store.unspent_skill_points(profile) == 0, "No free point remains at level ten")
	var reset: Dictionary = Store.reset_skills(profile)
	expect.call(reset["skill_ranks"].is_empty() and Store.unspent_skill_points(reset) == 9, "Reset restores all earned points")
	expect.call(Store.moltshard_count(reset) == 0, "Reset charges one Moltshard")
