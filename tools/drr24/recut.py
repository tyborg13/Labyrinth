"""Register the director's replacement foot over the protected production parts."""
import argparse
import hashlib
import io
import json
import re

import numpy as np
from PIL import Image

from adoption import COMPOSITE, EXPECTED, JOB, ROOT, digest, original, read, rgba, write
import process_board_density as density
import stage as prior
from art_identity_gate import measure, pixel_digest
from cutout_pipeline.assets import skin_mesh
from drr05.footprint import capsule, contact
from pixel_density import metrics, strength
from register import FEET, skin_fields

ART_SCALE = 2.02
UNIT = prior.UNIT
REAR = prior.REAR
LAYOUT = prior.PRODUCTION
REGISTERED = density.SOURCES / prior.relative(REAR)
PLATE = JOB / "processed.png"
SIZE = (255, 255)
SHIN = "hind_far"
FOOT = "claw_hind_far"
CAP = "cap_hind_far"
PARTS = (SHIN, FOOT, CAP)
# The normal gate reduction recentres the edited silhouette. Align the
# unchanged shin above the mask to the production source-pixel grid.
PLATE_TRANSLATION = (5, 0)
# Mapped raw mask, and the inter-plate cut along the painted ankle cuff.
LOWER_LEG_BOX = (17, 175, 77, 226)
CUFF = ((39, 211), (48, 207), (55, 205), (63, 205), (77, 204))
ANKLE = [52, 206]
CAP_BOX = (41, 197, 60, 214)


def baseline_image(path):
    return rgba(io.BytesIO(original(path)))


def full_part(row, paint=None):
    result = Image.new("RGBA", SIZE)
    result.paste(paint if paint is not None else baseline_image(UNIT / row["file"]), tuple(row["offset"]))
    return result


def cut(layout):
    rows = {row["name"]: row for row in layout["parts"]}
    plate = Image.new("RGBA", SIZE)
    plate.paste(rgba(PLATE), PLATE_TRANSLATION)
    edited = np.asarray(plate)
    x, y = np.meshgrid(np.arange(SIZE[0]), np.arange(SIZE[1]))
    protected = np.zeros(SIZE, dtype=bool)
    for row in layout["parts"]:
        if row["name"] not in PARTS:
            protected |= np.asarray(full_part(row))[..., 3] > 0
    x0, y0, x1, y1 = LOWER_LEG_BOX
    region = (x >= x0) & (x < x1) & (y >= y0) & (y < y1)
    owned = region & ~protected & (edited[..., 3] > 0)
    cuff_x, cuff_y = np.transpose(CUFF)
    foot_mask = owned & (y >= np.interp(x, cuff_x, cuff_y))
    upper = np.asarray(full_part(rows[SHIN]))
    shin = np.where((owned & ~foot_mask)[..., None], edited, np.where(region[..., None], 0, upper))
    foot = np.where(foot_mask[..., None], edited, 0)
    visible = np.where(foot_mask[..., None], foot, shin)

    # Extend the rigid ankle beneath the shin using opaque donor pixels from
    # the new cuff. At bind time this support is fully hidden by the leg.
    x0, y0, x1, y1 = CAP_BOX
    region = np.s_[y0:y1, x0:x1]
    cap = np.zeros_like(visible)
    target = np.argwhere(visible[region][..., 3] == 255)
    donor = np.argwhere(foot[region][..., 3] == 255)
    if not len(target) or not len(donor):
        raise ValueError("New ankle has no opaque cap support")
    closest = ((target[:, None] - donor[None]) ** 2).sum(axis=2).argmin(axis=1)
    cap[region][tuple(target.T)] = foot[region][tuple(donor[closest].T)]
    canvases = dict(zip(PARTS, map(Image.fromarray, (shin, foot, cap))))

    bind = Image.new("RGBA", SIZE)
    no_cap = Image.new("RGBA", SIZE)
    for row in layout["parts"]:
        name = row["name"]
        layer = canvases[name] if name in canvases else full_part(row)
        bind.alpha_composite(layer)
        if name != CAP:
            no_cap.alpha_composite(layer)
    if bind.tobytes() != no_cap.tobytes():
        raise ValueError("New hidden cap changes the visible rear bind")
    if bind.getbbox()[1::2] != baseline_image(REAR).getbbox()[1::2]:
        raise ValueError("Foot replacement changed the rear body height")
    return rows, canvases, bind


