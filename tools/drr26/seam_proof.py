"""Verify the staged drr-27 paint over all sampled rear clips."""
import argparse
from collections import Counter, defaultdict
import csv
from itertools import groupby
from pathlib import Path
import re

import numpy as np
from PIL import Image

from fill import FILL_PARTS, OUTSIDE_CAP, frame_scan, neighbours, round3_receipt
from outline import SEAM_LIMIT, SEAM_PARTS, SeamOwners, seam_edges
from proof import size_and_walk
from proof_sheets import clip_rows, rest_sheet, save_crops, save_rows, witness_crop, witness_frames
from rear import PRODUCTION, REST, RESTORED, SOLE, UNIT, hidden_contact, update_contact
from seam import (BASE, EDITS, MOTION_EDITS, REMOVED, TARGET, dilate, inside, load_stack,
                  make_paints, plain_sha, rest_stack, rgba, silhouette)
from seam_stage import REPAIR, apply_repairs, build_stack
from source import HERE, gate, read

DIGESTS = HERE / "part_digests.md"
REFERENCE_FLOOR = HERE / "round3_unreachable_holes.csv"


def check_layout():
    old = read(BASE / "rear.json")
    expected = read(BASE / "rear.json")
    new = read(PRODUCTION)
    expected["parts"] = [part for part in old["parts"] if part["name"] not in REMOVED]
    expected["joint_meshes"] = [mesh for mesh in old["joint_meshes"] if mesh["replaces_part"] not in REMOVED]
    expected["landmarks"]["floor_contacts"][SOLE] = hidden_contact(old)
    expected["landmarks"]["sole_" + SOLE] = hidden_contact(old)
    expected["rest_source_sha256"] = gate.sha(REST.read_bytes())
    if expected != new:
        raise ValueError("A protected layout field, joint, mesh or registration changed")
    update_contact(old, expected, verify=True)
    return old


def part_check(old, layout, current, rest_owner):
    report = DIGESTS.read_text().split("\n## drr-27", 1)[0].rstrip()
    baseline_hashes = dict(re.findall(r'^\| ([a-z_]+) \| .*? \| ([0-9a-f]{64}) \|', report.split("\n## Round 1")[0], re.M))
    if set(old) != set(baseline_hashes) or set(current) != set(old) - REMOVED:
        raise ValueError("Unexpected rear texture inventory")
    rows = ["\n\n## drr-27", "",
            "| Part | Changed | Visible at rest | Hidden at rest | PNG grew | Baseline decoded SHA-256 | drr-27 decoded SHA-256 |",
            "| --- | ---: | ---: | ---: | --- | --- | --- |"]
    edited = []
    for name, image in old.items():
        if gate.pixel_digest(Image.fromarray(image)) != baseline_hashes[name]:
            raise ValueError("drr-22 reference differs from published digest: " + name)
        if name in REMOVED:
            if (UNIT / f"rear/{name}.png").exists():
                raise ValueError("Removed paint remains on disk: " + name)
            rows.append(f"| {name} | — | — | — | No | `{baseline_hashes[name]}` | Removed |")
    for index, part in enumerate(layout["parts"], 1):
        name = part["name"]
        previous, new = old[name], current[name]
        if new.shape != previous.shape:
            raise ValueError("PNG grew: " + name)
        changed = np.any(previous != new, axis=2)
        y, x = np.nonzero(changed)
        visible = 0
        if changed.any():
            if name not in SEAM_PARTS:
                raise ValueError("Unexpected edited part: " + name)
            ox, oy = part["offset"]
            if not all(inside(i + ox, j + oy) for i, j in zip(x, y)):
                raise ValueError("An edit leaves the director's box")
            edited.append(name)
            visible = int(np.count_nonzero(rest_owner[y + oy, x + ox] == index))
        elif (BASE / part["file"]).read_bytes() != (UNIT / part["file"]).read_bytes():
            raise ValueError("An unedited PNG file changed: " + name)
        rows.append(f"| {name} | {len(x)} | {visible} | {len(x)-visible} | No | "
                    f"`{baseline_hashes[name]}` | `{gate.pixel_digest(Image.fromarray(new))}` |")
    DIGESTS.write_text(report + "\n".join(rows) + "\n")
    print(f"DRR27 PARTS removed={len(REMOVED)} edited={','.join(sorted(edited))} unchanged={len(current)-len(edited)}/{len(current)}")
    if not set(RESTORED).isdisjoint(edited):
        raise ValueError("Restored hind texture was edited")
    print(f"DRR27 HIND {','.join(RESTORED)} digests == fcc7d025d")


