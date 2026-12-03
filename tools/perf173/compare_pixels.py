#!/usr/bin/env python3
"""Verify six distinct 1920x1080 rendered Fire frames at matched capture ticks."""

import argparse
import hashlib
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from visual_probe_runner import decode_png

SIZE = (1920, 1080)
COUNT = 6


def frames_in(directory: Path, dry: bool = False):
    receipt = json.loads((directory / "receipt.json").read_text())
    frames = receipt["capture_frames"]
    if len(frames) != COUNT or (not dry and (not receipt["capture"] or not receipt["native"])):
        raise ValueError(f"{directory}: requires six {'planned' if dry else 'native'} capture samples")
    ticks = [frame["tick"] for frame in frames]
    if sorted(set(ticks)) != ticks:
        raise ValueError(f"{directory}: capture ticks did not advance")
    return receipt["reduced_motion"], frames


def pixel_count(a, b):
    channels = a["channels"]
    return sum(
        row_a[i:i + channels] != row_b[i:i + channels]
        for row_a, row_b in zip(a["rows"], b["rows"]) if row_a != row_b
        for i in range(0, len(row_a), channels)
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    parser.add_argument("--self-check", action="store_true", help="require identical PNG bytes from repeated capture of one arm")
    parser.add_argument("--clock-only", action="store_true", help="compare headless capture tick and effect receipts")
    args = parser.parse_args()
    if args.clock_only:
        equal = frames_in(args.before, dry=True) == frames_in(args.after, dry=True)
        print(f"PERF173 CAPTURE CLOCK SELF-CHECK: {'PASS' if equal else 'FAIL'}")
        return 0 if equal else 1
    passed = True
    same_time = frames_in(args.before) == frames_in(args.after)
    if not same_time:
        print("PERF173 CAPTURE TIMES: DIFFER")
        passed = False
    a_hashes, b_hashes = set(), set()
    for i in range(COUNT):
        name = f"fire-{i:02d}.png"
        path_a = args.before / name
        path_b = args.after / name
        a, b = decode_png(path_a), decode_png(path_b)
        if any((image["width"], image["height"]) != SIZE for image in (a, b)):
            raise ValueError(f"{name}: expected {SIZE}")
        if a["color_type"] != b["color_type"]:
            raise ValueError(f"{name}: frame encodings differ")
        a_hashes.add(hashlib.sha256(b"".join(a["rows"])).digest())
        b_hashes.add(hashlib.sha256(b"".join(b["rows"])).digest())
        different = pixel_count(a, b)
        bytes_match = path_a.read_bytes() == path_b.read_bytes() if args.self_check else None
        passed &= different == 0 and bytes_match is not False
        suffix = f", PNG bytes {'match' if bytes_match else 'differ'}" if args.self_check else ""
        print(f"{name}: {different} differing pixels{suffix}")
    if len(a_hashes) != COUNT or len(b_hashes) != COUNT:
        print(f"PERF173 ADVANCING FRAMES: FAIL ({len(a_hashes)} and {len(b_hashes)} unique)")
        passed = False
    mode = "CAPTURE SELF-CHECK" if args.self_check else "PIXEL IDENTITY"
    print(f"PERF173 {mode}: {'PASS' if passed else 'FAIL'}")
    return 0 if passed else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (ValueError, OSError, KeyError) as error:
        sys.exit(str(error))
