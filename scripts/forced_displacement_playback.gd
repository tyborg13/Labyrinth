extends RefCounted
## Read the resolved action. All intermediate state belongs to the view.
const Slide = preload("res://scripts/forced_displacement_view.gd")
const Clock = preload("res://scripts/presentation_clock.gd")
const Text = preload("res://scripts/floating_combat_text.gd")
const Outcome = preload("res://scripts/combat_outcome_feedback.gd")
const Burst = preload("res://scripts/tile_burst_fx.gd")
const Surface = preload("res://scripts/board_surface_rules.gd")
const Data = preload("res://scripts/game_data.gd")
const INVALID := Vector2i(-1, -1)
const GROUND_CHANGES := ["surface_created", "surface_replaced", "surface_removed"]

var moves: Dictionary
var source_state: Dictionary
var before: Dictionary
var after: Dictionary
var reduced: bool
var frame: int
var yoke: bool
var rest: int
var rest_tick: int = -1
var started: bool
var complete: bool
var _start_usec: int
var render_calls: int
var extra_render_calls: int
var departed_actors: Array[String]
var _last_tick: int = -1
var _last_frame: int = -1
var _beats: Dictionary
var _stages: Dictionary
var _deferred_sequences: Dictionary
var _hit_ground_sequences: Dictionary
var _shared_ground_events: Dictionary
var _keg_owners: Dictionary
var _scheduled_terrain_collapse: Dictionary
var _landing_units: Dictionary
var _shown: Dictionary
var _slide_badges: Array
var replace_adapter_texts: bool
var _source_texts: Array[Dictionary]

static func build(scene: Control, initial: Dictionary, resolved: Dictionary, effect: Dictionary, events: Array) -> RefCounted:
	var plan := new()
	plan.before = initial.duplicate(false)
	plan.yoke = not preload("res://scripts/forced_relic_rules.gd").effect(scene._combat_engine, initial, "collision_knock_chain").is_empty()
	plan.after = resolved
	plan.reduced = scene._reduced_motion_enabled()
	plan._collect_moves(scene, effect, events)
	if plan.moves.is_empty(): return null
	plan.before = initial.duplicate(true)
	plan._schedule(scene._combat_engine, events)
	plan._build_stages(scene)
	plan._landing_units = _actors(resolved)
	return plan

func _collect_moves(scene: Control, effect: Dictionary, events: Array) -> void:
	var collisions: Dictionary
	var arrivals: Dictionary
	var next_origins: Dictionary
	var kind: String = str(effect.get("kind", effect.get("type", "")))
	var forced: bool = kind in ["push", "pull", "force_area", "retaliate", "erupt"] or effect.get("action_type") == "retaliate"
	forced = forced or scene._combat_engine._action_has_forced_movement(effect)
	# Ordinary enemy descriptors retain resolved hero endpoints even when the
	# authored Push/Pull was a keyword on a ranged or area attack.
	forced = forced or (effect.has("player_from") and effect.get("player_from") != effect.get("player_to"))
	for event: Dictionary in events:
		match str(event.get("kind", "")):
			"force_collision":
				collisions[event["actor_key"]] = event
			"force_area":
				for row: Dictionary in event.get("enemies", []):
					var key: String = "enemy_%d" % int(row["enemy_id"])
					arrivals[key] = row["to"]
					next_origins[key] = row["from"]
			"guardian_line_step":
				arrivals["enemy_%d" % int(event["enemy_id"])] = event["to"]
			"trap_triggered":
				forced = forced or event.get("element") == "air"
	if not forced and arrivals.is_empty() and collisions.is_empty(): return
	# Collision receipts include zero-distance stops. Open moves use resolved
	# anchors, with an ordinary walker excluded from a trap's outward wake.
	var walker: String = str(effect.get("actor_key", "player")) if kind in ["move", "blink", "swap", "illusion_swap", "erupt"] else ""
	var airborne: Dictionary
	var throw_origins: Array = [effect.get("to", INVALID)] if kind == "erupt" else []
	for path: Dictionary in preload("res://scripts/displacement_throw.gd").paths(before, after, throw_origins, walker):
		airborne[path.get("actor_key", path.get("key", ""))] = true
	for key: String in _actors(before):
		var first: Dictionary = scene._animation_actor_unit(before, key)
		var last: Dictionary = scene._animation_actor_unit(after, key)
		if not last.has("pos"):
			for event: Dictionary in events:
				if event.get("kind") == "actor_death" and event.get("actor_key") == key:
					last = event.get("unit", last)
					break
		var origin: Vector2i = first.get("pos", INVALID)
		var collision: Dictionary = collisions.get(key, {})
		var finish: Vector2i = collision.get("anchor", arrivals.get(key, last.get("pos", origin)))
		var second_origin: Vector2i = next_origins.get(key, origin)
		var first_delta: Vector2i = second_origin - origin
		var second_delta: Vector2i = finish - second_origin
		var has_first_slide: bool = first_delta != Vector2i.ZERO and (first_delta.x == 0 or first_delta.y == 0)
		var delta: Vector2i = second_delta if has_first_slide else finish - origin
		if origin == INVALID or airborne.has(key) or int(first.get("hp", 0)) <= 0: continue
		if kind == "erupt" and Surface.footprint_tiles(first).has(effect.get("to", INVALID)): continue
		if collision.is_empty() and ((not forced and not arrivals.has(key) and collisions.is_empty()) or key == walker or (delta == Vector2i.ZERO and not has_first_slide) or (delta.x != 0 and delta.y != 0)):
			continue
		# A combined move-and-attack's source travels on its own walk clock.
		if collision.is_empty() and key == effect.get("actor_key") and effect.get("from") == origin and effect.get("to") == finish and not arrivals.has(key) and effect.get("action_type") != "retaliate":
			continue
		var travel: int = Slide.travel_frames(absi(delta.x) + absi(delta.y))
		var travel_prefix: int = Slide.travel_frames(absi(first_delta.x) + absi(first_delta.y)) if has_first_slide else 0
		moves[key] = {"unit": first, "from": origin, "to": finish, "travel": travel, "start": 0,
			"direction": collision.get("direction", delta.sign()), "collision": collision,
			"waypoint": second_origin if has_first_slide else origin, "prefix_travel": travel_prefix}