def compare(baseline, unedited, final, far, edited_pixel):
    # Isolate the accepted removal effect, including newly visible retained
    # paint. Further changes need an authored clear or a visible edited texel.
    removal = (far != 0) & (baseline != unedited)
    edit_delta = unedited != final
    unexplained = ((baseline != final) & ~(removal | (edit_delta & edited_pixel))) | (edit_delta & ~edited_pixel)
    return int(unexplained.sum()), int((removal & (unedited != 0)).sum())


def csv_write(path, columns, rows):
    with path.open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(columns)
        writer.writerows(rows)


def reference_floor():
    with REFERENCE_FLOOR.open(newline="") as stream:
        rows = csv.DictReader(stream)
        return {(row["clip"], row["reflection"], int(row["frame"]), int(row["screen_x"]), int(row["screen_y"]))
                for row in rows}


def hole_diff(final_floor, expected_floor, tears):
    columns = ["change", "clip", "reflection", "frame", "screen_x", "screen_y", "final_class"]
    rows = [("added", *key, "open_floor") for key in sorted(final_floor - expected_floor)]
    rows += [("missing", *key, "tear" if key in tears else "not_enclosed")
             for key in sorted(expected_floor - final_floor)]
    csv_write(HERE / "drr27_open_floor_diff.csv", columns, rows)


def spill_in_frame(frame):
    opaque = frame.final >> 24 != 0
    ys, xs = np.nonzero(opaque & (frame.base >> 24 == 0))
    spill = set(zip(xs.tolist(), ys.tolist()))
    remaining = spill.copy()
    while remaining:
        attached = {p for p in remaining if any(opaque[y, x] and (x, y) not in remaining
                                                for x, y in neighbours(*p))}
        if not attached:
            raise ValueError("Hidden growth creates a detached island")
        remaining.difference_update(attached)
    if len(spill) > OUTSIDE_CAP:
        raise ValueError(f"Hidden growth exceeds spill cap: {len(spill)}")
    return len(spill)


def rest_proof(old, original, layout, current, target, recipe, live):
    final, owner = rest_stack(layout, current)
    target_sha = read(EDITS)["rest_target_pixel_sha256"]
    if plain_sha(target) != target_sha or not np.array_equal(final, rgba(REST)):
        raise ValueError("Director target or staged rest digest differs")
    ys, xs = np.nonzero(np.any(final != target, axis=2))
    changed = list(zip(xs.tolist(), ys.tolist()))
    approved = {(edit["x"], edit["y"]): edit["part"] for edit in recipe["outlines"]}
    for x, y in changed:
        part = layout["parts"][owner[y, x]-1]["name"]
        if approved.get((x, y)) != part:
            raise ValueError("Unexplained change against the rest target")
        print(f"DRR27 REST SEAM part={part} x={x} y={y} old={target[y, x].tolist()}")
    match = f"target+seam n={len(changed)}" if changed else "true"
    print(f"DRR27 REST TARGET match={match} sha={plain_sha(final)}")
    removed = {name: image if name in REMOVED else np.zeros_like(image) for name, image in original.items()}
    edge, unoutlined = silhouette(final, dilate(rest_stack(old, removed)[0][..., 3] != 0))
    peak = int(unoutlined.sum())
    for side in "lr":
        seam_line(f"clip=rest reflection={side}",
                  {"frames": 1, "edge": int(edge.sum()), "max_seam": peak, "failed_seams": int(peak > SEAM_LIMIT)})
    rest_sheet(rest_stack(old, original)[0], final, target, live, changed)
    return owner


