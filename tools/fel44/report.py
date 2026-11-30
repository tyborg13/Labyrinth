"""Render the ownership census and select distinct placements for native proof."""

from __future__ import annotations

from collections import Counter
from pathlib import Path
import shlex

FAR_PX = 80.0
WORST_COUNT = 6
VARIANTS = ("a", "b", "c", "d")


def totals(rows: list[dict]) -> tuple[int, int]:
    return sum(row.get("dist", 0.0) > FAR_PX for row in rows), sum(row.get("ambiguous", False) for row in rows)


def text_pair(rows: list[dict]) -> str:
    far, ambiguous = totals(rows)
    return f"{far} / {ambiguous}"


def normalize(entry: dict) -> list[dict]:
    return [dict(block, board=entry["name"], tile=sample.get("hover_tile", [-1, -1]))
            for sample in entry.get("samples", []) for block in sample.get("blocks", [])]


def worst_placements(rows: list[dict]) -> list[dict]:
    def identity(row: dict) -> tuple:
        return row["board"], row["owner"], tuple(row["body_rect"]), tuple(row["final_rect"])

    ranked = sorted(rows, key=lambda row: (-row["dist"], row["board"], row["state"] != "rest", row["state"], row["owner"]))
    placements = {}
    for row in ranked:
        placements.setdefault(identity(row), row)
    return list(placements.values())[:WORST_COUNT]


def block_line(row: dict) -> str:
    dx, dy = row["offset"]
    trace = row["trace"]
    return (f"FEL44 BLOCK board={row['board']} state={row['state']} owner={row['owner']} "
            f"offset=<{dx:.1f},{dy:.1f}> dist={row['dist']:.1f} "
            f"nearest_other={row['nearest_other']} stage={trace['stage']} blocker={trace['blocker']}")


def summary_line(board: str, rows: list[dict]) -> str:
    far, ambiguous = totals(rows)
    worst = max(rows, key=lambda row: row["dist"], default={"owner": "-", "dist": 0.0})
    return (f"FEL44 SUMMARY board={board} blocks={len(rows)} far={far} ambiguous={ambiguous} "
            f"worst=<{worst['owner']},{worst['dist']:.1f}>")