func _schedule(engine: RefCounted, events: Array) -> void:
	for key: String in moves:
		var move: Dictionary = moves[key]
		var dependencies: Array[Dictionary]
		for blocker: Dictionary in move["collision"].get("blockers", []):
			var other_key: String = blocker.get("key", "")
			var other: Dictionary = moves.get(other_key, {})
			if other.is_empty(): continue
			var struck_origin: bool = Surface.footprint_tiles(other["unit"], other["from"]).has(blocker["tile"])
			var outgoing: Vector2i = other["direction"] if int(other["prefix_travel"]) == 0 else ((other["waypoint"] as Vector2i) - (other["from"] as Vector2i)).sign()
			if yoke and struck_origin and outgoing == move["direction"]:
				other.get_or_add("parents", []).append({"key": key, "phase": "contact"})
			else:
				dependencies.append({"key": other_key, "phase": "rest"})
		move["blockers"] = dependencies
	_link_kegs(events)
	_link_air_wakes(events)
	for key: String in moves:
		_schedule_move(key, {})
	var contact_ground: Dictionary
	var deferred_ground: Dictionary
	for event: Dictionary in events:
		var at: int = _event_frame(event)
		var sequence: int = int(event.get("sequence", -1))
		if event.get("kind") in GROUND_CHANGES:
			var tile: Vector2i = event.get("tile", INVALID)
			if _is_hit_ground(event):
				contact_ground[tile] = true
				if at >= 0: _hit_ground_sequences[sequence] = true
			elif at >= 0:
				deferred_ground[tile] = true
		if at < 0: continue
		_deferred_sequences[sequence] = true
		_beat(at)["events"].append(event)
	if not contact_ground.is_empty() and not deferred_ground.is_empty():
		for event: Dictionary in events:
			if event.get("kind") not in GROUND_CHANGES: continue
			var tile: Vector2i = event.get("tile", INVALID)
			if contact_ground.has(tile) and deferred_ground.has(tile):
				_shared_ground_events.get_or_add(tile, []).append(event)
	# A Collision hitting the keg resolves the mover's Collision packet before
	# the keg callback, even when the keg receipt is journaled first.
	for beat: Dictionary in _beats.values():
		for event: Dictionary in beat["events"]:
			if event.get("kind") == "force_collision": _record_damage(engine, beat, event)
		for event: Dictionary in beat["events"]:
			if event.get("kind") != "force_collision": _record_damage(engine, beat, event)
	rest = maxi(rest, 1 if reduced else 0)

func _link_kegs(events: Array) -> void:
	for keg: Dictionary in events:
		if keg.get("kind") != "powder_keg_burst": continue
		var tile: Vector2i = keg["tile"]
		var owner: Dictionary = _terrain_collision_owner(tile)
		if owner.is_empty():
			for trap: Dictionary in events:
				if trap.get("kind") != "trap_triggered" or not keg.get("tiles", []).has(trap["tile"]): continue
				owner = _arrival_owner(trap["tile"])
				if not owner.is_empty(): break
		if owner.is_empty():
			for prior: Vector2i in _keg_owners:
				if keg.get("tiles", []).has(prior):
					owner = _keg_owners[prior]
					break
		if not owner.is_empty(): _keg_owners[tile] = owner

