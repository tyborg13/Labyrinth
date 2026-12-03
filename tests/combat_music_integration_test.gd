extends SceneTree

const Biomes = preload("res://scripts/biome_library.gd")
const MusicLibrary = preload("res://scripts/music_library.gd")
const ProgressionStore = preload("res://scripts/progression_store.gd")
const RunEngine = preload("res://scripts/run_engine.gd")
const RunSfxLibrary = preload("res://scripts/run_sfx_library.gd")
const Sections = preload("res://scripts/section_map_graph.gd")
const SettingsStore = preload("res://scripts/settings_store.gd")

const WORLDSPINE_TRACK_ID: String = "combat.under_the_worldspine"
const RIME_TRACK_ID: String = "combat.rime_across_the_floor"
const EXPECTED_BIOME_TRACKS: Dictionary = {
	"tharokh": WORLDSPINE_TRACK_ID,
	"iskaldra": RIME_TRACK_ID,
	"vyraketh": "combat.embers_underfoot",
	"vaeloryx": "combat.the_long_draught",
	"zekarion": "combat.charged_stone",
	"noctyrax": "combat.the_last_mile_down",
}
const CAPTURE_SEED: int = 82271
const CAPTURE_SIZE := Vector2i(1920, 1080)
const CAPTURE_UI_SCALE: float = 1.0
const CAPTURE_SECONDS: float = 12.0
const CAPTURE_OUTPUT: String = "user://probes/mus-03c"

var _failures: Array[String] = []

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	if OS.get_cmdline_user_args().has("--capture-biome-music"):
		await _capture_biome_music()
		_finish("BIOME MUSIC CAPTURE")
		return
	var run_scene: PackedScene = load("res://scenes/run_scene.tscn")
	_assert(run_scene != null, "Run scene should load for combat-music integration proof")
	if run_scene == null:
		_finish()
		return
	var instance: Node = run_scene.instantiate()
	root.add_child(instance)
	await process_frame
	var boss_entry: Dictionary = MusicLibrary.entry_for_context("combat", {
		"type": "boss",
		"boss_id": "zekarion"
	})
	_assert(str(boss_entry.get("id", "")) == str(MusicLibrary.DRAGON_THEME_TRACK_IDS["zekarion"]), "Dragon boss combat should use its own theme before terminal defeat")
	var death_entry: Dictionary = MusicLibrary.entry_for_context("defeat", {
		"type": "boss",
		"boss_id": "zekarion"
	})
	var death_path: String = str(death_entry.get("path", ""))
	_assert(str(death_entry.get("id", "")) == MusicLibrary.CHOPIN_DEATH_TRACK_ID, "Defeat mode should override even boss combat with the Chopin death route")
	_assert(death_path == "res://assets/audio/music/chopin_op35_funeral_march_death_loop.ogg", "Defeat mode should select the promoted Chopin asset")
	_assert(FileAccess.get_sha256(death_path) == "f005bda46c395579b32f0afeb749b5e16775efa2ecee5203e2a4bacd872b2569", "The live death route should use the exact owner-approved v05 Ogg")
	_assert(bool(death_entry.get("loop", false)), "The death route should request native looping")
	var entry: Dictionary = MusicLibrary.entry_for_context(RunEngine.MODE_PRE_BATTLE, {
		"type": "combat",
		"element": "fire"
	})
	instance.call("_play_music", entry)
	await process_frame
	var player: AudioStreamPlayer = instance.get("_music_player") as AudioStreamPlayer
	_assert(str(instance.get("_active_music_id")) == MusicLibrary.TURNING_KEY_TRACK_ID, "Live run scene should activate the Turning Key track in ordinary pre-battle")
	_assert(player != null, "Live run scene should create a music player")
	if player != null:
		_assert(player.bus == SettingsStore.MUSIC_BUS, "Turning Key playback should use the Music bus")
		_assert(player.playing, "Turning Key playback should start in the live run scene")
		_assert(player.stream is AudioStreamOggVorbis, "Live Turning Key playback should use the imported Ogg stream")
		if player.stream is AudioStreamOggVorbis:
			var ogg_stream: AudioStreamOggVorbis = player.stream as AudioStreamOggVorbis
			_assert(ogg_stream.loop, "Live Turning Key Ogg stream should loop natively")
			_assert(ogg_stream.get_length() > 47.9 and ogg_stream.get_length() < 48.1, "Live Turning Key Ogg should retain the verified 48-second duration")
		var combat_stream: AudioStream = player.stream
		player.volume_db = -5.5
		var player_death_units: Array[Dictionary] = []
		player_death_units.append({"role": "player"})
		var enemy_death_units: Array[Dictionary] = []
		enemy_death_units.append({"role": "enemy"})
		instance.set("_committed_run_state_override", {"mode": "combat"})
		instance.call("_start_terminal_defeat_music_if_needed", player_death_units)
		_assert(str(instance.get("_active_music_id")) == MusicLibrary.TURNING_KEY_TRACK_ID, "Nonterminal player defeat should not replace combat music")
		instance.set("_committed_run_state_override", {"mode": "defeat"})
		instance.call("_start_terminal_defeat_music_if_needed", enemy_death_units)
		_assert(str(instance.get("_active_music_id")) == MusicLibrary.TURNING_KEY_TRACK_ID, "Enemy defeat should not start death music in a terminal state")
		instance.set("_committed_run_state_override", {})
		instance.set("_run_state", {
			"mode": "combat",
			"current_room": Vector2i.ZERO,
			"rooms": {"0,0": {"type": "combat"}},
			"combat_state": {}
		})
		var lethal_combat_state: Dictionary = {
			"player": {"hp": 0, "max_hp": 24, "pos": Vector2i(2, 4)},
			"enemies": [{"id": 1, "type": "crawler", "hp": 14, "max_hp": 14, "pos": Vector2i(3, 4)}],
			"room_type": "combat",
			"grid": [],
			"terrain": [],
			"traps": [],
			"loot": []
		}
		instance.call("_start_terminal_defeat_music_if_needed", player_death_units, lethal_combat_state)
		_assert(str(instance.get("_active_music_id")) == MusicLibrary.CHOPIN_DEATH_TRACK_ID, "Terminal player death should reserve the Chopin route as soon as the death animation starts")
		_assert(player.stream == combat_stream, "Combat music should remain attached while its outgoing fade begins")
		var death_transition: Tween = instance.get("_music_tween") as Tween
		_assert(death_transition != null and death_transition.is_valid(), "Terminal player death should schedule the fade-out, stream swap, and fade-in as one transition")
		await create_timer(0.7).timeout
		_assert(player.stream is AudioStreamOggVorbis, "The death transition should switch to the promoted Chopin Ogg after combat fades out")
		if player.stream is AudioStreamOggVorbis:
			var death_stream: AudioStreamOggVorbis = player.stream as AudioStreamOggVorbis
			_assert(death_stream.loop, "The live death-screen Ogg should loop natively")
			_assert(death_stream.get_length() > 29.0 and death_stream.get_length() < 29.2, "The live death-screen Ogg should retain the verified 29-second loop")
		_assert(player.playing, "Chopin playback should continue through the defeat recap")
		await create_timer(1.3).timeout
		_assert(absf(player.volume_db - -7.0) < 0.15, "The death track should complete its gentle fade-in at the configured level")
		instance.call("_play_music", entry)
		await process_frame
		_assert(str(instance.get("_active_music_id")) == MusicLibrary.TURNING_KEY_TRACK_ID, "Leaving defeat mode should replace death music with the next context route")
		instance.call("_shutdown_audio")
		_assert(not player.playing and player.stream == null, "Leaving the run scene should stop and release death music")
	await _check_stingers(instance)
	_check_stinger_mix(instance)
	await _check_biome_routing(instance)
	instance.call("_shutdown_audio")
	instance.queue_free()
	await process_frame
	_finish()