def summarize(data: dict, out: Path) -> tuple[str, list[dict]]:
    boards = data["boards"]
    per_board = {entry["name"]: normalize(entry) for entry in boards if "samples" in entry}
    rows = [row for board in per_board.values() for row in board]
    worst = worst_placements(rows)
    print(f"FEL44 RESULT boards={len(per_board)} blocks={len(rows)} far={totals(rows)[0]} ambiguous={totals(rows)[1]}")
    lines = [
        "# FEL44 Details intent ownership census", "",
        f"{len(rows)} blocks across {len(per_board)} boards or route witnesses. Each census checkpoint was measured with Details on at rest and over every visible enemy tile. The census enemy-turn shot was sampled at the frozen active-rail boundary. Smoke samples follow named witnesses from the seed-1 route.", "",
        "The release shot catalog defines the fixture inputs. Shots with the same fixture arguments share their rest and hover sweep. The full data records those shot aliases.", "",
        f"Smoke dry run: `{data['smoke_result']}`.", "",
        "Distance is the Euclidean gap between the block bounds and the production chip placer's rest silhouette bounds in screen pixels. Overlapping or touching edges have zero distance. Ambiguity requires a strictly nearer other body, including the hero. The JSON records each body within 40 px, all line rectangles and the closest other body's distance. A nearest-other key still appears when the owner is closer.", "",
        f"Full measurements, candidate-by-candidate blocker lists and replay inputs: `{out / 'census.json'}`. The production contour and the traced winner must agree. Candidates and obstacles in the trace use board coordinates, with the board-to-pixel transform recorded per sample.", "",
        "## Per-board census and what-if counts", "",
        "Cells show far (>80 px) / ambiguous. Counts include rest and hover samples independently.", "",
        "| Board | Samples | Blocks | Baseline | A | B | C | D | Worst owner / px |",
        "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |",
    ]
    for entry in boards:
        name = entry["name"]
        if name not in per_board:
            continue
        blocks = per_board[name]
        peak = max(blocks, key=lambda row: row["dist"], default={"owner": "-", "dist": 0.0})
        pairs = " | ".join(text_pair([row["variants"][key] for row in blocks]) for key in VARIANTS)
        lines.append(f"| {name} | {len(entry['samples'])} | {len(blocks)} | {text_pair(blocks)} | {pairs} | {peak['owner']} / {peak['dist']:.1f} |")
    pairs = " | ".join(text_pair([row["variants"][key] for row in rows]) for key in VARIANTS)
    lines.append(f"| **Total** | {sum(len(entry.get('samples', [])) for entry in boards)} | {len(rows)} | **{text_pair(rows)}** | {pairs} | |")
    for entry in boards:
        if "error" in entry or "skip" in entry:
            lines.append("")
            lines.append(f"- {entry['name']}: {entry.get('error', entry.get('skip'))}")
        for sample in entry.get("samples", []):
            if "error" in sample:
                lines.append("")
                lines.append(f"- {entry['name']} {sample['state']}: {sample['error']}")
    lines.extend([
        "", "## Placement attribution", "",
        "The short blocker is the largest summed line or crest intersection at the rejected preferred contour when clearance moved it, otherwise at the unshifted home. The trace keeps all intersecting pieces and distinguishes a collision from score/tie ordering. Unit bodies use their own class because the solver separately reserves their clearance rectangles. The viewport entry records any candidate overflow against the effective placement band.", "",
        "Fixed order discs can block contours. Free chips and ordinary terrain health bars are placed or painted separately. The ordinary hand, turn rail and pillar art can intersect a final contour without participating in its placement. Boss-room hand reservations and the burst-only rail participate where the production inputs include them.", "",
    ])
    stages = Counter(row["trace"]["stage"] for row in rows)
    hits = Counter(hit["id"].split(":")[0] for row in rows for hit in row["non_reserving_hits"])
    reasons = Counter(candidate["reason"] for row in rows for candidate in row["trace"]["rejected_nearer"])
    lines.append("Stage counts: " + ", ".join(f"`{key}` {count}" for key, count in sorted(stages.items())) + ".")
    lines.extend(["", "Candidate outcomes nearer home: " + ", ".join(f"`{key}` {count}" for key, count in sorted(reasons.items())) + "."])
    lines.extend(["", "Final intersections with separately observed geometry (pieces): " + ", ".join(f"`{key}` {count}" for key, count in sorted(hits.items())) + "."])
    if "four_enemies" in per_board:
        lines.extend(["", "### Release reference at rest", "",
                      "| Intent / owner | Home → final offset px | Dist. px | Nearest other / px | Bodies within 40 px | Largest blocker |",
                      "| --- | --- | ---: | --- | ---: | --- |"])
        for row in per_board["four_enemies"]:
            if row["state"] != "rest":
                continue
            dx, dy = row["offset"]
            lines.append(f"| {row['intent']} / {row['owner']} | {dx:.1f}, {dy:.1f} | {row['dist']:.1f} | {row['nearest_other']} / {row['other_dist']:.1f} | {row['bodies_within_40']} | `{row['trace']['blocker']}` |")
        lines.extend(["", "| Intent | Most frequent blockers among nearer rejected candidates |",
                      "| --- | --- |"])
        for row in per_board["four_enemies"]:
            if row["state"] != "rest":
                continue
            counts = Counter(hit["id"] for candidate in row["trace"]["rejected_nearer"] for hit in candidate["blockers"])
            blockers = ", ".join(f"`{blocker}` ({count})" for blocker, count in counts.most_common(3)) or "None"
            lines.append(f"| {row['intent']} | {blockers} |")
        lines.extend(["", "The lower Pelt row intersects the non-reserving hand band. Marching Blow’s final lines intersect the upper pillar art. In both cases the measured movement comes from the contour solver’s obstacle-edge candidates."])
    lines.extend([
        "", "## Worst six distinct placements", "",
        "Exact rest/hover duplicates for the same board and owner are represented once, with rest preferred on ties. All occurrences remain in the census.", "",
        "| Crop | Board / state | Intent / owner | Baseline px | Blocker | A px | B px | C px | D px |",
        "| ---: | --- | --- | ---: | --- | ---: | ---: | ---: | ---: |",
    ])
    for rank, row in enumerate(worst, 1):
        values = [row["variants"][key].get("dist") for key in VARIANTS]
        distances = " | ".join(f"{distance:.1f}" if distance is not None else "absent" for distance in values)
        lines.append(f"| {rank:02d} | {row['board']} / {row['state']} | {row['intent']} / {row['owner']} ({row['type']}) | {row['dist']:.1f} | `{row['trace']['blocker']}` | {distances} |")
    lines.extend([
        "", "## What-if definitions", "",
        "- **A** searches left and right shoulder homes and their edge-derived horizontal, vertical and diagonal offsets. Candidate cost is Euclidean displacement from the corresponding shoulder. A placement must pass the existing line and crest clearance check.",
        "- **B** filters out the owner body and prop art from A's obstacle source. A already uses the live contour's owner-free, prop-free obstacle set, so A and B give the same results. Other actors' bodies and reserved HUD pieces stay in the search.",
        "- **C** calls the production contour solver with the title string omitted and the production token rows intact.",
        "- **D** uses those same icon rows with A's search. Each variant places contours in the same unit order and reserves its own prior lines and crests.",
        "", "## Block and summary lines", "", "```text",
    ])
    for board, blocks in per_board.items():
        for row in blocks:
            line = block_line(row)
            print(line)
            lines.append(line)
        line = summary_line(board, blocks)
        print(line)
        lines.append(line)
    command = ["python3", "tools/fel44/census.py", "crops", "--census", str(out / "census.json"),
               "--output", str(out / "native-crops")]
    lines.extend([
        "```", "", "## Proof for the design owner", "",
        "Run the following on a Mac with a window server. The command validates the 1920×1080 cel frames at 100% UI scale and saves each unannotated crop at source-pixel resolution. Each crop includes the owner, its intent block and surrounding context.", "",
        "```sh", f"cd {shlex.quote(str(Path(__file__).resolve().parents[2]))} && {shlex.join(command)}", "```", "",
        "## Chosen defaults", "",
        "- Crop margins are 32 px, clipped to the frame. Replay accepts a 4 px difference per rectangle component. Idle pointer parking is at (960, 78).",
        "- The census uses three headless fixture workers, a 60-second fixture/probe watchdog and the smoke runner's 420-second, 120 fps defaults.",
        "- The two-shoulder search breaks equal-distance ties toward the right shoulder, then uses the existing edge-order comparator. If a candidate cannot clear, it keeps the current solver's result.",
        "", "No player-facing design values or TODO_DESIGN placeholders were introduced.", "",
    ])
    return "\n".join(lines), worst
