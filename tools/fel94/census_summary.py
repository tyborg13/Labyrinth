#!/usr/bin/env python3
"""Summarize matched replays with the original fel-90 census scoring."""
import argparse
from collections import Counter
import gzip
import json
from pathlib import Path
import sys

UNIT = Path(__file__).resolve().parent
sys.path.insert(0, str(UNIT.parent / "fel90"))
from summarize import crosscheck, flag_counts, ratio  # noqa: E402

FLAGS = ("F4", "F5", "F6")
BASELINE = Path("tools/fel90/states.json.gz")
CAPTURE_RANKS = (2, 3, 5)
STABLE_META = ("seed", "fight", "turn", "sample", "kind", "room", "coord", "section")
STABLE_SOURCE = ("intent", "visible", "due", "has_badge", "badge_family", "cancelled", "connector_drawn")
CONNECTOR_GEOMETRY = ("kind", "landing_tiles", "segments")


def read_replay(directory):
    return [json.loads(line) for path in sorted(directory.glob("*.jsonl"))
            for line in path.read_text().splitlines()]


def connector_geometry(source):
    return [tuple(part[field] for field in CONNECTOR_GEOMETRY) for part in source["connector_parts"]]


def validate_pair(recorded, before, after):
    ids = {row["id"] for row in recorded["states"]}
    for rows in (before, after):
        crosscheck(rows, recorded["seeds"])
        if len(rows) != len(ids) or {row["id"] for row in rows} != ids:
            raise ValueError("Replay IDs differ from the original fel-90 census")
    by_id = {row["id"]: row for row in recorded["states"]}
    preceding = {row["id"]: row for row in before}
    for row in after:
        original = by_id[row["id"]]
        earlier = preceding[row["id"]]
        if any(original[field] != row[field] or earlier[field] != row[field] for field in STABLE_META):
            raise ValueError(f"State identity differs for {row['id']}")
        if earlier["coverage"]["sockets"] != row["coverage"]["sockets"]:
            raise ValueError(f"Rule sockets differ for {row['id']}")
        for key, source in earlier["sources"].items():
            later = row["sources"].get(key)
            if later is None or any(source[field] != later[field] for field in STABLE_SOURCE):
                raise ValueError(f"Source presentation differs for {row['id']} {key}")
            if source["numbers"]["source_area_px2"] != later["numbers"]["source_area_px2"]:
                raise ValueError(f"Source body area differs for {row['id']} {key}")
            if connector_geometry(source) != connector_geometry(later):
                raise ValueError(f"Connector centerline differs for {row['id']} {key}")


def summarize_intents(rows):
    counts = {}
    fallbacks = Counter()
    multi = set()
    max_hits = max(len(row["floor_check"]["hero_hits"]) for row in rows)
    most_hits = sorted((row for row in rows if len(row["floor_check"]["hero_hits"]) == max_hits),
                       key=lambda row: row["id"])
    for row in rows:
        check = row["floor_check"]
        for intent, count in check["intents"].items():
            summary = counts.setdefault(intent, {"area": set(), "before": 0, "after": 0})
            summary["area"].add(count["area"])
            for phase in ("before", "after"):
                summary[phase] += int(count[phase])
        for case in check["fallbacks"]:
            fallbacks[case.split(" ", 1)[0]] += 1
            print(f"FEL94 NO CONNECTOR {row['id']} {case}")
        multi.update(check["multi"])
    print("| Intent | Class | Before | After |")
    print("|---|---|---:|---:|")
    totals = Counter()
    for intent, count in sorted(counts.items()):
        kind = "/".join("area" if area else "single" for area in sorted(count["area"]))
        print(f"| {intent} | {kind} | {count['before']} | {count['after']} |")
        totals.update({phase: count[phase] for phase in ("before", "after")})
    print(f"| Total | {len(counts)} IDs | {totals['before']} | {totals['after']} |")
    print("FEL94 FALLBACKS", dict(sorted(fallbacks.items())))
    print("FEL94 NON-AREA MULTI", ", ".join(sorted(multi)) or "none")
    print("FEL94 MOST HERO HITS", max_hits, ", ".join(row["id"] for row in most_hits))
    return most_hits


def capture_inputs(recorded, before, after, most_hits, output):
    ranks = recorded["worst"]
    selected = next((row for row in most_hits if row["id"] in ranks), None)
    if selected is None:
        raise ValueError("The maximum-hit turn is missing from the ranked capture bundle")
    rank = ranks.index(selected["id"]) + 1
    for phase, rows in (("before", before), ("after", after)):
        payload = {"worst": ranks, "states": [
            {"id": row["id"], "coverage": row["coverage"]} for row in rows if row["id"] in ranks
        ]}
        (output / f"capture-{phase}.json").write_text(json.dumps(payload) + "\n")
    (output / "capture-selection.json").write_text(json.dumps(
        {"id": selected["id"], "input": selected["input"], "rank": rank, "hero_hits": selected["floor_check"]["hero_hits"]}
    ) + "\n")
    print("FEL94 CAPTURE RANKS", ",".join(map(str, sorted(set((*CAPTURE_RANKS, rank))))))
    print("FEL94 CAPTURE SELECTED", selected["id"], rank, selected["floor_check"]["hero_hits"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--proof-dir", required=True, type=Path)
    args = parser.parse_args()
    with gzip.open(BASELINE, "rt") as handle:
        recorded = json.load(handle)
    before = read_replay(args.proof_dir / "before")
    after = read_replay(args.proof_dir / "after")
    validate_pair(recorded, before, after)
    print("| Census | F4 | F5 | F6 |")
    print("|---|---:|---:|---:|")
    for label, rows in (("Original fel-90", recorded["states"]), ("fel-93 base", before), ("fel-94", after)):
        counts = flag_counts(rows)
        print(f"| {label} | " + " | ".join(ratio(counts[flag], len(rows)) for flag in FLAGS) + " |")
    most_hits = summarize_intents(after)
    capture_inputs(recorded, before, after, most_hits, args.proof_dir)
    print(f"FEL94 MATCHED CENSUS PASS turns={len(after)}")


if __name__ == "__main__":
    main()
