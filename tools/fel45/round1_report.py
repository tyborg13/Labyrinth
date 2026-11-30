#!/usr/bin/env python3
"""Compare the round 1 census with round 0 and release timing limits."""

import argparse
from collections import Counter
import json
import math
from pathlib import Path

from compare import RECT_TOLERANCE_PX, changed, jumps, read, rebuilds, timing

RANGE = 80.0
MARGIN = 6.0
GRID = 6.0
BLOCK_CLEARANCE = 8.0
REBUILD_MIN_LIMIT = 2000
AMBIGUOUS_LIMIT = 4
PROOF_INTENTS = {
    ("dragon_noctyrax", "Veil Needle"), ("boss", "Static Lash"),
    ("dragon_zekarion", "Static Lash"), ("dragon_iskaldra", "Rime Needle"),
    ("ember_hoarder", "Scuttle"), ("reach_exit_fel42_seed", "Bite"),
    ("four_enemies", "Marching Blow"), ("four_enemies", "Pelt"),
    ("four_enemies", "Skitter Strike"),
}
ROUTE_INTENTS = {"Groundsplit", "Burrow", "Worldspine Claw"}

def write_json(path, payload):
    path.write_text(json.dumps(payload, indent=2) + "\n")


def gap(a, b):
    return math.hypot(max(0, a[0] - b[0] - b[2], b[0] - a[0] - a[2]),
                      max(0, a[1] - b[1] - b[3], b[1] - a[1] - a[3]))


def observations(census):
    result = {}
    for board in census["boards"]:
        name = board["name"]
        for sample in board.get("samples", []):
            for original in sample["blocks"]:
                row = dict(original, board=name, tile=sample["hover_tile"], bodies=sample["bodies"])
                key = name, row["state"], row["owner"]
                owner = row["dist"]
                hero = gap(row["final_rect"], sample["bodies"]["player"]) if "player" in sample["bodies"] else math.inf
                enemy_gap, enemy = min(
                    ((gap(row["final_rect"], rect), key) for key, rect in sample["bodies"].items()
                     if key not in ("player", row["owner"])),
                    default=(math.inf, "—"),
                )
                selected = row.get("selected_tier", 0)
                if selected:
                    tier = selected
                elif not row.get("clear", True) or owner > RANGE or hero < owner:
                    tier = 4
                elif min(hero, enemy_gap) >= owner + MARGIN:
                    tier = 1
                else:
                    tier = 3
                result[key] = dict(row, tier=tier, hero=hero, enemy=enemy, enemy_gap=enemy_gap)
    return result


def changes(before, after):
    chosen = {}
    for key in sorted(after, key=lambda key: (key[0], key[1] != "rest", key[1], key[2])):
        old, new = before[key], after[key]
        board, state, owner = key
        moved = changed(old["final_lines"], new["final_lines"])
        requested = state == "rest" and (
            (board, new["intent"]) in PROOF_INTENTS or
            (board.startswith("smoke_") and new["intent"] in ROUTE_INTENTS))
        if not moved and not requested:
            continue
        identity = (
            board, owner, new["intent"],
            tuple(tuple(line) for line in old["final_lines"]),
            tuple(tuple(line) for line in new["final_lines"]),
            tuple(old["body_rect"]),
            tuple(new["body_rect"]),
        )
        chosen.setdefault(identity, key)
    return list(chosen.values())


def plan(keys, rows):
    fields = ("board", "state", "owner", "intent", "tile", "body_rect", "final_rect")
    return [{field: rows[key][field] for field in fields} for key in keys]


def summary(rows):
    return (sum(r["hero"] < r["dist"] for r in rows),
            sum(r["dist"] > RANGE for r in rows), sum(r["hand_crossing"] for r in rows),
            sum(r["enemy_gap"] < r["dist"] and r["tier"] >= 3 for r in rows))


def metrics(values):
    return " / ".join(map(str, summary(values)))


def axis(low, high, origin):
    if low > high:
        return []
    return dict.fromkeys(
        min(high, max(low, origin + index * GRID))
        for index in range(math.floor((low - origin) / GRID), math.ceil((high - origin) / GRID) + 1)
    )


def overlaps(a, b):
    return a[0] < b[0] + b[2] and a[0] + a[2] > b[0] and a[1] < b[1] + b[3] and a[1] + a[3] > b[1]


