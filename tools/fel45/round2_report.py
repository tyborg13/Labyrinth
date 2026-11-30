#!/usr/bin/env python3
"""Compare all three FEL45 revisions using the centre-based ownership measure."""

import argparse
from collections import Counter
import math
from pathlib import Path
from statistics import median

from compare import RECT_TOLERANCE_PX, changed, jumps, read, rebuilds, timing
import round1_report as prior

HERO_MARGIN = 1.15


def n(point, rect):
    x, y, w, h = rect
    diagonal = math.hypot(w, h)
    return 2 * math.dist(point, (x + w / 2, y + h / 2)) / diagonal if diagonal else math.inf


def observations(census, selected=False):
    rows = prior.observations(census)
    for row in rows.values():
        x, y, w, h = row["final_rect"]
        point = x + w / 2, y + h / 2
        ns = {key: n(point, rect) for key, rect in row["bodies"].items()}
        owner = ns[row["owner"]]
        hero = ns.get("player", math.inf)
        other, neighbor = min(((v, k) for k, v in ns.items() if k not in (row["owner"], "player")),
                              default=(math.inf, "—"))
        measured = tier(owner, hero, other)
        if not row.get("clear", True) or row["dist"] > prior.RANGE + RECT_TOLERANCE_PX:
            measured = 4
        row.update(tier=(row.get("selected_tier", 0) or measured) if selected else measured,
                   normalized=ns, owner_n=owner, hero_n=hero, neighbor_n=other, neighbor=neighbor)
    return rows


def tier(owner, hero, other):
    if hero == 0 or hero < owner * HERO_MARGIN:
        return 3
    return 2 if other < owner else 1


def grid(row, ignore_prior=False, blocked_points=None):
    """Audit the shared 6 px grid independently of the production bitmap."""
    geo = row.get("geometry")
    if not geo:
        return {}, Counter()
    vx, vy, vw, vh = geo["viewport"]
    owner = row["bodies"][row["owner"]]
    ox, oy, ow, oh = owner
    obstacles = []
    for obstacle in geo["obstacles"]:
        rect = obstacle["rect"]
        if obstacle["id"].startswith("intent_block:"):
            if ignore_prior:
                continue
            x, y, w, h = rect
            p = prior.BLOCK_CLEARANCE
            rect = [x - p, y - p, w + 2 * p, h + 2 * p]
        obstacles.append((obstacle["id"], rect))
    enemies = [rect for key, rect in row["bodies"].items() if key not in (row["owner"], "player")]
    hero = row["bodies"].get("player", (0, 0, 0, 0))
    clear, blocked = Counter(), Counter()
    for side, lines in (("right", row["home_lines"]), ("left", geo["left_lines"])):
        x0, y0 = min(r[0] for r in lines), min(r[1] for r in lines)
        w = max(x + dx for x, y, dx, dy in lines) - x0
        h = max(y + dy for x, y, dx, dy in lines) - y0
        pieces = [(x - x0, y - y0, dx, dy) for x, y, dx, dy in lines]
        xs = prior.axis(max(vx, ox - prior.RANGE - w), min(vx + vw - w, ox + ow + prior.RANGE), ox - prior.RANGE)
        ys = prior.axis(max(vy, oy - prior.RANGE - h), min(vy + vh - h, oy + oh + prior.RANGE), oy - prior.RANGE)
        for x in xs:
            for y in ys:
                block = x, y, w, h
                if prior.gap(block, owner) > prior.RANGE:
                    continue
                point = x + w / 2, y + h / 2
                rank = tier(n(point, owner), n(point, hero), min((n(point, e) for e in enemies), default=math.inf))
                shifted = [(x + dx, y + dy, sx, sy) for dx, dy, sx, sy in pieces]
                hits = {key for key, rect in obstacles if any(prior.overlaps(line, rect) for line in shifted)}
                if geo.get("crest"):
                    cx, cy, cw, ch = geo["crest"]
                    crest = cx, cy + min(0, y - geo["crest_health_top"]), cw, ch
                    if any(prior.overlaps(crest, rect) for rect in geo["crest_obstacles"]):
                        hits.add("leader crest clearance")
                if not hits:
                    clear[rank] += 1
                elif rank < 3 or row["tier"] == 4:
                    blocked.update(hits)
                    if blocked_points is not None:
                        blocked_points.append({"side": side, "bounds": block, "tier": rank,
                                               "obstructions": sorted(hits)})
    return clear, blocked


def counts(rows):
    h = Counter(r["tier"] for r in rows)
    return " / ".join(str(h[i]) for i in (1, 2, 3, 4))


def rect_metrics(rows):
    return " / ".join(map(str, (sum(r["hero"] < r["dist"] for r in rows),
                                sum(r["dist"] > prior.RANGE + RECT_TOLERANCE_PX for r in rows),
                                sum(r["hand_crossing"] for r in rows),
                                sum(r["enemy_gap"] < r["dist"] for r in rows))))


def centre_summary(rows):
    values = sorted(r["owner_n"] for r in rows)
    return " / ".join(f"{value:.3f}" for value in (median(values), prior.p95(values), max(values)))


