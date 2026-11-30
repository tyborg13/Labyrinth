#!/usr/bin/env python3
"""Run the same FEL61 observer against the release board and working board."""

import argparse
import json
import os
from pathlib import Path
from statistics import median
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
BOARD = "scripts/combat_board_view.gd"
RUN_SCENE = "scripts/run_scene.gd"
BASE = "568e3525210096ff1cb396041d980caf2c52328a"  # codex/release after the patch 10 merge
PROBE = "tools/fel61/probe.gd"
CASES = ("dull_bolt", "buffet")


def tap(source, function, anchor, call):
    start = source.index(f"func {function}(")
    index = source.index(anchor, start)
    return (
        source[:index]
        + '\tif get_tree().root.has_meta("fel61_observer"):\n'
        + f'\t\tget_tree().root.get_meta("fel61_observer").{call}\n'
        + source[index:]
    )


def observe(source, branch):
    return tap(
        tap(source, "_draw_enemy_intent_layout", "\tvar rows:",
            f"intent(self, layout, {'paint' if branch else 'true'})"),
        "_draw_floating_text_popup", '\tvar entry:',
        "popup(self, popup)",
    )


def overlay(path, sources):
    # Preserve the production res:// paths (the HUD retention code checks them).
    # Share project inputs and the imported asset cache read-only by convention.
    for name in ("project.godot", "addons", "assets", "cel_look_variants", "data",
                 "experiments", "fonts", "scenes", "shaders", "spec", "steam",
                 "tests", "themes", "tools"):
        (path / name).symlink_to(ROOT / name)
    (path / "scripts").mkdir()
    for entry in (ROOT / "scripts").iterdir():
        if f"scripts/{entry.name}" not in sources:
            (path / "scripts" / entry.name).symlink_to(entry)
    for filename, source in sources.items():
        (path / filename).write_text(source, encoding="utf-8")
    (path / ".godot").mkdir()
    for name in ("global_script_class_cache.cfg", "uid_cache.bin", "extension_list.cfg"):
        (path / ".godot" / name).write_bytes((ROOT / ".godot" / name).read_bytes())
    (path / ".godot" / "imported").symlink_to(ROOT / ".godot" / "imported")


def run(path, report, *, windowed=False):
    env = dict(os.environ, LABYRINTH_DEMO="1", LABYRINTH_CEL_LOOK="all",
               LABYRINTH_PROBE_WINDOW="1")
    env.pop("LABYRINTH_TELEMETRY_ENDPOINT", None)
    env.pop("LABYRINTH_TELEMETRY_TOKEN", None)
    if windowed:
        command = [
            sys.executable, str(ROOT / "tools/visual_probe_runner.py"),
            "--task-id", "fel-61", "--project", str(path), "--no-headless",
            "--display-driver", "macos", "--audio-driver", "Dummy",
            "--expect-size", "1920x1080", "--timeout", "180",
            "--proof-contract", str(ROOT / "tools/fel61/proof.json"),
            "--result-manifest", str(report.with_name("visual-proof.json")), PROBE,
        ]
    else:
        command = [
            sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-61",
            "--stream", "--", "godot", "--headless", "--path", str(path),
            "--fixed-fps", "30", "--script", PROBE,
        ]
    subprocess.run(command + ["--", f"--out={report.parent}", "--biome=vyraketh"],
                   env=env, cwd=ROOT, check=True)
    return json.loads(report.read_text(encoding="utf-8"))


def compare(base, branch):
    success = True
    for card in CASES:
        a, b = base["hits"][card], branch["hits"][card]
        print(f"FEL61 HIT case={card} base move_text={a['move_text']} "
              f"overlap_px={a['first_overlap_px']} branch move_text={b['move_text']}")
        after = branch["returns"][card]
        order = ("pointer_still", "pointer_moved", "focus_moved")
        print(f"FEL61 RETURN case={card} " + " ".join(f"{k}={after[k]}" for k in order))
        success &= a["move_text"] == "DRAWN" and (a["first_overlap_px"] > 0 or card == "buffet") and b["move_text"] == "HIDDEN"
        success &= (a["tile"], a["number"]) == (b["tile"], b["number"])
        success &= after == {"pointer_still": "HIDDEN", "pointer_moved": "DRAWN", "focus_moved": "DRAWN"}
    print(f"FEL61 OTHER hovered_move_text={branch['other']}")
    success &= branch["other"] == "DRAWN"
    names = set(base["sweep"]) | set(branch["sweep"])
    differences = sorted(k for k in names if base["sweep"].get(k) != branch["sweep"].get(k))
    print(f"FEL61 SWEEP states={len(names)} same={len(names) - len(differences)} "
          f"other_changes={len(differences)}")
    if differences:
        print("FEL61 SWEEP differences:", ", ".join(differences))
    success &= bool(names) and not differences
    for path, unit in (("paint", "frame"), ("input", "motion"), ("submission", "submission")):
        a, b = base["cost_ns"][path], branch["cost_ns"][path]
        assert len(a) == len(b)
        delta = median(y - x for x, y in zip(a, b))
        print(f"FEL61 COST path={path} paired={len(a)} base_ns/{unit}={median(a):.1f} "
              f"branch_ns/{unit}={median(b):.1f} delta_ns/{unit}={delta:+.1f}")
    return success


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--windowed", action="store_true")
    args = parser.parse_args()
    output = args.out.resolve()
    output.mkdir(parents=True, exist_ok=False)
    scratch_parent = ROOT / "output" / "fel61"
    scratch_parent.mkdir(parents=True, exist_ok=True)
    (scratch_parent / ".gdignore").touch()
    if args.windowed:
        report = output / "report.json"
        run(ROOT, report, windowed=True)
        return 0
    samples = {}
    with tempfile.TemporaryDirectory(dir=scratch_parent) as temp:
        for label in ("base", "branch"):
            project = Path(temp) / label
            project.mkdir()
            if label == "base":
                sources = {name: subprocess.check_output(["git", "show", f"{BASE}:{name}"],
                                                         cwd=ROOT, text=True) for name in (BOARD, RUN_SCENE)}
                # Pre-feature Control has no GDScript observer. Time an empty
                # callback to measure the feature's work with equal dispatch.
                sources[BOARD] += "\nfunc _input(_event: InputEvent) -> void:\n\tpass\n"
            else:
                sources = {BOARD: (ROOT / BOARD).read_text(encoding="utf-8")}
            sources[BOARD] = observe(sources[BOARD], label == "branch")
            overlay(project, sources)
            report = output / label / "report.json"
            report.parent.mkdir()
            samples[label] = run(project, report)
    ok = compare(samples["base"], samples["branch"])
    print("FEL61 PROBE RESULT:", "PASS" if ok else "FAIL")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
