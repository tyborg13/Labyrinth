extends SceneTree

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Attacks = preload("res://scripts/board_occlusion_unit_attacks.gd")
const Hero = preload("res://scripts/protagonist_cutout/renderer.gd")
const Warden = preload("res://scripts/stone_warden_cutout/renderer.gd")
const Crawler = preload("res://scripts/crawler_cutout/renderer.gd")
const Gaoler = preload("res://assets/units/chainbound_gaoler_cutout/renderer.gd")
const Stalker = preload("res://assets/units/gloam_stalker_cutout/renderer.gd")
const Dragon = preload("res://scripts/vaeloryx_cutout/renderer.gd")
const Guardian = preload("res://scripts/guardian_cutout/renderer.gd")
const ROOM_FRAME_LIMIT := 1200
const ANCESTRY_SAMPLES := 2500

var _failures: int

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	if "--room" in arguments:
		await _room("--guardian" in arguments)
		quit()
		return
	if "--ancestry-cost" in arguments:
		_ancestry_cost()
		quit()
		return
	if "--texels" in arguments:
		_alpha_queries()
		quit(int(_failures != 0))
		return
	_gear()
	_order()
	_held_walk()
	_ancestry()
	_external_consumer()
	print("FEL43 V2R2_REPRO checks=5 failures=%d %s" % [_failures, _status(_failures == 0)])
	quit(int(_failures > 0))

func _gear() -> void:
	var actor := Hero.new()
	root.add_child(actor)
	actor.set_process(false)
	var raster := Alpha.ActionRaster.new()
	raster.collect_cells = true
	actor.set_gear({"weapon": "war_maul", "offhand": "ward_kite"})
	actor.present({"clip": "attack", "phase": 0.3, "direction": Vector2i.DOWN}, false)
	raster.capture(actor.viewport, actor.rigs[actor.facing])
	var first: Array = raster._textures.keys()
	actor.set_gear({"weapon": "sawtooth_knife", "offhand": "parrying_dagger"})
	actor.present({"clip": "attack", "phase": 0.3, "direction": Vector2i.DOWN}, false)
	raster.capture(actor.viewport, actor.rigs[actor.facing])
	var current := {}
	_texture_ids(actor.viewport, current)
	var dropped: int
	var retained: int
	for id: int in first:
		if current.has(id): continue
		dropped += 1
		retained += int(raster._textures.has(id))
	_report("gear replaced=%d retained=%d" % [dropped, retained], dropped > 0 and retained == 0)
	actor.free()

func _texture_ids(node: Node, ids: Dictionary) -> void:
	if (node is Sprite2D or node is Polygon2D) and node.texture != null:
		ids[node.texture.get_instance_id()] = true
	for child: Node in node.get_children(): _texture_ids(child, ids)

func _order() -> void:
	var front := {"order": Vector3i(8, 2, 0), "index": 0, "source": {"tile": Vector2i.ONE}, "moving": true}
	var back := {"order": Vector3i(8, 1, 2), "index": 2, "source": {"tile": Vector2i.ONE}, "moving": true}
	var behind_sibling := {"order": Vector3i(8, 2, -1), "index": 3, "source": {"tile": Vector2i.ONE}, "moving": true}
	var parent: bool = Attacks._draws_in_front(front, back)
	var sibling: bool = Attacks._draws_in_front(front, behind_sibling)
	_report("painter_order parent=%s sibling=%s" % [parent, sibling], parent and sibling)

func _held_walk() -> void:
	var actor := Hero.new()
	root.add_child(actor)
	actor.set_process(false)
	actor.present({"clip": "walk", "phase": 0.25, "direction": Vector2i.DOWN}, false)
	var rig: Node2D = actor.rigs[actor.facing]
	var first: Array = Sources.BodyAtlas.raster_stamp({"renderer": actor})
	rig.self_modulate.a = 0.0
	var second: Array = Sources.BodyAtlas.raster_stamp({"renderer": actor})
	_report("held_walk revision=%s to=%s" % [first.back(), second.back()],
		first.back() != second.back() and first[2] == second[2])
	actor.free()

func _ancestry() -> void:
	var view := SubViewport.new()
	root.add_child(view)
	var parent := Node2D.new()
	parent.modulate.a = 0.25
	view.add_child(parent)
	var sprite := Sprite2D.new()
	view.add_child(sprite)
	var inputs := Sources.RasterInputs.new()
	inputs.refresh(view, null)
	var first: int = inputs.revision
	sprite.reparent(parent, false)
	inputs.refresh(view, null)
	_report("reparent revision=%d to=%d" % [first, inputs.revision], first != inputs.revision)
	view.free()

