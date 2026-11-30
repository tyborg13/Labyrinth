#!/usr/bin/env python3
"""Compare matched FEL44 census placements and plan the FEL45 native proof."""

import argparse
import json
import math
from pathlib import Path
import statistics

LIMIT_US = 2000
FAR_PX = 80.0
TARGET_AMBIGUOUS = 20
RECT_TOLERANCE_PX = 0.001
REFERENCE = (
    ("four_enemies", "rest", "enemy_4"),
    ("four_enemies", "rest", "enemy_3"),
    ("four_enemies", "rest", "enemy_1"),
)


def read(path):
    return json.loads(path.read_text())


def rows(census):
    return {
        (board["name"], sample["state"], row["owner"]): dict(row, tile=sample["hover_tile"])
        for board in census["boards"]
        for sample in board.get("samples", [])
        for row in sample["blocks"]
    }


def rebuilds(census, metric="rebuild_us", states=None):
    return {
        board["name"]: [
            us for sample in board["samples"] if states is None or (board["name"], sample["state"]) in states
            for us in sample.get(metric, [])
        ]
        for board in census["boards"] if board.get("samples")
    }


def timing(values):
    if not values:
        return "—"
    values = sorted(values)
    return f"{statistics.median(values):.1f} / {values[math.ceil(len(values) * .95) - 1]:.1f} / {values[-1]:.1f}"


def center(rect):
    x, y, w, h = rect
    return x + w / 2, y + h / 2


def jumps(blocks):
    result = {}
    for (board, state, owner), row in blocks.items():
        rest = blocks.get((board, "rest", owner))
        if state.startswith("hover:") and state != "hover:" + owner and rest:
            result[board, state, owner] = math.dist(center(rest["final_rect"]), center(row["final_rect"]))
    return result


def changed(a, b):
    return len(a) != len(b) or any(
        abs(p - q) > RECT_TOLERANCE_PX for old, new in zip(a, b) for p, q in zip(old, new)
    )


def summary(blocks):
    values = list(blocks.values())
    return (
        sum(r["dist"] > FAR_PX for r in values),
        sum(r["ambiguous"] for r in values),
        sum(r["hand_crossing"] for r in values),
    )


def capture_plan(keys, measurements):
    return [dict(measurements[key], board=key[0]) for key in keys]


