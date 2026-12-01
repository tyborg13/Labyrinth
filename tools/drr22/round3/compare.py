#!/usr/bin/env python3
"""Compare fixed-fixture fight receipts against the two merge parents."""

import argparse
import json
from pathlib import Path

DRAGONS = ("vaeloryx", "noctyrax", "vyraketh", "zekarion", "tharokh", "iskaldra")
VIEWS = ("front_l", "front_r", "rear_l", "rear_r")


def load(directory, side, dragon):
    return json.loads((directory / f"{side}-{dragon}.json").read_text())


def compare(directory):
    passed = True
    for dragon in DRAGONS:
        parents = load(directory, "parent", dragon)
        merged = load(directory, "merged", dragon)
        if (not parents["fixture"] or parents["fixture"] != merged["fixture"]
                or any(data["dragon"] != dragon or set(data["views"]) != set(VIEWS)
                       for data in (parents, merged))):
            raise SystemExit(f"{dragon}: inconsistent fixture or facing coverage")
        for view in VIEWS:
            facing, reflection = view.split("_")
            before, after = (data["views"][view] for data in (parents, merged))
            differences = [key for key in sorted(before.keys() | after.keys())
                           if before.get(key) != after.get(key)]
            detail = ""
            if dragon == "vaeloryx" and view == "front_r":
                old = before.get("painted_texels_under_intent", -1)
                new = after.get("painted_texels_under_intent", -1)
                detail = f" painted_texels_under_intent_before={old} after={new}"
                if min(old, new) < 0:
                    differences.append("missing_expanded_intent_witness")
            print(f"DRR22 PARITY dragon={dragon} view={facing} reflection={reflection} "
                  f"{'DIFF' if differences else 'MATCH'}{detail}")
            for key in differences:
                print(f"  {key}: {before.get(key)} -> {after.get(key)}")
            passed &= not differences
    return 0 if passed else 1


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    raise SystemExit(compare(parser.parse_args().directory))
