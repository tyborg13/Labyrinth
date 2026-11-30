extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	quit(census(root))

static func census(owner: Node) -> int:
	var roster: Script = load("res://scripts/maquette_cutout_runtime/presentation.gd")
	var motion: Script = load("res://scripts/maquette_cutout_runtime/motion.gd")
	var loader: Script = load("res://scripts/asset_loader.gd")
	var counts := {"slots": 0, "exact": 0, "bad": 0, "actors": 0, "facings": 0}
	for type: String in roster.CREATURES:
		var renderer: Node = roster.renderer_script(type).new()
		owner.add_child(renderer)
		renderer.set_process(false)
		var before: int = counts["slots"]
		for face: String in renderer.rigs:
			var rig: Node2D = renderer.rigs[face]
			var clips: Dictionary = motion.data_for(rig.layout.merged({"motion_data":
				rig.base_path().path_join("compiled_motion.json")}, true)).get("clips", {})
			var first: int = counts["slots"]
			_check_rig(rig, clips, type, counts)
			if counts["slots"] > first: counts["facings"] += 1
		var slots: int = counts["slots"] - before
		if slots > 0: counts["actors"] += 1
		print("FEL43 CONTINUATION_ACTOR %s rigs=%d slots=%d" % [type, renderer.rigs.size(), slots])
		renderer.free()
	var hero: Node = load("res://scripts/protagonist_cutout/renderer.gd").new()
	var gear_path: String = load("res://scripts/protagonist_cutout/gear_visuals.gd").PATH
	var gear: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(gear_path))["items"]
	owner.add_child(hero)
	hero.set_process(false)
	for id: String in gear:
		hero.set_gear({gear[id]["slot"]: id})
		for rig: Node2D in hero.rigs.values():
			if rig.layout.has("clip_continuations") or rig.layout.has("gait_continuations"):
				_check_rig(rig, hero.motion_data()["clips"], "player/" + id, counts)
	hero.free()
	var ok: bool = counts["slots"] > 0 and counts["bad"] == 0
	print("FEL43 CONTINUATIONS build=%s cel=%s actors=%d facings=%d gear=%d slots=%d exact=%d failures=%d %s" %
		["editor" if OS.has_feature("editor") else "release", loader.CelLook.mode, counts["actors"], counts["facings"],
			gear.size(), counts["slots"], counts["exact"], counts["bad"], "PASS" if ok else "FAIL"])
	return int(not ok)

static func _check_rig(rig: Node2D, clips: Dictionary, label: String, counts: Dictionary) -> void:
	var gait: Dictionary = rig.layout.get("gait_continuations", {})
	var declared: Dictionary = rig.layout.get("clip_continuations", {})
	if gait.is_empty() and declared.is_empty(): return
	var parts: Dictionary = {}
	for part: Dictionary in rig.layout["parts"]: parts[part["name"]] = part
	for clip: String in clips:
		var recipes: Dictionary = {}
		for name: String in gait:
			var recipe: Dictionary = gait[name]
			if recipe["clips"].has(clip) if recipe.has("clips") else clips[clip].has("gait"): recipes[name] = recipe
		if not clips[clip].has("gait"): recipes.merge(declared.get(clip, {}), true)
		if recipes.is_empty(): continue
		var expected: Dictionary = {}
		for name: String in recipes:
			var part: Dictionary = parts[name]
			var node: Node2D = rig.get_node_or_null(NodePath(name))
			if node == null: node = rig.bones[part["bone"]].get_node(NodePath(name))
			var texture: Texture2D = node.get_meta("gait_original_texture") if node.has_meta("gait_original_texture") else node.get("texture")
			var image: Image = texture.get_image().duplicate()
			var donor: Texture2D = rig._texture(parts[recipes[name]["donor"]]["file"])
			var paint: Image = donor.get_image()
			for cell: Array in recipes[name]["texels"]:
				image.set_pixel(int(cell[0]), int(cell[1]), paint.get_pixel(int(cell[2]), int(cell[3])))
			expected[node] = image
		rig.apply_pose(clip, 0.30)
		var key: String = "continuation_texture_" + clip
		for node: Node2D in expected:
			counts["slots"] += 1
			var image: Image = expected[node]
			var texture: Texture2D = node.get_meta(key) if node.has_meta(key) else null
			var actual: Image = texture.get_image() if texture != null else null
			if actual != null and image.get_size() == actual.get_size() and image.get_format() == actual.get_format() and image.get_data() == actual.get_data():
				counts["exact"] += 1
			else:
				counts["bad"] += 1
				print("FEL43 CONTINUATION_MISMATCH %s/%s/%s/%s" % [label, rig.facing, clip, node.name])