def compare(base, branch, fel44, output):
    before, after = rows(base), rows(branch)
    if before.keys() != after.keys():
        raise ValueError(f"Unmatched blocks. Base only {before.keys() - after.keys()}. Branch only {after.keys() - before.keys()}.")
    if not before:
        raise ValueError("Both censuses must contain blocks.")
    times_before, times_after = rebuilds(base), rebuilds(branch)
    measured_phases = [
        {(board["name"], sample["state"]) for board in census["boards"]
         for sample in board.get("samples", []) if sample.get("placement_us")}
        for census in (base, branch)
    ]
    paired_phases = measured_phases[0] & measured_phases[1]
    solves_before = rebuilds(base, "placement_us", paired_phases)
    solves_after = rebuilds(branch, "placement_us", paired_phases)
    if times_before.keys() != times_after.keys():
        raise ValueError("Timing boards differ.")
    before_jumps, after_jumps = jumps(before), jumps(after)
    rises = [key for key in before_jumps if after_jumps[key] > before_jumps[key] + RECT_TOLERANCE_PX]
    held = [key for key, row in before.items() if row["right_home_clear"]]
    moved = [key for key in held if changed(before[key]["final_lines"], after[key]["final_lines"])]
    regressions = [key for key in moved if not before[key]["home_crosses_hand"]]
    far, ambiguous, hand = summary(after)
    slow = [
        (board["name"], sample["state"], max(sample["rebuild_us"]))
        for board in branch["boards"] for sample in board.get("samples", [])
        if any(us > LIMIT_US for us in sample["rebuild_us"])
    ]
    base_max = {
        (board["name"], sample["state"]): max(sample["rebuild_us"])
        for board in base["boards"] for sample in board.get("samples", [])
    }
    lines = [
        "# FEL45 Details intent placement",
        "",
        f"Matched {len(before)} blocks on {len(times_before)} boards and route witnesses.",
        f"Base smoke dry run: `{base['smoke_result']}`.",
        f"Branch smoke dry run: `{branch['smoke_result']}`.",
        "",
        "| Metric | Release | Branch |",
        "| --- | ---: | ---: |",
        "| Far (>80 px) | %d | %d |" % (summary(before)[0], far),
        "| Ambiguous | %d | %d |" % (summary(before)[1], ambiguous),
        "| Hand band crossings | %d | %d |" % (summary(before)[2], hand),
        "| Owner distance p50 / p95 / max (px) | %s | %s |" % (
            timing([r["dist"] for r in before.values()]), timing([r["dist"] for r in after.values()])),
        "| Warm layout rebuild p50 / p95 / max (µs) | %s | %s |" % (
            timing([us for times in times_before.values() for us in times]),
            timing([us for times in times_after.values() for us in times])),
        "| HUD reservation and placement p50 / p95 / max (µs) | %s | %s |" % (
            timing([us for times in solves_before.values() for us in times]),
            timing([us for times in solves_after.values() for us in times])),
        "| Non-hovered center jump p50 / p95 / max (px) | %s | %s |" % (
            timing(list(before_jumps.values())), timing(list(after_jumps.values()))),
        "",
        f"Non-hovered jumps increased in {len(rises)} of {len(before_jumps)} paired observations.",
        f"Changed clear release right homes: {len(moved)} of {len(held)}, including {len(regressions)} outside the hand band.",
        f"Layout rebuilds over {LIMIT_US} µs occurred in "
        f"{sum(us > LIMIT_US for us in base_max.values())} release states and {len(slow)} branch states.",
        "Rebuild time includes group preparation. Reservation and placement time uses the board's "
        f"existing HUD timing phases on {len(paired_phases)} paired states and excludes group preparation.",
        "",
        "A jump is the Euclidean distance between the rest and hover bounds centers. Frozen and smoke-route "
        "samples without a same-board rest/hover pair contribute to placement and speed only.",
        "",
        "## Per-board results",
        "",
        "| Board | Blocks | Far / ambiguous / hand before | Far / ambiguous / hand after | Release rebuild µs | Branch rebuild µs | Release solve µs | Branch solve µs |",
        "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for board in times_before:
        old = {key: row for key, row in before.items() if key[0] == board}
        new = {key: row for key, row in after.items() if key[0] == board}
        lines.append(f"| {board} | {len(old)} | {' / '.join(map(str, summary(old)))} | "
                     f"{' / '.join(map(str, summary(new)))} | {timing(times_before[board])} | {timing(times_after[board])} | "
                     f"{timing(solves_before[board])} | {timing(solves_after[board])} |")
    for census, name in ((base, "Release"), (branch, "Branch")):
        for board in census["boards"]:
            if board.get("skip"):
                lines.append(f"\n{name} skipped {board['name']}. {board['skip']}")
    lines.extend(["", "## Remaining ambiguous and far blocks", "",
                  "| Board | State | Intent / owner | Owner gap (px) | Nearest other / gap (px) |",
                  "| --- | --- | --- | ---: | --- |"])
    for (board, state, owner), row in after.items():
        if row["ambiguous"] or row["dist"] > FAR_PX:
            lines.append(f"| {board} | {state} | {row['intent']} / {owner} | {row['dist']:.2f} | "
                         f"{row['nearest_other']} / {row['other_dist']:.2f} |")
    lines.extend(["", "## Changed clear release homes", ""])
    for key in moved:
        board, state, owner = key
        lines.append(f"- {board} / {state} / {owner}. Hand band: {before[key]['home_crosses_hand']}. "
                     f"Before {before[key]['final_rect']}. After {after[key]['final_rect']}.")
    lines.extend(["", "## Increased non-hovered jumps", ""])
    for key in rises:
        lines.append(f"- {' / '.join(key)}. {before_jumps[key]:.2f} → {after_jumps[key]:.2f} px.")
    lines.extend(["", "## States over the layout rebuild limit", ""])
    for board, state, us in slow:
        lines.append(f"- {board} / {state}. Max {base_max[board, state]} → {us} µs.")
    keys = [(row["board"], row["state"], row["owner"]) for row in fel44["worst"]]
    keys.extend(REFERENCE)
    lines.extend(["", "## Native proof subjects", "",
                  "| Capture | Board | State | Intent / owner | Release gap (px) | Branch gap (px) |",
                  "| ---: | --- | --- | --- | ---: | ---: |"])
    for index, key in enumerate(keys, 1):
        board, state, owner = key
        lines.append(f"| {index:02d} | {board} | {state} | {before[key]['intent']} / {owner} | "
                     f"{before[key]['dist']:.1f} | {after[key]['dist']:.1f} |")
    output.mkdir(parents=True, exist_ok=True)
    for label, measurements in (("before", before), ("after", after)):
        (output / f"{label}-plan.json").write_text(json.dumps(capture_plan(keys, measurements), indent=2) + "\n")
    (output / "comparison.md").write_text("\n".join(lines) + "\n")
    print(f"FEL45 CENSUS: far={far} ambiguous={ambiguous} hand_crossings={hand} "
          f"changed_clear_homes={len(regressions)} increased_hover_jumps={len(rises)} slow_states={len(slow)}")
    return int(bool(far or ambiguous > TARGET_AMBIGUOUS or hand or regressions or rises or slow))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ("base", "branch", "fel44", "output"):
        parser.add_argument(f"--{key}", required=True, type=Path)
    args = parser.parse_args()
    return compare(read(args.base), read(args.branch), read(args.fel44), args.output)


if __name__ == "__main__":
    raise SystemExit(main())
