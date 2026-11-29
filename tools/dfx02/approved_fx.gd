extends RefCounted
## Preview approved effects in proof processes, including effects held from production.
const Data = preload("res://data/dragon_body_fx.json")

static func definition(dragon: String) -> Dictionary:
	var data: Dictionary = Data.data
	return data["dragons"].get(dragon, data.get("held_until_new_painting", {}).get(dragon, {}))

static func include_held(dragons: PackedStringArray) -> void:
	var data: Dictionary = Data.data
	var active: Dictionary = data["dragons"]
	var held: Dictionary = data.get("held_until_new_painting", {})
	for dragon: String in dragons:
		if held.has(dragon) and not active.has(dragon):
			active[dragon] = held[dragon].duplicate(true)