func _check_biome_routing(instance: Node) -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var biome_arg: int = args.find("--biome")
	if biome_arg >= 0 and biome_arg + 1 < args.size() and args[biome_arg + 1] == "iskaldra":
		_check_biome_route(instance, "tharokh", "combat", [], RIME_TRACK_ID, true, "Command-line Iskaldra override in Tharokh's section")
		instance.call("_shutdown_audio")
	Biomes.set_inspection_override("")
	var player: AudioStreamPlayer = _check_biome_route(instance, "tharokh", "combat", [], WORLDSPINE_TRACK_ID, true, "Tharokh normal fight")
	if player != null:
		var playback: AudioStreamPlayback = player.get_stream_playback()
		await process_frame
		_check_biome_route(instance, "tharokh", "combat", [], WORLDSPINE_TRACK_ID, true, "Next Tharokh normal fight", Vector2i.RIGHT)
		_assert(playback != null and player.get_stream_playback() == playback, "Consecutive fights in one biome should keep the same playback")
	for biome_id: String in EXPECTED_BIOME_TRACKS:
		var track_id: String = EXPECTED_BIOME_TRACKS[biome_id]
		_check_biome_route(instance, biome_id, "combat", [], track_id, true, "%s normal fight" % biome_id)
		var entry: Dictionary = MusicLibrary.entry(track_id)
		var stream: AudioStreamOggVorbis = load(entry["path"]) as AudioStreamOggVorbis
		_assert(stream != null and stream.loop, "%s should import as a looping Ogg" % track_id)
		_assert(entry.get("loop") == true and entry.get("volume_db") == -5.5, "%s should use the biome combat mix" % track_id)
	_check_biome_route(instance, "tharokh", "guardian", [], MusicLibrary.THORNS_TRACK_ID, true, "Guardian in Tharokh's section")
	_check_biome_route(instance, "iskaldra", "boss", [{"type": "iskaldra"}], "boss.iskaldra_rime_tyrant", true, "Dragon in Iskaldra's section")
	_check_biome_route(instance, "tharokh", "combat", [], MusicLibrary.ASHEN_PURSUIT_TRACK_ID, false, "Sections disabled")
	Biomes.set_inspection_override("iskaldra")
	_check_biome_route(instance, "tharokh", "combat", [], RIME_TRACK_ID, true, "Iskaldra override in Tharokh's section")
	Biomes.set_inspection_override("")

