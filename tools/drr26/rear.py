"""Remove the four rear paint layers and refresh their scoped records."""
from io import BytesIO
import re
import sys

import numpy as np
from PIL import Image

from source import JOB, ROOT, gate, original, read, relative, sha, write
import process_board_density as density
from pixel_density import metrics, strength

sys.path.insert(0, str(ROOT / "tools/drr05"))
from footprint import capsule

UNIT = ROOT / "assets/units/vaeloryx_cutout"
PRODUCTION = UNIT / "rear.json"
REST = UNIT / "rear/rest.png"
FRONT = UNIT / "front/rest.png"
PRESENTATION = ROOT / "scripts/actor_presentation.gd"
SCALE_RATIO = 1.65 / 1.82
REMOVED = {"fore_far", "claw_fore_far", "socket_fore_far", "socket_claw_fore_far"}
RESTORED = ("hind_far", "claw_hind_far", "socket_hind_far", "socket_claw_hind_far")
SOLE = "claw_fore_far"
HIP = "upper_fore_far"
FEET = ("claw_fore_near", SOLE, "claw_hind_near", "claw_hind_far")
FLOOR_ANCHOR = [136.23829431438128, 206.4096989966555]


def baseline_image(path):
    return gate.rgba(BytesIO(original(path)))


def hidden_contact(layout):
    contacts = layout["landmarks"]["floor_contacts"]
    near = np.asarray(contacts["claw_fore_near"])
    hind_offset = np.asarray(contacts["claw_hind_far"]) - contacts["claw_hind_near"]
    return (near + hind_offset).tolist()


def update_contact(old, layout, *, verify=False):
    if old["floor_anchor"] != FLOOR_ANCHOR:
        raise ValueError("Baseline floor anchor changed")
    contacts = layout["landmarks"]["floor_contacts"]
    hidden = hidden_contact(old)
    contacts[SOLE] = hidden
    layout["landmarks"]["sole_" + SOLE] = hidden
    # Keep the authored floor_anchor instead of deriving the contact centroid.
    # The hidden fore contact moves while Vaeloryx stays on the same board point.
    layout["floor_anchor"] = FLOOR_ANCHOR

    def geometry(data):
        points = data["landmarks"]["floor_contacts"]
        start, end, radius = capsule(np.asarray([points[foot] for foot in FEET]))
        def pair(values):
            return ", ".join(f"{value:.6f}" for value in values)
        return f'from=({pair(start)}) to=({pair(end)}) half_width={radius:.6f}'

    previous, current = geometry(old), geometry(layout)
    if layout["floor_anchor"] != old["floor_anchor"]:
        raise ValueError("Floor anchor moved")
    pattern = r'(\t"vaeloryx": \{\n\t\t"front": [^\n]+\n)\t\t"rear": [^\n]+\n'
    a, b, radius = capsule(np.asarray([contacts[foot] for foot in FEET]))
    line = (f'\t\t"rear": {{"from": Vector2({a[0]:.6f}, {a[1]:.6f}), '
            f'"to": Vector2({b[0]:.6f}, {b[1]:.6f}), "half_width": {radius:.6f}, "alpha": 0.62}},\n')
    existing = PRESENTATION.read_text()
    body, count = re.subn(pattern, lambda match: match[1] + line, existing)
    if count != 1:
        raise ValueError("Expected one rear ground capsule")
    if verify:
        if body != existing:
            raise ValueError("The production rear ground capsule changed")
    else:
        PRESENTATION.write_text(body)
    prior = old["landmarks"]["floor_contacts"][SOLE]
    prefix = "DRR27" if verify else "DRR26R2"
    print(f"{prefix} CONTACT far_fore=({prior[0]:.3f},{prior[1]:.3f}) -> "
          f"({hidden[0]:.3f},{hidden[1]:.3f}) "
          f"capsule=[{previous}] -> [{current}] floor_anchor_shift=0 PASS")


def update_density(old, layout, rest):
    registry = read(density.REGISTRY)
    entry = next(row for row in registry["entries"] if row["id"] == "vaeloryx")
    outputs = read(density.MANIFEST)
    prior = outputs[relative(FRONT)]
    entry["rest_parts_by_facing"] = True
    entry["legacy_rest_parts"] = {
        relative(FRONT): {"recorded_sha256": prior["parts_pixel_sha256"],
                          "facing_sha256": density.parts_digest(entry, "front")},
    }
    partition = JOB / "source_partition_mask.png"
    rest.getchannel("A").save(partition)
    rest.save(density.SOURCES / relative(REST))
    mask = {"path": relative(partition), "sha256": sha(partition)}
    rear = entry["facings"]["rear"]
    rear["orphan_share"] = metrics(rest)["orphan_share"]
    rear["t"] = strength(rear["orphan_share"])
    rear_prefix = relative(UNIT / "rear") + "/"
    retained_paths = [relative(UNIT / part["file"]) for part in layout["parts"]]
    entry["paths"] = [path for path in entry["paths"] if not path.startswith(rear_prefix)] + sorted(retained_paths)
    for part in old["parts"]:
        target = UNIT / part["file"]
        name = relative(target)
        if part["name"] in REMOVED:
            entry["source_partitions"].pop(name, None)
            outputs.pop(name, None)
            for path in (target, density.SOURCES / name):
                path.unlink(missing_ok=True)
                path.with_suffix(".png.import").unlink(missing_ok=True)
        else:
            entry["source_partitions"][name] = {"mask": mask, "source_offset": part["offset"]}
            expected, record = density.derive(entry, name)
            if not density.same_pixels(target, expected):
                raise ValueError("Density partition changed retained paint: " + name)
            outputs[name] = record
    write(density.REGISTRY, registry)
    write(density.MANIFEST, outputs)
