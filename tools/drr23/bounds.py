"""Project both reflected production poses using the drr-18 CPU paint audit."""

import argparse
import json
from pathlib import Path
import sys

import numpy as np

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE.parent / "drr18"))
from contacts import SOLE_ROWS, load_parts, points as painted_points  # noqa: E402
from paint import Paint, matrix  # noqa: E402

UNIT = ROOT / "assets/units/noctyrax_cutout"
# Match the half-source-pixel raster allowance in tools/drr09/rig_audit.py.
RASTER_MARGIN = 0.5


def measure(samples):
    envelope = {}
    painted_soles = {}
    paw_rows = {}
    rear_ratio = json.loads((UNIT / "rear.json").read_text())["rear_scale_ratio"]
    for facing, clips in samples.items():
        layout, masks = load_parts(ROOT, "noctyrax", facing)
        bind = {name: np.array(joint["position"]) for name, joint in layout["joints"].items()}
        root = next(name for name, joint in layout["joints"].items() if not joint["parent"])
        # drr-09 fitted the front bind root against the occupied diamond.
        # The rear adoption uses its painted centroid as the registration.
        anchor = np.array(layout["floor_anchor"]) if "floor_anchor" in layout else bind[root]
        paw_rows[facing] = {}
        contacts = []
        for name, mask in masks.items():
            if not name.startswith("claw_"):
                continue
            pixels = painted_points(mask)
            sole = pixels[pixels[:, 1] > pixels[:, 1].max() - SOLE_ROWS]
            contacts.append(sole.mean(axis=0))
            paw_rows[facing][name] = sole.tolist()
        painted_soles[facing] = np.mean(contacts, axis=0).tolist()
        meshes = {row["replaces_part"]: row for row in layout["joint_meshes"]}
        parts = [Paint(part, meshes.get(part["name"]), UNIT) for part in layout["parts"]]
        ratio = rear_ratio if facing == "rear" else 1.0
        clip_bounds = {}
        for clip, poses in clips.items():
            low = np.full(2, np.inf)
            high = -low
            for pose in poses:
                transforms = {joint: matrix(values) for joint, values in pose.items()}
                for part in parts:
                    pixels, _ = part.project(transforms, bind)
                    if not len(pixels):
                        continue
                    low = np.minimum(low, pixels.min(axis=0))
                    high = np.maximum(high, pixels.max(axis=0))
            clip_bounds[clip] = [((low - anchor) * ratio - RASTER_MARGIN).tolist(),
                                 ((high - anchor) * ratio + RASTER_MARGIN).tolist()]
        envelope[facing] = clip_bounds
    return envelope, painted_soles, paw_rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("samples", type=Path)
    parser.add_argument("receipt", type=Path)
    args = parser.parse_args()
    samples = json.loads(args.samples.read_text())
    clips, painted_soles, paw_rows = measure(samples)
    points = np.array([edge for view in clips.values() for bounds in view.values() for edge in bounds])
    radius = int(np.ceil(np.abs(points[:, 0]).max()))
    top = int(np.floor(points[:, 1].min()))
    bottom = int(np.ceil(points[:, 1].max()))
    rect = [-radius, top, 2 * radius, bottom - top]
    count = sum(len(poses) for view in samples.values() for poses in view.values())
    print(f"DRR23 ACTION union={rect} view_clips={sum(len(view) for view in clips.values())} pose_samples={count}")
    args.receipt.write_text(json.dumps({
        "clips": clips, "union": rect, "painted_soles": painted_soles, "paw_rows": paw_rows,
    }, indent=2) + "\n")


if __name__ == "__main__":
    main()
