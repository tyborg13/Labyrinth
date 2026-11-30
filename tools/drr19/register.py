"""Register the protected rear at its gate pixel scale and author source-space skins."""

from pathlib import Path
import shutil
import tempfile

import numpy as np
from PIL import Image

from adopt import BASE, CASE, HERE, LAYOUT, OUT, ROOT, SOURCE, KEEP_IMPORT, digest, read, rgba, write
from cutout_pipeline.assets import segment, skin_mesh
from cutout_pipeline.cases import fork_case
from drr05.footprint import contact, load_parts

LEGS = ("fore_near", "fore_far", "hind_near", "hind_far")
FEET = tuple("claw_" + leg for leg in LEGS)
CHAINS = {leg: (leg, "bend_" + leg, "claw_" + leg) for leg in LEGS}
SOURCE_SIZE = (255, 255)


def island_overrides(result, split, transfers, register):
    # A seed names a connected fringe left by a cut. Transfer existing RGBA
    # to the adjacent anatomical owner identified on the registered painting.
    parts = {}
    for row in result["parts"]:
        mask = np.asarray(rgba(split / row["file"]))[..., 3]
        y, x = np.nonzero(mask)
        ox, oy = row["offset"]
        parts[row["name"]] = set(zip(x + ox, y + oy))
    overrides = []
    for old, seed, new in transfers:
        group = parts[old]
        start = tuple(register(seed))
        if start not in group:
            raise ValueError(f"TODO_DESIGN_vyraketh_rear_registration: {old} cut no longer contains {start}")
        pending = [start]
        group.remove(start)
        while pending:
            x, y = pending.pop()
            overrides.append({"point": [int(x), int(y)], "name": new})
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    pixel = x + dx, y + dy
                    if pixel in group:
                        group.remove(pixel)
                        pending.append(pixel)
        if not group:
            raise ValueError(f"TODO_DESIGN_vyraketh_rear_registration: transfer would consume all of {old}")
    return overrides


def paint_parts(image, definition, register, scratch):
    ownership = {"priority_polygons": [[name, [register(point) for point in polygon]]
                                      for name, polygon in definition["ownership"]]}
    source = scratch / "registered.png"
    image.save(source)
    write(scratch / "ownership.json", ownership)
    output = scratch / "split"
    result = segment(source, scratch / "ownership.json", output)
    if definition.get("island_transfers"):
        ownership["pixel_overrides"] = island_overrides(result, output, definition["island_transfers"], register)
        write(scratch / "ownership.json", ownership)
        output = scratch / "final_split"
        result = segment(source, scratch / "ownership.json", output)
    OUT.mkdir(parents=True, exist_ok=True)
    if not result["ok"] or rgba(output / "reconstructed.png").tobytes() != image.tobytes():
        shutil.copyfile(output / "ownership.png", OUT / "TODO_DESIGN_paint_registration.png")
        raise ValueError(f"TODO_DESIGN_paint_registration: {result['unassigned_pixels']} unowned pixels")
    return {row["name"]: (rgba(output / row["file"]), row["offset"])
            for row in result["parts"]}, ownership


def masks(parts):
    return {name: (name, np.asarray(offset), np.asarray(image)[..., 3] > 0)
            for name, (image, offset) in parts.items() if name in FEET}


def registration(plate, definition):
    # Transfer anatomical annotations to a replacement canvas. The gate image
    # itself stays at its native pixel coordinates and is never resampled.
    base = np.asarray(definition["reference_bounds"])
    bounds = np.asarray(plate.getbbox())
    ratio = (bounds[2:] - bounds[:2]) / (base[2:] - base[:2])
    return lambda point: np.rint(bounds[:2] + (np.asarray(point) - base[:2]) * ratio).astype(int).tolist()


def skin_fields(joints):
    def point(name):
        return np.asarray(joints[name]["position"])

    def field(bones, *bands):
        return dict(bones=bones, grid=[2, 1], bands=[
            dict(center=np.asarray(center).tolist(), axis=np.asarray(axis).tolist(), width=float(width))
            for center, axis, width in bands
        ])

    fields = {}
    for leg, chain in CHAINS.items():
        hip, knee, cuff = map(point, chain)
        fields[leg] = field(["body", *chain], (hip, knee - hip, 12),
                            (knee, cuff - hip, 12), (cuff, cuff - knee, 8))
        fields["socket_" + leg] = fields[leg]
    tail, tip = map(point, ("tail", "tail_tip"))
    fields["tail"] = field(["body", "tail", "tail_tip"],
                           (tail, [-1, 1], 16), (tip, [1, 0], 10))
    fields["socket_tail"] = fields["tail"]
    neck, head = map(point, ("neck", "head"))
    # The collar flexes at the body join. The crownward plate faces have
    # full neck weight, and the head remains a rigid piece above its socket.
    collar = field(["body", "neck"], (neck + [0, 4], head - neck, 8))
    fields.update(neck=collar, socket_neck=collar)
    # The protected collar continues underneath the skull. Bias the transition
    # into that overlap so lifting the crown cannot expose the crop's edge.
    fields["socket_head"] = field(["neck", "head"], (head + [0, 12], head - neck, 22))
    return fields


