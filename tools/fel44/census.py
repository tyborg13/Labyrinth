#!/usr/bin/env python3
"""Measure production Details contours and replay the six largest separations."""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import sys

from report import summarize

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parent.parent
FIXTURE = "tools/fel44/fixture_probe.gd"
SMOKE_PROBE = "tools/fel44/smoke_probe.gd"
SIZE = "1920x1080"
SCALE = "1.0"
TASK = "fel-44"
FIXTURE_TIMEOUT = 60  # the release census runner uses the same limit
SMOKE_TIMEOUT = 420  # the smoke recording dry-run budget
SMOKE_NATIVE_TIMEOUT = 900  # the smoke director's Movie Maker budget
SMOKE_FPS = 120  # the smoke recording dry-run cap
JOBS = 3  # the release census headless concurrency
PLACEMENT_ONLY = False
COMBAT_SCENARIOS = {
    "combat", "boss", "dragon", "guardian", "snare", "warband", "last_light",
    "ember_hoarder", "reach_exit", "guided_tutorial",
}


def write_json(path: Path, payload: object) -> None:
    path.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")


def read_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def project_script(script: str) -> str:
    return script if (PROJECT / script).resolve() == (HERE.parent.parent / script).resolve() else str(HERE.parent.parent / script)


def headless(script: str, args: list[str], timeout: int = FIXTURE_TIMEOUT, engine: tuple[str, ...] = ()) -> list[str]:
    return [
        sys.executable, str(HERE.parent / "godot_task_runner.py"), "--project", str(PROJECT), "--task-id", TASK, "--stream",
        "--timeout", str(timeout), "--", "godot", "--headless", "--path", ".",
        *engine, "--script", script, "--", *args,
    ]


def run(command: list[str], log: Path, **variables: str) -> tuple[int, str]:
    env = os.environ.copy()
    for key in ("FEL44_METRICS", "FEL44_CAPTURE", "FEL45_PLACEMENT_ONLY", "FEL45_ROUTE_CAPTURES", "FEL45_ROUTE_MOVIE",
                "LABYRINTH_TELEMETRY_ENDPOINT", "LABYRINTH_TELEMETRY_TOKEN"):
        env.pop(key, None)
    env.update(variables)
    if PLACEMENT_ONLY:
        env["FEL45_PLACEMENT_ONLY"] = "1"
    with log.open("w", encoding="utf-8") as file:
        file.write(shlex.join(command) + "\n")
        file.flush()
        process = subprocess.run(command, cwd=PROJECT, env=env, stdout=file, stderr=subprocess.STDOUT)
    return process.returncode, log.read_text(encoding="utf-8", errors="replace")


def result(log: str, marker: str) -> dict:
    line = next((line for line in reversed(log.splitlines()) if line.startswith(marker + " ")), "")
    return json.loads(line[len(marker) + 1:]) if line else {}


def catalog() -> list[dict]:
    source = read_json(PROJECT / "tools/scn01/shots.json")
    entries = {}
    for shot in source["shots"]:
        scenario = shot["scenario"]
        if scenario not in COMBAT_SCENARIOS or shot.get("state") in {"guardian_prize", "dragon_prize"}:
            continue
        shared = source["fixture_sets"].get(shot.get("fixture"), [])
        seed = shot.get("seed", source["default_seed"])
        flags = ["--scenario", scenario, "--seed", str(seed), *shared, *shot.get("flags", [])]
        # Keep the actual enemy playback boundary in addition to the same
        # checkpoint at rest. Other screen overlays share the board fixture.
        state = "enemy_turn" if shot.get("state") == "enemy_turn" else "default"
        key = (tuple(flags), state)
        if key not in entries:
            name = shot.get("fixture", shot["shot"]) if state == "default" else shot["shot"]
            entries[key] = {"name": name, "flags": flags, "shot": dict(shot, state=state), "aliases": []}
        entries[key]["aliases"].append(shot["shot"])
    # Seed 3 could not build in the release census. Keep that exact attempt
    # visible and also measure the Reach the Exit fixture used by FEL42.
    seed = source["default_seed"]
    flags = ["--scenario", "reach_exit", "--seed", str(seed)]
    entries[(tuple(flags), "default")] = {
        "name": "reach_exit_fel42_seed", "flags": flags, "aliases": [],
        "shot": {"scenario": "reach_exit", "state": "default", "shot": "reach_exit_fel42_seed"},
    }
    return list(entries.values())


