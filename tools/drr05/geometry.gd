extends RefCounted

const Actor = preload("res://scripts/actor_presentation.gd")
const Clock = preload("res://scripts/presentation_clock.gd")
const FRAME_RATES := {"rest": 0, "idle": 120, "lance": 55, "storm": 36, "mantle": 29,
	"talon": 34, "roar": 114, "hit": 22, "death": 39}
const TRANSLATION_PHASES := 48

func run(host: SceneTree, args: PackedStringArray) -> Dictionary:
	var board: Control = host.get("_scene").get("board_view")
	var dragon: String = host.call("_arg", args, "--dragon")
	var actor: Dictionary = unit(board, dragon)
	if actor.is_empty():
		return {}
	var renderer: Node = board.call("unit_cutout_renderer", actor)
	var motion: Script = renderer.get_script().get_script_constant_map()["Motion"]
	var origin: Vector2i = actor["pos"]
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var center: Vector2 = board.call("_unit_center", actor)
	var rect: Rect2 = board.call("_unit_draw_rect", actor)
	var step: Vector2 = board.call("_tile_step_offset", Vector2i.DOWN)
	var art_scale: float = board.call("_unit_art_scale", actor)
	var audit_scale: float = float(host.call("_arg", args, "--audit-art-scale"))
	var fitted_scale: float = audit_scale / art_scale if audit_scale > 0.0 else 1.0
	var poses: Dictionary = {}
	var contacts: Dictionary = {}
	var registrations: Dictionary = {}
	for view: String in renderer.get("rigs"):
		var rig: Node2D = renderer.rigs[view]
		var layout: Dictionary = rig.get("layout")
		var clips: Dictionary = {}
		var planted: Dictionary = {}
		for clip: String in FRAME_RATES.keys() + ["walk"]:
			var distance: float = step.length() * Actor.SOURCE_SIZE / (rect.size.x * fitted_scale) if clip == "walk" else 0.0
			var span: int = TRANSLATION_PHASES if clip == "walk" else FRAME_RATES[clip]
			var phases := PackedFloat64Array()
			for frame: int in range(span + 1):
				phases.append(float(frame) / maxi(span, 1))
			# The support boundary is the extremum for a planted paw. Include
			# it even when the live 60 Hz clock steps over the exact phase.
			if clip == "walk":
				var stance: float = motion.walk_cycle_info(layout, view)["stance_fraction"]
				phases.append(stance)
				phases.append(stance - 0.5)
				phases.sort()
			var rows: Array[Dictionary]
			var supports: Array[Dictionary]
			var finite_walk: bool = rig.has_method("apply_walk_pose")
			for phase: float in phases:
				if clip == "walk" and finite_walk:
					rig.call("apply_walk_pose", phase, distance)
				else:
					rig.call("apply_pose", clip, phase)
				rows.append(bones(rig, true))
				var row: Dictionary = {"phase": phase}
				if clip == "walk":
					row["talon_near"] = false
					row["talon_far"] = false
					for part: String in ["foot_near", "foot_far"]:
						var support: Dictionary = motion.walk_foot_state(phase, part, layout, view, distance) if finite_walk else motion.walk_foot_state(phase, part, layout, view)
						row[part] = support["contact"]
				supports.append(row)
			clips[clip] = rows
			planted[clip] = supports
		poses[view] = clips
		contacts[view] = planted
		registrations[view] = pair(Actor.floor_anchor(dragon, view))
	var texture: Texture2D = board.call("_unit_hud_anchor_texture", actor)
	var neutral_rect: Rect2 = board.call("_unit_draw_rect_for_texture", actor, center, texture)
	var shadow: Array = shadow_polygons(board, actor, texture, neutral_rect, transform)
	var footprint: Array = diamond(board, actor, origin, transform)
	var heading: Vector2 = transform.basis_xform(step)
	var result: Dictionary = {
		"center": pair(transform * center), "scale": transform.basis_xform(rect.size / Actor.SOURCE_SIZE).x * fitted_scale,
		"art_scale": art_scale * fitted_scale, "diamond": footprint,
		"step": pair(heading), "anchor": registrations, "shadow_polygons": shadow,
		"poses": poses, "contacts": contacts
	}
	return {"frames": 1, "geometry": result}

