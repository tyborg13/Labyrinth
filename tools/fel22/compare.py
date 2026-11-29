#!/usr/bin/env python3
"""Compare branch and control timing and the production checkpoint bytes."""
import json
import sys
from collections import defaultdict
from pathlib import Path

FRAME_TOLERANCE = 1
BEATS = {
    "card launch and hold", "card departure lead", "card flight to pile",
    "action", "caption shown", "unit move", "attack wind-up", "contact",
    "camera move", "hit stop", "floating feedback", "number on screen",
    "number fade starts", "feedback deadline", "defeated body held",
    "death in displayed state", "death animation", "defeat playback",
    "surface effect", "ground state changed", "post-action settle",
    "turn-order rail", "hand draw",
}


def actions(path):
    return {row["id"]: row for row in json.loads(Path(path).read_text())["actions"]}


def starts(row):
    result = defaultdict(list)
    for beat in row["timeline"]:
        if beat["type"] in BEATS:
            result[beat["type"]].append(int(beat["frame"]))
    return result


def main():
    baseline, branch = map(actions, sys.argv[1:])
    failures = 0
    checkpoint_matches = 0
    if set(baseline) != set(branch):
        raise ValueError("action IDs differ between takes")
    for action, candidate in branch.items():
        control = baseline[action]
        diffs = []
        if not candidate["checkpoint_sha"] or control["checkpoint_sha"] != candidate["checkpoint_sha"]:
            diffs.append("checkpoint")
        else:
            checkpoint_matches += 1
        if not candidate["outcome"]["evidence"] or candidate["outcome"] != control["outcome"]:
            diffs.append("action outcome")
        if abs(candidate["first_feedback_frame"] - control["first_feedback_frame"]) > FRAME_TOLERANCE:
            diffs.append("first feedback")
        original, after = starts(control), starts(candidate)
        for beat in sorted(original.keys() | after.keys()):
            a, b = original[beat], after[beat]
            if len(a) != len(b) or any(abs(x - y) > FRAME_TOLERANCE for x, y in zip(a, b)):
                diffs.append(beat)
        failures += bool(diffs)
        print(f"FEL22 PARITY {action} {'FAIL ' + ', '.join(diffs) if diffs else 'PASS'}")
    print(f"FEL22 PARITY DONE actions={len(branch)} failures={failures} checkpoint_matches={checkpoint_matches}")
    return bool(failures)


if __name__ == "__main__":
    sys.exit(main())