def fixture_args(entry: dict, save: Path, profile: Path, settings: Path, png: Path) -> list[str]:
    return [
        "--save", str(save), "--profile", str(profile), "--settings", str(settings),
        "--mode", "combat", "--size", SIZE, "--ui-scale", SCALE, "--png", str(png),
        "--shot", json.dumps(entry["shot"], separators=(",", ":")),
    ]


def measure_fixture(entry: dict, out: Path, checkpoint: dict | None = None) -> dict:
    name = entry["name"]
    directory = out / name
    directory.mkdir()
    save = directory / "current_run.save"
    profile = directory / "progression.json"
    settings = directory / "settings.json"
    if checkpoint is not None and not checkpoint.get("save"):
        if checkpoint.get("skip"):
            return dict(entry, skip=checkpoint["skip"])
        return dict(entry, error=f"No usable supplied checkpoint for {name}")
    if checkpoint is None:
        generation = directory / "fixture.log"
        status, log = run(headless("tools/inspection_fixture.gd", entry["flags"]), generation,
                          LABYRINTH_CEL_LOOK="off", LABYRINTH_DEMO="0")
        fixture = result(log, "INSPECTION_FIXTURE_RESULT")
        if status or not fixture.get("ok"):
            problem = next((line for line in log.splitlines() if line.startswith("INSPECTION FIXTURE ERROR:")), "")
            detail = f"inspection fixture exit {status}. {problem} ({generation})"
            if name == "reach_exit" and "contains no reachable Reach the Exit encounter" in problem:
                return dict(entry, skip=detail)
            return dict(entry, error=detail)
        if fixture["mode"] != "combat":
            return dict(entry, skip=f"fixture mode {fixture['mode']}")
        checkpoint = {"save": fixture["save_path"], "profile": fixture["progression_path"],
                      "settings": Path(fixture["progression_path"]).with_name(settings.name)}
    for field, target in (("save", save), ("profile", profile), ("settings", settings)):
        shutil.copyfile(checkpoint[field], target)
    args = fixture_args(entry, save, profile, settings, directory / "unused.png")
    metrics = directory / "metrics.json"
    probe = directory / "probe.log"
    status, log = run(headless(project_script(FIXTURE), [*args, "--dry-run"]), probe, LABYRINTH_CEL_LOOK="all",
                      LABYRINTH_DEMO="0", FEL44_METRICS=str(metrics))
    evidence = result(log, "CENSUS_RESULT")
    if status or not evidence.get("ok") or not metrics.is_file():
        return dict(entry, error=f"probe exit {status}: {evidence.get('error', '')} ({probe})")
    return dict(entry, samples=read_json(metrics), save=str(save), profile=str(profile),
                settings=str(settings), demo=False)


def measure_smoke(out: Path) -> tuple[list[dict], str]:
    directory = out / "smoke"
    directory.mkdir()
    log_path = directory / "route.log"
    status, log = run(headless(project_script(SMOKE_PROBE), ["--dry-run", f"--out={directory}"],
                               SMOKE_TIMEOUT, ("--max-fps", str(SMOKE_FPS))), log_path,
                      LABYRINTH_DEMO="1", LABYRINTH_CEL_LOOK="all", LABYRINTH_PROBE_WINDOW="1")
    line = next((line for line in reversed(log.splitlines()) if line.startswith("CAP09 ROUTE:")), "")
    metrics = directory / "metrics.json"
    rows = read_json(metrics) if metrics.is_file() else []
    paths = [p for p in log.splitlines() if p.startswith("  HOME: ")]
    if not paths:
        raise ValueError(f"Smoke runner did not report its isolated HOME ({log_path})")
    home = Path(paths[0].removeprefix("  HOME: "))
    profiles = list(home.rglob("progression.json"))
    if len(profiles) != 1:
        raise ValueError(f"Expected one isolated smoke profile ({log_path}), got {len(profiles)}")
    profile = directory / "progression.json"
    settings = directory / "settings.json"
    shutil.copyfile(profiles[0], profile)
    shutil.copyfile(profiles[0].with_name(settings.name), settings)
    entries = []
    for sample in rows:
        name = sample["board"]
        save = directory / f"{name}.save"
        entries.append({
            "name": name, "shot": {"shot": name, "scenario": "combat", "state": "default"},
            "aliases": [], "samples": [sample], "save": str(save) if save.is_file() else "",
            "profile": str(profile), "settings": str(settings), "demo": True,
        })
    return entries, f"{line or 'No CAP09 ROUTE result'} (exit {status})"


