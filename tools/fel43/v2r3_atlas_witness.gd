extends SceneTree

const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Board = preload("res://scripts/combat_board_view.gd")

func _initialize() -> void:
	if "--doors" in OS.get_cmdline_user_args():
		_check_doors()
		return
	var image := Image.create_empty(8, 6, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var base := ImageTexture.create_from_image(image)
	var atlas := AtlasTexture.new()
	atlas.atlas = base
	for region: Rect2 in [Rect2(2, 1, 3, 2), Rect2(), Rect2(-1, -1, 4, 4)]:
		atlas.region = region
		for margin: Rect2 in [Rect2(), Rect2(1, 2, 5, 6)]:
			atlas.margin = margin
			var pixels: Image = atlas.get_image()
			print("FEL43 ATLAS_IMAGE region=%s margin=%s size=%s used=%s" %
				[region, margin, pixels.get_size(), pixels.get_used_rect()])
	quit()

func _check_doors() -> void:
	var board := Board.new()
	board._load_board_prop_assets()
	var flipped: Texture2D = board._prop_textures["door_col"]
	Sources._prepare_door_flip(board, flipped)
	var matched: int = int(_matches(flipped))
	var checked: int = 1
	board._door_opening_frames = board._load_door_opening_frames(board._door_opening_flipped_frames)
	var grid: Array = [["door", "door", "door"]]
	for tile: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT]:
		for texture: Texture2D in board._door_opening_frames_for_tile(grid, tile):
			Sources._prepare_door_frame(board, grid, tile, texture)
			checked += 1
			matched += int(_matches(texture))
	board.free()
	var passed: bool = checked == 17 and matched == checked
	print("FEL43 DOOR_CPU checked=%d exact=%d %s" % [checked, matched, "PASS" if passed else "FAIL"])
	quit(int(not passed))

static func _matches(texture: Texture2D) -> bool:
	if not texture.has_meta("_board_cpu_image"): return false
	var cpu: Image = texture.get_meta("_board_cpu_image")
	var baseline: Image = texture.get_image()
	return cpu.get_format() == baseline.get_format() and cpu.get_size() == baseline.get_size() \
		and cpu.get_data() == baseline.get_data()
