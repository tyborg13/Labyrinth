"""Register the director's lower left hind leg in the maintained Vaeloryx rig."""
from copy import deepcopy
from io import BytesIO
import json
from pathlib import Path
import shutil
import sys

import numpy as np
from PIL import Image, ImageDraw

from source import BOX, EXPECTED, JOB, ROOT, RAW_PIXELS, gate, original, read, relative, sha, write

sys.path.insert(0, str(ROOT / "tools/drr16"))
from adopt import CASE, FEET, LAYOUT, KEEP_IMPORT, UNIT, skin_fields
from footprint import capsule, contact
from cutout_pipeline.assets import skin_mesh
import process_board_density as density
from pixel_density import metrics, strength

LEG = "hind_far"
PAW = "claw_hind_far"
PARTS = (LEG, PAW, "socket_hind_far", "socket_claw_hind_far")
SIZE = (255, 255)
RECIPE = Path(__file__).with_name("registration.json")
PRODUCTION = UNIT / "rear.json"
REST = UNIT / "rear/rest.png"
PRESENTATION = ROOT / "scripts/actor_presentation.gd"
FRONT = UNIT / "front/rest.png"
EDITABLE_SOURCE = CASE / "source/rear_drr22_registered.png"
SCALE_RATIO = 1.65 / 1.82


def baseline(path):
    return gate.rgba(BytesIO(original(path)))


def raster(part):
    canvas = Image.new("RGBA", SIZE)
    canvas.paste(baseline(UNIT / part["file"]), tuple(part["offset"]))
    return np.asarray(canvas)


def projected_mask():
    kit = read(JOB / "kit.json")
    raw = gate.rgba(JOB / kit["raw_steps"][0]["inputs"]["raw"]["path"])
    record = read(JOB / "processed.json")
    frame, _ = gate.reduction_frame(raw, record["k_eff"])
    x0, y0, x1, y1 = frame["raw_box"]
    w, h = frame["reduced_size"]
    if frame["reduced_crop"] != (0, 0, w, h) or frame["fit_crop"] != (0, 0, w, h) or frame["fit_size"] != (w, h):
        raise ValueError("Director mask projection expects the preserved untrimmed reduction frame")
    x, y = record["placement"]
    # Every reduced texel whose area intersects the director's raw mask.
    xs = x0 + np.arange(w + 1) * (x1 - x0) / w
    ys = y0 + np.arange(h + 1) * (y1 - y0) / h
    mask = np.zeros(SIZE, dtype=bool)
    mask[y:y+h, x:x+w] = ((ys[1:] > BOX[1]) & (ys[:-1] < BOX[3]))[:, None] & ((xs[1:] > BOX[0]) & (xs[:-1] < BOX[2]))
    return mask


def compose(parts, canvases, *, visible_only=False):
    image = Image.new("RGBA", SIZE)
    for part in sorted(parts, key=lambda row: row["z_index"]):
        if visible_only and part["name"].startswith("socket_"):
            continue
        image.alpha_composite(Image.fromarray(canvases[part["name"]]))
    return image


def recut(layout, recipe, paint):
    parts = layout["parts"]
    canvases = {part["name"]: raster(part).copy() for part in parts}
    local = projected_mask()
    protected = np.zeros(SIZE, dtype=bool)
    for name, image in canvases.items():
        if name not in PARTS and not name.startswith("socket_"):
            protected |= image[..., 3] > 0
    visible = local & ~protected & (paint[..., 3] > 0)
    foot = Image.new("1", SIZE)
    ImageDraw.Draw(foot).polygon([tuple(point) for point in recipe["paw_cut"]], fill=1)
    foot_mask = np.asarray(foot)
    for name, selected in ((LEG, visible & ~foot_mask), (PAW, visible & foot_mask)):
        canvases[name][local] = 0
        canvases[name][selected] = paint[selected]
    # Keep the root socket and rebuild only its painted overlap with the edit.
    root = canvases["socket_hind_far"]
    overlap = local & (root[..., 3] == 255) & (canvases[LEG][..., 3] == 255)
    root[overlap] = canvases[LEG][overlap]
    # Concealed ankle cap uses the same opaque leg texels as its visible
    # neighbours at bind. The cuff band carries the same transforms there.
    visible_bind = compose(parts, canvases, visible_only=True)
    ankle = canvases["socket_claw_hind_far"]
    ankle[:] = 0
    x0, y0, x1, y1 = recipe["ankle_socket"]
    region = np.s_[y0:y1, x0:x1]
    donor = np.asarray(visible_bind)[region]
    owned = ((canvases[LEG][region][..., 3] == 255) | (canvases[PAW][region][..., 3] == 255))
    ankle[region] = np.where(owned[..., None], donor, 0)
    bind = compose(parts, canvases)
    if not np.array_equal(np.asarray(bind), np.asarray(visible_bind)):
        raise ValueError("A socket exposes extra paint at rest")
    base = np.asarray(baseline(REST))
    if np.any((np.asarray(bind) != base).any(axis=2) & ~local):
        raise ValueError("Re-cut changes registered paint outside the projected mask")
    if bind.getbbox() != baseline(REST).getbbox():
        raise ValueError("Rear outer bounds changed")
    return canvases, bind


