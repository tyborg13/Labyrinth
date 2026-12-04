extends SceneTree
## Without a renderer, verify exact state and census coverage. With a native
## renderer, take the same checks before saving one complete RunScene PNG.

const Sweep = preload("res://tools/encounter_sweep.gd")
const Host = preload("res://tools/fel90/scene.gd")
const ReadBoard = preload("res://tools/fel90/read_board.gd")
const Records = preload("res://tools/fel90/records.gd")
const CardDrag = preload("res://scripts/card_drag_play_rules.gd")
const HoverRegressions = preload("res://tools/fel90/hover_regressions.gd")
const ZoneStyle = preload("res://scripts/threat_zone_style.gd")
const CASE_COUNT := 12
const NATIVE_SETTLE_SECONDS := 0.75
const EXPECTED_HERO_ISOLATION := {
	"s16-f10-t03": ["enemy_1", "enemy_2", "enemy_3", "enemy_5"],
	"s08-f08-t02": ["enemy_1", "enemy_2", "enemy_3"],
	"s05-f09-t03": ["enemy_1", "enemy_2", "enemy_3"],
}
const AIM_CHECK_CASE := "s16-f10-t03"
const INVALID_TILE := Vector2i(-1, -1)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var dry: bool = args.has("--dry-run")
	var hover_player: bool = args.has("--hover-player")
	var check_regressions: bool = args.has("--check-hover-regressions")
	var headless: bool = DisplayServer.get_name() == "headless"
	var output: String = Sweep.option(args, "--output", "")
	var file := FileAccess.open_compressed(Sweep.option(args, "--cases", "res://tools/fel90/cases.bin"), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var census: Variant = JSON.parse_string(FileAccess.get_file_as_string(Sweep.option(args, "--census", "res://tools/fel90/states.json")))
	if headless != dry or (not dry and output.is_empty()) or OS.get_environment("LABYRINTH_CEL_LOOK") != "all":
		_fail("use --dry-run with headless, or --output DIR with native, and set LABYRINTH_CEL_LOOK=all")
		return
	if check_regressions and not (dry and hover_player):
		_fail("--check-hover-regressions requires --dry-run --hover-player")
		return
	if file == null or not census is Dictionary:
		_fail("could not read ranked cases or census")
		return
	var bundle: Variant = file.get_var()
	file.close()
	if not bundle is Array or bundle.size() != CASE_COUNT or census.get("worst", []).size() != CASE_COUNT:
		_fail("expected exactly 12 ranked cases")
		return
	var requested: Array[int]
	if args.has("--case-numbers"):
		for number: String in Sweep.option(args, "--case-numbers", "").split(","):
			if not number.is_valid_int() or int(number) < 1 or int(number) > CASE_COUNT:
				_fail("--case-numbers requires comma-separated ranks from 1 to %d" % CASE_COUNT)
				return
			requested.append(int(number))
	if not dry and DirAccess.make_dir_recursive_absolute(output) != OK:
		_fail("could not create " + output)
		return
	var expected: Dictionary
	for row: Dictionary in census["states"]: expected[row["id"]] = row["coverage"]
	var host := Host.new()
	var first_rank: int = 1 if requested.is_empty() else requested.min()
	if not await host.mount(self, bundle[first_rank - 1]["run"], check_regressions):
		_fail("could not mount RunScene")
		return
	var applied: int = 0
	for i: int in bundle.size():
		if not requested.is_empty() and not requested.has(i + 1): continue
		var entry: Dictionary = bundle[i]
		var id: String = entry["id"]
		var run: Dictionary = entry["run"]
		if id != census["worst"][i] or not expected.has(id):
			_fail("ranked case differs from census: " + id)
			return
		if not await host.install(run, run["combat_state"], true) or not await host.install(run, entry["turn"], false):
			_fail("state or viewport differs: " + id)
			return
		if not dry:
			await create_timer(NATIVE_SETTLE_SECONDS).timeout
			await RenderingServer.frame_post_draw
		var coverage: Dictionary = ReadBoard.coverage(host.board)
		if JSON.parse_string(Records.as_json(coverage)) != expected[id]:
			_fail("coverage differs: " + id)
			return
		var hover_log: String = ""
		if hover_player:
			if not await _check_player_hover(host, i + 1, entry, dry): return
			hover_log = " isolated=%s" % JSON.stringify(host.board.presentation["isolated_enemy_actor_keys"])
		print("FEL90 CASE %02d %s state=applied coverage=equal owner_tiles=%d%s" % [i + 1, id, coverage["owners"].size(), hover_log])
		if check_regressions:
			var failure: String = await HoverRegressions.check_case(host, id, entry["turn"]["player"]["pos"], EXPECTED_HERO_ISOLATION.get(id, []))
			if not failure.is_empty():
				_fail(failure)
				return
		if hover_player and dry and id == AIM_CHECK_CASE:
			if not await _check_aim_hover(host, entry["turn"]["player"]["pos"]): return
		if not dry:
			var image: Image = host.canvas.get_texture().get_image()
			var png: String = output.path_join("case-%02d.png" % (i + 1))
			if image == null or image.get_size() != Host.VIEW or image.save_png(png) != OK:
				_fail("invalid capture " + png)
				return
			print(ProjectSettings.globalize_path(png))
		applied += 1
	await host.clear()
	print("FEL90 %s PASS cases=%d state=applied coverage=equal view=1920x1080 ui_scale=1.0 cel=all%s" % [
		"DRY RUN" if dry else "NATIVE CAPTURE", applied, " hover=player" if hover_player else ""])
	quit()

func _check_player_hover(host: RefCounted, rank: int, entry: Dictionary, dry: bool) -> bool:
	var tile: Vector2i = entry["turn"]["player"]["pos"]
	await host.hover_tile(tile)
	if not dry:
		await create_timer(ZoneStyle.ISOLATION_SECONDS).timeout
		await RenderingServer.frame_post_draw
	var shown: Dictionary = host.board.presentation
	if host.scene.get("_hovered_board_tile") != tile or not shown.has("isolated_enemy_actor_keys"):
		_fail("case %02d did not process the hero hover at %s" % [rank, tile])
		return false
	var keys: Array = shown["isolated_enemy_actor_keys"]
	var id: String = entry["id"]
	if EXPECTED_HERO_ISOLATION.has(id) and keys != EXPECTED_HERO_ISOLATION[id]:
		_fail("case %02d %s isolated %s, expected %s" % [rank, id, keys, EXPECTED_HERO_ISOLATION[id]])
		return false
	return true

func _check_aim_hover(host: RefCounted, tile: Vector2i) -> bool:
	var scene: Node = host.scene
	var hand: Array = scene.get("_combat_state")["deck"]["hand"]
	for index: int in hand.size():
		var options: Dictionary = scene.call("_card_play_options_for_index", index)
		if not CardDrag.preview_requires_target(options.get("play", {})): continue
		await host.settle()
		await scene.call("_on_card_pressed", index)
		if not scene.call("_targeted_card_aiming_active"):
			await scene.call("_on_cancel_requested")
			continue
		await host.hover_tile(INVALID_TILE)
		if scene.get("_hovered_board_tile") != INVALID_TILE:
			_fail("%s could not clear hover before aiming at the hero tile" % AIM_CHECK_CASE)
			return false
		await host.hover_tile(tile)
		var shown: Dictionary = host.board.presentation
		var keys: Variant = shown.get("isolated_enemy_actor_keys")
		var aiming: bool = scene.call("_targeted_card_aiming_active")
		if not aiming or shown.get("hover_owner_tile") != tile or keys != []:
			_fail("%s card target step at %s: card=%s targeting=%s hover=%s isolated=%s" % [
				AIM_CHECK_CASE, tile, hand[index], aiming, shown.get("hover_owner_tile"), keys])
			return false
		print("FEL90 AIM %s card=%s targeting=active isolated=%s" % [AIM_CHECK_CASE, hand[index], JSON.stringify(keys)])
		await scene.call("_on_cancel_requested")
		return true
	_fail("%s has no active card target step from hand %s" % [AIM_CHECK_CASE, hand])
	return false

func _fail(message: String) -> void:
	push_error("FEL90 CAPTURE: " + message)
	quit(1)
