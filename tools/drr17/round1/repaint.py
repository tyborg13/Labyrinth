"""Re-cut the director's head and neck over the unchanged round-0 parts."""
import io
import json
from pathlib import Path
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / "tools/drr16"))
import stage as rear
from adopt import CASE, JOB, LAYOUT, SOURCE, UNIT, digest, read, rgba, write
from cutout_pipeline.assets import skin_mesh
import art_identity_gate as identity
import process_board_density as density

BASE = "185ea5dc7"
EXPECTED = ROOT / "tools/drr17/director/rear_head_processed_expected.png"
PARTS = ("head", "neck", "socket_head", "socket_neck")
SIZE = (255, 255)


def original(path):
    return subprocess.check_output(["git", "show", f"{BASE}:{rear.relative(path)}"], cwd=ROOT)


def image_original(path):
    return rgba(io.BytesIO(original(path)))


def full_part(part):
    result = Image.new("RGBA", SIZE)
    path = UNIT / part["file"]
    if path.read_bytes() != original(path):
        raise ValueError(f"Protected part changed: {path}")
    result.paste(rgba(path), tuple(part["offset"]))
    return result


def assemble(layout, recipe, gate_rgba):
    source = np.asarray(gate_rgba)
    # Keep the original frontmost texels owned by the wing, torso and legs.
    # Hidden fills are below the edited paint and should not claim its pixels.
    claimed = np.zeros(SIZE, dtype=bool)
    for part in layout["parts"]:
        if part["name"] not in PARTS and not part["name"].startswith("socket_"):
            claimed |= np.asarray(full_part(part))[..., 3] > 0
    neck_mask = Image.new("1", SIZE)
    ImageDraw.Draw(neck_mask).polygon([tuple(x) for x in recipe["neck_boundary"]], fill=1)
    need = (source[..., 3] > 0) & ~claimed
    neck = np.asarray(neck_mask) & need
    canvases = {
        name: Image.fromarray(np.where(mask[..., None], source, 0))
        for name, mask in (("neck", neck), ("head", need & ~neck))
    }
    # Register the exact rested composition before taking overlapping opaque
    # donor texels. Each donor is covered by the same colour at bind time.
    visible = Image.new("RGBA", SIZE)
    for part in layout["parts"]:
        name = part["name"]
        if name in canvases:
            visible.alpha_composite(canvases[name])
        elif name not in PARTS and not name.startswith("socket_"):
            visible.alpha_composite(full_part(part))
    registered = np.asarray(visible)
    # Use collar paint for the overlap beneath the wing. Copying exposed wing
    # texels into a moving neck socket would double the wing arm when it turns.
    donor = np.asarray(canvases["neck"])
    donors_yx = np.argwhere(donor[..., 3] == 255)
    for name in ("socket_head", "socket_neck"):
        box = recipe[name]
        x0, y0, x1, y1 = box
        visible_region = registered[y0:y1, x0:x1]
        pixels = np.zeros_like(visible_region)
        y, x = np.nonzero(visible_region[..., 3] == 255)
        target = np.column_stack((y + y0, x + x0))
        nearest = ((target[:, None] - donors_yx[None, :]) ** 2).sum(axis=-1).argmin(axis=1)
        sy, sx = donors_yx[nearest].T
        pixels[y, x] = donor[sy, sx]
        canvas = Image.new("RGBA", SIZE)
        canvas.paste(Image.fromarray(pixels), (x0, y0))
        canvases[name] = canvas
    bind = Image.new("RGBA", SIZE)
    for part in layout["parts"]:
        name = part["name"]
        bind.alpha_composite(canvases[name] if name in PARTS else full_part(part))
    if bind.tobytes() != visible.tobytes():
        raise ValueError("Hidden sockets changed visible rest pixels")
    return canvases, bind


def collar(layout):
    neck = np.asarray(layout["joints"]["neck"]["position"])
    head = np.asarray(layout["joints"]["head"]["position"])
    axis = (head - neck).tolist()
    return dict(name="neck", bones=["body", "neck", "head"], grid=[2, 1],
                bands=[dict(center=neck.tolist(), axis=axis, width=16),
                       dict(center=head.tolist(), axis=axis, width=16)])


