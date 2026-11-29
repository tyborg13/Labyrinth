"""Run the drr-01 builder and staging pipeline in an isolated candidate tree."""
import collections
import hashlib
import importlib.util
import os
import shutil
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

from measure import CASE, JOB, ROOT, TOOLS, VIEWS, gate, owned_canvas
from build_case import register, write_json
from seams import crop_slice, repaint_seams
from stage_assets import UNIT

DENSITY = ROOT / "spec/assets/board_pixel_density"
IDENTITY = ROOT / "spec/art_identity"
SHADOW = ROOT / "assets/generated/unit_shadow_cache.res"
PINS = ROOT / "tests/approved_asset_pins.json"
ASSET_NAMES = {"tail", "tail_socket"}
FILTER_EDGE_CELLS = 2
STAGE_INPUTS = (
    "scripts/actor_presentation.gd", "scripts/iskaldra_cutout/motion.gd", "data/dragon_body_fx.json",
    "tools/dfx03/showcase/fronts.json", "tools/process_board_density.py", "tools/pixel_density.py",
    "tools/drr01/build_case.py", "tools/drr01/process_sources.py", "tools/drr01/stage_assets.py",
    "tools/humanoid_cutout/density_partitions.py",
)


def copy(root, path):
    relative = path.relative_to(ROOT) if path.is_absolute() else path
    target = root / relative
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(ROOT / relative, target)
    return target


def run(*args, root=ROOT, **env):
    subprocess.run([str(arg) for arg in args], cwd=root, check=True,
                   env={**os.environ, "PYTHONDONTWRITEBYTECODE": "1", **env})


def tool(*args, root=ROOT):
    run(sys.executable, *args, root=root)


def engine(capture, *args, native=False):
    if native:
        run(sys.executable, "tools/visual_probe_runner.py", "tools/drr11/rebake.gd", "--task-id", "drr-11",
             "--no-headless", "--display-driver", "macos", "--audio-driver", "Dummy",
             "--expect-size", "255x255", "--proof-contract", "tools/drr11/rebake_contract.json",
             "--result-manifest", capture / "rebake.json", "--", *args, LABYRINTH_CEL_LOOK="off")
    else:
        run(sys.executable, "tools/godot_task_runner.py", "--task-id", "drr-11", "--stream", "--", "godot", "--headless",
             "--path", ".", "--script", "tools/drr11/rebake.gd", "--", *args, LABYRINTH_CEL_LOOK="off")


def candidate_tree(root):
    for src in (CASE, JOB, ROOT / UNIT, DENSITY / "sources" / UNIT):
        shutil.copytree(src, root / src.relative_to(ROOT))
    hero = gate.read_json(DENSITY / "registry.json")["hero_reference"]
    for path in (*STAGE_INPUTS, DENSITY / "registry.json", DENSITY / "outputs.json",
                 DENSITY / "sources" / hero, SHADOW, PINS):
        copy(root, Path(path))
    # Only Python imports traverse this link. All writable stage paths are real
    # files inside the candidate tree.
    (root / "tools/cutout_pipeline").symlink_to(TOOLS / "cutout_pipeline", target_is_directory=True)


def bindings(kit_path, edit, mask, box, raw):
    kit = gate.read_json(kit_path)
    steps = kit.setdefault("raw_steps", [])
    raw_input = {"previous_output_pixel_sha256": gate.pixel_digest(raw)} if steps else kit.pop("raw_input")
    new_names = []
    for label in ("edit", "mask"):
        filename = f"raw_inputs/drr11_{label}.png"
        counter = 2
        while (kit_path.parent / filename).exists():
            filename = f"raw_inputs/drr11_{label}_{counter}.png"
            counter += 1
        new_names.append(filename)
    edit_name, mask_name = new_names
    edit_path = kit_path.parent / edit_name
    mask_path = kit_path.parent / mask_name
    shutil.copyfile(edit, edit_path)
    mask.save(mask_path)
    composite = gate.composite_region(raw, gate.rgba(edit_path), box, mask)
    steps.append({
        "kind": "composite_region",
        "inputs": {"raw": raw_input, "edit": {"path": edit_name, "sha256": file_sha(edit_path)},
                   "mask": {"path": mask_name, "sha256": file_sha(mask_path)}},
        "parameters": {"box": box, "resample": "LANCZOS", "preserve_processing_frame": True},
        "output_raw_pixel_sha256": gate.pixel_digest(composite),
    })
    kit["kit_version"] = gate.adoption_version(kit)
    gate.write_json(kit_path, kit)
    return composite, [edit_path, mask_path]