def build(plate, definition):
    OUT.mkdir(parents=True, exist_ok=True)
    register = registration(plate, definition)
    with tempfile.TemporaryDirectory(dir=OUT) as temp:
        parts, ownership = paint_parts(plate, definition, register, Path(temp))
    front, front_masks = load_parts(ROOT, "vyraketh", "front")
    rear_masks = masks(parts)
    measured_soles = {name: contact(rear_masks[name]).tolist() for name in FEET}
    # A paint revision with the same planted paws can retain its established
    # contacts. Footprint proof still samples the current paint's alpha.
    contacts = definition.get("floor_contacts", measured_soles)
    soles = np.asarray([contacts[name] for name in FEET])
    anchor = soles.mean(0).tolist()
    if not CASE.is_dir():
        fork_case(BASE, CASE, "vyraketh")
    shutil.copyfile(HERE / "case_readme.md", CASE / "README.md")
    plate.save(SOURCE)
    SOURCE.with_suffix(".png.import").write_text(KEEP_IMPORT)
    write(CASE / "source/rear_drr19_ownership.json", ownership)
    write(CASE / "source/rear_drr19_registration.json", definition)
    joints = {name: dict(parent=row["parent"], position=register(definition["joints"][name]))
              for name, row in front["joints"].items() if name != "root"}
    joints = {"root": dict(parent=None, position=anchor), **joints}
    marks = {name: register(mark) for name, mark in definition["landmarks"].items()}
    marks["floor_contacts"] = {name: sole.tolist() for name, sole in zip(FEET, soles)}
    marks.update({f"sole_{name.removeprefix('claw_')}": sole for name, sole in marks["floor_contacts"].items()})

    visible = {}
    for name, (paint, offset) in parts.items():
        canvas = Image.new("RGBA", SOURCE_SIZE)
        canvas.paste(paint, tuple(offset))
        visible[name] = np.asarray(canvas)
    for name, (_, rect, donors) in definition["hidden"].items():
        left, top = register(rect[:2])
        right, bottom = register(rect[2:])
        region = np.s_[top:bottom, left:right]
        pixels = np.zeros_like(visible[donors[0]][region])
        for donor in donors:
            crop = visible[donor][region]
            opaque = crop[..., 3] == 255
            pixels[opaque] = crop[opaque]
        paint = Image.fromarray(pixels)
        if not paint.getbbox():
            raise ValueError(f"TODO_DESIGN_vaeloryx_rear_registration: no opaque donor for {name}")
        parts[name] = paint, [left, top]

    fields = skin_fields(joints)
    rows, meshes = [], []
    dest = CASE / "assets/rear"
    if dest.exists():
        shutil.rmtree(dest)
    dest.mkdir()
    bind = Image.new("RGBA", SOURCE_SIZE)
    for name in definition["layers"]:
        paint, offset = parts[name]
        family = definition["hidden"].get(name, [name])[0]
        bone = {"torso": "body", "tail_spade": "tail_tip"}.get(family, family)
        path = dest / f"{name}.png"
        paint.save(path)
        path.with_suffix(".png.import").write_text(KEEP_IMPORT)
        row = dict(name=name, file=path.relative_to(CASE).as_posix(), offset=offset, bone=bone, z_index=len(rows))
        rows.append(row)
        if name in fields:
            meshes.append(skin_mesh(row, paint.size, dict(fields[name], name="head_collar" if name == "socket_head" else family)))
        bind.alpha_composite(paint, tuple(offset))
    if bind.tobytes() != plate.tobytes():
        raise ValueError("Hidden overlap changed the registered rear RGBA")
    rest = dest / "rest.png"
    shutil.copyfile(SOURCE, rest)
    rest.with_suffix(".png.import").write_text(KEEP_IMPORT)

    front_soles = np.asarray([contact(front_masks[name]) for name in FEET])
    forward = np.asarray([2, -1]) / np.sqrt(5.0)

    def reach(paws):
        return abs((paws[:2].mean(0) - paws[2:].mean(0)) @ forward)

    def chain_length(graph, chain):
        return sum(np.linalg.norm(np.subtract(graph[a]["position"], graph[b]["position"]))
                   for a, b in zip(chain, chain[1:]))

    ratios = []
    for leg, chain in CHAINS.items():
        location, side = leg.split("_")
        opposite = location + ("_near" if side == "far" else "_far")
        ratios.append(chain_length(joints, chain) / chain_length(front["joints"], CHAINS[opposite]))
    stride_ratio = min(reach(soles) / reach(front_soles), *ratios)
    front_stride = 48.0 * float(front["front_height_ratio"])
    rear_stride = front_stride * stride_ratio
    body_ratio = (anchor[1] - joints["body"]["position"][1]) / (
        front_soles.mean(0)[1] - front["joints"]["body"]["position"][1])
    rear_height_ratio = float(front["front_height_ratio"]) * body_ratio
    layout = dict(version=1, canvas_size=list(SOURCE_SIZE), facing="rear", joints=joints, landmarks=marks,
                  contact_model="planted", floor_anchor=anchor, rear_height_ratio=rear_height_ratio,
                  rear_stride=rear_stride, rear_clip_budgets=definition.get("rear_clip_budgets", {}), parts=rows, joint_meshes=meshes,
                  rest_source=rest.relative_to(CASE).as_posix(), rest_source_sha256=digest(rest))
    write(LAYOUT, layout)
    write(CASE / "source/rear_drr19_skin.json", fields)
    config = read(CASE / "cutout.json")
    config["layouts"]["rear"] = "layouts/rear.json"
    config["sources"] = [name for name in config["sources"] if not name.startswith("source/rear_")]
    config["sources"] += [path.relative_to(CASE).as_posix()
                          for path in sorted((CASE / "source").glob("rear_drr19_*"))
                          if path.suffix != ".import"]
    write(CASE / "cutout.json", config)
    shutil.copyfile(ROOT / "scripts/vyraketh_cutout/motion.gd", CASE / "motion.gd")
    (CASE / "motion.gd.uid").write_text("uid://dwwps0vyrk192\n")
    print(f"DRR19 BUILD joints={len(joints)} parts={len(rows)} meshes={len(meshes)} "
          f"stride_px={rear_stride:.6f} body_ratio={body_ratio:.6f} rear_height_ratio={rear_height_ratio:.6f}", flush=True)