func _link_air_wakes(events: Array) -> void:
	for trap: Dictionary in events:
		if trap.get("kind") != "trap_triggered" or trap.get("element") != "air": continue
		var origin: Dictionary = _arrival_owner(trap["tile"])
		for keg: Dictionary in events:
			if keg.get("kind") != "powder_keg_burst" or not keg.get("tiles", []).has(trap["tile"]): continue
			var collision: Dictionary = _keg_owners.get(keg["tile"], {})
			if not collision.is_empty(): origin = collision
		if origin.is_empty(): continue
		for key: String in moves:
			if key == origin["key"]: continue
			var move: Dictionary = moves[key]
			for tile: Vector2i in Surface.footprint_tiles(move["unit"], move["from"]):
				var outgoing: Vector2i = move["direction"] if int(move["prefix_travel"]) == 0 else ((move["waypoint"] as Vector2i) - (move["from"] as Vector2i)).sign()
				if trap.get("wake_tiles", []).has(tile) and tile - (trap["tile"] as Vector2i) == outgoing:
					move.get_or_add("parents", []).append(origin)
					break

func _schedule_move(key: String, visiting: Dictionary) -> void:
	var move: Dictionary = moves[key]
	if move.has("rest") or visiting.has(key): return
	visiting[key] = true
	var blocked: bool = not move["collision"].is_empty()
	var travel: int = int(move["prefix_travel"]) + int(move["travel"])
	var contact: int = travel + Slide.BUMP_FRAMES if blocked else -1
	for parent: Dictionary in move.get("parents", []):
		_schedule_move(parent["key"], visiting)
		move["start"] = maxi(int(move["start"]), int(moves[parent["key"]].get(parent["phase"], 0)))
	for blocker: Dictionary in move["blockers"]:
		_schedule_move(blocker["key"], visiting)
		move["start"] = maxi(int(move["start"]), int(moves[blocker["key"]].get("rest", 0)) - contact)
	move["contact"] = 1 if reduced and blocked else int(move["start"]) + contact
	move["rest"] = 1 if reduced else int(move["start"]) + (contact + Slide.RETURN_FRAMES if blocked else travel)
	rest = maxi(rest, int(move["rest"]))
	visiting.erase(key)

func _terrain_collision_owner(tile: Vector2i) -> Dictionary:
	for key: String in moves:
		for blocker: Dictionary in moves[key]["collision"].get("blockers", []):
			if blocker.get("tile") == tile and blocker.get("kind") == "terrain":
				return {"key": key, "phase": "contact"}
	return {}

func _arrival_owner(tile: Vector2i) -> Dictionary:
	for key: String in moves:
		var move: Dictionary = moves[key]
		if Surface.footprint_tiles(move["unit"], move["to"]).has(tile):
			return {"key": key, "phase": "rest"}
	return {}

func _event_frame(event: Dictionary) -> int:
	var kind: String = event.get("kind", "")
	var key: String = event.get("actor_key", "")
	var move: Dictionary = moves.get(key, {})
	var source: Dictionary = event.get("source", {})
	if kind == "actor_death":
		var cause: String = event.get("source_kind", "")
		if cause == "force_collision":
			if not move.get("collision", {}).is_empty(): return move["contact"]
			for row: Dictionary in moves.values():
				if row["collision"].get("blockers", []).any(func(blocker: Dictionary) -> bool: return blocker.get("key") == key): return row["contact"]
		if not move.is_empty() and cause in ["surface_fire", "trap"]: return move["rest"]
	if kind == "force_collision" and not move.is_empty(): return move["contact"]
	if kind == "trap_triggered":
		for tile: Vector2i in _keg_owners:
			var offset: Vector2i = (event["tile"] as Vector2i) - tile
			if offset.length_squared() > 1: continue
			var owner: Dictionary = _keg_owners[tile]
			return moves[owner["key"]][owner["phase"]]
	if kind == "powder_keg_burst":
		var owner: Dictionary = _keg_owners.get(event["tile"], {})
		if not owner.is_empty(): return moves[owner["key"]][owner["phase"]]
	if source.get("source_kind") == "force_collision" or event.get("reason") == "force_collision":
		if not move.get("collision", {}).is_empty(): return move["contact"]
		for row: Dictionary in moves.values():
			if not row["collision"].is_empty() and Surface.footprint_tiles(row["unit"], row["to"]).has(event.get("tile")):
				return row["contact"]
	if kind in ["surface_damage", "status_applied"] and event.get("trigger") == "entry" and not move.is_empty(): return move["rest"]
	if kind in ["trap_triggered", "surface_created", "surface_replaced", "surface_removed", "powder_keg_burst"]:
		for row: Dictionary in moves.values():
			if Surface.footprint_tiles(row["unit"], row["to"]).has(event.get("tile")):
				# An Air wake is the source beat unless its centre was entered by a slider.
				return row["rest"]
		if source.get("actor_kind") == "trap" and kind != "trap_triggered":
			for row: Dictionary in moves.values():
				if Surface.footprint_tiles(row["unit"], row["to"]).has(source.get("tile")): return row["rest"]
	return -1

