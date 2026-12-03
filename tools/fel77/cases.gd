extends RefCounted
## Debug fixtures built from production card, enemy, terrain and battlefield data.
const SEED := 83
const FIRE := "vyraketh"
const ICE := "iskaldra"
const STORM := "zekarion"
const SHADOW := "noctyrax"
const HERO := Vector2i(4, 4)
const NEAR := Vector2i(4, 5)
const FAR := Vector2i(4, 6)
const END := Vector2i(4, 7)
const PROP := END
const VORTEX_CENTER := Vector2i(5, 5)
const VORTEX_SIDE := Vector2i(7, 5)
const VORTEX_SIDE_END := Vector2i(6, 5)
const VORTEX_DIAGONAL := Vector2i(6, 6)
const VORTEX_WAKE_WAYPOINT := Vector2i(5, 8)
const LETHAL_WITNESS_HP := 4
const LETHAL_WITNESS_STANDBY := Vector2i(6, 4)
const WALK_AIR_ENEMY := Vector2i(3, 4)
const WALK_AIR_HERO := Vector2i(5, 4)
const WALK_AIR_END := Vector2i(6, 4)
const YOKE_WALL := Vector2i(4, 8)
const KEG_CHAIN_SECOND := Vector2i(5, 7)
const KEG_CHAIN_CRATE := Vector2i(6, 7)
const KEG_CHAIN_BYSTANDER := Vector2i(5, 8)
const KEG_CHAIN_CONTACT_HP := 2
const RETALIATE_ATTACKER_TIME := 1
const CROWDED_STANDBY := [Vector2i(2, 4), Vector2i(2, 5), Vector2i(2, 6), Vector2i(3, 7), Vector2i(5, 4), Vector2i(5, 6), Vector2i(5, 7), Vector2i(6, 5)]