def update_layout(layout, rows, canvases, bind):
    layout["joints"][FOOT]["position"] = ANKLE
    for name, canvas in canvases.items():
        bounds = canvas.getbbox()
        rows[name]["offset"] = list(bounds[:2])
        canvas.crop(bounds).save(UNIT / rows[name]["file"])
    foot = np.asarray(canvases[FOOT])[..., 3] > 0
    contacts = layout["landmarks"]["floor_contacts"]
    contacts[FOOT] = contact((FOOT, np.zeros(2), foot)).tolist()
    layout["landmarks"]["sole_hind_far"] = contacts[FOOT]
    anchor = np.asarray([contacts[name] for name in FEET]).mean(axis=0).tolist()
    # The rig's root bone remains at its authored bind. Floor registration
    # controls the board projection independently of that pose pivot.
    layout["floor_anchor"] = anchor
    field = skin_fields(layout["joints"])[SHIN]
    for index, mesh in enumerate(layout["joint_meshes"]):
        name = mesh["replaces_part"]
        if name == SHIN:
            size = rgba(UNIT / rows[name]["file"]).size
            layout["joint_meshes"][index] = skin_mesh(rows[name], size, dict(field, name=SHIN))
    REAR.write_bytes(density.png_bytes(bind))
    layout["rest_source_sha256"] = digest(REAR)
    write(LAYOUT, layout)


def update_presentation(layout, bind):
    enemies = ROOT / "data/enemies.json"
    source = enemies.read_text()
    start = source.index('  "vyraketh": {')
    before, enemy = source[:start], source[start:]
    enemy, count = re.subn(r'"art_scale": [\d.]+', f'"art_scale": {ART_SCALE}', enemy, count=1)
    if count != 1:
        raise ValueError("Missing Vyraketh scale")
    enemies.write_text(before + enemy)

    anchor = layout["floor_anchor"]
    height = anchor[1] - bind.getbbox()[1]
    start, end, radius = capsule(np.asarray([layout["landmarks"]["floor_contacts"][name] for name in FEET]))
    def pair(values):
        return ", ".join(f"{value:.6f}" for value in values)
    profile = prior.PRESENTATION.read_text()
    profile, count = re.subn(
        r'(?m)^(\t"vyraketh": \{"front": Vector2\([^)]*\), "rear": )Vector2\([^)]*\)(, "height": Vector2\([^,]+, )[^)]+',
        lambda m: f'{m[1]}Vector2({pair(anchor)}){m[2]}{height:.6f}', profile)
    if count != 1:
        raise ValueError("Missing Vyraketh floor profile")
    profile, count = re.subn(r'(?m)^(\t"vyraketh": \{\n\t\t"front": [^\n]+\n)\t\t"rear": [^\n]+',
        lambda m: m[1] + f'\t\t"rear": {{"from": Vector2({pair(start)}), "to": Vector2({pair(end)}), '
        f'"half_width": {radius:.6f}, "alpha": 0.62}},', profile)
    if count != 1:
        raise ValueError("Missing Vyraketh contact profile")
    prior.PRESENTATION.write_text(profile)
    return height, start, end, radius


def update_density(layout, bind):
    registry = read(density.REGISTRY)
    row = next(row for row in registry["entries"] if row["id"] == "vyraketh")
    row["r"] = ART_SCALE
    partition = JOB / "source_partition_mask.png"
    bind.getchannel("A").save(partition)
    REGISTERED.write_bytes(density.png_bytes(bind))
    binding = dict(path=prior.relative(partition), sha256=digest(partition))
    rear = row["facings"]["rear"]
    rear["orphan_share"] = metrics(bind)["orphan_share"]
    rear["t"] = strength(rear["orphan_share"])
    rear["art_scale"] = ART_SCALE
    for settings in row["facings"].values():
        settings["grid"] = round(settings["t"] / ART_SCALE, 2)
    for part in layout["parts"]:
        part_path = UNIT / part["file"]
        path = prior.relative(part_path)
        row["source_partitions"][path] = dict(mask=binding, source_offset=part["offset"])
        if part["name"] in PARTS:
            (density.SOURCES / path).write_bytes(part_path.read_bytes())
    manifest = read(density.MANIFEST)
    for path in row["paths"]:
        derived, record = density.derive(row, path)
        if not density.same_pixels(ROOT / path, derived):
            raise ValueError(f"Density processing changed registered paint: {path}")
        manifest[path] = record
    write(density.REGISTRY, registry)
    write(density.MANIFEST, manifest)


def update_pins(layout, geometry):
    height, start, end, radius = geometry
    pins = read(prior.PINS)
    pins["enemy_art"]["vyraketh"]["art_scale"] = ART_SCALE
    profile = pins["registration"]["vyraketh"]
    profile["rear"] = [round(v, 6) for v in layout["floor_anchor"]]
    profile["height"][1] = round(height, 6)
    pins["ground_contact"]["vyraketh"]["rear"] = dict(
        **{"from": [round(v, 6) for v in start]}, to=[round(v, 6) for v in end],
        half_width=round(radius, 6), alpha=0.62)
    for path in (LAYOUT, REAR, *(UNIT / "rear" / f"{name}.png" for name in PARTS)):
        name = prior.relative(path)
        data = path.read_bytes()
        pins["files"][name] = hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()
        if path.suffix == ".png":
            image = rgba(path)
            pins["images"][name] = dict(alpha_bounds=list(image.getbbox()), size=list(image.size))
    write(prior.PINS, pins)