static func _is_hit_ground(event: Dictionary) -> bool:
	var source: Dictionary = event.get("source", {})
	var source_kind: String = source.get("source_kind", "")
	if source_kind not in ["", "direct_attack"] or event.get("reason") in ["force_collision", "relic_transport"]: return false
	if source.get("actor_kind") == "trap" or source.get("causal_source_kind") == "trap": return false
	var action_type: String = source.get("action_type", "")
	return action_type in Data.ATTACK_ACTION_TYPES or (source_kind == "direct_attack" and action_type.is_empty())

func _beat(at: int) -> Dictionary:
	return _beats.get_or_add(at, {"events": [], "damage": {}, "recoil": {}, "traps": []})

func _damage(beat: Dictionary, key: String, amount: int, hp: int = -1, surface: String = "", realized: Dictionary = {}) -> void:
	if key.is_empty() or (amount <= 0 and realized.is_empty()): return
	var amounts: Array = beat["damage"].get_or_add(key, [])
	amounts.append({"amount": amount, "hp": hp, "surface": surface, "realized": realized})

func _record_damage(engine: RefCounted, beat: Dictionary, event: Dictionary) -> void:
	var realized: Dictionary = engine.presentation_losses(event) if engine.has_method("presentation_losses") else {}
	match str(event.get("kind", "")):
		"force_collision":
			_damage(beat, event["actor_key"], event.get("target_damage", event.get("damage", 0)), -1, "", realized.get(event["actor_key"], {}))
			for blocker: Dictionary in event.get("blockers", []):
				if blocker.get("kind") == "wall": continue
				var key: String = _blocker_key(blocker)
				_damage(beat, key, blocker.get("damage", 0), -1, "", realized.get(key, {}))
				if blocker.get("kind") != "terrain": beat["recoil"][blocker["key"]] = event["direction"]
		"surface_damage":
			_damage(beat, event.get("actor_key", ""), event.get("amount", 0), event.get("health_lost", -1), event.get("surface", ""))
		"trap_triggered":
			for key: String in _actors(before):
				var unit: Dictionary = _actors(after).get(key, _actors(before)[key])
				if Surface.footprint_tiles(unit).has(event["tile"]):
					_damage(beat, key, event.get("damage", 0))
			for trap: Dictionary in before.get("traps", []):
				if trap.get("pos") == event["tile"]: beat["traps"].append(trap)
		"powder_keg_burst":
			for key: String in event.get("actor_keys", []):
				_damage(beat, key, event.get("damage", 0), -1, "", realized.get(key, {}))
			for key: String in realized:
				if key.begins_with("terrain:"): _damage(beat, key, 0, -1, "", realized[key])

static func _blocker_key(blocker: Dictionary) -> String:
	if blocker.get("kind") != "terrain": return blocker.get("key", "")
	return "terrain:" + str(blocker.get("terrain_id", str(blocker.get("key", "")).trim_prefix("terrain_")))

static func _actors(state: Dictionary) -> Dictionary:
	var result: Dictionary = {"player": state.get("player", {})}
	for group: String in ["enemies", "illusions", "terrain"]:
		var prefix: String = {"enemies": "enemy_", "illusions": "illusion_", "terrain": "terrain:"}[group]
		for unit: Dictionary in state.get(group, []): result[prefix + str(unit["id"])] = unit
	return result

