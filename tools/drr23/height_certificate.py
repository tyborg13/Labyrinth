"""Re-measure the existing Noctyrax certificate and adopt its exact row."""

import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))

import art_identity_gate as gate  # noqa: E402

IDENTITY = ROOT / "spec/art_identity"
UNIT = "assets/units/noctyrax_cutout"
REASON = (
    "The 226–255 band is for single-tile units. Noctyrax occupies 2×2; "
    "the owner's noctyrax-back-rig verdict asks for the final boss to be bigger and more imposing, "
    "and the director's size ladder puts him at about 2.2× the hero."
)
APPROVAL = "noctyrax-back-rig"


def apply():
    candidate_path = IDENTITY / "adoptions/noctyrax/front/candidate_entries.json"
    registry_path = IDENTITY / "registry.json"
    candidate = gate.read_json(candidate_path)
    registry = gate.read_json(registry_path)
    front_path = f"{UNIT}/front/rest.png"
    front = next(row for row in candidate if row["path"] == front_path)
    live = next(row for row in registry["entries"] if row["path"] == front_path)

    front_scale = gate.coverage(ROOT)[front_path]["art_scale"]
    rear_ratio = gate.read_json(ROOT / UNIT / "rear.json")["rear_scale_ratio"]
    rear = next(row for row in registry["entries"] if row["path"] == f"{UNIT}/rear/rest.png")
    for row, scale in ((front, front_scale), (rear, front_scale * rear_ratio)):
        measured = gate.measure(ROOT / row["path"], scale, row["kind"], row["anatomy"])
        row["art_scale"] = scale
        row["metrics"]["height_drawn"] = measured["height_drawn"]
        if "art_scale" in row["metrics"]:
            row["metrics"]["art_scale"] = scale
        print(f"DRR23 ART HEIGHT {row['facing']} scale={scale:.12f} height_drawn={measured['height_drawn']:.6f}")

    if rear["entry_kind"] != "legacy":
        raise ValueError("The rear's active registry entry now needs its own certificate")
    height = next(row for row in front["exceptions"] if row["metric"] == "height_drawn")
    height.update(value=front["metrics"]["height_drawn"], reason=REASON, approval=APPROVAL)
    # Certified adoptions bind the candidate row verbatim in the live registry.
    live["art_scale"] = front_scale
    live["metrics"].update(front["metrics"])
    next(row for row in live["exceptions"] if row["metric"] == "height_drawn").update(height)
    if live != front:
        raise ValueError("Updated certified row does not reproduce its candidate")
    candidate_path.write_text(json.dumps(candidate, indent=2) + "\n")
    registry_path.write_text(json.dumps(registry, indent=2) + "\n")


if __name__ == "__main__":
    apply()
