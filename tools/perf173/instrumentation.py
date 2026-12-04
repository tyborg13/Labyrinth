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
FIRST_SESSION_DRAW_LINES = {
    "acquisition_burst.gd": {
        "draw_rect(Rect2(-Vector2.ONE, Vector2(2.0, 2.0)), Color.WHITE)": ("self", "rect"),
    },
    "board_occlusion_unit_attacks.gd": {
        "Threats.draw_tile_outline(self, paint)": ("self", "polyline"),
    },
    "targeted_tile_highlight.gd": {
        "draw_rect(Rect2(-extent, extent * 2.0), Color.WHITE)": ("self", "rect"),
    },
    "new_descent_panel.gd": {
        'Frame.draw_fill(self, rect, Color(Color("1f1913"), 0.97), Color(Color("0f0c09"), 0.98), 3)': ("self", "polygon_color"),
        "Frame.draw_corner_brackets(self, rect, Palette.GOLD, 46, 4, -2)": ("self", "line"),
        "Frame.draw_gilding(self, rect, Palette.GOLD_DIM, 1.0, 7.0, 3.0, false)": ("self", "polyline"),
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


def applies(name, first_session=False):
    return (name in UPLOAD_FILES | DRAW_LINES.keys() | IMPORT_LINES.keys() |
            {"canvas_pipeline_prewarm.gd", "combat_art_treatment.gd", "menu_run_transition.gd"}
            or first_session and name in FIRST_SESSION_DRAW_LINES.keys() |
            {"performance_telemetry.gd", "turn_order_portrait_coverage.gd"})


def witnesses(path, line_number, line, *, first_session=False):
    """Return instrumentation around one original source line."""
    name = path.name
    statement = line.strip()
    site = json.dumps(f"res://scripts/{name}:{line_number}")
    texture_source = site
    if first_session and name == "asset_loader.gd" and statement in {
        "_texture_cache[path] = _tag_texture_source(ImageTexture.create_from_image(image), path)",
        "return ImageTexture.create_from_image(image) if image != null else null",
        "if source != null: texture = ImageTexture.create_from_image(source)",
    }:
        texture_source = "path"
    indent = line[:len(line) - len(line.lstrip())]
    before, after = [], []

    if "ImageTexture.create_from_image(" in line and name in UPLOAD_FILES:
        start = line.index("ImageTexture.create_from_image(") + len("ImageTexture.create_from_image(")
        depth = 1
        for end in range(start, len(line)):
            depth += (line[end] == "(") - (line[end] == ")")
            if depth == 0:
                arguments = [line[start:end], texture_source]
                if texture_source != site:
                    arguments.append(site)
                line = line[:start] + ", ".join(arguments) + line[end:]
                line = line.replace("ImageTexture.create_from_image(", LEDGER + ".image(", 1)
                break

    if statement == "if mask.create_from_images(planes) != OK:" and name == "board_occlusion_silhouettes.gd":
        line = line.replace("mask.create_from_images(planes)", f"{LEDGER}.layered(mask, planes, {site})")
    if name == "board_pixel_surface_layer.gd" and statement == 'add_child(_floor)':
        after.append(f'{LEDGER}.watch(_floor, "rect")')
    if name == "canvas_pipeline_prewarm.gd" and statement == "_viewport.add_child(sample)":
        before.append(f"sample.draw.connect({LEDGER}.recipe.bind(sample, recipe))")
    if first_session and name == "canvas_pipeline_prewarm.gd":
        if statement == "_settle_reservation(draw_usec, frame_usec)":
            before.append("if _headless: draw_usec = _batch_reserved_usec")
        if statement == '_warmed[key] = sample.material':
            after.append(f'{LEDGER}.prewarm_completed(self, entry["recipe"])')
        if statement.startswith("var added_work_usec:"):
            line = line.replace("if not _headless and not", "if not")
        if statement.startswith("if _headless or _quick_start_work_usec == 0"):
            line = line.replace("if _headless or ", "if ")
        if statement == "worker._source = source":
            after.append(f"{LEDGER}.prewarm_started(worker, Recipes.Phase.keys()[phase])")
        if statement == "_stopped = true":
            after.append(f"{LEDGER}.prewarm_stopped(self, _recipes.size(), _batch.size() if not _rendered else 0)")
        if statement in ("_warmed.merge(_batch)", "_draw_started = 0"):
            after.append(f"{LEDGER}.prewarm_rendered(self)")
        if statement == "_charge_cover(_budget_root, charged_usec)":
            after.append(f"{LEDGER}.cover_cost(self, draw_usec, setup_usec, charged_usec - draw_usec - setup_usec)")
        if statement == "_charge_cover(_budget_root, Time.get_ticks_usec() - build_started_usec)":
            after.append(f"{LEDGER}.cover_cost(self, 0, Time.get_ticks_usec() - build_started_usec, 0)")
        if statement == "_charge_cover(_budget_root, _quick_start_work_usec)":
            after.append(f'{LEDGER}.loading_prewarm_us["work_overhead"] += _quick_start_work_usec')
        if statement == "if sample.material != null: sample.material.resource_name = recipe[\"name\"]":
            after.append(f"{LEDGER}.prewarm_submitted(self, recipe[\"name\"])")
    if name == "board_occlusion_silhouettes.gd" and statement == "shader.code = code":
        source = "source.shader" if "var code: String = source.shader.code" in path.read_text() else "source"
        after.append(f"{LEDGER}.tag(shader, {source}, {site})")
    draw = DRAW_LINES.get(name, {}).get(statement)
    if first_session and draw is None:
        draw = FIRST_SESSION_DRAW_LINES.get(name, {}).get(statement)
    if draw:
        owner, command = draw
        before.append(f"{LEDGER}.observe({owner}, {json.dumps(command)})")
    if first_session and name == "turn_order_portrait_coverage.gd":
        if statement == "RenderingServer.canvas_item_add_polygon(parent, points, PackedColorArray([Color.WHITE]))":
            before.append(f'{LEDGER}.observe(mask, "polygon_solid", material, _viewport)')
    if name == "board_occlusion_alpha.gd" and statement == "var output: RID = _rd.texture_create(format, RDTextureView.new())":
        after.append(f"if output.is_valid(): {LEDGER}.r8_allocation(format, {site})")
    if name == "menu_run_transition.gd" and statement == '_performance_timings[section + "_finished_usec"] = now_usec':
        after.append('get_tree().root.set_meta("perf173_preparation_spans", _performance_timings)')
    if first_session and name == "menu_run_transition.gd":
        if statement == "_input_locked = true":
            after.append(f"{LEDGER}.loading_begin()")
        if statement == "PipelinePrewarm.charge_reveal_wait(root, join_usec)":
            after.append(f"{LEDGER}.cover_wait(join_usec)")
        if statement == 'transition._performance_timings["first_run_canvas_usec"] = extra_usec':
            after.append(f'{LEDGER}.first_run_extra_us += extra_usec')
        if statement == "transition._surface.hide()":
            before.append(f"{LEDGER}.loading_reveal()")
    if first_session and name == "menu_run_transition.gd" and statement == "transition._release_audio_preparation()":
        # The release sequence also aborts or tears down. The fixture handoff
        # belongs only to the successful, still-covered boot.
        if line.startswith("\t") and not line.startswith("\t\t"):
            before += ['if tree.root.has_meta(&"perf174_tour_fixture"):',
                       '\tawait load("res://tools/hitch_census/tour.gd").prepare_fixture_under_cover(transition.destination, tree, _present_frame_for.bind(tree), _loading_is_active.bind(transition))',
                       '\tif not _loading_is_active(transition): return']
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
        if first_session and statement == '_slice_op("draw_colored_polygon", [polygon, EXIT_HIGHLIGHT])':
            before.append(f'if _render_layer_kind == "content_show_through": {LEDGER}.observe(self, "polygon_solid")')
        if first_session and statement == "draw_polyline(points, color, width, true)":
            before.append(f'if _render_layer_kind == "content_show_through": {LEDGER}.observe(self, "polyline")')
    if name == "combat_board_view.gd" and re.match(r"canvas\.draw_mesh\((shadow_mesh|mesh), null,", statement):
        before.append(f'if multiplier != null: {LEDGER}.observe(multiplier, "mesh_color")')
    if first_session and name == "performance_telemetry.gd" and statement == "return ResourceLoader.load(path)":
        line = (f"{indent}var _perf174_cached: bool = ResourceLoader.has_cached(path)\n"
                f"{indent}var _perf174_resource: Resource = ResourceLoader.load(path)\n"
                f"{indent}{LEDGER}.imported(path, _perf174_resource, _perf174_cached, {site})\n"
                f"{indent}return _perf174_resource\n")
    if statement in IMPORT_LINES.get(name, {}) and not (first_session and name == "asset_loader.gd"):
        member = IMPORT_LINES[name][statement]
        before.append(f"var _perf173_cached_{line_number}: bool = ResourceLoader.has_cached(path)")
        creating_site = f", {site}" if first_session else ""
        after.append(f"{LEDGER}.imported(path, {member}, _perf173_cached_{line_number}{creating_site})")
    return "".join(indent + text + "\n" for text in before), line, "".join(indent + text + "\n" for text in after)