def alignment_errors(rows):
    errors = []
    for key, row in rows.items():
        if row.get("side") != "left":
            continue
        lines = row["final_lines"]
        ends = [x + w for x, _, w, _ in lines]
        if max(ends) - min(ends) > RECT_TOLERANCE_PX:
            errors.append(key)
    return errors


def tables(args):
    data = [read(p) for p in (args.round0, args.round1, args.after)]
    cohorts = [observations(census, selected=index == 2) for index, census in enumerate(data)]
    old, before, after = cohorts
    release = read(args.release)
    release_rows = prior.observations(release)
    if len(after) != 329 or not (old.keys() == before.keys() == after.keys() == release_rows.keys()):
        raise ValueError("Census cohorts differ")
    rest = [r for r in after.values() if r["state"] == "rest"]
    far = [r for r in rest if r["tier"] == 4]
    near_hero = [r for r in rest if r["tier"] == 3 and r["intent"] != "Groundsplit"]
    other = [r for r in rest if r["tier"] == 2]
    groundsplit = [r for r in rest if r["tier"] == 3 and r["intent"] == "Groundsplit"]
    protected_exceptions = [r for r in rest if r["tier"] > 1 and not r.get("selected_tier")]
    protected = [key for key, r in release_rows.items() if r["right_home_clear"]]
    moved = [key for key in protected if changed(release_rows[key]["final_lines"], after[key]["final_lines"])]
    hover = [k for k, jump in jumps(after).items() if jump > RECT_TOLERANCE_PX]
    misaligned = alignment_errors(after)
    timed = [rebuilds(census) for census in data]
    limit = rebuilds(release)
    slow = [b for b, us in timed[2].items() if not prior.thresholds(us, limit[b])]
    lines = [
        "# FEL45 Round 2 ownership census", "",
        "329 matching blocks across 43 fixtures and route witnesses.",
        "Round 0 and Round 1 tiers classify each saved placement under the new measure. "
        "Round 2 records the selected tier and classifies preserved right homes using the same measure.", "",
        "| Measurement | 725b682dc | 1aae95dbf | Round 2 |", "| --- | ---: | ---: | ---: |",
    ]
    rows_by_revision = [list(r.values()) for r in cohorts]
    rest_by_revision = [[r for r in rows if r["state"] == "rest"] for rows in rows_by_revision]
    lines.append("| All tiers 1 / 2 / 3 / 4 | " + " | ".join(map(counts, rows_by_revision)) + " |")
    lines.append("| Rest tiers 1 / 2 / 3 / 4 | " + " | ".join(map(counts, rest_by_revision)) + " |")
    lines.append("| All samples, rect-nearer hero / far / hand crossings / rect-nearer enemy | " + " | ".join(map(rect_metrics, rows_by_revision)) + " |")
    lines.append("| Rest, rect-nearer hero / far / hand crossings / rect-nearer enemy | " + " | ".join(map(rect_metrics, rest_by_revision)) + " |")
    lines.append("| Rect gap p50 / p95 / max (px) | " + " | ".join(timing([r["dist"] for r in rows]) for rows in rows_by_revision) + " |")
    lines.append("| Owner centre n p50 / p95 / max | " + " | ".join(map(centre_summary, rows_by_revision)) + " |")
    lines.append("| Hand crossings | " + " | ".join(str(sum(r["hand_crossing"] for r in rows)) for rows in rows_by_revision) + " |")
    lines.append("| Warm rebuild p50 / p95 / max (µs) | " + " | ".join(timing([v for values in stage.values() for v in values]) for stage in timed) + " |")
    lines.extend(["", f"Changed clear release homes: {len(moved)} of {len(protected)}. Non-hovered jumps: {len(hover)} of {len(jumps(after))}.",
                  f"Left alignment errors: {len(misaligned)}.",
                  f"Rest exceptions on preserved clear right homes: {len(protected_exceptions)} "
                  f"({sum(r['tier'] == 2 for r in protected_exceptions)} Tier 2 and "
                  f"{sum(r['tier'] == 3 for r in protected_exceptions)} Tier 3).",
                  f"Reversed reservation order in {len({(r['board'], r['state']) for r in after.values() if r.get('reservation_index') is not None})} states.",
                  f"Boards above release limits: {len(slow)}.", "", "## Per-board results", "",
                  "| Board | Blocks | Round 0 tiers | Round 1 tiers | Round 2 tiers | Release µs | Round 0 µs | Round 1 µs | Round 2 µs | Gate |",
                  "| --- | ---: | --- | --- | --- | --- | --- | --- | --- | --- |"])
    for board in timed[2]:
        sets = [[r for r in rows if r["board"] == board] for rows in rows_by_revision]
        tiers = " | ".join(map(counts, sets))
        times = " | ".join(timing(stage[board]) for stage in (limit, *timed))
        lines.append(f"| {board} | {len(sets[2])} | {tiers} | {times} | {'FAIL' if board in slow else 'PASS'} |")
    lines.extend(["", "## Rest exceptions and tier-2 placements", "",
                  "| Board | Intent / owner | Tier | Owner / hero / closest enemy n | Hero / closest enemy rect gap (px) | Owner rect gap (px) | 6 px grid evidence |",
                  "| --- | --- | ---: | ---: | ---: | ---: | --- |"])
    audited = {}
    crest_cases = []
    for r in rest:
        if r["tier"] <= 1:
            continue
        points = [] if r in groundsplit else None
        clear, blocked = grid(r, blocked_points=points)
        if points is not None:
            crest_cases.append({"board": r["board"], "owner": r["owner"], "blocked_grid_points": points})
        audited[r["board"], r["owner"]] = clear
        causes = ", ".join(f"`{label}` ({count})" for label, count in blocked.most_common(3))
        evidence = "clear 1 / 2 / 3 = " + " / ".join(str(clear.get(i, 0)) for i in (1, 2, 3))
        if causes:
            evidence += ". Most frequent obstructions were " + causes
        if points is not None:
            crest_only = sum(point["obstructions"] == ["leader crest clearance"] for point in points)
            evidence += f". The crest alone obstructed {crest_only:,} higher-tier points"
        if not r.get("selected_tier"):
            evidence += ". Preserved clear right home."
        else:
            without_prior, _ = grid(r, ignore_prior=True)
            evidence += f". Without prior contours, {sum(without_prior[i] for i in range(1, r['tier']))} higher-tier points."
        lines.append(f"| {r['board']} | {r['intent']} / {r['owner']} | {r['tier']} | {r['owner_n']:.3f} / {r['hero_n']:.3f} / "
                     f"{r['neighbor_n']:.3f} ({r['neighbor']}) | {r['hero']:.2f} / {r['enemy_gap']:.2f} | {r['dist']:.2f} | {evidence} |")
    closing = next((r for r in rest if r["board"] == "dragon_noctyrax" and r["intent"] == "Closing Shade"), None)
    if closing:
        free, _ = grid(closing, ignore_prior=True)
        lines.extend(["", f"Closing Shade without prior contour lines has {free.get(1, 0)} clear Tier 1 points on the 6 px grid."])
    prior.PROOF_INTENTS.add(("dragon_noctyrax", "Closing Shade"))
    keys = prior.changes(old, after)
    lines.extend(["", "## Crop placements", "",
                  "| Board / state | Intent / owner | Owner gap in px, R0 / R1 / R2 | Owner n, R0 / R1 / R2 |",
                  "| --- | --- | ---: | ---: |"])
    for key in keys:
        r = after[key]
        gaps = " / ".join(f"{stage[key]['dist']:.2f}" for stage in cohorts)
        distances = " / ".join(f"{stage[key]['owner_n']:.3f}" for stage in cohorts)
        lines.append(f"| {r['board']} / {r['state']} | {r['intent']} / {r['owner']} | {gaps} | {distances} |")
    lines.extend(["", "## Stability exceptions", ""])
    for key in moved:
        lines.append(f"- Changed release home `{' / '.join(key)}`.")
    for key in hover:
        lines.append(f"- Non-hovered jump `{' / '.join(key)}`.")
    args.output.mkdir(parents=True, exist_ok=True)
    (args.output / "comparison.md").write_text("\n".join(lines) + "\n")
    prior.write_json(args.output / "groundsplit-obstructions.json", crest_cases)
    args.after_plan.parent.mkdir(parents=True, exist_ok=True)
    prior.write_json(args.after_plan, prior.plan(keys, after))
    prior.write_json(args.output / "before-plan.json", prior.plan(keys, old))
    prior.write_json(args.output / "ownership-tiers.json", [
        {"board": key[0], "state": key[1], "owner": key[2], "intent": after[key]["intent"],
         "revisions": [
             {"tier": row["tier"], "normalised_distances": row["normalized"], "owner_rect_gap": row["dist"],
              "hero_rect_gap": row["hero"] if math.isfinite(row["hero"]) else None,
              "nearest_other_rect_gap": row["other_dist"],
              "reservation_index": row.get("reservation_index")}
             for row in (old[key], before[key], after[key])
         ]}
        for key in after
    ])
    print(f"FEL45 ROUND 2: blocks={len(after)} rest_tier4={len(far)} rest_tier3={len(near_hero)} "
          f"groundsplit_exception={len(groundsplit)} rest_tier2={len(other)} hand={sum(r['hand_crossing'] for r in rest)} "
          f"moved_homes={len(moved)} hover_jumps={len(hover)} slow_boards={len(slow)} crops={len(keys)}")
    groundsplit_blocked = all(audited[r["board"], r["owner"]].get(1, 0) == 0 and
                               audited[r["board"], r["owner"]].get(2, 0) == 0 for r in groundsplit)
    return int(bool(far or near_hero or len(other) > 4 or not groundsplit_blocked or moved or hover or misaligned or slow
                    or any(r["hand_crossing"] for r in rest)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for field in ("round0", "round1", "after", "release", "output", "after-plan"):
        parser.add_argument(f"--{field}", required=True, type=Path)
    return tables(parser.parse_args())


if __name__ == "__main__":
    raise SystemExit(main())
