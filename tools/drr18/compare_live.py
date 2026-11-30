"""Verify the production rear HUD and shadow and compare the release roster."""
import math
from pathlib import Path
import sys

from adopt import read

REAR_REST = "res://assets/units/noctyrax_cutout/rear/rest.png"
PROJECTION_TOLERANCE_PX = 0.001


def rects_match(first, second):
    return len(first) == len(second) and all(math.isclose(a, b, abs_tol=PROJECTION_TOLERANCE_PX)
                                            for a, b in zip(first, second))


def verify(branch, release):
    front_keys = ("front_l", "front_r")
    rear_keys = ("rear_l", "rear_r")
    snapshots = branch["fight"]
    contract_match = all(branch[key] == release[key] for key in ("fixture", "size", "ui_scale"))
    others = contract_match and all(branch[key] == release[key]
                                    for key in ("placement", "profiles", "contacts", "cache"))
    print(f"DRR18 OTHERS unchanged={str(others).lower()} units={len(branch['placement'])}", flush=True)

    front = contract_match and all(
        snapshots[key] == release["fight"][key] for key in front_keys)
    print(f"DRR18 FRONT LIVE unchanged={str(front).lower()} reflections={len(front_keys)}", flush=True)
    if not front:
        for key in front_keys:
            for field in snapshots[key].keys():
                if snapshots[key][field] != release["fight"][key][field]:
                    print(f"DRR18 FRONT LIVE DIFF {key}.{field}")
    ok = others and front
    hashes = set()
    for key in rear_keys:
        row = snapshots[key]
        side = key[-1]
        art, coverage = row["art"], row["coverage"]
        hud = (rects_match(art, coverage) and rects_match(row["clearance"], row["expected_clearance"])
               and row["intent"][2] > 0)
        gap = snapshots[f"front_{side}"]["gap"]
        print(f"DRR18 REAR HUD reflection={side} coverage_w={coverage[2]:.3f} art_w={art[2]:.3f} "
              f"gap_rear={row['gap']:.3f} gap_front={gap:.3f} {'PASS' if hud else 'FAIL'}")
        shadow = row["shadow"]
        hashes.add(shadow["mesh"])
        cached = (shadow["source"] == REAR_REST and shadow["rebuilt"] and bool(shadow["mesh"])
                  and shadow["fingerprint"] == shadow["file_sha256"]
                  and rects_match(shadow["draw"], row["placement"]["rect"])
                  and rects_match(shadow["origin"], row["placement"]["anchor"]))
        print(f"DRR18 REAR SHADOW reflection={side} cached={str(shadow['rebuilt']).lower()} "
              f"source={shadow['source']} {'PASS' if cached else 'FAIL'}")
        ok &= hud and cached
    distinct = len(hashes) == 2
    print(f"DRR18 REAR SHADOW reflections_distinct={str(distinct).lower()} "
          f"{'PASS' if distinct else 'FAIL'}")
    return ok and distinct


if __name__ == "__main__":
    work, base = (read(Path(path)) for path in sys.argv[1:])
    raise SystemExit(int(not verify(work, base)))
