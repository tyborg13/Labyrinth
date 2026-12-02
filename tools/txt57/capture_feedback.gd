extends SceneTree

const Runtime = preload("res://scripts/parallel_runtime.gd")
const DepthPicker = preload("res://scripts/new_descent_panel.gd")
const DepthCases = preload("res://tools/txt57/depth_cases.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Run = preload("res://scripts/run_engine.gd")
const Shop = preload("res://scripts/scavenger_shop_view.gd")
const Events = preload("res://scripts/event_rules.gd")
const EventView = preload("res://scripts/event_view.gd")
const EventFixture = preload("res://tests/helpers/event_preview_checks.gd")
const Book = preload("res://scripts/grimoire_panel.gd")
const Library = preload("res://scripts/grimoire_library.gd")
const Data = preload("res://scripts/game_data.gd")
const SIZE := Vector2i(1920, 1080)
const SCALE := 1.0
const OUTPUT := "user://txt57-truth-batch-3"
const SEED := 57
const OFFER := "iron_cleaver"

var _viewport: SubViewport
var _host: Control
var _failures := 0


func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()


func _run() -> void:
	root.content_scale_size = SIZE
	root.content_scale_factor = SCALE
	root.size = SIZE
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = SCALE
	Settings.set_storage_path("user://txt57-truth-batch-3-settings.json")
	Settings.save_settings(settings)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	_viewport = SubViewport.new()
	_viewport.size = SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_host = Control.new()
	_host.size = Vector2(SIZE)
	_viewport.add_child(_host)

	await _depth()
	await _shop()
	await _forge()
	await _grimoire()
	print("TXT57 CAPTURE SURFACES %d failures" % _failures)
	_viewport.free()
	quit(int(_failures > 0))


func _depth() -> void:
	var panel := DepthPicker.new()
	panel.size = _host.size
	_host.add_child(panel)
	var profile: Dictionary = Store.default_data()
	profile[Store.UMBRA_DEPTH_UNLOCKED_KEY] = 20
	panel.configure(profile, 20)
	var last: Label = panel.find_child("ModifierText20", true, false)
	_expect(last.text == "Noctyrax has +25% Health and deals +2 damage.", "Depth 20 picker shows the live modifier text")
	_check_depth_fit(panel)
	await _capture("01_depth_picker.png")
	profile[Store.UMBRA_DEPTH_UNLOCKED_KEY] = 1
	panel.configure(profile, 1)
	_check_depth_fit(panel)
	await _capture("01_depth_picker_depth_1.png")
	panel.free()


func _check_depth_fit(panel: Control) -> void:
	var errors: Array[String] = DepthCases.picker_fit_errors(panel)
	_expect(errors.is_empty(), "Depth %d picker fits: %s" % [panel.selected_depth, errors])


func _shop() -> void:
	var engine := Run.new()
	var state: Dictionary = engine.create_new_run(SEED, Store.default_data())
	var shop_room: Dictionary = {}
	for room: Dictionary in state["rooms"].values():
		if room.get("type") == "scavenger":
			shop_room = room
			break
	_expect(not shop_room.is_empty(), "Scavenger fixture has a merchant room")
	if shop_room.is_empty(): return
	state["current_room"] = shop_room["coord"]
	state["boon_debt"] = {"room": state["current_room"]}
	var offers: Array = engine.merchant_offer_ids(state, Run.MERCHANT_SCAVENGER)
	if not offers.has(OFFER):
		for index: int in range(offers.size()):
			if engine.merchant_item_kind(offers[index]) == Run.MERCHANT_ITEM_KIND_GEAR:
				offers[index] = OFFER
				break
	shop_room[Run.MERCHANT_STOCK_KEY] = offers
	var shop := Shop.new()
	shop.size = _host.size
	_host.add_child(shop)
	for row: Array in [[0, 150], [16, 165]]:
		state["umbra_depth"] = row[0]
		var configured: Dictionary = engine.set_held_embers(state, int(row[1]) - 1)
		shop.configure(configured, engine, true)
		var offer: Control = shop.get("_offer_sources").get("buy:" + OFFER)
		_expect(offer != null, "Iron Cleaver is on the Debt shelf")
		if offer == null: continue
		shop.call("_select_item", OFFER, false, offer)
		var action: Button = shop.get("_detail_action")
		var tag: Control = offer.find_child("ScavengerPriceTag", true, false)
		_expect(tag != null and tag.get("amount") == row[1], "Debt shelf tag matches the Buy price")
		_expect(action.disabled and action.text == "Buy · %d Embers" % row[1], "Debt quote disables Buy with a one-Ember shortfall")
		await _capture("02_debt_depth_%d.png" % row[0])
	shop.free()


func _forge() -> void:
	var engine := Run.new()
	var state: Dictionary = EventFixture.fixture(engine)
	EventFixture.set_event(state, "abandoned_forge")
	for id: String in Data.equipment_ids():
		if Data.equipment_slot(id) == "weapon" and id != state["equipped_equipment"]["weapon"]:
			state["equipment_inventory"].append(id)
	var event := EventView.new()
	event.size = _host.size
	_host.add_child(event)
	event.present(state, true)
	event.finish_animation_for_test()
	event.choices[0].grab_focus()
	var rows: Array = event.cached_preview_lines("weapon")
	_expect(rows[0].get("amount") == 40 and rows[1].get("amount") == -3, "Forge preview shows the exact 40-Ember gain and 3-Health loss")
	await _capture("03_forge_empty_preview.png")
	var result: Dictionary = engine.resolve_map_event(state, "weapon")
	event.present(result, true)
	event.finish_animation_for_test()
	await _capture("04_forge_empty_result.png")
	event.free()


func _grimoire() -> void:
	var book := Book.new()
	_host.add_child(book)
	book.build()
	var profile: Dictionary = Store.default_data()
	profile[Library.UNLOCKED_KEY] = ["basics:umbra_depth", "keyword:shock", "keyword:illusion"]
	book.open_from_title(profile, null)
	for row: Array in [
		["basics:umbra_depth", "Umbra Depth", "05_grimoire_depth.png"],
		["keyword:shock", "Shock", "06_grimoire_shock.png"],
		["keyword:illusion", "Illusion", "07_grimoire_illusion.png"],
	]:
		book.call("_on_grimoire_entry_pressed", row[0])
		var title: Label = book.get("_grimoire_detail_title")
		_expect(title.text == row[1], "Grimoire opens " + row[1])
		await _capture(row[2])
	book.close()
	await process_frame
	book.free()


func _capture(filename: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("TXT57 CAPTURE SEMANTICS ", filename)
		return
	await RenderingServer.frame_post_draw
	var frame: Image = _viewport.get_texture().get_image()
	_expect(frame.get_size() == SIZE and frame.save_png(OUTPUT.path_join(filename)) == OK, "Save " + filename)
	print(ProjectSettings.globalize_path(OUTPUT.path_join(filename)))


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		push_error(message)
