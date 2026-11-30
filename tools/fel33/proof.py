"""Check six-seed occlusion evidence and prepare the native capture roster."""
import argparse
from collections import Counter
import json
import os
from pathlib import Path
import re
from statistics import median

ROOT = Path(__file__).resolve().parents[2]
THRESHOLD = 0.40
REBUILD_BUDGET_MS = 0.10
DRAGONS = {"vyraketh", "zekarion", "noctyrax", "kaelthar", "iskaldra", "tharokh"}
REQUIRED = {1: [(4, 3), (4, 2)], 3: [(3, 3)], 6: [(5, 6)]}
PAIR_ORDER = (("base", "branch"), ("branch", "base"), ("base", "branch"))
ANIMATED_SUBJECTS = {"loot", "trap", "surface"}


def jsonl(path):
    return [json.loads(line) for line in path.read_text().splitlines() if line]


def body_depth_tile(cause):
    x, y = cause["tile"]
    return (x + 1, y + 1) if cause["what"] in DRAGONS else (x, y)


def native_roster(reference, original):
    ranked = json.loads((reference / "selection.json").read_text())
    ranks = {row["key"]: row["rank"] for row in ranked}
    fixed = {row["key"]: REQUIRED[row["rank"]] for row in ranked if row["rank"] in REQUIRED}
    candidates = []
    for row in original:
        if row["moment"] != "player_turn":
            continue
        tiles = {}
        for flag in row["flags"]:
            if flag["kind"] != "telegraph" or flag["what"] != "enemy telegraph":
                continue
            tile = tuple(flag["tile"])
            hidden = sum(cause["fraction"] for cause in flag["by"]
                         if cause["kind"] == "unit" and body_depth_tile(cause) != tile)
            if hidden >= THRESHOLD:
                tiles[tile] = hidden
        if row["key"] in fixed:
            required = fixed[row["key"]]
            if not set(required) <= tiles.keys():
                raise ValueError(f"reference lost expected unit-hidden tile at {row['key']}")
            candidates.append((True, max(tiles.values()), row, required))
        elif tiles:
            candidates.append((False, max(tiles.values()), row, sorted(tiles)))
    candidates.sort(key=lambda item: (-item[0], -item[1], item[2]["key"]))
    result = []
    next_rank = max(ranks.values()) + 1
    for _, _, row, tiles in candidates[:10]:
        rank = ranks.get(row["key"])
        if rank is None:
            rank = next_rank
            next_rank += 1
        result.append({"rank": rank, "seed": row["seed"], "key": row["key"], "expected_tiles": tiles})
    if len(result) != 10 or not REQUIRED.keys() <= {row["rank"] for row in result}:
        raise ValueError("incomplete ten-frame native roster")
    return sorted(result, key=lambda row: row["rank"])


def inputs(reference, out, mode):
    original = jsonl(reference / "moments.jsonl")
    transcript = jsonl(reference / "inputs.jsonl")
    if {row["seed"] for row in transcript} != set(range(30001, 30007)):
        raise ValueError("expected the original six seed transcripts")
    selection = json.loads((reference / "selection.json").read_text())
    if mode == "native":
        selection = native_roster(reference, original)
        required = [{"pattern": f"{row['rank']:02d}-{row['key']}.png", "width": 1920, "height": 1080}
                    for row in selection]
        (out / "native-contract.json").write_text(json.dumps({
            "min_images": len(selection), "expected_sizes": ["1920x1080"], "required_images": required}))
        print("FEL33 ROSTER", " ".join(f"{row['rank']:02d}:{row['key']}:{row['expected_tiles']}" for row in selection))
    elif mode == "parity":
        census = Path(os.environ["FEL33_CENSUS"])
        selection = [{"key": row["key"], "seed": row["seed"], "identity": True}
                     for row in replay_moments(census, "branch")
                     if row["moment"] == "player_turn" and without_unit_ink(row)]
    elif mode == "controls":
        keys = set(json.loads(Path(os.environ["FEL33_CONTROL_KEYS"]).read_text()))
        selection = [{"key": row["key"], "seed": row["seed"], "phase_control": True}
                     for row in original if row["key"] in keys]
        if not keys or {row["key"] for row in selection} != keys:
            raise ValueError("phase control requires valid census moment keys")
    if mode != "headless":
        transcript = [row for row in transcript if row["seed"] in {frame["seed"] for frame in selection}]
    (out / "selection.json").write_text(json.dumps(selection))
    (out / "inputs.jsonl").write_text("".join(json.dumps(row) + "\n" for row in transcript))
    (out / "moments.expected.json").write_text(json.dumps([row["key"] for row in original]))
    print(f"FEL33 INPUTS mode={mode} moments={len(original)} selected={len(selection)}")


