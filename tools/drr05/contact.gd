extends RefCounted

const Board = preload("res://scripts/combat_board_view.gd")
const DRAGON_PAWS := ["foot_near", "foot_far", "talon_near", "talon_far"]
const HERO_FEET := ["foot_l", "foot_r"]
const WHELP_PAWS := ["foot_fore_near", "foot_fore_far", "foot_hind_near", "foot_hind_far"]
const WHELP_TILE := Vector2i(2, 4)
const WHELP_ID := 905
const SIZE := Vector2i(1920, 1080)

func run(host: SceneTree, args: PackedStringArray, dragon_paws: Array = DRAGON_PAWS) -> Dictionary:
	var dragon: String = host.call("_arg", args, "--dragon")
	var script_path: String = host.call("_arg", args, "--rest-proof-script")
	var proof: Script = load(script_path.get_base_dir().path_join("geometry.gd"))
	var scene: Control = host.get("_scene")
	var board: Board = scene.get("board_view")
	var directory: String = str(host.call("_arg", args, "--take-result")).get_base_dir()
	var actor: Dictionary = proof.unit(board, dragon)
	var hero: Dictionary = proof.unit(board, "player")
	if actor.is_empty() or hero.is_empty():
		return {}
	var former_mode: Node.ProcessMode = scene.process_mode
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	var dragon_row: Dictionary = await _capture(host, board, actor, dragon_paws, proof, directory, "dragon")
	var hero_row: Dictionary = await _capture(host, board, hero, HERO_FEET, proof, directory, "hero")
	scene.process_mode = former_mode
	if dragon_row.is_empty() or hero_row.is_empty():
		return {}
	var state: Dictionary = (scene.get("_combat_state") as Dictionary).duplicate(true)
	var whelp: Dictionary = {"id": WHELP_ID, "type": "rime_whelp", "pos": WHELP_TILE,
		"hp": 1, "max_hp": 1, "intent": {}, "footprint": Vector2i.ONE}
	state["enemies"].append(whelp)
	scene.call("_render_board_state", state, {}, true)
	await host.call("_frame")
	await host.call("_frame")
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	var whelp_unit: Dictionary = proof.unit(board, "rime_whelp")
	var whelp_row: Dictionary = {}
	if not whelp_unit.is_empty():
		whelp_row = await _capture(host, board, whelp_unit, WHELP_PAWS, proof, directory, "whelp")
	scene.process_mode = former_mode
	if whelp_row.is_empty():
		return {}
	return {"dragon": dragon_row, "hero": hero_row, "whelp": whelp_row}

func _capture(host: SceneTree, board: Board, actor: Dictionary, paw_names: Array, proof: Script, directory: String, label: String) -> Dictionary:
	var body: Control = board.find_child("UnitBody_" + str(actor["key"]), true, false)
	var renderer: Node = board.unit_cutout_renderer(actor)
	if not is_instance_valid(renderer) or not is_instance_valid(body) or not body.is_visible_in_tree():
		return {}
	var view: String = renderer.get("facing")
	var rig: Node2D = renderer.rigs[view]
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var center: Vector2 = board._unit_center(actor)
	var rect: Rect2 = board._unit_texture_draw_rect(actor, center)
	var screen_origin: Vector2 = transform * rect.position
	var screen_size: Vector2 = transform.basis_xform(rect.size)
	var viewport: SubViewport = renderer.get("viewport")
	if not bool(host.get("_dry")):
		var silhouette: Image = (renderer.call("texture") as Texture2D).get_image()
		if silhouette == null or silhouette.is_empty() or silhouette.save_png(directory.path_join(label + "_alpha.png")) != OK:
			return {}
	var definitions: Dictionary = {}
	var layout: Dictionary = rig.get("layout")
	for part: Dictionary in layout["parts"]:
		if not paw_names.has(part["name"]):
			continue
		var joint: String = part["bone"]
		definitions[part["name"]] = {"path": rig.call("_resolve", part["file"]), "bone": joint,
			"offset": part["offset"], "bind": layout["joints"][joint]["position"]}
	if definitions.size() != paw_names.size():
		return {}
	_save(host, label + "_contact")
	body.hide()
	await host.call("_frame")
	_save(host, label + "_clear")
	body.show()
	await host.call("_frame")
	var row: Dictionary = {
		"view": view, "mirrored": renderer.get("mirrored"), "parts": definitions, "pose": proof.bones(rig),
		"rect": [screen_origin.x, screen_origin.y, screen_size.x, screen_size.y],
		"scale": screen_size.x / viewport.size.x, "center": proof.pair(transform * center)
	}
	if label != "dragon":
		return row
	var texture: Texture2D = board._unit_hud_anchor_texture(actor)
	var neutral: Rect2 = board._unit_draw_rect_for_texture(actor, center, texture)
	row["shadow_polygons"] = proof.shadow_polygons(board, actor, texture, neutral, transform)
	row["diamond"] = proof.diamond(board, actor, actor["pos"], transform)
	for part: Dictionary in layout["parts"]:
		if part["name"] == "tail":
			var joint: String = part["bone"]
			definitions["tail"] = {"path": rig.call("_resolve", part["file"]), "bone": joint,
				"offset": part["offset"], "bind": layout["joints"][joint]["position"]}
	# The existing neutral texture shadow gets its own matched sample, with
	# the proof-only mesh-cache override disabling just this capsule.
	var contact: RefCounted = body.get("_unit_ground_contact")
	var meshes: Dictionary = contact.get("meshes")
	var unit_type: String = actor["type"]
	var had_mesh: bool = meshes.has(unit_type)
	var prior: Dictionary = meshes.get(unit_type, {})
	var sizes: Dictionary = {}
	var body_rect: Rect2 = board._unit_draw_rect(actor)
	sizes[body_rect.size] = null
	meshes[unit_type] = {view: sizes}
	body.queue_redraw()
	await host.call("_frame")
	await host.call("_frame")
	_save(host, "dragon_texture_shadow")
	if had_mesh:
		meshes[unit_type] = prior
	else:
		meshes.erase(unit_type)
	body.queue_redraw()
	return row

func _save(host: SceneTree, name: String) -> void:
	if bool(host.get("_dry")):
		return
	var surface: SubViewport = host.get("_surface")
	var image: Image = surface.get_texture().get_image()
	host.call("_save", image, name)
