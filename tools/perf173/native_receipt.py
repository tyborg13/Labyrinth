#!/usr/bin/env python3
"""Apply the perf-173 native gates to the receipts of the director's run."""

import argparse
import json
from pathlib import Path
import statistics
import sys


def read(path):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError) as error:
        print(f"{path}: {error}")
        return None


def check_room_entry(root):
    passed = True
    visible = {"before": [], "after": []}
    for pair in range(1, 6):
        for arm in ("before", "after"):
            path = root / "room-entry" / f"pair-{pair}-{arm}" / arm / "run-1" / "receipt.json"
            run = read(path)
            if not run or not run["native"] or not run["metal_bundle"]:
                passed = False
                continue
            phases = run["trials"]["cold"]
            cover_us = max(phases[name]["longest_by_visibility_us"].get("loading_cover", 0)
                           for name in ("cover", "entry"))
            board_us = max(phases[name]["longest_by_visibility_us"].get("board_visible", 0)
                           for name in ("cover", "entry"))
            visible[arm].append(board_us)
            passed &= cover_us > 0 and board_us > 0
            print(f"room-entry pair {pair} {arm}: cover {cover_us / 1000:.3f} ms, "
                  f"visible board {board_us / 1000:.3f} ms")
            for name in ("title", "cover", "entry"):
                for frame in phases[name]["compilation_frames"]:
                    print(f"  {frame['phase']} {frame['visibility']} frame {frame['frame']}: "
                          f"{frame['count']} canvas compiles")
                    if frame['visibility'] == "board_visible":
                        for recipe in frame["prewarm_submissions"]:
                            print(f"    visible prewarm submission: {recipe}")
    if all(visible.values()):
        for arm, values in visible.items():
            print(f"room-entry {arm} visible board: median tail {statistics.median(values) / 1000:.3f} ms, "
                  f"maximum tail {max(values) / 1000:.3f} ms")
    return passed


def check(root):
    passed = True
    for series in ("true-cold", "dev"):
        for pair in range(1, 4):
            for arm in ("before", "after"):
                path = root / series / f"pair-{pair}-{arm}" / "receipt.json"
                run = read(path)
                if not run:
                    passed = False
                    continue
                beat = run["trials"]["cold"]["pass"]
                zero = (beat["canvas_pipelines"] == 0 and beat["texture_delta_frames"] == 0
                        and beat["unknown_texture_delta_frames"] == 0
                        and not beat["new_shader_cache_files"])
                isolated = run["native"] and (series != "true-cold" or bool(run["metal_bundle"]))
                baseline_first_use = (beat["canvas_pipelines"] > 0 and beat["texture_delta_frames"] > 0
                                      and (series != "true-cold" or bool(beat["new_shader_cache_files"])))
                meets_gate = isolated and (zero if arm == "after" else baseline_first_use)
                print(f"{series} pair {pair} {arm}: {'PASS' if meets_gate else 'FAIL'} "
                      f"({beat['canvas_pipelines']} compiles, "
                      f"{beat['texture_delta_frames']} nonzero texture-memory samples, "
                      f"{beat['unknown_texture_delta_frames']} unavailable samples, "
                      f"{len(beat['new_shader_cache_files'])} new Godot cache files)")
                for cache_file in beat["new_shader_cache_files"]:
                    print(f"  shader_cache/{cache_file}")
                passed &= meets_gate
    rooms = check_room_entry(root)
    return 0 if passed and rooms else 1


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    sys.exit(check(parser.parse_args().output))
