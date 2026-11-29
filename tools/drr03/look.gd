extends "res://tools/drr01/fight.gd"
## Use one verified fight fixture and advance the production dragon on a fixed clock.
const PROOF_OUTPUT: String = "user://probes/drr03"
const EFFECT_SEED: int = 42
const IDLE_SAMPLES: Dictionary = {0: "idle_0", 45: "idle_075", 90: "idle_150"}
const DRAW_FRAMES: int = 3

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dry = DisplayServer.get_name() == "headless"
	var reduced: bool = args.has("--reduced")
	_take = "rest_front" if reduced else "idle"
	var fixture: String = _arg(args, "--fixture")
	var proof: String = _arg(args, "--proof-out")
	if fixture.is_empty() or proof.is_empty():
		_fail("supply --fixture and --proof-out")
		return
	if _dry:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Progression.set_run_storage_path(fixture.path_join("current_run.save"))
	Progression.set_storage_path(fixture.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr03-capture.save")
	Progression.set_storage_path("user://drr03-capture-profile.json")
	_initial_hash = str(_base.get("inspection_fixture", {}).get("state_contract", {}).get("run_state_sha256", ""))
	if _initial_hash.is_empty() or _base.get("dragon_inspection", {}).get("id") != "iskaldra" or not await _mount(_fixture()):
		_fail("cannot mount the verified Iskaldra encounter")
		return
	var dragon: Node = _renderer()
	var fx = dragon.body_fx
	dragon.set_process(false)
	for frame: int in WAIT_FRAMES:
		if fx.bind_when_ready(): break
		await _frame()
	if fx.frames.is_empty() or fx._materials.is_empty():
		_fail("Iskaldra's glow materials did not bind")
		return
	_scene.process_mode = Node.PROCESS_MODE_DISABLED
	fx.set_state(false, false)
	fx.rng.seed = EFFECT_SEED
	var motion: Dictionary = {"direction": Vector2i.DOWN} if reduced else {}
	dragon.present(motion, reduced, true)
	var rows: Dictionary
	if reduced:
		rows["rest_reduced"] = await _sample("rest_reduced", dragon, fx, proof)
	else:
		for frame: int in range(IDLE_SAMPLES.keys().max() + 1):
			dragon.set("_idle_seconds", float(frame) / FPS)
			dragon.call("_apply_pose")
			if frame > 0: fx.on_board_frame(1.0 / FPS)
			if IDLE_SAMPLES.has(frame):
				var label: String = IDLE_SAMPLES[frame]
				rows[label] = await _sample(label, dragon, fx, proof)
	if rows.values().has({}):
		_fail("a fixed-look witness could not be recorded")
		return
	var file := FileAccess.open(proof.path_join("look.json"), FileAccess.WRITE)
	if file == null:
		_fail("could not write the fixed-look report")
		return
	file.store_string(JSON.stringify({"fixture_sha256": _initial_hash, "samples": rows}, "\t", true, true))
	file.close()
	print("DRR03 look %s %s PASS samples=%d" % ["headless" if _dry else "native", _take, rows.size()])
	quit()

func _sample(label: String, dragon: Node, fx: Node, proof: String) -> Dictionary:
	for frame: int in DRAW_FRAMES:
		await _frame()
	var snapshot: Dictionary = dragon.snapshot()
	if snapshot["clip"] != ("rest" if label == "rest_reduced" else "idle"):
		return {}
	snapshot.erase("texture_id")
	var cells: Array[Array]
	for cell: Vector2i in fx._cells:
		var point: Vector2 = fx._canvas_from_world * (Vector2(cell) * fx._board_cell)
		var color: Color = fx._cells[cell]
		cells.append([point.x, point.y, color.r, color.g, color.b, color.a])
	var masks: Dictionary
	for view: String in fx.frames:
		for surface: RefCounted in fx.frames[view]["surfaces"]:
			if surface.part.mask != null:
				var hash := HashingContext.new()
				hash.start(HashingContext.HASH_SHA256)
				hash.update(surface.part.mask.get_data())
				masks[surface.part.path] = hash.finish().hex_encode()
	var row: Dictionary = {"pose": snapshot, "bones": _bone_transforms(dragon), "time": fx.time,
		"glow": fx.level, "cell_rect_size": fx._canvas_from_world.basis_xform(fx._board_cell) if not cells.is_empty() else Vector2.ZERO,
		"cells": cells, "masks": masks}
	if not _dry:
		DirAccess.make_dir_recursive_absolute(PROOF_OUTPUT)
		var full: Image = _surface.get_texture().get_image()
		var composite: Image = fx._display.get_texture().get_image()
		var path: String = PROOF_OUTPUT.path_join(label + ".png")
		if full == null or full.get_size() != SIZE or full.save_png(path) != OK:
			return {}
		if composite == null or not composite.get_used_rect().has_area() or composite.save_png(proof.path_join(label + "_body.png")) != OK:
			return {}
		print(ProjectSettings.globalize_path(path))
	return row
