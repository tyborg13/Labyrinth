#!/usr/bin/env python3
"""Compare all four matched fight projections for each dragon."""
import json
from pathlib import Path
import sys

DRAGONS = ("vyraketh", "tharokh", "vaeloryx", "iskaldra", "zekarion", "noctyrax")
VIEWS = ("front_l", "front_r", "rear_l", "rear_r")


def compare(directory):
    matched = True
    for dragon in DRAGONS:
        parent = json.loads((directory / f"parent-{dragon}.json").read_text())
        merged = json.loads((directory / f"merged-{dragon}.json").read_text())
        same_fixture = parent["fixture"] == merged["fixture"] and parent["dragon"] == merged["dragon"] == dragon
        for view in VIEWS:
            expected = parent["views"][view]
            actual = merged["views"][view]
            same = same_fixture and expected == actual
            matched &= same
            facing, reflection = view.split("_")
            print(f"DRR24 PARITY dragon={dragon} view={facing} reflection={reflection} {'MATCH' if same else 'DIFF'}")
            if not same:
                changed = sorted(key for key in expected.keys() | actual.keys() if expected.get(key) != actual.get(key))
                print(f"  fixture_match={same_fixture} changed={','.join(changed)}")
    return matched


if __name__ == "__main__":
    sys.exit(not compare(Path(sys.argv[1])))