func _ancestry_cost() -> void:
	var actor := Hero.new()
	root.add_child(actor)
	actor.set_process(false)
	var inputs := Sources.RasterInputs.new()
	inputs.refresh(actor.viewport, actor)
	var started: int = Time.get_ticks_usec()
	for sample: int in ANCESTRY_SAMPLES: inputs.refresh(actor.viewport, actor)
	print("FEL43 ANCESTRY_COST samples=%d mean_usec=%.3f revision=%d" %
		[ANCESTRY_SAMPLES, float(Time.get_ticks_usec() - started) / ANCESTRY_SAMPLES, inputs.revision])
	actor.free()

func _external_consumer() -> void:
	var original := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; uniform sampler2D body_holes;"
	original.shader = shader
	var texture := Texture2DRD.new()
	original.set_shader_parameter("body_holes", texture)
	var sprite := Sprite2D.new()
	sprite.material = original.duplicate()
	root.add_child(sprite)
	original.set_shader_parameter("body_holes", null)
	var masks := Sources.HoleMasks.new()
	var guard: bool = masks.has_method("_has_external_mask_consumer")
	var found: bool
	var cleared: bool
	if guard:
		found = masks.call("_has_external_mask_consumer", root, texture)
		sprite.free()
		cleared = not masks.call("_has_external_mask_consumer", root, texture)
	else:
		root.add_child(masks)
		masks._spare_r8[Vector2i(16, 16)] = [texture]
		masks._spare_texels = 256
		found = masks._take_r8(Vector2i(16, 16)) != texture
		sprite.free()
		masks._spare_r8[Vector2i(16, 16)] = [texture]
		masks._spare_texels = 256
		cleared = masks._take_r8(Vector2i(16, 16)) == texture
	masks.free()
	_report("duplicated_material detected=%s cleared=%s" % [found, cleared], found and cleared)

func _alpha_queries() -> void:
	var rgba := PackedByteArray([0, 0, 0, 0, 204, 187, 255, 0])
	for value: int in 256:
		rgba[7] = value
		var image := Image.create_from_data(2, 1, false, Image.FORMAT_RGBA8, rgba)
		var sample: Image = image.get_region(Rect2i(1, 0, 1, 1))
		var used: bool = sample.get_used_rect().has_area()
		var opaque: bool = sample.detect_alpha() == Image.ALPHA_NONE and sample.get_data()[3] != 254
		if used == (value != 0) and opaque == (value == 255): continue
		_failures += 1
		print("FEL43 PREP_ALPHA_QUERY value=%d used=%s opaque=%s" % [value, used, opaque])
	print("FEL43 PREP_ALPHA_QUERIES values=256 mismatches=%d %s" % [_failures, _status(_failures == 0)])

func _room(guardian: bool) -> void:
	var raster := Alpha.ActionRaster.new()
	raster.collect_cells = true
	var actors: Dictionary
	for spec: Array in [["hero", Hero], ["warden", Warden], ["crawler", Crawler],
		["gaoler", Gaoler], ["stalker_1", Stalker], ["stalker_2", Stalker],
		["guardian", Guardian] if guardian else ["dragon", Dragon]]:
		var actor: Node = spec[1].new()
		if actor is Guardian: (actor as Guardian).character_id = "craghide"
		root.add_child(actor)
		actor.set_process(false)
		actors[spec[0]] = actor
		raster.call("queue_preparation", actor)
	var frames: int
	var started: int = Time.get_ticks_usec()
	while raster.call("prepare_frame") and frames < ROOM_FRAME_LIMIT:
		frames += 1
		if "--trace-prep" in OS.get_cmdline_user_args() and frames % 10 == 0 and "source_images" in raster:
			var stages: Array
			for owner: RefCounted in raster._warm_owners.values():
				if owner.queued: stages.append([owner.next, owner.work.size(), owner.proofs.size()])
			var jobs: RefCounted = raster.get("source_images")
			print("FEL43 ROOM_QUEUE frame=%d usec=%d pending=%d stages=%s" %
				[frames, Time.get_ticks_usec() - started, jobs.pending.size(), stages])
		await process_frame
	for kind: String in actors:
		var actor: Node = actors[kind]
		var owners: Dictionary = raster._texture_owners.get(actor.get_instance_id(), {})
		var bytes: int
		for id: int in owners: bytes += raster._textures[id]["bytes"]
		print("FEL43 PREP_ROOM actor=%s images=%d bytes=%d" % [kind, owners.size(), bytes])
	print("FEL43 PREP_ROOM full_room unique_images=%d bytes=%d frames=%d" %
		[raster._textures.size(), raster._cached_image_bytes, frames])
	if "source_images" in raster:
		var images: RefCounted = raster.get("source_images")
		print("FEL43 PREP_ROOM cache_payload=%d" % [images.cached_bytes + images.other_bytes])
	for actor: Node in actors.values(): actor.free()
	print("FEL43 PREP_ROOM after_exit images=%d bytes=%d" % [raster._textures.size(), raster._cached_image_bytes])

func _report(label: String, passed: bool) -> void:
	_failures += int(not passed)
	print("FEL43 V2R2_REPRO %s %s" % [label, _status(passed)])

static func _status(passed: bool) -> String:
	return "PASS" if passed else "FAIL"