def blocking_example(row):
    geo = row.get("geometry")
    if not geo:
        return "The solver exhausted the current candidates and wider grid."
    vx, vy, vw, vh = geo["viewport"]
    owner = row["bodies"][row["owner"]]
    ox, oy, ow, oh = owner
    others = [r for key, r in row["bodies"].items() if key != row["owner"]]
    reasons = Counter()
    clear = 0
    obstacles = []
    for obstacle in geo["obstacles"]:
        rect = obstacle["rect"]
        if obstacle["id"].startswith("intent_block:"):
            x, y, w, h = rect
            p = BLOCK_CLEARANCE
            rect = [x - p, y - p, w + 2 * p, h + 2 * p]
        obstacles.append((obstacle["id"], rect))
    for lines in (row["home_lines"], geo["left_lines"]):
        x0 = min(rect[0] for rect in lines)
        y0 = min(rect[1] for rect in lines)
        width = max(x + w for x, y, w, h in lines) - x0
        height = max(y + h for x, y, w, h in lines) - y0
        pieces = [(x - x0, y - y0, w, h) for x, y, w, h in lines]
        xs = axis(max(vx, ox - RANGE - width), min(vx + vw - width, ox + ow + RANGE), ox - RANGE)
        ys = axis(max(vy, oy - RANGE - height), min(vy + vh - height, oy + oh + RANGE), oy - RANGE)
        for x in xs:
            for y in ys:
                block = (x, y, width, height)
                dist = gap(block, owner)
                if dist > RANGE or any(gap(block, other) < dist + MARGIN for other in others):
                    continue
                lines_at = [(x + dx, y + dy, w, h) for dx, dy, w, h in pieces]
                hits = {key for key, rect in obstacles if any(overlaps(line, rect) for line in lines_at)}
                if geo.get("crest"):
                    cx, cy, cw, ch = geo["crest"]
                    crest = (cx, cy + min(0, y - geo["crest_health_top"]), cw, ch)
                    if any(overlaps(crest, rect) for rect in geo["crest_obstacles"]):
                        hits.add("leader crest clearance")
                if hits:
                    reasons.update(hits)
                else:
                    clear += 1
    common = ", ".join(f"`{key}` ({count})" for key, count in reasons.most_common(3))
    if clear:
        return f"{clear} grid points passed the independent scan. Production clearance also uses exact engine bounds."
    if common:
        return f"Owned grid points were obstructed most often by {common}."
    return "The grid contained no point satisfying the ownership gaps."


def thresholds(values, release_values):
    return max(values) <= max(REBUILD_MIN_LIMIT, max(release_values)) and p95(values) <= p95(release_values)


def p95(values):
    return sorted(values)[math.ceil(len(values) * .95) - 1]


