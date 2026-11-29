"""Validate the matched census, capture roster and interleaved timing rows."""
import argparse
import collections
import json
import os
from pathlib import Path
import re
from statistics import median

RANKS = (2, 6, 10, 12, 15, 16, 17, 19, 21, 23)
SEEDS = set(range(30001, 30007))
THRESHOLD = 0.40
P50_BUDGET_MS = 0.10
PROPS = {"pillar", "door", "wooden_crate", "wooden_box"}
PAIR_ORDER = (("base", "branch"), ("branch", "base"), ("base", "branch"))


def jsonl(path):
    return [json.loads(line) for line in path.read_text().splitlines() if line]


def moments(path, side):
    data = [row for file in sorted((path / side).glob("*/moments.jsonl")) for row in jsonl(file)]
    rows = {row["key"]: row for row in data}
    if len(data) != len(rows):
        raise ValueError(f"duplicate {side} moment keys")
    return rows


def inputs(reference, out, mode):
    selection = json.loads((reference / "selection.json").read_text())
    transcript = jsonl(reference / "inputs.jsonl")
    if {row["seed"] for row in transcript} != SEEDS:
        raise ValueError("fel-30 transcript must contain all six seed runs")
    original = jsonl(reference / "moments.jsonl")
    if len(original) != len({row["key"] for row in original}):
        raise ValueError("duplicate reference moment keys")
    if mode == "parity":
        census_path = os.environ["FEL31_CENSUS"]
        branch = moments(Path(census_path), "branch")
        if set(branch) != {row["key"] for row in original}:
            raise ValueError("pixel identity requires the complete matched census")
        selection = [{"identity": True, "key": key, "seed": row["seed"]}
                     for key, row in branch.items() if not row["attack_windows"]]
    elif mode == "native":
        selection = [row for row in selection if row["rank"] in RANKS]
        if sorted(row["rank"] for row in selection) != list(RANKS):
            raise ValueError("missing reference frame rank")
        for frame in selection:
            rank = frame["rank"]
            required = {2: (3, 4), 6: (6, 6)}.get(rank)
            tiles = {tuple(flag["tile"]) for flag in frame["flags"]
                     if flag["kind"] == "telegraph" and flag["what"] == "enemy telegraph"
                     and sum(cause["fraction"] for cause in flag["by"]
                             if cause["kind"] == "prop" and cause["what"] in PROPS) >= THRESHOLD}
            if not tiles or (required is not None and required not in tiles):
                raise ValueError(f"frame {rank:02d} lacks expected tile {required}")
            frame["expected_tiles"] = sorted(tiles)
        seeds = {row["seed"] for row in selection}
        transcript = [row for row in transcript if row["seed"] in seeds]
    (out / "inputs.jsonl").write_text("".join(json.dumps(row) + "\n" for row in transcript))
    (out / "selection.json").write_text(json.dumps(selection))
    (out / "moments.expected.json").write_text(json.dumps([row["key"] for row in original]))
    print(f"FEL31 INPUTS mode={mode} seeds={len({row['seed'] for row in transcript})} "
          f"moments={len(original)} frames={len(selection)}")


def _classify(rows):
    return {tuple(attack["tile"]): attack for attack in rows if attack["covered"] >= THRESHOLD}


def settled(path):
    selection = {row["key"]: row for row in json.loads((path / "selection.json").read_text())}
    for side in ("base", "branch"):
        folder = path / f"{side}-frames"
        rows = {row["key"]: row for row in jsonl(folder / "moments.jsonl")}
        if rows.keys() != selection.keys():
            raise ValueError(f"{side} missed settled frames {sorted(selection.keys() - rows.keys())}")
        for key, row in rows.items():
            expected = selection[key]["expected_tiles"]
            geometry = json.loads((folder / Path(row["frame"]).with_suffix(".json").name).read_text())
            if [attack["tile"] for attack in geometry] != expected:
                raise ValueError(f"{side} tile roster changed at {key}")
    print(f"FEL31 SETTLED CAPTURES base={len(selection)} branch={len(selection)} PASS")
    return 0


