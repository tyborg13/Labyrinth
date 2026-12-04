extends SceneTree
## Compare the reward-reveal teardown on patch 14 and patch 15.

const Run = preload("res://scripts/run_engine.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Title = preload("res://tools/fix19/title_flow.gd")
const Seed := 16310
const WaitMsec := 12000

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	Store.set_storage_path("user://qa163-departure-profile.json")
	Store.set_run_storage_path("user://qa163-departure.save")
	Settings.set_storage_path("user://qa163-departure-settings.json")
	if DisplayServer.get_name() == "headless":
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	_run.call_deferred()

func _run() -> void:
	var scene: Node = load("res://scenes/run_scene.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var engine := Run.new()
	var run: Dictionary = engine.create_new_run(Seed, Store.default_data())
	for room: Dictionary in run["rooms"].values():
		if room.get("type") == "combat" and room.get("depth") == 1:
			run["current_room"] = room["coord"]
			break
	var metadata: Dictionary = Graph.room(run, run["current_room"])
	run["mode"] = "pre_battle"
	run["pre_battle_pending"] = true
	run["pre_battle_travel_dir"] = Vector2i.RIGHT
	run["current_room_layout"] = engine._display_layout_for_room(Seed, metadata, Vector2i.RIGHT)
	run = engine.begin_pre_battle_combat(run)
	var battle: Dictionary = run["combat_state"]
	for enemy: Dictionary in battle["enemies"]: enemy["hp"] = 0
	scene.call("_load_run_state", engine.finish_combat(run, battle))
	scene.call("_close_dialogue")
	var save_quit: bool = OS.get_cmdline_user_args().has("--save-quit")
	var deadline: int = Time.get_ticks_msec() + WaitMsec
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var banner: Control = scene.get("_relic_choice_banner")
		var alpha: float = banner.modulate.a
		if bool(scene.get("_reward_reveal_pending")) and not bool(scene.get("_frame_sliced_ui_refresh_active")) and alpha > 0.0 and alpha < 1.0:
			print("QA163 REWARD DEPARTURE seed=%d room=%s alpha=%.3f" % [Seed, metadata["coord"], alpha])
			if save_quit:
				await _quit_and_resume(scene)
				return
			current_scene = null
			scene.free()
			await process_frame
			await process_frame
			print("QA163 REWARD DEPARTURE freed=%s" % not is_instance_valid(scene))
			quit()
			return
	print("QA163 REWARD DEPARTURE reveal boundary not reached")
	quit(1)

func _quit_and_resume(scene: Node) -> void:
	var offered: Array = scene.get("_run_state").get("pending_reward", {}).get("cards", []).duplicate()
	scene.call("_on_save_and_quit_pressed")
	var title: Node = await Title.wait_for_scene(self, "main_menu.tscn")
	var checkpoint: Dictionary = Store.load_checkpoint_for_resume()
	var disk_cards: Array = checkpoint.get("pending_reward", {}).get("cards", [])
	var pressed: bool = await Title.continue_from_title(self, title) if is_instance_valid(title) else false
	var resumed: Node = await Title.wait_for_scene(self, "run_scene.tscn") if pressed else null
	var state: Dictionary = resumed.get("_run_state") if is_instance_valid(resumed) else {}
	var cards: Array = state.get("pending_reward", {}).get("cards", [])
	var ok: bool = state.get("mode") == "reward" and not offered.is_empty() and offered == disk_cards and offered == cards
	print("QA163 REWARD CONTINUE mode=%s cards=%d durable=%s same_offer=%s" % [
		state.get("mode"), cards.size(), not checkpoint.is_empty(), ok])
	quit(0 if ok else 1)