def run(before_data, after_data, release_data, output, plan_output):
    before, after, release = map(observations, (before_data, after_data, release_data))
    if len(after) != 329 or before.keys() != after.keys() or before.keys() != release.keys():
        raise ValueError(f"Cohorts differ ({len(before)}, {len(after)}, {len(release)})")
    protected = [key for key, r in release.items() if r["right_home_clear"]]
    moved_homes = [key for key in protected if changed(after[key]["final_lines"], release[key]["final_lines"])]
    hover_jumps = [key for key, distance in jumps(after).items() if distance > RECT_TOLERANCE_PX]
    rest = [row for row in after.values() if row["state"] == "rest"]
    rest_hero, rest_far, rest_hand, _ = summary(rest)
    old, new, baseline = map(rebuilds, (before_data, after_data, release_data))
    slow = [board for board in new if not thresholds(new[board], baseline[board])]
    values = list(after.values())
    ambiguous = [r for r in values if r["enemy_gap"] < r["dist"] and r["tier"] >= 3]
    lines = [
        "# FEL45 Round 1 ownership census", "",
        f"329 matched blocks across {len(new)} boards and route witnesses.",
        f"Round 0 smoke: `{before_data['smoke_result']}`. Round 1 smoke: `{after_data['smoke_result']}`.",
        "", "| Measurement | Round 0 | Round 1 |", "| --- | ---: | ---: |",
        "| All samples, nearer hero / far / hand crossings / nearer enemy | %s | %s |" %
        (metrics(list(before.values())), metrics(values)),
        "| Rest, nearer hero / far / hand crossings / nearer enemy | %s | %s |" %
        (metrics([r for r in before.values() if r["state"] == "rest"]), metrics(rest)),
        "| Owner distance p50 / p95 / max (px) | %s | %s |" %
        (timing([r["dist"] for r in before.values()]), timing([r["dist"] for r in values])),
        "| Warm rebuild p50 / p95 / max (µs) | %s | %s |" %
        (timing([us for timings in old.values() for us in timings]), timing([us for timings in new.values() for us in timings])),
    ]
    for tier in range(1, 5):
        lines.append(f"| Tier {tier} | {sum(r['tier'] == tier for r in before.values())} | "
                     f"{sum(r['tier'] == tier for r in values)} |")
    lines.extend([
        "", "Round 0 tiers are geometric classifications of the weighted solver’s historical placements. "
        "Round 1 reports the selected tiers and geometric classifications for preserved right homes.",
        f"Changed clear release right homes: {len(moved_homes)} of {len(protected)}. "
        f"Non-hovered jumps: {len(hover_jumps)} of {len(jumps(after))}.",
        f"Boards above the release rebuild limits: {len(slow)}.",
        "Tier 2 overlap implies zero owner gap. With every other body at least 6 px away, "
        "the same clear candidate qualifies for Tier 1.",
        "", "## Per-board results", "",
        "| Board | Blocks | Round 0 H/F/C/E | Round 1 H/F/C/E | Release µs | Round 0 µs | Round 1 µs | Gate |",
        "| --- | ---: | --- | --- | --- | --- | --- | --- |",
    ])
    for board in new:
        old_rows = [r for r in before.values() if r["board"] == board]
        new_rows = [r for r in values if r["board"] == board]
        lines.append(f"| {board} | {len(new_rows)} | {metrics(old_rows)} | {metrics(new_rows)} | "
                     f"{timing(baseline[board])} | {timing(old[board])} | {timing(new[board])} | "
                     f"{'FAIL' if board in slow else 'PASS'} |")
    lines.extend([
        "", "H = nearer hero, F = farther than 80 px, C = hand crossings, E = nearer other enemy.",
        "Timing columns give p50 / p95 / max. Each board’s p95 limit is the release p95. "
        "Its max limit is the greater of 2,000 µs and the release max.",
        "", "## Ambiguous or far placements", "",
        "| Board / state | Intent / owner | Tier | Owner / hero gap (px) | Closest enemy / gap (px) | Clearance evidence |",
        "| --- | --- | ---: | ---: | --- | --- |",
    ])
    reasons = {}
    for row in values:
        if not (row["dist"] > RANGE or row["hero"] < row["dist"] or row["enemy_gap"] < row["dist"]):
            continue
        fingerprint = (row["board"], row["owner"], tuple(row["final_rect"]))
        if fingerprint not in reasons:
            reasons[fingerprint] = blocking_example(row)
        lines.append(f"| {row['board']} / {row['state']} | {row['intent']} / {row['owner']} | {row['tier']} | "
                     f"{row['dist']:.2f} / {row['hero']:.2f} | {row['enemy']} / {row['enemy_gap']:.2f} | "
                     f"{reasons[fingerprint]} |")
    lines.extend(["", "## Stability exceptions", ""])
    for key in moved_homes:
        lines.append(f"- Changed release home `{' / '.join(key)}`.")
    for key in hover_jumps:
        lines.append(f"- Hover jump `{' / '.join(key)}`.")
    keys = changes(before, after)
    lines.extend(["", "## Native crop plan", "",
                  f"{len(keys)} capture requests. Identical geometry across rest and hover uses one crop.",
                  "", "| Board / state | Intent / owner | Round 0 → Round 1 owner gap (px) |",
                  "| --- | --- | ---: |"])
    for key in keys:
        row = after[key]
        lines.append(f"| {key[0]} / {key[1]} | {row['intent']} / {key[2]} | {before[key]['dist']:.2f} → {row['dist']:.2f} |")
    output.mkdir(parents=True, exist_ok=True)
    (output / "comparison.md").write_text("\n".join(lines) + "\n")
    write_json(output / "before-plan.json", plan(keys, before))
    plan_output.parent.mkdir(parents=True, exist_ok=True)
    write_json(plan_output, plan(keys, after))
    write_json(output / "ownership-tiers.json", [
        {"board": key[0], "state": key[1], "owner": key[2], "intent": after[key]["intent"],
         "round0": before[key]["tier"], "round1": after[key]["tier"], "right_home_preserved": after[key].get("selected_tier") == 0}
        for key in after
    ])
    print(f"FEL45 ROUND 1: rest_hero={rest_hero} rest_far={rest_far} rest_hand={rest_hand} "
          f"enemy_ambiguous={len(ambiguous)} moved_homes={len(moved_homes)} hover_jumps={len(hover_jumps)} "
          f"slow_boards={len(slow)} crops={len(keys)}")
    return int(bool(rest_hero or rest_far or rest_hand or len(ambiguous) > AMBIGUOUS_LIMIT or moved_homes or hover_jumps or slow))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("before", "after", "release", "output", "after-plan"):
        parser.add_argument(f"--{name}", required=True, type=Path)
    args = parser.parse_args()
    return run(read(args.before), read(args.after), read(args.release), args.output, args.after_plan)


if __name__ == "__main__":
    raise SystemExit(main())
