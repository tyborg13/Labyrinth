"""Matched frame timers and action-mask archives for the fel-43 v3 motion cases."""

import argparse
import json
import os
from pathlib import Path
from statistics import mean
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True

import smoke_probe

MODEL = '''extends RefCounted

const Clock = preload("res://tools/fel43/smoke_clock.gd")

func begin() -> void:
	Clock.totals = {}
	Clock.masks.clear()

func before_predraw() -> void:
	pass

func ordinary_draw(root: Window) -> void:
	for view: SubViewport in root.find_children("*", "SubViewport", true, false):
		var rid: RID = view.get_viewport_rid()
		if RenderingServer.viewport_get_update_mode(rid) == RenderingServer.VIEWPORT_UPDATE_ONCE:
			RenderingServer.viewport_set_update_mode(rid, RenderingServer.VIEWPORT_UPDATE_DISABLED)

func finish(_board: Control) -> Dictionary:
	var masks: Array[String]
	for bits: PackedByteArray in Clock.masks: masks.append(bits.hex_encode())
	if not masks.is_empty(): Clock.totals["action_masks"] = masks
	return Clock.totals
'''

SIDES = ("base", "r2", "v2r3-pinned", "v3", "v3-r0", "v3-r1", "v3-r1-pinned", "v3-r2")
SHARED = (
    "silhouettes.submission_changed",
    "silhouettes.sync_coverage",
    "silhouettes._sync_content",
    "silhouettes._sync_hidden_mask",
    "silhouettes._collect_sources",
    "silhouettes._fill_sources",
    "rim._sync_rims",
    "rim._front_bodies",
    "holes.sample",
    "holes.refresh",
    "holes.live_inputs",
    "atlas._sample_live",
)


def run(side, fixture, folder, paced):
    folder.mkdir()
    smoke_probe.SCRATCH.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=f"motion-{side}-", dir=smoke_probe.SCRATCH) as scratch:
        project = Path(scratch) / "project"
        source = smoke_probe.ROOT.with_name("qa-151") if side == "base" else smoke_probe.ROOT
        smoke_probe.mount(project, source, smoke_probe.REVISIONS[side])
        painter_model = ""
        if side != "base":
            painter_model = smoke_probe.PASS_MODEL + "\nfunc _init() -> void:\n\tClock.factory = make_pass\n"
        (project / "fel43_motion_model.gd").write_text(MODEL + painter_model)
        motion = project / "fel43_motion_receipt.gd"
        code = (smoke_probe.ROOT / "tools/fel43/motion.gd").read_text()
        code = smoke_probe.replace_once(code, "\tquit()\n",
            '\t_model.Clock.report_preparation(Engine.get_process_frames())\n\tquit()\n')
        motion.write_text(code)
        archive = folder / "motion.json"
        args = [
            sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-43", "--stream", "--",
            "godot", "--headless", "--max-fps" if paced else "--fixed-fps", "60",
            "--path", str(project), "--script", str(motion), "--", str(fixture), str(archive),
            str(smoke_probe.ROOT / "tools/fel37/encounter.gd"), "res://fel43_motion_model.gd",
        ]
        env = {**os.environ, "LABYRINTH_CEL_LOOK": "all", "LABYRINTH_FEL43_PROFILE": "1",
               "LABYRINTH_FEL43_SMOKE_CPU": "1", "PYTHONDONTWRITEBYTECODE": "1"}
        with (folder / "godot.log").open("w") as log:
            subprocess.run(args, cwd=project, env=env, stdout=log, stderr=subprocess.STDOUT, check=True)
        return json.loads(archive.read_text())["cases"]


def action_bytes(cases, pinned):
    masks = 0
    changed = 0
    for name, case in pinned.items():
        expected = [frame.get("action_masks", []) for frame in case["counts"]]
        actual = [frame.get("action_masks", []) for frame in cases[name]["counts"]]
        masks += sum(map(len, expected))
        changed += expected != actual
    ok = masks > 0 and changed == 0
    print(f"FEL43 MOTION_ACTION_BYTES cases={len(cases)} masks={masks} changed_cases={changed} "
          f"{'PASS' if ok else 'FAIL'}")
    return ok


def report(side, cases):
    for name, case in cases.items():
        if not name.endswith("_repeat") and name != "dragon_move":
            continue
        samples = case["counts"]
        elapsed = mean(sum(frame.get(label, 0) for label in smoke_probe.TOP_LEVEL) for frame in samples)
        sections = " ".join(f"{name}={mean(frame.get(name, 0) for frame in samples) / 1000:.3f}" for name in SHARED)
        print(f"FEL43 REPEAT_SHARED side={side} case={name} frames={len(samples)} mean_ms={elapsed / 1000:.3f} "
              f"{sections}", flush=True)
        if name == "dragon_move":
            print("FEL43 DRAGON_FRAME0 " + " ".join(
                f"{label}={samples[0].get(label, 0)}" for label in SHARED), flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("fixture", type=Path)
    parser.add_argument("sides", nargs="+", choices=SIDES)
    parser.add_argument("--paced", action="store_true")
    parser.add_argument("--reference", type=Path, help="Archived r3 motion.json")
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True)
    cases = {}
    valid = True
    for side in args.sides:
        folder = output / side
        cases[side] = run(side, args.fixture.resolve(), folder, args.paced)
        for line in (folder / "godot.log").read_text().splitlines():
            if line.startswith(("FEL43 PREP_BUDGET", "FEL43 MOTION ")):
                print(f"{side} {line}", flush=True)
            if side in ("v3", "v3-r1", "v3-r2") and line.startswith("FEL43 PREP_BUDGET") and not line.endswith("over=0 PASS"):
                valid = False
        report(side, cases[side])
    current = cases.get("v3-r2") or cases.get("v3-r1") or cases.get("v3")
    pinned = json.loads(args.reference.read_text())["cases"] if args.reference else (
        cases.get("v3-r1-pinned") or cases.get("v3-r0") or cases.get("v2r3-pinned"))
    if current is not None and pinned is not None:
        valid = action_bytes(current, pinned) and valid
    raise SystemExit(not valid)


if __name__ == "__main__":
    main()
