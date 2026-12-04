extends SceneTree
## The live-code receipts below are independent of the warmup recipe manifest.
## Signals for native Label, Sprite2D and MeshInstance2D inspect their inputs
## on NOTIFICATION_DRAW. GDScript submissions record their actual arguments.

const Warm = preload("res://scripts/canvas_pipeline_prewarm.gd")
const LiveBoard = preload("live_board_shapes.gd")
const Sample = preload("res://scripts/canvas_pipeline_sample.gd")
const Atmosphere = preload("res://scripts/combat_atmosphere.gd")
const PixelGround = preload("res://scripts/board_pixel_surface_layer.gd")
const Menu = preload("res://scenes/main_menu.tscn")
const Run = preload("res://scenes/run_scene.tscn")
const RNG_SEED := 165
const RECT := ["rect", {"textured": false}]
const TEXTURE_RECT := ["texture_rect", {"textured": true}]
const PATCH := ["nine_patch", {"textured": true, "has_margins": true}]
const FLAT_POLYGON := ["polygon", {"uv": false, "textured": false, "per_vertex_color": false, "clip": false}]
const COLOUR_POLYGON := ["polygon", {"uv": false, "textured": false, "per_vertex_color": true, "clip": false}]
const UV_POLYGON := ["polygon", {"uv": true, "textured": true, "per_vertex_color": true, "clip": false}]
const UV_SOLID_POLYGON := ["polygon", {"uv": true, "textured": true, "per_vertex_color": false, "clip": false}]
const AA_LINE := ["polyline", {"antialias": true, "wide": true, "uv": false}]
const STROKE_LINE := ["polyline", {"antialias": false, "wide": true, "uv": false}]
const AA_BEVEL := ["line", {"antialias": true, "vertices": 4, "uv": false}]
const PIXEL_ONLY := ["ground surface field", "ground FX sheet", "ground surface stamp",
	"occluded ground surface field", "occluded ground FX sheet", "ground contact shadow pool",
	"ground contact shadow mesh", "ground contact shadow fallback"]
