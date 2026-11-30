#!/usr/bin/env python3
"""Compare live dragon placements with their approved parent and hud-05."""

import argparse
import json
import math
from pathlib import Path
import re

from verify import hud_overlap


DRAGONS = ("noctyrax", "vyraketh", "tharokh", "iskaldra", "vaeloryx", "zekarion")
VIEWS = ("front_l", "front_r", "rear_l", "rear_r")
RECT_PRINT_TOLERANCE = 0.0005


def load(directory, receipt):
    return json.loads((directory / f"{receipt}.json").read_text())


def rect_components(rect):
    return tuple(map(float, re.findall(r"-?\d+(?:\.\d+)?", rect)))


def compare(directory):
    before = load(directory, "parent-hud-live")
    after = load(directory, "merged-hud-live")
    if before["fixture"] != after["fixture"]:
        raise SystemExit("Noctyrax overlap receipts use different fixtures.")
    painted_before, painted_after = (hud_overlap(study["fight"]["front_r"], True)
                                     for study in (before, after))
    scaled_clearance = after["fight"]["front_r"]["expected_clearance"]
    passed = painted_after < painted_before
    for dragon in DRAGONS:
        branch = load(directory, f"merged-{dragon}")
        parent = load(directory, f"parent-{dragon}")
        hud = load(directory, f"hud-{dragon}") if dragon != "vyraketh" else None
        receipts = (branch, parent) if hud is None else (branch, parent, hud)
        if any(row["dragon"] != dragon or row["fixture"] != branch["fixture"]
               or set(row["views"]) != set(VIEWS) for row in receipts):
            raise SystemExit(f"{dragon}: inconsistent fixture or facing coverage")
        for view in VIEWS:
            facing, reflection = view.split("_")
            baseline, actual = parent["views"][view], branch["views"][view]
            differences = {key for key in baseline.keys() | actual.keys()
                           if key not in baseline or key not in actual or baseline[key] != actual[key]}
            tag = f"DRR23 PARITY dragon={dragon} view={facing} reflection={reflection}"
            detail = ""
            if view == "front_r" and hud is not None:
                reference = hud["views"][view]["clearance"]
                current = actual["clearance"]
                if dragon == "noctyrax":
                    measured = rect_components(current)
                    hud_matches = len(measured) == 4 and all(
                        math.isclose(x, y, rel_tol=0, abs_tol=RECT_PRINT_TOLERANCE)
                        for x, y in zip(measured, scaled_clearance))
                    detail = (f" hud-05={reference} hud-05_at_2.93="
                              f"{scaled_clearance} merged={current}")
                else:
                    hud_matches = current == reference
                    detail = f" hud-05={reference} merged={current}"
                allowed = hud_matches and differences <= {"clearance"}
            else:
                allowed = not differences
            verdict = "DIFF" if differences or not allowed else "MATCH"
            if differences:
                detail += f" fields={','.join(sorted(differences))}"
            if not allowed:
                detail += " UNEXPECTED"
            elif differences:
                detail += " allowed=hud-05"
            print(f"{tag} {verdict}{detail}")
            if not allowed:
                for key in sorted(differences):
                    print(f"  {key}: {baseline.get(key)} -> {actual.get(key)}")
            passed &= allowed
    print("DRR23 HUD_REFLECT noctyrax reflected_front painted_texels_under_intent "
          f"before={painted_before} after={painted_after}")
    return 0 if passed else 1


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    raise SystemExit(compare(parser.parse_args().directory))
