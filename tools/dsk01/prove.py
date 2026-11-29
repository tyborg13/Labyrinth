#!/usr/bin/env python3
"""Exercise both runners against fresh, disposable dsk-01 homes."""

from __future__ import annotations

from contextlib import ExitStack, redirect_stdout
import fcntl
from io import StringIO
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time
from unittest.mock import patch


PROJECT = Path(__file__).resolve().parents[2]
PROOF_ROOT = Path("/private/tmp/labyrinth_codex/dsk-01")
TASK_ID = "dsk-01"
SECOND_NS = 1_000_000_000
OLD_AGE_SECONDS = 25 * 60 * 60
RECENT_AGE_SECONDS = 60 * 60
EXPIRED_STAMP_AGE_SECONDS = 11 * 60
PAYLOAD_BYTES = 1024 * 1024
COMMAND_TIMEOUT_SECONDS = 45
LIVE_AGE_SECONDS = 7 * 60 * 60
LIVE_POLL_SECONDS = 0.05
FUTURE_STAMP_SECONDS = 60 * 60
PROOF_BUDGET_SECONDS = 0.5
BUDGET_HOME_COUNT = 3
SWEEP_LINE = "GODOT HOME SWEEP "
KEEP_ENV = "LABYRINTH_GODOT_HOME_KEEP"

sys.path.insert(0, str(PROJECT / "tools"))
import godot_home_sweep as home_sweep
import godot_import_cache as import_cache
import inspection_fixture


def stamp_tree(path: Path, mtime: int) -> None:
    if path.is_dir() and not path.is_symlink():
        for child in path.iterdir():
            stamp_tree(child, mtime)
    os.utime(path, ns=(mtime, mtime), follow_symlinks=False)


def make_home(path: Path, mtime: int, *entries: str) -> Path:
    for relative in entries:
        target = path / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(b"saved fixture")
    stamp_tree(path, mtime)
    return path


def run_args(runner: str, project: Path, home_root: Path) -> list[str]:
    return [sys.executable, str(PROJECT / "tools" / runner), "--task-id", TASK_ID,
            "--project", str(project), "--godot-home-root", str(home_root)]


def run_logged(command: list[str], log: Path, env: dict[str, str] | None = None) -> str:
    result = subprocess.run(command, cwd=PROJECT, env=env, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True, timeout=COMMAND_TIMEOUT_SECONDS)
    log.write_text(result.stdout)
    assert result.returncode == 0, result.stdout
    return result.stdout


def prove_inspection(project: Path, output: Path) -> None:
    run_id = "dsk-01-human-inspection"
    relative_root = Path("inspection-homes")
    marker = project / relative_root / run_id / ".keep"

    def simulated_run(command, **kwargs):
        if "--timeout" in command:  # The interactive launch is the only unbounded command.
            child_root = Path(kwargs["cwd"]) / command[command.index("--godot-home-root") + 1]
            assert child_root / run_id / ".keep" == marker
            assert marker.is_file(), "inspection marker must exist before the game launches"
        return subprocess.CompletedProcess(command, 0)

    caller = output / "caller"
    caller.mkdir()
    previous = Path.cwd()
    try:
        os.chdir(caller)
        with patch.object(inspection_fixture.subprocess, "run", side_effect=simulated_run) as run:
            assert inspection_fixture.main([
                "--task-id", TASK_ID, "--project", str(project), "--godot-home-root", str(relative_root),
                "--run-id", run_id, "--manifest", str(output / "inspection.json"), "--scenario", "start", "--launch",
            ]) == 0
    finally:
        os.chdir(previous)
    assert run.call_count == 4 and marker.is_file()
    assert not (caller / relative_root).exists()
    print(f"DSK01 INSPECTION marker={marker} PASS (windowed launch stubbed)")
    print("DSK01 RELATIVE_INSPECTION child_root=1 PASS")


def expire_stamp(root: Path, now: int) -> None:
    stamp_tree(root / ".last_sweep", now - EXPIRED_STAMP_AGE_SECONDS * SECOND_NS)


