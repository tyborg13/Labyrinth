extends RefCounted
## Source paths refer to the live shader or a factory for a shared inline shader.
## Each geometry entry is an RD canvas command variant, not a texture variant.
## Cel is baked texture data. Tile/actor palette lanes are uniforms/UVs on the
## same live art shader, while the floor bake has its own render target.

enum Phase { TITLE_IDLE, LOADING_COVER, ROOM_ENTRY, COVER_INTRO, FIRST_RUN_COVER }

const GroundStyle = preload("res://scripts/board_pixel_surface_style.gd")
const COVER_MESSAGE := "Entering the Labyrinth"
const COVER_OUTLINE_SIZE := 6
const COVER_INTRO := [
	{"name": "loading stone text", "path": "res://scripts/ui_typography.gd", "factory": "stone_text_shader", "draw": "banner"},
	{"name": "loading shade", "draw": "rect"},
]
const SECTION_TEXT_BAND := {"name": "section transition text band", "path": "res://scripts/section_transition.gd", "factory": "text_band_shader", "draw": "rect"}
const ATTACK_OCCLUSION := {"name": "occluded enemy attack outline", "path": "res://scripts/board_occlusion_unit_attacks.gdshader", "draw": "attack_outline"}
const UI_ICON := {"name": "panel icon treatment", "path": "res://scripts/ui_component_surface.gd", "factory": "icon_shader"}
const SHADED_LABEL := {"name": "shaded room and shop label", "path": "res://scripts/graftwright_type.gdshader", "draw": "banner", "outline_size": 1}
const EVENT_REWARD := [
	{"name": "event reward pool", "path": "res://scripts/event_reward_separation.gd", "factory": "pool_shader", "draw": "rect"},
	{"name": "event reward silhouette", "path": "res://scripts/event_reward_separation.gd", "factory": "silhouette_shader", "draw": "rect",
		"parameters": {"art_rect": Vector4(0, 0, 24, 24), "quad_size": Vector2(24, 24)}},
	{"name": "event hover silhouette", "path": "res://scripts/event_reward_separation.gd", "factory": "silhouette_shader", "draw": "rect", "target": "event_preview",
		"parameters": {"art_rect": Vector4(0, 0, 24, 24), "quad_size": Vector2(24, 24)}},
	{"name": "event result edge", "path": "res://scripts/event_result_beats.gd", "factory": "hurt_shader", "draw": "rect"},
]
const CAMPFIRE := [{"name": "campfire card purge composite", "path": "res://shaders/card_burn.gdshader"}]
const SCAVENGER := [
	{"name": "scavenger title ink", "path": "res://scripts/scavenger_signage.gd", "factory": "ink_shader", "draw": "banner", "outline_size": 0},
]
const TITLE_IDLE := [
	{"name": "section map fog", "draw": "rect", "path": "res://shaders/section_map_fog.gdshader"},
	{"name": "section map routes", "draw": "route"},
	{"name": "opening dialogue portrait clip", "path": "res://scripts/dialogue_portrait_clip.gdshader"},
]
const BOARD_READY := [
	{"name": "pixel trail contact glint", "draw": "rect", "path": "res://shaders/pixel_fx_trail_coverage.gdshader"},
	{"name": "pixel trail composite", "path": "res://shaders/pixel_fx_quantize.gdshader"},
]
const PRE_BATTLE := [
	{"name": "pre-battle panel finish", "path": "res://assets/shaders/menu_surface_finish.gdshader",
		"draw": "rect", "parameters": {"face_size": Vector2(20, 20)}},
	{"name": "acquisition burst", "path": "res://shaders/acquisition_burst.gdshader", "draw": "rect",
		"parameters": {"radius_cells": 4, "cell_px": 1.0}},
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
const CONTENT_ATTACK := {"name": "occluded tile attack marker", "path": CONTENT_MASK_PATH,
	"factory": "content_attack_shader", "draw": "attack_marker"}
const RIM_SHADERS := [
	{"name": "hidden object silhouette", "path": CONTENT_MASK_PATH, "factory": "_hidden_object_outline"},
	{"name": "outer rim edge silhouette", "path": CONTENT_MASK_PATH, "factory": "_outline_with_edge"},
]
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
const MASKED_EXIT := [
	{"name": "masked exit fill", "path": CONTENT_MASK_PATH, "factory": "content_shader", "source": GROUND_FLOOR_PATH,
		"source_factory": "impact_flash_shader", "draw": "polygon_solid"},
	{"name": "masked exit ring", "path": CONTENT_MASK_PATH, "factory": "content_shader", "source": GROUND_FLOOR_PATH,
		"source_factory": "impact_flash_shader", "draw": "polyline"},
]
const RELEASE_GROUND_FLOOR := [
	# The Floor child of ContentShowThrough uses content_shader(cache_bake_material.shader),
	# keyed on the loaded combat_art_treatment.gdshader (shade, UV tile and grid).
	# Its blend_mix draws go to the source canvas. Native-1203g used MSAA off,
	# HDR off, an opaque background and nearest filtering. Match the actual
	# source viewport so the same recipe also works at other game settings.
	# The exit painter instead masks the impact-flash Shader. Identical command
	# shapes on that other Shader RID do not warm the Floor child's pipeline.
	# Split release's content_floor draw across frames to keep its four
	# pipeline variants within the three-slot limit.
	{"name": GROUND_FLOOR_MASK, "path": CONTENT_MASK_PATH, "factory": "content_shader", "source": GROUND_FLOOR_PATH,
		"draw": "content_floor_tiles", "parameters": {"grid": Vector4(0, 0, 1, 1)}},
	{"name": "occluded ground floor edges", "path": CONTENT_MASK_PATH, "factory": "content_shader",
		"source": GROUND_FLOOR_PATH, "draw": "content_floor_edges"},
]
const GROUND_ENTRY := [
	{"name": "tile contact burst", "path": "res://shaders/tile_burst.gdshader", "draw": "rect",
		"parameters": {"frame_cells": Vector2i.ONE, "cell_px": 1.0}},
]
const FIRST_COMBAT := [
	{"name": "turn-order portrait coverage", "path": "res://scripts/turn_order_portrait_coverage.gd", "factory": "coverage_shader", "smoothing_off": true, "draw": "polygon_solid", "target": "transparent",
		"parameters": {"coverage_flag": Vector3(1.0 / 255.0, 0.0, 0.0)}},
	{"name": "board unit occlusion and team ink", "path": "res://scripts/board_occlusion_silhouettes.gdshader"},
	{"name": "board targeting ink", "draw": "rect", "path": "res://scripts/targeted_tile_highlight.gdshader"},
	{"name": "turn-order portrait ink", "path": "res://scripts/turn_order_portrait_clip.gd", "factory": "portrait_shader", "smoothing_off": true},
	{"name": "card frame reflection", "path": "res://scripts/card_widget.gd", "factory": "frame_reflection_shader", "draw": "stylebox"},
	{"name": "card rarity gem", "draw": "rect", "path": "res://scripts/card_widget.gd", "factory": "rarity_glow_shader"},
	{"name": "card action context glow", "path": "res://shaders/card_action_context_soft_glow.gdshader"},
	{"name": "card hand cache composite", "blend": CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA},
	{"name": "card drawing in hand cache", "draw": "stylebox", "target": "transparent"},
	{"name": "turn-order polygon clip", "draw": "clip"},
]
const ELEMENTAL := [
	{"name": "board surface particles", "path": "res://scripts/board_surface_particle.gd", "draw": "surface"},
	{"name": "board electric surface", "path": "res://scripts/board_surface_electric_layer.gd", "draw": "electric"},
	{"name": "pixel trail geometry", "path": "res://shaders/pixel_fx_lines.gdshader", "draw": "stroke", "target": "no_msaa_alpha"},
	{"name": "strike trail additive triangles", "blend": CanvasItemMaterial.BLEND_MODE_ADD, "draw": "triangles"},
	{"name": "atmosphere additive particles", "blend": CanvasItemMaterial.BLEND_MODE_ADD, "draw": "motes"},
	{"name": "wisp straight alpha conversion", "path": "res://scripts/lightning_wisp_cutout/straight_alpha.gdshader", "target": "no_msaa_alpha"},
]

# Release also covered this shader on Continue.
const ENEMY_SHADOW_DISSOLVE := {"name": "enemy shadow dissolve", "path": "res://assets/shaders/enemy_shadow_dissolve.gdshader"}
const CONTINUE_ENTRY_ORDER := [
	"card frame reflection", "card rarity gem", "card action context glow", "card hand cache composite",
	"card drawing in hand cache", "board targeting ink", "board unit occlusion and team ink",
	"turn-order polygon clip", "turn-order portrait ink", "turn-order portrait coverage",
	"board surface particles", "board electric surface", "pixel trail geometry", "pixel trail composite",
	"strike trail additive triangles", "atmosphere additive particles", "enemy shadow dissolve",
	"wisp straight alpha conversion",
]
const DRAGON_GLOW := [
	{"name": "dragon glow sprite", "path": "res://shaders/dragon_body_glow.gdshader", "target": "dragon_rig"},
	{"name": "dragon glow rig polygon", "path": "res://shaders/dragon_body_glow.gdshader", "draw": "polygon_uv_solid", "target": "dragon_rig"},
]
const DIFFICULTY_GEOMETRY := {"name": "difficulty table canvas", "draw": "difficulty_geometry"}
# Native-1203q measured the residual visible draws against the shipping
# scheduler below. The difficulty table closes title idle, so its cheap
# default-canvas draw has no later preparation window.
const TITLE_FIRST_USE_PRIORITY := [
	"difficulty table canvas",
	"turn-order portrait coverage",
	"event hover silhouette",
	"occluded enemy attack outline",
	"masked exit fill", "masked exit ring",
	"occluded tile attack marker", "board unit occlusion and team ink",
	"dragon glow sprite", "dragon glow rig polygon",
	"event reward pool", "shaded room and shop label",
	"board targeting ink",
	"campfire card purge composite", "scavenger title ink",
]
# Release e5ffc8b9c submitted these first two paid ranks before reveal.
# The map band is also an opening draw. Keep these ahead of the new-run tail.
const RELEASE_OPENING_RANKS := 2
const FIRST_RUN_ORDER := ["masked exit", "turn-order portrait coverage", "board targeting ink",
	"event hover silhouette", "occluded enemy attack outline"]
const FIRST_RUN_EXIT_COMPONENTS := ["masked exit fill", "masked exit ring"]
# Native-1203f release-cold visible first-use order. The optional title-only
# tail uses this order after the native-1203q residual draws.
const RELEASE_PRIORITY := [
	["pre-battle panel finish", "acquisition burst", "hidden object silhouette", "outer rim edge silhouette", "panel icon treatment"],
	["board unit occlusion and team ink", "board targeting ink"],
	["board surface particles", "board electric surface"],
	["masked exit fill", "masked exit ring"],
	["card frame reflection", "card rarity gem"],
	["event hover silhouette", "event reward silhouette"],
	["turn-order polygon clip", "turn-order portrait ink"],
	["card action context glow", "card hand cache composite"],
	["occluded tile attack marker"],
	["shaded room and shop label"],
	["occluded enemy attack outline"],
	["campfire card purge composite"],
	["turn-order portrait coverage", "card drawing in hand cache"],
	["event result edge"],
	["event reward pool"],
	["scavenger title ink"],
	["section transition text band"],
]
const COLD_PIPELINE_USEC := 470000
const COSTS_PATH := "res://scripts/canvas_pipeline_costs.json"
const DRAGON_DEFINITIONS = preload("res://data/dragon_body_fx.json")

static func pipeline_slots(recipe: Dictionary) -> int:
	match str(recipe.get("draw", "")):
		"attack_marker", "clip", "route", "difficulty_geometry", "floor_shade", "content_floor_edges", "masked_exit": return 3
		"attack_outline", "stroke", "banner", "polyline", "line", "content_floor_tiles": return 2
		_: return 1

static var _cost_data: Dictionary
static var _warned_estimates: Dictionary

static func cost_data() -> Dictionary:
	if not _cost_data.is_empty(): return _cost_data
	var resource: JSON = ResourceLoader.load(COSTS_PATH, "JSON") as JSON if ResourceLoader.exists(COSTS_PATH, "JSON") else null
	var data: Variant = resource.data if resource != null else null
	if data is Dictionary and data.get("estimates") is Dictionary \
			and data.get("defer_when_budget_short") is Dictionary and data.get("source") is String:
		_cost_data = data
	else:
		_cost_data = {"estimates": {}, "defer_when_budget_short": {}, "source": "Fallback estimate"}
	return _cost_data

static func _estimate(name: String) -> Dictionary:
	var entry: Variant = cost_data()["estimates"].get(name)
	if entry is Dictionary:
		var usec: Variant = entry.get("usec")
		# JSON represents integers as floats. Reject fractions and values
		# outside the exact integer range before converting to microseconds.
		if _valid_usec(usec):
			return entry
	var fallback: Variant = cost_data().get("fallback", [])
	if not cost_data()["estimates"].has(name) and fallback is Array and name in fallback:
		return {"usec": COLD_PIPELINE_USEC}
	if not _warned_estimates.has(name):
		_warned_estimates[name] = true
		push_warning("Canvas prewarm missing or invalid estimate: " + name)
	return {"usec": COLD_PIPELINE_USEC}

static func _valid_usec(usec: Variant) -> bool:
	return (usec is int or usec is float) and usec >= 1 and usec <= 9007199254740991 \
		and floorf(float(usec)) == float(usec)

static func baseline_pair_usec(first: String, second: String) -> int:
	var pairs: Variant = cost_data().get("baseline_pairs")
	if not pairs is Dictionary: return 0
	var following: Variant = pairs.get(first)
	if not following is Dictionary: return 0
	var entry: Variant = following.get(second)
	if not entry is Dictionary: return 0
	var usec: Variant = entry.get("usec")
	return int(usec) if _valid_usec(usec) else 0

static func estimated_compile_usec(recipe: Dictionary) -> int:
	return int(_estimate(recipe["name"])["usec"])

static func release_compile_usec(recipe: Dictionary) -> int:
	var estimate := _estimate(recipe["name"])
	# e5ffc8b9c used the fallback for estimates measured after native-1203g.
	# Preserve its batches on the normal route. A small later measurement
	# can combine several cold variants in a single oversized draw.
	return COLD_PIPELINE_USEC if estimate.has("source") else int(estimate["usec"])

static func first_run_recipes() -> Array[Dictionary]:
	var recipes: Array[Dictionary]
	var library := _recipe_library()
	for name: String in FIRST_RUN_ORDER:
		var recipe: Dictionary = MASKED_EXIT[0].merged({"name": name, "draw": "masked_exit"}, true) \
			if name == "masked exit" else library[name]
		recipes.append(recipe)
	return recipes

static func first_run_usec(recipe: Dictionary) -> int:
	var estimates: Dictionary = cost_data().get("first_run_estimates", {})
	var entry: Dictionary = estimates.get(recipe["name"], {})
	var usec: Variant = entry.get("usec")
	return int(usec) if _valid_usec(usec) else 0

static func destination_for(scene: Node, state: Dictionary) -> Dictionary:
	if state.is_empty(): return {}
	var room: Dictionary = scene.get("_run_engine").room_metadata(state, state.get("current_room", Vector2i.ZERO))
	var combat: Dictionary = state.get("combat_state", {})
	var mode: String = str(state.get("mode", ""))
	var room_type: String = str(room.get("type", ""))
	if mode == "room" or (mode in ["combat", "pre_battle"] and room_type in ["boss", "dragon", "guardian"]):
		mode = room_type
	var boss: String = str(combat.get("boss_id", room.get("boss_id", "")))
	var dragon: Dictionary = DRAGON_DEFINITIONS.data["dragons"].get(boss, {})
	var glow: Dictionary = dragon.get("glow", {})
	if mode in ["combat", "pre_battle", "dragon", "boss"] and not glow.is_empty() and glow.get("show", true):
		mode = "dragon_glow"
	var element: String = str(combat.get("room_element", room.get("element", "")))
	return {"mode": mode, "element": element}

static func for_phase(phase: Phase, continuing: bool, destination_mode: String = "", element: String = "") -> Array[Dictionary]:
	if phase == Phase.FIRST_RUN_COVER: return first_run_recipes()
	var recipes: Array[Dictionary] = preload("res://scripts/typed_arrays.gd").dictionaries([])
	var used: Dictionary
	var library: Dictionary = _recipe_library()
	if phase != Phase.ROOM_ENTRY: _append_group(recipes, used, COVER_INTRO)
	if phase == Phase.COVER_INTRO: return recipes
	if phase != Phase.ROOM_ENTRY: _append_group(recipes, used, TITLE_IDLE)
	if GroundStyle.enabled(): _append_group(recipes, used, PIXEL_GROUND_ENTRY)
	_append_group(recipes, used, RELEASE_GROUND_FLOOR)
	_append_group(recipes, used, GROUND_ENTRY)
	if phase == Phase.LOADING_COVER:
		_append_group(recipes, used, LOADING_COVER)
		if continuing: _append_names(recipes, used, library, CONTINUE_ENTRY_ORDER)
	var added: Dictionary
	if phase == Phase.TITLE_IDLE:
		for group: Array in added_groups():
			for recipe: Dictionary in group: added[recipe["name"]] = true
	elif phase == Phase.LOADING_COVER:
		for rank: Array in RELEASE_PRIORITY:
			for name: String in rank: added[name] = true
	if phase != Phase.TITLE_IDLE: _select_destination(added, destination_mode, element)
	if phase == Phase.TITLE_IDLE:
		_append_group(recipes, used, [DIFFICULTY_GEOMETRY], true)
		for rank: int in RELEASE_OPENING_RANKS:
			for name: String in RELEASE_PRIORITY[rank]:
				_append_group(recipes, used, [library[name]], true)
				if name == "acquisition burst": _append_group(recipes, used, [SECTION_TEXT_BAND], true)
		for name: String in TITLE_FIRST_USE_PRIORITY:
			_append_group(recipes, used, [library[name]], true)
	for rank: Array in RELEASE_PRIORITY:
		for name: String in rank:
			if added.has(name): _append_group(recipes, used, [library[name]], true)
	for group: Array in added_groups():
		for recipe: Dictionary in group:
			if added.has(recipe["name"]): _append_group(recipes, used, [recipe], true)
	return recipes

static func baseline_groups() -> Array:
	return [COVER_INTRO, TITLE_IDLE, PIXEL_GROUND_ENTRY, RELEASE_GROUND_FLOOR, GROUND_ENTRY, LOADING_COVER]

static func added_groups() -> Array:
	return [[DIFFICULTY_GEOMETRY], PRE_BATTLE, RIM_SHADERS, [UI_ICON], FIRST_COMBAT, ELEMENTAL,
		MASKED_EXIT, BOARD_READY, EVENT_REWARD, [CONTENT_ATTACK, SHADED_LABEL, ATTACK_OCCLUSION],
		CAMPFIRE, SCAVENGER, [SECTION_TEXT_BAND], DRAGON_GLOW, [ENEMY_SHADOW_DISSOLVE]]

static func catalog() -> Dictionary:
	var rows: Dictionary
	var baseline: Dictionary = _baseline_names()
	for name: String in _recipe_library():
		var continuing: bool = name in CONTINUE_ENTRY_ORDER
		rows[name] = {
			"class": "baseline" if name in baseline or continuing else "added",
			"baseline_continue_only": continuing,
			"estimate": _estimate(name),
		}
	var first_run: Dictionary = cost_data().get("first_run_estimates", {})
	if first_run.has("masked exit"):
		rows["masked exit"] = {"class": "added", "baseline_continue_only": false, "estimate": first_run["masked exit"]}
	return {"recipes": rows, "defer_when_budget_short": cost_data()["defer_when_budget_short"],
		"estimate_source": cost_data()["source"], "first_run_estimates": first_run}

static func _baseline_names() -> Dictionary:
	var names: Dictionary
	for group: Array in baseline_groups():
		for recipe: Dictionary in group: names[recipe["name"]] = true
	return names

static func _recipe_library() -> Dictionary:
	var library: Dictionary
	for group: Array in baseline_groups() + added_groups():
		for recipe: Dictionary in group: library[recipe["name"]] = recipe
	return library

static func _append_names(recipes: Array[Dictionary], used: Dictionary, library: Dictionary, names: Array) -> void:
	for name: String in names:
		_append_group(recipes, used, [library[name]])

static func _append_group(recipes: Array[Dictionary], used: Dictionary, group: Array, added: bool = false) -> void:
	for recipe: Dictionary in group:
		var name: String = recipe["name"]
		if used.has(name): continue
		recipes.append(recipe.merged({"paid_cover": true}) if added else recipe)
		used[name] = true

static func _select_destination(added: Dictionary, mode: String, element: String) -> void:
	var ranks: Array
	match mode:
		"campfire": ranks = [11]
		"scavenger": ranks = [15]
		"event", "mystery": ranks = [5, 13, 14]
		"treasure", "graftwright":
			added[UI_ICON["name"]] = true
			added[SHADED_LABEL["name"]] = true
		"", "combat", "pre_battle", "guardian", "dragon", "dragon_glow", "boss":
			ranks = [0, 1, 3, 4, 6, 7, 8, 10, 12]
			if mode == "dragon_glow":
				for recipe: Dictionary in DRAGON_GLOW: added[recipe["name"]] = true
			for name: String in ["pixel trail geometry", "pixel trail composite", "strike trail additive triangles"]:
				added[name] = true
			if element in ["", "lightning"]:
				ranks.append(2)
				added["wisp straight alpha conversion"] = true
	for rank: int in ranks:
		for name: String in RELEASE_PRIORITY[rank]: added[name] = true
