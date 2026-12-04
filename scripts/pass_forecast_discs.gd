extends RefCounted
## The Pass forecast supplies repeat counts and announced footprint corrections.
## The chip's danger colour describes the announced attack.

const RedTiles = preload("res://scripts/pass_forecast_red_tiles.gd")

static func record(summary: Dictionary, revision: int) -> Dictionary:
	return {"revision": revision, "activations": summary.get("enemy_activations", {}),
		"enemy_stagger_limits": summary.get("enemy_stagger_limits", {}),
		"unknown": summary.get("unknown_repeat_keys", {}), "died_first_keys": summary.get("died_first_keys", {}),
		"relative_red_areas": summary.get("relative_red_areas", {}),
		"hero_red_contacts": summary.get("hero_red_contacts", {}),
		RedTiles.CONTACT_SOURCES: summary.get(RedTiles.CONTACT_SOURCES, {}),
		RedTiles.BATTLEFIELD_BEAT_FIRED: summary.get(RedTiles.BATTLEFIELD_BEAT_FIRED, []),
		RedTiles.BATTLEFIELD_HERO_TILE: summary.get(RedTiles.BATTLEFIELD_HERO_TILE, Vector2i(-1, -1))}

static func apply(rest: Dictionary, marks: Dictionary, revision: int, at_rest: bool) -> Dictionary:
	if not at_rest or marks.is_empty() or int(marks.get("revision", -1)) != revision: return rest
	var projection: Dictionary = RedTiles.adjust_from_summary(rest, marks)
	var result: Dictionary = projection.duplicate(false)
	var stagger_limits: Dictionary = marks.get("enemy_stagger_limits", {})
	if not stagger_limits.is_empty(): result["enemy_stagger_limits"] = stagger_limits
	add_rule_projection(result, marks)
	var shifted: Dictionary = {}
	for threat: Dictionary in projection.get("threats", []):
		if threat.has("area_forecast_anchor"):
			shifted[threat["key"]] = threat["tiles"]
	var badges: Array[Dictionary]
	for original: Dictionary in rest.get("badges", []):
		var badge: Dictionary = original.duplicate(false)
		var key: String = str(badge.get("key", ""))
		if stagger_limits.has(key) and str(badge.get("secondary_icon", "")) == "stagger":
			badge["secondary_number"] = str(mini(int(badge["secondary_number"]), int(stagger_limits[key])))
		if (marks["died_first_keys"] as Dictionary).has(key):
			badge["danger"] = false
		elif shifted.has(key):
			badge["danger"] = bool(badge.get("acting", false)) and not bool(badge.get("cancelled", false)) and (shifted[key] as Array).has(rest.get("hero_tile"))
		var count: int = int((marks["activations"] as Dictionary).get(key, 0))
		# Known counts include repeats even when their moves are not shown.
		badge["repeats"] = maxi(int(badge.get("repeats", 0)), count) if (marks["unknown"] as Dictionary).has(key) else count
		badges.append(badge)
	result["badges"] = badges
	return result

static func add_rule_projection(rest: Dictionary, marks: Dictionary) -> void:
	var beats: Array = marks.get(RedTiles.BATTLEFIELD_BEAT_FIRED, [])
	if not beats.is_empty():
		rest[RedTiles.BATTLEFIELD_BEAT_FIRED] = beats
		rest[RedTiles.BATTLEFIELD_HERO_TILE] = marks.get(RedTiles.BATTLEFIELD_HERO_TILE, Vector2i(-1, -1))

static func stale(board_rest: Dictionary, marks: Dictionary, revision: int) -> bool:
	var projection: Dictionary = apply(board_rest, marks, revision, true)
	return (projection.get("badges", []) != board_rest.get("badges", [])
		or projection.get("threats", []) != board_rest.get("threats", [])
		or projection.get("enemy_stagger_limits", {}) != board_rest.get("enemy_stagger_limits", {})
		or marks.get(RedTiles.BATTLEFIELD_BEAT_FIRED, []) != board_rest.get(RedTiles.BATTLEFIELD_BEAT_FIRED, [])
		or (board_rest.has(RedTiles.BATTLEFIELD_HERO_TILE)
			and marks.get(RedTiles.BATTLEFIELD_HERO_TILE) != board_rest[RedTiles.BATTLEFIELD_HERO_TILE]))