func _build_stages(scene: Control) -> void:
	var original: Dictionary = _actors(before)
	var resolved: Dictionary = _actors(after)
	var units: Dictionary = resolved.duplicate(true)
	for key: String in original:
		if units.has(key): continue
		var unit: Dictionary = original[key].duplicate(true)
		unit["hp"] = 0
		units[key] = unit
	var frames: Array = _beats.keys()
	frames.sort()
	frames.reverse()
	# Attribute the observed durability delta backwards. On an open path Fire
	# provides its exact health delta, including any absorption on entry.
	for at: int in frames:
		var beat: Dictionary = _beats[at]
		_stages[at] = _snapshot(units, at)
		for key: String in beat["damage"]:
			if not units.has(key) or not original.has(key): continue
			var unit: Dictionary = units[key]
			var prior: Dictionary = original[key]
			var packets: Array = beat["damage"][key]
			for index: int in range(packets.size() - 1, -1, -1):
				var packet: Dictionary = packets[index]
				if not packet["realized"].is_empty():
					for field: String in ["hp", "block", "stoneskin"]:
						var loss: int = int(packet["realized"].get(field + "_loss", 0))
						unit[field] = maxi(0, int(unit.get(field, 0)) + loss)
						packet[field + "_loss"] = loss
					continue
				var amount: int = packet["amount"]
				var hp: int = int(unit.get("hp", 0))
				var health_loss: int = mini(amount if packet["hp"] < 0 else int(packet["hp"]), maxi(0, int(prior.get("hp", 0)) - hp))
				unit["hp"] = hp + health_loss
				packet["hp_loss"] = health_loss
				var absorbed: int = maxi(0, amount - health_loss) if hp > 0 or health_loss == 0 or packet["hp"] >= 0 else 0
				for field: String in ["block", "stoneskin"]:
					var defense: int = int(unit.get(field, 0))
					var gain: int = mini(absorbed, maxi(0, int(prior.get(field, 0)) - defense))
					unit[field] = defense + gain
					packet[field + "_loss"] = gain
					absorbed -= gain
	source_state = _snapshot(units, -1)
	_source_texts = scene._player_action_floating_texts(before, source_state)
	var previous: Dictionary = source_state
	frames.reverse()
	for at: int in frames:
		var next: Dictionary = _stages[at]
		var entries: Array[Dictionary]
		var beat: Dictionary = _beats[at]
		var actors: Dictionary = _actors(next)
		for key: String in beat["damage"]:
			var unit: Dictionary = actors.get(key, original.get(key, {}))
			for packet: Dictionary in beat["damage"][key]:
				if not packet.has("hp_loss"): continue
				var loss: Dictionary = packet.duplicate(false)
				loss["key"] = key
				loss["tile"] = unit.get("pos", INVALID)
				var rows: Array[Dictionary]
				if key.begins_with("terrain:"):
					loss["key"] = "terrain_" + key.trim_prefix("terrain:")
					rows = scene._floating_texts_for_terrain_losses([loss])
				else:
					rows = scene._floating_texts_for_target_losses([loss])
				for entry: Dictionary in rows:
					entry["forced_feedback"] = true
					entry["unit_anchor_key"] = loss["key"]
					if packet["surface"] == "fire" and Text.is_damage_entry(entry):
						scene._decorate_status_damage_float(entry, "surface_fire")
					entries.append(entry)
		beat["terrain"] = scene._destroyed_terrain_units_between_states(previous, next)
		for terrain: Dictionary in beat["terrain"]:
			_scheduled_terrain_collapse[terrain["key"]] = true
		_beats[at]["texts"] = entries
		_beats[at]["events"] = Outcome.prepare(_beats[at]["events"])
		previous = next

func _snapshot(units: Dictionary, at: int) -> Dictionary:
	var state: Dictionary = after.duplicate(false)
	var original: Dictionary = _actors(before)
	state["player"] = units["player"].duplicate(false)
	for group: String in ["enemies", "illusions", "terrain"]:
		var prefix: String = {"enemies": "enemy_", "illusions": "illusion_", "terrain": "terrain:"}[group]
		var rows: Array = []
		for key: String in units:
			if not key.begins_with(prefix): continue
			var unit: Dictionary = units[key].duplicate(false)
			if group == "terrain" and int(unit.get("hp", 0)) <= 0: continue
			if moves.has(key) and at < int(moves[key]["rest"]):
				for field: String in ["expose", "shock", "stagger", "immobilize", "statuses"]:
					if original[key].has(field): unit[field] = original[key][field]
					else: unit.erase(field)
			rows.append(unit)
		state[group] = rows
	if at < rest and moves.has("player"):
		for field: String in ["expose", "shock", "stagger", "immobilize", "statuses"]:
			if original["player"].has(field): state["player"][field] = original["player"][field]
			else: state["player"].erase(field)
	var surfaces: Dictionary = (after.get("surfaces", {}) as Dictionary).duplicate(false)
	var traps: Array = (after.get("traps", []) as Array).duplicate()
	var hidden_ground: Dictionary
	for when: int in _beats:
		if when <= at: continue
		for event: Dictionary in _beats[when]["events"]:
			var tile: Vector2i = event.get("tile", INVALID)
			if event.get("kind") in GROUND_CHANGES or event.get("kind") == "surface_consumed":
				# Resolved hit ground travels with the contact snapshot. Keep its
				# scheduled feedback beat for the existing placement sound and FX.
				var sequence: int = int(event.get("sequence", -1))
				if _hit_ground_sequences.has(sequence): continue
				if _shared_ground_events.has(tile):
					hidden_ground.get_or_add(tile, {})[sequence] = true
					continue
				var previous: Dictionary = before.get("surfaces", {})
				var surface_key: String = Surface.tile_key(tile)
				if previous.has(surface_key): surfaces[surface_key] = previous[surface_key]
				else: surfaces.erase(surface_key)
			if event.get("kind") == "trap_triggered":
				for trap: Dictionary in before.get("traps", []):
					if trap.get("pos") == tile and not traps.has(trap): traps.append(trap)
	if not hidden_ground.is_empty(): _restore_shared_ground(surfaces, hidden_ground)
	state["surfaces"] = surfaces
	state["traps"] = traps
	# Keep the state journal available to existing readers. Explicit feedback
	# submissions below are the only owners of the new presentation beats.
	var journal: Array = filter_events(after.get("surface_events", []))
	for when: int in _beats:
		if when <= at: journal.append_array(_beats[when]["events"])
	journal.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("sequence", 0)) < int(b.get("sequence", 0)))
	state["surface_events"] = journal
	return state

