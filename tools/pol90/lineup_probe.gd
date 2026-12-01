extends RefCounted

const Cases = preload("./lineup_cases.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const FoeSuite = preload("res://tests/suites/pre_battle_ui_suite.gd")
const Guardians = preload("res://scripts/guardian_library.gd")
const Dragons = preload("res://scripts/dragon_boss_library.gd")

const BOUNDS_TOLERANCE := 0.01
const NOCTYRAX_ROSTER := ["noctyrax", "veilbound_acolyte", "veilbound_acolyte"]
const NOCTYRAX_TAGS := "+3 / Ranged / Last Eclipse"

static func run(proof: SceneTree, scene: Node, engine: RefCounted, deck: Array) -> Dictionary:
	var fixture: Dictionary = Cases.noctyrax()
	var panel: Control = await _show(proof, scene, engine, fixture)
	var flow: Control = panel.find_child("PreBattleEnemyFlow", true, false)
	var types: Array = Cases.enemy_types(fixture["layout"])
	proof._expect(types == NOCTYRAX_ROSTER, "Use Noctyrax and two Veilbound Acolytes")
	var tags: Control
	for foe: Control in flow.get_children():
		if foe.get("enemy").get("type") == Dragons.SHADOW_BOSS_ID:
			tags = foe.find_child("PreBattleMoveTags", true, false)
			break
	proof._expect(tags != null, "Find Noctyrax in the production lineup order")
	if tags == null: return {"tags": "", "passed": false}

	var shown: String = _visible_tags(tags)
	var checks: Vector2i = _check_bounds(flow)
	var fits: bool = checks == Vector2i.ZERO and flow.get_child_count() == NOCTYRAX_ROSTER.size()
	var passed: bool = fits and shown == NOCTYRAX_TAGS
	_print_case("noctyrax", flow, checks, shown, fits and (proof._capture_before or passed))
	if not proof._capture_dir.is_empty():
		var kit: Control = panel.find_child("PreBattleDeckSection", true, false)
		var region: Rect2 = flow.get_global_rect().merge(kit.get_global_rect())
		await proof._still("noctyrax_lineup", region, func() -> bool:
			return panel.is_visible_in_tree() and flow.is_visible_in_tree() and flow.get_child_count() == NOCTYRAX_ROSTER.size() \
				and _check_bounds(flow) == Vector2i.ZERO \
				and (_visible_tags(tags).contains("Summon") if proof._capture_before else _visible_tags(tags) == NOCTYRAX_TAGS))
		proof._write_json(proof._capture_dir.path_join("lineup-witness.json"), {
			"seed": fixture["seed"], "depth": fixture["layout"]["depth"], "enemies": types, "deck": deck,
			"panel": str(panel.get_global_rect())})
	else:
		await _stress(proof, scene, engine, {"case": "noctyrax", "width": _trait_width(tags), "tags": shown})
	return {"tags": shown, "passed": passed}

static func _show(proof: SceneTree, scene: Node, engine: RefCounted, fixture: Dictionary) -> Control:
	var battle: Dictionary = Combat.new().create_combat(fixture["seed"], fixture["layout"], engine._player_snapshot(scene.get("_run_state")))
	var preview: Dictionary = (scene.get("_pre_battle_preview_run_state") as Dictionary).duplicate(true)
	preview["combat_state"] = battle
	scene.set("_pre_battle_preview_run_state", preview)
	scene.call("_rebuild_pre_battle_overlay")
	await proof._settle()
	return scene.get("_pre_battle_panel")

static func _stress(proof: SceneTree, scene: Node, engine: RefCounted, noctyrax: Dictionary) -> void:
	var fixtures: Dictionary = Cases.stress(engine)
	proof._expect(fixtures.has("five_foes") and fixtures.has("five_foes_warband"), "Generate both five-enemy starting lineups")
	for definition: Dictionary in Guardians.DEFINITIONS.values():
		proof._expect(fixtures.has("guardian_" + str(definition["id"])), "Generate Guardian lineup " + str(definition["id"]))
	var widest: Dictionary = {"guardian": {"width": -1.0}, "dragon": noctyrax}
	for case_id: String in fixtures:
		var fixture: Dictionary = fixtures[case_id]
		var panel: Control = await _show(proof, scene, engine, fixture)
		var flow: Control = panel.find_child("PreBattleEnemyFlow", true, false)
		var types: Array = Cases.enemy_types(fixture["layout"])
		var category: String = case_id.get_slice("_", 0)
		var bounds: Vector2i = _check_bounds(flow)
		var longest: Dictionary = _longest_traits(flow)
		var expected: bool = types.size() == Cases.REGULAR_FOE_COUNT if category == "five" else types.size() > 1
		var passed: bool = bounds == Vector2i.ZERO and flow.get_child_count() == types.size() and expected
		_print_case(case_id, flow, bounds, longest["tags"], passed)
		print("POL90 LINEUP ROSTER case=%s seed=%d enemies=%s trait_owner=%s width=%.1f" % [
			case_id, fixture["seed"], JSON.stringify(types), longest["id"], longest["width"]])
		proof._expect(passed, case_id + " starting roster, sprite and visible traits must fit")
		if widest.has(category) and float(longest["width"]) > float(widest[category]["width"]):
			widest[category] = {"case": case_id, "width": longest["width"], "tags": longest["tags"]}
	for category: String in widest:
		var result: Dictionary = widest[category]
		if result.has("case"):
			print("POL90 LONGEST_TRAITS group=%s case=%s width=%.1f tags=%s" % [
				category, result["case"], result["width"], JSON.stringify(result["tags"])])

static func _print_case(case_id: String, flow: Control, checks: Vector2i, shown: String, passed: bool) -> void:
	print("POL90 LINEUP case=%s enemies=%d overlap=%d clipped=%d tags=%s%s" % [
		case_id, flow.get_child_count(), checks.x, checks.y, JSON.stringify(shown), "" if passed else " FAIL"])

static func _longest_traits(flow: Control) -> Dictionary:
	var longest: Dictionary = {"id": "", "width": -1.0, "tags": ""}
	for foe: Control in flow.get_children():
		var tags: Control = foe.find_child("PreBattleMoveTags", true, false)
		var width: float = _trait_width(tags)
		if width > float(longest["width"]):
			longest = {"id": foe.get("enemy").get("type"), "width": width, "tags": _visible_tags(tags)}
	return longest

static func _trait_width(tags: Control) -> float:
	var width: float = 0.0
	var count: int = 0
	for tag: Control in tags.get_children():
		if not tag.has_meta("tag_word"): continue
		width += tag.get_combined_minimum_size().x
		count += 1
	var overflow: int = int(tags.get("base_overflow"))
	if overflow > 0:
		var label: Label = tags.get_node("Overflow")
		width += ceilf(label.get_theme_font("font").get_string_size("+%d" % overflow,
			HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x)
		count += 1
	return width + maxi(0, count - 1) * float(tags.get("gap"))

static func _visible_tags(tags: Control) -> String:
	var shown := PackedStringArray()
	for label: Label in tags.find_children("*", "Label", true, false):
		if label.is_visible_in_tree(): shown.append(label.text)
	return " / ".join(shown)

static func _check_bounds(flow: Control) -> Vector2i:
	var section: Rect2 = flow.get_global_rect().intersection(flow.get_parent().get_global_rect())
	var painted: Array[Rect2]
	var clipped: int = 0
	var overlaps: int = 0
	for card: Control in flow.get_children():
		var art: Rect2 = FoeSuite.sprite_visible_bounds(card)
		var name: Label = card.find_child("PreBattleEnemyName", true, false)
		var health: Control = card.get_node("PreBattleEnemyHealth")
		var tags: Control = card.find_child("PreBattleMoveTags", true, false)
		var cell: Rect2 = card.get_global_rect().intersection(section).grow(BOUNDS_TOLERANCE)
		var parts: Array[Rect2]
		parts.assign([art, name.get_global_rect(), health.get_global_rect()])
		var leader: Control = card.get_node_or_null("PreBattleLeaderLabel")
		if leader != null: parts.append(leader.get_global_rect())
		var tag_rects: Array[Rect2]
		for tag: Control in tags.get_children():
			if not tag.is_visible_in_tree(): continue
			var rect: Rect2 = tag.get_global_rect()
			parts.append(rect)
			if not tags.get_global_rect().grow(BOUNDS_TOLERANCE).encloses(rect): clipped += 1
			for child: Control in tag.get_children():
				if child.is_visible_in_tree() and not rect.grow(BOUNDS_TOLERANCE).encloses(child.get_global_rect()): clipped += 1
			for neighbor: Rect2 in tag_rects:
				if neighbor.grow(-BOUNDS_TOLERANCE).intersects(rect.grow(-BOUNDS_TOLERANCE)): overlaps += 1
			tag_rects.append(rect)
		if name.get_line_count() != name.get_visible_line_count(): clipped += 1
		var bounds: Rect2 = art
		for part: Rect2 in parts:
			if not part.has_area() or not cell.encloses(part): clipped += 1
			bounds = bounds.merge(part)
		for other: Rect2 in painted:
			if other.grow(-BOUNDS_TOLERANCE).intersects(bounds.grow(-BOUNDS_TOLERANCE)): overlaps += 1
		painted.append(bounds)
	return Vector2i(overlaps, clipped)
