"""Compare retained unit rim and attack inputs and plan matched native captures."""
import argparse
from collections import Counter
import json
import os
from pathlib import Path
import re
from statistics import median
import subprocess
import sys

SIDES = ("base", "branch")
BODY_CAUSES = {"unit", "dragon", "mixed"}
KINDS = ("unit", "dragon", "prop", "mixed")
PERF_LIMIT_MS = 0.10


def jsonl(path):
    return [json.loads(line) for line in path.read_text().splitlines() if line]


def replay(out, side):
    return {row["key"]: row for path in sorted((out / side).glob("*/moments.jsonl")) for row in jsonl(path)}


def inputs(reference, out, mode):
    moments = jsonl(reference / "moments.jsonl")
    transcript = jsonl(reference / "inputs.jsonl")
    selection = []
    if mode in ("headless", "native", "pixels"):
        census_dir = Path(os.environ.get("FEL35_CENSUS", Path(__file__).resolve().parent))
        roster = "pixel-roster.json" if mode == "pixels" else "native-roster.json"
        selection = json.loads((census_dir / roster).read_text())
        if not selection:
            raise ValueError("native roster has no matched unit-hidden moments")
        if mode in ("native", "pixels"):
            required = [{"pattern": f"{row['rank']:02d}-{row['key']}.png", "width": 1920, "height": 1080}
                        for row in selection]
            (out / "native-contract.json").write_text(json.dumps({"min_images": len(required), "required_images": required}))
    elif mode == "controls":
        keys = set(json.loads(Path(os.environ["FEL35_CONTROL_KEYS"]).read_text()))
        selection = [{"key": row["key"], "seed": row["seed"], "phase_control": True} for row in moments if row["key"] in keys]
        if not selection or {row["key"] for row in selection} != keys:
            raise ValueError("phase control needs valid moment keys")
    if selection and mode != "headless":
        transcript = [row for row in transcript if row["seed"] in {frame["seed"] for frame in selection}]
    (out / "selection.json").write_text(json.dumps(selection))
    (out / "inputs.jsonl").write_text("".join(json.dumps(row) + "\n" for row in transcript))
    (out / "moments.expected.json").write_text(json.dumps([row["key"] for row in moments]))
    print(f"FEL35 INPUTS mode={mode} moments={len(moments)} selected={len(selection)}")


def prop_rims(moment):
    # A padded draw rectangle alone can intersect a pillar without hiding
    # any opaque subject pixel. Count the prop rims witnessed by the sampler.
    return {key: (row["on"], row["prop_projection"])
            for key, row in moment["rims"].items() if row["on"] and row["prop"] and row["prop_projection"]}


def stable_content(moment):
    # Trap animation and pickup bob already vary between independent replays.
    return {tile: [(kind, mask, on) for kind, mask, _, on in subjects if kind == "attack"]
            for tile, _, _, subjects in moment["content_inputs"] if any(subject[0] == "attack" for subject in subjects)}


def differences(a, b, project):
    left, right = project(a), project(b)
    return {key for key in left.keys() | right.keys() if left.get(key) != right.get(key)}


def outlines(moment):
    return {tile: (paint, rows) for tile, paint, rows in moment["outlines"]}


def has_body_binding(row):
    return bool(row.get("on") and row.get("bindings", row.get("paint_rows", 0)) > 0)



