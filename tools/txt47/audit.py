#!/usr/bin/env python3
"""Compare live txt-47 transcripts with the protected txt-46 snapshot."""
from __future__ import annotations

import argparse
from collections import Counter
import csv
import json
from pathlib import Path
import re
import sys

UNIT = Path(__file__).resolve().parent
TXT46 = UNIT.parent / "txt46"
sys.path.insert(0, str(TXT46))
from report import FINDINGS, read_census, table

DIAGRAM = re.compile(r"⟦diagram:[^⟧]+⟧")
EMPTY_SEGMENT = re.compile(r"^\s*·|·\s*$|·\s*·")

def findings(rows, selections):
    counts = Counter()
    for selection in selections:
        locations = {
            (row["surface"], row["id"], row["text"])
            for row in rows
            if re.fullmatch(selection.ids, row["id"])
            and re.fullmatch(selection.surfaces, row["surface"])
            and re.search(selection.text, row["text"])
        }
        counts.update((selection, surface, source) for surface, source, _ in locations)
    return counts


def move_rows(rows):
    return {
        (row["surface"], row["id"], row["text"])
        for row in rows
        if row["surface"] in ("Enemy move rows", "Enemy intent rows",
                              "Pre-battle Known Moves", "Pre-battle move pop-up", "Enemy intent pop-up")
        or (row["surface"] == "Grimoire" and row["id"].startswith("enemy:"))
    }

def check_move_rows(rows, moves):
    for surface, source, text in sorted(moves):
        if EMPTY_SEGMENT.search(DIAGRAM.sub("", text)):
            raise SystemExit(f"Empty move segment on {surface} for {source}: {text}")
    enemy_data = json.loads((UNIT.parents[1] / "data" / "enemies.json").read_text(encoding="utf-8"))
    book_rows = {(row["id"], row["text"]) for row in rows if row["surface"] == "Grimoire"}
    known_moves = {source for surface, source, _ in moves if surface == "Pre-battle Known Moves"}
    authored = 0
    for enemy, definition in enemy_data.items():
        for move in definition.get("intents", []):
            authored += 1
            source = f"{enemy}/{move['id']}"
            if (f"enemy:{enemy}", move["name"]) not in book_rows:
                raise SystemExit(f"Missing Grimoire move: {source}")
            # Wick Shade's Snuff needs a lit brazier, absent from the
            # depth-one Known Moves census. Its Grimoire row is included.
            if source not in known_moves and source != "wick_shade/snuff":
                raise SystemExit(f"Missing Known Moves row: {source}")
    guardians = sum(bool(definition.get("guardian")) for definition in enemy_data.values())
    return f"{authored} catalog moves across {len(enemy_data)} enemies including {guardians} Guardians. No empty segments."


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    parser.add_argument("--previous", type=Path, help="Compare move rows and new findings to a more recent round")
    args = parser.parse_args()
    with (TXT46 / "census.tsv").open(encoding="utf-8", newline="") as source:
        snapshot = list(csv.DictReader(source, delimiter="\t"))
    before, after = (read_census(path.read_text(encoding="utf-8")) for path in (args.before, args.after))
    previous = read_census(args.previous.read_text(encoding="utf-8")) if args.previous else before
    lines = [
        "# txt-47 wording audit",
        "",
        "The live baseline includes the director's data commit. The txt-46 snapshot predates it.",
        "",
        table("Finding kind", "txt-46", "txt-47 before scripts", "txt-47 after"),
        table("---", "---:", "---:", "---:"),
    ]
    for kind, selections in FINDINGS.items():
        original, baseline, current = (findings(rows, selections) for rows in (snapshot, before, after))
        prior = findings(previous, selections)
        if current - prior:
            raise SystemExit(f"New {kind} findings: {current - prior}")
        counts = [sum(counter.values()) for counter in (original, baseline, current)]
        lines.append(table(kind, *counts))
        print(f"TXT47 {kind}: {counts[0]} -> {counts[1]} -> {counts[2]}")
    lines.extend([
        "",
        f"Census records: {len(snapshot)} -> {len(before)} -> {len(after)}.",
        "",
        "No new match for the txt-46 finding selectors. The protected report driver stops at the first",
        "zero-match selector (Board occupancy wording). This comparison counts zero matches as resolved",
        "and matches the selectors directly, independently of their historical comparison quotes.",
        "",
        "The old active-Rite duration template is gone. Tailwinds' separate Movement and Move findings",
        "remain wherever the unchanged card description is displayed. The Shatterstorm separator defect",
        "is gone. Its two “removes all Crystal Mantle” findings remain because the brief retains that copy.",
        "The census records the Grimoire's visible card widget. The surface probe separately checks the",
        "Grimoire library's compact and full Rite entry bodies.",
        "",
        "## Enemy and Guardian move rows with changed text",
        "",
    ])
    coverage = check_move_rows(after, move_rows(after))
    print("TXT47 MOVE COVERAGE PASS: " + coverage)
    if args.previous:
        lines.extend(["Compared with the previous round. The Grimoire census transcribes the text around",
                      "inline graphics. The surface probe verifies Whiteout Lance's cross after Melee 6.", ""])
    lines.extend([coverage, "", table("Surface", "Source", "Before", "After"),
                  table("---", "---", "---", "---")])
    old_moves, new_moves = move_rows(previous), move_rows(after)
    removed, added = old_moves - new_moves, new_moves - old_moves
    for surface, source, old_text in sorted(removed):
        matches = [(view, key, copy) for view, key, copy in added if (view, key) == (surface, source)]
        if len(matches) != 1:
            raise SystemExit(f"Cannot pair changed move row: {(surface, source, old_text)}")
        new_row = matches[0]
        added.remove(new_row)
        lines.append(table(surface, source, old_text, new_row[2]))
    if added:
        raise SystemExit(f"Unpaired new move rows: {sorted(added)}")
    (UNIT / "audit.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"TXT47 AUDIT PASS: {len(snapshot)} -> {len(before)} -> {len(after)} census rows, no new selector matches, {len(removed)} changed move rows")


if __name__ == "__main__":
    main()
