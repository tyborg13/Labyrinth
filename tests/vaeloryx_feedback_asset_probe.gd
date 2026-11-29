extends SceneTree

## Current feedback-case/production comparison, including fractional root
## translations and mirrored views. The legacy v01 probe remains historical.
const ProductionRig = preload("res://scripts/vaeloryx_cutout/rig.gd")
const CaseRig = preload("res://tools/cutout_pipeline/rig.gd")
const Silhouette = preload("res://tests/helpers/silhouette_match.gd")
const CASE_PATH: String = "res://experiments/cutouts/vaeloryx/v03/cutout.json"
const SHIPPED_REST: String = "res://assets/units/vaeloryx_cutout/%s/rest.png"
const OUTPUT: String = "user://probes/vaeloryx_feedback_assets"
var _errors: Array[String]

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		_check_headless_rest()
		return
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var actual: SubViewport = _viewport()
	var expected: SubViewport = _viewport()
	var records: Array[Dictionary]
	var rest_matches: Dictionary = {}
	var prepare_bake: bool = OS.get_environment("LABYRINTH_VAEL_PREPARE_REST_BAKE") == "1"
	for facing: String in ["front", "rear"]:
		var production := ProductionRig.new()
		production.facing = facing
		actual.add_child(production)
		_check(production.load_rig(), "Production loads " + facing)
		var reference := CaseRig.new()
		expected.add_child(reference)
		_check(reference.configure(CASE_PATH), "v03 case loads")
		_check(reference.set_facing(facing), "Case facing loads")
		for mirrored: bool in [false, true]:
			production.position = Vector2(383, 128) if mirrored else Vector2(128, 128)
			reference.position = production.position
			production.scale = Vector2(-1, 1) if mirrored else Vector2.ONE
			reference.scale = production.scale
			for clip: String in ["rest", "idle", "walk", "dive", "gale", "pull", "guard"]:
				var phases := PackedFloat32Array([0.0]) if clip == "rest" else PackedFloat32Array([0.0, 0.25, 0.42, 11.0/24.0, 0.5, 0.556493506493506, 0.75, 1.0])
				for index: int in range(phases.size()):
					var phase: float = phases[index]
					production.apply_pose(clip, phase)
					reference.apply_pose(clip, phase)
					await process_frame
					await process_frame
					await RenderingServer.frame_post_draw
					var painted: Image = actual.get_texture().get_image()
					var label: String = "%s_%s_%s_%02d" % [facing, "mirror" if mirrored else "direct", clip, index]
					_check(Silhouette.same_silhouette(painted, expected.get_texture().get_image()), label + " production keeps the case silhouette (paint is density-treated)")
					var bounds: Rect2i = painted.get_used_rect()
					_check(bounds.position.x >= 3 and bounds.position.y >= 3 and bounds.end.x <= 509 and bounds.end.y <= 509, label + " canvas bounds")
					painted.save_png(OUTPUT.path_join(label + ".png"))
					records.append({"label": label, "phase": phase, "bounds": [bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y]})
					if clip == "rest" and not mirrored:
						var native_rest: Image = painted.get_region(Rect2i(128, 128, 255, 255))
						native_rest.save_png(OUTPUT.path_join(facing + "_rest.png"))
						var shipped: Image = Image.load_from_file(SHIPPED_REST % facing)
						rest_matches[facing] = native_rest.get_data() == shipped.get_data()
						if not prepare_bake or facing == "rear":
							_check(rest_matches[facing], facing + " shipped rest equals current native assembly")
		production.free()
		reference.free()
	var report := FileAccess.open(OUTPUT.path_join("comparison.json"), FileAccess.WRITE)
	# Count attempted native silhouette comparisons; ok reports whether all checks passed.
	report.store_string(JSON.stringify({"ok": _errors.is_empty(), "native_silhouette_comparisons": records.size(), "records": records, "rest_bake_preparation": prepare_bake, "rest_matches_shipped": rest_matches, "errors": _errors}, "\t"))
	report.close()
	actual.free()
	expected.free()
	for error: String in _errors:
		push_error(error)
	print("Saved " + ProjectSettings.globalize_path(OUTPUT))
	print("VAELORYX FEEDBACK ASSET PROBE: " + ("PASS" if _errors.is_empty() else "FAIL"))
	quit(0 if _errors.is_empty() else 1)

func _check_headless_rest() -> void:
	var reference := CaseRig.new()
	root.add_child(reference)
	_check(reference.configure(CASE_PATH), "v03 case loads")
	for facing: String in ["front", "rear"]:
		var production := ProductionRig.new()
		production.facing = facing
		root.add_child(production)
		var loaded: bool = production.load_rig() and reference.set_facing(facing)
		_check(loaded, facing + " loads both rest rigs")
		if loaded:
			production.apply_pose("rest", 0.0)
			reference.apply_pose("rest", 0.0)
			var expected: Image = _compose_bind(reference)
			var actual: Image = _compose_bind(production)
			_check(Silhouette.same_silhouette(actual, expected), facing + " production matches v03 bind silhouette")
			if facing == "front":
				var shipped: Image = Image.load_from_file(SHIPPED_REST % facing)
				shipped.convert(Image.FORMAT_RGBA8)
				_check(Silhouette.same_silhouette(actual, shipped), "front production matches the staged rest silhouette")
			else:
				# The historical rear was baked by the renderer. Its exact
				# readback check remains in the native path above.
				var rear_rest: String = reference.call("_resolve", reference.layout["rest_source"])
				_check(FileAccess.get_sha256(rear_rest) == FileAccess.get_sha256(SHIPPED_REST % facing),
					"v03 rear rest retains the shipped rear baseline")
		production.free()
	reference.free()
	for error: String in _errors:
		push_error(error)
	print("VAELORYX FEEDBACK ASSET PROBE: %s (headless rest alpha, v03 and shipped rests)" %
		("PASS" if _errors.is_empty() else "FAIL"))
	quit(0 if _errors.is_empty() else 1)

func _compose_bind(rig: Node2D) -> Image:
	# Headless has no viewport readback. Rest bone transforms are the
	# bind transforms, so compose the loaded textures in bind coordinates.
	var canvas := Image.create_empty(255, 255, false, Image.FORMAT_RGBA8)
	var parts: Array = rig.get("layout")["parts"].duplicate()
	parts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("z_index", 0)) < int(b.get("z_index", 0)))
	for part: Dictionary in parts:
		var texture: Texture2D = rig.call("_texture", part["file"])
		var paint: Image = texture.get_image()
		paint.convert(Image.FORMAT_RGBA8)
		var offset: Array = part["offset"]
		canvas.blend_rect(paint, Rect2i(Vector2i.ZERO, paint.get_size()), Vector2i(offset[0], offset[1]))
	return canvas

func _viewport() -> SubViewport:
	var canvas := SubViewport.new()
	canvas.size = Vector2i(512, 512)
	canvas.transparent_bg = true
	canvas.disable_3d = true
	canvas.world_2d = World2D.new()
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	return canvas

func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
