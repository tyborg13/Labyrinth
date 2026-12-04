extends RefCounted
## Connector presentation stamps are optional at each save boundary.
const AREA := "area_declaring_intent_id"
const BURROW := "burrow_declaring_intent_id"
const LOB := "lob_declaring_intent_id"
const ICEFALL := "icefall_declaring_intent_id"
const ENEMY_FIELDS := [BURROW, LOB, ICEFALL]

static func enemies(value: Variant) -> Array:
	if not value is Dictionary: return []
	var entries: Variant = value.get("enemies")
	return entries if entries is Array else []

static func actions(enemy: Dictionary) -> Array:
	var intent: Variant = enemy.get("intent")
	if not intent is Dictionary: return []
	var entries: Variant = intent.get("actions")
	return entries if entries is Array else []

static func health(unit: Dictionary, missing: int = 0) -> int:
	var value: Variant = unit.get("hp")
	if value is int or (value is float and is_finite(value)): return int(value)
	return missing

static func scrub_enemy(enemy: Dictionary) -> void:
	for field: String in ENEMY_FIELDS:
		enemy.erase(field)
	for action: Variant in actions(enemy):
		if action is Dictionary: action.erase(AREA)
	var pending: Variant = enemy.get("upheaval_pending")
	if pending is Dictionary: pending.erase(AREA)

static func scrub(value: Variant, dead_only: bool = false) -> void:
	for enemy: Variant in enemies(value):
		if not enemy is Dictionary or (dead_only and health(enemy) > 0): continue
		scrub_enemy(enemy)

static func defeat_snapshot(state: Dictionary) -> Dictionary:
	var hero: Variant = state.get("player")
	if not hero is Dictionary or health(hero, 1) > 0: return state
	var entries: Array = enemies(state)
	var copies: Array
	for i: int in entries.size():
		var enemy: Variant = entries[i]
		if not enemy is Dictionary or not _has_stamp(enemy): continue
		if copies.is_empty(): copies = entries.duplicate(false)
		var copy: Dictionary = enemy.duplicate(true)
		scrub_enemy(copy)
		copies[i] = copy
	return state if copies.is_empty() else state.merged({"enemies": copies}, true)

static func _has_stamp(enemy: Dictionary) -> bool:
	for field: String in ENEMY_FIELDS:
		if enemy.has(field): return true
	for action: Variant in actions(enemy):
		if action is Dictionary and action.has(AREA): return true
	var pending: Variant = enemy.get("upheaval_pending")
	return pending is Dictionary and pending.has(AREA)
