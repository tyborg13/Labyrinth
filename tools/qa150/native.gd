extends "res://tools/qa146/round2.gd"

const Bindings = preload("res://scripts/key_bindings.gd")
const HandInstances = preload("res://scripts/combat_hand_instances.gd")
const PROOF_SLOT: int = 2
const PROOF_FPS: int = 10
const PROOF_FRAMES_PER_SAMPLE: int = Plan.FPS / PROOF_FPS
const TOGGLE_CUES := ["empower.charge", "empower.uncharge", "empower.charge"]

var _sample: int = 0


func _run_special() -> bool:
	_case = {"fight": FIGHT, "size": HAND_SIZE, "interaction": "empower"}
	if not _movie or not await begin("keyboard"):
		_abort("Empower proof requires the fight 05 MovieWriter setup")
		return true

	# The existing QA-146 fixture puts a real Empower card into this fight.
	HandInstances.replace_at(_scene._combat_state["deck"], PROOF_SLOT, EMPOWER_CARD)
	_refresh_hand()
	await tick(SETTLE)
	var target: Card = _card(PROOF_SLOT)
	var events: Array[Dictionary]
	var bank: Node = _scene.get("_sfx_bank")
	bank.cue_requested.connect(func(cue: String, result: String) -> void:
		if cue in TOGGLE_CUES:
			events.append({"cue": cue, "result": result, "frame": Engine.get_process_frames()})
	)
	if not await _save_sample(): return true
	await tick(PROOF_FRAMES_PER_SAMPLE - 2)
	point(_world_point(target, Vector2(0.5, 0.5)))
	await tick()
	var moving: bool = _scene.hand_box.is_emphasis_moving()
	if not moving or _scene._hovered_card_index != PROOF_SLOT:
		_abort("first Empower press must target the hovered card during its glide")
		return true

	var seal: Control = target.get_node("EmpowerSeal")
	var samples: Array[Dictionary]
	var empower_key: Key = Bindings.physical_key(Bindings.EMPOWER)
	for index: int in range(TOGGLE_CUES.size()):
		var input_frame: int = Engine.get_process_frames()
		key(empower_key, true)
		var charged: bool = _scene._hand_card_empowered(PROOF_SLOT)
		var expected: bool = index % 2 == 0
		if (charged != expected or not seal.visible or bool(seal.get("charged")) != expected
			or _scene._hovered_card_index != PROOF_SLOT or events.size() != index + 1
			or events[index] != {"cue": TOGGLE_CUES[index], "result": "played", "frame": input_frame}):
			_abort("keyboard toggle %d did not change charge and start its cue on frame %d" % [index + 1, input_frame])
			return true
		key(empower_key, false)
		if not await _save_sample(): return true
		print("QA150 KEYBOARD press=%d frame=%d charged=%s cue=%s" % [index + 1, input_frame, charged, TOGGLE_CUES[index]])
		samples.append({"image": _sample, "frame": input_frame, "charged": charged, "cue": TOGGLE_CUES[index]})
		# _save_sample has already crossed the first rendered frame.
		await tick(PROOF_FRAMES_PER_SAMPLE - 1)
	if events.size() != TOGGLE_CUES.size():
		_abort("recorded extra toggle cues")
		return true
	_json(_output.path_join("empower.json"), {"card": target.card_id, "first_press_mid_glide": moving,
		"pointer": Observe.xy(_pointer), "sample_fps": PROOF_FPS, "presses": samples})
	print("QA150 %s keyboard=3/3 same_frame_sound=3/3 strip_fps=%d PASS" % [
		"NATIVE SMOKE" if _dry else "NATIVE", PROOF_FPS])
	return true


func _movie_sample() -> void:
	if not _dry:
		await RenderingServer.frame_post_draw


func _save_sample() -> bool:
	await tick()
	_sample += 1
	if _dry: return true
	var image: Image = _viewport.get_texture().get_image()
	if image == null or image.is_empty() or image.get_size() != Plan.SIZE:
		return _abort("Empower capture did not produce a 1920x1080 frame")
	var path: String = _output.path_join("empower-%02d.png" % _sample)
	if image.save_png(path) != OK: return _abort("could not save " + path)
	print(path)
	return true
