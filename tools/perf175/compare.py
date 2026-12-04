#!/usr/bin/env python3
"""Read perf-175 receipts for exact RGBA parity or paired frame-tail review."""

import argparse
import json
from pathlib import Path

CASES = ("door", "battle", "campfire", "scavenger")


def read(directory, case):
    return json.loads((directory / case / "receipt.json").read_text())


def expected_images(reduced):
    required = {"pre-battle", "unit-pillar", "pickup-breakable"}
    required.update(f"door-{step:02d}" for step in ([7] if reduced else range(8)))
    return required


def capture_pair(before, after, native):
    first, second = (read(path, "identity") for path in (before, after))
    reduced = first["reduced_motion"]
    if first["native"] != native or second["native"] != native or reduced != second["reduced_motion"]:
        raise ValueError("Capture comparison requires matching renderers and motion settings")
    required = expected_images(reduced)
    a, b = first["captures"], second["captures"]
    if set(a) != required or set(b) != required:
        raise ValueError(f"Capture inventory differs from the contract: {sorted(a)} vs {sorted(b)}")
    return reduced, a, b


def compare_images(before, after):
    reduced, a, b = capture_pair(before, after, native=True)
    mismatch = []
    for name in sorted(a):
        for path in (before, after):
            if not (path / "identity" / f"{name}.png").is_file():
                raise ValueError(f"Missing PNG: {path / 'identity' / name}")
        if a[name]["rgba_sha256"] != b[name]["rgba_sha256"]:
            mismatch.append(name)
    print(f"PERF175 RGBA {'FAIL' if mismatch else 'PASS'} reduced={reduced} "
          f"images={len(a)} mismatches={mismatch}")
    return bool(mismatch)


def compare_atlases(before, after):
    reduced, a, b = capture_pair(before, after, native=False)
    fields = ("fill_atlas", "edge_atlas", "subjects")
    mismatch = [name for name in sorted(a) if any(a[name].get(key) != b[name].get(key) for key in fields)]
    empty = [name for name in sorted(a) if not a[name]["fill_atlas"] or not a[name]["edge_atlas"]]
    result = "FAIL" if mismatch or empty else "PASS"
    print(f"PERF175 HEADLESS ATLASES {result} reduced={reduced} cases={len(a)} mismatches={mismatch} empty={empty}")
    return bool(mismatch or empty)


def ms(value):
    return round(value / 1000, 3) if value is not None else None


def ranked_frames(record):
    return [{"step": row["door_step"], "room": row["room"], "wall_ms": ms(row["wall_us"]),
             "process_ms": ms(row["process_us"]), "draw_ms": ms(row["draw_us"]),
             "spans_ms": [(span["name"], span["site"], ms(span["us"])) for span in
                          sorted(row["spans"], key=lambda span: span["us"], reverse=True)[:5]]}
            for row in record["top5"]]


def compare_series(path):
    for pair in range(1, 4):
        for case in CASES:
            a, b = (read(path / f"pair-{pair}-{arm}", case) for arm in ("before", "after"))
            if not all(run["native"] and run["metal_bundle"] for run in (a, b)):
                raise ValueError("Paired series requires native runs in fresh Metal bundles")
            if a["source_sha256"] == b["source_sha256"]:
                raise ValueError("Before and after used the same occlusion source")
            for arm in ("cold", "warm"):
                for beat, prior in a["cases"][arm].items():
                    if not isinstance(prior, dict):
                        continue
                    current = b["cases"][arm][beat]
                    # Report all other ranked frame intervals separately from
                    # animation-step and room/preview/Begin submission frames.
                    def other(row):
                        return not (row["door_step"] >= 0 and row["door_step_changed"]) and not row["builds"]
                    old_other = sorted((row["wall_us"] for row in prior["frames"] if other(row)), reverse=True)
                    new_other = sorted((row["wall_us"] for row in current["frames"] if other(row)), reverse=True)
                    print(json.dumps({
                        "pair": pair, "trial": arm, "case": case, "beat": beat,
                        "before_top5": ranked_frames(prior), "after_top5": ranked_frames(current),
                        "before_counts": prior["counts"], "after_counts": current["counts"],
                        "before_frames": len(prior["frames"]), "after_frames": len(current["frames"]),
                        "other_ranked_intervals_slower": sum(new > old for old, new in zip(old_other, new_other)),
                        "before_unfocused": sum(row["focused"] is False for row in prior["frames"]),
                        "after_unfocused": sum(row["focused"] is False for row in current["frames"]),
                    }))
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--pixels", nargs=2, type=Path, metavar=("BEFORE", "AFTER"))
    group.add_argument("--atlas-bytes", nargs=2, type=Path, metavar=("BEFORE", "AFTER"))
    group.add_argument("--series", type=Path)
    args = parser.parse_args()
    if args.pixels:
        return compare_images(*args.pixels)
    if args.atlas_bytes:
        return compare_atlases(*args.atlas_bytes)
    return compare_series(args.series)


if __name__ == "__main__":
    raise SystemExit(main())
