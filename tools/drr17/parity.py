"""Verify complete live board receipts and run negative controls without editing assets."""
import argparse
from copy import deepcopy
import json
from math import isfinite
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[2]
RELEASE = "b92fa3f94b03effef1f2348aa793c121a7095971"
VIEWS = ("front_l", "front_r", "rear_l", "rear_r")
FRONT = VIEWS[:2]
REAR = VIEWS[2:]
REAR_REST = "res://assets/units/vaeloryx_cutout/rear/rest.png"
HUD_TOLERANCE_PX = 2.0
PROJECTION_TOLERANCE_PX = 0.001
MUTATION_PX = 1.0
RELEASE_INVENTORY_COUNTS = {"profiles": 36, "contacts": 6, "cache": 67}
PLACEMENT_VECTORS = {"rect": 4, "draw": 4, "source_anchor": 2, "anchor": 2}


def load(path):
    return json.loads(path.read_text())


def verdict(ok):
    return "PASS" if ok else "FAIL"


def unchanged(ok):
    return str(bool(ok)).lower()


def vector(value, count):
    return (isinstance(value, list) and len(value) == count
            and all(isinstance(x, (int, float)) and isfinite(x) for x in value))


def same_projection(left, right):
    return (vector(left, len(right))
            and all(abs(a - b) <= PROJECTION_TOLERANCE_PX for a, b in zip(left, right)))


def placement(row):
    return (isinstance(row, dict) and bool(row.get("texture"))
            and all(vector(row.get(key), n) for key, n in PLACEMENT_VECTORS.items())
            and all(min(row[key][2:]) > 0 for key in ("rect", "draw")))


def front_rows(fight):
    return {view: {field: fight[view][field] for field in ("placement", "intent", "clearance")}
            for view in FRONT if view in fight}


def front_check(base, task):
    count = len(task)
    complete = set(base) == set(task) == set(FRONT)
    ok = (complete and all(placement(row["placement"]) and vector(row["intent"], 4)
                           and vector(row["clearance"], 4) for row in (*base.values(), *task.values()))
          and base == task)
    print(f"DRR17 FRONT unchanged={unchanged(ok)} samples={count}/{len(FRONT)} {verdict(ok)}")
    return ok


def roster_check(base, task, roster):
    count = sum(len(rows) for rows in task.values())
    complete = set(base) == set(task) == roster and all(
        set(rows) == set(VIEWS) and all(placement(row) for row in rows.values())
        for side in (base, task) for rows in side.values())
    ok = complete and base == task
    print(f"DRR17 OTHERS unchanged={unchanged(ok)} enemies={len(task)}/{len(roster)} "
          f"samples={count}/{len(roster) * len(VIEWS)} {verdict(ok)}")
    if complete and not ok:
        print("DRR17 OTHERS differences=" + ",".join(
            f"{enemy}/{view}" for enemy in sorted(roster) for view in VIEWS
            if base[enemy][view] != task[enemy][view]))
    return ok


def inventory_check(base, task, label):
    expected = RELEASE_INVENTORY_COUNTS[label]
    ok = len(base) == len(task) == expected and base == task
    print(f"DRR17 {label.upper()} unchanged={unchanged(ok)} entries={len(task)}/{expected} {verdict(ok)}")
    return ok


def front_shadow_check(base, task):
    old = {view: base[view]["shadow"] for view in FRONT if view in base}
    new = {view: task[view]["shadow"] for view in FRONT if view in task}
    ok = (len(old) == len(new) == len(FRONT) and old == new
          and all(row["rebuilt"] and row["mesh"] and row["fingerprint"] == row["file_sha256"] for row in new.values()))
    print(f"DRR17 FRONT SHADOW unchanged={unchanged(ok)} samples={len(new)}/{len(FRONT)} {verdict(ok)}")
    return ok


def hud_check(front, rear, reflection):
    coverage, art = rear["coverage"], rear["art"]
    front_gap, rear_gap = front["gap"], rear["gap"]
    ok = (art[2] > 0 and abs(coverage[2] - art[2]) <= HUD_TOLERANCE_PX
          and abs(coverage[0] - art[0]) <= HUD_TOLERANCE_PX
          and same_projection(rear["clearance"], rear["expected_clearance"])
          and abs(front_gap - rear_gap) <= HUD_TOLERANCE_PX)
    print(f"DRR17 REAR HUD reflection={reflection} coverage_w={coverage[2]:.3f} art_w={art[2]:.3f} "
          f"gap_rear={rear_gap:.3f} gap_front={front_gap:.3f} {verdict(ok)}")
    return ok


