"""Compare live draw receipts from the release and task boards."""
from copy import deepcopy
from math import isfinite
from pathlib import Path

from adopt import OUT, read, write

GEOMETRY_TOLERANCE_PX = 0.001
HUD_TOLERANCE_PX = 2.0
FRONT_VIEWS = ("front", "front_mirrored")
REAR_VIEWS = ("rear", "rear_mirrored")
MUTATION_PX = 1.0
BASE_WORKTREE = Path("/Users/borgerding/workspace/Labyrinth.worktrees/drrbase-4f1")
PLACEMENT_FIELDS = {"rect": 4, "draw": 4, "source_anchor": 2, "anchor": 2, "center": 2}


def differences(base, branch, front):
    if base.keys() != branch.keys():
        raise ValueError("Matched board rosters differ")
    out = []
    for actor, views in base.items():
        if (actor == "zekarion") != front:
            continue
        for view in FRONT_VIEWS if front else (*FRONT_VIEWS, *REAR_VIEWS):
            row, actual = views[view], branch[actor][view]
            for field, size in PLACEMENT_FIELDS.items():
                delta = compare_vectors(row[field], actual[field], size)
                if max(map(abs, delta)) > GEOMETRY_TOLERANCE_PX:
                    out.append(dict(actor=actor, view=view, field=field, delta=delta))
    return out


def compare_vectors(base, branch, size):
    if len(base) != size or len(branch) != size or not all(map(isfinite, (*base, *branch))):
        raise ValueError("Invalid live geometry vector")
    return [b - a for a, b in zip(base, branch)]


def check_hud(hud, baseline):
    ok = True
    for front, rear in zip(FRONT_VIEWS, REAR_VIEWS):
        front_gap, rear_gap = (hud[view]["gap"] for view in (front, rear))
        error = abs(front_gap - rear_gap)
        front_error = max(abs(delta) for field in ("hud", "clearance")
                          for delta in compare_vectors(baseline[front][field], hud[front][field], 4))
        state = error <= HUD_TOLERANCE_PX and front_error <= GEOMETRY_TOLERANCE_PX
        ok &= state
        print(f"DRR15 REAR HUD reflected={str(rear.endswith('_mirrored')).lower()} "
              f"front_gap_px={front_gap:.6f} rear_gap_px={rear_gap:.6f} "
              f"delta_px={error:.6f} front_vs_base_px={front_error:.6f} {'PASS' if state else 'FAIL'}", flush=True)
    return ok


def check_scope(base, branch, byte_scope, differing_frames):
    old, new = (receipt["placements"] for receipt in (base, branch))
    mutant = deepcopy(new)
    for actor, views in branch["mutated"].items():
        mutant[actor].update(views)
    checks = {}
    receipt = {}
    for label, front, sample in (("FRONT", True, ("zekarion", "front")),
                                  ("OTHERS", False, ("lightning_wisp", "rear_mirrored"))):
        expected = differences(old, new, front)
        regression = differences(old, mutant, front)
        unchanged = byte_scope[label] and not expected
        mutant_unchanged = byte_scope[label] and not regression
        actor, view = sample
        evidence = mutant[actor][view]["draw"][0] - new[actor][view]["draw"][0]
        detected = unchanged and not mutant_unchanged and abs(evidence - MUTATION_PX) <= GEOMETRY_TOLERANCE_PX
        count = 2 if front else (len(old) - 1) * 4
        pose = f" differing_frames={differing_frames}" if front else ""
        print(f"DRR15 {label} unchanged={str(unchanged).lower()}{pose} live_samples={count} "
              f"live_differences={len(expected)}", flush=True)
        print(f"DRR15 {label} MUTATION {actor}/{view} draw_offset_px={evidence:.6f} "
              f"unchanged={str(mutant_unchanged).lower()} {'PASS' if detected else 'FAIL'}", flush=True)
        checks[label] = unchanged and detected
        receipt[label] = {"clean_differences": expected, "mutation_differences": regression,
                          "mutation_offset_px": evidence, "ok": checks[label]}
    write(OUT / "round3/live-parity.json", receipt)
    return all(checks.values())
