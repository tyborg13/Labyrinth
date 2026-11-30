extends "res://tools/smoke_recording/route.gd"
## The normal fight uses capture-route inputs. The Fire fight uses the live
## room generator and RunScene. Both submit through the production painters.

const ProbeCombat = preload("res://tools/fel61/probe_combat.gd")
const Evidence = preload("res://tools/fel61/evidence.gd")
const RoundOne = preload("res://tools/fel61/round_one.gd")
const Floats = preload("res://scripts/floating_combat_text.gd")
const SAME_TILE_MOTION := Vector2(1.0, 0.0)
const SWEEP_SETTLE_FRAMES: int = 2
const SAMPLE_GAIN: int = 1
const DRAGON_DEPTH: int = 4
const FIRE_SEED: int = 83
const FIRE_COORD := Vector2i(1, 0)
const FIRESIDE_BIOME: String = "vyraketh"
const COST_SAMPLES: int = 21
const COST_ITERATIONS: int = 20000
const COST_INPUT_ITERATIONS: int = 2000
const COST_SUBMISSION_ITERATIONS: int = 80

var evidence := Evidence.new()
var hits: Dictionary = {}
var returns: Dictionary = {}
var sweep: Dictionary = {}
var other: String = ""
var watch: Dictionary = {}
var screenshots: Dictionary = {}