def rear_shadow_check(front, rear, reflection):
    shadow = rear["shadow"]
    ok = (shadow["source"] == REAR_REST and shadow["rebuilt"] and shadow["mesh"]
          and shadow["mesh"] != front["shadow"]["mesh"]
          and shadow["fingerprint"] and shadow["fingerprint"] == shadow["file_sha256"]
          and same_projection(shadow["draw"], rear["placement"]["rect"])
          and same_projection(shadow["origin"], rear["placement"]["anchor"]))
    print(f"DRR17 REAR SHADOW reflection={reflection} source={shadow['source']} {verdict(ok)}")
    return ok


def mutation(label, check, base, task, change):
    changed = deepcopy(task)
    change(changed)
    print(f"DRR17 MUTATION BEGIN {label}")
    rejected = not check(base, changed)
    restored = check(base, task)
    ok = rejected and restored
    print(f"DRR17 MUTATION {label} rejected={unchanged(rejected)} restored={unchanged(restored)} {verdict(ok)}")
    return ok


def check_mutations(base, task, roster):
    old_front, new_front = (front_rows(receipt["fight"]) for receipt in (base, task))
    old_roster, new_roster = (receipt["placement"]["enemies"] for receipt in (base, task))
    actual_mutations = task["placement"]["mutated"]
    for label, original in (("front", new_front["front_l"]["placement"]),
                            ("others", new_roster["lightning_wisp"]["rear_r"])):
        shifted = original["rect"].copy()
        shifted[0] += MUTATION_PX
        if not same_projection(actual_mutations[label]["rect"], shifted):
            raise ValueError(f"{label} mutation must shift the live draw cache by one pixel")
    check_roster = lambda old, new: roster_check(old, new, roster)
    results = [
        mutation("front-1px", front_check, old_front, new_front,
                 lambda data: data["front_l"].update(placement=actual_mutations["front"])),
        mutation("others-1px", check_roster, old_roster, new_roster,
                 lambda data: data["lightning_wisp"].update(rear_r=actual_mutations["others"])),
        mutation("front-zero", front_check, old_front, new_front, dict.clear),
        mutation("others-zero", check_roster, old_roster, new_roster, dict.clear),
        mutation("front-shadow-1px", front_shadow_check, base["fight"], task["fight"],
                 lambda data: data["front_l"]["shadow"]["draw"].__setitem__(
                     0, data["front_l"]["shadow"]["draw"][0] + MUTATION_PX)),
    ]
    for label in RELEASE_INVENTORY_COUNTS:
        key = next(iter(task[label]))
        results.append(mutation(label + "-one-entry", lambda old, new: inventory_check(old, new, label),
                                base[label], task[label], lambda data: data.update({key: "mutated entry"})))
    return all(results)


def verify(base, task, native):
    if (not base.get("fixture") or base["fixture"] != task.get("fixture")
            or any(receipt.get("size") != [1920, 1080] or receipt.get("ui_scale") != 1.0
                   or set(receipt.get("fight", {})) != set(VIEWS) for receipt in (base, task))):
        raise ValueError("the receipts must cover the same verified 1920×1080, 100% encounter and all four views")
    old, new = (receipt["fight"] for receipt in (base, task))
    results = [front_check(front_rows(old), front_rows(new))]
    for front, rear in zip(FRONT, REAR):
        results.append(hud_check(new[front], new[rear], rear[-1]))
        results.append(rear_shadow_check(new[front], new[rear], rear[-1]))
    results.append(front_shadow_check(old, new))
    if not native:
        catalog = json.loads(subprocess.check_output(
            ["git", "show", f"{RELEASE}:data/enemies.json"], cwd=ROOT))
        roster = set(catalog) - {"vaeloryx"}
        results.append(roster_check(base["placement"]["enemies"], task["placement"]["enemies"], roster))
        for label in RELEASE_INVENTORY_COUNTS:
            results.append(inventory_check(base[label], task[label], label))
        results.append(check_mutations(base, task, roster))
    return all(results)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("release", type=Path)
    parser.add_argument("task", type=Path)
    parser.add_argument("--native", action="store_true")
    args = parser.parse_args()
    raise SystemExit(0 if verify(load(args.release), load(args.task), args.native) else 1)
