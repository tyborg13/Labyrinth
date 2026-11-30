extends RefCounted

## Copy existing, density-treated edge texels for gait playback or an explicitly
## declared clip. Rest/idle retain the original texture; skin fields never change.
## A gait recipe's optional "clips" list replaces gait-only playback (rr-22);
## "clip_continuations" declares per-clip recipes (rr-21) and wins on overlap.
const Motion = preload("motion.gd")
const RECIPIENTS := &"_continuation_recipients"

# Called when the rig's final construction step finishes. A covered renderer
# is ready for adoption only after both rigs own their drawable clip textures.
static func prepare(rig: Node2D) -> void:
	if not rig.layout.has("gait_continuations") and not rig.layout.has("clip_continuations"): return
	var parts: Dictionary = {}
	for part: Dictionary in rig.layout["parts"]: parts[part["name"]] = part
	var recipients: Dictionary = {}
	var images: Dictionary = {}
	var proof: bool = rig.get_meta("gait_proof_checks", false)
	var data: Dictionary = Motion.data_for(rig.layout.merged({"motion_data": rig.base_path().path_join("compiled_motion.json")}, true))
	var clips: Dictionary = data.get("clips", {})
	for clip: String in clips:
		var active: Dictionary = _recipes(rig, clips[clip].has("gait"), clip)
		for name: String in active:
			var part: Dictionary = parts[name]
			var node: Node2D = rig.get_node_or_null(NodePath(name))
			if node == null: node = rig.bones[part["bone"]].get_node(NodePath(name))
			var original: Texture2D = node.get("texture")
			var recipe: Dictionary = active[name]
			var donor: Texture2D = rig._texture(parts[recipe["donor"]]["file"])
			var source: Image = _source_pixels(original, images)
			var paint: Image = _source_pixels(donor, images)
			if source == null or paint == null: continue
			var image: Image = continuation_pixels(source, paint, recipe["texels"], proof)
			var continuation := ImageTexture.create_from_image(image)
			load("res://scripts/board_occlusion_alpha.gd").SourceImages.register_snapshot(continuation, image)
			node.set_meta("gait_original_texture", original)
			node.set_meta("continuation_texture_" + clip, continuation)
			recipients[name] = node
	rig.set_meta(RECIPIENTS, recipients)
	if proof: rig.set_meta(&"_continuation_proof_prepared", true)

static func _recipes(rig: Node2D, gait: bool, clip: String) -> Dictionary:
	var active: Dictionary = {}
	for name: String in rig.layout.get("gait_continuations", {}):
		var recipe: Dictionary = rig.layout["gait_continuations"][name]
		if (recipe["clips"].has(clip) if recipe.has("clips") else gait): active[name] = recipe
	if not gait: active.merge(rig.layout.get("clip_continuations", {}).get(clip, {}), true)
	return active

static func apply(rig: Node2D, _gait: bool, clip: String = "") -> void:
	# Isolated art witnesses substitute their source texture after construction.
	if rig.get_meta("gait_proof_checks", false) and not rig.has_meta(&"_continuation_proof_prepared"):
		prepare(rig)
	if not rig.has_meta(RECIPIENTS): return
	var key: String = "continuation_texture_" + clip
	for node: Node2D in (rig.get_meta(RECIPIENTS) as Dictionary).values():
		var texture: Texture2D = node.get_meta(key) if node.has_meta(key) else node.get_meta("gait_original_texture")
		if node.get("texture") != texture: node.set("texture", texture)

static func continuation_pixels(source: Image, paint: Image, texels: Array, proof: bool) -> Image:
	var image: Image = source.duplicate()
	copy_texels(image, paint, texels, 0, texels.size(), proof)
	return image

static func copy_texels(image: Image, paint: Image, texels: Array, from: int, to: int, proof: bool) -> void:
	for index: int in range(from, to):
		var texel: Array = texels[index]
		var colour: Color = Color.YELLOW if proof else paint.get_pixel(int(texel[2]), int(texel[3]))
		image.set_pixel(int(texel[0]), int(texel[1]), colour)

static func _source_pixels(texture: Texture2D, images: Dictionary) -> Image:
	if texture == null: return null
	if images.has(texture): return images[texture]
	# Resolve at call time to keep the rig and board source scripts independent.
	var pixels: Image = load("res://scripts/board_occlusion_alpha.gd").cpu_texture_source(texture)
	if pixels == null and DisplayServer.get_name() == "headless": pixels = texture.get_image()
	images[texture] = pixels
	return pixels
