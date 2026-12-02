#!/usr/bin/env python3
"""Export verified census records and reproduce the editorial report."""
from __future__ import annotations

import argparse
from collections import Counter
import csv
import json
from pathlib import Path
import re
import subprocess
import sys

from review import CLEARED, FINDINGS


ROOT = Path(__file__).resolve().parents[2]
UNIT = Path(__file__).resolve().parent
RUN = (
    "python3", "tools/godot_task_runner.py", "--task-id", "txt-46", "--stream", "--",
    "godot", "--headless", "--path", ".", "--script", "tools/txt46/census.gd",
)
SURFACES = (
    "Card face", "Rite card", "Item card",
    "Card keyword pop-up", "Keyword tooltip", "Status tooltip",
    "Grimoire", "Active Rite chip", "Relic", "Relic keyword pop-up",
    "Gear", "Item inspection", "Skill",
    "Event choice preview", "Event result", "Scavenger offer",
    "Scavenger keyword pop-up", "Graftwright offer", "Graftwright keyword pop-up",
    "Graftwright inspection", "Enemy intent rows", "Enemy intent pop-up",
    "Enemy move rows", "Pre-battle Known Moves", "Pre-battle move pop-up", "Battlefield rule",
)
SURFACE_ORDER = {name: index for index, name in enumerate(SURFACES)}


def read_census(log):
    rows = [json.loads(line.removeprefix("TXT46_LINE "))
            for line in log.splitlines() if line.startswith("TXT46_LINE ")]
    complete = re.findall(r"^TXT46_COMPLETE (\d+)$", log, re.MULTILINE)
    if complete != [str(len(rows))] or not rows or "SCRIPT ERROR:" in log:
        raise ValueError("Incomplete or failed headless collection")
    if {row["surface"] for row in rows} != set(SURFACES):
        raise ValueError("Missing or unexpected surfaces")
    return sorted(rows, key=row_key)


def row_key(row):
    return SURFACE_ORDER[row["surface"]], row["id"], row["text"], row["markup"]


def quote(rows, source, excerpt):
    if not any(row["id"] == source and excerpt in row["text"] for row in rows):
        raise ValueError(f"Missing census citation {source!r}: {excerpt!r}")
    return excerpt


def table(*cells):
    return "| " + " | ".join(str(cell).replace("|", r"\|").replace("\n", " ") for cell in cells) + " |"


def findings_for(rows, selections):
    findings = []
    for selection in selections:
        matching = [
            row for row in rows
            if re.fullmatch(selection.ids, row["id"])
            and re.fullmatch(selection.surfaces, row["surface"])
            and re.search(selection.text, row["text"])
        ]
        if not matching:
            raise ValueError(f"No matching rendered line for {selection.ids!r}: {selection.text!r}")
        comparison = "`NEEDS_WORDING`"
        if selection.comparison:
            source, excerpt = selection.comparison
            comparison = f"“{quote(rows, source, excerpt)}” (`{source}`)"
        # A line may have several independently reviewed problems.
        locations = {(row["surface"], row["id"], row["text"]): row for row in matching}
        findings.extend((row, selection.rule, selection.reason, comparison) for row in locations.values())
    return sorted(findings, key=lambda finding: row_key(finding[0]))