def update_layout(layout, recipe, canvases, base, rest):
    for joint, field in (("neck", "neck_base"), ("head", "skull_base")):
        layout["joints"][joint]["position"] = recipe[field]
    layout["landmarks"]["maw"] = recipe["maw"]
    meshes = {mesh["replaces_part"]: mesh for mesh in layout["joint_meshes"]}
    skin = collar(layout)
    for part in layout["parts"]:
        name = part["name"]
        if name not in PARTS:
            continue
        canvas = canvases[name]
        box = canvas.getbbox()
        paint = canvas.crop(box)
        part["offset"] = list(box[:2])
        paint.save(base / part["file"])
        if name != "head":
            meshes[name] = skin_mesh(part, paint.size, skin)
    layout["joint_meshes"] = sorted(meshes.values(), key=lambda mesh: mesh["z_index"])
    layout["rest_source_sha256"] = digest(rest)
    return layout


def update_density(layout, bind):
    registry = read(density.REGISTRY)
    entry = next(row for row in registry["entries"] if row["id"] == "vaeloryx")
    partition = JOB / "source_partition_mask.png"
    bind.getchannel("A").save(partition)
    mask = dict(path=rear.relative(partition), sha256=digest(partition))
    bind.save(density.SOURCES / rear.relative(rear.REAR))
    entry["facings"]["rear"] = rear.rear_density_settings(density.SOURCES / rear.relative(rear.REAR))
    for part in layout["parts"]:
        path = rear.relative(UNIT / part["file"])
        entry["source_partitions"][path] = dict(mask=mask, source_offset=part["offset"])
        if part["name"] in PARTS:
            shutil.copyfile(ROOT / path, density.SOURCES / path)
    write(density.REGISTRY, registry)
    outputs = read(density.MANIFEST)
    scoped = rear.rear_density_entry(entry)
    for path in scoped["paths"]:
        expected, record = density.derive(entry, path)
        if not density.same_pixels(ROOT / path, expected):
            raise ValueError(f"Density partition changed rig paint: {path}")
        outputs[path] = record
    # The existing native record remains pending until an actual renderer run.
    density.MANIFEST.write_text(json.dumps(outputs, indent=2) + "\n")


def record_editable_recipe(recipe):
    relative_path = "source/rear_drr17_repaint.json"
    write(CASE / relative_path, recipe)
    path = CASE / "cutout.json"
    config = json.loads(original(path))
    config["sources"].append(relative_path)
    write(path, config)


def main():
    recipe = read(HERE / "registration.json")
    gate = rgba(JOB / "processed.png")
    if gate.tobytes() != rgba(EXPECTED).tobytes():
        raise ValueError("Processed gate replay differs from the director's expected pixels")
    paths = (rear.PRODUCTION, LAYOUT)
    old = [json.loads(original(path)) for path in paths]
    canvases, bind = assemble(old[0], recipe, gate)
    front_height = rgba(rear.FRONT).getbbox()
    b = bind.getbbox()
    ratio = (b[3] - b[1]) * 1.65 / ((front_height[3] - front_height[1]) * 1.82)
    if b != image_original(rear.REAR).getbbox() or ratio > 1.10:
        raise ValueError("Rear rest must retain its approved registration and height")
    bind.save(SOURCE)
    for path, base, rest, layout in zip(paths, (UNIT, CASE),
                                       (rear.REAR, CASE / "assets/rear/rest.png"), old):
        bind.save(rest)
        update_layout(layout, recipe, canvases, base, rest)
        write(path, layout)
    update_density(old[0], bind)
    record_editable_recipe(recipe)
    rear.repin()
    rear.review()
    print(f"DRR17 R1 STAGE height={b[3] - b[1]} rear_front_ratio={ratio:.6f} PASS")


if __name__ == "__main__":
    main()
