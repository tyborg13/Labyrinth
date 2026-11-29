extends RefCounted

const BoardGeometry = preload("../drr05/geometry.gd")
const Actor = preload("res://scripts/actor_presentation.gd")
const Clock = preload("res://scripts/presentation_clock.gd")
const PAWS := ["claw_fore_near", "claw_fore_far", "claw_hind_near", "claw_hind_far"]
const FPS := 60.0
const HELD_SECONDS := 0.75
const CLIPS := {
	"tharokh": "res://experiments/cutouts/tharokh/v04/cutout.json",
	"noctyrax": "res://experiments/cutouts/noctyrax/v03/cutout.json",
}


static func geometry(host: SceneTree, dragon: String) -> Dictionary:
	var board: Control = host.get("_scene").get("board_view")
	var actor: Dictionary = unit(board, dragon)
	var renderer: Node = board.call("unit_cutout_renderer", actor)
	var motion: Script = renderer.get_script().get_script_constant_map()["Motion"]
	var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CLIPS[dragon]))["clips"]
	clips = {"rest": {}}.merged(clips)
	var origin: Vector2i = actor["pos"]
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var center: Vector2 = board.call("_unit_center", actor)
	var rect: Rect2 = board.call("_unit_draw_rect", actor)
	var step: Vector2 = board.call("_tile_step_offset", Vector2i.DOWN)
	var scale: float = rect.size.x / Actor.SOURCE_SIZE
	var poses: Dictionary = {}
	var contacts: Dictionary = {}
	var registrations: Dictionary = {}
	for view: String in renderer.rigs:
		var rig: Node2D = renderer.rigs[view]
		var layout: Dictionary = rig.layout
		var samples: Dictionary = {}
		var planted: Dictionary = {}
		var cycle: Dictionary = motion.walk_cycle_info(layout, view)
		var nominal: float = (cycle["travel_per_cycle"] as Vector2).length()
		var distance: float = step.length() / scale
		var cycles: int = maxi(1, ceili(distance / nominal)) if view == "front" else 1
		for clip: String in clips:
			var spec: Dictionary = clips[clip]
			var span: int = maxi(int(spec["frames"]), ceili(float(spec["duration"]) * FPS)) if clip != "rest" else 0
			var rows: Array[Dictionary]
			var support_rows: Array[Dictionary]
			for index: int in range(span + 1):
				var phase: float = float(index) / maxi(span, 1)
				if clip == "walk" and view == "front":
					rig.call("_apply_sampled_pose", motion.sample_pose(clip, phase, layout, view,
						false, motion.get_script_constant_map()["ROAR_CLAMPS"], distance / cycles))
				else:
					rig.call("apply_pose", clip, phase)
				rows.append(BoardGeometry.bones(rig, true))
				var support: Dictionary = {"phase": phase}
				if clip == "walk":
					for paw: String in PAWS:
						support[paw] = motion.walk_foot_state(phase, paw, layout, view, distance / cycles)["contact"]
					support["root_phase"] = phase / cycles
				support_rows.append(support)
			samples[clip] = rows
			planted[clip] = support_rows
		poses[view] = samples
		contacts[view] = planted
		registrations[view] = BoardGeometry.pair(Actor.floor_anchor(dragon, view))
	var texture: Texture2D = board.call("_unit_hud_anchor_texture", actor)
	var neutral: Rect2 = board.call("_unit_draw_rect_for_texture", actor, center, texture)
	return {"frames": 1, "geometry": {"poses": poses, "contacts": contacts, "anchor": registrations,
		"center": BoardGeometry.pair(transform * center),
		"diamond": BoardGeometry.diamond(board, actor, origin, transform),
		"step": BoardGeometry.pair(transform.basis_xform(step)),
		"scale": transform.basis_xform(Vector2(scale, 0)).x, "art_scale": board.call("_unit_art_scale", actor),
		"shadow_polygons": BoardGeometry.shadow_polygons(board, actor, texture, neutral, transform)}}