const SHARED_GROUND := ["occluded ground floor art", "occluded ground floor edges", "tile contact burst"]
const LIVE := {
	"difficulty table canvas": [COLOUR_POLYGON, AA_LINE, AA_BEVEL],
	# menu_run_transition.begin: ordinary outline + bitmap glyph rects, and shade.
	"loading stone text": [["glyph_quads", {"msdf": false, "outline": true}]],
	"loading shade": [RECT],
	# section_map_panel._build_ui / section_map_canvas._draw.
	"section map fog": [RECT],
	"section map routes": [AA_LINE, FLAT_POLYGON],
	"opening dialogue portrait clip": [TEXTURE_RECT],
	# SectionTransition's ColorRect, AttackOutline's two widened lines,
	# and the styled TextureRect used by UIComponentSurface.
	"section transition text band": [RECT],
	"occluded enemy attack outline": [STROKE_LINE, AA_LINE],
	"occluded tile attack marker": [FLAT_POLYGON, STROKE_LINE, AA_LINE],
	"panel icon treatment": [TEXTURE_RECT],
	"shaded room and shop label": [["glyph_quads", {"msdf": false, "outline": true}]],
	"hidden object silhouette": [TEXTURE_RECT],
	"outer rim edge silhouette": [TEXTURE_RECT],
	"pre-battle panel finish": [RECT],
	"acquisition burst": [RECT],
	# EventRewardSeparation's two ColorRects and EventResultBeats._draw.
	"event reward pool": [RECT],
	"event reward silhouette": [RECT],
	"event hover silhouette": [RECT],
	"event result edge": [RECT],
	# Campfire's purge composite and the unoutlined Scavenger Label.
	"campfire card purge composite": [TEXTURE_RECT],
	"scavenger title ink": [["glyph_quads", {"msdf": false, "outline": false}]],
	# combat_board_view._draw_static_board_contents, _draw_world_texture,
	# _draw_floor_contact_shading, _unit_shadow_draw_mesh,
	# _flush_ambient_particle_batch, and _draw_move_path_gradient_disc.
	"board cel colour rectangles": [RECT],
	"board cel textured polygons": [UV_POLYGON],
	"board cel colour polygons": [COLOUR_POLYGON],
	"board cel ambient mesh": [["mesh", {"uv": true, "color": true, "indexed": true, "position_2d": false, "textured": true, "primitive": Mesh.PRIMITIVE_TRIANGLES}]],
	# _draw_floor_tile and _draw_floor_contact_shading under cache_bake_material.
	"board floor bake backdrop": [RECT],
	"board floor bake tile art": [UV_SOLID_POLYGON],
	"board cel primitive": [["primitive", {"vertices": 3, "uv": false, "textured": false}]],
	"board floor bake shade and grid": [FLAT_POLYGON, COLOUR_POLYGON, AA_BEVEL, AA_LINE],
	"occluded ground floor art": [UV_SOLID_POLYGON, FLAT_POLYGON, COLOUR_POLYGON],
	"occluded ground floor edges": [AA_BEVEL, AA_LINE],
	"masked exit fill": [FLAT_POLYGON],
	"masked exit ring": [AA_LINE],
	"dragon glow sprite": [TEXTURE_RECT],
	"dragon glow rig polygon": [UV_SOLID_POLYGON],
	"board floor composite": [TEXTURE_RECT],
	"board atmosphere": [RECT],
	# CardFrameReflection, RarityGemGlow, _soft_texture_glow and the hand cache.
	"card frame reflection": [PATCH],
	"card rarity gem": [RECT],
	"card action context glow": [TEXTURE_RECT],
	"card hand cache composite": [TEXTURE_RECT],
	"card drawing in hand cache": [PATCH],
	# targeted_tile_highlight._draw and the board silhouette Sprite2Ds.
	"board targeting ink": [RECT],
	"board unit occlusion and team ink": [TEXTURE_RECT],
	# PortraitMask._draw, turn_order_portrait_clip.refresh and coverage.update.
	"turn-order polygon clip": [["polygon", {"uv": false, "textured": false, "per_vertex_color": false, "clip": true}], TEXTURE_RECT],
	"turn-order portrait ink": [TEXTURE_RECT],
	"turn-order portrait coverage": [FLAT_POLYGON],
	"board surface particles": [["mesh", {"uv": true, "color": false, "indexed": true, "position_2d": true, "textured": true, "primitive": Mesh.PRIMITIVE_TRIANGLES}]],
	"board electric surface": [["mesh", {"uv": true, "color": true, "indexed": true, "position_2d": true, "textured": false, "primitive": Mesh.PRIMITIVE_TRIANGLES}]],
	# SurfaceCells, the sheet's unit quad, and the Ice depth stamp.
	"ground surface field": [RECT],
	"ground FX sheet": [RECT],
	"ground surface stamp": [RECT],
	"tile contact burst": [RECT],
	"occluded ground surface field": [RECT],
	"occluded ground FX sheet": [RECT],
	# The multiplier receives the contact pool, footprint mesh and sprite-less fallback.
	"ground contact shadow pool": [TEXTURE_RECT],
	"ground contact shadow fallback": [FLAT_POLYGON],
	# PixelFxLines.StrokeDrawing, PixelFxLayer composite and StrikeTrailFx.draw.
	"pixel trail geometry": [STROKE_LINE, RECT],
	"pixel trail contact glint": [RECT],
	"pixel trail composite": [TEXTURE_RECT],
	"strike trail additive triangles": [["triangle_array", {"uv": false, "textured": false, "indexed": true}]],
	# CPUParticles2D::_update_mesh_texture/set_amount/_notification — 4.6.1.
	"atmosphere additive particles": [["multimesh", {"uv": true, "color": true, "indexed": true, "position_2d": true, "textured": true, "primitive": Mesh.PRIMITIVE_TRIANGLES, "instance_2d": true, "instance_color": true, "instance_custom": true}]],
	"wisp straight alpha conversion": [TEXTURE_RECT],
	"enemy shadow dissolve": [TEXTURE_RECT],
}