HEIGHT_APPROVAL = "vyraketh-back-rig"
HEIGHT_REASON = (
    "The 226–255 band is for single-tile units. Vyraketh occupies 2×2; the owner's vyraketh-back-rig "
    "verdict asks for him to be a bit bigger relative to the hero, and the director's size ladder puts him at about "
    "1.8× the hero."
)


def height_exception(path):
    return dict(metric="height_drawn", value=measure(path, ART_SCALE)["height_drawn"],
                reason=HEIGHT_REASON, approval=HEIGHT_APPROVAL)


def bind_front_height(native=False):
    path = JOB.parent / "front/candidate_entries.json"
    registry = read(prior.REGISTRY)
    candidates = read(path)
    front_path = prior.relative(prior.FRONT)
    row = next(row for row in candidates if row["path"] == front_path)
    exception = next(item for item in row["exceptions"] if item["metric"] == "height_drawn")
    exception.update(height_exception(prior.FRONT))
    row["art_scale"] = ART_SCALE
    row["metrics"].update(art_scale=ART_SCALE, height_drawn=exception["value"])
    if native:
        row["assembly"]["density_parts_pixel_sha256"] = read(density.MANIFEST)[front_path]["parts_pixel_sha256"]
    index = next(i for i, item in enumerate(registry["entries"]) if item["path"] == front_path)
    registered = registry["entries"][index]
    for key in ("art_scale", "assembly", "metrics"):
        registered[key] = dict(sorted(row[key].items())) if isinstance(row[key], dict) else row[key]
    registered["exceptions"] = [dict(sorted(item.items())) for item in row["exceptions"]]
    if registered != row:
        raise ValueError("Front adoption metadata disagrees with its inventory entry")
    registry["entries"][index] = dict(sorted(registered.items()))
    write(path, candidates)
    write(prior.REGISTRY, registry)


def review(native=False):
    bind_front_height(native)
    prior.ART_SCALE = ART_SCALE
    prior.SOURCE = REGISTERED
    prior.review()
    path = JOB / "candidate_entries.json"
    rows = read(path)
    row = rows[0]
    row["exceptions"] = [height_exception(REAR)]
    density_registry = density.load_registry()
    entry = next(item for item in density_registry["entries"] if item["id"] == "vyraketh")
    actual = pixel_digest(rgba(REAR))
    registered = pixel_digest(rgba(REGISTERED))
    parts = density.parts_digest(entry)
    if native:
        record = read(density.MANIFEST)[prior.relative(REAR)]
        if record["pixel_sha256"] != actual or record["parts_pixel_sha256"] != parts:
            raise ValueError("Run --record-rests for the native rear before binding the candidate")
    row["assembly"] = dict(registered_source_pixel_sha256=registered, density_parts_pixel_sha256=parts,
                           native_rest_pixel_sha256=actual)
    write(path, rows)
    checks = read(JOB / "review.json")
    for view in ("front", "rear", "preview"):
        checks[view]["height_drawn"]["exception_reason"] = HEIGHT_REASON
    write(JOB / "review.json", checks)
    if native:
        print(f"DRR24 ASSEMBLY native_rest={actual} registered={registered} {'MATCH' if actual == registered else 'DIFF'}")
    else:
        print(f"DRR24 ASSEMBLY staged_rest={actual} registered={registered} parts={parts}")



def digest_table(layout):
    path = ROOT / "tools/drr24/round0/part_digests.md"
    lines = ["| Rear part | 477b2541f pixel SHA-256 | drr-24 pixel SHA-256 |",
             "| --- | --- | --- |"]
    changed = []
    for row in layout["parts"]:
        asset = UNIT / row["file"]
        old = pixel_digest(baseline_image(asset))
        new = pixel_digest(rgba(asset))
        if old != new:
            changed.append(row["name"])
        lines.append(f"| {row['name']} | `{old}` | `{new}` |")
    path.write_text("\n".join(lines) + "\n")
    if set(changed) != set(PARTS):
        raise ValueError(f"Unexpected changed parts: {changed}")
    untouched = len(layout["parts"]) - len(PARTS)
    print(f"DRR24 FOOT composite={COMPOSITE} processed_match=true "
          f"parts_changed={','.join(changed)} parts_unchanged={untouched}/{untouched}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--review-only", action="store_true")
    args = parser.parse_args()
    if args.review_only:
        review()
        return
    if rgba(PLATE).tobytes() != rgba(EXPECTED).tobytes():
        raise ValueError("Run adoption.py to replay the approved director plate first")
    layout = json.loads(original(LAYOUT))
    rows, canvases, bind = cut(layout)
    update_layout(layout, rows, canvases, bind)
    geometry = update_presentation(layout, bind)
    update_density(layout, bind)
    update_pins(layout, geometry)
    review()
    digest_table(layout)


if __name__ == "__main__":
    main()