def update_layout(layout, recipe, canvases, rest, asset_root):
    layout["joints"][PAW]["position"] = recipe["ankle"]
    sole = contact((PAW, np.zeros(2), canvases[PAW][..., 3] > 0)).tolist()
    layout["landmarks"]["sole_" + PAW] = sole
    layout["landmarks"]["floor_contacts"][PAW] = sole
    layout["floor_anchor"] = np.mean([layout["landmarks"]["floor_contacts"][name] for name in FEET], axis=0).tolist()
    field = skin_fields(layout["joints"], {})[LEG]
    for part in layout["parts"]:
        name = part["name"]
        if name not in PARTS:
            continue
        canvas = Image.fromarray(canvases[name])
        box = canvas.getbbox()
        if box is None:
            raise ValueError("Empty re-cut part " + name)
        crop = canvas.crop(box)
        part["offset"] = list(box[:2])
        path = asset_root / part["file"]
        if crop.tobytes() != baseline(path).tobytes() or crop.size != baseline(path).size:
            crop.save(path)
        else:
            path.write_bytes(original(path))
        if name in (LEG, "socket_hind_far"):
            index = next(i for i, mesh in enumerate(layout["joint_meshes"]) if mesh["replaces_part"] == name)
            layout["joint_meshes"][index] = skin_mesh(part, crop.size, dict(field, name=LEG))
    layout["rest_source_sha256"] = sha(rest)
    return layout


def update_profiles(layout, bind):
    anchor = np.asarray(layout["floor_anchor"])
    contacts = [np.asarray(layout["landmarks"]["floor_contacts"][name]) for name in FEET]
    far, near, radius = capsule(contacts)
    pair = lambda v: ", ".join(f"{x:.6f}" for x in v)
    text = PRESENTATION.read_text()
    import re
    profile = r'(?m)^(\t"vaeloryx": \{"front": Vector2\([^)]*\), "rear": )Vector2\([^)]*\)(, "height": Vector2\([^,]+, )[^)]+(\), "rear_scale_ratio": 1.65 / 1.82\},)$'
    text, num_profile = re.subn(profile, lambda m: f"{m[1]}Vector2({pair(anchor)}){m[2]}{anchor[1] - bind.getbbox()[1]:.6f}{m[3]}", text)
    ground = r'(?m)^(\t"vaeloryx": \{\n\t\t"front": [^\n]+\n)\t\t"rear": [^\n]+\n(\t\},)$'
    line = (f'\t\t"rear": {{"from": Vector2({pair(far)}), "to": Vector2({pair(near)}), '
            f'"half_width": {radius:.6f}, "alpha": 0.62}},\n')
    text, num_ground = re.subn(ground, lambda m: m[1] + line + m[2], text)
    if num_profile != 1 or num_ground != 1:
        raise ValueError("Missing Vaeloryx rear profile or ground contact")
    PRESENTATION.write_text(text)
    print(f"DRR22 FOOT registration ankle={layout['joints'][PAW]['position']} sole=({pair(layout['landmarks']['sole_' + PAW])}) "
          f"floor=({pair(anchor)}) capsule_radius={radius:.6f}")


def update_density(layout, bind):
    registry = read(density.REGISTRY)
    entry = next(row for row in registry["entries"] if row["id"] == "vaeloryx")
    partition = JOB / "source_partition_mask.png"
    bind.getchannel("A").save(partition)
    mask = dict(path=relative(partition), sha256=sha(partition))
    bind.save(density.SOURCES / relative(REST))
    rear = entry["facings"]["rear"]
    rear["orphan_share"] = metrics(bind)["orphan_share"]
    rear["t"] = strength(rear["orphan_share"])
    # Retain the approved processing grid. The partition supplies exact texels.
    outputs = read(density.MANIFEST)
    for part in layout["parts"]:
        path = relative(UNIT / part["file"])
        entry["source_partitions"][path] = {"mask": mask, "source_offset": part["offset"]}
        if part["name"] in PARTS:
            shutil.copyfile(ROOT / path, density.SOURCES / path)
        expected, record = density.derive(entry, path)
        if not density.same_pixels(ROOT / path, expected):
            raise ValueError("Density replay changed approved part " + path)
        outputs[path] = record
    write(density.REGISTRY, registry)
    write(density.MANIFEST, outputs)
    print(f"DRR22 FOOT DENSITY paint={len(layout['parts'])} verified native_rest_receipt=pending")