def census(path):
    expected = set(json.loads((path / "moments.expected.json").read_text()))
    base = moments(path, "base")
    branch = moments(path, "branch")
    for side, rows in (("base", base), ("branch", branch)):
        if rows.keys() != expected:
            raise ValueError(f"{side} missed {len(expected - rows.keys())} moments, "
                             f"added {len(rows.keys() - expected)}")
    counts = collections.Counter()
    remaining = []
    differences = []
    unchanged = 0
    for key, a in base.items():
        b = branch[key]
        prior = _classify(a["attacks"])
        revised = _classify(b["attacks"])
        if prior.keys() != revised.keys():
            raise ValueError(f"prop-hidden attack roster changed at {key}: {prior.keys()} vs {revised.keys()}")
        for tile, attack in prior.items():
            if a["moment"] != "player_turn":
                continue
            category = "unit_tile" if attack["occupied"] else "open"
            counts[category, "before"] += 1
            if revised[tile]["restored_outline"] <= 0.0 or revised[tile]["unrestored"] >= THRESHOLD:
                counts[category, "after"] += 1
                remaining.append((key, tile, revised[tile]))
        if not b["attack_windows"]:
            unchanged += 1
            if a["content_digest"] != b["content_digest"]:
                differences.append(key)
    fields = " ".join(f"{cat}_{stage}={counts[cat, stage]}"
                      for cat in ("open", "unit_tile") for stage in ("before", "after"))
    print(f"FEL31 HIDDEN_ATTACK cause=prop {fields} {'FAIL' if remaining else 'PASS'}")
    for row in remaining:
        print("FEL31 UNRESTORED", row)
    # Dummy rendering cannot return pixels. This is the retained checker mask
    # comparison, so deliberately give it a separate name from GPU parity.
    print(f"FEL31 UNCHANGED_INPUTS moments={unchanged} differing={len(differences)} "
          f"{'FAIL' if differences else 'PASS'}")
    if differences:
        print("FEL31 CHANGED_INPUTS", " ".join(differences))
    best = max(branch.values(), key=lambda row: row["windows"])
    fixture = path / "branch" / "all" / "max-windows.bin"
    if not fixture.exists():
        fixture = path / "branch" / str(best["seed"] - min(SEEDS)) / "max-windows.bin"
    (path / "timing-fixture.txt").write_text(str(fixture.resolve()) + "\n")
    print(f"FEL31 FIXTURE key={best['key']} windows={best['windows']} path={fixture}")
    if remaining or not counts["open", "before"] or not counts["unit_tile", "before"] or not unchanged:
        return 1
    print(f"FEL31 PASS cases={len(base)}")
    return 0


def replay_parity(path):
    expected = set(json.loads((path / "moments.expected.json").read_text()))
    base, branch, base_repeat, branch_repeat = (
        moments(path, side) for side in ("base", "branch", "base-repeat", "branch-repeat")
    )
    for rows in (base, branch, base_repeat, branch_repeat):
        if rows.keys() != expected:
            raise ValueError("parity requires every expected moment on all four replays")
    eligible = {key for key in expected
                if not branch[key]["attack_windows"] and not branch_repeat[key]["attack_windows"]}
    if not eligible:
        raise ValueError("no no-window parity moments")

    def differences(left, right):
        return {key for key in eligible if left[key]["content_digest"] != right[key]["content_digest"]}

    aa_base = differences(base, base_repeat)
    aa_branch = differences(branch, branch_repeat)
    ab = differences(base, branch) | differences(base_repeat, branch_repeat)
    ab_only = ab - aa_base - aa_branch
    for name, keys in (("aa_base", aa_base), ("aa_branch", aa_branch), ("ab", ab), ("ab_only", ab_only)):
        print(f"FEL31 PARITY MOMENTS {name}={','.join(sorted(keys)) or '-'}")
    print(f"FEL31 PARITY ROSTER moments={len(eligible)}")
    details = {key: [rows[key].get("content_inputs", [])
                     for rows in (base, base_repeat, branch, branch_repeat)] for key in sorted(ab_only)}
    (path / "ab-only.json").write_text(json.dumps(details, indent=2) + "\n")
    passed = not ab_only
    print(f"FEL31 PARITY aa_base={len(aa_base)} aa_branch={len(aa_branch)} ab={len(ab)} "
          f"ab_only={len(ab_only)} {'PASS' if passed else 'FAIL'}")
    return 0 if passed else 1


