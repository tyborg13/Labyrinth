extends RefCounted
## Keep paint order stable while trying the reverse reservation order for a
## pair whose first contour blocks the second owner's Tier 1 placement.

const Clearance = preload("res://scripts/board_intent_clearance.gd")

static func refine(view: Control, units: Array[Dictionary], initial: Array[Rect2], font: Font, context: Dictionary, canonical: Dictionary) -> Dictionary:
	var entries: Array = canonical.entries
	var first_movable: int = -1
	var contested: bool = false
	for index: int in range(entries.size()):
		var tier: int = entries[index].get("layout", {}).get("tier", 0)
		if tier == 0: continue
		if tier > Clearance.OWNED and first_movable >= 0:
			contested = true
			break
		if first_movable < 0: first_movable = index
	if not contested: return canonical

	var inputs := [initial, entries, context.get("bodies", {}), context.get("to_pixels", Transform2D.IDENTITY)]
	var memo: Dictionary = view._intent_pair_plan
	if memo.get("inputs", []) == inputs: return memo["layout"]
	var order: Array[Dictionary]
	var by_key: Dictionary = view._units_by_key(units)
	for entry: Dictionary in entries: order.append(by_key[entry.actor_key])
	var best: Dictionary = canonical
	for later: int in range(first_movable + 1, order.size()):
		for earlier: int in range(later - 1, first_movable - 1, -1):
			entries = best.entries
			var second: Dictionary = entries[later].get("layout", {})
			var first: Dictionary = entries[earlier].get("layout", {})
			if int(second.get("tier", 0)) <= Clearance.OWNED: break
			if int(first.get("tier", 0)) == 0: continue
			var trial_context: Dictionary = context.duplicate()
			trial_context.erase("lines")
			trial_context.erase("solutions")
			if not _owns_without(view, order[later], earlier, later, entries, initial, font, trial_context): continue
			var trial_order: Array[Dictionary] = order.duplicate()
			trial_order[earlier] = order[later]
			trial_order[later] = order[earlier]
			trial_context.erase("lines")
			var trial: Dictionary = view._build_hud_intent_entries(trial_order, initial.duplicate(), font, trial_context)
			if not _better(entries, trial.entries, earlier, later, trial_context): continue
			order = trial_order
			best = trial
			break

	if not is_same(best, canonical):
		var placements: Dictionary = {}
		var reservation_index: int = 0
		for entry: Dictionary in best.entries:
			entry["reservation_index"] = reservation_index
			placements[entry.actor_key] = entry
			reservation_index += 1
		var paint_entries: Array[Dictionary]
		for entry: Dictionary in canonical.entries: paint_entries.append(placements[entry.actor_key])
		best["entries"] = paint_entries
	view._intent_pair_plan = {"inputs": inputs, "layout": best}
	return best

static func _owns_without(view: Control, unit: Dictionary, skipped: int, end: int, entries: Array, initial: Array[Rect2], font: Font, context: Dictionary) -> bool:
	var occupied: Array[Rect2] = initial.duplicate()
	for index: int in range(end):
		if index == skipped: continue
		var layout: Dictionary = entries[index].get("layout", {})
		view._reserve_intent_lines(layout, context)
		for rect: Rect2 in layout.get("occupied_rects", []):
			if not occupied.has(rect): occupied.append(rect)
	var entry: Dictionary = entries[end]
	var layout: Dictionary = entry.get("layout", {})
	var candidate: Dictionary = view._enemy_intent_contour_layout(unit, entry.center, layout.rows, layout.intent_name, occupied, font, context)
	return _tier(candidate, entry.actor_key, context) == Clearance.OWNED

static func _tier(layout: Dictionary, key: String, context: Dictionary) -> int:
	var tier: int = layout.get("tier", 0)
	if tier != 0: return tier
	var bounds: Rect2 = layout.get("intent_rect", layout.get("bounds", Rect2()))
	if not bounds.has_area(): return 0
	var pixels: Transform2D = context.get("to_pixels", Transform2D.IDENTITY)
	return Clearance.geometry_tier(pixels * bounds, key, context.get("bodies", {}))

static func _better(current: Array, trial: Array, first: int, second: int, context: Dictionary) -> bool:
	var a: Dictionary = current[first]
	var b: Dictionary = current[second]
	var new_a: Dictionary = trial[second]
	var new_b: Dictionary = trial[first]
	var previous: int = maxi(a.layout.tier, b.layout.tier)
	var next: int = maxi(_tier(new_a.layout, a.actor_key, context), _tier(new_b.layout, b.actor_key, context))
	var before_cost: float = float(a.layout.cost) + float(b.layout.cost)
	var after_cost: float = float(new_a.layout.cost) + float(new_b.layout.cost)
	if next > previous or (next == previous and after_cost >= before_cost): return false
	for index: int in range(current.size()):
		if index == first or index == second: continue
		var old_layout: Dictionary = current[index].get("layout", {})
		var new_layout: Dictionary = trial[index].get("layout", {})
		# An unrelated protected home or a higher tier must survive the swap.
		if old_layout.get("tier", 0) == 0 and old_layout.get("line_rects", []) != new_layout.get("line_rects", []):
			return false
		var key: String = current[index].actor_key
		if _tier(new_layout, key, context) > _tier(old_layout, key, context): return false
	return true

