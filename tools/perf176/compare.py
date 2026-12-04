#!/usr/bin/env python3
"""Compare perf-176 timing and occlusion identity receipts."""

import argparse
import importlib.util
import json
from pathlib import Path
from statistics import median
import sys

sys.dont_write_bytecode = True
from run import CASES, HERE

spec = importlib.util.spec_from_file_location("perf175_compare", HERE.parent / "perf175/compare.py")
perf175 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(perf175)

PAIR_COUNT = 3
WARM_LIMIT_MS = 50
PHASE_NOISE_FLOOR_MS = 0.3
ENTRY_PROCESS_NOISE_FLOOR_MS = 1.0
WIDGET_PX = 92
PHASES = ("_collect_sources", "_fill_sources")


def phase_us(row, name):
    return sum(span["us"] for span in row["spans"] if span["name"] == name)


def count(frames, name):
    return sum(span["name"] == name for row in frames for span in row["spans"])


def entry(report, case, trial):
    beat = "pre_battle" if case == "battle" else case
    record = report["cases"][trial][beat]
    frames = record["frames"]
    if case == "door":
        entries = [row for row in frames if row["door_step"] >= 0 and row["builds"]]
    else:
        destination = report["cases"][trial]["destination"]
        entries = [row for row in frames if row["room"] == destination and row["builds"]]
    if not entries:
        raise ValueError(f"Missing {case} {trial} build frame")
    phases = max(entries, key=lambda row: sum(phase_us(row, phase) for phase in PHASES))
    wall = max(entries, key=lambda row: row["wall_us"])
    process = max((row for row in frames if row["process_us"] is not None),
                  key=lambda row: row["process_us"], default=None)
    sheet = record.get("sheet", {})
    return {
        **{phase: perf175.ms(phase_us(phases, phase)) for phase in PHASES},
        "phase_sum_ms": perf175.ms(sum(phase_us(phases, phase) for phase in PHASES)),
        "bonfire_sync_decodes": count(frames, "bonfire_sync_decode"),
        # publication.py counts loader work even when it precedes this window.
        "bonfire_prepared_hits": sheet.get("adopted", 0),
        "bonfire_fallback_crops": sheet.get("fallback_crops", 0),
        "entry_import_decode_ms": perf175.ms(phase_us(wall, "room_import_decode")),
        "entry_max_ms": perf175.ms(wall["wall_us"]),
        "entry_max_wall_frame_process_ms": perf175.ms(wall["process_us"]),
        "entry_max_process_ms": perf175.ms(process["process_us"]) if process else None,
        "entry_max_process_frame": process["frame"] if process else None,
        "entry_max_draw_ms": perf175.ms(wall["draw_us"]),
        "entry_max_frame": wall["frame"],
    }


def timings(root, native, cases, pairs):
    issues = []
    deltas = {}
    guarded = {"phase_sum_ms": PHASE_NOISE_FLOOR_MS, "entry_max_process_ms": ENTRY_PROCESS_NOISE_FLOOR_MS}
    for pair in range(1, pairs + 1):
        for case in cases:
            a, b = (perf175.read(root / f"pair-{pair}-{arm}", case) for arm in ("before", "after"))
            if any(report["native"] != native for report in (a, b)):
                raise ValueError("Renderer does not match requested comparison")
            if a["source_sha256"] == b["source_sha256"]:
                raise ValueError("Timing arms have identical occlusion source")
            if native and not all(report["metal_bundle"] for report in (a, b)):
                raise ValueError("Native timing requires fresh Metal bundles")
            for trial in ("cold", "warm"):
                left, right = (entry(report, case, trial) for report in (a, b))
                print(json.dumps({"pair": pair, "case": case, "trial": trial, "before": left, "after": right}), flush=True)
                if case != "campfire":
                    for metric in guarded:
                        if left[metric] is None or right[metric] is None:
                            issues.append(f"pair {pair} {case} {trial} missing {metric}")
                        else:
                            deltas.setdefault((case, trial, metric), []).append(right[metric] - left[metric])
                else:
                    decodes, hits = right["bonfire_sync_decodes"], right["bonfire_prepared_hits"]
                    if left["bonfire_sync_decodes"] != 2 or decodes:
                        issues.append(f"pair {pair} {trial} unexpected decode counts")
                    if native or trial == "warm":
                        if hits != 1:
                            issues.append(f"pair {pair} campfire {trial} did not adopt the loader's crop")
                        if right["phase_sum_ms"] > WARM_LIMIT_MS:
                            issues.append(f"pair {pair} campfire {trial} > {WARM_LIMIT_MS} ms")
                    elif right["phase_sum_ms"] > left["phase_sum_ms"]:
                        issues.append(f"pair {pair} campfire cold regressed")
    for (case, trial, metric), values in deltas.items():
        slowdown = round(median(values), 3)
        if len(values) == pairs and all(delta > 0 for delta in values) and slowdown > guarded[metric]:
            issues.append(f"{case} {trial} {metric} slower in every pair by median {slowdown:g} ms")
    print(f"PERF176 {'NATIVE' if native else 'HEADLESS'} TIMING {'FAIL' if issues else 'PASS'} issues={issues}")
    return bool(issues)


def image_bytes(path):
    from PIL import Image

    with Image.open(path) as capture:
        image = capture.convert("RGBA")
    if image.size != (1920, 1080):
        raise ValueError(f"Unexpected capture size for {path}: {image.size}")
    width, height = image.size
    image.paste((0, 0, 0, 0), (width - WIDGET_PX, height - WIDGET_PX, width, height))
    return image.tobytes()


def identity(before, after, native):
    # The perf-175 reader and atlas predicate cover its existing witnesses.
    # Supply the additional campfire witness to the inherited inventory check.
    expected = perf175.expected_images
    perf175.expected_images = lambda reduced: expected(reduced) | {"campfire"}
    reduced, a, b = perf175.capture_pair(before, after, native=native)
    if not native and perf175.compare_atlases(before, after):
        return True
    fields = ("fill_atlas", "edge_atlas", "subjects", "occupancy", "standing", "bonfire")
    mismatches = []
    for name in sorted(a):
        fields_differ = any(a[name].get(field) != b[name].get(field) for field in fields)
        pixels_differ = native and (image_bytes(before / "identity" / f"{name}.png")
                                    != image_bytes(after / "identity" / f"{name}.png"))
        if fields_differ or pixels_differ:
            mismatches.append(name)
    print(f"PERF176 {'RGBA AND MASKS' if native else 'CPU MASKS'} "
          f"{'FAIL' if mismatches else 'PASS'} reduced={reduced} cases={len(a)} mismatches={mismatches}")
    return bool(mismatches)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_mutually_exclusive_group(required=True)
    modes.add_argument("--series", type=Path)
    modes.add_argument("--identity", nargs=2, type=Path, metavar=("BEFORE", "AFTER"))
    parser.add_argument("--native", action="store_true")
    parser.add_argument("--case", choices=CASES)
    parser.add_argument("--pairs", type=int, default=PAIR_COUNT)
    args = parser.parse_args()
    cases = (args.case,) if args.case else CASES
    return timings(args.series, args.native, cases, args.pairs) if args.series else identity(*args.identity, args.native)


if __name__ == "__main__":
    raise SystemExit(main())