func _restore_shared_ground(surfaces: Dictionary, hidden: Dictionary) -> void:
	# A trap or collision and a hit can change the same tile. Replay the
	# visible receipts in resolver order so a pending move cannot mask the hit.
	for tile: Vector2i in hidden:
		var entry: Dictionary = Surface.surface_at(before, tile).duplicate(false)
		var pending: Dictionary = hidden[tile]
		for event: Dictionary in _shared_ground_events[tile]:
			if pending.has(int(event.get("sequence", -1))): continue
			var surface: String = event["surface"]
			var layer: String = "rubble" if surface == "rubble" else "elemental"
			if event["kind"] == "surface_removed":
				entry.erase(layer)
				entry.erase(layer + "_source")
			else:
				entry[layer] = true if layer == "rubble" else surface
				entry[layer + "_source"] = event.get("source", {})
		var key: String = Surface.tile_key(tile)
		if entry.is_empty(): surfaces.erase(key)
		else: surfaces[key] = entry

func filter_events(events: Array) -> Array[Dictionary]:
	var result: Array[Dictionary]
	for event: Dictionary in events:
		if not _deferred_sequences.has(int(event.get("sequence", -1))): result.append(event)
	return result

func begin(scene: Control) -> void:
	if started: return
	started = true
	_start_usec = Clock.ticks_usec(false)
	_last_tick = Engine.get_process_frames()
	_last_frame = -1
	var threats: Dictionary = scene.board_view.presentation.get("threats_at_rest", {})
	_slide_badges = threats.get("badges", [])
	if _slide_badges.is_empty() and not reduced:
		_slide_badges = preload("res://scripts/intent_badges.gd").build(scene._combat_engine, after, after).get("badges", [])
	if not reduced and moves.values().any(func(move: Dictionary) -> bool: return move["start"] == 0):
		scene._sfx_router.request("push.slide", {"bypass_cooldown": true})