def census(out, controls=None):
    expected = set(json.loads((out / "moments.expected.json").read_text()))
    left, right = (replay(out, side) for side in SIDES)
    if left.keys() != expected or right.keys() != expected:
        raise ValueError(f"incomplete paired moment roster: base={len(left)} branch={len(right)} expected={len(expected)}")
    capture_keys = {row["key"] for row in json.loads((out / "selection.json").read_text())}
    for side, rows in zip(SIDES, (left, right)):
        if {row["key"] for row in rows.values() if row.get("settled_capture")} != capture_keys:
            raise ValueError(f"{side} replay does not match the selected capture roster")
    repeats = [replay(controls, side) for side in SIDES] if controls else [{}, {}]
    counts = Counter()
    bad = {}
    roster = []
    controlled = set()
    for key, before in left.items():
        after = right[key]
        relevant = False
        selected = []
        for actor, old in before["rims"].items():
            cause = old["cause"]
            if cause not in KINDS:
                continue
            new = after["rims"].get(actor, {})
            if cause in BODY_CAUSES:
                relevant = True
                counts[cause, "before"] += not has_body_binding(old)
                if not has_body_binding(new):
                    counts[cause, "after"] += 1
                    print("FEL35 UNBOUND", key, actor, json.dumps({"base": old, "branch": new}, sort_keys=True))
                elif before["moment"] == "player_turn":
                    selected.append(actor)
            else:
                counts["prop", "before"] += not old["on"]
                counts["prop", "after"] += not new.get("on")
        # Include any threshold-qualified subject found by the branch replay.
        relevant |= any(row["cause"] in BODY_CAUSES or (row["on"] and row["body"])
                        for row in after["rims"].values())
        if selected:
            roster.append({"key": key, "rank": 0, "seed": before["seed"], "expected_units": sorted(selected)})
        categories = [("prop", prop_rims), ("outlines", outlines)]
        if not relevant:
            categories.append(("unchanged", stable_content))
        for category, project in categories:
            changed = differences(before, after, project)
            witnessed = set()
            if category == "outlines":
                context = before.get("outline_context", {}).keys() | after.get("outline_context", {}).keys()
                before_ink, after_ink = project(before), project(after)
                # Review fixes change the stencil or which entry exists. The
                # shared red outline operations must match whenever both do.
                witnessed = {tile for tile in changed & context
                             if tile not in before_ink or tile not in after_ink
                             or before_ink[tile][0] == after_ink[tile][0]}
                counts["outlines", "review_cases"] += len(witnessed)
                changed -= witnessed
            if key in repeats[0] and key in repeats[1]:
                reproduced = differences(before, repeats[0][key], project) | differences(after, repeats[1][key], project)
                if changed & reproduced:
                    controlled.add(key)
                changed -= reproduced
            if changed:
                bad.setdefault(key, {})[category] = sorted(changed)
            counts[category, "changed"] += len(changed) if category != "unchanged" else bool(changed)
            counts[category, "unchanged"] += len(project(before).keys() - changed - witnessed) if category != "unchanged" else 1 - bool(changed)
    for cause in KINDS:
        before, after = counts[cause, "before"], counts[cause, "after"]
        if cause in BODY_CAUSES:
            print(f"FEL35 HIDDEN_UNIT behind={cause} before={before} after=unverified unbound={after}")
        else:
            print(f"FEL35 HIDDEN_UNIT behind={cause} before={before} after={after} evidence=gate")
    for label, category in (("PROP_RIMS", "prop"), ("OUTLINES", "outlines"), ("UNCHANGED", "unchanged")):
        field = "moments" if category == "unchanged" else "unchanged"
        print(f"FEL35 {label} {field}={counts[category, 'unchanged']} changed={counts[category, 'changed']}")
    print(f"FEL35 SAME_REVISION_PHASE_CONTROLS moments={len(controlled)}")
    print(f"FEL35 F33_OUTLINE_REVIEW_CASES {counts['outlines', 'review_cases']}")
    print(f"FEL35 SETTLED CAPTURES base={len(capture_keys)} branch={len(capture_keys)} PASS")
    if bad:
        print("FEL35 DIFFERENCES", json.dumps(bad, sort_keys=True))
    (out / "stable-differences.json").write_text(json.dumps(sorted(bad)))
    for rank, frame in enumerate(sorted(roster, key=lambda frame: frame["key"]), 1):
        frame["rank"] = rank
    (out / "native-roster.json").write_text(json.dumps(roster))
    pixel_roster = []
    bindings = 0
    for key, moment in sorted(right.items()):
        targets = sorted(actor for actor, row in moment["rims"].items()
                         if row["cause"] in BODY_CAUSES and row["on"] and row["alpha"] > 0)
        if targets:
            bindings += sum(moment["rims"][actor]["bindings"] for actor in targets)
            pixel_roster.append({"rank": len(pixel_roster) + 1, "key": key, "seed": moment["seed"],
                                 "expected_units": targets, "pixel_census": True})
    (out / "pixel-roster.json").write_text(json.dumps(pixel_roster))
    print(f"FEL35 R2_CENSUS restored_by_pixels=0 bindings={bindings} readback=unavailable")
    fixtures = [(path, json.loads(path.read_text())) for path in sorted((out / "branch").glob("*/timing.json"))]
    path, fixture = max(fixtures, key=lambda pair: pair[1]["busy"])
    timing_fixture = path.with_suffix(".bin").resolve()
    (out / "timing-fixture.txt").write_text(str(timing_fixture) + "\n")
    print(f"FEL35 FIXTURE key={fixture['key']} busy={fixture['busy']} path={timing_fixture}")
    if bad or any(counts[cause, "after"] for cause in KINDS) or not all(counts[cause, "before"] for cause in BODY_CAUSES):
        return 1
    print(f"FEL35 PASS cases={len(left)}")
    return 0


def settled(out):
    expected = {row["key"] for row in json.loads((out / "selection.json").read_text())}
    for side in SIDES:
        rows = jsonl(out / f"{side}-frames/moments.jsonl")
        if len(rows) != len(expected) or {row["key"] for row in rows} != expected:
            raise ValueError(f"{side} is missing a required hidden-unit capture")
    print(f"FEL35 SETTLED CAPTURES base={len(expected)} branch={len(expected)} PASS")
    return 0