func _check_biome_route(instance: Node, section_boss: String, room_type: String, enemies: Array, track_id: String, sections_enabled: bool, label: String, coord: Vector2i = Vector2i.ZERO) -> AudioStreamPlayer:
	var room: Dictionary = {"type": room_type, "section_index": 0}
	var state: Dictionary = {
		"mode": "combat",
		"current_room": coord,
		"rooms": {Sections.key(coord): room},
		"map_sections": [{"boss_id": section_boss}],
	}
	if sections_enabled:
		state["section_map_version"] = Sections.VERSION
	instance.set("_run_state", state)
	instance.set("_combat_state", {"room_type": room_type, "enemies": enemies})
	instance.call("_update_music_for_context", room)
	_assert(str(instance.get("_active_music_id")) == track_id, "%s should use %s" % [label, track_id])
	return instance.get("_music_player") as AudioStreamPlayer

func _capture_biome_music() -> void:
	var biome_id: String = Biomes.inspection_override()
	var track_id: String = str(MusicLibrary.BIOME_COMBAT_TRACK_IDS.get(biome_id, ""))
	if track_id.is_empty():
		_assert(false, "Capture needs --biome with a combat music route")
		return
	var settings: Dictionary = SettingsStore.default_settings()
	settings["display_mode"] = SettingsStore.DISPLAY_WINDOWED
	settings["ui_scale"] = CAPTURE_UI_SCALE
	settings["mute_in_background"] = false
	_assert(SettingsStore.save_settings(settings), "Save isolated capture settings")
	root.content_scale_size = CAPTURE_SIZE
	root.size = CAPTURE_SIZE
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(CAPTURE_SIZE)
	var engine := RunEngine.new()
	var state: Dictionary = engine.create_new_run(CAPTURE_SEED, ProgressionStore.default_data())
	for destination: Vector2i in engine.available_moves(state):
		if engine.room_metadata(state, destination).get("type") == "combat":
			state = engine.move_to_pre_battle(state, destination)
			break
	if state.get("mode") != RunEngine.MODE_PRE_BATTLE:
		_assert(false, "Capture seed should provide an opening normal fight")
		return
	var instance: Node = load("res://scenes/run_scene.tscn").instantiate()
	root.add_child(instance)
	current_scene = instance
	await process_frame
	instance.call("_load_run_state", state)
	var music_bus: int = AudioServer.get_bus_index(SettingsStore.MUSIC_BUS)
	_assert(music_bus >= 0, "Capture needs the Music bus")
	if music_bus < 0:
		return
	var recorder := AudioEffectRecord.new()
	var effect_index: int = AudioServer.get_bus_effect_count(music_bus)
	AudioServer.add_bus_effect(music_bus, recorder)
	recorder.set_recording_active(true)
	await instance.call("_on_pre_battle_start_pressed")
	await create_timer(CAPTURE_SECONDS).timeout
	recorder.set_recording_active(false)
	var recording: AudioStreamWAV = recorder.get_recording()
	AudioServer.remove_bus_effect(music_bus, effect_index)
	var run_state: Dictionary = instance.get("_run_state")
	var board: Node = instance.get_node("BoardUnderlay/CombatBoard")
	var player: AudioStreamPlayer = instance.get("_music_player")
	_assert(run_state.get("mode") == "combat" and board.get("_biome_id") == biome_id, "Capture must show combat in the requested biome")
	_assert(is_equal_approx(root.content_scale_factor, CAPTURE_UI_SCALE), "Capture must use 100% UI scale")
	_assert(instance.get("_active_music_id") == track_id and player != null and player.playing, "Capture must play " + track_id)
	var output: String = ProjectSettings.globalize_path(CAPTURE_OUTPUT)
	_assert(DirAccess.make_dir_recursive_absolute(output) == OK, "Create capture output directory")
	var audio_path: String = output.path_join(biome_id + ".wav")
	_assert(recording != null and recording.get_length() >= CAPTURE_SECONDS and recording.save_to_wav(audio_path) == OK, "Save the recorded Music bus")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		_assert(image != null and image.get_size() == CAPTURE_SIZE and image.save_png(output.path_join(biome_id + ".png")) == OK, "Save the 1920×1080 combat frame")
	print(output)
	instance.call("_shutdown_audio")
	instance.queue_free()
	await process_frame