def wait_for_live_homes(root: Path, processes: list[subprocess.Popen]) -> list[Path]:
    deadline = time.monotonic() + COMMAND_TIMEOUT_SECONDS
    while time.monotonic() < deadline:
        homes = [ready.parent for ready in root.glob("*/ready")]
        if len(homes) == len(processes):
            assert all((home / ".active").is_file() for home in homes), homes
            assert all(process.poll() is None for process in processes)
            return homes
        assert all(process.poll() is None for process in processes), "live runner exited before signaling ready"
        time.sleep(LIVE_POLL_SECONDS)
    raise AssertionError("live runners did not signal ready")


def prove_live_homes(project: Path, output: Path, env: dict[str, str]) -> None:
    root = output / "live-homes"
    root.mkdir()
    task = run_args("godot_task_runner.py", project, root) + ["--stream"]
    engine = ["--", "godot", "--headless", "--path", str(project), "--script"]
    smoke = task + engine + ["res://smoke.gd"]
    commands = {
        "task": task + engine + ["res://hold.gd"],
        "visual": run_args("visual_probe_runner.py", project, root) + [
            "--headless", "--min-images", "0", "res://hold.gd",
        ],
    }
    now = time.time_ns()
    aged = now - LIVE_AGE_SECONDS * SECOND_NS
    suffix = f"{aged}-{os.getpid()}"
    cases = {
        "keep-dir": make_home(root / f"keep-dir-{suffix}", aged, ".keep/saved"),
        "keep-upper": make_home(root / f"keep-upper-{suffix}", aged, ".KEEP"),
        "aged-7h": make_home(root / f"aged-7h-{suffix}", aged, "frame"),
    }
    keep_link = root / f"keep-link-{suffix}"
    keep_link.mkdir()
    (keep_link / ".keep").symlink_to(output / "missing-marker-target")
    stamp_tree(keep_link, aged)
    with ExitStack() as stack:
        processes = []
        try:
            for name, command in commands.items():
                log = stack.enter_context((output / f"live-{name}.log").open("w"))
                processes.append(subprocess.Popen(command, cwd=PROJECT, env=dict(env, **{KEEP_ENV: "1"}),
                                                  stdout=log, stderr=subprocess.STDOUT))
            live = wait_for_live_homes(root, processes)
            for home in live:
                stamp_tree(home, aged)
                with (home / ".active").open("rb") as active:
                    try:
                        fcntl.flock(active, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    except BlockingIOError:
                        pass
                    else:
                        raise AssertionError(f"live runner does not hold {active.name}")
            first = run_logged(smoke, output / "live-sweep.log", env)
            assert re.search(r"^GODOT HOME SWEEP .* removed=1 .* skipped_recent=[2-9]", first, re.M), first
            assert all(home.is_dir() for home in live) and all(child.poll() is None for child in processes)
            print("DSK01 CASE live-active kept PASS")
            for name, path in cases.items():
                kept = name != "aged-7h"
                assert path.is_dir() == kept, path
                print(f"DSK01 CASE {name} {'kept' if kept else 'removed'} PASS")
            assert (keep_link / ".keep").is_symlink()
            print("DSK01 CASE keep-link kept PASS")
        finally:
            (project / "release-live-proof").touch()
            for child in processes:
                try:
                    assert child.wait(timeout=COMMAND_TIMEOUT_SECONDS) == 0
                except subprocess.TimeoutExpired:
                    child.kill()
                    child.wait()
                    raise
    for home in live:
        stamp_tree(home, aged)
    expire_stamp(root, now)
    second = run_logged(smoke, output / "released-sweep.log", env)
    assert f"{SWEEP_LINE}root={root} removed=2 " in second and all(not home.exists() for home in live)
    print("DSK01 ACTIVE released_removed=2 PASS")


def prove_budget(output: Path) -> None:
    root = output / "budget-homes"
    now = time.time_ns()
    old = now - OLD_AGE_SECONDS * SECOND_NS
    homes = [make_home(root / f"budget-{index}-{old}-{os.getpid()}", old, "frame")
             for index in range(BUDGET_HOME_COUNT)]

    def proof_clock() -> float:
        return PROOF_BUDGET_SECONDS if not all(home.exists() for home in homes) else 0.0

    limited = StringIO()
    with patch.dict(os.environ, {KEEP_ENV: "0", home_sweep.SWEEP_BUDGET_ENV: str(PROOF_BUDGET_SECONDS)}), \
            patch.object(home_sweep.time, "monotonic", side_effect=proof_clock), redirect_stdout(limited):
        home_sweep.sweep_godot_homes(root)
    line = limited.getvalue()
    (output / "budget.log").write_text(line)
    assert f"{SWEEP_LINE}root={root} removed=1 " in line and "budget_exhausted=1" in line, line
    assert sum(home.is_dir() for home in homes) == BUDGET_HOME_COUNT - 1
    expire_stamp(root, now)
    remaining = StringIO()
    with patch.dict(os.environ, {KEEP_ENV: "0", home_sweep.SWEEP_BUDGET_ENV: ""}), redirect_stdout(remaining):
        home_sweep.sweep_godot_homes(root)
    (output / "budget-resumed.log").write_text(remaining.getvalue())
    assert all(not home.exists() for home in homes)
    print("DSK01 BUDGET removed=1 budget_exhausted=1 PASS")


def prove_import_root(project: Path, root: Path) -> None:
    with patch.object(import_cache, "stale_reason", return_value="cold fixture"), \
            patch.object(import_cache, "_build_index"), \
            patch.object(import_cache.subprocess, "call", return_value=0) as spawn:
        assert import_cache.ensure_imported(project, "godot", TASK_ID, godot_home_root=root) == 0
    command = spawn.call_args.args[0]
    assert command.count("--godot-home-root") == 1
    assert command[command.index("--godot-home-root") + 1] == str(root)
    print("DSK01 IMPORT_ROOT forwarded=1 PASS")


def run_with_broken_pipe(command: list[str], env: dict[str, str], channel: str) -> subprocess.CompletedProcess[str]:
    read_fd, write_fd = os.pipe()
    os.close(read_fd)
    outputs = {"stdout": subprocess.PIPE, "stderr": subprocess.PIPE}
    outputs[channel] = write_fd
    try:
        return subprocess.run(command, cwd=PROJECT, env=env, text=True, timeout=COMMAND_TIMEOUT_SECONDS, **outputs)
    finally:
        os.close(write_fd)


def prove_launch_errors(project: Path, output: Path, smoke: list[str], env: dict[str, str], fault_root: Path) -> None:
    root = output / "mark-failure-homes"
    now = time.time_ns()
    name = f"mark-permissions-{now}-{os.getpid()}"
    home = make_home(root / name, now, "save")
    home.chmod(0o333)
    try:
        command = run_args("godot_task_runner.py", project, root) + ["--stream", "--run-id", name] + smoke
        marked = run_logged(command, output / "mark-failure.log", dict(env, **{KEEP_ENV: "1"}))
        assert "Godot home keep marker failed" in marked and "DSK01 GODOT SMOKE PASS" in marked, marked
    finally:
        home.chmod(0o700)
    print("DSK01 MARK_FAILURE runner_exit=0 PASS")

    future = now + FUTURE_STAMP_SECONDS * SECOND_NS
    stamp = root / ".last_sweep"
    stamp.write_text("\n")
    stamp_tree(stamp, future)
    old = now - LIVE_AGE_SECONDS * SECOND_NS
    aged = make_home(root / f"future-stamp-{old}-{os.getpid()}", old, "frame")
    command = run_args("godot_task_runner.py", project, root) + ["--stream"] + smoke
    swept = run_logged(command, output / "future-stamp.log", env)
    assert swept.count(SWEEP_LINE) == 1 and stamp.stat().st_mtime_ns < future and not aged.exists(), swept
    print("DSK01 FUTURE_STAMP swept=1 PASS")

    command = run_args("godot_task_runner.py", project, fault_root) + ["--stream"] + smoke
    result = run_with_broken_pipe(command, env, "stderr")
    (output / "broken-pipe.log").write_text(result.stdout)
    assert result.returncode == 0 and "DSK01 GODOT SMOKE PASS" in result.stdout, result

    summary_root = output / "broken-summary-homes"
    aged = make_home(summary_root / f"broken-summary-{old}-{os.getpid()}", old, "frame")
    command = run_args("godot_task_runner.py", project, summary_root) + ["--stream"] + smoke
    result = run_with_broken_pipe(command, env, "stdout")
    (output / "broken-summary.log").write_text(result.stderr)
    assert result.returncode == 0 and not aged.exists(), result
    assert any("DSK01 GODOT SMOKE PASS" in log.read_text() for log in summary_root.glob("*/godot.log"))
    print("DSK01 BROKEN_PIPE runner_exit=0 PASS")


def main() -> None:
    PROOF_ROOT.mkdir(parents=True, exist_ok=True)
    output = Path(tempfile.mkdtemp(prefix="proof-", dir=PROOF_ROOT)).resolve()
    print(f"DSK01 PROOF {output}", flush=True)
    root = output / "homes"
    project = output / "project"
    project.mkdir()
    (project / "project.godot").write_text('config_version=5\n[application]\nconfig/name="DSK01 fixture"\n')
    (project / "smoke.gd").write_text(
        'extends SceneTree\n\nfunc _initialize() -> void:\n\tprint("DSK01 GODOT SMOKE PASS")\n\tquit()\n'
    )
    (project / "hold.gd").write_text('''extends SceneTree

func _initialize() -> void:
	var ready := FileAccess.open(OS.get_environment("HOME").path_join("ready"), FileAccess.WRITE)
	ready.close()
	process_frame.connect(_check_release)

func _check_release() -> void:
	if FileAccess.file_exists("res://release-live-proof"):
		quit()
''')
    task = run_args("godot_task_runner.py", project, root) + ["--stream"]
    engine = ["--", "godot", "--headless", "--path", str(project)]
    smoke = engine + ["--script", "res://smoke.gd"]
    visual = run_args("visual_probe_runner.py", project, root) + [
        "--headless", "--min-images", "0", "--result-manifest", str(output / "visual.json"), "res://smoke.gd",
    ]
    env = os.environ.copy()
    env.pop(KEEP_ENV, None)
    env.pop(home_sweep.SWEEP_BUDGET_ENV, None)
    run_logged(task + engine + ["--import"], output / "bootstrap.log", dict(env, **{KEEP_ENV: "1"}))

    now = time.time_ns()
    old = now - OLD_AGE_SECONDS * SECOND_NS
    recent = now - RECENT_AGE_SECONDS * SECOND_NS
    suffix = f"{old}-{os.getpid()}"
    old_task = make_home(root / f"old-task-{suffix}", old, "logs/godot.log")
    (old_task / "logs/godot.log").write_bytes(b"x" * PAYLOAD_BYTES)
    stamp_tree(old_task, old)
    old_visual = make_home(root / f"old-visual-{suffix}-smoke-1", old, "frames/frame")
    recent_file = make_home(root / f"recent-file-{suffix}", old, "Library/cache/frame")
    stamp_tree(recent_file / "Library/cache/frame", recent)
    recent_directory = make_home(root / f"recent-directory-{suffix}", old, "Library/cache/frame")
    os.utime(recent_directory / "Library/cache", ns=(recent, recent))
    explicit = make_home(root / "dsk-01-explicit", old, "save")
    marked = make_home(root / f"marked-{suffix}", old, ".keep", "save")
    nested_marked = make_home(root / f"nested-marked-{suffix}", old, "archive/.keep")
    stamped_explicit = make_home(root / f"explicit-{suffix}", old, "save")
    outside = make_home(output / "outside", recent, "keep.txt")
    symlink = root / f"symlink-{suffix}"
    symlink.symlink_to(outside, target_is_directory=True)
    (old_visual / "external").symlink_to(outside, target_is_directory=True)
    stamp_tree(old_visual, old)
    regular = root / f"regular-{suffix}"
    regular.write_text("regular fixture")
    stamp_tree(regular, old)

    disabled = run_logged(task + ["--run-id", stamped_explicit.name] + smoke,
                          output / "opt-out.log", dict(env, **{KEEP_ENV: "1"}))
    assert SWEEP_LINE not in disabled and old_task.is_dir() and not (root / ".last_sweep").exists()
    assert (stamped_explicit / ".keep").is_file() and (stamped_explicit / "save").is_file()
    stamp_tree(stamped_explicit, old)
    print("DSK01 OPT_OUT sweeps=0 PASS")

    # An expired stamp held by another process must suppress sweeping even
    # though its age alone would allow it.
    expired_stamp = now - EXPIRED_STAMP_AGE_SECONDS * SECOND_NS
    with (root / ".last_sweep").open("w") as lock:
        lock.write("\n")
        lock.flush()
        fcntl.flock(lock, fcntl.LOCK_EX)
        os.utime(lock.fileno(), ns=(expired_stamp, expired_stamp))
        locked = run_logged(task + smoke, output / "locked.log", env)
        assert SWEEP_LINE not in locked and old_task.is_dir()
    print("DSK01 LOCK_HELD sweeps=0 PASS")

    commands = {"task": task + smoke, "visual": visual}
    outputs = {}
    with subprocess.Popen(commands["task"], cwd=PROJECT, env=env, stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT, text=True) as task_process, \
            subprocess.Popen(commands["visual"], cwd=PROJECT, env=env, stdout=subprocess.PIPE,
                             stderr=subprocess.STDOUT, text=True) as visual_process:
        for name, process in (("task", task_process), ("visual", visual_process)):
            try:
                outputs[name], _ = process.communicate(timeout=COMMAND_TIMEOUT_SECONDS)
            except subprocess.TimeoutExpired:
                process.kill()
                outputs[name], _ = process.communicate()
                raise
            finally:
                (output / f"{name}.log").write_text(outputs.get(name, ""))
            assert process.returncode == 0, outputs[name]

    sweep_lines = [line for stdout in outputs.values() for line in stdout.splitlines() if line.startswith(SWEEP_LINE)]
    assert len(sweep_lines) == 1, sweep_lines
    print("DSK01 CONCURRENT sweeps=1")
    print(sweep_lines[0])
    assert sweep_lines[0].startswith(f"{SWEEP_LINE}root={root} removed=2 freed_mb=1 ")
    for name, stdout in outputs.items():
        assert "DSK01 GODOT SMOKE PASS" in stdout, stdout
        home = Path(next(line.removeprefix("  HOME: ") for line in stdout.splitlines() if line.startswith("  HOME: ")))
        assert home.parent == root and (home / "godot.log").is_file(), home
        print(f"DSK01 RUNNER {name} HOME={home} PASS")

    assert symlink.is_symlink() and symlink.readlink() == outside
    assert (outside / "keep.txt").read_bytes() == b"saved fixture"
    assert regular.read_text() == "regular fixture"
    cases = {old_task: False, old_visual: False, recent_file: True, recent_directory: True, explicit: True,
             marked: True, nested_marked: True, stamped_explicit: True, symlink: True, regular: True}
    for path, kept in cases.items():
        assert path.exists() == kept, path
        print(f"DSK01 CASE {path.name} {'kept' if kept else 'removed'} PASS")
    print(f"DSK01 PASS cases={len(cases)}")

    stamp = root / ".last_sweep"
    last_sweep = stamp.stat().st_mtime_ns
    rate_limit = run_logged(task + smoke, output / "rate-limit.log", env)
    assert SWEEP_LINE not in rate_limit and stamp.stat().st_mtime_ns == last_sweep
    print("DSK01 RATE_LIMIT sweeps=0 PASS")

    visual_root = output / "visual-only-homes"
    visual_old = make_home(visual_root / f"visual-only-{suffix}-smoke-1", old, "frames/frame")
    visual_only = run_args("visual_probe_runner.py", project, visual_root) + [
        "--headless", "--min-images", "0", "res://smoke.gd",
    ]
    visual_output = run_logged(visual_only, output / "visual-only.log", env)
    assert f"{SWEEP_LINE}root={visual_root} removed=1 " in visual_output and not visual_old.exists()
    print("DSK01 VISUAL_SWEEP removed=1 PASS")

    fault_root = output / "fault-homes"
    fault_root.mkdir()
    (fault_root / ".last_sweep").symlink_to(outside / "keep.txt")
    fault = run_logged(run_args("godot_task_runner.py", project, fault_root) + ["--stream"] + smoke,
                       output / "fault.log", env)
    assert SWEEP_LINE not in fault and "Godot home sweep failed" in fault and "DSK01 GODOT SMOKE PASS" in fault
    assert (outside / "keep.txt").read_bytes() == b"saved fixture"
    print("DSK01 SWEEP_FAILURE runner_exit=0 PASS")
    prove_inspection(project, output)
    prove_live_homes(project, output, env)
    prove_budget(output)
    prove_import_root(project, root)
    prove_launch_errors(project, output, smoke, env, fault_root)


if __name__ == "__main__":
    main()
