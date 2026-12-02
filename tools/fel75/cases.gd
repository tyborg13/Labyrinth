extends RefCounted
## Fixture recipes only. Cards, intents, gear and renders are production data.
const FIRE := "vyraketh"
const ICE := "iskaldra"
const STORM := "zekarion"
const SHADOW := "noctyrax"
const SEED := 83
const HERO := Vector2i(4, 4)
const FRONT := Vector2i(4, 5)
const REAR := Vector2i(4, 3)
const SIDE := Vector2i(5, 4)
const DRAGON := Vector2i(3, 3)
const DRAGON_HERO := Vector2i(4, 5)

static func all() -> Array[Dictionary]:
	var cases: Array[Dictionary] = [
		hero("sword-front", "sword", "iron_cleaver", "cleaver_hook", FIRE),
		hero("sword-rear", "sword", "iron_cleaver", "cleaver_hook", ICE, REAR),
		hero("heavy", "heavy", "war_maul", "crushing_blow", FIRE, SIDE),
		hero("thrust-front", "thrust", "hunting_spear", "spear_thrust", STORM),
		hero("thrust-rear", "thrust", "hunting_spear", "spear_thrust", SHADOW, REAR),
		hero("stab", "stab", "duelist_rapier", "riposte_lunge", ICE),
		hero("lash", "lash", "galewhip", "crack_the_whip", STORM, REAR, "air"),
		hero("bow-bash", "bow", "stormstring_bow,war_dancer_sash", "blade_dance", SHADOW, SIDE),
		hero("repeater-bash", "repeater", "windlass_repeater,war_dancer_sash", "blade_dance", FIRE),
		hero("fire", "sword", "phoenix_brand", "rekindle_edge", FIRE, FRONT, "fire"),
		hero("ice", "sword", "iron_cleaver", "cold_grasp", ICE, REAR, "ice"),
		hero("lightning", "sword", "iron_cleaver", "thunderclap", STORM, FRONT, "lightning"),
		hero("air", "sword", "iron_cleaver", "slipstream_cut", STORM, SIDE, "air"),
		hero("earth", "sword", "iron_cleaver", "thorn_skewer", SHADOW, FRONT, "earth"),
		hero("illusion-echo", "sword", "iron_cleaver", "cleaver_hook", SHADOW),
		enemy("crawler-rake", "crawler", "skitter_strike", "rake", SHADOW),
		enemy("dragon-rake", "iskaldra", "rime_talon", "rake", ICE, DRAGON, DRAGON_HERO),
		enemy("guardian-rake", "craghide", "crushing_rush", "rake", SHADOW),
		enemy("wing-rake", "gallows_roc", "grave_dive", "rake", SHADOW),
		enemy("harrier-streak", "harrier", "rush", "streak", SHADOW),
		enemy("lancer-streak", "frostglass_lancer", "glass_lunge", "streak", ICE),
		enemy("cantor-streak", "storm_cantor", "broken_rhythm", "streak", STORM, Vector2i(4, 2)),
		enemy("reaver-sweep", "ashen_reaver", "hooked_sweep", "sweep", FIRE),
		enemy("warden-sweep", "warden", "marching_blow", "sweep", SHADOW),
		enemy("hound-sweep", "ash_hound", "bite", "sweep", FIRE),
		enemy("gaoler-punch", "chainbound_gaoler", "cudgel_press", "streak", SHADOW),
		enemy("synthetic-arc", "lightning_wisp", "spark_dart", "arc", STORM),
		enemy("surgeon-saw", "grave_surgeon", "saw_jab", "bespoke", SHADOW),
		enemy("veilbound-fingers", "veilbound_acolyte", "closing_shade", "bespoke", SHADOW),
		enemy("vyraketh-bite", "vyraketh", "cinder_maw", "bespoke", FIRE, DRAGON, DRAGON_HERO),
		hero("crowd-sweep", "sword", "training_sword", "whirlwind_slash", FIRE),
		hero("lit-sweep", "sword", "iron_cleaver", "cleaver_hook", ICE),
		hero("deep-umbra-sweep", "sword", "iron_cleaver", "cleaver_hook", SHADOW, REAR),
		hero("reduced-sweep", "sword", "iron_cleaver", "cleaver_hook", STORM),
	]
	for recipe: Dictionary in cases:
		match recipe["id"]:
			"illusion-echo":
				recipe["echo"] = Vector2i(3, 5)
			"cantor-streak":
				recipe["extra"] = [{"type": "warden", "tile": Vector2i(5, 3)}]
				recipe["occluder"] = "enemy_2"
			"crowd-sweep":
				recipe["extra"] = [{"type": "harrier", "tile": Vector2i(5, 5)},
					{"type": "chainbound_gaoler", "tile": Vector2i(3, 5)}]
			"lit-sweep":
				recipe["illuminate"] = "beacon"
			"deep-umbra-sweep":
				recipe["umbra"] = "deep"
			"reduced-sweep":
				recipe["reduced"] = true
		if recipe["id"] in ["crowd-sweep", "lit-sweep", "deep-umbra-sweep", "reduced-sweep"]:
			recipe["group"] = "crowd-floors"
	return cases

static func hero(id: String, motion: String, gear: String, card: String, biome: String,
		tile: Vector2i = FRONT, element: String = "none") -> Dictionary:
	return {"id": id, "group": "hero", "motion": motion, "gear": gear, "card": card,
		"biome": biome, "element": element, "hero": HERO, "enemy": "warden", "tile": tile}

static func enemy(id: String, type: String, intent: String, kind: String, biome: String,
		tile: Vector2i = REAR, hero_tile: Vector2i = HERO) -> Dictionary:
	return {"id": id, "group": "bespoke" if kind == "bespoke" else "enemies", "enemy": type,
		"intent": intent, "kind": kind, "biome": biome, "hero": hero_tile, "tile": tile}