func _run() -> void:
	Runtime.apply_from_environment()
	var biome: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): output = arg.trim_prefix("--out=")
		if arg.begins_with("--biome="): biome = arg.trim_prefix("--biome=")
	dry_run = DisplayServer.get_name() == "headless"
	if not require(biome == FIRESIDE_BIOME and DirAccess.dir_exists_absolute(output), "Output and Fire biome"): return
	DisplayServer.window_set_size(SIZE)
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.set_meta("labyrinth_performance_probe_seed", FIXTURE_SEED)
	root.set_meta("fel61_observer", evidence)
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = UI_SCALE
	settings["combat_speed"] = Settings.COMBAT_NORMAL
	if not require(Settings.save_settings(settings), "Isolated settings"): return
	if not require(Store.save_data(Tutorial.complete_tutorial(Store.default_data())), "Isolated tutorial receipt"): return
	driver = RouteInput.new(self, not dry_run)
	install_input_filter()
	root.notify_mouse_entered()
	if dry_run:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
		process_frame.connect(_sample_hit)
	else:
		RenderingServer.frame_post_draw.connect(_sample_native_frame)
	var engine := RunEngine.new()
	var profile: Dictionary = Tutorial.complete_tutorial(Store.default_data())
	var start: Dictionary = engine.create_new_run(FIXTURE_SEED, profile)
	var entered: Dictionary = engine.move_to_pre_battle(start, OPENING_FIGHT)
	var live: Dictionary = engine.begin_pre_battle_combat(entered)
	scene = preload("res://scenes/run_scene.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await frames(LAYOUT_FRAMES)
	scene._load_run_state(live)
	scene._close_dialogue()
	if not await until(combat_ready, "Smoke route's seeded opening hand"): return
	if not require(hand().has("dull_bolt"), "Smoke route's seed and hand"): return
	combat = ProbeCombat.new(self)
	evidence.board = combat.board()
	if dry_run:
		await _sweep_board("normal")
		if evidence.board.has_method("reset_enemy_move_text_feedback"):
			await RoundOne.new(self).paths()
			if failed: return
	await combat.opening()
	if failed: return
	await combat.finish_fight()
	if not require(hits.has("dull_bolt") and hits.has("buffet"), "Smoke route played both witness cards"): return
	await _fire_room(biome)
	if failed: return
	if dry_run: await _sweep_board("fire")
	await _check_other_and_reduced()
	if failed: return
	var costs: Dictionary = _cost() if dry_run else {}
	if dry_run and evidence.board.has_method("reset_enemy_move_text_feedback"):
		await RoundOne.new(self).owners_and_lifetimes()
		if failed: return
		await _check_dragon(biome)
		if failed: return
	var data: Dictionary = {"hits": hits, "returns": returns, "other": other,
		"sweep": sweep, "cost_ns": costs}
	var file := FileAccess.open(output.path_join("report.json"), FileAccess.WRITE)
	if not require(file != null, "Write report"): return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	print("FEL61 OBSERVED ", hits, " ", returns, " other=", other)
	finish()

func watch_hit(card: String, tile: Vector2i) -> void:
	for enemy: Dictionary in battle()["enemies"]:
		if int(enemy["hp"]) > 0 and enemy["pos"] == tile:
			watch = {"card": card, "key": "enemy_%d" % int(enemy["id"]), "tile": tile, "first": true}
			evidence.popups.clear()
			return
	require(false, "Real hit target for " + card)

func _sample_native_frame() -> void:
	if not is_instance_valid(evidence.board): return
	evidence.observe_native_frame()
	_sample_hit()

func _sample_hit() -> void:
	if watch.is_empty(): return
	var key: String = watch["key"]
	var card: String = watch["card"]
	for popup: Dictionary in evidence.popups:
		if popup["tile"] != watch["tile"]: continue
		var entry: Dictionary = popup["entry"]
		if str(entry.get("reaction_actor_key", "")) != key or not str(entry["text"]).begins_with("−"): continue
		var mode_now: String = evidence.move_text(key)
		var overlap: int = evidence.overlap_px(key, popup) if mode_now == "DRAWN" else 0
		if watch["first"]:
			watch["first"] = false
			hits[card] = {"move_text": mode_now, "first_overlap_px": overlap, "overlap_px": overlap, "number": entry["text"], "tile": str(watch["tile"])}
			if not dry_run:
				if not require(mode_now == "HIDDEN", card + " hides move text on its first number"): return
				_save_capture(card + "-hit.png")
		hits[card]["overlap_px"] = maxi(int(hits[card]["overlap_px"]), overlap)
	evidence.popups.clear()

func _capture(name: String) -> void:
	if screenshots.has(name): return
	screenshots[name] = true
	await RenderingServer.frame_post_draw
	_save_capture(name)

func _save_capture(name: String) -> void:
	var path: String = output.path_join(name)
	var image: Image = root.get_texture().get_image()
	if require(image.get_size() == SIZE and image.save_png(path) == OK, "Capture " + name): print(path)

func check_return(card: String, tile: Vector2i) -> void:
	var key: String = watch["key"]
	watch = {}
	print("FEL61 CASE SAMPLE ", card, " ", hits[card])
	var board: Control = evidence.board
	if not await until(func() -> bool: return board.presentation.get("floating_texts", []).is_empty(), "Last number ends"): return
	await frames(LAYOUT_FRAMES)
	var receipt: Dictionary = {"pointer_still": evidence.move_text(key)}
	if not dry_run: _capture(card + "-still.png")
	driver.motion(combat.tile_point(tile) + SAME_TILE_MOTION)
	await frames(LAYOUT_FRAMES)
	receipt["pointer_moved"] = evidence.move_text(key)
	if not dry_run: _capture(card + "-reopened.png")

	# Reuse the same actor after the real hit, independently of the pointer
	# reopen. A real resource entry can be replayed without mutating combat.
	var shown: Dictionary = board.presentation.duplicate()
	var text: Dictionary = preload("res://scripts/floating_combat_text.gd").resource_entry("heal", tile, SAMPLE_GAIN, {"reaction_actor_key": key})
	_submit(board, shown.merged({"floating_texts": [text]}, true))
	await frames(LAYOUT_FRAMES)
	_submit(board, shown)
	await frames(LAYOUT_FRAMES)
	_send_focus_key()
	board.set_controller_focus_tile(tile)
	await frames(LAYOUT_FRAMES)
	receipt["focus_moved"] = evidence.move_text(key)
	board.set_controller_focus_tile(Vector2i(-1, -1))
	driver.motion(combat.tile_point(tile))
	await frames(LAYOUT_FRAMES)
	returns[card] = receipt
	if not dry_run:
		require(receipt == {"pointer_still": "HIDDEN", "pointer_moved": "DRAWN", "focus_moved": "DRAWN"}, card + " move text re-arms only on input")

func _fire_room(biome: String) -> void:
	var engine := RunEngine.new()
	var seed_run: Dictionary = engine.create_new_run(FIRE_SEED, Tutorial.complete_tutorial(Store.default_data()))
	var room: Dictionary = engine.room_metadata(seed_run, FIRE_COORD).duplicate(true)
	room.merge({"coord": FIRE_COORD, "type": "combat", "depth": 2, "fight_number": 1,
		"element": preload("res://scripts/dragon_boss_library.gd").element_for_boss(biome),
		"revealed": true, "visited": true, "cleared": false}, true)
	room["encounter_biome"] = room["element"]
	var layout: Dictionary = preload("res://scripts/room_generator.gd").new().generate_room(FIRE_SEED, room, Vector2i.RIGHT)
	var state: Dictionary = scene.get("_combat_engine").create_combat(FIRE_SEED, layout, engine.call("_player_snapshot", seed_run))
	if not require(state.get("room_element") == "fire" and (state["enemies"] as Array).size() >= 2, "Seed 83 Fire encounter"): return
	seed_run["rooms"]["1,0"] = room
	seed_run.merge({"current_room": FIRE_COORD, "current_room_layout": layout, "combat_state": state, "mode": "combat"}, true)
	scene._load_run_state(seed_run)
	scene._close_dialogue()
	await frames(LAYOUT_FRAMES)
	evidence.board = combat.board()

func _sweep_board(label: String) -> void:
	var board: Control = evidence.board
	var tiles: Array[Vector2i] = board.controller_navigable_tiles(true)
	driver.motion(POINTER_AWAY)
	await frames(LAYOUT_FRAMES)
	sweep[label + "/idle"] = evidence.board_digest()
	for tile: Vector2i in board._rendered_tiles_in_draw_order():
		driver.motion(combat.tile_point(tile))
		await frames(SWEEP_SETTLE_FRAMES)
		sweep["%s/pointer/%s" % [label, tile]] = evidence.board_digest()
	driver.motion(POINTER_AWAY)
	await frames(LAYOUT_FRAMES)
	for tile: Vector2i in tiles:
		scene._controller_set_board_tile(tile, false)
		await frames(SWEEP_SETTLE_FRAMES)
		sweep["%s/focus/%s" % [label, tile]] = evidence.board_digest()
	board.set_controller_focus_tile(Vector2i(-1, -1))
	scene._on_board_tile_hovered(Vector2i(-1, -1))
	await frames(LAYOUT_FRAMES)
	for unit: Dictionary in board._visible_units():
		if unit.get("role") != "enemy": continue
		scene._on_turn_order_enemy_hovered(unit["pos"], unit["key"])
		await frames(SWEEP_SETTLE_FRAMES)
		sweep["%s/rail/%s" % [label, unit["key"]]] = evidence.board_digest()
		scene._on_turn_order_enemy_unhovered(unit["pos"], unit["key"])
	scene._set_show_all_enemy_intents(true)
	await frames(LAYOUT_FRAMES)
	sweep[label + "/all"] = evidence.board_digest()
	scene._set_show_all_enemy_intents(false)
	await frames(LAYOUT_FRAMES)

func _check_other_and_reduced() -> void:
	var board: Control = evidence.board
	var enemies: Array[Dictionary]
	for unit: Dictionary in board._visible_units():
		if unit.get("role") == "enemy" and not (unit.get("intent", {}) as Dictionary).is_empty(): enemies.append(unit)
	if not require(enemies.size() >= 2, "Two visible Fire enemy intents"): return
	var first: Dictionary = enemies[0]
	var second: Dictionary = enemies[1]
	var first_key: String = "enemy_%d" % int(first["id"])
	var second_key: String = "enemy_%d" % int(second["id"])
	await combat.aim(second["pos"])
	var shown: Dictionary = board.presentation.duplicate()
	var floats := preload("res://scripts/floating_combat_text.gd")
	var text: Dictionary = floats.resource_entry("block", first["pos"], SAMPLE_GAIN, {"unit_anchor_key": first_key})
	_submit(board, shown.merged({"floating_texts": floats.animate_entries([text], 0.0, true), "reduced_motion": true}, true))
	await frames(LAYOUT_FRAMES)
	other = evidence.move_text(second_key)
	if not dry_run: _capture("other-enemy.png")
	await combat.aim(first["pos"])
	var live: Dictionary = board.presentation.duplicate()
	var status: Dictionary = {"tile": first["pos"], "text": "+%d" % SAMPLE_GAIN, "unit_anchor_key": first_key}
	_submit(board, live.merged({"floating_texts": [text, status], "reduced_motion": true}, true))
	await frames(LAYOUT_FRAMES)
	var branch: bool = board.has_method("_sync_enemy_move_text_feedback")
	if not require(other == "DRAWN" and (not branch or evidence.move_text(first_key) == "HIDDEN"), "Reduced motion and independent enemy"): return
	if not dry_run: _capture("reduced-motion.png")
	_submit(board, live.merged({"floating_texts": [status], "reduced_motion": true}, true))
	driver.motion(combat.tile_point(first["pos"]) + SAME_TILE_MOTION)
	await frames(LAYOUT_FRAMES)
	if branch and not require(evidence.move_text(first_key) == "HIDDEN", "Same-tile motion cannot reopen while a status popup survives"): return
	_submit(board, live.merged({"floating_texts": []}, true))
	await frames(LAYOUT_FRAMES)
	if branch and not require(evidence.move_text(first_key) == "HIDDEN", "Motion while a number is alive cannot queue a reopen"): return
	driver.motion(combat.tile_point(first["pos"]))
	await frames(LAYOUT_FRAMES)
	if not require(evidence.move_text(first_key) == "DRAWN", "Same-tile motion reopens after the last number"): return
	print("FEL61 REDUCED other=DRAWN stacked=%s rearmed=DRAWN" % ("HIDDEN" if branch else "DRAWN"))

func _check_dragon(biome: String) -> void:
	var fixture = preload("res://tools/dragon_boss_inspection.gd")
	var engine := RunEngine.new()
	var options: Dictionary = {"dragon_id": biome, "dragon_depth": DRAGON_DEPTH, "seed": FIRE_SEED}
	var seed_run: Dictionary = engine.create_new_run(fixture.seed_for_options(options), Tutorial.complete_tutorial(Store.default_data()))
	var live: Dictionary = fixture.build(engine, scene.get("_combat_engine"), seed_run, options)
	scene._load_run_state(live)
	scene._close_dialogue()
	await frames(LAYOUT_FRAMES)
	var board: Control = evidence.board
	var dragon: Dictionary = {}
	for unit: Dictionary in board._visible_units():
		if unit.get("type") == biome: dragon = unit
	if not require(not dragon.is_empty() and dragon.get("boss_bar", false), "Production expanded dragon HUD"): return
	if not require(dragon["footprint"].x > 1, "Dragon footprint spans two columns"): return
	var tile: Vector2i = dragon["pos"] + Vector2i.RIGHT
	scene._set_show_all_enemy_intents(true)
	board.set_controller_focus_tile(tile)
	await frames(LAYOUT_FRAMES)
	if not require(evidence.move_text(dragon["key"]) == "DRAWN", "Dragon's expanded move text"): return
	var shown: Dictionary = board.presentation.duplicate()
	var text: Dictionary = preload("res://scripts/floating_combat_text.gd").resource_entry("heal", tile, SAMPLE_GAIN, {"unit_anchor_key": dragon["key"]})
	_submit(board, shown.merged({"floating_texts": [text]}, true))
	await frames(LAYOUT_FRAMES)
	if not require(evidence.move_text(dragon["key"]) == "HIDDEN", "A tile-anchored dragon number hides move text"): return
	_submit(board, shown)
	_send_focus_key()
	board.set_controller_focus_tile(dragon["pos"])
	await frames(LAYOUT_FRAMES)
	if not require(evidence.move_text(dragon["key"]) == "DRAWN", "New focus over the dragon reopens move text"): return
	print("FEL61 DRAGON first_number=HIDDEN new_focus=DRAWN")

func _submit(board: Control, shown: Dictionary, state: Variant = null) -> void:
	var next: Dictionary = board.combat_state if state == null else state
	board.set_combat_state(next, board.move_tiles, board.attack_tiles, board.selected_tile,
		board.status_label, board.status_detail, board.exit_tiles, board.exit_icon_ids, shown, true)

func _send_focus_key() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_F13
	event.pressed = true
	root.push_input(event, true)

func _cost() -> Dictionary:
	var board: Control = evidence.board
	var samples: Dictionary = {"paint": [], "input": [], "submission": []}
	var font: Font = board.get_theme_default_font()
	var unit: Dictionary = battle()["enemies"][0]
	var key: String = "enemy_%d" % int(unit["id"])
	var layout: Dictionary = {"actor_key": key, "line_rects": [Rect2(0, 0, 1, 1)]}
	var shown: Dictionary = board.presentation.duplicate()
	var entry: Dictionary = Floats.damage_entry(unit["pos"], "−1", Color.WHITE, {"reaction_actor_key": key})
	var first: Dictionary = shown.merged({"floating_texts": Floats.animate_entries([entry], 0.0, false)}, true)
	var second: Dictionary = shown.merged({"floating_texts": Floats.animate_entries([entry], 0.1, false)}, true)
	var closed: Dictionary = board.get("_closed_enemy_move_text_keys") if board.has_method("reset_enemy_move_text_feedback") else {}
	var event := InputEventMouseMotion.new()
	event.relative = SAME_TILE_MOTION
	root.remove_meta("fel61_observer")
	for sample: int in range(COST_SAMPLES + 1):
		var start: int = Time.get_ticks_usec()
		for iteration: int in range(COST_ITERATIONS):
			board._draw_enemy_intent_layout(layout, font)
		_cost_sample(samples["paint"], sample, start, COST_ITERATIONS)
		start = Time.get_ticks_usec()
		for iteration: int in range(COST_INPUT_ITERATIONS):
			closed[key] = true
			board._input(event)
			closed.clear()
		_cost_sample(samples["input"], sample, start, COST_INPUT_ITERATIONS)
		start = Time.get_ticks_usec()
		for iteration: int in range(COST_SUBMISSION_ITERATIONS):
			_submit(board, first if iteration % 2 == 0 else second)
		_cost_sample(samples["submission"], sample, start, COST_SUBMISSION_ITERATIONS)
		_submit(board, shown)
		closed.clear()
	root.set_meta("fel61_observer", evidence)
	return samples

func _cost_sample(samples: Array, sample: int, start: int, iterations: int) -> void:
	if sample > 0: samples.append(float(Time.get_ticks_usec() - start) * 1000.0 / iterations)

func finish() -> void:
	combat = null
	root.remove_meta("fel61_observer")
	preload("res://scripts/presentation_clock.gd").release_shutdown_callables()
	print("FEL61 ROUTE RESULT: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