const Badges = preload("res://scripts/intent_badges.gd")
const ChipPlacement = preload("res://scripts/intent_chip_placement.gd")
const Settings = preload("res://scripts/settings_store.gd")

# A classic chip's placement can fall back to its home and then slide clear
# of a title. Reserve that home only when this last step would otherwise
# send the chip beyond its existing range. The chip solver stays unchanged.
static func protect_classic_chip_homes(view: Control, units: Array[Dictionary], initial: Array[Rect2], font: Font, context: Dictionary, built: Dictionary) -> Dictionary:
	if Settings._applied_board_health_bars != Settings.BOARD_HEALTH_ALWAYS: return built
	var badges: Array = view.presentation.get("threats_at_rest", {}).get("badges", [])
	if badges.is_empty(): return built
	if not built.entries.any(func(entry: Dictionary) -> bool:
		return not entry.get("layout", {}).get("line_rects", []).is_empty()):
		return built
	var inputs := [initial, built.entries, context.get("bodies", {}), badges]
	var memo: Dictionary = view._intent_classic_chip_plan
	if memo.get("inputs", []) == inputs: return memo["layout"]
	var homes: Dictionary = _chip_homes(view, units, badges, context["centers"])
	var best: Dictionary = built
	var occupied: Array[Rect2] = initial.duplicate()
	var reservations: Array[Rect2]
	while true:
		var required: Array[Rect2] = _displaced_chip_homes(view, best, badges, homes)
		var count: int = reservations.size()
		for rect: Rect2 in required:
			if not reservations.has(rect): reservations.append(rect)
		if count == reservations.size(): break
		occupied.assign(initial)
		occupied.append_array(reservations)
		var trial_context: Dictionary = context.duplicate()
		trial_context.erase("lines")
		trial_context.erase("solutions")
		best = view._build_hud_intent_entries(units, occupied.duplicate(), font, trial_context)
		var pair_memo: Dictionary = view._intent_pair_plan
		best = refine(view, units, occupied, font, trial_context, best)
		view._intent_pair_plan = pair_memo
	inputs[3] = badges.duplicate(true)
	view._intent_classic_chip_plan = {"inputs": inputs, "layout": best}
	return best

static func _chip_homes(view: Control, units: Array[Dictionary], badges: Array, centers: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var by_key: Dictionary = view._units_by_key(units)
	var font: Font = Badges.Typography.ui_font()
	for source: Dictionary in badges:
		var key: String = source.get("key", "")
		if not centers.has(key) or by_key[key].get("role", "") != "enemy": continue
		var right: Vector2 = centers[key] + Badges.FEET_OFFSET
		var right_rect: Rect2 = Badges.chip_rect(right, source, font)
		var left := Vector2(right.x - 2.0 * Badges.FEET_OFFSET.x - (right_rect.end.x - right.x), right.y)
		result[key] = {"lower_right": right_rect, "lower_left": Badges.chip_rect(left, source, font)}
	return result

static func _displaced_chip_homes(view: Control, built: Dictionary, badges: Array, homes: Dictionary) -> Array[Rect2]:
	var titles: Array[Rect2]
	for entry: Dictionary in built.entries:
		var rect: Rect2 = Badges._intent_title_rect(entry.get("layout", {}))
		if rect.has_area(): titles.append(rect)
	var result: Array[Rect2]
	var has_overlap: bool = false
	for pair: Dictionary in homes.values():
		if Badges._overlaps(pair.lower_right, titles, []) or Badges._overlaps(pair.lower_left, titles, []):
			has_overlap = true
			break
	if not has_overlap: return result
	var previous_entries: Array = view._hud_layout_entries_cache
	var previous_health: Dictionary = view._hud_health_rects_cache
	view._hud_layout_entries_cache = built.entries
	view._hud_health_rects_cache = built.health_rects
	var layouts: Array[Dictionary] = Badges.layouts(view, badges)
	view._hud_layout_entries_cache = previous_entries
	view._hud_health_rects_cache = previous_health
	for layout: Dictionary in layouts:
		var pair: Dictionary = homes.get(layout.key, {})
		if pair.is_empty(): continue
		var rect: Rect2 = layout.rect
		var origin: Vector2 = rect.position - (layout.get("hero_clearance_offset", Vector2.ZERO) as Vector2)
		var right: Rect2 = pair.lower_right
		var left: Rect2 = pair.lower_left
		if minf(origin.distance_to(right.position), origin.distance_to(left.position)) <= ChipPlacement.MAX_SLIDE: continue
		if is_equal_approx(minf(origin.distance_to(right.position), origin.distance_to(left.position)), ChipPlacement.MAX_SLIDE): continue
		var home: Rect2 = pair.get(layout.placement, Rect2())
		if home.has_area(): result.append(home)
	return result
