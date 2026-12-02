extends RefCounted
class_name SkillTreeLibrary

const DemoBuild = preload("res://scripts/demo_build.gd")
const SKILLS_PATH: String = "res://data/skills.json"

static var _cache: Dictionary = {}
static var _path_members: Dictionary = {}
static var _effects: Dictionary = {}

static func _data() -> Dictionary:
	if _cache.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SKILLS_PATH))
		if not parsed is Dictionary or int(parsed.get("schema", 0)) != 2:
			push_error("Expected schema 2 skill data at %s." % SKILLS_PATH)
			return {}
		_cache = parsed
		for skill_id: String in definitions():
			var skill: Dictionary = definitions()[skill_id]
			var path: String = str(skill.get("path", ""))
			var members: Dictionary = _path_members.get(path, {})
			members[skill["kind"]] = skill_id
			_path_members[path] = members
			_effects[skill["effect"]["type"]] = skill_id
	return _cache

static func clear_cache() -> void:
	_cache.clear()
	_path_members.clear()
	_effects.clear()

static func definitions() -> Dictionary:
	return _data().get("skills", {})

static func ordered_ids() -> Array[String]:
	var result: Array[String]
	result.assign(definitions().keys())
	return result

static func visible_ids() -> Array[String]:
	return ordered_ids()

static func paths() -> Array:
	return _data().get("paths", []).duplicate(true)

static func rule(key: String) -> Variant:
	return _data()["rules"][key]

static func notice(key: String) -> String:
	return str(_data()["notices"][key])

static func definition(skill_id: String) -> Dictionary:
	return (definitions().get(skill_id, {}) as Dictionary).duplicate(true)

static func has_definition(skill_id: String) -> bool:
	return definitions().has(skill_id)

static func display_name(skill_id: String) -> String:
	return str(definitions().get(skill_id, {}).get("name", skill_id))

static func icon_key(skill_id: String) -> String:
	return str(definitions().get(skill_id, {}).get("icon", ""))

static func max_rank(skill_id: String) -> int:
	return int(definitions().get(skill_id, {}).get("max_rank", 0))

static func rank(ranks: Dictionary, skill_id: String) -> int:
	return clampi(int(ranks.get(skill_id, 0)), 0, max_rank(skill_id))

static func rank_value(skill_id: String, skill_rank: int) -> int:
	var values: Array = definitions().get(skill_id, {}).get("rank_values", [])
	return int(values[skill_rank - 1]) if skill_rank > 0 and skill_rank <= values.size() else 0

static func description(skill_id: String, skill_rank: int = 1) -> String:
	var skill: Dictionary = definitions().get(skill_id, {})
	var shown_rank: int = maxi(1, skill_rank)
	var source: String = str(skill.get("text", ""))
	if shown_rank == 1:
		source = str(skill.get("text_rank_1", source))
	return source.replace("{N}", str(rank_value(skill_id, shown_rank)))

static func effect(skill_id: String) -> Dictionary:
	return (definitions().get(skill_id, {}).get("effect", {}) as Dictionary).duplicate(true)

static func effect_value(ranks: Dictionary, effect_type: String) -> int:
	if ranks.is_empty():
		return 0
	_data()
	var skill_id: String = _effects.get(effect_type, "")
	return rank_value(skill_id, rank(ranks, skill_id))

static func points_earned(level: int) -> int:
	return maxi(0, level - 1) * int(rule("points_per_level"))

static func points_spent(ranks: Dictionary) -> int:
	var spent: int = 0
	for skill_id: String in ordered_ids():
		spent += rank(ranks, skill_id)
	return spent

static func points_free(ranks: Dictionary, level: int) -> int:
	return maxi(0, points_earned(level) - points_spent(ranks))

static func chosen_mastery(ranks: Dictionary) -> String:
	for skill_id: String in ordered_ids():
		if rank(ranks, skill_id) > 0 and definitions()[skill_id]["kind"] == "mastery":
			return skill_id
	return ""