def clip_proof(layout, paints, before, current, live, poses, target, recipe):
    owners = SeamOwners(layout, paints, current, target)
    required = witness_frames(layout, live, poses)
    expected_floor = reference_floor()
    floor_frames = defaultdict(set)
    for *key, x, y in expected_floor:
        floor_frames[tuple(key)].add((x, y))
    witnesses, tear_crops, seam_crops = [], [], []
    observed_floor, tears = set(), set()
    visible_witnesses = set()
    max_spill = 0
    totals = Counter()
    scan = frame_scan(layout, paints, before, current, live, poses, target)
    for (clip, side), group in groupby(scan, key=lambda row: row[0][:2]):
        tally = Counter()
        for key, frame in group:
            tally["frames"] += 1
            unexplained, _ = compare(frame.base, frame.unedited, frame.final, frame.far, frame.changed)
            tally["unexplained"] += unexplained
            max_spill = max(max_spill, spill_in_frame(frame))
            damaged, floor = frame.partition_holes()
            observed_floor.update((*key, x, y) for x, y in floor)
            tears.update((*key, x, y) for x, y in damaged)
            tally["tears"] += len(damaged)
            tally["floor"] += len(floor)
            added_floor = sorted(set(floor) - floor_frames[key])
            if key in required or added_floor:
                witnesses.extend(clip_rows(key, frame, layout, live, poses, added_floor=added_floor))
            if damaged:
                tear_crops.append(witness_crop(key, frame, damaged))
            edge, unoutlined = seam_edges(frame, floor)
            tally["edge"] += int(edge.sum())
            tally["max_seam"] = max(tally["max_seam"], int(unoutlined.sum()))
            tally["failed_seams"] += int(unoutlined.sum() > SEAM_LIMIT)
            points = []
            for y, x in zip(*np.nonzero(unoutlined)):
                point = owners.source(frame, x, y)
                if point and point not in visible_witnesses:
                    visible_witnesses.add(point)
                    points.append((x, y))
            if points:
                seam_crops.append(witness_crop(key, frame, points))
        totals.update({name: n for name, n in tally.items() if name != "max_seam"})
        totals["max_seam"] = max(totals["max_seam"], tally["max_seam"])
        passed = tally["unexplained"] == tally["tears"] == 0
        print(f"DRR27 CLIP clip={clip} reflection={side} frames={tally['frames']} "
              f"changed_px_unexplained={tally['unexplained']} tears={tally['tears']} open_floor={tally['floor']} "
              f"{'PASS' if passed else 'FAIL'}", flush=True)
        seam_line(f"clip={clip} reflection={side}", tally)

    seam_line("total", totals)
    for part in FILL_PARTS:
        fill = [edit for edit in recipe["fills"] if edit["part"] == part]
        if fill or part == FILL_PARTS[0]:
            print(f"DRR27 FILL part={part} painted={len(fill)} growth_steps={max((e['step'] for e in fill), default=0)} "
                  f"hidden_at_rest=true outside_old_max_per_frame={max_spill}")
    print(f"DRR27 HOLES tears={len(tears)} open_floor={len(observed_floor)} "
          f"open_floor_matches_r3={str(observed_floor == expected_floor).lower()}")
    print(f"DRR27 FLOOR DIFF added={len(observed_floor-expected_floor)} missing={len(expected_floor-observed_floor)}")
    hole_diff(observed_floor, expected_floor, tears)
    csv_write(HERE / "drr27_tears.csv", ["clip", "reflection", "frame", "screen_x", "screen_y"], sorted(tears))
    save_rows(witnesses, HERE / "sheet_clips.png", ("fcc7d025d", "drr-27"))
    save_crops(tear_crops, HERE / "sheet_tears.png")
    save_crops(seam_crops, HERE / "sheet_seams.png")
    print("DRR27 CPU SHEETS tools/drr26/sheet_rest.png tools/drr26/sheet_clips.png "
          "tools/drr26/sheet_tears.png tools/drr26/sheet_seams.png")
    return not (totals["unexplained"] or tears or totals["failed_seams"])


def seam_line(label, counts):
    peak = counts["max_seam"]
    gate_line = "max_unoutlined<=2 PASS" if peak <= SEAM_LIMIT else f"limit={SEAM_LIMIT} FAIL"
    print(f"DRR27 SEAM {label} frames={counts['frames']} edge_px={counts['edge']} max_unoutlined={peak} "
          f"failing_frames={counts['failed_seams']} {gate_line}", flush=True)


def motion_retention(recipe):
    points = lambda rows: {(row["part"], row["x"], row["y"], row["op"]) for row in rows}
    old = points(read(MOTION_EDITS))
    used = points(recipe["fills"] + recipe["outlines"])
    for part, x, y, op in sorted(old):
        print(f"DRR27 ROUND2 EDIT part={part} x={x} y={y} op={op} kept={str((part, x, y, op) in used).lower()}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("poses", type=Path)
    parser.add_argument("live", type=Path)
    args = parser.parse_args()
    old, original, layout, before, expected = build_stack()
    target = rgba(TARGET)
    paints = make_paints(old, original)
    recipe = read(REPAIR)
    apply_repairs(layout, paints, expected, target, recipe)
    current_layout, current = load_stack(UNIT)
    old_layout = check_layout()
    if current_layout["parts"] != layout["parts"] or any(not np.array_equal(current[k], v) for k, v in expected.items()):
        raise ValueError("Production parts differ from the owner rest inputs and motion repair recipe")
    live, poses = read(args.live), read(args.poses)
    old_live = round3_receipt("live")
    same_walk = all(data["poses"] == old_live["walk"][key]["poses"] for key, data in live["walk"].items())
    if poses != round3_receipt("poses") or not same_walk:
        raise ValueError("Authored or live walk pose trace differs from the round-3 sample")
    print("DRR27 POSES authored_and_walk_frames_match_r3=true PASS")
    owner = rest_proof(old, original, layout, current, target, recipe, live)
    part_check(original, layout, current, owner)
    size_and_walk(old_layout, live, BASE, prefix="DRR27")
    motion_retention(recipe)
    return int(not clip_proof(layout, paints, before, current, live, poses, target, recipe))


if __name__ == "__main__":
    raise SystemExit(main())
