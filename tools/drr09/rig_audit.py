#!/usr/bin/env python3
"""Run the source adoptions' seam/budget audits against the production poses."""
import argparse
import importlib.util
import json
import math
from pathlib import Path
import sys

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
ADOPTIONS = {"tharokh": "drr02", "noctyrax": "drr04"}


def load_audit(dragon):
    tool = ROOT / "tools" / ADOPTIONS[dragon]
    sys.path.insert(0, str(tool))
    spec = importlib.util.spec_from_file_location("adoption_audit", tool / "audit_poses.py")
    audit = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(audit)
    return audit


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dragon", choices=ADOPTIONS)
    parser.add_argument("geometry", type=Path)
    parser.add_argument("--project", type=Path, default=ROOT)
    parser.add_argument("--fit", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--side", required=True)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    capture = json.loads(args.geometry.read_text())["geometry"]
    audit = load_audit(args.dragon)
    unit = args.project / f"assets/units/{args.dragon}_cutout"
    results = {}
    extents = []
    for facing, clips in capture["poses"].items():
        layout = json.loads((unit / f"{facing}.json").read_text())
        meshes = {mesh["replaces_part"]: mesh for mesh in layout["joint_meshes"]}
        paint = [audit.previous.Paint(part, meshes.get(part["name"]), unit)
                 for part in sorted(layout["parts"], key=lambda part: part["z_index"])]
        anchor = np.array(capture["anchor"][facing])
        if facing == "front" and args.fit:
            anchor = np.array(json.loads(args.fit.read_text())["anchor"])
        bind = {name: np.array(row["position"]) for name, row in layout["joints"].items()}
        for name, poses in clips.items():
            if facing == "front":
                row = audit.audit_clip(poses, layout, paint, name, args.out)
                results[name] = row
                budget = all(channel["used_deg"] <= channel["budget_deg"] + math.degrees(audit.previous.EPSILON)
                             for channel in row["angles"].values())
                print(f"DRR09 RIG {args.dragon} {args.side} front {name} "
                      f"budget={'PASS' if budget else 'FAIL'} tears={len(row['tears'])}")
            for pose in poses:
                transforms = {name: audit.previous.matrix(value) for name, value in pose.items()}
                for part in paint:
                    pixels, _ = part.project(transforms, bind)
                    rel = pixels - anchor
                    extents.append((rel[:, 0].min(), rel[:, 1].min(), rel[:, 0].max(), rel[:, 1].max()))
    lo_x, lo_y, _, _ = np.min(extents, axis=0)
    _, _, hi_x, hi_y = np.max(extents, axis=0)
    x = math.ceil(max(abs(lo_x), abs(hi_x)) + 0.5)
    top, bottom = math.floor(lo_y - 0.5), math.ceil(hi_y + 0.5)
    rect = [-x, top, 2 * x, bottom - top]
    print(f"DRR09 BOUNDS {args.dragon} {args.side} Rect2{tuple(rect)}")
    (args.out / "rig.json").write_text(json.dumps({"clips": results, "action_bounds": rect}, indent=2) + "\n")
    return int(any(not sample["ok"] for sample in results.values()))


if __name__ == "__main__":
    raise SystemExit(main())
