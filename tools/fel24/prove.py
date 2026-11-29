#!/usr/bin/env python3
"""Replay the fel-18 hand interactions against release and the current source."""
import argparse
from collections import Counter
import json
import os
from pathlib import Path
from statistics import median
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE.parent / "fel18"))
from measure import by_segment, findings, in_front  # noqa: E402

CASES = (("02", 3), ("05", 5), ("07", 7), ("12", 10))
INTERACTIONS = ("sweep", "drag")
PHASES = ("tween", "layout")
PAIR_ORDER = (("release", "branch"), ("branch", "release"), ("release", "branch"))
POSE_EPSILON = 0.00025
PRODUCT_FILES = ("scripts/card_widget.gd", "scripts/hand_fan_container.gd", "scripts/run_scene.gd")


def read(path):
    return json.loads(path.read_text())


def stage(directory, side, release=None, *, release_commit=None):
    project = directory / side
    if release is None:
        env = dict(os.environ)
        if release_commit:
            env["FEL24_RELEASE_COMMIT"] = release_commit
        subprocess.run([str(HERE / "stage_release.sh"), str(project)], env=env, check=True)
    else:
        subprocess.run(["cp", "-cR", str(release), str(project)], check=True)
    if side == "branch":
        for relative in PRODUCT_FILES:
            (project / relative).write_bytes((ROOT / relative).read_bytes())
    # The movie-only clock also drives the headless comparison through the
    # existing fixed 60 Hz loop. This avoids using wall time for play flight
    # and unlock, and avoids asking the dummy renderer to write a movie.
    clock = project / "scripts/presentation_clock.gd"
    source = clock.read_text().replace(
        'static var _movie_fps: int = _read_movie_fps() if not Engine.get_write_movie_path().is_empty() else 0',
        'static var _movie_fps: int = DEFAULT_MOVIE_FPS',
    ).replace(
        'if Engine.get_write_movie_path().is_empty(): return Time.get_ticks_usec()',
        'if _movie_fps == 0: return Time.get_ticks_usec()',
    )
    clock.write_text(source)
    return project


def run_probe(project, output, fight, size, interactions, *, replay=None, reduced=False,
              perf=False, movie=False, task_id="fel-24", script="tools/fel18/probe.gd", extra_env=None):
    output.mkdir()
    environment = {
        **os.environ, "FEL18_DRY_RUN": "1", "FEL18_CAPTURE_DIR": str(output),
        "FEL18_FIGHT": fight, "FEL18_HAND_SIZE": str(size), "FEL18_INTERACTIONS": ",".join(interactions),
        "FEL18_REPLAY_DIR": str(replay) if replay else "", "FEL18_REDUCED_MOTION": str(int(reduced)),
        "FEL18_FIXED_DRAG_TAIL": "1", "FEL18_POINTER_SWEEP_ONLY": "1", "FEL18_PERF": str(int(perf)), "FEL18_MOVIE": str(int(movie)), "LABYRINTH_CEL_LOOK": "off",
    }
    environment.update(extra_env or {})
    command = [
        sys.executable, str(ROOT / "tools/godot_task_runner.py"), "--project", str(project),
        "--task-id", task_id, "--stream", "--", "godot", "--headless", "--fixed-fps", "60",
        "--path", ".", "--script", script,
    ]
    with (output / "runner.log").open("w") as logfile:
        result = subprocess.run(command, cwd=ROOT, env=environment, stdout=logfile, stderr=subprocess.STDOUT)
    lines = (output / "runner.log").read_text().splitlines()
    for line in lines:
        if line.startswith(("FEL18 ", "FEL24 ")):
            print(line, flush=True)
    if result.returncode:
        raise SystemExit(f"Probe exited {result.returncode}. See {output / 'runner.log'}.")


def hover_sequence(release, branch):
    base = by_segment(release)
    current = by_segment(branch)
    if base.keys() != current.keys() or release["motion_points"] != branch["motion_points"]:
        return False
    return all(
        [(f["hover_index"], f["pointer"]) for f in frames]
        == [(f["hover_index"], f["pointer"]) for f in current[segment]]
        for segment, frames in base.items()
    )


