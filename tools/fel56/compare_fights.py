#!/usr/bin/env python3
"""Compare the release and working-tree fight reports emitted by fight_probe.gd."""

import argparse
from itertools import zip_longest
import json
from pathlib import Path


MORTAR = "slag_mortar"
RELEASE_TITLES = {
    "lob_slag": "Lob Slag next turn · 5 / 3",
    "slag_lands": "Lob Slag · 5 / 3",
}
EXPECTED_TITLE = "Slag Mortar: Lob Slag"
ROUNDS = 3


def load_report(path: Path) -> dict:
    report = json.loads(path.read_text(encoding="utf-8"))
    if report["errors"] or report["rounds"] != ROUNDS:
        raise SystemExit(f"Incomplete fight {path}: {report['errors']}")
    return report


def compare(release: dict, branch: dict) -> bool:
    for label, report, expected in (
        ("RELEASE", release, RELEASE_TITLES),
        ("BRANCH", branch, dict.fromkeys(RELEASE_TITLES, EXPECTED_TITLE)),
    ):
        print(f"FEL56 {label}")
        lob_rows = []
        for row in report["titles"]:
            print(f"FEL56 TITLE actor={row['actor']} intent={row['intent']} title={json.dumps(row['title'], ensure_ascii=False)}")
            if row["actor"] == MORTAR and row["intent"] in expected:
                lob_rows.append(row)
        if (
            {row["intent"] for row in lob_rows} != expected.keys()
            or any(row["title"] != expected[row["intent"]] or not row["geometry"] for row in lob_rows)
        ):
            raise SystemExit(f"{label} did not show the expected title and geometry for both lob intents")

    release_others, branch_others = (
        [row for row in report["titles"] if row["actor"] != MORTAR or row["intent"] not in RELEASE_TITLES]
        for report in (release, branch)
    )
    other_changes = sum(before != after for before, after in zip_longest(release_others, branch_others))
    print(f"FEL56 OTHERS changed={other_changes}")

    # Keep the positions of the Mortar's step and title records in the fight.
    geometry_rows = [
        [
            (index, {key: value for key, value in row.items() if key != "title"})
            for index, row in enumerate(report["titles"])
            if row["actor"] == MORTAR
        ]
        for report in (release, branch)
    ]
    step_pairs = list(zip_longest(release["mortar_steps"], branch["mortar_steps"]))
    same = sum(before == after for before, after in step_pairs)
    changed = len(step_pairs) - same
    changed += sum(before != after for before, after in zip_longest(*geometry_rows))
    print(f"FEL56 GEOMETRY same={same} changed={changed}")
    return bool(release_others and release["mismatches"] and branch["mismatches"] == 0 and same and not (other_changes or changed))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("release", type=Path)
    parser.add_argument("branch", type=Path)
    args = parser.parse_args()
    return 0 if compare(load_report(args.release), load_report(args.branch)) else 1


if __name__ == "__main__":
    raise SystemExit(main())
