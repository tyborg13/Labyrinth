extends RefCounted

const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Stats = Sources.MotionCounts

# The dummy backend exercises the real queue and update-mode selection.
# A forced draw and completed compute are modeled at their submission sites.
class ModelPass extends Alpha.RimHolePass:
	func _prepare() -> bool:
		return true

	func _source_rd_texture(source: RID) -> RID:
		return source

	func _build_from_texture(_job: Dictionary, _input: RID) -> bool:
		return true

func _init() -> void:
	Stats.model = _make_pass

func begin() -> void:
	Stats.reset()

func _make_pass() -> ModelPass:
	var pass_model := ModelPass.new()
	pass_model._scratch_texels = Alpha.RimHolePass.MAX_SIDE * Alpha.RimHolePass.MAX_SIDE
	return pass_model

func ordinary_draw(root: Window) -> void:
	# The dummy backend has no viewport pass to consume one-shot updates.
	for view: SubViewport in root.find_children("*", "SubViewport", true, false):
		var rid: RID = view.get_viewport_rid()
		if RenderingServer.viewport_get_update_mode(rid) == RenderingServer.VIEWPORT_UPDATE_ONCE:
			RenderingServer.viewport_set_update_mode(rid, RenderingServer.VIEWPORT_UPDATE_DISABLED)

func finish(board: Control) -> Dictionary:
	var overlay: Node = board.get_node("OcclusionSilhouettes")
	var attacks: Node = board.get_node("UnitAttackShowThrough")
	var actors: Dictionary = {}
	for actor: Dictionary in board._visible_units():
		var renderer: Node = board.unit_cutout_renderer(actor)
		if not is_instance_valid(renderer): continue
		actors[renderer.viewport.get_instance_id()] = actor["key"]
	var draws: Array[Dictionary]
	for request: Dictionary in Stats.requests:
		var view_id: int = request["view"]
		var key: String = actors.get(view_id, "")
		draws.append({"body": key, "view": request["name"], "forced": Stats.drawn.has(view_id),
			"visible": request["visible"], "recurs": request["recurs"], "other_overlap": _overlap(overlay, attacks, key)})
	return {"live_requests": draws.size(), "forced_draws": Stats.forced, "views_drawn": Stats.views,
		"computes": Stats.computes, "phase_hits": Stats.hits, "phase_misses": Stats.misses, "bodies": draws,
		"scan_usec": Stats.scan_usec}

static func _overlap(overlay: Node, attacks: Node, key: String) -> bool:
	if key.is_empty(): return false
	for entry: Dictionary in overlay.entries.values():
		if not entry["sprite"].is_visible_in_tree() or entry["alpha"] <= 0.0: continue
		if key in entry.get("body_blockers", []): return true
	for entry: Dictionary in attacks.tiles.values():
		if not entry["canvas"].is_visible_in_tree(): continue
		for row: Dictionary in entry.get("rows", []):
			if not row.get("skip", false) and row["source"].get("key") == key: return true
	return false
