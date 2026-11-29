extends RefCounted

const Actor = preload("res://scripts/actor_presentation.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Geometry = preload("res://tools/drr05/geometry.gd")
const Catalog = preload("res://scripts/game_data.gd")
const OUTLINE = preload("res://scripts/board_unit_team_outlines.gd")
const NEIGHBOURHOOD := Vector2i(3, 3)
const NEIGHBOURHOOD_ORIGIN := Vector2i(-1, -1)
const DRAW_FRAMES := 3

func run(host: SceneTree, args: PackedStringArray) -> Dictionary:
	var fit_path: String = host.call("_arg", args, "--fit")
	var fit: Variant = JSON.parse_string(FileAccess.get_file_as_string(fit_path))
	if not fit is Dictionary or not fit.has("A") or not fit.has("B"):
		return {}
	var dragon: String = fit["dragon"]
	var scene: Control = host.get("_scene")
	var board: Board = scene.get("board_view")
	var actor: Dictionary = Geometry.unit(board, dragon)
	if actor.is_empty() or not _matches(fit["A"], dragon):
		return {}
	# Strip the hero's board presentation from the mounted fixture. The live
	# scene, room envelope, tile projection and encounter HUD stay mounted.
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	var state: Dictionary = board.combat_state.duplicate(true)
	state["player"]["hp"] = 0
	board.set_combat_state(state, [], [], Vector2i(-1, -1), board.status_label,
		board.status_detail, board.exit_tiles, board.exit_icon_ids, board.presentation)
	if not Geometry.unit(board, "player").is_empty() or board._visible_units().size() != 1:
		return {}
	actor = Geometry.unit(board, dragon)
	var renderer: Node = board.unit_cutout_renderer(actor)
	if not is_instance_valid(renderer):
		return {}
	var origin: Vector2i = actor["pos"]
	var xform: Transform2D = board.get_global_transform_with_canvas()
	var polygon: Array = Geometry.diamond(board, actor, origin, xform)
	var neighbourhood: Array = Geometry.tile_union(board, origin + NEIGHBOURHOOD_ORIGIN, NEIGHBOURHOOD, xform)
	var profile_script: GDScript = Actor
	var production_source: String = profile_script.source_code
	var rows: Dictionary = {}
	for option: String in ["A", "B"]:
		if option == "B":
			if not _load_alternative(profile_script, production_source, fit[option], dragon):
				return {}
		var verdict: String = "PASS" if bool(fit[option]["pass"]) else "FAIL"
		for view: String in ["front", "rear"]:
			renderer.set("facing", view)
			renderer.set("mirrored", false)
			renderer.call("_apply_pose")
			board._queue_actor_paint_redraw(actor)
			for frame: int in DRAW_FRAMES:
				await host.call("_frame")
			var actual_polygon: Array = Geometry.diamond(board, actor, origin, board.get_global_transform_with_canvas())
			if actual_polygon != polygon or not is_equal_approx(board._unit_art_scale(actor), float(fit[option]["scale"])):
				return {}
			if renderer.call("snapshot")["clip"] != "rest":
				return {}
			var witness: Dictionary = _witness(host, board, actor, renderer, xform, option, view)
			if witness.is_empty():
				return {}
			rows[option + "_" + view] = witness
			print("DRR05 STILL %s %s scale=%.2f fit=%s same_camera=PASS actors=1" % [
				option, view, board._unit_art_scale(actor), verdict])
	profile_script.source_code = production_source
	if profile_script.reload(true) != OK:
		return {}
	Catalog.enemies()[dragon]["art_scale"] = Actor.art_scale(dragon)
	return {"frames": rows.size(), "stills": rows, "diamond": polygon, "neighbourhood": neighbourhood,
		"option_b_pass": fit["B"]["pass"]}

func _matches(option: Dictionary, dragon: String) -> bool:
	if not is_equal_approx(Actor.art_scale(dragon), float(option["scale"])):
		return false
	for view: String in ["front", "rear"]:
		var anchor: Array = option["views"][view]["anchor"]
		if not Actor.floor_anchor(dragon, view).is_equal_approx(Vector2(float(anchor[0]), float(anchor[1]))):
			return false
	return true

func _load_alternative(script: GDScript, source: String, option: Dictionary, dragon: String) -> bool:
	var front: Array = option["views"]["front"]["anchor"]
	var rear: Array = option["views"]["rear"]["anchor"]
	var front_height: float = Actor.height_above_floor(dragon, "front") + float(front[1]) - Actor.floor_anchor(dragon).y
	var rear_height: float = Actor.height_above_floor(dragon, "rear") + float(rear[1]) - Actor.floor_anchor(dragon, "rear").y
	var line_pattern := RegEx.new()
	if line_pattern.compile(r'(?m)^\t"%s": \{"front": Vector2\([^\n]+\},$' % dragon) != OK:
		return false
	var line: RegExMatch = line_pattern.search(source)
	if line == null:
		return false
	# Apply the alternative only to the already-loaded Script resource. The
	# proof process exits with the worktree and production profile intact.
	var data: String = '\t"%s": {"front": Vector2(%.6f, %.6f), "rear": Vector2(%.6f, %.6f), "height": Vector2(%.6f, %.6f), "art_scale": %.2f},' % [
		dragon, front[0], front[1], rear[0], rear[1], front_height, rear_height, option["scale"]]
	script.source_code = source.substr(0, line.get_start()) + data + source.substr(line.get_end())
	if script.reload(true) != OK or not _matches(option, dragon):
		return false
	Catalog.enemies()[dragon]["art_scale"] = Actor.art_scale(dragon)
	return true

func _witness(host: SceneTree, board: Board, actor: Dictionary, renderer: Node,
		xform: Transform2D, option: String, view: String) -> Dictionary:
	var canvas: SubViewport = renderer.get("viewport")
	var rect: Rect2 = board._unit_texture_draw_rect(actor, board._unit_center(actor))
	var used: Rect2i
	if bool(host.get("_dry")):
		var rig: Node2D = renderer.rigs[view]
		var neutral: Image = Image.load_from_file(rig.call("_resolve", view + "/rest.png"))
		used = neutral.get_used_rect()
		used.position += Vector2i(rig.position)
	else:
		var silhouette: Image = (renderer.call("texture") as Texture2D).get_image()
		if silhouette == null:
			return {}
		used = silhouette.get_used_rect()
		var surface: SubViewport = host.get("_surface")
		host.call("_save", surface.get_texture().get_image(), option + "_" + view)
	if not used.has_area():
		return {}
	var scale: Vector2 = rect.size / Vector2(canvas.size)
	var first: Vector2 = xform * (rect.position + Vector2(used.position) * scale)
	var last: Vector2 = xform * (rect.position + Vector2(used.end) * scale)
	var paint := Rect2(first, last - first)
	paint = paint.grow(OUTLINE.WIDTH)
	return {"name": option + "_" + view + ".png", "paint": [paint.position.x, paint.position.y, paint.end.x, paint.end.y]}
