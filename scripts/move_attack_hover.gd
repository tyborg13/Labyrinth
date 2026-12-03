extends RefCounted
## Classifies a skipped strike against the board the player can currently see.

const Ground = preload("res://scripts/board_surface_rules.gd")
const CARDS := [
	"sidestep_slash", "bloody_lunge", "iron_wheel", "hamstring_shot", "hamstring_slice",
	"hearth_rush", "gust_step", "slipstream_cut", "quarry_step", "riposte_lunge",
	"serrated_slip", "hobnail_drive", "heel_hook", "rooted_kick", "shield_charge",
	"joust", "spur_vault", "kestrel_dive",
]

var _hover_key: Array = []
var _hover_has_target: bool = false

func hover_has_target(scene: Node, preview: Dictionary, tile: Vector2i) -> bool:
	var key: Array = [scene._combat_preview_revision, scene._preview_selection_revision, tile]
	if _hover_key == key: return _hover_has_target
	_hover_has_target = _has_target(scene, preview, tile)
	_hover_key = key
	return _hover_has_target

static func _has_target(scene: Node, preview: Dictionary, tile: Vector2i) -> bool:
	var engine: RefCounted = scene._combat_engine
	var information: Dictionary = scene._combat_state if not scene._combat_state.is_empty() else preview["state"]
	var visible: Dictionary = engine.umbra_visible_tile_lookup(information)
	var known: Dictionary = (preview["state"] as Dictionary).duplicate(true)
	known["_preview_opaque_enemies"] = true
	for surface_tile: Vector2i in Ground.tiles(known):
		if not visible.has(surface_tile): known["surfaces"].erase(Ground.tile_key(surface_tile))
	var known_units: Dictionary = {}
	# Prior Veil can conceal enemies even in Clear Umbra. Filter before moving
	# so a concealed body cannot change pathing, contact or the landing tile.
	for collection: String in ["enemies", "illusions", "npcs", "terrain", "traps", "loot"]:
		var retained: Array[Dictionary]
		for entry: Dictionary in known.get(collection, []):
			var disclosed: bool = engine.is_enemy_visible_to_player(information, entry, visible) if collection == "enemies" else visible.has(entry.get("pos"))
			if not disclosed: continue
			retained.append(entry)
			if collection in ["enemies", "illusions"]:
				known_units.get_or_add(collection, {})[entry.get("id")] = true
		known[collection] = retained

	var after: Dictionary = engine.apply_player_action(known, preview["action"], tile)
	var followup: Dictionary = scene._next_shortcut_attack_step(after, preview["actions"], int(preview["action_index"]) + 1)
	if followup.is_empty(): return false
	var attack_state: Dictionary = followup["state"]
	# Compare floor targets against committed sight. Known actors remain known
	# if contact moves them, so their new footprint can also be targeted.
	for collection: String in known_units:
		for unit: Dictionary in attack_state.get(collection, []):
			if int(unit.get("hp", 0)) <= 0 or not known_units[collection].has(unit.get("id")): continue
			for occupied: Vector2i in Ground.footprint_tiles(unit):
				visible[occupied] = true
	return not engine.valid_targets_for_player_action(attack_state, followup["action"], 1, _visible_target.bind(visible)).is_empty()

static func _visible_target(tile: Vector2i, visible: Dictionary) -> bool:
	return visible.has(tile)