def measure(args: argparse.Namespace) -> int:
    out = args.output
    out.mkdir(parents=True)
    entries = catalog()
    checkpoints = {entry["name"]: entry for entry in read_json(args.checkpoints)["boards"]} if args.checkpoints else {}
    if args.board:
        missing = set(args.board) - {entry["name"] for entry in entries}
        if missing:
            raise ValueError(f"Unknown fixtures: {', '.join(sorted(missing))}")
        entries = [entry for entry in entries if entry["name"] in args.board]
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        boards = []
        for entry in pool.map(lambda entry: measure_fixture(entry, out, checkpoints.get(entry["name"])), entries):
            boards.append(entry)
            print(f"FEL44 FIXTURE board={entry['name']} {entry.get('error', entry.get('skip', 'PASS'))}", flush=True)
    route = "not run"
    if not args.skip_smoke:
        routed, route = measure_smoke(out)
        boards.extend(routed)
        print(route, flush=True)
    data = {"boards": boards, "smoke_result": route, "size": SIZE, "ui_scale": SCALE}
    if PLACEMENT_ONLY:
        write_json(out / "census.json", data)
    else:
        payload, worst = summarize(data, out)
        write_json(out / "census.json", dict(data, worst=worst))
        (out / "result.md").write_text(payload, encoding="utf-8")
        if args.report:
            args.report.write_text(payload, encoding="utf-8")
    return int(any(entry.get("error") or any(sample.get("error") for sample in entry.get("samples", []))
                   for entry in boards) or (not args.skip_smoke and "exit 0" not in route))


def required_images(row: dict, frame: Path, crop: Path) -> list:
    regions = [{"rect": integer_rect(row["final_rect"])}]
    if PLACEMENT_ONLY:
        regions.append({"rect": integer_rect(row["body_rect"])})
    return [
        {"pattern": frame.name, "width": 1920, "height": 1080, "regions": regions},
        {"pattern": crop.name},
    ]


def replay_route(args: argparse.Namespace, requests: list[dict]) -> list[str]:
    directory = args.output / "smoke"
    directory.mkdir()
    plan = directory / "capture-plan.json"
    write_json(plan, requests)
    log_path = directory / "route.log"
    env = {"LABYRINTH_DEMO": "1", "LABYRINTH_CEL_LOOK": "all", "LABYRINTH_PROBE_WINDOW": "1",
           "FEL45_ROUTE_CAPTURES": str(plan)}
    params = [f"--out={directory}"]
    if args.command == "replay-check":
        command = headless(project_script(SMOKE_PROBE), ["--dry-run", *params],
                           SMOKE_TIMEOUT, ("--max-fps", str(SMOKE_FPS)))
    else:
        env["FEL45_ROUTE_MOVIE"] = str(directory / "playback.avi")
        contract = directory / "proof-contract.json"
        write_json(contract, {
            "min_images": len(requests) * 2, "expected_sizes": [SIZE],
            "required_images": [image for row in requests for image in
                                required_images(row, Path(row["frame"]), Path(row["crop"]))],
        })
        command = [
            sys.executable, str(HERE.parent / "visual_probe_runner.py"), project_script(SMOKE_PROBE),
            "--project", str(PROJECT), "--task-id", TASK, "--godot", str(HERE.parent / "fel45" / "native.sh"),
            "--no-headless", "--display-driver", "macos", "--audio-driver", "Dummy", "--expect-size", SIZE,
            "--proof-contract", str(contract), "--result-manifest", str(directory / "proof.json"),
            "--timeout", str(SMOKE_NATIVE_TIMEOUT), "--", *params,
        ]
    status, log = run(command, log_path, **env)
    receipts = [line for line in log.splitlines() if line.startswith("FEL44 REPLAY PASS ")]
    if status or len(receipts) != len(requests) or "CAP09 ROUTE: PASS" not in log:
        return [f"smoke capture exit {status}, receipts {len(receipts)}/{len(requests)} ({log_path})"]
    for receipt in receipts:
        print(receipt)
    return []