var _failures: Array[String]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var viewport := SubViewport.new()
	viewport.world_2d = World2D.new()
	viewport.size = Warm.VIEWPORT_SIZE
	root.add_child(viewport)
	var texture := Sample.texture_for_samples()
	var recipes: Dictionary
	for phase: Warm.Recipes.Phase in [Warm.Recipes.Phase.TITLE_IDLE, Warm.Recipes.Phase.LOADING_COVER, Warm.Recipes.Phase.ROOM_ENTRY]:
		for recipe: Dictionary in Warm.Recipes.for_phase(phase, true, "dragon_glow"):
			recipes[recipe["name"]] = recipe
	var actual: Dictionary = {}
	var live := LIVE.duplicate()
	var shadow := LiveBoard.shadow_format(texture)
	var silhouettes = preload("res://scripts/board_occlusion_silhouettes.gd")
	var live_exit_ink: Shader = silhouettes.content_shader(shadow["shader"])
	var live_floor_ink: Shader = silhouettes.content_shader(preload("res://scripts/combat_art_treatment.gd").SHADER)
	var floor := LiveBoard.floor_formats()
	live["board cel shadow mesh"] = [shadow["command"]]
	live["ground contact shadow mesh"] = [shadow["command"]]
	var pixel_ground: bool = PixelGround.enabled()
	if not pixel_ground:
		for name: String in PIXEL_ONLY: live.erase(name)
	_check_ground_phases(pixel_ground)
	var shadow_exact := false
	seed(RNG_SEED)
	var control := Atmosphere.build_motes(1)
	var expected_seed := control.seed
	control.free()
	seed(RNG_SEED)
	for recipe: Dictionary in recipes.values():
		var name: String = recipe["name"]
		var commands: Array = []
		var item := Sample.build(recipe, texture, func(command: String, format: Dictionary) -> void: commands.append([command, format]))
		actual[name] = commands
		if item == null:
			_failures.append(name + " had no cached sample")
			continue
		if name == "board cel shadow mesh":
			shadow_exact = item.mesh.surface_get_format(0) == shadow["flags"] and item.material.shader == shadow["shader"]
		if name in ["masked exit fill", "masked exit ring"] and item.material.shader != live_exit_ink:
			_failures.append(name + " did not borrow the live board's masked shader")
		if name.begins_with("occluded ground floor") and item.material.shader != live_floor_ink:
			_failures.append(name + " did not borrow the live Floor child's masked shader")
		viewport.add_child(item)
	await process_frame
	await process_frame
	var after := Atmosphere.build_motes(1)
	var actual_seed := after.seed
	after.free()
	if expected_seed != actual_seed: _failures.append("Warmup advanced global RNG")
	print("PERF165 RNG: %s control=%d after_warmup=%d" % ["PASS" if expected_seed == actual_seed else "FAIL", expected_seed, actual_seed])
	var submitted_floor: Array = actual.get("board floor bake shade and grid", [])
	var floor_exact := not floor.is_empty() and _same_formats(floor, submitted_floor)
	if not shadow_exact: _failures.append("Warm shadow mesh format or shader differs from the live mesh")
	print("PERF165 LIVE BOARD FORMATS: %s (shadow_flags=%d; floor_formats=%d)" % [
		"PASS" if shadow_exact and floor_exact else "FAIL", shadow["flags"], floor.size()])
	for name: String in live:
		if not _same_formats(live[name], actual.get(name, [])):
			_failures.append("%s expected %s, submitted %s" % [name, live[name], actual.get(name)])
	if actual.size() != live.size(): _failures.append("Recipe count changed without live command coverage")
	for failure: String in _failures: push_error(failure)
	print("PERF165 COMMAND SHAPES: %s (%d recipes; %d failures; pixel_ground=%s)" % [
		"PASS" if _failures.is_empty() else "FAIL", actual.size(), _failures.size(), pixel_ground])
	viewport.free()
	quit(0 if _failures.is_empty() else 1)

func _check_ground_phases(pixel_ground: bool) -> void:
	for phase: Warm.Recipes.Phase in [Warm.Recipes.Phase.TITLE_IDLE, Warm.Recipes.Phase.LOADING_COVER, Warm.Recipes.Phase.ROOM_ENTRY]:
		var names := PackedStringArray()
		for recipe: Dictionary in Warm.Recipes.for_phase(phase, true): names.append(recipe["name"])
		for name: String in PIXEL_ONLY:
			if names.has(name) != pixel_ground:
				_failures.append("Unexpected %s in phase %d" % [name, phase])
		for name: String in SHARED_GROUND:
			if not names.has(name):
				_failures.append("Missing %s in phase %d" % [name, phase])

func _same_formats(expected: Array, actual: Array) -> bool:
	if expected.size() != actual.size(): return false
	var remaining := actual.duplicate()
	for command: Array in expected:
		var index := remaining.find(command)
		if index < 0: return false
		remaining.remove_at(index)
	return true
