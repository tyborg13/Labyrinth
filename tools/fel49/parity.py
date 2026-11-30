#!/usr/bin/env python3
"""Compare fixed-clock RunScene notice traces against release 8cdd8bc50."""

import argparse
import json
import re
from pathlib import Path

FPS = 20
GRIMOIRE = re.compile(r"^Added .+ to the Grimoire\.$")
SCENARIOS = (
    "gear_victory", "idle_block", "opening_block", "room_notice_change",
    "slow_reveal", "continue_entered", "debug_boss", "cancelled_fade",
    "death_before_slot", "waiting_merge", "dragon_reward_continue",
    "destination_save_failure",
)


def traces(path):
    data = {}
    for line in path.read_text().splitlines():
        if line.startswith("FEL49 TRACE "):
            row = json.loads(line.removeprefix("FEL49 TRACE "))
            name = row["scenario"]
            if name in data:
                raise ValueError(f"Duplicate parity scenario {name} in {path}")
            data[name] = row
    if tuple(data) != SCENARIOS:
        raise ValueError(f"Incomplete or unexpected parity run in {path}: {tuple(data)}")
    return data


def has_grimoire(samples):
    return any(GRIMOIRE.fullmatch(line) for row in samples for line in row["text"].splitlines())


def ordinary(row):
    text = "\n".join(line for line in row["text"].splitlines() if not GRIMOIRE.fullmatch(line))
    return row["t"], row["at"], text, row["alpha"] if text else 0.0, row["cover"]


def timeline(side, samples):
    previous = None
    for row in samples:
        text = row["text"].replace("\n", "|")
        state = (text, row["alpha"], row["cover"])
        if state != previous or row["at"]:
            print(f"  {side} t={row['t'] / FPS:.2f} alpha={row['alpha']:.4f} "
                  f"cover={row['cover']:.4f} text={text!r} {row['at']}")
        previous = state


def compare(base, branch):
    failed = False
    for name in SCENARIOS:
        reference = base[name]["samples"]
        trial = branch[name]["samples"]
        match = bool(reference and trial) and [ordinary(row) for row in reference] == [ordinary(row) for row in trial]
        shown = has_grimoire(trial)
        ok = match and base[name]["ready"] and branch[name]["ready"] and not has_grimoire(reference) and not shown
        print(f"FEL49 PARITY scenario={name} other_lines={'MATCH' if match else 'DIFF'} "
              f"grimoire_shown={str(shown).lower()} {'PASS' if ok else 'FAIL'}")
        if not ok:
            failed = True
            print(f"  release_ready={base[name]['ready']} branch_ready={branch[name]['ready']}")
            timeline("release", reference)
            timeline("branch", trial)
    return 1 if failed else 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", type=Path)
    parser.add_argument("branch", type=Path)
    options = parser.parse_args()
    raise SystemExit(compare(traces(options.base), traces(options.branch)))