def file_sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def trace_tail(alpha, opaque):
    """Trace the inside centres along the pixel boundary, retaining concavities."""
    yy, xx = np.nonzero(alpha)
    inside = set(zip(xx.tolist(), yy.tolist()))
    edges = collections.defaultdict(list)
    for x, y in sorted(inside):
        for neighbor, start, end in (
            ((x, y - 1), (x, y), (x + 1, y)), ((x + 1, y), (x + 1, y), (x + 1, y + 1)),
            ((x, y + 1), (x + 1, y + 1), (x, y + 1)), ((x - 1, y), (x, y + 1), (x, y)),
        ):
            if neighbor not in inside:
                edges[start].append((end, (x, y)))
    polygons = []
    while edges:
        start = next(iter(edges))
        point = start
        polygon = []
        while True:
            end, center = edges[point].pop()
            if not edges[point]:
                del edges[point]
            if not polygon or polygon[-1] != center:
                polygon.append(center)
            point = end
            if point == start:
                break
        if len(polygon) > 2:
            polygons.append(polygon)
    witness = Image.new("1", (alpha.shape[1], alpha.shape[0]))
    for polygon in polygons:
        ImageDraw.Draw(witness).polygon(polygon, fill=1)
    if np.array_equal(np.asarray(witness) & opaque, alpha):
        return polygons
    # A one-pixel island or hole can make a filled contour ambiguous in PIL.
    return row_polygons(alpha)


def row_polygons(alpha):
    # Encode the exact row spans in the same priority polygon format.
    result = []
    for y in np.flatnonzero(alpha.any(axis=1)):
        starts = np.flatnonzero(np.diff(np.r_[False, alpha[y], False]))
        for left, right in starts.reshape(-1, 2):
            x0, x1 = int(left), int(right - 1)
            row = int(y)
            result.append([(x0, row), (x1, row), (x1, row), (x0, row)])
    return result


def keep_seam_canvas(part, staged, case, expected_image):
    """Validate the builder's ownership, then pad back to the approved canvas."""
    rebuilt = gate.rgba(case / staged["file"])
    box = expected_image.getbbox()
    expected_offset = [part["offset"][i] + box[i] for i in range(2)]
    if (staged != {**part, "offset": expected_offset}
            or rebuilt.tobytes() != expected_image.crop(box).tobytes()):
        raise ValueError(f"rebuild would change case part {part['name']} ownership")
    expected_image.save(case / part["file"])
    staged.update(part)


