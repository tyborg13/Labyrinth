extends "res://tools/dfx02/native_capture.gd"

const DFX03_CASES: Dictionary = {
	"vyraketh": "cinder_breath",
	"zekarion": "storm_lash",
	"iskaldra": "whiteout_lance",
	"tharokh": "bedrock_breath",
	"noctyrax": "starless_breath",
	"vaeloryx": "skyhook",
}
const ALPHA_WITNESS_FRAMES: int = FPS * IdleSeconds

func _take() -> void:
	_dragon_id = _arg("--dragon")
	_run_path = _arg("--out")
	_plan = OS.get_cmdline_user_args().has("--dry-run")
	if not DFX03_CASES.has(_dragon_id) or _run_path.is_empty():
		_fail("Supply --dragon and a case output directory.")
		return
	ApprovedFx.include_held(PackedStringArray([_dragon_id]))
	if OS.get_environment("LABYRINTH_CEL_LOOK") != "all":
		_fail("DFX-03 capture requires LABYRINTH_CEL_LOOK=all.")
		return
	if _plan:
		_install_plan_clock()
	elif DisplayServer.get_name() == "headless" or Engine.get_write_movie_path().is_empty() or Clock._read_movie_fps() != FPS:
		_fail("Use native.sh for the fixed-rate native renderer.")
		return
	_case = DFX03_CASES[_dragon_id]
	_output = _run_path
	if DirAccess.make_dir_recursive_absolute(_output) != OK:
		_fail("Could not create output directory.")
		return
	if not await _enter_fight(false): return
	var stats: Dictionary = await _record_fight()
	if _failed: return
	if not _plan:
		if not await _check_native_alpha(): return
		stats["rig_alpha_paired_frames"] = ALPHA_WITNESS_FRAMES
	await _leave_fight()
	if not await _enter_fight(true): return
	if not await _record_reduced(): return
	await _leave_fight()
	var path: String = _output.path_join("take.json")
	var report := FileAccess.open(path, FileAccess.WRITE)
	if report == null:
		_fail("Could not write " + path)
		return
	report.store_string(JSON.stringify(stats, "\t"))
	report.close()
	print(path)
	print("DFX-03 %s %s: PASS %s" % ["DRY RUN" if _plan else "NATIVE", _dragon_id, JSON.stringify(stats)])
	quit()

func _check_native_alpha() -> bool:
	var actor: Node = _renderer()
	if not is_instance_valid(actor):
		_fail("The boss left the board before the live alpha witness.")
		return false
	actor.set_process(false)
	var fx: FxLayer = actor.body_fx
	var body: Texture2D = actor.texture()
	var composite: Texture2D = actor.body_fx_display_texture(body)
	fx.rng.seed = ProofSeed
	fx.reset_particles()
	var saw_difference: bool = false
	for frame: int in ALPHA_WITNESS_FRAMES:
		fx.on_board_frame(1.0 / FPS)
		RenderingServer.canvas_item_set_visible(fx._display.particles, true)
		fx._display.render_target_update_mode = SubViewport.UPDATE_ONCE
		await _presented_frame()
		var body_on: PackedByteArray = _texture_bytes(body)
		if not saw_difference and not fx._cells.is_empty():
			var visible: PackedByteArray = _texture_bytes(composite)
			saw_difference = not visible.is_empty() and visible != body_on
		RenderingServer.canvas_item_set_visible(fx._display.particles, false)
		fx._display.render_target_update_mode = SubViewport.UPDATE_ONCE
		await _presented_frame()
		var body_off: PackedByteArray = _texture_bytes(body)
		if body_off.is_empty() or body_on != body_off or body_off != _texture_bytes(composite):
			_fail("Live body RGBA or the clean display copy changed at alpha witness frame %d." % (frame + 1))
			return false
	if not saw_difference:
		_fail("The display composite never showed a particle.")
		return false
	print("DFX-03 LIVE RIG ALPHA %s: PASS (%d paired frames)" % [_dragon_id, ALPHA_WITNESS_FRAMES])
	return true

static func _texture_bytes(texture: Texture2D) -> PackedByteArray:
	var image: Image = texture.get_image()
	return image.get_data() if image != null else PackedByteArray()
