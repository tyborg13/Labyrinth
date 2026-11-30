"""Compare the matched fight and release roster geometry receipts."""
import argparse
import math
from pathlib import Path

from adopt import read

SCREEN_TOLERANCE = 0.001
HUD_GAP_LIMIT = 2.0
EXPECTED_ENEMIES = 43
FRONT = ("front_l", "front_r")
REAR = ("rear_l", "rear_r")
REAR_TEXTURE = "res://assets/units/vyraketh_cutout/rear/rest.png"


def close(left, right):
    return len(left) == len(right) and all(
        math.isclose(a, b, rel_tol=0, abs_tol=SCREEN_TOLERANCE) for a, b in zip(left, right))


def compare(base, branch):
    left, right = read(base), read(branch)
    if any(left[key] != right[key] for key in ("fixture", "size", "ui_scale")):
        raise ValueError("Live samples require the same fixture, resolution and UI scale")
    if any(set(row["fight"]) != set(FRONT + REAR) for row in (left, right)):
        raise ValueError("Expected all four live views on both checkouts")
    front = all(left["fight"][view] == right["fight"][view] for view in FRONT)
    print(f"DRR19 FRONT LIVE unchanged={str(front).lower()} samples=2/2 {'PASS' if front else 'FAIL'}")
    status = front
    shadow_meshes = set()
    for view, front_view in zip(REAR, FRONT):
        row = right["fight"][view]
        gap = right["fight"][front_view]["gap"]
        hud = (close(row["coverage"], row["art"]) and close(row["clearance"], row["expected_clearance"])
               and abs(row["gap"] - gap) <= HUD_GAP_LIMIT)
        print(f"DRR19 REAR HUD reflection={view[-1]} coverage_w={row['coverage'][2]:.3f} "
              f"art_w={row['art'][2]:.3f} gap_rear={row['gap']:.3f} gap_front={gap:.3f} "
              f"{'PASS' if hud else 'FAIL'}")
        shadow = row["shadow"]
        shadow_meshes.add(shadow["mesh"])
        shadow_ok = (shadow["source"] == REAR_TEXTURE and shadow["rebuilt"] and bool(shadow["mesh"])
                     and bool(shadow["fingerprint"]) and shadow["fingerprint"] == shadow["file_sha256"])
        print(f"DRR19 REAR SHADOW reflection={view[-1]} source={shadow['source']} "
              f"{'PASS' if shadow_ok else 'FAIL'}")
        status &= hud and shadow_ok
    reflected = len(shadow_meshes) == 2
    print(f"DRR19 REAR SHADOW REFLECTION distinct_meshes={len(shadow_meshes)} {'PASS' if reflected else 'FAIL'}")
    if "placement" not in right and "placement" not in left:
        return status and reflected
    old, new = (row["placement"]["enemies"] for row in (left, right))
    count = sum(len(views) for views in new.values())
    others = (len(new) == EXPECTED_ENEMIES and all(set(views) == set(FRONT + REAR) for views in new.values())
              and old == new and all(left[key] == right[key] for key in ("profiles", "contacts", "cache")))
    print(f"DRR19 OTHERS unchanged={str(others).lower()} enemies={len(new)}/{EXPECTED_ENEMIES} "
          f"samples={count}/{4 * EXPECTED_ENEMIES} {'PASS' if others else 'FAIL'}")
    return status and reflected and others


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("release", type=Path)
    parser.add_argument("branch", type=Path)
    args = parser.parse_args()
    return int(not compare(args.release, args.branch))


if __name__ == "__main__":
    raise SystemExit(main())