def repaint_registration(view, registration, processed, mask, layout, approved, definition, seams):
    protected = np.asarray(owned_canvas(view, {p["name"] for p in layout["parts"]} - ASSET_NAMES)) > 0
    repaint = registration.register(gate.rgba(processed))
    pixels = np.array(repaint)
    registration.carry_seam_overrides(pixels)
    touched = np.any(pixels != approved, axis=2)
    edit_extent = np.asarray(registration.registered_mask(mask)) > 0
    # A filter cell on the edge can be touched even when a majority of its
    # input samples are outside the mask. Restrict the search to those cells.
    if np.any(touched & ~protected & ~gate.morphology(edit_extent, FILTER_EDGE_CELLS, dilate=True)):
        raise ValueError("candidate changes registration outside the tail neighbourhood")
    additions, seam_parts = {}, set()
    if seams is None:
        # The warp tool scores the existing tail-only edit.
        pixels[protected] = approved[protected]
        tail = (pixels[..., 3] > 0) & ~protected
    else:
        tail, additions, seam_parts = repaint_seams(view, layout, approved, pixels, protected, seams)
        rows, cols = np.nonzero(np.any(np.asarray(repaint) != pixels, axis=2))
        definition["tail_registration_overrides"] = {
            "input_pixel_sha256": gate.pixel_digest(repaint),
            "pixels": np.column_stack((cols, rows, pixels[rows, cols])).tolist(),
        }
    if not tail.any():
        raise ValueError("edit removed the entire tail")
    polygons = trace_tail(tail, pixels[..., 3] > 0)
    if not polygons:
        raise ValueError("candidate has no tail ownership polygon")
    # drr-01 remaps landmarks using a uniform height ratio. Invert that
    # map here, even though the actual nearest raster has a rounded width.
    ratio = registration.registered_size[1] / (registration.crop[3] - registration.crop[1])

    def source_polygons(name, shapes):
        return [[name, (((np.asarray(poly) - registration.registered_origin) / ratio)
                        + registration.crop[:2]).tolist()] for poly in shapes]

    tail_polys = source_polygons("tail", polygons)
    priority = definition["priority_polygons"]
    if seams is None:
        first = next(i for i, row in enumerate(priority) if row[0] == "tail")
        definition["priority_polygons"] = (
            priority[:first] + tail_polys + [row for row in priority[first:] if row[0] != "tail"])
    else:
        seam_polys = [row for name, extra in additions.items() for row in source_polygons(name, row_polygons(extra))]
        definition["priority_polygons"] = seam_polys + tail_polys + [row for row in priority if row[0] != "tail"]
    print(f"DRR11 REGISTERED {view} tail_polygons={len(polygons)} protected_border_px={int((touched & protected).sum())}")
    return pixels, additions, seam_parts


def rebuild_case(root, view, registration, processed, mask, identity, seams=None):
    case = root / CASE.relative_to(ROOT)
    layout = gate.read_json(case / "layouts" / f"{view}.json")
    approved = np.asarray(gate.rgba(case / "source" / f"{view}_registered.png"))
    height = int(registration.registered_size[1])
    _, remap = register(view, registration.base_processed, height)
    anatomy_path = case / "source/anatomy.json"
    anatomy = gate.read_json(anatomy_path)
    pixels, additions, seam_parts = approved, {}, set()
    if not identity:
        pixels, additions, seam_parts = repaint_registration(
            view, registration, processed, mask, layout, approved, anatomy[view], seams)
        write_json(anatomy_path, anatomy)
    edited = Image.fromarray(pixels)

    # Load a private module instance. The historical CLI refits the full
    # silhouette; give its build entry point the approved fixed registration.
    spec = importlib.util.spec_from_file_location("drr11_case_builder", TOOLS / "drr01/build_case.py")
    builder = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(builder)
    builder.ROOT, builder.CASE, builder.JOB = root, case, root / JOB.relative_to(ROOT)
    builder.register = lambda _view, _source, _height: (edited, remap)
    builder.build(view, height, layout["idle_height_ratio"], anatomy)
    candidate_layout = case / "layouts" / f"{view}.json"
    candidate = gate.read_json(candidate_layout)
    staged_parts = {row["name"]: row for row in candidate["parts"]}
    for part in layout["parts"]:
        if part["name"] in ASSET_NAMES:
            continue
        staged = staged_parts[part["name"]]
        if part["z_index"] < 0:
            # Some hidden seam crops overlap visible tail paint in the rest
            # assembly. They keep their original hidden paint and placement.
            shutil.copyfile(CASE / part["file"], case / part["file"])
            staged.update(part)
        elif part["name"] in seam_parts:
            original = gate.rgba(CASE / part["file"])
            local = crop_slice(part, original.size)
            expected = np.array(original)
            edit = seams.band[local] & ((expected[..., 3] > 0) | additions[part["name"]][local])
            expected[edit] = pixels[local][edit]
            keep_seam_canvas(part, staged, case, Image.fromarray(expected))
        elif registration.overrides is not None:
            keep_seam_canvas(part, staged, case, gate.rgba(CASE / part["file"]))
            shutil.copyfile(CASE / part["file"], case / part["file"])
        elif staged != part or (case / part["file"]).read_bytes() != (CASE / part["file"]).read_bytes():
            raise ValueError(f"rebuild would change case part {part['name']}")
    if seams is not None or registration.overrides is not None:
        candidate["parts"] = [staged_parts[part["name"]] for part in layout["parts"]]
        # Each mesh still uses the approved full canvas and bind weights.
        candidate["joint_meshes"] = layout["joint_meshes"]
    write_json(candidate_layout, candidate)
    return seam_parts


