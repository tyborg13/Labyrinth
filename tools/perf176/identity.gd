extends "res://tools/perf175/identity.gd"
## Keep the inherited route and x-ray witnesses and also record CPU mask bytes.

const MAP_FRAME_WALL_USEC := 16667

func align_campfire() -> void:
	CaptureClock.begin(_tree.host)
	if _native:
		for frame: int in ALIGN_FRAMES: await _tree.boundary()

func record(label: String, witness: Dictionary = {}) -> bool:
	var overlay: Node = _tree.host.board_view._occlusion_silhouettes
	var occupancy: Array[Dictionary]
	var standing: Array[Dictionary]
	var bonfire: Dictionary
	for source: Dictionary in overlay.latest_sources:
		var mask: Dictionary = _mask_bytes(source)
		occupancy.append(mask)
		if source.get("prop_kind") == "campfire_bonfire":
			var texture: AtlasTexture = source.get("mask_texture") as AtlasTexture
			if texture != null: bonfire = {"region": str(texture.region), "mask": mask}
	for prop: Dictionary in overlay._unit_attack_prop_masks:
		standing.append(_mask_bytes(prop.get("coverage_source", {})))
	for object: Dictionary in overlay._object_standing_cache.values():
		standing.append(_mask_bytes(object["source"]))
	if label == "campfire" and bonfire.is_empty(): return _tree.reject("Missing bonfire frame in occlusion")
	if label == "campfire":
		var sheet: Dictionary = campfire_sheet(overlay)
		if sheet["available"] and sheet["adopted"] != 1:
			return _tree.reject("Map entry did not adopt the prepared sheet: %s" % sheet)
		witness["sheet"] = sheet
		print("PERF176 CAMPFIRE MAP WITNESS ", JSON.stringify(sheet))
	witness["occupancy"] = occupancy
	witness["standing"] = standing
	witness["bonfire"] = bonfire
	witness["fill_atlas"] = _atlas_digest(overlay, "_fill_atlas")
	witness["edge_atlas"] = _atlas_digest(overlay, "_edge_atlas")
	return super.record(label, witness)

static func campfire_sheet(overlay: Node) -> Dictionary:
	var alpha: RefCounted = overlay.alpha_masks
	if not "campfire_adoptions" in alpha: return {"available": false}
	var backing: Texture2D
	for source: Dictionary in overlay.latest_sources:
		if source.get("prop_kind") != "campfire_bonfire": continue
		var frame: AtlasTexture = source.get("mask_texture") as AtlasTexture
		if frame != null: backing = frame.atlas
		break
	var payload: RefCounted = backing.get_meta(&"_bonfire_texture_payload") if backing != null and backing.has_meta(&"_bonfire_texture_payload") else null
	return {"available": true, "adopted": alpha.campfire_adoptions,
		"fallback_crops": alpha.campfire_fallback_crops, "adopted_file": alpha.campfire_adopted_file,
		"loader_file": payload.file if payload != null else "",
		"backing": backing.get_class() if backing != null else ""}

static func suspend_before_draw(scene: Node) -> void:
	scene.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	await scene.get_tree().process_frame
	var assets: Script = load("res://scripts/asset_loader.gd")
	var texture: Texture2D = assets.load_texture("res://assets/art/tiles/campfire_bonfire_idle.png")
	var payload: RefCounted = assets.bonfire_payload(texture)
	scene.set_meta(&"perf176_suspend_released_sheet", payload != null and payload._direct_pixels == null)
	scene.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)

static func reselect_campfire(tree: SceneTree, destination: Vector2i) -> bool:
	var map: Control = tree.host._large_map_view
	map.activate_room(destination)
	await tree.boundary()
	var generation: int = map._activation_generation
	map._layout_nodes()
	if map._activation_generation == generation or map.activation_coord == destination:
		return tree.reject("Resize did not cancel the first campfire activation")
	map.activate_room(destination)
	await tree.boundary()
	if map.activation_coord != destination or map._activation_generation == generation:
		return tree.reject("Re-selection did not start a new activation")
	print("PERF176 MAP RESELECT PASS: same coordinate received a new activation")
	return true

static func _mask_bytes(source: Dictionary) -> Dictionary:
	var mask: Dictionary = source.get("mask", {})
	if mask.is_empty(): return {}
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(mask["bits"])
	return {"size": str(mask["size"]), "sha256": hash.finish().hex_encode()}
