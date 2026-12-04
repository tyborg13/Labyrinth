#!/usr/bin/env python3
"""Compare the base and result logs from census.gd by exact recorded context."""
import argparse
from collections import Counter
import gzip
import json
from pathlib import Path


ARCHIVE = Path(__file__).resolve().parents[1] / "fel90" / "states.json.gz"


def load(path):
    snapshots = {}
    candidates = {}
    with path.open() as stream:
        for line in stream:
            row = json.loads(line)
            if "candidates" in row:
                if row["id"] in candidates:
                    raise ValueError(f"Duplicate turn {row['id']} in {path}")
                candidates[row["id"]] = row["candidates"]
                continue
            key = (row["id"], row["reduced"], row["context"])
            if key in snapshots:
                raise ValueError(f"Duplicate context {key} in {path}")
            snapshots[key] = row
    return snapshots, candidates


def load_curves(path, context_keys):
    draws = 0
    context_owners = []
    keys = set()
    with path.open() as stream:
        for line in stream:
            row = json.loads(line)
            key = (row["id"], row["reduced"], row["context"])
            if key in keys:
                raise ValueError(f"Duplicate curve sample {key} in {path}")
            keys.add(key)
            polylines = row["polylines"]
            if any(count <= 0 or count % 3 for count in polylines.values()):
                raise ValueError(f"Unexpected curve command count in {path}, {key}")
            draws += sum(polylines.values()) // 3
            for owner in row["without_arc"]:
                if owner not in polylines:
                    raise ValueError(f"Curve-only owner {owner} submitted no curve in {path}, {key}")
                context_owners.append((key, owner))
    if keys != context_keys:
        raise ValueError(f"Curve samples differ from the matched contexts in {path}")
    return draws, context_owners


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base", required=True, type=Path)
    parser.add_argument("--result", required=True, type=Path)
    parser.add_argument("--legacy-curves", type=Path, help="Compare pre-removal draw logs with result draw logs")
    args = parser.parse_args()
    with gzip.open(ARCHIVE, "rt", encoding="utf-8") as stream:
        archive = json.load(stream)["states"]
    archived_by_id = {row["id"]: row for row in archive}
    expected = {}
    dragon_turns = {row["id"] for row in archive if row["kind"] == "dragon"}
    for row in archive:
        expected.setdefault(Path(row["input"]).stem, set()).add(row["id"])
    issues = Counter()
    snapshots = 0
    floor_parts = 0
    footprint_turns = []
    changed_turns = set()
    enemy_curve_draws = 0
    legacy_curve_draws = 0
    curve_only_contexts = 0
    curve_only_enemy_turns = {}
    for name, turn_ids in expected.items():
        before, before_turns = load(args.base / f"{name}.jsonl")
        after, after_turns = load(args.result / f"{name}.jsonl")
        if set(before_turns) != turn_ids or set(after_turns) != turn_ids:
            raise ValueError(f"{name} turn IDs differ from the archived census")
        if before.keys() != after.keys() or {key[0] for key in before} != turn_ids:
            raise ValueError(f"{name} contexts differ between the two replays")
        footprint_turns.extend(
            turn for turn in dragon_turns & turn_ids if before_turns[turn].get("own_footprint")
        )
        if args.legacy_curves:
            filename = f"{name}.curves.jsonl"
            legacy_count, curve_only = load_curves(args.legacy_curves / filename, before.keys())
            final_count, _ = load_curves(args.result / filename, after.keys())
            legacy_curve_draws += legacy_count
            enemy_curve_draws += final_count
            curve_only_contexts += len(curve_only)
            for (turn, reduced, context), owner in curve_only:
                curve_only_enemy_turns.setdefault((turn, owner), (name, reduced, context))
        for key, left in before.items():
            right = after[key]
            turn, reduced, context = key
            snapshots += 1
            floor_parts += right["floor_parts"]
            for field in ("arc", "floor", "other"):
                if left[field] != right[field]:
                    issues[field] += 1
                    print(f"DIFF {field} {turn} reduced_motion={reduced} context={context}")
                    if field == "floor":
                        changed_turns.add(turn)
    print(f"FEL98 DRAGON FOOTPRINT turns={len(dragon_turns)} candidates={len(footprint_turns)} "
          f"ids={','.join(sorted(footprint_turns))}")
    if args.legacy_curves:
        if legacy_curve_draws == 0:
            raise ValueError("Legacy draw capture must have a positive control")
        print(f"FEL98 LEGACY CURVES draws={legacy_curve_draws} "
              f"without_arc_enemy_states={curve_only_contexts} without_arc_enemy_turns={len(curve_only_enemy_turns)}")
        for (turn, owner), (tape, reduced, context) in list(curve_only_enemy_turns.items())[:5]:
            enemy = archived_by_id[turn]["sources"].get(owner, {})
            print(f"FEL98 CURVE ONLY tape={tape}.bin turn={turn} owner={owner} "
                  f"unit={enemy.get('type')} intent={enemy.get('intent')} travel={enemy.get('declared_kind')} "
                  f"state={context!r} reduced_motion={reduced} due={enemy.get('due')} "
                  f"cancelled={enemy.get('cancelled')}")
    status = "FAIL" if issues or floor_parts or enemy_curve_draws else "PASS"
    print(f"FEL98 CENSUS {status} tapes={len(expected)} turns={len(archive)} contexts={snapshots} "
          f"floor_parts={floor_parts} arc_differences={issues['arc']} floor_differences={issues['floor']} "
          f"changed_floor_turns={len(changed_turns)} path_or_isolation_differences={issues['other']}"
          + (f" enemy_curve_draws={enemy_curve_draws}" if args.legacy_curves else ""))
    return int(status == "FAIL")


if __name__ == "__main__":
    raise SystemExit(main())