def parity(path):
    expected = {row["key"] for row in json.loads((path / "selection.json").read_text())}
    log = (path / "branch-native.log").read_text()
    observed = re.findall(r"^FEL31 PIXEL_IDENTITY key=(\S+) digests_equal=1$", log, re.M)
    if not expected or set(observed) != expected or len(observed) != len(expected):
        raise ValueError(f"pixel identity covered {len(observed)} of {len(expected)} expected moments")
    print(f"FEL31 UNCHANGED moments={len(expected)} differing=0 PASS")
    return 0


def timing(path):
    p50_deltas = []
    idle_deltas = []
    all_idle_zero = True
    for pair, sides in enumerate(PAIR_ORDER, 1):
        observed = {}
        for side in sides:
            log = (path / f"{pair}-{side}.log").read_text()
            line = re.search(r"^FEL31 TIMING key=(\S+) windows=(\d+) frames=600 idle=(\d+) "
                             r"rebuild_p50=([\d.]+) rebuild_p99=([\d.]+) paint_p50=([\d.]+) "
                             r"paint_p99=([\d.]+) paint_frames=(\d+)$", log, re.M)
            if not line:
                raise ValueError(f"{pair}-{side} missing complete timing row")
            observed[side] = line.groups()
        a, b = observed["base"], observed["branch"]
        if a[0] != b[0]:
            raise ValueError(f"pair {pair} used different fixtures")
        rebuild_p50, rebuild_p99, paint_p50, paint_p99 = (
            float(b[index]) - float(a[index]) for index in range(3, 7)
        )
        idle = int(b[2]) - int(a[2])
        all_idle_zero = all_idle_zero and int(a[2]) == int(b[2]) == 0
        p50_deltas.append(round(rebuild_p50, 3))
        idle_deltas.append(idle)
        print(f"FEL31 PERF pair={pair} order={'/'.join(sides)} "
              f"rebuild_p50_delta_ms={rebuild_p50:+.3f} rebuild_p99_delta_ms={rebuild_p99:+.3f} "
              f"paint_p50_delta_ms={paint_p50:+.3f} paint_p99_delta_ms={paint_p99:+.3f} "
              f"idle_base={a[2]} idle_branch={b[2]} paint_frames_base={a[7]} paint_frames_branch={b[7]}")
    p50 = median(p50_deltas)
    signs = {(delta > 0) - (delta < 0) for delta in p50_deltas}
    agreed = len(signs) == 1
    passed = agreed and p50 <= P50_BUDGET_MS and not any(idle_deltas) and all_idle_zero
    if not agreed:
        print("FEL31 PERF inconsistent pair signs")
    pairs = ",".join(f"{delta:+.3f}" for delta in p50_deltas)
    print(f"FEL31 PERF median_rebuild_delta_ms={p50:+.3f} pairs={pairs} "
          f"idle_deltas={idle_deltas} {'PASS' if passed else 'FAIL'}")
    return 0 if passed else 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    prepare = sub.add_parser("inputs")
    prepare.add_argument("reference", type=Path)
    prepare.add_argument("out", type=Path)
    prepare.add_argument("mode", choices=("headless", "native", "parity"))
    for name in ("census", "timing", "parity", "settled", "replay-parity"):
        sub.add_parser(name).add_argument("out", type=Path)
    args = parser.parse_args()
    if args.command == "inputs":
        inputs(args.reference, args.out, args.mode)
        return 0
    return {"census": census, "timing": timing, "parity": parity, "settled": settled,
            "replay-parity": replay_parity}[args.command](args.out)


if __name__ == "__main__":
    raise SystemExit(main())