def pose_equal(release, branch):
    def equal(a, b):
        if isinstance(a, list):
            return isinstance(b, list) and len(a) == len(b) and all(equal(i, j) for i, j in zip(a, b))
        if isinstance(a, float):
            return abs(a - b) <= POSE_EPSILON
        return a == b

    def pose(frame):
        return [[c[key] for key in ("id", "slot", "kind", "quad", "scale", "rotation", "alpha", "order")]
                for c in frame["cards"]]
    return hover_sequence(release, branch) and equal(
        [pose(f) for f in release["frames"]], [pose(f) for f in branch["frames"]],
    )


def order_flip_cause(before, after, old_pair, new_pair):
    front = 0 if in_front(*new_pair) else 1
    old_front, new_front = old_pair[front], new_pair[front]
    hovered = after["hover"]
    if (
        old_front["kind"] == new_front["kind"] == "hand"
        and hovered != before["hover"]
        and new_front["node"] == old_front["node"] == hovered
        and new_front["slot_z"] > old_front["slot_z"]
        and all(in_front(new_front, card) for card in after["cards"]
                if card["kind"] == "hand" and card["node"] != new_front["node"])
    ):
        return "handoff"
    old_back, new_back = old_pair[1 - front], new_pair[1 - front]
    if (
        new_back["kind"] == "hand"
        and new_back["node"] != hovered
        and new_back["slot_z"] == new_back["fan_z"]
        and new_back["settled_scale"]
    ):
        if (
            old_back["kind"] == "hand"
            and old_back["node"] == new_back["node"]
            and old_back["slot_z"] > old_back["fan_z"]
        ) or (old_back["kind"] == "drag" and before["drag_cancel"]):
            return "rest_return"
    return "other"


def counts(traces):
    kept = Counter()
    excluded = Counter()
    order_causes = dict.fromkeys(("handoff", "rest_return", "other"), 0)
    evidence = []
    for trace in traces:
        hits, _ = findings(trace, classify_order_flip=order_flip_cause)
        frames = trace["frames"]
        for hit in hits:
            index = hit["frame"]
            before, after = frames[index - 1:index + 1]
            reason = None
            if hit["kind"] == "position pop":
                card_id = hit["cards"][0]
                sources = {card["kind"] for frame in (before, after) for card in frame["cards"]
                           if card["id"] == card_id}
                if "flight" in sources:
                    reason = "play flight"
                elif (
                    "drag" in sources
                    and not (before["drag_cancel"] or after["drag_cancel"])
                    and after["pointer"] != before["pointer"]
                ):
                    reason = "dragged card pointer-follow (including takeover on board entry)"
            kind = "isolated step" if hit["detail"] == "isolated step" else hit["kind"]
            if reason:
                excluded[(kind, reason)] += 1
            elif kind == "order flip":
                order_causes[hit["order_cause"]] += 1
            else:
                kept[kind] += 1
            evidence.append({**hit, "classification": kind, "excluded_reason": reason})
    kept.setdefault("simultaneous hover lifts", 0)
    return dict(sorted({**kept, "order flip": order_causes}.items())), dict(sorted(excluded.items())), evidence


def status(value):
    return "PASS" if value else "FAIL"