static func is_demo_locked(skill_id: String) -> bool:
	return DemoBuild.is_demo() and bool(rule("demo_masteries_locked")) and definitions().get(skill_id, {}).get("kind") == "mastery"

static func can_learn(ranks: Dictionary, level: int, skill_id: String) -> Dictionary:
	var reason: String = _locked_reason(ranks, level, skill_id)
	return {"allowed": has_definition(skill_id) and reason.is_empty(), "reason": reason}

static func _locked_reason(ranks: Dictionary, level: int, skill_id: String) -> String:
	var skill: Dictionary = definitions().get(skill_id, {})
	if skill.is_empty():
		return ""
	var reasons: Dictionary = _data()["reasons"]
	if is_demo_locked(skill_id):
		return reasons["demo_locked"]
	if rank(ranks, skill_id) >= max_rank(skill_id):
		return reasons["learned"]
	var members: Dictionary = _path_members.get(str(skill["path"]), {})
	var dial: String = members.get("dial", "")
	var twist: String = members.get("twist", "")
	match skill["kind"]:
		"twist":
			if rank(ranks, dial) < int(rule("twist_needs_dial_ranks")):
				return str(reasons["twist_needs_dial"]).format({"dial": display_name(dial)})
		"mastery":
			if int(rule("masteries_per_build")) == 1 and not chosen_mastery(ranks).is_empty():
				return reasons["mastery_taken"]
			var missing: Array[String]
			if rank(ranks, dial) < int(rule("mastery_needs_dial_ranks")):
				missing.append(str(reasons["mastery_need_dial"]).format({"dial": display_name(dial)}))
			if bool(rule("mastery_needs_twist")) and rank(ranks, twist) == 0:
				missing.append(str(reasons["mastery_need_twist"]).format({"twist": display_name(twist)}))
			var spent: int = points_spent(ranks)
			if spent < int(rule("mastery_needs_points_spent")):
				missing.append(str(reasons["mastery_need_spent"]).format({"spent": spent}))
			if not missing.is_empty():
				return str(reasons["mastery_needs"]).format({"list": ", ".join(missing)})
	return reasons["no_points"] if points_free(ranks, level) == 0 else ""

static func learn(ranks: Dictionary, level: int, skill_id: String) -> Dictionary:
	var result: Dictionary = ranks.duplicate()
	if can_learn(ranks, level, skill_id)["allowed"]:
		result[skill_id] = rank(ranks, skill_id) + 1
	return result

static func normalized_ranks(value: Variant, level: int) -> Dictionary:
	var result: Dictionary = {}
	if not value is Dictionary or value.is_empty():
		return result
	for kind: String in ["dial", "twist", "mastery"]:
		for skill_id: String in value:
			if definitions().get(skill_id, {}).get("kind") != kind:
				continue
			for step: int in rank(value, skill_id):
				if not can_learn(result, level, skill_id)["allowed"]:
					break
				result[skill_id] = step + 1
	return result

static func analytics_ids(profile: Dictionary) -> Array[String]:
	var result: Array[String]
	if profile.has("skill_ranks"):
		var ranks: Dictionary = normalized_ranks(profile["skill_ranks"], int(profile.get("level", 1)))
		for id: String in ordered_ids():
			if ranks.has(id): result.append(id)
		return result
	# An old checkpoint can be abandoned before it is installed or migrated.
	var legacy: Variant = profile.get("skill_ids", profile.get("skills", []))
	if legacy is Array:
		for value: Variant in legacy:
			if value is String and not value.is_empty() and not result.has(value): result.append(value)
	return result

# Saved trigger receipts still need their original analytics classification.
static func legacy_event_activation(skill_id: String) -> String:
	match skill_id:
		"quick_wits", "ghost_stride", "rehearsed_escape", "makeshift_tool", "carry_the_guard", "prismatic_instinct", "encore", "confluence":
			return "manual"
		"discerning_eye", "deferred_choice", "curators_patience", "true_bearing", "layaway":
			return "contextual"
		"open_arsenal", "long_dawn", "witchlight", "open_sky":
			return "passive"
	return "automatic"
