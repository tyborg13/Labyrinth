extends "res://tools/fel82/driver.gd"
## One 60 fps take. Frame offsets are measured from the ready combat view.

const Clock = preload("res://scripts/presentation_clock.gd")
const FPS := 60
const TAKE_FRAMES := 5 * FPS
const SELECT_FRAME := 8
const EMPTY_HOVER_FRAME := 16
const DESTINATION_HOVER_FRAME := 40
const ENEMY_HOVER_FRAME := 59
const STRIKE_FRAME := 78

func _run() -> void:
	var check_only: bool = OS.get_cmdline_user_args().has("--dry-run")
	var headless: bool = DisplayServer.get_name() == "headless"
	if check_only != headless or OS.get_environment("LABYRINTH_CEL_LOOK") != "all" or (
		not check_only and (Engine.get_write_movie_path().is_empty() or Clock.fixed_fps() != FPS or Cel._files.is_empty())
	):
		await _finish("use LABYRINTH_CEL_LOOK=all and a windowed Movie Maker run, or --dry-run headless")
		return
	if headless: Clock.use_headless_fixed_fps(FPS)
	var base: Dictionary = await _start()
	if base.is_empty():
		await _finish("movie fixture setup")
		return
	if not dry: _show_canvas()
	var card: String = CASES[0]["card"]
	var near: Vector2i = CASES[0]["near"]
	var enemy_hp: int = _enemy_hp(scene._combat_state)
	if not await _load(base, card):
		await _finish("Sidestep Slash movie fixture")
		return
	var start: int = Engine.get_process_frames()
	await _frame(start + SELECT_FRAME)
	await scene._on_card_pressed(0)
	await _frame(start + EMPTY_HOVER_FRAME)
	_hover(Fixture.FAR)
	await _frame(start + DESTINATION_HOVER_FRAME)
	if not _check(_hint_faded_in(), "movie label has fully faded in"):
		await _finish("movie label")
		return
	_hover(near)
	if _hint_visible():
		await _finish("movie label persisted after leaving the empty tile")
		return
	await _frame(start + ENEMY_HOVER_FRAME)
	_hover(Fixture.ENEMY)
	await _frame(start + STRIKE_FRAME)
	_commit(Fixture.ENEMY)
	await _frame(start + TAKE_FRAMES)
	# Follow-through can outlast the first visible strike. Allow both render
	# modes to settle and check the published combat result and released lock.
	if not await _wait(_strike_at_rest.bind(near, enemy_hp)):
		await _finish("movie strike did not settle")
		return
	print("FEL82 MOVIE SETUP: PASS dry_run=%s frames=%d fps=%d" % [dry, Engine.get_process_frames() - start, FPS])
	await _finish("")

func _strike_at_rest(tile: Vector2i, enemy_hp: int) -> bool:
	return play_finished and not scene._animation_lock and scene._selected_card_index < 0 and (
		scene._combat_state["player"]["pos"] == tile and _enemy_hp(scene._combat_state) < enemy_hp
	)

func _show_canvas() -> void:
	# Movie Writer reads the root viewport. Show the exact native backing used
	# by the still probe without scaling or adding content over the game.
	var screen := TextureRect.new()
	screen.texture = canvas.get_texture()
	screen.size = Vector2(SIZE)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(screen)

func _frame(goal: int) -> void:
	while Engine.get_process_frames() < goal: await process_frame
