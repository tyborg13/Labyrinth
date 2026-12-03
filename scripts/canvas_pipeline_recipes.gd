extends RefCounted
## Source paths refer to the live shader or a factory for a shared inline shader.
## Each geometry entry is an RD canvas command variant, not a texture variant.
## Cel is baked texture data. Tile/actor palette lanes are uniforms/UVs on the
## same live art shader, while the floor bake has its own render target.

enum Phase { TITLE_IDLE, LOADING_COVER, ROOM_ENTRY, COVER_INTRO }

const GroundStyle = preload("res://scripts/board_pixel_surface_style.gd")
const COVER_MESSAGE := "Entering the Labyrinth"
const COVER_OUTLINE_SIZE := 6
const COVER_INTRO := [
	{"name": "loading stone text", "path": "res://scripts/ui_typography.gd", "factory": "stone_text_shader", "draw": "banner"},
	{"name": "loading shade", "draw": "rect"},
]
const TITLE_IDLE := [
	{"name": "section map fog", "draw": "rect", "path": "res://shaders/section_map_fog.gdshader"},
	{"name": "section map routes", "draw": "route"},
	{"name": "opening dialogue portrait clip", "path": "res://scripts/dialogue_portrait_clip.gdshader"},
]
const LOADING_COVER := [
	{"name": "board cel colour rectangles", "draw": "rect", "path": "res://scripts/combat_pacing.gd", "factory": "impact_flash_shader", "source": "res://assets/shaders/combat_art_treatment.gdshader"},
	{"name": "board cel textured polygons", "path": "res://scripts/combat_pacing.gd", "factory": "impact_flash_shader", "source": "res://assets/shaders/combat_art_treatment.gdshader", "draw": "polygon_uv"},
	{"name": "board cel colour polygons", "path": "res://scripts/combat_pacing.gd", "factory": "impact_flash_shader", "source": "res://assets/shaders/combat_art_treatment.gdshader", "draw": "polygon_color"},
	{"name": "board cel shadow mesh", "path": "res://scripts/combat_pacing.gd", "factory": "impact_flash_shader", "source": "res://assets/shaders/combat_art_treatment.gdshader", "draw": "mesh_color"},
	{"name": "board cel ambient mesh", "path": "res://scripts/combat_pacing.gd", "factory": "impact_flash_shader", "source": "res://assets/shaders/combat_art_treatment.gdshader", "draw": "mesh_uv"},
	{"name": "board cel primitive", "path": "res://scripts/combat_pacing.gd", "factory": "impact_flash_shader", "source": "res://assets/shaders/combat_art_treatment.gdshader", "draw": "primitive"},
	{"name": "board floor bake backdrop", "path": "res://assets/shaders/combat_art_treatment.gdshader", "target": "transparent", "draw": "rect"},
	{"name": "board floor bake tile art", "path": "res://assets/shaders/combat_art_treatment.gdshader", "target": "transparent", "draw": "polygon_uv_solid"},
	{"name": "board floor bake shade and grid", "path": "res://assets/shaders/combat_art_treatment.gdshader", "target": "transparent", "draw": "floor_shade"},
	{"name": "board floor composite", "path": "res://assets/shaders/combat_floor_light.gdshader"},
	{"name": "board atmosphere", "draw": "rect", "path": "res://scripts/combat_atmosphere.gd", "factory": "atmosphere_shader"},
]
const GROUND_FIELD_PATH := "res://shaders/ground_surface_field.gdshader"
const GROUND_SHEET_PATH := "res://shaders/ground_fx_sheet.gdshader"
const GROUND_FLOOR_PATH := "res://assets/shaders/combat_art_treatment.gdshader"
const GROUND_FLOOR_MASK := "occluded ground floor art"
const GROUND_FIELD_MASK := "occluded ground surface field"
const GROUND_SHEET_MASK := "occluded ground FX sheet"
const GROUND_FIELD_PARAMETERS := {"ground_texel": 1.0}
const GROUND_SHEET_PARAMETERS := {"frame_cells": Vector2i.ONE, "cell_px": 1.0, "frames": 1}
const GROUND_SHEET_INSTANCE := {"row_pairs": Vector4i(-1, -1, -1, -1)}
const CONTENT_MASK_PATH := "res://scripts/board_occlusion_silhouettes.gd"
const PIXEL_GROUND_ENTRY := [
	# Ground draws go straight to the board's canvas. The shadow material
	# supplies blend_mul itself and submits distinct quad, mesh and polygon commands.
	{"name": "ground surface field", "path": GROUND_FIELD_PATH, "draw": "rect", "parameters": GROUND_FIELD_PARAMETERS},
	{"name": "ground FX sheet", "path": GROUND_SHEET_PATH, "draw": "rect",
		"parameters": GROUND_SHEET_PARAMETERS, "instance_parameters": GROUND_SHEET_INSTANCE},
	{"name": GROUND_FIELD_MASK, "path": CONTENT_MASK_PATH, "factory": "content_shader", "source": GROUND_FIELD_PATH,
		"draw": "rect", "parameters": GROUND_FIELD_PARAMETERS},
	{"name": GROUND_SHEET_MASK, "path": CONTENT_MASK_PATH, "factory": "content_shader", "source": GROUND_SHEET_PATH,
		"draw": "rect", "parameters": GROUND_SHEET_PARAMETERS, "instance_parameters": GROUND_SHEET_INSTANCE},
	{"name": "ground surface stamp", "path": "res://shaders/ground_surface_stamp.gdshader", "draw": "rect",
		"parameters": {"ground_texel": 1.0, "dest_rect": Vector4(0, 0, 24, 24)}},
	{"name": "ground contact shadow pool", "path": "res://shaders/ground_contact_shadow.gdshader", "draw": "texture_rect"},
	{"name": "ground contact shadow mesh", "path": "res://shaders/ground_contact_shadow.gdshader", "draw": "mesh_color"},
	{"name": "ground contact shadow fallback", "path": "res://shaders/ground_contact_shadow.gdshader", "draw": "polygon_solid"},
]
const SHARED_GROUND_ENTRY := [
	# The first occluded ground tile also redraws the stone beneath the element
	# through the content mask. All floor commands must share its Shader RID.
	{"name": GROUND_FLOOR_MASK, "path": CONTENT_MASK_PATH, "factory": "content_shader", "source": GROUND_FLOOR_PATH,
		"draw": "content_floor", "parameters": {"grid": Vector4(0, 0, 1, 1)}},
	{"name": "tile contact burst", "path": "res://shaders/tile_burst.gdshader", "draw": "rect",
		"parameters": {"frame_cells": Vector2i.ONE, "cell_px": 1.0}},
]
const ROOM_ENTRY := [
	{"name": "card frame reflection", "path": "res://scripts/card_widget.gd", "factory": "frame_reflection_shader", "draw": "stylebox"},
	{"name": "card rarity gem", "draw": "rect", "path": "res://scripts/card_widget.gd", "factory": "rarity_glow_shader"},
	{"name": "card action context glow", "path": "res://shaders/card_action_context_soft_glow.gdshader"},
	{"name": "card hand cache composite", "blend": CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA},
	{"name": "card drawing in hand cache", "draw": "stylebox", "target": "transparent"},
	{"name": "board targeting ink", "draw": "rect", "path": "res://scripts/targeted_tile_highlight.gdshader"},
	{"name": "board unit occlusion and team ink", "path": "res://scripts/board_occlusion_silhouettes.gdshader"},
	{"name": "turn-order polygon clip", "draw": "clip"},
	{"name": "turn-order portrait ink", "path": "res://scripts/turn_order_portrait_clip.gd", "factory": "portrait_shader", "smoothing_off": true},
	{"name": "turn-order portrait coverage", "path": "res://scripts/turn_order_portrait_coverage.gd", "factory": "coverage_shader", "smoothing_off": true, "draw": "polygon_solid", "target": "transparent"},
	{"name": "board surface particles", "path": "res://scripts/board_surface_particle.gd", "draw": "surface"},
	{"name": "board electric surface", "path": "res://scripts/board_surface_electric_layer.gd", "draw": "electric"},
	{"name": "pixel trail geometry", "path": "res://shaders/pixel_fx_lines.gdshader", "draw": "stroke", "target": "no_msaa_alpha"},
	{"name": "pixel trail composite", "path": "res://shaders/pixel_fx_quantize.gdshader"},
	{"name": "strike trail additive triangles", "blend": CanvasItemMaterial.BLEND_MODE_ADD, "draw": "triangles"},
	{"name": "atmosphere additive particles", "blend": CanvasItemMaterial.BLEND_MODE_ADD, "draw": "motes"},
	{"name": "enemy shadow dissolve", "path": "res://assets/shaders/enemy_shadow_dissolve.gdshader"},
	{"name": "wisp straight alpha conversion", "path": "res://scripts/lightning_wisp_cutout/straight_alpha.gdshader", "target": "no_msaa_alpha"},
]

static func for_phase(phase: Phase, continuing: bool) -> Array[Dictionary]:
	var recipes: Array[Dictionary] = preload("res://scripts/typed_arrays.gd").dictionaries([])
	match phase:
		Phase.COVER_INTRO:
			recipes.assign(COVER_INTRO)
		Phase.TITLE_IDLE:
			recipes.assign(COVER_INTRO)
			recipes.append_array(TITLE_IDLE)
			_append_ground_entry(recipes)
		Phase.LOADING_COVER:
			recipes.assign(COVER_INTRO)
			recipes.append_array(TITLE_IDLE)
			_append_ground_entry(recipes)
			recipes.append_array(LOADING_COVER)
			if continuing: recipes.append_array(ROOM_ENTRY)
		Phase.ROOM_ENTRY:
			_append_ground_entry(recipes)
			recipes.append_array(ROOM_ENTRY)
	return recipes

static func _append_ground_entry(recipes: Array[Dictionary]) -> void:
	if GroundStyle.enabled(): recipes.append_array(PIXEL_GROUND_ENTRY)
	recipes.append_array(SHARED_GROUND_ENTRY)
