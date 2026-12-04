extends SceneTree
## Count visible retained connector commands after the board settles.

const Host = preload("res://tools/fel90/scene.gd")
const NO_TILE := Vector2i(-1, -1)
const CASE_RANKS := [2, 8]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var file := FileAccess.open_compressed("res://tools/fel90/cases.bin", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		push_error("FEL98 frame cost could not open the ranked case bundle")
		quit(1)
		return
	var bundle: Array = file.get_var()
	file.close()
	var host := Host.new()
	if not await host.mount(self, bundle[1]["run"]):
		quit(1)
		return
	host.scene._settings["reduced_motion"] = true
	for rank: int in CASE_RANKS:
		var entry: Dictionary = bundle[rank - 1]
		if not await host.install(entry["run"], entry["turn"], true):
			quit(1)
			return
		_count(host.board, entry["id"], "rest")
		for enemy: Dictionary in entry["turn"]["enemies"]:
			if int(enemy["hp"]) <= 0 or not host.scene._combat_engine.is_enemy_visible_to_player(entry["turn"], enemy): continue
			await host.hover_tile(enemy["pos"])
			_count(host.board, entry["id"], host.scene._enemy_key(enemy))
		await host.hover_tile(NO_TILE)
		host.scene._set_show_all_enemy_intents(true)
		await host._settle_frames()
		_count(host.board, entry["id"], "Details")
		host.scene._set_show_all_enemy_intents(false)
	await host.clear()
	print("FEL98 FRAME COST WITNESS PASS cases=%d" % CASE_RANKS.size())
	quit()

func _count(board: Control, id: String, context: String) -> void:
	var cache: RefCounted = board._threat_connectors
	var air: int = 0
	var floor: int = 0
	for counts: Vector3i in cache.air.submitted_geometry(): air += counts.x
	for slot: Node2D in board.find_children("ThreatConnectorFloor", "", true, false):
		if not slot.is_visible_in_tree(): continue
		for counts: Vector3i in slot.submitted_geometry(): floor += counts.x
	print("FEL98 FRAME COST WITNESS %s %s air=%d floor=%d total=%d" % [id, context, air, floor, air + floor])