def density_partitions(root, view, seam_parts):
    """Use existing density partitions to prevent cleanup crossing a seam."""
    registry_path = root / DENSITY.relative_to(ROOT) / "registry.json"
    registry = gate.read_json(registry_path)
    entry = next(row for row in registry["entries"] if row["id"] == "iskaldra")
    partitions = entry.setdefault("source_partitions", {})
    case = root / CASE.relative_to(ROOT)
    layout = gate.read_json(case / "layouts" / f"{view}.json")
    paths = []
    for part in layout["parts"]:
        if part["name"] not in seam_parts:
            continue
        file = part["file"]
        runtime = UNIT / Path(file).relative_to("assets")
        before, after = (np.asarray(gate.rgba(directory / file)) for directory in (CASE, case))
        mask = Image.new("L", tuple(layout["canvas_size"]))
        mask.paste(Image.fromarray(np.any(before != after, axis=2).astype(np.uint8) * 255), tuple(part["offset"]))
        prefix = f"drr11_seam_{view}_{part['name']}"
        baseline_path = case / "source" / f"{prefix}_outside.png"
        mask_path = case / "source" / f"{prefix}_mask.png"
        shutil.copyfile(ROOT / runtime, baseline_path)
        mask.save(mask_path)
        partitions[str(runtime)] = {
            "mask": {"path": str(mask_path.relative_to(root)), "sha256": file_sha(mask_path)},
            "source_offset": part["offset"],
            "outside": {"path": str(baseline_path.relative_to(root)), "sha256": file_sha(baseline_path),
                        "offset": part["offset"]},
        }
        paths.extend((mask_path, baseline_path))
    write_json(registry_path, registry)
    return paths


def stage(root, seam_view=None, band=None, seam_parts=()):
    partitions = density_partitions(root, seam_view, seam_parts) if seam_parts else []
    tool("tools/drr01/stage_assets.py", "stage", root=root)
    # The broad original stage also updates these on a new rig. This edit
    # inherits the production registration, motion and body FX verbatim.
    for path in STAGE_INPUTS[:3]:
        copy(root, Path(path))
    for view in VIEWS:
        path = UNIT / f"{view}.json"
        before = gate.read_json(ROOT / path)
        after = gate.read_json(root / path)
        after["joints"]["root"] = before["joints"]["root"]
        after["rest_source_sha256"] = before["rest_source_sha256"]
        write_json(root / path, after)
        for key in ("joints", "landmarks", "joint_meshes"):
            if before[key] != after[key]:
                raise ValueError(f"staging would change the Option A {view} {key}")
        for part in before["parts"]:
            if part["name"] not in ASSET_NAMES:
                staged = next(row for row in after["parts"] if row["name"] == part["name"])
                if staged != part:
                    raise ValueError(f"staging would change {view} {part['name']} layout")
                original = gate.rgba(ROOT / UNIT / part["file"])
                candidate = gate.rgba(root / UNIT / part["file"])
                if view == seam_view and part["name"] in seam_parts:
                    outside = ~band[crop_slice(part, original.size)]
                    if original.size != candidate.size or np.any(
                            np.asarray(original)[outside] != np.asarray(candidate)[outside]):
                        raise ValueError(f"staging would change {view} {part['name']} paint outside the seam band")
                    continue
                if original.size != candidate.size or original.tobytes() != candidate.tobytes():
                    raise ValueError(f"staging would change {view} {part['name']} paint")
                print(f"DRR11 PARTS_UNCHANGED {part['name']} mean_abs=0 view={view}")
    return partitions


def software_rest(root, view):
    """Dry-run rest preview. The real installer uses the renderer probe."""
    layout = gate.read_json(root / UNIT / f"{view}.json")
    out = Image.new("RGBA", tuple(layout["canvas_size"]))
    for part in sorted(layout["parts"], key=lambda row: row["z_index"]):
        out.alpha_composite(gate.rgba(root / UNIT / part["file"]), tuple(part["offset"]))
    return out
