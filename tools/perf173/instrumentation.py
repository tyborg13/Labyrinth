"""Add renderer witnesses to the disposable Godot project."""

import json
import re

LEDGER = 'preload("res://tools/perf173/draw_work.gd")'

UPLOAD_FILES = {
    "asset_loader.gd", "board_occlusion_alpha.gd", "board_occlusion_silhouettes.gd",
    "board_occlusion_sources.gd", "board_pixel_surface_layer.gd",
    "board_pixel_surface_atlas_motion.gd", "tile_burst_fx.gd",
}
DRAW_LINES = {
    "board_ground_fx_stamp.gd": {
        "draw_rect(Rect2(Vector2.ZERO, Vector2.ONE), Color.WHITE)": ("self", "rect"),
    },
    "board_pixel_surface_stamp.gd": {"draw_rect(_paint_bounds, Color.WHITE)": ("self", "rect")},
    "board_occlusion_silhouettes.gd": {"draw_rect(bounds, Color.WHITE)": ("self", "rect")},
    "combat_board_view.gd": {
        "multiplier.draw_texture_rect(command[1], command[2], false, command[3])": ("multiplier", "texture_rect"),
        "multiplier.draw_colored_polygon(points, Color(SHADOW_COLOR.r, SHADOW_COLOR.g, SHADOW_COLOR.b, alpha))": ("multiplier", "polygon_solid"),
    },
}
IMPORT_LINES = {
    "board_pixel_surface_decals.gd": {
        "texture = load(path) as Texture2D": "texture",
    },
    "asset_loader.gd": {
        'var loaded: Resource = (_hitch_sink().hitch_resource_load(path) if _hitch_trace_enabled else load(path))': "loaded",
    },
    "tile_burst_fx.gd": {
        "var texture: Texture2D = ResourceLoader.load(path) if ResourceLoader.exists(path) else ImageTexture.create_from_image(Image.load_from_file(path))": "texture",
    },
}


def applies(name):
    return name in UPLOAD_FILES | DRAW_LINES.keys() | IMPORT_LINES.keys() | {"canvas_pipeline_prewarm.gd", "combat_art_treatment.gd", "menu_run_transition.gd"}


def witnesses(path, line_number, line):
    """Return instrumentation around one original source line."""
    name = path.name
    statement = line.strip()
    site = json.dumps(f"res://scripts/{name}:{line_number}")
    indent = line[:len(line) - len(line.lstrip())]
    before, after = [], []

    if "ImageTexture.create_from_image(" in line and name in UPLOAD_FILES:
        start = line.index("ImageTexture.create_from_image(") + len("ImageTexture.create_from_image(")
        depth = 1
        for end in range(start, len(line)):
            depth += (line[end] == "(") - (line[end] == ")")
            if depth == 0:
                line = line[:start] + ", ".join((line[start:end], site)) + line[end:]
                line = line.replace("ImageTexture.create_from_image(", LEDGER + ".image(", 1)
                break

    if statement == "if mask.create_from_images(planes) != OK:" and name == "board_occlusion_silhouettes.gd":
        line = line.replace("mask.create_from_images(planes)", f"{LEDGER}.layered(mask, planes, {site})")
    if name == "board_pixel_surface_layer.gd" and statement == 'add_child(_floor)':
        after.append(f'{LEDGER}.watch(_floor, "rect")')
    if name == "canvas_pipeline_prewarm.gd" and statement == "_viewport.add_child(sample)":
        before.append(f"sample.draw.connect({LEDGER}.recipe.bind(sample, recipe))")
    if name == "board_occlusion_silhouettes.gd" and statement == "shader.code = code":
        source = "source.shader" if "var code: String = source.shader.code" in path.read_text() else "source"
        after.append(f"{LEDGER}.tag(shader, {source}, {site})")
    if statement in DRAW_LINES.get(name, {}):
        owner, command = DRAW_LINES[name][statement]
        before.append(f"{LEDGER}.observe({owner}, {json.dumps(command)})")
    if name == "board_occlusion_alpha.gd" and statement == "var output: RID = _rd.texture_create(format, RDTextureView.new())":
        after.append(f"if output.is_valid(): {LEDGER}.r8_allocation(format, {site})")
    if name == "menu_run_transition.gd" and statement == '_performance_timings[section + "_finished_usec"] = now_usec':
        after.append('get_tree().root.set_meta("perf173_preparation_spans", _performance_timings)')
    if name == "combat_art_treatment.gd" and statement == "canvas.draw_polygon(points, colors, tagged, texture)":
        before.append(f'{LEDGER}.observe(canvas, "polygon_uv_solid" if colors.size() == 1 else "polygon_uv")')
    if name == "tile_burst_fx.gd" and statement == "draw_rect(Rect2(0, 0, 1, 1), Color.WHITE)":
        before.append(f'{LEDGER}.observe(self, "rect")')
    if name == "combat_board_view.gd":
        floor_commands = {
            "draw_colored_polygon(polygon, base_color)": "polygon_solid",
            "draw_polyline(polygon, GRID_OUTLINE, 2.0, true)": "polyline",
            "draw_polygon(points, PackedColorArray([Color(0.035, 0.028, 0.035, 0.38), Color(0.035, 0.028, 0.035, 0.38), Color.TRANSPARENT, Color.TRANSPARENT]))": "polygon_color",
        }
        if statement in floor_commands:
            before.append(f'{LEDGER}.observe(self, "{floor_commands[statement]}")')
    if name == "combat_board_view.gd" and re.match(r"canvas\.draw_mesh\((shadow_mesh|mesh), null,", statement):
        before.append(f'if multiplier != null: {LEDGER}.observe(multiplier, "mesh_color")')
    if statement in IMPORT_LINES.get(name, {}):
        member = IMPORT_LINES[name][statement]
        before.append(f"var _perf173_cached_{line_number}: bool = ResourceLoader.has_cached(path)")
        after.append(f"{LEDGER}.imported(path, {member}, _perf173_cached_{line_number})")
    return "".join(indent + text + "\n" for text in before), line, "".join(indent + text + "\n" for text in after)
