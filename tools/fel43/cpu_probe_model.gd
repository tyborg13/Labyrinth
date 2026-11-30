extends RefCounted

const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Clock = Sources.CpuTimes

class PassModel extends Alpha.RimHolePass:
	func _prepare() -> bool:
		return true

	func _source_rd_texture(source: RID) -> RID:
		return source

	func _build_from_texture(_job: Dictionary, _input: RID) -> bool:
		return true

func _init() -> void:
	Clock.factory = _make_pass

func _make_pass() -> PassModel:
	var pass_model := PassModel.new()
	pass_model._scratch_texels = Alpha.RimHolePass.MAX_SIDE * Alpha.RimHolePass.MAX_SIDE
	return pass_model

func begin() -> void:
	Clock.totals = {}
	Clock.masks.clear()
	Clock.active = true

func before_predraw() -> void:
	Clock.before_draw = Clock.start()

func ordinary_draw(root: Window) -> void:
	Clock.end("predraw.wall", Clock.before_draw)
	for view: SubViewport in root.find_children("*", "SubViewport", true, false):
		var rid: RID = view.get_viewport_rid()
		if RenderingServer.viewport_get_update_mode(rid) == RenderingServer.VIEWPORT_UPDATE_ONCE:
			RenderingServer.viewport_set_update_mode(rid, RenderingServer.VIEWPORT_UPDATE_DISABLED)

func finish(_board: Control) -> Dictionary:
	Clock.active = false
	var masks: Array[String]
	for bits: PackedByteArray in Clock.masks: masks.append(bits.hex_encode())
	if not masks.is_empty(): Clock.totals["action_masks"] = masks
	return Clock.totals
