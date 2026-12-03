extends RefCounted
## Only inspection fixtures and measurement settings live here.
const FPS := 60
const SIZE := Vector2i(1920, 1080)
const REPEATS := 3
const SEED := 83
const HERO := Vector2i(4, 4)
const ADJACENT := Vector2i(4, 5)
const DISTANT := Vector2i(4, 6)
const WALK_FIRST := Vector2i(5, 4)
const WALK_LAST := Vector2i(7, 4)
const LANE := [Vector2i(4, 5), Vector2i(4, 6), Vector2i(5, 4), Vector2i(6, 4), Vector2i(7, 4)]
const LIGHT_BACKLINE := [Vector2i(6, 7)]
const CROWDED_BACKLINE := [Vector2i(6, 7), Vector2i(2, 5), Vector2i(6, 2), Vector2i(2, 2)]
const TERRAIN := Vector2i(5, 6)
const TRAP := Vector2i(3, 5)
const ENEMY := "warden"
const MOVEMENT_RELIC := "pilgrim_boots"
const SHOT_WEAPON := "windlass_repeater"
const DRAW_PILE := "brace,quick_stab,updraft,slipstream_cut,guarded_step"
const FILLERS := "brace,pale_spark,patch_up"
const HEAL_START_HP := 18
const ILLEGAL_FOLLOW_TARGET_HP := 1
const PASS_SPENT_TIME := 14
const PARK := Vector2(24, 600)
const READY_MS := 60000
const CLOSE_MS := 15000
const SETTLE_FRAMES := 18
const LEAD := 8
const FOLLOWUP := 8
const FRAME_LIMIT := 900
const BOARDS := [
	{"id": "light", "biome": "vyraketh", "count": 2},
	{"id": "crowded", "biome": "iskaldra", "count": 5},
]

static func all() -> Array[Dictionary]:
	var rows: Array[Dictionary] = [
		{"id": "hover-card", "group": "hand", "action": "hover", "card": "quick_stab", "route": "mouse"},
		{"id": "select-click", "group": "hand", "action": "select", "card": "quick_stab", "route": "mouse"},
		{"id": "select-number", "group": "hand", "action": "select", "card": "quick_stab", "route": "keyboard"},
	]
	for delivery: Dictionary in [
		{"id": "melee", "card": "quick_stab", "tile": ADJACENT},
		{"id": "shot", "card": "pinning_quarrel", "tile": DISTANT, "weapon": SHOT_WEAPON},
		{"id": "projectile", "card": "frostbolt", "tile": DISTANT},
		{"id": "area", "card": "cinder_bloom", "tile": DISTANT},
	]:
		for action: String in ["aim", "hit"]:
			var row: Dictionary = delivery.duplicate()
			row.merge({"id": "%s-%s" % ["confirm" if action == "hit" else action, delivery["id"]],
				"delivery": delivery["id"], "group": "attacks", "action": action, "route": "mouse"}, true)
			rows.append(row)
	rows.append_array([
		{"id": "confirm-block", "group": "self-cards", "action": "block", "card": "brace", "route": "self-tile"},
		{"id": "confirm-block-number", "group": "self-cards", "action": "block", "card": "brace", "route": "keyboard"},
		{"id": "confirm-draw", "group": "self-cards", "action": "draw", "card": "reprise", "route": "self-tile"},
		{"id": "confirm-draw-number", "group": "self-cards", "action": "draw", "card": "reprise", "route": "keyboard"},
		{"id": "play-targetless", "group": "self-cards", "action": "heal", "card": "patch_up", "route": "second-card-click"},
		{"id": "play-targetless-number", "group": "self-cards", "action": "heal", "card": "patch_up", "route": "keyboard"},
		{"id": "move-1", "group": "movement", "action": "move", "tile": WALK_FIRST, "route": "mouse"},
		{"id": "move-3", "group": "movement", "action": "move", "tile": WALK_LAST, "route": "mouse"},
		{"id": "pass-click", "group": "pass", "action": "pass", "route": "mouse"},
		{"id": "pass-p", "group": "pass", "action": "pass", "route": "keyboard"},
	])
	for menu: String in ["grimoire", "character"]:
		rows.append({"id": menu + "-open", "group": "menus", "action": "open", "menu": menu, "route": "mouse"})
		for route: String in ["mouse", "keyboard"]:
			rows.append({"id": menu + "-close-" + route, "group": "menus", "action": "close", "menu": menu, "route": route})
	rows.append_array([
		{"id": "cancel-right", "group": "cancel", "action": "cancel", "card": "quick_stab", "route": "mouse"},
		{"id": "cancel-escape", "group": "cancel", "action": "cancel", "card": "quick_stab", "route": "keyboard"},
	])
	for follow: String in ["hover", "board-hover", "select-click", "select-key", "aim", "cancel", "confirm", "target-confirm", "move",
		"pass-click", "pass-key", "cancelled", "illegal", "latest", "grimoire", "character"]:
		rows.append({
			"id": "follow-" + follow, "group": "follow", "action": "hit", "delivery": "melee",
			"card": "quick_stab", "tile": ADJACENT, "route": "mouse", "follow": follow,
			"menu": follow if follow in ["grimoire", "character"] else "",
		})
	rows.append({"id": "reduced-block", "group": "reduced", "action": "block", "card": "brace",
		"route": "keyboard", "reduced_motion": true})
	return rows

static func primary(recipe: Dictionary) -> Vector2i:
	return recipe["tile"] if recipe["action"] in ["hit", "aim"] else ADJACENT

static func batch_for(recipe: Dictionary) -> String:
	match recipe["group"]:
		"attacks": return recipe["action"]
		"menus": return recipe["menu"]
		"follow":
			if recipe["follow"] in ["grimoire", "character"]: return "follow-menus"
			if recipe["follow"] in ["hover", "board-hover", "select-click", "select-key", "aim", "cancel"]: return "follow-preview"
			return "follow-commits"
		"self-cards": return "self-keys" if recipe["route"] == "keyboard" else recipe["group"]
	return recipe["group"]
