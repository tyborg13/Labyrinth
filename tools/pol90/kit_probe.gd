extends RefCounted

const LineupProbe = preload("./lineup_probe.gd")
const GameData = preload("res://scripts/game_data.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const NAME_SIZE := 15
const NAME_FLOOR := 14
const COUNT_SIZE := 14
const DISTINCT_CARDS := 16
const DUPLICATE_COUNT := 3
const RELEASE_COLUMN := 190.0
const COLUMN := 231.0
const COLUMN_GAP := 8.0
const KIT_RIGHT := 1495.0
const COUNTED_CARD := "buffet"
const WIDE_COUNT := 10
const SCROLL_CARD_COUNT := 36
const ENEMY_WIDTH := 567.0

static func run(proof: SceneTree) -> void:
	var font: Font = Typography.ui_font()
	var cards: Dictionary = GameData.cards()
	var widths: Dictionary = {}
	for id: String in cards:
		widths[id] = _width(font, cards[id]["name"], NAME_SIZE)
	var ordered: Array = widths.keys()
	ordered.sort_custom(func(a: String, b: String) -> bool: return widths[a] > widths[b] if widths[a] != widths[b] else a < b)
	var deck: Array = ordered.slice(0, DISTINCT_CARDS)
	for index: int in range(1, DUPLICATE_COUNT): deck.append(ordered[0])

	var engine = proof.RunEngine.new()
	var state: Dictionary = proof._run_with_available_combat(engine)
	state = proof._pre_battle_state_for_room(engine, state, proof._first_available_combat_coord(engine, state))
	state["deck_cards"] = deck
	var scene: Node = await proof._instance(state)
	(scene.get("_run_state") as Dictionary)["deck_cards"] = deck
	scene.call("_rebuild_pre_battle_overlay")
	await proof._settle()
	var panel: Control = scene.get("_pre_battle_panel")
	var grid: Control = panel.find_child("PreBattleDeckFlow", true, false)
	var scroll: Control = panel.find_child("PreBattleDeckScroll", true, false)
	var kit: Control = panel.find_child("PreBattleDeckSection", true, false)
	var health: Control = kit.find_child("PreBattleHealthBar", true, false)
	var foes: Control = panel.find_child("PreBattleEnemySection", true, false)
	var first: Control = grid.get_child(0)
	var second: Control = grid.get_child(1)
	var longest: Label = first.get_node("Name")
	var name_width: float = longest.size.x
	var count_slot: float = ceilf(_width(font, "×3", COUNT_SIZE))
	var expected_sizes: Dictionary = {}
	var over_width: int = 0
	for id: String in ordered:
		var card_name: String = cards[id]["name"]
		var pixels: int = NAME_SIZE
		while pixels > NAME_FLOOR and _width(font, card_name, pixels) > name_width:
			pixels -= 1
		expected_sizes[id] = pixels
		var floor_width: float = _width(font, card_name, NAME_FLOOR)
		if floor_width > name_width:
			over_width += 1
			if not proof._capture_before:
				print("POL90 KIT OVERFLOW name=%s width=%.1f available=%.1f size=%d" % [
					JSON.stringify(card_name), floor_width, name_width, NAME_FLOOR])
	var kit_rect: Rect2 = kit.get_global_rect()
	var health_rect: Rect2 = health.get_global_rect()
	var list_right: float = _rows_right(grid)
	var enemy_width: float = foes.size.x
	var deck_count: Label = kit.get_child(3).get_child(1)
	var fits: bool = over_width == 0 and first.get_meta("card_id") == ordered[0] and grid.get_child_count() == DISTINCT_CARDS
	var min_size: int = NAME_SIZE
	var ellipsized := PackedStringArray()
	for strip: Control in grid.get_children():
		var title: Label = strip.get_node("Name")
		var count: Label = strip.get_node("Count")
		var id: String = strip.get_meta("card_id")
		var pixels: int = title.get_theme_font_size("font_size")
		var width: float = _width(font, title.text, pixels)
		if title.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS and width > title.size.x:
			ellipsized.append(title.text)
		min_size = mini(min_size, pixels)
		fits = fits and is_equal_approx(strip.size.x, COLUMN) and is_equal_approx(count.size.x, count_slot) \
			and title.text == cards[id]["name"] and title.get_line_count() == 1 and pixels == expected_sizes[id] \
			and title.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and width <= title.size.x \
			and count.visible == (id == ordered[0]) and (not count.visible or count.text == "×3")
	var count_gap: float = first.get_node("Count").position.x - longest.get_rect().end.x
	var layout_ok: bool = is_equal_approx(kit_rect.size.x, 2 * COLUMN + COLUMN_GAP) \
		and is_equal_approx(second.position.x - first.position.x - first.size.x, COLUMN_GAP) \
		and is_equal_approx(count_gap, 6.0) and is_equal_approx(first.global_position.x, scroll.global_position.x) \
		and is_equal_approx(list_right, health_rect.end.x) and is_equal_approx(list_right, KIT_RIGHT) \
		and is_equal_approx(deck_count.get_global_rect().end.x, list_right)
	var kit_observation: String = "%dpx columns, kit=%dpx, name=%dpx, count=%dpx, gap=%dpx, rows right=%.0f, Health right=%.0f, enemy width=%.0f" % [
		first.size.x, kit_rect.size.x, name_width, first.get_node("Count").size.x, count_gap, list_right, health_rect.end.x, enemy_width]
	fits = fits and min_size >= NAME_FLOOR
	var census: String = "POL90 KIT longest=%s size=%d min_size=%d ellipsized=%s %s" % [
		longest.text, longest.get_theme_font_size("font_size"), min_size, JSON.stringify(ellipsized), "PASS" if fits else "FAIL"]
	if not proof._capture_before:
		print("POL90 KIT CENSUS names=%d rendered=%d over_width=%d" % [ordered.size(), grid.get_child_count(), over_width])

	if not proof._capture_dir.is_empty():
		var backing: StyleBoxFlat = panel.get_theme_stylebox("panel")
		var frame_inner: float = panel.get_global_rect().end.x + backing.expand_margin_right
		var crop := Rect2(Vector2(kit_rect.position.x, health_rect.position.y),
			Vector2(frame_inner - kit_rect.position.x, grid.get_global_rect().end.y - health_rect.position.y))
		await proof._still("your_kit", crop, func() -> bool:
			return panel.is_visible_in_tree() and longest.is_visible_in_tree() and crop.encloses(longest.get_global_rect()) \
				and (is_equal_approx(first.size.x, RELEASE_COLUMN) if proof._capture_before else fits and layout_ok))

	var lineup: Dictionary = await LineupProbe.run(proof, scene, engine, deck)
	proof._decision(6, kit_observation + ", Noctyrax tags=" + str(lineup["tags"]),
		fits and layout_ok and bool(lineup["passed"]))
	print(census)
	if not proof._capture_before and proof._capture_dir.is_empty():
		await _round2_kit(proof, scene, ordered)
	scene.call("_cancel_committed_hand_queries")
	await proof.process_frame
	scene.free()

static func _round2_kit(proof: SceneTree, scene: Node, ordered: Array) -> void:
	var deck: Array = ["shattered_reflection"]
	for copy: int in range(WIDE_COUNT): deck.append(COUNTED_CARD)
	var panel: Control = await _rebuild_with_deck(proof, scene, deck)
	var grid: Control = panel.find_child("PreBattleDeckFlow", true, false)
	var title: Label = grid.get_child(0).get_node("Name")
	var long_count: Label = grid.get_child(0).get_node("Count")
	var buffet: Control = grid.get_child(1)
	var count: Label = buffet.get_node("Count")
	var pixels: int = title.get_theme_font_size("font_size")
	var needed: float = _width(title.get_theme_font("font"), title.text, pixels)
	proof._round2("count", title.text == "Shattered Reflection" and pixels >= NAME_FLOOR and needed <= title.size.x
		and title.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and buffet.get_meta("card_id") == COUNTED_CARD
		and count.text == "×10" and count.visible and count.size.x > long_count.size.x,
		"Buffet=%s count_slot=%.0f Shattered Reflection size=%d name_width=%.0f needed=%.0f count_slot=%.0f" % [
			count.text, count.size.x, pixels, title.size.x, needed, long_count.size.x])

	panel = await _rebuild_with_deck(proof, scene, ordered.slice(0, SCROLL_CARD_COUNT))
	grid = panel.find_child("PreBattleDeckFlow", true, false)
	var health: Control = panel.find_child("PreBattleHealthBar", true, false)
	var enemies: Control = panel.find_child("PreBattleEnemySection", true, false)
	var scroll: ScrollContainer = panel.find_child("PreBattleDeckScroll", true, false)
	var track: VScrollBar = scroll.get_v_scroll_bar()
	var rows_right: float = _rows_right(grid)
	var health_right: float = health.get_global_rect().end.x
	var width: float = grid.get_child(0).size.x
	var track_left: float = track.get_global_rect().position.x
	proof._round2("scroll", grid.get_child_count() == SCROLL_CARD_COUNT and track.is_visible_in_tree()
		and is_equal_approx(rows_right, health_right) and is_equal_approx(health_right, KIT_RIGHT)
		and is_equal_approx(track_left, rows_right) and is_equal_approx(width, COLUMN)
		and is_equal_approx(enemies.size.x, ENEMY_WIDTH),
		"cards=%d column=%.0f rows_right=%.0f health_right=%.0f track_left=%.0f track_width=%.0f enemies=%.0f" % [
			grid.get_child_count(), width, rows_right, health_right, track_left, track.size.x, enemies.size.x])

static func _rebuild_with_deck(proof: SceneTree, scene: Node, deck: Array) -> Control:
	var state: Dictionary = scene.get("_run_state")
	state["deck_cards"] = deck
	scene.call("_rebuild_pre_battle_overlay")
	await proof._settle()
	return scene.get("_pre_battle_panel")

static func _width(font: Font, text: String, pixels: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x

static func _rows_right(grid: Control) -> float:
	var edge: float = grid.global_position.x
	for strip: Control in grid.get_children():
		edge = maxf(edge, strip.get_global_rect().end.x)
	return edge