func render(scene: Control, base: Dictionary, display_state: Dictionary) -> Dictionary:
	var tick: int = Engine.get_process_frames()
	if not complete: render_calls += 1
	if tick != _last_tick:
		var due: int = floori(float(Clock.ticks_usec(false) - _start_usec + 8333) / 1000000.0 / Slide.FRAME_SECONDS)
		# Every authored contact and rest sample is submitted, even on a slow frame.
		frame = mini(rest, mini(frame + 1, maxi(frame, due)))
		_last_tick = tick
	var shown: Dictionary = base.duplicate(false)
	shown["unit_world_positions"] = (base.get("unit_world_positions", {}) as Dictionary).duplicate()
	shown["unit_draw_tiles"] = (base.get("unit_draw_tiles", {}) as Dictionary).duplicate()
	var resting: Array[String]
	var blocked_resting: Array[String]
	var hud_tiles: Dictionary
	var board: Control = scene.board_view
	for key: String in moves:
		var move: Dictionary = moves[key]
		var at_rest: bool = frame >= int(move["rest"])
		var blocked: bool = not move["collision"].is_empty()
		if at_rest: resting.append(key)
		if reduced: continue
		hud_tiles[key] = move["to"]
		if at_rest:
			# The resolved occupant owns body placement as soon as the slide ends.
			shown["unit_world_positions"].erase(key)
			shown["unit_draw_tiles"].erase(key)
			if blocked: blocked_resting.append(key)
			continue
		var unit: Dictionary = move["unit"]
		var from: Vector2i = move["from"]
		var to: Vector2i = move["to"]
		var direction: Vector2i = move["direction"]
		var elapsed: int = maxi(0, frame - int(move["start"]))
		var prefix: int = int(move["prefix_travel"])
		var travel: int = int(move["travel"])
		if elapsed < prefix:
			to = move["waypoint"]
			travel = prefix
			blocked = false
		else:
			from = move["waypoint"]
			elapsed -= prefix
		var start: Vector2 = board.world_position_for_unit_origin(unit, from)
		var finish: Vector2 = board.world_position_for_unit_origin(unit, to)
		var step: Vector2 = board._tile_center(to + direction) - board._tile_center(to)
		var progress: float = clampf(float(elapsed) / maxi(1, travel), 0.0, 1.0)
		var world: Vector2 = Slide.position(start, finish, step, travel, elapsed, blocked)
		Slide.show_position(board, shown, key, unit, world, Vector2i(Vector2(from).lerp(Vector2(to), progress).round()))
	if not reduced: shown["forced_hud_tiles"] = hud_tiles
	var shown_state: Dictionary = source_state
	var latest: int = -1
	var collapse: Array[Dictionary]
	var events: Array[Dictionary] = filter_events(base.get("surface_feedback_events", []))
	var texts: Array = (base.get("floating_texts", []) as Array).filter(func(entry: Dictionary) -> bool: return not entry.get("forced_feedback", false))
	if replace_adapter_texts:
		texts = Text.animate_entries(_source_texts, frame * Slide.FRAME_SECONDS, reduced)
	var fresh: bool = frame != _last_frame
	var feedback_frames: Dictionary = (shown.get("throw_surface_frames", {}) as Dictionary).duplicate()
	var collision_events: Array[Dictionary]
	var collision_keys: Dictionary
	var fresh_events: Array[Dictionary]
	var kick: float = 0.0
	var recoil_dirs: Dictionary
	var now: int = Clock.ticks_usec(false)
	for at: int in _beats:
		if at > frame: continue
		var beat: Dictionary = _beats[at]
		if at > latest:
			shown_state = _stages[at]
			latest = at
		if not beat.has("submitted_tick"):
			# Duplicate submissions of this process frame must keep the
			# contact peak even when drawing the first submission ran long.
			beat["submitted_tick"] = tick
			beat["submitted_usec"] = now
		var elapsed: float = 0.0 if tick == beat["submitted_tick"] else float(now - int(beat["submitted_usec"])) / 1000000.0
		for event: Dictionary in beat["events"]:
			if event.get("kind") == "force_collision":
				if at == frame: collision_events.append(event)
				if elapsed < Slide.RECOIL.FLASH_SECONDS:
					var strength: float = Slide.RECOIL.flash_opacity(elapsed, event["actor_key"] == "player")
					collision_keys[event["actor_key"]] = strength
					for blocker: Dictionary in event.get("blockers", []):
						if blocker.get("kind") != "wall": collision_keys[blocker.get("key", "")] = strength
			events.append(event)
			feedback_frames[event.get("tile", INVALID)] = {"events": beat["events"], "progress": 0.38 if reduced else clampf(elapsed / 0.36, 0.0, 1.0)}
		texts.append_array(_animate_numbers(beat["texts"], elapsed, reduced))
		for terrain: Dictionary in beat["terrain"]:
			var span: float = scene._terrain_destruction_frame_seconds_for_unit(terrain) * scene._terrain_destruction_frame_count_for_unit(terrain)
			if elapsed < span:
				collapse.append_array(scene._terrain_destruction_units_at_progress([terrain], 1.0 if reduced else elapsed / span))
		if at == frame and fresh:
			fresh_events.append_array(beat["events"])
			scene._play_trap_sfx(beat["traps"])
			scene._sfx_router.outcomes(beat["events"].filter(func(event: Dictionary) -> bool: return event.get("kind") != "force_collision"))
			if beat["events"].any(func(event: Dictionary) -> bool: return event.get("kind") == "surface_damage" and event.get("surface") == "fire"):
				scene._sfx_router.surface("fire")
			for entry: Dictionary in beat["texts"]:
				if not collision_keys.has(entry.get("reaction_actor_key")) or entry.get("reaction") != "hit": continue
				var key: String = entry["reaction_actor_key"]
				kick = maxf(kick, Slide.RECOIL.shake_pixels(absi(str(entry["text"]).to_int()), int(_actors(shown_state).get(key, {}).get("hp", 1)) <= 0, key == "player"))
		if elapsed < preload("res://scripts/cutout_context.gd").HIT_SECONDS:
			recoil_dirs.merge(beat["recoil"], true)
	if fresh:
		if not reduced and frame > 0 and moves.values().any(func(move: Dictionary) -> bool:
			return int(move["start"]) == frame or int(move["start"]) + int(move["prefix_travel"]) == frame):
			scene._sfx_router.request("push.slide", {"bypass_cooldown": true})
		if not collision_events.is_empty(): scene._sfx_router.request("push.collision", {"bypass_cooldown": true})
	_last_frame = frame
	shown["floating_texts"] = texts
	# A caller's full-result hold may already have a Collision victim. Rebuild
	# just those holds from the staged durability so the body remains alive up
	# to the hit and stays present at the end of the slide.
	if base.has("death_animation_units"):
		shown["death_animation_units"] = scene._death_hold_presentation(before, shown_state).get("death_animation_units", [])
	if base.has("terrain_destruction_units") or not collapse.is_empty():
		for terrain: Dictionary in base.get("terrain_destruction_units", []):
			if not _scheduled_terrain_collapse.has(terrain["key"]): collapse.append(terrain)
		shown["terrain_destruction_units"] = collapse
	shown["surface_feedback_events"] = events
	shown["throw_surface_frames"] = feedback_frames
	shown["forced_feedback_events"] = fresh_events
	shown["forced_sound_beat"] = not fresh_events.is_empty()
	shown["forced_collision_events"] = collision_events
	shown["forced_contacts"] = collision_keys
	shown["impact_actor_keys"] = (shown.get("impact_actor_keys", []) as Array).duplicate()
	for key: String in collision_keys:
		if key != "" and key != "wall" and not shown["impact_actor_keys"].has(key): shown["impact_actor_keys"].append(key)
	shown["forced_kick"] = 0.0 if reduced else kick
	shown["forced_recoil"] = {} if reduced else recoil_dirs
	shown["forced_resting_actors"] = resting
	if blocked_resting.is_empty(): shown.erase("forced_blocked_resting_actors")
	else: shown["forced_blocked_resting_actors"] = blocked_resting
	shown["forced_slide_actors"] = moves.keys()
	if fresh:
		var displaced: Array = shown.get("displacement_starts", []).duplicate()
		for key: String in moves:
			if frame == (0 if reduced else int(moves[key]["start"])):
				displaced.append(key)
				departed_actors.append(key)
		shown["displacement_starts"] = displaced
	if not _slide_badges.is_empty() and not reduced: shown["forced_intent_badges"] = _slide_badges
	if not reduced: shown["forced_hud_landing_units"] = _landing_units
	_shown = base
	if base.has("displacement_starts"):
		_shown = base.duplicate(false)
		_shown.erase("displacement_starts")
	if not complete and frame >= rest:
		complete = true
		rest_tick = tick
	if complete: shown_state = after
	if base.has("unit_throw_ground_positions"):
		shown_state = _preserve_throw_bodies(display_state, shown_state, base["unit_throw_ground_positions"])
	return {"state": shown_state, "shown": shown}