def pixels(out):
    selection = json.loads((out / "selection.json").read_text())
    captured = jsonl(out / "branch-frames/moments.jsonl")
    if {row["key"] for row in captured} != {row["key"] for row in selection} or len(captured) != len(selection):
        raise ValueError("native checker census missed a selected moment")
    captures = {row["key"]: row for row in captured}
    verified = bindings = 0
    blocked = False
    for selected in selection:
        key = selected["key"]
        frame = out / "branch-frames" / f"{selected['rank']:02d}-{key}.png"
        if not frame.is_file() or Path(captures[key].get("frame", "")).resolve() != frame.resolve():
            raise ValueError(f"native checker census lacks the matching frame at {key}")
        path = frame.with_suffix(".png.json")
        rows = json.loads(path.read_text())
        if sorted(row["key"] for row in rows) != sorted(selected["expected_units"]):
            raise ValueError(f"native checker census missed a selected unit at {key}")
        for row in rows:
            if row.get("checker_pixels", 0) <= 0:
                print(f"BLOCKER_checker {key} actor={row['key']} frame={frame}", file=sys.stderr)
                blocked = True
                continue
            verified += 1
            bindings += row["bindings"]
    if blocked:
        return 1
    print(f"FEL35 R2_CENSUS restored_by_pixels={verified} bindings={bindings}")
    return 0


def fel33(census_dir, baseline, out, controls_dir=None, baseline_controls=None):
    """Run the original fel-33 gate with the fel-31 observations and this replay."""
    out.mkdir(parents=True, exist_ok=True)
    (out / "moments.expected.json").write_bytes((census_dir / "moments.expected.json").read_bytes())
    for side, source in (("base", baseline / "base"), ("branch", census_dir / "branch")):
        (out / side).symlink_to(source.resolve(), target_is_directory=True)
    prior = Path(__file__).resolve().parent.parent / "fel33" / "proof.py"
    command = [sys.executable, str(prior), "census", str(out)]
    if controls_dir:
        controls = out / "controls"
        controls.mkdir()
        (controls / "base").symlink_to((baseline_controls / "base").resolve(), target_is_directory=True)
        (controls / "branch").symlink_to((controls_dir / "branch").resolve(), target_is_directory=True)
        command.extend(("--controls", str(controls)))
    return subprocess.run(command, check=False).returncode


def timing(out):
    pairs = []
    for index in range(1, 4):
        sample = {}
        for side in SIDES:
            log = (out / f"{index}-{side}.log").read_text()
            row = re.search(r"^FEL35 TIMING (key=\S+ frames=\d+ idle=\d+ p50=\d+\.\d+ p99=\d+\.\d+)$", log, re.M)
            if not row:
                raise ValueError(f"missing timing row {index}-{side}")
            sample[side] = dict(re.findall(r"(\w+)=(\S+)", row[1]))
        pairs.append(sample)
    if len({record["key"] for pair in pairs for record in pair.values()}) != 1:
        raise ValueError("matched samples must use the same timing fixture")
    deltas = []
    for index, pair in enumerate(pairs, 1):
        before, after = (float(pair[side]["p50"]) for side in SIDES)
        delta = after - before
        deltas.append(delta)
        base_idle, branch_idle = (int(pair[side]["idle"]) for side in SIDES)
        if pair["base"]["frames"] != pair["branch"]["frames"] or base_idle != branch_idle:
            raise ValueError(f"unmatched frame or idle rebuild counts for pair {index}")
        print(f"FEL35 PERF pair={index} board_draw_ms before={before:.3f} after={after:.3f} "
              f"delta={delta:+.3f} idle={base_idle}/{branch_idle}")
    delta = median(deltas)
    chosen = pairs[deltas.index(delta)]
    base, branch = (float(chosen[side]["p50"]) for side in SIDES)
    passed = delta < PERF_LIMIT_MS
    print(f"FEL35 PERF board_draw_ms before={base:.3f} after={branch:.3f} delta={delta:+.3f} {'PASS' if passed else 'FAIL'}")
    return 0 if passed else 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    prepare = commands.add_parser("inputs")
    prepare.add_argument("reference", type=Path)
    prepare.add_argument("out", type=Path)
    prepare.add_argument("mode", choices=("headless", "native", "controls", "pixels"))
    for name in ("census", "settled", "timing", "pixels"):
        command = commands.add_parser(name)
        command.add_argument("out", type=Path)
        if name == "census":
            command.add_argument("--controls", type=Path)
    old = commands.add_parser("fel33")
    old.add_argument("census_dir", type=Path)
    old.add_argument("baseline", type=Path)
    old.add_argument("out", type=Path)
    old.add_argument("--controls", type=Path)
    old.add_argument("--baseline-controls", type=Path)
    args = parser.parse_args()
    if args.command == "inputs":
        return inputs(args.reference, args.out, args.mode)
    if args.command == "census":
        return census(args.out, args.controls)
    if args.command == "fel33":
        if bool(args.controls) != bool(args.baseline_controls):
            parser.error("fel33 phase controls require both revisions")
        return fel33(args.census_dir, args.baseline, args.out, args.controls, args.baseline_controls)
    return {"settled": settled, "timing": timing, "pixels": pixels}[args.command](args.out)


if __name__ == "__main__":
    raise SystemExit(main())