def by_tile(rows):
    return {tuple(row["tile"]): row for row in rows}


def without_unit_ink(row):
    return not row["unit_windows"] and not row["visible_unit_windows"]


def prop_roster(row):
    return {tuple(attack["tile"]): (attack["occupied"], attack["unrestored"] >= THRESHOLD)
            for attack in row["attacks"] if attack["covered"] >= THRESHOLD}


def stable_content_differences(left, right):
    # The two replays do not share a clock. Each of these subjects owns
    # animated masks in fel-31, and fades can be on different iterations.
    def index(row):
        return {tile: (depth, bounds, subjects)
                for tile, depth, bounds, subjects in row["content_inputs"]}

    def static(screen):
        return [(kind, mask, on) for kind, mask, _, on in screen[2] if kind not in ANIMATED_SUBJECTS]

    a, b = index(left), index(right)
    differences = set()
    for tile in a.keys() | b.keys():
        before = a.get(tile, ("", "", []))
        after = b.get(tile, ("", "", []))
        if static(before) != static(after):
            differences.add(tile)
        elif static(before) and all(subject[0] not in ANIMATED_SUBJECTS for screen in (before, after)
                                    for subject in screen[2]) and before[:2] != after[:2]:
            differences.add(tile)
    return differences


def replay_moments(out, side):
    return [row for path in sorted((out / side).glob("*/moments.jsonl")) for row in jsonl(path)]


def census(out, controls=None):
    expected = set(json.loads((out / "moments.expected.json").read_text()))
    left, right = [replay_moments(out, side) for side in ("base", "branch")]
    for side, rows in zip(("base", "branch"), (left, right)):
        if len(rows) != len(expected) or {row["key"] for row in rows} != expected:
            raise ValueError(f"{side} replay does not match the complete moment roster")
    counts = Counter()
    props = Counter()
    mismatches = []
    unresolved = []
    differences = []
    replay_phases = []
    reproduced = []
    repeats = ({row["key"]: row for row in replay_moments(controls, side)}
               for side in ("base", "branch")) if controls else ({}, {})
    base_repeat, branch_repeat = repeats
    if controls and (not base_repeat or base_repeat.keys() != branch_repeat.keys()):
        raise ValueError("phase controls need matching baseline and branch moment keys")
    prop_differences = []
    unchanged = 0
    matched = {row["key"]: row for row in right}
    for a in left:
        b = matched[a["key"]]
        if without_unit_ink(b):
            unchanged += 1
            if a["content_digest"] != b["content_digest"]:
                changed = stable_content_differences(a, b)
                key = a["key"]
                if not changed:
                    replay_phases.append(key)
                elif (key in base_repeat and without_unit_ink(branch_repeat[key])
                      and changed <= (stable_content_differences(a, base_repeat[key])
                                      | stable_content_differences(b, branch_repeat[key]))):
                    reproduced.append(key)
                else:
                    differences.append(key)
        if a["moment"] != "player_turn":
            continue
        if prop_roster(a) != prop_roster(b):
            prop_differences.append(a["key"])
        for stage, row in (("before", a), ("after", b)):
            for attack in row["attacks"]:
                if attack["covered"] >= THRESHOLD:
                    category = "unit_tile" if attack["occupied"] else "open"
                    props[category, stage] += 1
                    if attack["unrestored"] >= THRESHOLD:
                        props["unrestored", stage] += 1
        a_units, b_units = by_tile(a["unit_attacks"]), by_tile(b["unit_attacks"])
        for tile, before in a_units.items():
            for cause in ("unit", "dragon"):
                if before[cause] < THRESHOLD:
                    continue
                counts[cause, "before"] += 1
                after = b_units.get(tile, {})
                if after.get(cause, 0.0) < THRESHOLD:
                    mismatches.append((a["key"], tile, cause, before[cause], after.get(cause)))
                elif after.get(cause + "_remaining", 1.0) >= THRESHOLD:
                    counts[cause, "after"] += 1
                    unresolved.append((a["key"], tile, cause, after))
    fields = " ".join(f"cause={cause} before={counts[cause, 'before']} after={counts[cause, 'after']}"
                      for cause in ("unit", "dragon"))
    hidden_ok = not unresolved and not mismatches and all(counts[cause, "before"] for cause in ("unit", "dragon"))
    print(f"FEL33 HIDDEN_ATTACK {fields} {'PASS' if hidden_ok else 'FAIL'}")
    for row in unresolved:
        print("FEL33 UNRESTORED", row)
    for row in mismatches:
        print("FEL33 GEOMETRY_MISMATCH", row)
    prop_ok = not prop_differences and all(props[cat, "before"] == props[cat, "after"]
                                          for cat in ("unit_tile", "open", "unrestored"))
    fields = " ".join(f"{cat}_before={props[cat, 'before']} {cat}_after={props[cat, 'after']}"
                      for cat in ("open", "unit_tile", "unrestored"))
    print(f"FEL33 PROP_UNCHANGED {fields} {'PASS' if prop_ok else 'FAIL'}")
    if prop_differences:
        print("FEL33 PROP_ROSTER_DIFFERENCES", " ".join(prop_differences))
    print(f"FEL33 UNCHANGED moments={unchanged} differing={len(differences)} {'PASS' if not differences else 'FAIL'}")
    if differences:
        print("FEL33 RETAINED_INPUT_DIFFERENCES", " ".join(differences))
    print(f"FEL33 REPLAY_PHASE_DIFFERENCES moments={len(replay_phases)}")
    print(f"FEL33 SAME_REVISION_PHASE_CONTROLS moments={len(reproduced)}")
    (out / "replay-phase-differences.json").write_text(json.dumps(replay_phases) + "\n")
    diff_file = "unresolved-after-controls.json" if controls else "stable-differences.json"
    (out / diff_file).write_text(json.dumps(differences) + "\n")
    fixtures = [(path, json.loads(path.read_text())) for path in sorted((out / "branch").glob("*/max-unit-windows.json"))]
    marker, best = max(fixtures, key=lambda fixture: fixture[1]["windows"])
    fixture = marker.with_suffix(".bin").resolve()
    (out / "timing-fixture.txt").write_text(str(fixture) + "\n")
    print(f"FEL33 FIXTURE key={best['key']} windows={best['windows']} path={fixture}")
    if not hidden_ok or not prop_ok or differences:
        return 1
    print(f"FEL33 PASS cases={len(left)}")
    return 0


