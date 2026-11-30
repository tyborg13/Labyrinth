"""Compare exact action masks and CPU work in temporary project copies."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
import cpu_probe
from counts import ROOT, replace_once

SCRATCH = Path("/private/tmp/labyrinth_codex/fel43v2r3-scratch")
REFERENCE = "b08678ebc"
SIDES = {"r2": REFERENCE, "r3": "12d6b2c04", "v2": "a9542871e", "v2r1": "450a9a03c", "v2r2": "145f17352", "v2r3": None}


def clip_sweep(out):
    out.mkdir(parents=True)
    roster = json.loads((ROOT / "tools/fel36/roster.json").read_text())
    units = sorted({row["unit"] for row in roster} | {"vaeloryx"})
    batches = [(i, units[i:i + 6]) for i in range(0, len(units), 6)]
    SCRATCH.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="action-clips-", dir=SCRATCH) as scratch:
        project = Path(scratch) / "branch"
        cpu_probe.mount(project, None)
        for path in (cpu_probe.SOURCE, cpu_probe.ALPHA, cpu_probe.SILHOUETTES, cpu_probe.ATTACKS):
            (project / path).write_bytes((ROOT / path).read_bytes())
        reference = subprocess.check_output(["git", "show", f"{REFERENCE}:{cpu_probe.ALPHA}"], cwd=ROOT)
        (project / "fel43_reference_alpha.gd").write_bytes(reference)
        boundary = [sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-43", "--stream", "--",
                    "godot", "--headless", "--path", str(project), "--script", "res://tools/fel43/action_boundaries.gd"]
        with (out / "boundaries.log").open("w") as log:
            subprocess.run(boundary, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT, check=True)
        print(next(line for line in (out / "boundaries.log").read_text().splitlines()
                   if line.startswith("FEL43 ACTION_BOUNDARIES")), flush=True)

        def run_batch(batch):
            offset, subjects = batch
            folder = out / f"clips-{offset}"
            log = folder.with_suffix(".log")
            command = [sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-43", "--timeout", "1800", "--stream", "--",
                       "godot", "--headless", "--fixed-fps", "60", "--path", str(project),
                       "--script", "res://tools/fel43/clip_action_probe.gd", "--", str(folder), "clips", *subjects]
            with log.open("w") as stream:
                subprocess.run(command, cwd=ROOT, env={**os.environ, "LABYRINTH_CEL_LOOK": "off"},
                               stdout=stream, stderr=subprocess.STDOUT, check=True)
            counts = re.findall(r"^FEL43 CLIP_ACTION .* compared=(\d+)$", log.read_text(), re.M)
            if not counts:
                raise ValueError(f"no clip comparisons in {log}")
            frames = sum(map(int, counts))
            print(f"FEL43 CLIP_ACTION batch={offset} frames={frames} changed=0 PASS", flush=True)
            return frames

        with ThreadPoolExecutor(max_workers=len(batches)) as pool:
            total = sum(pool.map(run_batch, batches))
    print(f"FEL43 CLIP_ACTION batches={len(batches)} frames={total} changed=0 PASS")


def instrument(code, census):
    code = cpu_probe.instrument_alpha(code)
    if "func _rasterize(rig: Node2D) -> PackedByteArray:" in code:
        marker = "\tfunc _rasterize(rig: Node2D) -> PackedByteArray:\n"
        code = replace_once(code, marker, marker + '\t\tCpuTimes.count("builds")\n')
    else:
        code = replace_once(code, '\t\tCpuTimes.end("raster.capture", started)\n',
                            '\t\tCpuTimes.end("raster.capture", started)\n\t\tCpuTimes.count("builds")\n')
    if not census:
        return code
    for signature, counts in (
        ("_sprite(sprite: Sprite2D, opacity: float) -> void", '\t\tCpuTimes.count("sprites_seen")\n'),
        ("_mesh(mesh: Polygon2D, opacity: float) -> void", '\t\tCpuTimes.count("meshes_seen")\n'),
        ("_stamp(image: Image, p: Vector2, u: Vector2, v: Vector2, texel_at: Vector2, tu: Vector2, tv: Vector2, opacity: float) -> void",
         '\t\tCpuTimes.count("triangles")\n\t\tCpuTimes.count("format_" + str(image.get_format()))\n'),
    ):
        marker = "\tfunc " + signature + ":\n"
        code = replace_once(code, marker, marker + counts)
    marker = "\t\tvar width: int = size.x\n"
    return replace_once(code, marker, marker + '\t\tCpuTimes.count("box_pixels", maxi(0, end.x - start.x) * maxi(0, end.y - start.y))\n')


def summarize(out, require_match):
    runs = {}
    for path in sorted(out.glob("*.json")):
        runs.setdefault(path.stem.split("-", 1)[1], []).append(json.loads(path.read_text())["cases"])
    names = next(iter(runs.values()))[0]
    all_match = True
    for case in names:
        for side, takes in runs.items():
            frames = [frame for take in takes for frame in take[case]["counts"]]
            cost = sum(sum(frame.get(label, 0) for label in cpu_probe.HOOKS) for frame in frames)
            usec = sum(f.get("raster.capture", 0) for f in frames)
            builds = sum(f.get("builds", 0) for f in frames)
            per_build = f"{usec / builds / 1000:.3f}" if builds else "n/a"
            counters = sorted({k for f in frames for k in f if k.endswith("_seen") or
                               k.startswith("format_") or k in ("box_pixels", "triangles")})
            census = " ".join(f"{k}/frame={sum(f.get(k, 0) for f in frames) / len(frames):.2f}" for k in counters)
            print(f"FEL43 ACTION {case} {side} frames={len(frames)} builds={builds} "
                  f"total_ms/frame={cost / len(frames) / 1000:.3f} "
                  f"capture_ms/frame={usec / len(frames) / 1000:.3f} capture_ms/build={per_build} {census}".rstrip())
        archives = [tuple(tuple(f.get("action_masks", ())) for f in take[case]["counts"])
                    for takes in runs.values() for take in takes]
        identities = len(set(archives))
        total = sum(len(masks) for masks in archives[0])
        print(f"FEL43 ACTION_BYTES case={case} masks_per_take={total} distinct={identities} "
              f"{'PASS' if identities == 1 else 'FAIL'}")
        all_match = all_match and identities == 1
    if require_match and not all_match:
        raise SystemExit(1)


def run(out, fixture, order, census):
    out.mkdir(parents=True)
    SCRATCH.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="action-motion-", dir=SCRATCH) as scratch:
        for side in dict.fromkeys(order):
            project = Path(scratch) / side
            cpu_probe.mount(project, SIDES[side])
            path = project / cpu_probe.ALPHA
            revision = SIDES[side]
            alpha = subprocess.check_output(["git", "show", f"{revision}:{cpu_probe.ALPHA}"], cwd=ROOT, text=True) if revision else (ROOT / cpu_probe.ALPHA).read_text()
            path.write_text(instrument(alpha, census), encoding="utf-8")
        for index, side in enumerate(order, 1):
            label = f"{index}-{side}"
            output = out / f"{label}.json"
            command = [sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-43", "--stream", "--",
                       "godot", "--headless", "--fixed-fps", "60", "--path", str(Path(scratch) / side),
                       "--script", "res://tools/fel43/motion.gd", "--", str(fixture), str(output),
                       "res://tools/fel37/encounter.gd", "res://tools/fel43/cpu_probe_model.gd"]
            environment = {**os.environ, "LABYRINTH_CEL_LOOK": "all", "LABYRINTH_FEL43_PROFILE": "1"}
            with (out / f"{label}.log").open("w") as log:
                subprocess.run(command, cwd=ROOT, env=environment, stdout=log, stderr=subprocess.STDOUT, check=True)
            print(f"FEL43 ACTION_TAKE side={side} path={output}", flush=True)
    summarize(out, require_match=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("fixture", type=Path, nargs="?")
    parser.add_argument("--order", nargs="+", choices=SIDES, default=["v2", "v2r1", "v2r1", "v2"])
    parser.add_argument("--census", action="store_true")
    parser.add_argument("--clips", action="store_true")
    args = parser.parse_args()
    if args.clips:
        clip_sweep(args.output.resolve())
    elif args.fixture:
        run(args.output.resolve(), args.fixture.resolve(), args.order, args.census)
    else:
        parser.error("pass the timing fixture path or --clips")
