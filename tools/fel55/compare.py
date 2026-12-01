#!/usr/bin/env python3
"""Compare the release and branch fixtures in presentation order."""
import argparse
import json
from pathlib import Path
import re
import subprocess


METRICS = ("title_overlap", "max_frame_step_px", "covered")
RELEASE = "7987214c2"


def release_file(path):
    return subprocess.check_output(["git", "show", f"{RELEASE}:{path}"]).decode()


def same_caption_source():
    scrim = Path("scripts/action_caption_scrim.gd")
    if scrim.read_text() != release_file(scrim.as_posix()):
        return False
    scene = Path("scripts/run_scene.gd")
    local, release = scene.read_text(), release_file(scene.as_posix())
    for name in ("_apply_style", "_set_action_banner", "_layout_action_banner"):
        pattern = rf"^func {name}\(.*?(?=^func |\Z)"
        if re.search(pattern, local, re.M | re.S).group() != re.search(pattern, release, re.M | re.S).group():
            return False
    return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("release", type=Path)
    parser.add_argument("branch", type=Path)
    args = parser.parse_args()
    failed = False
    identical_rects = True
    identical_pixel_traces = True
    pixels = []
    for fixture in ("storm", "roc", "t3melee"):
        before, after = [
            json.loads((directory / fixture / f"{fixture}.json").read_text())["fel55"]
            for directory in (args.release, args.branch)
        ]
        same_trace = before["title_trace"] == after["title_trace"]
        identical_rects &= same_trace
        pixels.extend((before["title_pixels"], after["title_pixels"]))
        if before["title_pixels"] is not None and after["title_pixels"] is not None:
            same_pixels = bool(before["title_pixel_trace"]) and before["title_pixel_trace"] == after["title_pixel_trace"]
            identical_pixel_traces &= same_pixels
            print(f"FEL55 TITLE fixture={fixture} readback_identical={'PASS' if same_pixels else 'FAIL'}")
        print(f"FEL55 TITLE fixture={fixture} geometry_identical={'PASS' if same_trace else 'FAIL'}")
        release, branch = before["callouts"], after["callouts"]
        if not release or not branch:
            print(f"FEL55 NO CALLOUT fixture={fixture} release={len(release)} branch={len(branch)}")
        if [row["key"] for row in release] != [row["key"] for row in branch]:
            print(f"FEL55 SEQUENCE MISMATCH fixture={fixture}")
            failed = True
            continue
        for old, new in zip(release, branch):
            reason = new["key"][1]
            metrics = " ".join(f"{key}={old[key]:.3f}->{new[key]:.3f}" if key == "max_frame_step_px"
                               else f"{key}={old[key]}->{new[key]}" for key in METRICS)
            clamps = new["clamps"]
            gap, centre = new["above_gap_px"], new["centre_dx_px"]
            print(f"FEL55 PLACE fixture={fixture} reason={reason} frames={new['frames']} {metrics} "
                  f"above_gap_px={gap:.3f} centre_dx_px={centre:.3f} clamp={clamps[-1] if clamps else 'none'}")
            if clamps:
                print(f"FEL55 CLAMP fixture={fixture} actor={new['key'][0]} reason={reason} edges={'+'.join(clamps)}")
            failed |= any(new[key] != 0 for key in METRICS)
            if not clamps:
                failed |= abs(gap - 6.0) > 0.001 or abs(centre) > 1.0
    source = same_caption_source()
    failed |= not source or not identical_rects
    if all(value is not None for value in pixels):
        title_pass = source and identical_rects and identical_pixel_traces and all(pixels)
        print(f"FEL55 TITLE release_identical={'PASS' if title_pass else 'FAIL'}")
        failed |= not title_pass
    else:
        print(f"FEL55 TITLE release_source={'PASS' if source else 'FAIL'} pixels=PENDING_NATIVE")
    print(f"FEL55 REGRESSION {'FAIL' if failed else 'PASS'}")
    return int(failed)


if __name__ == "__main__":
    raise SystemExit(main())
