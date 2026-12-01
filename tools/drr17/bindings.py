"""Verify the approved front certificate and the new native rear paint binding."""
import json
from pathlib import Path
import subprocess
import sys

from parity import ROOT

sys.path.insert(0, str(ROOT / "tools"))
import process_board_density as density

CERTIFICATE = "6be3551b2"
ADOPTIONS = ROOT / "spec/art_identity/adoptions/vaeloryx"
ART_REGISTRY = ROOT / "spec/art_identity/registry.json"
FRONT = "assets/units/vaeloryx_cutout/front/"
REAR = "assets/units/vaeloryx_cutout/rear/"


def certified(path):
    return subprocess.check_output(["git", "show", f"{CERTIFICATE}:{path.relative_to(ROOT)}"], cwd=ROOT)


def pick(data, path):
    return next(entry for entry in data["entries"] if entry["path"] == path)


def main():
    candidates = ADOPTIONS / "front/candidate_entries.json"
    current = json.loads(density.MANIFEST.read_bytes())
    approved = json.loads(certified(density.MANIFEST))
    current_front = {path: row for path, row in current.items() if path.startswith(FRONT)}
    approved_front = {path: row for path, row in approved.items() if path.startswith(FRONT)}
    front_rest = FRONT + "rest.png"
    front_ok = (candidates.read_bytes() == certified(candidates)
                and pick(json.loads(ART_REGISTRY.read_bytes()), front_rest)
                == pick(json.loads(certified(ART_REGISTRY)), front_rest)
                and current_front == approved_front
                and bool(approved_front))
    print(f"DRR17 FRONT CERTIFICATE rows={len(current_front)}/{len(approved_front)} "
          f"digest={current[front_rest]['parts_pixel_sha256']} {'PASS' if front_ok else 'FAIL'}")

    entry = next(row for row in density.load_registry()["entries"] if row["id"] == "vaeloryx")
    rear_only = dict(entry, paths=[path for path in entry["paths"] if path.startswith(REAR)],
                     rest_paths={"rear": entry["rest_paths"]["rear"]})
    rear_rest = REAR + "rest.png"
    rear_candidate = json.loads((ADOPTIONS / "rear/candidate_entries.json").read_bytes())[0]["assembly"]
    rear_errors = density.paint_errors([rear_only], current) + density.rest_errors([rear_only], current)
    rear_ok = (not rear_errors and rear_candidate["density_parts_pixel_sha256"] == current[rear_rest]["parts_pixel_sha256"]
               and rear_candidate["native_rest_pixel_sha256"] == current[rear_rest]["pixel_sha256"])
    print(f"DRR17 REAR BINDING parts={len(rear_only['paths'])} "
          f"digest={current[rear_rest]['parts_pixel_sha256']} {'PASS' if rear_ok else 'FAIL'}")
    for error in rear_errors:
        print(error)
    return int(not (front_ok and rear_ok))


if __name__ == "__main__":
    sys.exit(main())