static func frame(board: Control, actor: Dictionary, renderer: Node) -> Dictionary:
	var pose: Dictionary = renderer.call("snapshot")
	var rig: Node2D = renderer.rigs[pose["facing"]]
	var center: Vector2 = board.call("_unit_center", actor)
	var origin: Vector2i = actor["pos"]
	var base: Vector2 = board.call("world_position_for_unit_origin", actor, origin)
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var rect: Rect2 = board.call("_unit_texture_draw_rect", actor, center)
	var polygon: Array = diamond(board, actor, origin, Transform2D(transform.x, transform.y, transform * (center - base)))
	var planted: Dictionary = {}
	if pose["clip"] == "walk":
		planted = {"talon_near": false, "talon_far": false}
		var motion: Script = renderer.get_script().get_script_constant_map()["Motion"]
		for part: String in ["foot_near", "foot_far"]:
			var support: Dictionary
			if rig.has_method("apply_walk_pose"):
				support = motion.walk_foot_state(pose["phase"], part, rig.layout, pose["facing"], pose["travel_per_cycle"])
			else:
				support = motion.walk_foot_state(pose["phase"], part, rig.layout, pose["facing"])
			planted[part] = support["contact"]
	var viewport: SubViewport = renderer.get("viewport")
	var shake: float = board.call("_unit_impact_shake_strength", actor)
	var draw_offset := Vector2(sin(Clock.ticks_msec() * 0.09) * 3.0 * shake, 0.0)
	return {"view": pose["facing"], "clip": pose["clip"], "phase": pose["phase"], "planted": planted,
		"origin": pair(transform * (rect.position + draw_offset)), "scale": transform.basis_xform(rect.size).x / viewport.size.x,
		"diamond": polygon, "pose": bones(rig), "rest_y_offset": rig.position.y,
		"bind_root": rig.layout["joints"]["root"]["position"],
		"render_anchor": pair(Actor.floor_anchor(actor["type"], pose["facing"]))}


static func bones(rig: Node2D, unpadded: bool = false) -> Dictionary:
	var rows: Dictionary = {}
	for joint: String in rig.get("bones"):
		var node: Bone2D = rig.bones[joint]
		var t: Transform2D = node.global_transform
		if unpadded:
			t = rig.global_transform.affine_inverse() * t
		rows[joint] = [t.x.x, t.x.y, t.y.x, t.y.y, t.origin.x, t.origin.y]
	return rows

static func unit(board: Control, actor_type: String) -> Dictionary:
	for entry: Dictionary in board.call("_visible_units"):
		if entry["type"] == actor_type:
			return entry
	return {}

static func pair(point: Vector2) -> Array[float]:
	var values: Array[float]
	values.assign([point.x, point.y])
	return values

static func diamond(board: Control, actor: Dictionary, origin: Vector2i, transform: Transform2D) -> Array:
	var footprint: Vector2i = board.call("_resolved_unit_footprint", actor)
	return tile_union(board, origin, footprint, transform)

static func tile_union(board: Control, origin: Vector2i, footprint: Vector2i, transform: Transform2D) -> Array:
	var corners: Array[Vector2i]
	corners.assign([origin, origin + Vector2i(footprint.x - 1, 0),
		origin + footprint - Vector2i.ONE, origin + Vector2i(0, footprint.y - 1)])
	var points: Array = []
	for i: int in range(corners.size()):
		var tile: PackedVector2Array = board.call("_tile_polygon", corners[i])
		points.append(pair(transform * tile[i]))
	return points

static func shadow_polygons(board: Control, actor: Dictionary, texture: Texture2D, rect: Rect2, transform: Transform2D) -> Array:
	var dragon: String = actor["type"]
	var bounds: Rect2 = board.call("_unit_shadow_bounds_for_texture", texture)
	var origin: Vector2 = board.call("_unit_shadow_foot_point", texture, rect, bounds, dragon)
	var rows: Array = []
	for shape: Dictionary in board.call("_unit_shadow_draw_geometry", texture, rect, dragon):
		for key: String in ["soft", "hard"]:
			var points: Array = []
			for p: Vector2 in shape[key]:
				points.append(pair(transform * (origin + p)))
			if not points.is_empty():
				rows.append(points)
	return rows
