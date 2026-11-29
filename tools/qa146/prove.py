#!/usr/bin/env python3
"""Capture and compare the QA-146 hand pointer witnesses."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
from shutil import copytree
from statistics import median
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE.parent / "fel24"))
import prove as fel24  # noqa: E402
from measure import cross  # noqa: E402

RELEASE = "e20cebc1918fffd0b686dce084dc69cd68259dc1"
ROUND_ONE = "3d6c18619e8a98952877591844a69fcd888743bf"
FPS = 60
PINGPONG_SECONDS = 0.3
TRANSFER_SAMPLES = 28
MATRIX_WORKERS = 2
TASK_ID = os.environ.get("QA146_TASK_ID", "qa-146")
SIDES = ("release", "branch")
RESULT = fel24.status
HAND_INSTANCE_FILES = (
    "scripts/combat_hand_instances.gd",
    "scripts/combat_hand_instances.gd.uid",
    "scripts/combat_engine.gd",
    "scripts/battlefield_item_rules.gd",
    "scripts/defense_relic_rules.gd",
    "scripts/guided_combat_scenario.gd",
    "scripts/retained_hand_refresh.gd",
)


def stage(directory, revision=RELEASE):
    release = fel24.stage(directory, "release", release_commit=revision)
    for name in ("qa144", "qa146"):
        copytree(ROOT / "tools" / name, release / "tools" / name, dirs_exist_ok=True,
                 ignore=lambda _, names: set(names) & {"captures", "__pycache__"})
    branch = fel24.stage(directory, "branch", release)
    for relative in HAND_INSTANCE_FILES:
        (branch / relative).write_bytes((ROOT / relative).read_bytes())
    return {"release": release, "branch": branch}


def run_probe(project, output, fight, size, interactions, **options):
    script = options.pop("script", "tools/fel18/probe.gd")
    fel24.run_probe(project, output, fight, size, interactions, task_id=TASK_ID, script=script, **options)


def control_events(project, output):
    output.mkdir()
    env = dict(os.environ, LABYRINTH_DEMO="1", QA146_REPRO="1", QA144_CASE="hover",
               QA144_CUT="control", QA144_OUTPUT=str(output))
    with (output / "runner.log").open("w") as log:
        subprocess.run([sys.executable, str(ROOT / "tools/godot_task_runner.py"),
                        "--project", str(project), "--task-id", TASK_ID, "--stream", "--",
                        "godot", "--headless", "--fixed-fps", "120", "--path", ".",
                        "--script", "tools/qa144/resume_probe.gd"],
                       check=True, env=env, stdout=log, stderr=subprocess.STDOUT)
    return {row["event"]: row["data"]
            for row in map(json.loads, (output / "cut-control.jsonl").read_text().splitlines())}


def controls(projects, directory):
    reports = {}
    expected = {"release": "whirlwind_slash", "branch": "pale_spark"}
    for side, project in projects.items():
        output = directory / f"controls-{side}"
        events = control_events(project, output)
        repro = events["qa146_repro"]
        print(f"QA146 SIDE controls {side}")
        for line in (output / "runner.log").read_text().splitlines():
            if line.startswith("QA146 REPRO"):
                print(line, flush=True)
        differ = sum(bool(row["mismatches"]) for row in events["qa144_hover"]["rows"])
        reports[side] = (differ, len(events["qa144_hover"]["rows"]),
                         repro["activated"] == expected[side] and repro["drawn"] == "pale_spark")
    branch, branch_total, branch_repro = reports["branch"]
    release, release_total, release_repro = reports["release"]
    print(f"QA146 TRANSFER differing={branch}/{branch_total} release={release}/{release_total}", flush=True)
    return branch == 0 and branch_total == release_total == TRANSFER_SAMPLES and branch_repro and release_repro


def contains(quad, point):
    # Clockwise in viewport coordinates. Rect2 includes the top and left edges.
    sides = [cross(a, b, point) for a, b in zip(quad, quad[1:] + quad[:1])]
    return sides[0] >= 0 and sides[3] >= 0 and sides[1] > 0 and sides[2] > 0


def drawn(frame):
    if not frame["pointer_hover_allowed"]:
        return -1
    point = frame["pointer"]
    surfaces = []
    vacated = -1
    for card in frame["cards"]:
        if card["kind"] != "hand":
            continue
        if contains(card["quad"], point):
            surfaces.append((card["order"], card["slot"]))
        if "seal_quad" in card and contains(card["seal_quad"], point):
            surfaces.append((card["seal_order"], card["slot"]))
        if "watch_order" in card:
            surfaces.append((card["watch_order"], card["slot"]))
        if "pointer_rest_quad" in card and contains(card["pointer_rest_quad"], point):
            vacated = card["slot"]
    return max(surfaces)[1] if surfaces else vacated


def mismatches(frames):
    return [{"frame": frame["frame"], "hover": frame["hover_index"], "drawn": owner}
            for frame in frames if (owner := drawn(frame)) != frame["hover_index"]]


def trades(frames):
    # A held or monotone path can contain deliberate reversals between drag legs.
    # Match adjacent ownership runs within each segment and check the actual leg.
    runs = []
    for index, frame in enumerate(frames):
        owner = (frame["segment"], frame["sweep"], frame["hover_index"])
        if not runs or runs[-1][0] != owner:
            runs.append((owner, index))
    findings = []
    for ((first, left), (middle, change), (last, back)) in zip(runs, runs[1:], runs[2:]):
        if first != last or first[:2] != middle[:2] or min(first[2], middle[2]) < 0:
            continue
        if back - change + 1 > FPS * PINGPONG_SECONDS:
            continue
        points = [row["pointer"] for row in frames[change - 1:back + 1]]
        xs = [point[0] for point in points]
        ys = [point[1] for point in points]
        # Sweep labels are explicitly monotone in their main axis. A drag
        # leg may change both axes, and a hold has no motion on either.
        axes = (xs,) if first[1] else (xs, ys)
        if not all(axis == sorted(axis) or axis == sorted(axis, reverse=True) for axis in axes):
            continue
        findings.append({"from": first[2], "to": middle[2], "path": first[:2],
                         "frames": [frames[index]["frame"] for index in (max(left, change - 1), change, back)]})
    return findings


def capture_matrix_case(projects, directory, fight, size, release_recordings):
    paths = {side: directory / f"{side}-{fight}-{size}" for side in SIDES}
    if release_recordings:
        paths["release"] = release_recordings / f"release-{fight}-{size}"
    for side, project in projects.items():
        if release_recordings and side == "release":
            continue
        run_probe(project, paths[side], fight, size, fel24.INTERACTIONS,
                  replay=paths["release"] if side == "branch" else None,
                  extra_env={"QA146_IDENTITY": "1"})
    return paths


def matrix(projects, directory, release_recordings=None):
    clean = True
    with ThreadPoolExecutor(max_workers=MATRIX_WORKERS) as pool:
        recordings = {(fight, size): pool.submit(capture_matrix_case, projects, directory, fight, size, release_recordings)
                      for fight, size in fel24.CASES}
    for fight, size in fel24.CASES:
        paths = recordings[fight, size].result()
        results = {}
        for side in SIDES:
            print(f"QA146 SIDE {fight}/{size} {side}")
            traces = []
            for interaction in fel24.INTERACTIONS:
                trace = fel24.read(paths[side] / interaction / "trace.json")
                traces.append(trace)
                frames = trace["frames"]
                mismatch, reversals = mismatches(frames), trades(frames)
                label = f"{fight}/{size} {interaction}"
                print(f"QA146 IDENTITY {label} frames={len(frames)} mismatches={len(mismatch)} {RESULT(not mismatch)}")
                print(f"QA146 PINGPONG {label} trades={len(reversals)} {RESULT(not reversals)}")
                if not release_recordings or side == "branch":
                    (paths[side] / interaction / "identity.json").write_text(json.dumps(
                        {"mismatches": mismatch, "trades": reversals}, indent=2) + "\n")
                if side == "branch":
                    clean &= not mismatch and not reversals and not trace["issues"]
            hits, _, evidence = fel24.counts(traces)
            results[side] = hits
            if not release_recordings or side == "branch":
                (paths[side] / "findings.json").write_text(json.dumps(evidence, indent=2) + "\n")
        release, branch = results["release"], results["branch"]
        passes = (not any(branch.get(kind) for kind in ("scale pop", "isolated step"))
                  and sum(branch["order flip"].values()) <= sum(release["order flip"].values()))
        print(f"QA146 DETECTOR {fight}/{size} release={release} branch={branch} {RESULT(passes)}", flush=True)
        clean &= passes

    outputs = {side: directory / f"reduced-{side}" for side in SIDES}
    if release_recordings:
        outputs["release"] = release_recordings / "reduced-release"
    for side, project in projects.items():
        if release_recordings and side == "release":
            continue
        run_probe(project, outputs[side], "05", 5, ("sweep",), reduced=True,
                  replay=outputs["release"] if side == "branch" else None)
    release, branch = (fel24.read(outputs[side] / "sweep" / "trace.json") for side in SIDES)
    same = fel24.pose_equal(release, branch)
    print(f"QA146 REDUCED 05/5 sweep frames={len(branch['frames'])} {RESULT(same)}", flush=True)
    return clean and same


def holds(projects, directory):
    clean = True
    for side, project in projects.items():
        output = directory / f"holds-{side}"
        run_probe(project, output, "07", 7, (), script="tools/qa146/probe.gd",
                  extra_env={"QA146_HOLDS": "1", "QA146_IDENTITY": "1"})
        print(f"QA146 SIDE holds {side}")
        reports = {}
        failures = 0
        for case in fel24.read(output / "holds.json"):
            frames = case["frames"]
            owners = [case["after_motion"], *(frame["hover_index"] for frame in frames)]
            changes = [index for index, (before, after) in enumerate(zip(owners, owners[1:]))
                       if before != after]
            settled = round(1000 * changes[-1] / FPS) if changes else 0
            correct_handoff = case["case"].startswith("jump-") or case["handoff"] == case["target"]
            settle_frames = case["settle_frames"]
            passes = correct_handoff and len(frames) == FPS and (
                not changes or changes == settle_frames[:1]
            )
            label = case["case"]
            reports[label] = {"target": case["target"], "handoff": case["handoff"],
                              "after_motion": case["after_motion"], "changes": changes,
                              "settle_frames": settle_frames}
            print(f"QA146 HOLD {label} changes={len(changes)} settled_ms={settled} {RESULT(passes)}")
            failures += not passes
        print(f"QA146 HOLD SUMMARY cases={len(reports)} failures={failures}")
        if side == "branch":
            clean &= failures == 0
        (output / "identity.json").write_text(json.dumps(reports, indent=2) + "\n")
    return clean


def perf(projects, directory):
    rows = {side: [] for side in SIDES}
    for project in projects.values():
        fel24.instrument_fan(project, include_callbacks=True)
    for pair, order in enumerate(fel24.PAIR_ORDER, 1):
        for side in order:
            output = directory / f"perf-{pair}-{side}"
            run_probe(projects[side], output, "12", 10, ("sweep",), perf=True)
            rows[side].append(fel24.read(output / "perf.json"))
    clean = True
    for phase in fel24.PHASES:
        release, branch = ([row[phase] / row["frames"] for row in rows[side]] for side in SIDES)
        # The repeated pinned-release runs give an observed noise range.
        spread = max(release) - min(release)
        for pair, (ref, current) in enumerate(zip(release, branch), 1):
            passes = current - ref <= spread
            clean &= passes
            print(f"QA146 PERF {phase} pair={pair} release={ref:.3f} branch={current:.3f} "
                  f"spread={spread:.3f} us/frame {RESULT(passes)}")
        print(f"QA146 PERF MEDIAN {phase} release={median(release):.3f} branch={median(branch):.3f} us/frame")
    return clean


def movie_smoke(projects, directory):
    replay = ""
    for side, project in projects.items():
        output = directory / f"movie-{side}"
        run_probe(project, output, "05", 5, (), movie=True, script="tools/qa146/movie.gd",
                  extra_env={"LABYRINTH_CEL_LOOK": "all", "QA146_MOVIE_SIDE": side,
                             "QA146_MOVIE_REPLAY": replay})
        replay = str(output / "movie.json")
        for line in (output / "runner.log").read_text().splitlines():
            if line.startswith("QA146 "):
                print(line, flush=True)
    return True


def round2(projects, directory):
    results = {}
    for side, project in projects.items():
        output = directory / f"edge-{side}"
        run_probe(project, output, "05", 5, (), script="tools/qa146/round2.gd")
        results[side] = fel24.read(output / "round2.json")
        bottom = results[side]["vacated-strip"]
        print(f"QA146 R2 BOTTOM {side} frames={len(bottom['frames'])} "
              f"lower_steps={bottom['lower_steps']} lift_changes_after_settle={bottom['lift_changes_after_settle']}")
    clean = True
    for case, release in results["release"].items():
        branch = results["branch"][case]
        passed = not release["passed"] and branch["passed"]
        print(f"QA146 R2 {case} release={release['result']} branch={branch['result']} {RESULT(passed)}")
        clean &= passed
    return clean


def current_controls(directory):
    events = control_events(ROOT, directory / "current")
    rows = events["qa144_hover"]["rows"]
    matched = sum(not row["mismatches"] for row in rows)
    click = events["qa146_repro"]
    print(f"QA146 REPRO activated={click['activated']} drawn={click['drawn']}")
    passed = matched == len(rows) == TRANSFER_SAMPLES
    print(f"QA150 QA144 hit_eq_drawn={matched}/{len(rows)} {RESULT(passed)}")
    return passed and click["activated"] == click["drawn"] == "pale_spark"


def round4(directory):
    output = directory / "current"
    run_probe(ROOT, output, "05", 5, (), script="tools/qa146/round4.gd")
    for line in (output / "runner.log").read_text().splitlines():
        if line.startswith("QA146R4"):
            print(line)
    findings = fel24.read(output / "round4.json")
    passed = len(findings) == 4 and all(row["passed"] for row in findings.values())
    print(f"QA150 QA146 findings={len(findings)} {RESULT(passed)}")
    return passed


def main():
    actions = {"controls": controls, "matrix": matrix, "holds": holds, "perf": perf,
               "movie-smoke": movie_smoke, "round2": round2}
    current = {"current-controls": current_controls, "round4": round4}
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("proof", choices=actions | current)
    parser.add_argument("--release-recordings", type=Path, help="reuse pinned release traces for a matrix rerun")
    args = parser.parse_args()
    if args.release_recordings and args.proof != "matrix":
        parser.error("--release-recordings is only for matrix")
    captures = HERE / "captures"
    captures.mkdir(exist_ok=True)
    (captures / ".gdignore").touch()
    directory = Path(tempfile.mkdtemp(prefix=f"{args.proof}.", dir=captures))
    print(f"QA146 output {directory}", flush=True)
    if args.proof in current:
        return 0 if current[args.proof](directory) else 1
    if args.release_recordings:
        return 0 if matrix(stage(directory), directory, args.release_recordings.resolve()) else 1
    revision = ROUND_ONE if args.proof == "round2" else RELEASE
    return 0 if actions[args.proof](stage(directory, revision), directory) else 1


if __name__ == "__main__":
    raise SystemExit(main())