static func all() -> Array[Dictionary]:
	var rows: Array[Dictionary] = [
		card("push-1-open", "slipstream_cut", FIRE, "push", 1, FAR),
		card("push-2-open", "updraft", ICE, "push", 2, END),
		card("push-wall", "updraft", STORM, "push", 2, FAR, "wall"),
		card("lethal-wall", "updraft", STORM, "push", 2, FAR, "wall"),
		card("push-unit", "updraft", SHADOW, "push", 2, FAR, "enemy"),
		card("push-crate", "updraft", FIRE, "push", 2, FAR, "wooden_crate"),
		card("push-keg", "updraft", ICE, "push", 2, FAR, "powder_keg"),
		card("pull-hero", "vacuum_line", STORM, "pull", 3, NEAR, "source", END),
		card("swap", "changing_winds", SHADOW, "swap", 2, HERO, "exchange", FAR),
		card("push-fire", "slipstream_cut", FIRE, "push", 1, FAR),
		card("push-ice", "slipstream_cut", ICE, "push", 1, FAR),
		card("push-trap", "slipstream_cut", STORM, "push", 1, FAR),
		card("chain-yoke", "updraft", SHADOW, "push", 2, FAR, "enemy"),
		card("chain-keg", "updraft", FIRE, "push", 2, NEAR, "powder_keg"),
		{"id": "air-trap", "group": "board", "source": "trap", "source_id": "air",
			"kind": "push", "amount": 1, "stop": "distance", "biome": STORM,
			"enemy": "warden", "hero": HERO, "tile": Vector2i(5, 5), "end": Vector2i(6, 5),
			"trap": "air", "trap_tile": NEAR, "walk": NEAR},
		{"id": "gust", "group": "board", "source": "board", "source_id": "snare_air",
			"kind": "push", "amount": 1, "stop": "distance", "biome": SHADOW,
			"enemy": "warden", "hero": HERO, "tile": NEAR, "end": FAR, "headwind": true, "witness_expose": true},
		card("vortex", "vortex", ICE, "area pull", 2, Vector2i(5, 6), "source", Vector2i(5, 7)),
		card("vortex-blocker", "vortex", ICE, "area pull", 2, Vector2i(5, 6), "source", VORTEX_DIAGONAL),
		card("vortex-wake", "vortex", ICE, "area pull", 2, Vector2i(5, 6), "source", VORTEX_DIAGONAL),
		enemy("enemy-pull", "chainbound_gaoler", "chain_reel", STORM, NEAR, END, FAR, "source"),
		enemy("dragon-pull", "vaeloryx", "skyhook", SHADOW, Vector2i(3, 3), END, NEAR),
		card("large-2x2", "updraft", ICE, "push", 2, FAR, "wall"),
		card("reduced-wall", "updraft", STORM, "push", 2, FAR, "wall"),
		card("eye-of-storm-open", "eye_of_the_storm", FIRE, "push", 2, END),
		enemy("enemy-walk-air-trap", "warden", "marching_blow", FIRE, WALK_AIR_ENEMY, WALK_AIR_HERO, WALK_AIR_END),
		card("yoke-blocked-3", "updraft", SHADOW, "push", 2, NEAR, "enemy"),
		card("keg-chain-crate", "updraft", ICE, "push", 2, FAR, "powder_keg"),
		card("millstone-wall", "updraft", STORM, "push", 2, FAR, "wall"),
		card("crowded-push", "updraft", STORM, "push", 2, FAR, "wall"),
	]
	for row: Dictionary in rows:
		match row["id"]:
			"push-unit":
				row["extra_tile"] = PROP
			"push-wall", "lethal-wall":
				row["wall"] = PROP
				if row["id"] == "lethal-wall":
					row["lethal"] = true
					row["extra_tile"] = LETHAL_WITNESS_STANDBY
			"push-crate", "push-keg":
				row["prop"] = PROP
			"push-fire", "push-ice":
				row["surface"] = str(row["id"]).trim_prefix("push-")
			"push-trap":
				row["trap"] = "fire"
				row["trap_tile"] = FAR
			"chain-yoke":
				row["extra_tile"] = PROP
				row["group"] = "chains"
				row["relic"] = "battering_yoke"
				row["second_end"] = Vector2i(4, 8)
			"chain-keg":
				row["group"] = "chains"
				row["prop"] = FAR
				row["chain_burst"] = true
			"vortex", "vortex-blocker", "vortex-wake":
				row["group"] = "board"
				row["aim"] = VORTEX_CENTER
				if row["id"] == "vortex":
					row["extra_tile"] = VORTEX_SIDE
					row["second_end"] = VORTEX_SIDE_END
					row["wave"] = "parallel"
				else:
					row["extra_tile"] = END + Vector2i.RIGHT
					row["second_end"] = row["extra_tile"]
					row["wave"] = "blocker"
					if row["id"] == "vortex-wake":
						row["wave"] = "wake"
						row["trap"] = "air"
						row["trap_tile"] = row["end"]
						row["waypoint"] = VORTEX_WAKE_WAYPOINT
			"large-2x2":
				row["group"] = "large"
				row["enemy"] = "iskaldra"
				row["wall"] = Vector2i(4, 8)
			"reduced-wall":
				row["wall"] = PROP
				row["group"] = "reduced-motion"
				row["reduced"] = true
			"eye-of-storm-open":
				row["source"] = "retaliate"
				row["intent"] = "marching_blow"
				row["pass_after_card"] = true
			"enemy-walk-air-trap":
				row["source"] = "trap"
				row["source_id"] = "air"
				row["kind"] = "push"
				row["amount"] = 1
				row["trap"] = "air"
				row["trap_tile"] = HERO
			"yoke-blocked-3":
				row["group"] = "chains"
				row["extras"] = [FAR, END]
				row["wall"] = YOKE_WALL
				row["relic"] = "battering_yoke"
			"keg-chain-crate":
				row["group"] = "chains"
				row["extra_tile"] = KEG_CHAIN_BYSTANDER
				row["props"] = {END: "powder_keg", KEG_CHAIN_SECOND: "powder_keg", KEG_CHAIN_CRATE: "wooden_crate"}
				row["prop"] = END
				row["chain_burst"] = true
			"millstone-wall", "crowded-push":
				row["wall"] = PROP
				if row["id"] == "millstone-wall": row["relic"] = "millstone_fob"
				else: row["extras"] = CROWDED_STANDBY
	return rows

static func card(id: String, card_id: String, biome: String, kind: String, amount: int,
		end: Vector2i, stop: String = "distance", tile: Vector2i = NEAR) -> Dictionary:
	return {"id": id, "group": "hero-cards", "source": "card", "source_id": card_id,
		"card": card_id, "biome": biome, "kind": kind, "amount": amount, "stop": stop,
		"hero": HERO, "enemy": "warden", "tile": tile, "end": end}

static func enemy(id: String, type: String, intent: String, biome: String,
		tile: Vector2i, hero: Vector2i, end: Vector2i, stop: String = "distance") -> Dictionary:
	return {"id": id, "group": "enemies", "source": "enemy move", "source_id": intent,
		"enemy": type, "intent": intent, "biome": biome, "kind": "pull",
		"amount": 2, "stop": stop, "tile": tile, "hero": hero, "end": end,
		"mover": "player"}
