extends RefCounted

## One snapshot feeds the native mouse popup and controller detail builder.
## Like CardFocusTooltipStack, each entry owns a shared UiTooltipPanel in a VBox.
const ShockRules = preload("res://scripts/shock_rules.gd")
const Panels = preload("res://scripts/ui_tooltip_panel.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Surface = preload("res://scripts/board_surface_presentation.gd")
const Rules = preload("res://scripts/board_surface_rules.gd")
const Icefall = preload("res://scripts/enemy_mechanics/icefall_view.gd")
const BossMarks = preload("res://scripts/boss_area_marks.gd")
const BossAreas = preload("res://scripts/boss_area_rules.gd")
const Paths = preload("res://scripts/path_utils.gd")
const PREFIX: String = "tile-effects:"
const PANEL_GAP: int = 6

static func entries(view: Control, tile: Vector2i) -> Array[Dictionary]:
	return view.get("_tile_tooltip_cache").entries_for_tile(view, tile)

static func build_entries(view: Control, tile: Vector2i, marks: Dictionary, lights: Dictionary, visible_intents: Dictionary) -> Array[Dictionary]:
	var state: Dictionary = view.combat_state
	var result: Array[Dictionary] = Surface.tooltip_entries(state, tile)
	var tile_id: String = Paths.tile_id(state.get("grid", []), tile)
	if tile_id == "pillar" and not _living_unit_on_tile(view, tile):
		result.push_front(from_text("Pillar\nBlocks movement and sight."))
	elif tile_id == "door" and view._combat_door_tooltips and view._door_is_visible(tile):
		result.push_front(from_text(_door_text(view, tile, state.get("objective", {}))))
	for trap: Dictionary in state.get("traps", []):
		if trap.get("pos") == tile:
			var entry: Dictionary = from_text(view._trap_tooltip_text(trap), "traps")
			entry["loop_term"] = "traps"
			var parts: PackedStringArray = str(entry["description"]).rsplit("\n", true, 1)
			var air: bool = trap.get("element") == "air"
			var wake: String = preload("res://scripts/pattern_text.gd").display_rules("An Air trap Pushes each adjacent unit 1 tile away instead of leaving ground.") if air else "@pattern(cross) This trap leaves its element as ground on these tiles."
			entry["display_description"] = parts[0] + "\n" + wake
			entry["loop_source"] = {"kind": "trap", "element": str(trap.get("element", ""))}
			result.append(entry)
	# Preserve the controller's existing terrain-before-loot traversal. Surface
	# effects and traps now precede both, per the tile stack contract.
	for terrain: Dictionary in state.get("terrain", []):
		if terrain.get("pos") == tile and Rules.terrain_is_live(terrain):
			var entry: Dictionary = from_text(view._terrain_tooltip_text(terrain))
			match str(terrain.get("kind", "")):
				"powder_keg":
					entry["display_description"] = str(entry["description"]).get_slice("\n", 0) + "\n@pattern(cross) When the keg is destroyed, the keg Bursts %d." % int(terrain.get("burst_damage", 0))
			result.append(entry)
	for loot: Dictionary in state.get("loot", []):
		if loot.get("pos") != tile or bool(loot.get("claimed", false)): continue
		var text: String = view._loot_tooltip_text(loot)
		if text.is_empty(): continue
		var entry: Dictionary = from_text(text)
		if text.begins_with("equipment:") or text.begins_with("item:"):
			entry["builder_key"] = text
		result.append(entry)
	for mark: Dictionary in marks.get(tile, []):
		var sources: Array = mark["sources"]
		if not sources.all(func(key: String) -> bool: return visible_intents.has(key)):
			result.append(mark["entry"])
	result.append_array(lights.get(tile, []))
	return result

static func _door_text(view: Control, tile: Vector2i, objective: Dictionary) -> String:
	if view._snare_door_sealed(tile):
		return "Sealed exit\nBlocks movement and sight."
	if view.exit_tiles.has(tile):
		for exit: Dictionary in objective.get("exits", []):
			if exit.get("door_tile") == tile and view._objective_exit_tiles_lookup_cache.has(exit.get("target_tile")):
				return "Exit\nReach the marked tile in front to escape."
	return "Door\nBlocks movement and sight."

static func _living_unit_on_tile(view: Control, tile: Vector2i) -> bool:
	for unit: Dictionary in view._visible_units():
		if int(unit.get("hp", 1)) <= 0 or bool(unit.get("death_animation", false)) or view._unit_is_preview_echo(unit): continue
		if view._unit_footprint_tiles(unit).has(tile): return true
	return false

static func visible_intent_sources(view: Control, mark_sources: Dictionary) -> Dictionary:
	# The HUD already resolved expansion, the visible roster and whether an
	# intent label has room to draw. Read the same layout the painter consumes.
	var result: Dictionary = {}
	for entry: Dictionary in view._hud_layout_entries_cache:
		var key: String = entry.get("actor_key", "")
		if not mark_sources.has(key) or not preload("res://scripts/tooltip_loop_context.gd").actor_is_visible(view, key): continue
		var layout: Dictionary = entry.get("layout", {})
		if str(layout.get("intent_name", "")).is_empty() or (layout.get("line_rects", []) as Array).is_empty(): continue
		if view._umbra_actor_clip_for_unit({"key": key}).is_empty(): result[key] = true
	return result

# Build each map once per submitted state revision, rather than forecasting
# every enemy for each hovered tile (or each navigation candidate).
static func mark_entries(view: Control) -> Dictionary:
	var result: Dictionary = {}
	var state: Dictionary = view.combat_state
	var player_tile: Vector2i = state.get("player", {}).get("pos", Vector2i(-1, -1))
	var meteors: Dictionary = meteorfall_areas(state)["tiles"]
	for tile: Vector2i in meteors:
		var mark: Dictionary = meteors[tile]
		var text: String = meteorfall_text(mark, tile == player_tile)
		_append_mark(result, tile, mark["sources"].keys(), from_text(text, "marked"))
	var icefall: Dictionary = Icefall.marks(view)
	for tile: Vector2i in icefall:
		var amount: int = Icefall.landing_damage(state, icefall[tile])
		_append_mark(result, tile, [_enemy_key(int(icefall[tile].get("id", -1)))], from_text(Icefall.mark_tooltip(amount, tile == player_tile), "icefall"))
	var lob: Dictionary = preload("res://scripts/enemy_mechanics/lob_view.gd").marks(view)
	var lob_texts: Dictionary = {}
	for tile: Vector2i in lob:
		var enemy: Dictionary = lob[tile]["enemy"]
		var id: int = int(enemy.get("id", -1))
		if not lob_texts.has(id): lob_texts[id] = preload("res://scripts/enemy_mechanics/lob_view.gd").mark_tooltip(state, enemy)
		var text: String = "Lob Slag\n" + lob_texts[id]
		var entry: Dictionary = from_text(text, "lob")
		if _mark_owner_visible(view, id):
			entry["loop_source"] = preload("res://scripts/tooltip_loop_context.gd").enemy_unit(enemy)
			entry["loop_term"] = "lob"
		_append_mark(result, tile, [_enemy_key(id)], entry)
	for mark: Dictionary in preload("res://scripts/enemy_mechanics/burrow_view.gd").marks(state):
		var tile: Vector2i = mark["tile"]
		var entry: Dictionary = from_text(Icons.tooltip("erupt") + "\n%d damage.%s" % [int(mark["damage"]), _standing_line(tile, player_tile)], "erupt")
		var id: int = mark["enemy_id"]
		if _mark_owner_visible(view, id):
			entry["loop_source"] = preload("res://scripts/tooltip_loop_context.gd").enemy("burrow_grub")
			entry["loop_term"] = "erupt"
		_append_mark(result, tile, [_enemy_key(id)], entry)
	var fixed_marks: Dictionary = {}
	for enemy: Dictionary in state.get("enemies", []):
		if int(enemy.get("hp", 0)) <= 0: continue
		var key: String = _enemy_key(int(enemy.get("id", -1)))
		var pending: Array[Vector2i] = BossAreas.pending_wall_tiles(state, enemy)
		for group: Dictionary in BossMarks.groups(view, enemy):
			for tile: Vector2i in group["tiles"]:
				var record: Dictionary = fixed_marks.get(tile, {"sources": {}})
				record["group"] = group
				record["sources"]["" if pending.has(tile) else key] = true
				fixed_marks[tile] = record
	for tile: Vector2i in fixed_marks:
		var record: Dictionary = fixed_marks[tile]
		var text: String = BossMarks.tooltip(record["group"], tile == player_tile)
		_append_mark(result, tile, record["sources"].keys(), from_text(text, BossMarks.ICON))
	return result

static func _mark_owner_visible(view: Control, id: int) -> bool:
	var roster: Variant = view.presentation.get("visible_enemy_ids")
	return not (roster is Array) or roster.has(id)

static func _enemy_key(id: int) -> String:
	return "enemy_%d" % id if id >= 0 else ""

static func _append_mark(target: Dictionary, tile: Vector2i, sources: Array, entry: Dictionary) -> void:
	_append_for_tile(target, tile, {"sources": sources, "entry": entry})

static func _standing_line(tile: Vector2i, player_tile: Vector2i) -> String:
	return "\nYou are standing on it." if tile == player_tile else ""

static func meteorfall_areas(state: Dictionary) -> Dictionary:
	var tiles: Dictionary = {}
	var areas: Array[Dictionary]
	var marks: Array = state.get("meteor_marks", [])
	if marks.is_empty() or not ShockRules.hero_landing_allowed(state): return {"tiles": tiles, "areas": areas}
	for value: Variant in marks:
		if not value is Dictionary: continue
		var mark: Dictionary = value
		var area: Dictionary = {}
		var source: Dictionary = mark.get("source", {})
		var key: String = _enemy_key(int(source.get("actor_id", -1))) if source.get("actor_kind") == "enemy" else ""
		var damage: int = maxi(0, int(mark.get("damage", 0)))
		var surface: String = str(mark.get("surface", ""))
		for tile: Vector2i in mark.get("tiles", []):
			if area.has(tile): continue
			area[tile] = true
			var entry: Dictionary = tiles.get_or_add(tile, {"damage": 0, "surface": "", "sources": {}, "mixed_damage": false})
			entry["damage"] += damage
			if not surface.is_empty(): entry["surface"] = surface
			entry["sources"][key] = true
		if not area.is_empty(): areas.append(area)
	for area: Dictionary in areas:
		var first_damage: int = tiles[area.keys()[0]]["damage"]
		for tile: Vector2i in area:
			if tiles[tile]["damage"] == first_damage: continue
			for affected: Vector2i in area: tiles[affected]["mixed_damage"] = true
			break
	return {"tiles": tiles, "areas": areas}

static func meteorfall_text(mark: Dictionary, standing: bool) -> String:
	# vrb-02 wording: each tile states its own total, so overlapping casts stay true per tile.
	var surface: String = mark["surface"]
	var becomes: String = " and becomes %s" % surface.capitalize() if not surface.is_empty() else ""
	return "Marked\nAt the start of your next turn this tile takes %d damage%s.%s" % [int(mark["damage"]), becomes, "\nYou are standing on it." if standing else ""]

static func _append_for_tile(target: Dictionary, tile: Vector2i, entry: Dictionary) -> void:
	if not target.has(tile):
		var values: Array[Dictionary]
		target[tile] = values
	(target[tile] as Array).append(entry)

static func light_entries(view: Control) -> Dictionary:
	# Retain exact live copy/counters from the existing retained registrations.
	# This scan occurs once when the revision is first inspected, and once after
	# a changed submission has rendered if a held inspector used the old regions.
	var result: Dictionary = {}
	var sources: Array = view._retained_render_layers()
	sources.reverse()
	sources.append(view)
	var seen: Dictionary = {}
	for source: Control in sources:
		for region: Dictionary in (source.get("_tile_tooltip_regions") as Dictionary).values():
			var key: String = str(region.get("tile_detail_key", ""))
			if key.is_empty(): continue
			var tile: Vector2i = region["tile"]
			var tile_seen: Dictionary = seen.get(tile, {})
			if tile_seen.has(key): continue
			tile_seen[key] = true
			seen[tile] = tile_seen
			var entry: Dictionary = from_text(str(region["tooltip"]))
			if region.has("display_tooltip"):
				var display: Dictionary = from_text(str(region["display_tooltip"]))
				entry["display_title"] = display["title"]
				entry["display_description"] = display["description"]
			_append_for_tile(result, tile, entry)
	return result

static func from_text(text: String, icon: String = "") -> Dictionary:
	var newline: int = text.find("\n")
	return {"icon": icon, "title": text if newline < 0 else text.left(newline), "description": "" if newline < 0 else text.substr(newline + 1)}

static func encode(values: Array[Dictionary]) -> String:
	return "" if values.is_empty() else PREFIX + JSON.stringify(values)

static func decode(text: String) -> Array[Dictionary]:
	var result: Array[Dictionary]
	if not text.begins_with(PREFIX): return result
	var parsed: Variant = JSON.parse_string(text.trim_prefix(PREFIX))
	if parsed is Array:
		for value: Variant in parsed:
			if value is Dictionary: result.append(value)
	return result

static func plain_text(values: Array[Dictionary]) -> String:
	var text := PackedStringArray()
	for entry: Dictionary in values:
		text.append(str(entry["title"]) + ("\n" + str(entry["description"]) if not str(entry["description"]).is_empty() else ""))
	return preload("res://scripts/pattern_text.gd").strip("\n\n".join(text))

static func make_stack(values: Array[Dictionary], builder: Callable) -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.name = "BoardTileTooltipStack"
	stack.set_meta("tile_tooltip_stack", true)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", PANEL_GAP)
	for entry: Dictionary in values:
		var panel: Control
		if entry.has("builder_key"):
			panel = builder.call(str(entry["builder_key"])) as Control
		else:
			var icon: String = str(entry.get("icon", ""))
			var texture: Texture2D = Icons.icon_texture(icon) if not icon.is_empty() else null
			var title: String = str(entry.get("display_title", entry["title"]))
			var description: String = str(entry.get("display_description", entry["description"]))
			var lines := PackedStringArray([description]) if not description.is_empty() else PackedStringArray()
			panel = Panels.make_icon_lines(texture, title, lines, str(entry.get("loop_term", "")), entry.get("loop_source", {})) if texture != null else Panels.make_lines(title, lines)
		if panel == null: continue
		panel.set_meta("tile_tooltip_entry", entry.duplicate(true))
		stack.add_child(panel)
	return stack

static func dismiss_hidden_actor_popups(view: Control) -> void:
	var owners = preload("res://scripts/tooltip_loop_context.gd")
	for popup: Node in view.get_children():
		if not popup is Window or popup.theme_type_variation != &"TooltipPanel" or popup.is_queued_for_deletion(): continue
		for content: Node in popup.get_children():
			if owners.actor_is_visible(view, str(content.get_meta(owners.OWNER_KEY, "")) if content.has_meta(owners.OWNER_KEY) else ""): continue
			popup.hide()
			popup.queue_free()
			break

static func refresh_held_popup(view: Control) -> void:
	if not view._tooltips_enabled: return
	for child: Node in view.get_children():
		if not child is Window or not child.visible or child.is_queued_for_deletion(): continue
		if child.theme_type_variation != &"TooltipPanel": continue
		if not child.get_flag(Window.FLAG_MOUSE_PASSTHROUGH): continue
		for content: Node in child.get_children():
			if not content.has_meta("tile_tooltip_stack"): continue
			var viewport: Viewport = view.get_viewport()
			if viewport.gui_get_hovered_control() != view: return
			var replacement: Control = view._make_custom_tooltip(view._get_tooltip(view._last_pointer_position)) as Control
			if replacement == null:
				child.hide()
				child.queue_free()
			else:
				# Keep Godot's tooltip Window/hover ownership and its position. Its
				# custom root is replaceable; the new ornament remeasures the stack.
				child.remove_child(content)
				content.queue_free()
				child.remove_meta("tooltip_wrapper_sanitized")
				child.add_child(replacement)
			return