def replay(args: argparse.Namespace) -> int:
    data = read_json(args.census)
    plan = read_json(args.plan) if args.plan else data["worst"]
    args.output.mkdir(parents=True)
    boards = {entry["name"]: entry for entry in data["boards"]}
    failures = []
    route_requests = []
    for number, row in enumerate(plan, 1):
        key = f"{number:02d}_{row['board']}_{row['owner']}"
        entry = boards[row["board"]]
        frame = args.output / f"{key}_frame.png"
        crop = args.output / f"{key}_crop.png"
        if PLACEMENT_ONLY and entry["demo"] and row["board"].startswith("smoke_"):
            route_requests.append(dict(row, key=key, frame=str(frame), crop=str(crop)))
            continue
        if not entry.get("save"):
            failures.append(f"{key}: no checkpoint for this transient route state")
            continue
        params = fixture_args(entry, Path(entry["save"]), Path(entry["profile"]), Path(entry["settings"]), frame)
        request = {field: row[field] for field in ("state", "owner", "body_rect", "final_rect", "tile")}
        request["crop"] = str(crop)
        contract = args.output / f"{key}_contract.json"
        write_json(contract, {
            "min_images": 2, "expected_sizes": [SIZE],
            "required_images": required_images(row, frame, crop),
        })
        if args.command == "replay-check":
            command = headless(project_script(FIXTURE), [*params, "--dry-run"])
        else:
            command = [
                sys.executable, str(HERE.parent / "visual_probe_runner.py"), project_script(FIXTURE),
                "--project", str(PROJECT),
                "--task-id", TASK, "--godot", str(HERE.parent / "fel45" / "native.sh" if PLACEMENT_ONLY else HERE / "native.sh"), "--no-headless",
                "--display-driver", "macos", "--audio-driver", "Dummy", "--expect-size", SIZE,
                "--proof-contract", str(contract), "--result-manifest", str(args.output / f"{key}_proof.json"),
                "--timeout", str(FIXTURE_TIMEOUT), "--", *params,
            ]
        log_path = args.output / f"{key}.log"
        status, log = run(command, log_path, LABYRINTH_CEL_LOOK="all", LABYRINTH_PROBE_WINDOW="1",
                          LABYRINTH_DEMO="1" if entry["demo"] else "0",
                          FEL44_CAPTURE=json.dumps(request), FEL44_METRICS=str(args.output / f"{key}.json"))
        evidence = result(log, "CENSUS_RESULT")
        if status or not evidence.get("ok") or not evidence.get("fel44_crop") or (args.command == "crops" and not (crop.is_file() and frame.is_file())):
            failures.append(f"{key}: exit {status}, {evidence.get('error') or log_path}")
            continue
        if args.command == "crops":
            print(f"FEL44 CROP PASS {crop}")
        else:
            rect = ",".join(str(n) for n in evidence["fel44_crop"])
            print(f"FEL44 REPLAY PASS {key} crop=<{rect}>")
    if route_requests:
        failures.extend(replay_route(args, route_requests))
    for problem in failures:
        print(f"FEL44 {'CROP' if args.command == 'crops' else 'REPLAY'} FAIL {problem}", file=sys.stderr)
    return int(bool(failures))


def integer_rect(rect: list[float]) -> list[int]:
    x, y, w, h = rect
    left, top = max(0, round(x)), max(0, round(y))
    return [left, top, min(1920, round(x + w)) - left, min(1080, round(y + h)) - top]


def main() -> int:
    global PROJECT, TASK, PLACEMENT_ONLY
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", type=lambda p: Path(p).resolve(), default=PROJECT)
    parser.add_argument("--task-id", default=TASK)
    parser.add_argument("--placement-only", action="store_true", help="Measure production placement and rebuild time without replaying the historical solver.")
    commands = parser.add_subparsers(dest="command", required=True)
    census = commands.add_parser("measure")
    census.add_argument("--output", required=True, type=lambda p: Path(p).resolve())
    census.add_argument("--report", type=lambda p: Path(p).resolve())
    census.add_argument("--board", action="append", default=[], help="Limit a focused check to named census fixtures.")
    census.add_argument("--checkpoints", type=lambda p: Path(p).resolve(), help="Reuse existing census checkpoint inputs.")
    census.add_argument("--jobs", type=int, default=JOBS)
    census.add_argument("--skip-smoke", action="store_true", help="Omit smoke execution in a focused check.")
    for name in ("crops", "replay-check"):
        command = commands.add_parser(name)
        command.add_argument("--census", required=True, type=lambda p: Path(p).resolve())
        command.add_argument("--plan", type=lambda p: Path(p).resolve(), help="Explicit list of capture requests.")
        command.add_argument("--output", required=True, type=lambda p: Path(p).resolve())
    args = parser.parse_args()
    PROJECT, TASK, PLACEMENT_ONLY = args.project, args.task_id, args.placement_only
    try:
        return measure(args) if args.command == "measure" else replay(args)
    except (OSError, ValueError) as error:
        print(f"FEL44 ERROR {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
