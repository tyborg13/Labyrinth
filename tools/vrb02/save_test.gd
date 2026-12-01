extends SceneTree

const Book = preload("res://scripts/grimoire_library.gd")
const Store = preload("res://scripts/progression_store.gd")
const Typed = preload("res://scripts/typed_arrays.gd")
const PROFILE := "user://vrb02_discovery_save_test.json"

func _initialize() -> void:
	Store.set_storage_path(PROFILE)
	var old: Array[String] = Typed.strings(Book.RETIRED_DISCOVERY_IDS)
	old.append_array(["keyword:consume", "keyword:raise_terrain", "keyword:lightning_strikes",
		"keyword:health_cost", "keyword:guard_ally", "keyword:heal_ally", "keyword:retreat",
		"keyword:illusion_swap", "keyword:terrain_burst", "keyword:detonate_cinders",
		"keyword:gale_force", "keyword:truesight", "enemy:future_discovery"])
	var profile: Dictionary = Store.default_data()
	profile[Store.GRIMOIRE_UNLOCKED_KEY] = old
	profile[Store.GRIMOIRE_UNREAD_KEY] = old.duplicate()
	var saved: bool = Store.save_data(profile)
	var loaded: Dictionary = Store.load_data()
	var expected: Array[String] = Typed.strings(["keyword:item", "combat:outcrops", "keyword:marked", "keyword:health",
		"keyword:block", "keyword:heal", "keyword:move", "combat:swap", "keyword:burst", "keyword:push", "keyword:vision"])
	expected.sort()
	var valid: bool = saved
	for key: String in [Store.GRIMOIRE_UNLOCKED_KEY, Store.GRIMOIRE_UNREAD_KEY]:
		var discoveries: Array[String] = Book.normalize_entry_ids(loaded.get(key, []))
		discoveries.sort()
		valid = valid and discoveries == expected
	Book.retain_unknown_profile_ids(loaded, loaded.duplicate(true))
	for id: String in Book.RETIRED_DISCOVERY_IDS:
		valid = valid and not loaded[Store.GRIMOIRE_UNLOCKED_KEY].has(id)
	valid = valid and loaded[Store.GRIMOIRE_UNLOCKED_KEY].has("enemy:future_discovery")
	valid = valid and Book.entry_def("keyword:consume").get("id") == "keyword:item"
	valid = valid and Book.entry_def("keyword:cleanse").is_empty()
	print("VRB02 SAVE %s: old discoveries redirect or disappear" % ("PASS" if valid else "FAIL"))
	quit(0 if valid else 1)