def audit(layout):
    old = json.loads(original(PRODUCTION))
    new = deepcopy(layout)
    for current in (old, new):
        current["parts"] = [row for row in current["parts"] if row["name"] not in PARTS]
        current["joint_meshes"] = [row for row in current["joint_meshes"] if row["replaces_part"] not in PARTS]
        current["joints"][PAW].pop("position")
        current["landmarks"]["floor_contacts"].pop(PAW)
        current["landmarks"].pop("sole_" + PAW)
        for key in ("floor_anchor", "rest_source_sha256"):
            current.pop(key)
    if old != new:
        raise ValueError("Protected layout or joint changed")
    config = CASE / "cutout.json"
    if (json.loads(original(config))["clips"] != read(config)["clips"] or
            (UNIT / "front.json").read_bytes() != original(UNIT / "front.json")):
        raise ValueError("Protected clips or front layout changed")
    rows, changed = [], []
    for part in sorted(layout["parts"], key=lambda row: row["name"]):
        name = part["name"]
        path = UNIT / part["file"]
        old_digest = gate.pixel_digest(baseline(path))
        new_digest = gate.pixel_digest(gate.rgba(path))
        if path.read_bytes() != original(path):
            if name not in PARTS or old_digest == new_digest:
                raise ValueError("Unapproved change to part " + name)
            changed.append(name)
        editable = CASE / next(row["file"] for row in read(LAYOUT)["parts"] if row["name"] == name)
        source = density.SOURCES / relative(path)
        if any(path.read_bytes() != other.read_bytes() for other in (editable, source)):
            raise ValueError("Editable and density copies differ for " + name)
        rows.append(f"| {name} | `{old_digest}` | `{new_digest}` | {'changed' if name in changed else 'identical'} |")
    if set(changed) != set(PARTS):
        raise ValueError("The four left hind-leg parts must carry the recut")
    unchanged = len(rows) - len(changed)
    front = sorted((UNIT / "front").glob("*.png"))
    for path in (*front, ROOT / "assets/art/enemies/vaeloryx.png", ROOT / "assets/art/portraits/vaeloryx.png"):
        if path.read_bytes() != original(path):
            raise ValueError("Protected front PNG changed")
    RECIPE.with_name("part_digests.md").write_text(
        "# Vaeloryx rear parts against 7f55e1d3f\n\n"
        "| Part | Before decoded SHA-256 | After decoded SHA-256 | Result |\n"
        "| --- | --- | --- | --- |\n" + "\n".join(rows) + "\n")
    print(f"DRR22 FOOT composite={RAW_PIXELS} processed_match=true parts_changed={','.join(changed)} "
          f"parts_unchanged={unchanged}/{len(rows) - len(PARTS)}")
    print(f"DRR22 FOOT PROTECTED front_pngs={len(front) + 2} other_joints={len(layout['joints']) - 1} clips=unchanged PASS")


def stage():
    recipe = read(RECIPE)
    paint = gate.rgba(JOB / "processed.png")
    if paint.tobytes() != gate.rgba(EXPECTED).tobytes():
        raise ValueError("Stage requires exact processed paint")
    old = json.loads(original(PRODUCTION))
    canvases, bind = recut(old, recipe, np.asarray(paint))
    bind.save(EDITABLE_SOURCE)
    EDITABLE_SOURCE.with_suffix(".png.import").write_text(KEEP_IMPORT)
    bind.save(REST)
    editable_rest = CASE / "assets/rear/rest.png"
    bind.save(editable_rest)
    for path, root, rest in ((PRODUCTION, UNIT, REST), (LAYOUT, CASE, editable_rest)):
        write(path, update_layout(json.loads(original(path)), recipe, canvases, rest, root))
    config = CASE / "cutout.json"
    record = json.loads(original(config))
    recipe_file = CASE / "source/rear_drr22_foot.json"
    shutil.copyfile(RECIPE, recipe_file)
    record["sources"].extend(path.relative_to(CASE).as_posix() for path in (EDITABLE_SOURCE, recipe_file))
    write(config, record)
    layout = read(PRODUCTION)
    audit_bounds = bind.getbbox()
    if (audit_bounds[3] - audit_bounds[1]) * SCALE_RATIO / (gate.rgba(FRONT).getbbox()[3] - gate.rgba(FRONT).getbbox()[1]) > 1.10:
        raise ValueError("Rear-to-front height ratio exceeds 1.10")
    update_profiles(layout, bind)
    update_density(layout, bind)
    audit(layout)


if __name__ == "__main__":
    stage()