static func frame(board: Control, actor: Dictionary, renderer: Node) -> Dictionary:
	var snapshot: Dictionary = renderer.call("snapshot")
	var view: String = snapshot["facing"]
	var rig: Node2D = renderer.rigs[view]
	var center: Vector2 = board.call("_unit_center", actor)
	var base: Vector2 = board.call("world_position_for_unit_origin", actor, actor["pos"])
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var rect: Rect2 = board.call("_unit_texture_draw_rect", actor, center)
	var viewport: SubViewport = renderer.get("viewport")
	var scale: float = transform.basis_xform(rect.size).x / viewport.size.x
	var original_anchor: Vector2 = Actor.floor_anchor(actor["type"], view)
	var shake: float = board.call("_unit_impact_shake_strength", actor)
	var draw_offset := Vector2(sin(Clock.ticks_msec() * 0.09) * 3.0 * shake, 0.0)
	var render_origin: Vector2 = transform * (rect.position + draw_offset)
	var anchor_origin: Vector2 = render_origin + rig.to_global(original_anchor) * scale
	var supports: Dictionary = {}
	if snapshot["clip"] == "walk":
		var motion: Script = renderer.get_script().get_script_constant_map()["Motion"]
		for paw: String in PAWS:
			supports[paw] = motion.walk_foot_state(snapshot["phase"], paw, rig.layout, view,
				float(renderer.get("_front_walk_travel")))["contact"]
	return {"view": view, "clip": snapshot["clip"], "phase": snapshot["phase"], "planted": supports,
		"normalized_pose": BoardGeometry.bones(rig, true), "mirrored": snapshot["mirrored"],
		"anchor_origin": BoardGeometry.pair(anchor_origin), "scale": scale,
		"diamond": BoardGeometry.diamond(board, actor, actor["pos"],
			Transform2D(transform.x, transform.y, transform * (center - base)))}


static func sample_planted_soles(board: Control, renderer: Node, snapshot: Dictionary,
		dragon: String, prior: Dictionary) -> float:
	var actor: Dictionary = unit(board, dragon)
	var rig: Node2D = renderer.rigs[snapshot["facing"]]
	var motion: Script = renderer.get_script().get_script_constant_map()["Motion"]
	var rect: Rect2 = board.call("_unit_texture_draw_rect", actor, board.call("_unit_center", actor), 1.0, false)
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var maximum: float = 0.0
	for paw: String in PAWS:
		var step: Dictionary = motion.walk_foot_state(snapshot["phase"], paw, rig.layout, snapshot["facing"],
			float(renderer.get("_front_walk_travel")))
		var bind: Array = rig.layout["joints"][paw]["position"]
		var sole: Array = rig.layout.get("landmarks", {}).get("sole_" + paw.trim_prefix("claw_"), bind)
		var local := Vector2(sole[0] - bind[0], sole[1] - bind[1])
		var canvas: Vector2 = (rig.bones[paw] as Bone2D).to_global(local)
		var screen: Vector2 = transform * (rect.position + canvas * rect.size / Vector2(renderer.viewport.size))
		var previous: Dictionary = prior.get(paw, {})
		if step["contact"] and previous.get("contact", false) and step["cycle_phase"] >= previous["phase"]:
			maximum = maxf(maximum, screen.distance_to(previous["point"]))
		prior[paw] = {"point": screen, "contact": step["contact"], "phase": step["cycle_phase"]}
	return maximum


static func held(host: SceneTree, board: Control, dragon: String) -> Dictionary:
	var actor: Dictionary = unit(board, dragon)
	var renderer: Node = board.call("unit_cutout_renderer", actor)
	if renderer == null or renderer.get("facing") != "front":
		return {}
	renderer.set_process(false)
	renderer.set("_idle_seconds", HELD_SECONDS)
	renderer.call("_apply_pose")
	await host.call("_frame")
	await host.call("_frame")
	var pose: Dictionary = frame(board, actor, renderer)
	if pose["clip"] != "idle":
		return {}
	if not bool(host.get("_dry")):
		var surface: SubViewport = host.get("_surface")
		host.call("_save", surface.get_texture().get_image(), "held")
	return {"frames": 1, "held": pose, "poses": {"preparation": witness(board, actor)}}


static func unit(board: Control, actor_type: String) -> Dictionary:
	return BoardGeometry.unit(board, actor_type)


static func witness(board: Control, actor: Dictionary) -> Dictionary:
	var rect: Rect2 = board.call("_unit_draw_rect", actor)
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var screen: Rect2 = transform * rect
	return {"image": "preparation.png", "rect": [screen.position.x, screen.position.y, screen.size.x, screen.size.y]}
