"""Write a complete round-0 versus round-1 paint and registration receipt."""
import json
import subprocess
import sys

import numpy as np

from repaint import BASE, EXPECTED, HERE, PARTS, ROOT, UNIT, original, image_original
from adopt import CASE, JOB, read, rgba
import art_identity_gate as gate


def compare_layout(path):
    before, after = json.loads(original(path)), read(path)
    allowed = set(PARTS)
    for layout in (before, after):
        layout["parts"] = [row for row in layout["parts"] if row["name"] not in allowed]
        layout["joint_meshes"] = [row for row in layout["joint_meshes"] if row["replaces_part"] not in allowed]
        for joint in ("neck", "head"):
            layout["joints"][joint].pop("position")
        layout["landmarks"].pop("maw")
        layout.pop("rest_source_sha256")
    if before != after:
        raise ValueError(f"Protected rig rows differ: {path}")


def verify_front():
    certificate = "6be3551b2"

    def certified(path):
        return subprocess.check_output(["git", "show", f"{certificate}:{path.relative_to(ROOT)}"], cwd=ROOT)

    front = "assets/units/vaeloryx_cutout/front/"
    candidate = JOB.parent / "front/candidate_entries.json"
    registry = ROOT / "spec/art_identity/registry.json"
    outputs = ROOT / "spec/assets/board_pixel_density/outputs.json"

    def entry(data):
        return next(row for row in data["entries"] if row["path"] == front + "rest.png")

    def front_rows(data):
        return {path: row for path, row in data.items() if path.startswith(front)}

    rows = front_rows(read(outputs))
    if (candidate.read_bytes() != certified(candidate)
            or entry(read(registry)) != entry(json.loads(certified(registry)))
            or rows != front_rows(json.loads(certified(outputs)))):
        raise ValueError("Front no longer matches the drr-12 certificate")
    print(f"DRR17 R1 FRONT CERTIFICATE rows={len(rows)} PASS")


def main():
    raw = rgba(JOB / "raw_inputs/rear.png")
    kit = JOB / "kit.json"
    mask = np.asarray(rgba(JOB / "raw_inputs/drg20_head_mask.png").convert("L"))
    combined = gate.replay_raw_steps(kit)
    difference = np.any(np.asarray(raw) != np.asarray(combined), axis=2)
    if np.any(difference & (mask == 0)):
        raise ValueError("Raw composite changed pixels outside the director mask")
    print(f"DRR17 R1 RAW digest={gate.pixel_digest(combined)} outside_mask=0 PASS")
    processed = rgba(JOB / "processed.png")
    different = int(np.any(np.asarray(processed) != np.asarray(rgba(EXPECTED)), axis=2).sum())
    if different:
        raise ValueError(f"Processed image differs at {different} protected pixels")
    print(f"DRR17 R1 PROCESS digest={gate.pixel_digest(processed)} differing_pixels=0 PASS")
    rows = [f"# Rear part pixel digests against `{BASE}`", "",
            "| Part | Round 0 | Round 1 | Result |", "| --- | --- | --- | --- |"]
    layout = read(UNIT / "rear.json")
    changed = set()
    for row in layout["parts"]:
        path = UNIT / row["file"]
        name = row["name"]
        before = gate.pixel_digest(image_original(path))
        after = gate.pixel_digest(rgba(path))
        if before != after:
            changed.add(name)
        for copy in (CASE / "assets/rear" / path.name,
                     ROOT / "spec/assets/board_pixel_density/sources" / path.relative_to(ROOT)):
            if gate.pixel_digest(rgba(copy)) != after:
                raise ValueError(f"Rear copy disagrees: {copy}")
        rows.append(f"| {name} | `{before}` | `{after}` | {'re-cut' if name in changed else 'identical'} |")
    if changed != set(PARTS):
        raise ValueError(f"Unexpected repaint scope: {changed}")
    for path in (UNIT / "rear.json", CASE / "layouts/rear.json"):
        compare_layout(path)
    case = CASE / "cutout.json"
    if read(case)["clips"] != json.loads(original(case))["clips"]:
        raise ValueError("Authored clocks changed")
    verify_front()
    (HERE / "part_digests.md").write_text("\n".join(rows) + "\n")
    print(f"DRR17 R1 PARTS total={len(layout['parts'])} changed={len(changed)} "
          f"protected={len(layout['parts']) - len(changed)} PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