def compare_matrix(projects, directory):
    success = True
    for fight, size in CASES:
        label = f"{fight}/{size}"
        paths = {side: directory / f"{side}-{fight}-{size}" for side in projects}
        for side, project in projects.items():
            run_probe(project, paths[side], fight, size, INTERACTIONS,
                      replay=paths["release"] if side == "branch" else None)
        groups = {side: [] for side in projects}
        for interaction in INTERACTIONS:
            for side in projects:
                groups[side].append(read(paths[side] / interaction / "trace.json"))
            base, branch = (groups[side][-1] for side in projects)
            same = hover_sequence(base, branch)
            print(f"FEL24 HOVER SEQUENCE {label} {interaction} frames={len(base['frames'])} identical {status(same)}")
            if not same:
                print("FEL24 SEQUENCE LENGTHS", {side: {key: len(value) for key, value in by_segment(trace).items()}
                      for side, trace in (("release", base), ("branch", branch))})
            success &= same and not base["issues"] and not branch["issues"]
        results = {}
        for side, traces in groups.items():
            hits, exclusions, evidence = counts(traces)
            (paths[side] / "findings.json").write_text(json.dumps(evidence, indent=2) + "\n")
            print(f"FEL24 EXCLUDED {label} {side} {exclusions}")
            results[side] = hits
        branch_hits = results["branch"]
        clean = branch_hits["order flip"]["other"] == 0 and not any(
            branch_hits.get(kind) for kind in ("scale pop", "isolated step")
        )
        print(f"FEL24 DETECTOR {label} release={results['release']} branch={results['branch']} {status(clean)}")
        success &= clean
    outputs = {side: directory / f"{side}-reduced" for side in projects}
    for side, project in projects.items():
        run_probe(project, outputs[side], "05", 5, ("sweep",), reduced=True,
                  replay=outputs["release"] if side == "branch" else None)
    base, branch = (read(path / "sweep/trace.json") for path in outputs.values())
    same = pose_equal(base, branch)
    print(f"FEL24 REDUCED MOTION 05/5 sweep frames={len(base['frames'])} identical {status(same)}")
    success &= same
    print(f"FEL24 HAND GLIDE {status(success)} cases={len(CASES) * len(INTERACTIONS) + 1}")
    return success


def instrument_fan(project, *, include_callbacks=False):
    path = project / "scripts/hand_fan_container.gd"
    source = path.read_text()
    signature = next(line for line in source.splitlines() if line.startswith("func _apply_layout("))
    source = source.replace(signature, "var _fel24_layout_usec: int\nvar _fel24_layout_calls: int\n\n"
                            + signature + "\n\tvar fel24_started: int = Time.get_ticks_usec()", 1)
    end = "\n\nfunc _pose_spread" if include_callbacks else "\n\tlayout_applied.emit()"
    source = source.replace(end, "\n\t_fel24_layout_usec += Time.get_ticks_usec() - fel24_started"
                            "\n\t_fel24_layout_calls += 1" + end, 1)
    path.write_text(source)


def benchmark(projects, directory):
    runs = {side: [] for side in projects}
    for project in projects.values():
        instrument_fan(project)
    for pair, order in enumerate(PAIR_ORDER, 1):
        for side in order:
            output = directory / f"perf-{pair}-{side}"
            run_probe(projects[side], output, "12", 10, ("sweep",), perf=True)
            row = read(output / "perf.json")
            runs[side].append(row)
            print(f"FEL24 PERF pair={pair} {side} {row}", flush=True)
    for side, samples in runs.items():
        for phase in PHASES:
            per_frame = median(row[phase] / row["frames"] for row in samples)
            per_call = median(row[phase] / row[f"{phase}_calls"] for row in samples)
            print(f"FEL24 PERF MEDIAN {side} {phase} {per_frame:.3f} us/frame {per_call:.3f} us/call")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("matrix", "perf", "movie-smoke"))
    args = parser.parse_args()
    captures = HERE / "captures"
    captures.mkdir(exist_ok=True)
    (captures / ".gdignore").touch()
    directory = Path(tempfile.mkdtemp(prefix=f"{args.mode}.", dir=captures))
    print(f"FEL24 output {directory}", flush=True)
    release = stage(directory, "release")
    projects = {"release": release, "branch": stage(directory, "branch", release)}
    if args.mode == "matrix":
        return 0 if compare_matrix(projects, directory) else 1
    if args.mode == "perf":
        benchmark(projects, directory)
    else:
        for side, project in projects.items():
            run_probe(project, directory / f"movie-{side}", "05", 5, (), movie=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