func _check_stingers(instance: Node) -> void:
	_assert(MusicLibrary.dragon_in_fight({"type": "guardian", "boss_id": "ashen_reaver"}, {}).is_empty(), "Guardians should not count as dragon fights")
	_assert(MusicLibrary.dragon_in_fight({"type": "combat"}, {"enemies": [{"type": "noctyrax"}]}) == "noctyrax", "A dragon enemy should be found from the combat roster")
	var duck: AudioEffectAmplify = SettingsStore.music_duck_effect()
	_assert(duck != null and is_equal_approx(duck.volume_db, 0.0), "The music duck should rest at unity before a stinger")
	var boss_length: float = float(instance.call("_play_sfx", RunSfxLibrary.entry(RunSfxLibrary.STINGER_BOSS_DEFEATED_ID)))
	_assert(boss_length > 6.0 and boss_length < 7.5, "The boss-defeated stinger should play its full fanfare")
	var stacked_length: float = float(instance.call("_play_sfx", RunSfxLibrary.entry(RunSfxLibrary.STINGER_LEVEL_UP_ID)))
	_assert(is_zero_approx(stacked_length), "A second stinger should not stack on a fanfare that is still sounding")
	await create_timer(0.35).timeout
	if duck != null:
		_assert(absf(duck.volume_db - -9.0) < 0.2, "The score should dip beneath a stinger, got %.2f dB" % duck.volume_db)
	instance.call("_shutdown_audio")
	if duck != null:
		_assert(is_equal_approx(duck.volume_db, 0.0), "Leaving the run scene should restore the score to unity")
	var level_length: float = float(instance.call("_play_sfx", RunSfxLibrary.entry(RunSfxLibrary.STINGER_LEVEL_UP_ID)))
	_assert(level_length > 2.5 and level_length < 4.5, "After audio shutdown a new stinger should be free to play")
	instance.call("_shutdown_audio")

func _check_stinger_mix(instance: Node) -> void:
	var settings: Dictionary = SettingsStore.default_settings()
	settings["ui_volume"] = 0.0
	SettingsStore.apply_audio_settings(settings)
	var boss: Dictionary = RunSfxLibrary.entry(RunSfxLibrary.STINGER_BOSS_DEFEATED_ID)
	instance.call("_play_sfx", boss)
	var boss_bus: StringName
	for player: AudioStreamPlayer in instance.get("_sfx_players"):
		if player.playing and player.get_meta("sfx_id", "") == RunSfxLibrary.STINGER_BOSS_DEFEATED_ID:
			boss_bus = player.bus
	_assert(boss_bus == SettingsStore.SFX_BUS and int(instance.get("_music_stinger_until_msec")) > 0, "Boss fanfare stays audible through dry Sound effects and ducks music at 0% Interface")
	settings["sfx_volume"] = 0.0
	SettingsStore.apply_audio_settings(settings)
	instance.call("_on_settings_changed", settings)
	var fade: Tween = instance.get("_music_duck_tween")
	_assert(fade == null or not fade.is_valid(), "Muting Sound effects during a fanfare releases the score")
	instance.call("_shutdown_audio")
	instance.call("_play_sfx", boss)
	fade = instance.get("_music_duck_tween")
	_assert(fade == null or not fade.is_valid(), "The boss fanfare does not duck music when Sound effects is muted upstream")
	instance.call("_shutdown_audio")
	settings["sfx_volume"] = SettingsStore.SILENT_VOLUME_LINEAR * 2.0
	SettingsStore.apply_audio_settings(settings)
	instance.call("_play_sfx", boss)
	fade = instance.get("_music_duck_tween")
	_assert(fade == null or not fade.is_valid(), "Cue and accumulated bus gain can silence the fanfare without the mute flag")
	instance.call("_shutdown_audio")
	settings["sfx_volume"] = 1.0
	settings["master_volume"] = 0.0
	SettingsStore.apply_audio_settings(settings)
	instance.call("_play_sfx", boss)
	fade = instance.get("_music_duck_tween")
	_assert(fade == null or not fade.is_valid(), "The boss fanfare does not duck music when Master is muted")
	instance.call("_shutdown_audio")
	SettingsStore.apply_audio_settings(SettingsStore.default_settings())

func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)

func _finish(label: String = "COMBAT MUSIC INTEGRATION TEST") -> void:
	if _failures.is_empty():
		print(label + ": PASS")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("%s: FAIL (%d failures)" % [label, _failures.size()])
	quit(1)