def timing(out):
    deltas = []
    idle = []
    keys = set()
    for index, order in enumerate(PAIR_ORDER, 1):
        pair = {}
        for side in order:
            log = (out / f"{index}-{side}.log").read_text()
            line = re.search(r"^FEL33 TIMING key=(\S+) windows=(\d+) frames=600 idle=(\d+) "
                             r"rebuild_p50=([\d.]+) rebuild_p99=([\d.]+) paint_p50=([\d.]+) "
                             r"paint_p99=([\d.]+) paint_frames=(\d+)$", log, re.M)
            if not line:
                raise ValueError(f"missing complete {index}-{side} timing row")
            keys.add(line[1])
            pair[side] = line
        base, branch = pair["base"], pair["branch"]
        delta = float(branch[4]) - float(base[4])
        deltas.append(delta)
        idle.append(int(branch[3]) - int(base[3]))
        print(f"FEL33 PERF pair={index} order={'/'.join(order)} rebuild_p50_delta_ms={delta:+.3f} "
              f"idle_base={base[3]} idle_branch={branch[3]} unit_windows={branch[2]}")
    good = len(keys) == 1 and median(deltas) <= REBUILD_BUDGET_MS and not any(idle)
    print(f"FEL33 PERF median_rebuild_delta_ms={median(deltas):+.3f} idle_deltas={idle} {'PASS' if good else 'FAIL'}")
    return 0 if good else 1


def settled(out):
    expected = {row["key"] for row in json.loads((out / "selection.json").read_text())}
    for side in ("base", "branch"):
        rows = jsonl(out / f"{side}-frames/moments.jsonl")
        if len(rows) != len(expected) or {row["key"] for row in rows} != expected:
            raise ValueError(f"{side} is missing an expected capture")
    print(f"FEL33 SETTLED CAPTURES base={len(expected)} branch={len(expected)} PASS")
    return 0


def parity(out):
    expected = {row["key"] for row in json.loads((out / "selection.json").read_text())}
    got = re.findall(r"^FEL33 PIXEL_IDENTITY key=(\S+) digests_equal=1$", (out / "branch-native.log").read_text(), re.M)
    if not expected or set(got) != expected or len(got) != len(expected):
        raise ValueError(f"pixel identity covered {len(got)} of {len(expected)} selected moments")
    print(f"FEL33 UNCHANGED moments={len(expected)} differing=0 PASS")
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    select = sub.add_parser("inputs")
    select.add_argument("reference", type=Path)
    select.add_argument("out", type=Path)
    select.add_argument("mode", choices=("headless", "native", "parity", "controls"))
    commands = {"census": census, "timing": timing, "settled": settled, "parity": parity}
    for name in commands:
        command = sub.add_parser(name)
        command.add_argument("out", type=Path)
        if name == "census":
            command.add_argument("--controls", type=Path)
    args = parser.parse_args()
    if args.command == "inputs":
        inputs(args.reference, args.out, args.mode)
        return 0
    if args.command == "census":
        return census(args.out, args.controls)
    return commands[args.command](args.out)


if __name__ == "__main__":
    raise SystemExit(main())
