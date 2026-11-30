#!/usr/bin/env python3
"""Compare two headless runs of the same fel-60 RunScene fixture."""

import json
import statistics
import sys
from collections import Counter
from pathlib import Path


def badge_key(badge):
    return (tuple(badge["anchor"]), badge["number"], badge["tooltip"], badge["hover_regions"])


def compare(release, branch):
    base = release["regression"]
    fixed = branch["regression"]
    assert (base["tile"], base["cell"]) == (fixed["tile"], fixed["cell"])
    assert (base["outline"], base["badge"], fixed["outline"], fixed["badge"]) == (0, 1, 0, 0)
    assert base["chip"]["hover_regions"] == 2 and not fixed["chip"]
    assert (base["live_hover_regions"], fixed["live_hover_regions"]) == (2, 0)
    assert [badge_key(b) for b in base["badges"] if b != base["chip"]] == [
        badge_key(b) for b in fixed["badges"]
    ]
    x, y = fixed["tile"]
    print(f"FEL60 OFF_FLOOR mark=lob tile={x},{y} cell={fixed['cell']} outline=0 badge=0 "
          f"base={release['git_head'][:10]}:badge=1 branch=working-tree:badge=0")
    assert release["hero_floor_cells"] == branch["hero_floor_cells"] > 0
    assert release["rendered_tile_ids"] == branch["rendered_tile_ids"]

    for kind, before_rows in release["sweep"].items():
        after_rows = branch["sweep"][kind]
        assert [r["hero"] for r in before_rows] == [r["hero"] for r in after_rows]
        same = removed = other = without_outline = 0
        for before, after in zip(before_rows, after_rows):
            old = Counter(badge_key(badge) for badge in before["badges"])
            new = Counter(badge_key(badge) for badge in after["badges"])
            same += sum((old & new).values())
            deleted = old - new
            for badge in before["badges"]:
                key = badge_key(badge)
                if deleted[key] <= 0:
                    continue
                deleted[key] -= 1
                if badge["cell"] in ("wall", "door", "void", "empty", "") and not badge["outline_cell"]:
                    removed += 1
                else:
                    other += 1
            other += sum((new - old).values())
            without_outline += sum(not badge["outline_cell"] for badge in after["badges"])
        groups = sum(len(row["badges"]) for row in before_rows)
        print(f"FEL60 SWEEP mark={kind} groups={groups} same={same} "
              f"removed_off_floor={removed} other_changes={other} badge_without_outline={without_outline}")
        assert not other and not without_outline, kind

    assert branch["interior_cell_eligibility"] == {
        "stone": True, "wall": True, "pillar": True, "door": True,
        "void": False, "empty": False, "": False,
    }
    paired = "paired_release_groups_usec_per_call" in branch
    timings = [
        branch.get("paired_release_groups_usec_per_call", release["groups_usec_per_call"]),
        branch["groups_usec_per_call"],
    ]
    base_usec, branch_usec = (statistics.median(samples) for samples in timings)
    print("FEL60 COST groups_us_per_call "
          f"base={base_usec:.3f} [{min(timings[0]):.3f},{max(timings[0]):.3f}] "
          f"branch={branch_usec:.3f} [{min(timings[1]):.3f},{max(timings[1]):.3f}] paired={int(paired)}")


if __name__ == "__main__":
    compare(*(json.loads(Path(path).read_text()) for path in sys.argv[1:]))
