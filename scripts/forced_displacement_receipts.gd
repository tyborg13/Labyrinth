extends "res://scripts/hero_facing_combat.gd"

## Transient renderer receipts. The normal resolver still owns each operation,
## and its state, journals and damage return values pass through untouched.
const POOLS := ["hp", "block", "stoneskin"]
const KEG := "powder_keg_burst"
const Surface = preload("res://scripts/board_surface_rules.gd")
var _capturing_force: bool
var _collision_depth: int
var _collision_losses: Dictionary
var _collisions: Dictionary
var _kegs: Dictionary
var _trap_displacements: Dictionary

func begin_force_receipts() -> void:
	_capturing_force = true
	_collisions.clear()
	_kegs.clear()
	_trap_displacements.clear()

func end_force_receipts() -> void:
	_capturing_force = false

func presentation_losses(event: Dictionary) -> Dictionary:
	if event.get("kind") == KEG: return _kegs.get(event.get("terrain_id", ""), {})
	var receipt: Dictionary = _collisions.get(int(event.get("sequence", 0)), {})
	return receipt.get("losses", {}) if receipt.get("event") == event else {}

func _trigger_trap_at_index(state: Dictionary, trap_index: int) -> Dictionary:
	var traps: Array = state.get("traps", [])
	if not _capturing_force or trap_index < 0 or trap_index >= traps.size() or traps[trap_index].get("element") != "air":
		return super._trigger_trap_at_index(state, trap_index)
	var tile: Vector2i = traps[trap_index]["pos"]
	var before: Array[Dictionary] = _surface_actor_records(state).duplicate(true)
	var sequence: int = int(state.get("surface_event_sequence", 0))
	var result: Dictionary = super._trigger_trap_at_index(state, trap_index)
	var displacements: Dictionary
	for actor: Dictionary in before:
		var key: String = _surface_actor_key(actor["kind"], actor["id"])
		var landed: Dictionary = _surface_actor(result, actor["kind"], actor["id"])
		if landed.has("pos") and landed["pos"] != actor["unit"].get("pos"):
			displacements[key] = landed["pos"]
	for event: Dictionary in result.get("surface_events", []):
		if int(event.get("sequence", 0)) > sequence and event.get("kind") == "trap_triggered" and event.get("tile") == tile:
			_trap_displacements[event["sequence"]] = {"event": event, "positions": displacements}
			break
	return result

func apply_trap_displacements(state: Dictionary, events: Array) -> void:
	for event: Dictionary in events:
		if event.get("kind") != "trap_triggered": continue
		var receipt: Dictionary = _trap_displacements.get(event.get("sequence"), {})
		if receipt.get("event") != event: continue
		var positions: Dictionary = receipt["positions"]
		if positions.has("player"): state["player"]["pos"] = positions["player"]
		for group: String in ["enemies", "illusions"]:
			var prefix: String = "enemy_" if group == "enemies" else "illusion_"
			for unit: Dictionary in state.get(group, []):
				var key: String = prefix + str(unit["id"])
				if positions.has(key): unit["pos"] = positions[key]

func _apply_force_collision(state: Dictionary, kind: String, id: int, contact: Dictionary, direction: Vector2i, lost: int, pushing: bool, protected_illusion: bool = false, protected_construct_blockers: bool = false) -> Dictionary:
	if not _capturing_force:
		return super._apply_force_collision(state, kind, id, contact, direction, lost, pushing, protected_illusion, protected_construct_blockers)
	var sequence: int = int(state.get("surface_event_sequence", 0))
	var previous: Dictionary = _collision_losses
	var losses: Dictionary
	_collision_losses = losses
	_collision_depth += 1
	var result: Dictionary = super._apply_force_collision(state, kind, id, contact, direction, lost, pushing, protected_illusion, protected_construct_blockers)
	_collision_depth -= 1
	_collision_losses = previous
	var key: String = _surface_actor_key(kind, id)
	for event: Dictionary in result.get("surface_events", []):
		if int(event.get("sequence", 0)) <= sequence or event.get("kind") != "force_collision" or event.get("actor_key") != key: continue
		_collisions[int(event["sequence"])] = {"event": event, "losses": losses}
		break
	return result

func _force_collision_damage(state: Dictionary, kind: String, id: int, amount: int) -> Dictionary:
	if _collision_depth == 0: return super._force_collision_damage(state, kind, id, amount)
	var before: Dictionary = _surface_actor(state, kind, id).duplicate(false)
	var result: Dictionary = super._force_collision_damage(state, kind, id, amount)
	_collision_losses[_surface_actor_key(kind, id)] = _losses(before, _surface_actor(result, kind, id))
	return result

func _surface_damage_actor(state: Dictionary, actor_kind: String, actor_id: int, amount: int, direct: bool = false, pierce: bool = false) -> Dictionary:
	var source: Dictionary = state.get("damage_context", {})
	if not _capturing_force or source.get("source_kind") != KEG:
		return super._surface_damage_actor(state, actor_kind, actor_id, amount, direct, pierce)
	var before: Dictionary = _surface_actor(state, actor_kind, actor_id).duplicate(false)
	var result: Dictionary = super._surface_damage_actor(state, actor_kind, actor_id, amount, direct, pierce)
	var losses: Dictionary = _kegs.get_or_add(source.get("terrain_id", ""), {})
	losses[_surface_actor_key(actor_kind, actor_id)] = _losses(before, _surface_actor(result, actor_kind, actor_id))
	return result

func _damage_terrain(state: Dictionary, terrain_index: int, damage: int) -> Dictionary:
	var source: Dictionary = state.get("damage_context", {})
	var terrain: Array = state.get("terrain", [])
	if _capturing_force and source.get("source_kind") == KEG and damage > 0 and terrain_index >= 0 and terrain_index < terrain.size():
		var piece: Dictionary = terrain[terrain_index]
		if Surface.terrain_is_live(piece):
			# The terrain call may immediately detonate another keg. Record
			# this hit before recursing so the parent keeps its own damage.
			var losses: Dictionary = _kegs.get_or_add(source["terrain_id"], {})
			losses["terrain:" + str(piece["id"])] = {"hp_loss": mini(damage, int(piece["hp"]))}
	return super._damage_terrain(state, terrain_index, damage)

static func _losses(before: Dictionary, after: Dictionary) -> Dictionary:
	var losses: Dictionary
	for field: String in POOLS:
		losses[field + "_loss"] = int(before.get(field, 0)) - int(after.get(field, 0))
	return losses