def write_report(rows):
    counts = Counter(row["surface"] for row in rows)
    groups = {kind: findings_for(rows, reviews) for kind, reviews in FINDINGS.items()}
    for kind in ("Unteached terms", "Keyword case errors", "Template drift"):
        if not any(row["id"] == "rite_of_tailwinds" and row["surface"] == "Rite card"
                   for row, *_ in groups[kind]):
            raise ValueError(f"Tailwinds missing from {kind}")
    quote(rows, "pilgrim_boots", "Gain 1 Movement each turn.")

    output = [
        "# txt-46 · Rules-text vocabulary audit",
        "",
        "Snapshot of `codex/txt-46` at `ff5d818eb`. "
        "The [census](census.tsv) includes source IDs, surfaces, visible text and source markup where the rendering path exposes it. "
        "Markers such as `⟦icon:move⟧` and `⟦diagram:cross⟧` transcribe graphics. "
        "Counts are unique rendered records per source and surface, with paragraph wrapping folded and distinct rows kept. "
        "The same wording can appear on multiple surfaces.",
        "",
        "## Reproduce",
        "",
        "```sh",
        "python3 -B tools/txt46/report.py",
        "```",
        "",
        "The report driver runs this command.",
        "",
        "```sh",
        " ".join(RUN),
        "```",
        "",
        f"`TXT46_COMPLETE {len(rows)}`",
        "",
        table("Surface", "Lines"),
        table("---", "---:"),
    ]
    output.extend(table(surface, counts[surface]) for surface in SURFACES)
    output.extend([
        table("**Total**", f"**{len(rows)}**"),
        "",
        table("Problem kind", "Findings"),
        table("---", "---:"),
    ])
    output.extend(table(kind, len(group)) for kind, group in groups.items())
    output.extend([
        "",
        "## Findings",
        "",
        "Each row identifies a single problem on one source and surface. "
        "A comparison quotes an existing in-game line or the relevant clause. "
        "`NEEDS_WORDING` marks cases with no equivalent approved line located.",
        "",
    ])
    for kind, group in groups.items():
        output.extend([
            f"### {kind}",
            "",
            table("Source ID", "Surface", "Rendered line", "Problem kind", "Guide rule and reason", "Approved comparison"),
            table("---", "---", "---", "---", "---", "---"),
        ])
        output.extend(table(f"`{row['id']}`", row["surface"], row["text"], kind,
                            f"{rule}. {reason}", comparison)
                      for row, rule, reason, comparison in group)
        output.append("")

    output.extend(["## Considered and cleared", ""])
    output.extend(f"- `{source}` · “{quote(rows, source, excerpt)}” · {reason}"
                  for source, excerpt, reason in CLEARED)
    output.extend([
        "",
        "## Why the lint passed",
        "",
        "The lint scans configured fields in the data and checks fixed banned-word lists, retired tokens and a small set of sentence patterns. "
        "Those lists omit “independent,” and the lint has no contextual rule for distinguishing the plain verb “move” from the Move keyword. "
        "The linter also does not compare equivalent rules across cards and relics.",
        "",
        "## Collection scope",
        "",
        "- Cards use the production widget's sentence plan or resolved icon-row controls. The card hover builder supplies keyword panels. "
        "Rite activation uses the live chip formatter. Gear text comes from granted-card previews and the board-pickup rule.",
        "- The export walks the catalogs for cards, items, gear, live relics and visible skills. "
        "The Scavenger uses the full eligible offer pools. Graftwright cards come from eligible same-slot donor and recipient gear. "
        "Its bench labels come from a pair per equipment slot.",
        "- Event choice and receipt wording uses the game view and event resolver with the existing ordinary and well-stocked fixtures. "
        "Creature and enemy moves use the Grimoire and battle presentation builders at base or representative depth-one values. "
        "The census samples state-dependent wording. Alternate random reward identities, saved legacy states, transient HUD forecasts, "
        "card modifiers and every possible board position or numeric value are outside the captured fixture matrix.",
        "- Flavor-only event prose and the opening creature-lore paragraph are outside the review. "
        "The census retains rule-bearing excerpts from event and creature prose.",
        "- The title-screen Grimoire fallback in this checkout assigns a missing `definition_resolver` property. "
        "The audit uses the in-run card preview builder for book pages. Title-screen layout proof is outside this report-only unit.",
        "",
    ])
    (UNIT / "report.md").write_text("\n".join(output), encoding="utf-8")
    print(f"TXT46_COMPLETE {len(rows)}")
    for surface in SURFACES:
        print(f"{surface}: {counts[surface]}")
    for kind, group in groups.items():
        print(f"{kind}: {len(group)}")
    print("TXT46_SPOT_CHECK PASS: Rite of Tailwinds term, keyword case and template drift; Pilgrim Boots comparison")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--log", type=Path, help="Read a prior task-runner transcript instead of launching Godot again")
    args = parser.parse_args()
    if args.log:
        log = args.log.read_text(encoding="utf-8")
    else:
        process = subprocess.run(RUN, cwd=ROOT, text=True, capture_output=True)
        if process.returncode:
            for line in process.stdout.splitlines():
                if not line.startswith("TXT46_LINE "):
                    print(line, file=sys.stderr)
            sys.stderr.write(process.stderr)
            return process.returncode
        log = process.stdout
    rows = read_census(log)
    write_report(rows)
    with (UNIT / "census.tsv").open("w", newline="", encoding="utf-8") as output:
        writer = csv.DictWriter(output, fieldnames=("surface", "id", "text", "markup"), delimiter="\t")
        writer.writeheader()
        writer.writerows(rows)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