func matches(state: Dictionary, shown: Dictionary) -> bool:
	if bool(shown.get("effect", {}).get("preview", false)): return false
	if is_same(state, after): return true
	if state == before and not started: return false
	if started and not shown.has("death_animation_units"): return true
	var actors: Dictionary = _actors(state)
	var resolved: Dictionary = _actors(after)
	for key: String in moves:
		if actors.get(key, {}).get("pos") != resolved.get(key, {}).get("pos"): return false
	return not shown.get("surface_feedback_events", []).is_empty() or shown.has("impact_actor_keys") or (
		not shown.get("floating_texts", []).is_empty()
	)

func delays_trap(tile: Variant) -> bool:
	for beat: Dictionary in _beats.values():
		if beat["traps"].any(func(trap: Dictionary) -> bool: return trap.get("pos") == tile): return true
	return false

func last_presentation() -> Dictionary:
	return _shown

static func swap_event(events: Array[Dictionary]) -> Dictionary:
	for event: Dictionary in events:
		if event.get("kind") == "swap": return event
	return {}

static func apply_recoil(scene: Control, state: Dictionary, shown: Dictionary) -> void:
	var context: Script = preload("res://scripts/cutout_context.gd")
	for key: String in shown.get("forced_recoil", {}):
		var unit: Dictionary = scene._animation_actor_unit(state, key)
		var family: String = "illusion_motion" if key.begins_with("illusion_") else context.family_key(str(unit.get("type", "player" if key == "player" else "")))
		if family.is_empty(): continue
		var motions: Dictionary = shown.get(family, {})
		var motion: Dictionary = motions if key == "player" else motions.get(key, {})
		if motion.get("clip") != "hit": continue
		motion["direction"] = shown["forced_recoil"][key]

# Scheduled packets already have a cue frame. Apply the normal stack spacing
# without the generic same-target stagger, which would move a second number
# on this beat several frames past contact.
static func _animate_numbers(entries: Array, elapsed: float, reduced_motion: bool) -> Array[Dictionary]:
	var result: Array[Dictionary]
	var stacks: Dictionary
	for entry: Dictionary in entries:
		var key: String = entry.get("unit_anchor_key", "")
		var index: int = int(stacks.get(key, 0))
		var shown: Dictionary = Text.animate_entry(entry, elapsed / Text.ANIMATION_DURATION_SECONDS, reduced_motion)
		shown["screen_layout_key"] = Text.ensure_screen_layout_id(entry)
		shown["sequence_index"] = index
		shown["motion_offset"] -= Vector2(0.0, index * (Text.REDUCED_STACK_STEP_Y if reduced_motion else Text.NORMAL_STACK_STEP_Y))
		stacks[key] = index + 1
		result.append(shown)
	return result

static func _preserve_throw_bodies(display_state: Dictionary, staged: Dictionary, flights: Dictionary) -> Dictionary:
	var result: Dictionary = staged.duplicate(false)
	var displayed: Dictionary = _actors(display_state)
	if flights.has("player"): result["player"] = displayed["player"]
	for group: String in ["enemies", "illusions"]:
		var prefix: String = "enemy_" if group == "enemies" else "illusion_"
		var actors: Array = []
		for unit: Dictionary in staged.get(group, []):
			var key: String = prefix + str(unit["id"])
			actors.append(displayed.get(key, unit) if flights.has(key) else unit)
		result[group] = actors
	return result
