"""Interleave windowless timing takes with temporary copies of the render scripts."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
from counts import ROOT, SOURCE, SILHOUETTES, ALPHA, replace_once

ATTACKS = Path("scripts/board_occlusion_unit_attacks.gd")
REVISIONS = {"r0": "7ae607f32", "r1": "dcf369168", "r2": None}
MOTION = ("hero_walk_3", "hero_melee", "hero_ranged", "enemy_turn_two_movers", "normal_idle")
HOOKS = ("hole.sample", "atlas.sample", "silhouettes.process", "attacks.process")

CLOCK_DECL = 'const CpuTimes = preload("res://tools/fel43/cpu_probe_clock.gd")'


def wrap(code, label, signature, call, nested=False, result=False, provider="CpuTimes", static=False):
    prefix = "\t" if nested else ""
    name = signature.split("(")[0]
    start = prefix + ("static " if static else "") + "func " + signature + ":\n"
    body = prefix + "\t"
    original = "_profiled" + name
    statement = f"var result = {original}({call})" if result else f"{original}({call})"
    wrapper = (start + f"{body}var started: int = {provider}.start()\n"
               f"{body}{statement}\n{body}{provider}.end(\"{label}\", started)\n")
    if result:
        wrapper += f"{body}return result\n"
    return replace_once(code, start, wrapper + "\n" + start.replace(f"func {name}(", f"func {original}("))


def instrument_source(code):
    code = replace_once(code, "class HoleMasks extends Node:", CLOCK_DECL + "\n\nclass HoleMasks extends Node:")
    code = replace_once(code, "\t\t_gpu = _safe_thread and has_rd\n", """		_gpu = _safe_thread and has_rd
		if CpuTimes.factory.is_valid():
			_pass = CpuTimes.factory.call()
			_gpu = true
""")
    code = replace_once(code, "\t\tRenderingServer.force_draw(false, 0.0)\n", """		if CpuTimes.factory.is_valid():
			for rid: RID in _live_draws:
				RenderingServer.viewport_set_update_mode(rid, RenderingServer.VIEWPORT_UPDATE_DISABLED)
		else:
			RenderingServer.force_draw(false, 0.0)
""")
    for label, signature, call, result in (
        ("hole.sample", "sample() -> void", "", False),
        ("atlas.sample", "_sample_live() -> void", "", False),
        ("raster.refresh", "refresh(view: SubViewport, renderer: Variant) -> void", "view, renderer", False),
        ("mask.select", "_select_mask(source: Region, view: SubViewport) -> Texture2D", "source, view", True),
        ("mask.scan", "_collect_unused() -> void", "", False),
    ):
        code = wrap(code, label, signature, call, nested=True, result=result)
    if "_put_collection(value: Variant) -> void:" in code:
        code = wrap(code, "raster.collections", "_put_collection(value: Variant) -> void", "value", nested=True)
    return code


def instrument_layer(code, path):
    code = code.replace('const Sources = preload("res://scripts/board_occlusion_sources.gd")',
                        'const Sources = preload("res://scripts/board_occlusion_sources.gd")\nconst CpuTimes = Sources.CpuTimes', 1)
    if path == ATTACKS:
        return wrap(code, "attacks.process", "_process(delta: float) -> void", "delta")
    code = wrap(code, "silhouettes.process", "_process(delta: float) -> void", "delta")
    stamp_arg = ", action_stamps: Variant = null" if "fill_grid: Vector4, action_stamps: Variant = null" in code else ""
    stamp_value = ", action_stamps" if stamp_arg else ""
    code = wrap(code, "rim.sync", f"_sync_rims(sources: Array[Dictionary], masks: Array[Dictionary], fill_grid: Vector4{stamp_arg}) -> void",
                "sources, masks, fill_grid" + stamp_value)
    if "func _rim_bodies(action_stamps:" in code:
        code = wrap(code, "rim.bodies", "_rim_bodies(action_stamps: Variant = null) -> Dictionary", "action_stamps", result=True)
    else:
        code = wrap(code, "rim.bodies", f"_rim_bodies(sources: Array[Dictionary]{stamp_arg}) -> Dictionary", "sources" + stamp_value, result=True)
    return wrap(code, "rim.advance", "_advance_rims(delta: float) -> bool", "delta", result=True)


def instrument_alpha(code):
    code = replace_once(code, "extends RefCounted\n", "extends RefCounted\n\n" + CLOCK_DECL + "\n")
    for label, signature, call, nested, static in (
        ("raster.action", "action_source(source: Dictionary, draw: Dictionary, stamp: Array) -> Dictionary", "source, draw, stamp", False, False),
        ("raster.occupancy", "_occupancy(bits: PackedByteArray, dimensions: Vector2i, key: Variant, rgba: PackedByteArray = PackedByteArray()) -> Dictionary", "bits, dimensions, key, rgba", False, True),
        ("raster.capture", "capture(view: SubViewport, rig: Node2D, sample_scale: float = MASK_SCALE) -> PackedByteArray", "view, rig, sample_scale", True, False),
        ("raster.skin", "_skin(mesh: Polygon2D, vertices: PackedVector2Array) -> PackedVector2Array", "mesh, vertices", True,
         "static func _skin(" in code),
        ("rim.coverage", "coverage(target: Dictionary, blockers: Array[Dictionary]) -> float", "target, blockers", False, True),
        ("rim.contact", "_cells_meet(target: Dictionary, blocker: Dictionary, radius: float) -> bool", "target, blocker, radius", False, True),
    ):
        if signature in code:
            code = wrap(code, label, signature, call, nested=nested, result=True, static=static)
    code = replace_once(code, '\tCpuTimes.end("raster.action", started)\n', """	CpuTimes.end("raster.action", started)
	if started != 0 and result.has("mask"):
		var bits: PackedByteArray = result["mask"].get("bits", PackedByteArray())
		CpuTimes.masks.append(bits)
""")
    return code


def mount(project, ref):
    project.mkdir()
    for child in ROOT.iterdir():
        if not child.name.startswith(".") and child.name != "scripts":
            (project / child.name).symlink_to(child)
    imports = project / ".godot"
    imports.mkdir()
    for name in ("imported", "global_script_class_cache.cfg", "extension_list.cfg"):
        source = ROOT / ".godot" / name
        if source.exists():
            (imports / name).symlink_to(source)
    scripts = project / "scripts"
    scripts.mkdir()
    for child in (ROOT / "scripts").iterdir():
        if child.name in {p.name for p in (SOURCE, ALPHA, SILHOUETTES, ATTACKS)}:
            continue
        if ref and child.name == "combat_board_view.gd":
            (scripts / child.name).write_bytes(subprocess.check_output(
                ["git", "show", f"{ref}:scripts/{child.name}"], cwd=ROOT))
        else:
            (scripts / child.name).symlink_to(child)
    for path in (SOURCE, SILHOUETTES, ATTACKS, ALPHA):
        code = subprocess.check_output(["git", "show", f"{ref}:{path}"], cwd=ROOT, text=True) if ref else (ROOT / path).read_text()
        if path == SOURCE:
            code = instrument_source(code)
        elif path == ALPHA:
            code = instrument_alpha(code)
        else:
            code = instrument_layer(code, path)
        (project / path).write_text(code)


def run(out, fixture, sides):
    out.mkdir(parents=True)
    with tempfile.TemporaryDirectory(prefix="fel43-cpu-projects-") as scratch:
        for side in dict.fromkeys(sides):
            mount(Path(scratch) / side, REVISIONS[side])
        for index, side in enumerate(sides, 1):
            label = f"{index}-{side}"
            path = out / f"{label}.json"
            command = [sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-43", "--stream", "--",
                       "godot", "--headless", "--fixed-fps", "60", "--path", str(Path(scratch) / side),
                       "--script", "res://tools/fel43/motion.gd", "--", str(fixture), str(path),
                       "res://tools/fel37/encounter.gd", "res://tools/fel43/cpu_probe_model.gd"]
            with (out / f"{label}.log").open("w") as log:
                subprocess.run(command, cwd=ROOT, env={**os.environ, "LABYRINTH_CEL_LOOK": "all",
                               "LABYRINTH_FEL43_PROFILE": "1"}, stdout=log, stderr=subprocess.STDOUT, check=True)
            print(f"FEL43 CPU_TAKE side={side} results={path}", flush=True)
    summarize(out)


def summarize(out):
    reads = {}
    for path in sorted(out.glob("*.json")):
        if "-" not in path.stem:
            continue
        side = path.stem.split("-", 1)[1]
        reads.setdefault(side, []).append(json.loads(path.read_text())["cases"])
    for name in (*MOTION, "crowded_idle"):
        parity = set()
        for side, runs in reads.items():
            samples = [frame for run in runs for frame in run[name]["counts"]]
            for run in runs:
                parity.add(tuple(tuple(frame.get("action_masks", ())) for frame in run[name]["counts"]))
            totals = {}
            for frame in samples:
                for label, count in frame.items():
                    if label != "action_masks":
                        totals[label] = totals.get(label, 0) + count
            top = sorted(totals, key=totals.get, reverse=True)[:5]
            cost = sum(totals.get(label, 0) for label in HOOKS) / len(samples) / 1000
            stamps = totals.get("raster.refresh", 0) / len(samples) / 1000
            predraw = sorted(f.get("predraw.wall", 0) for f in samples)[len(samples) // 2] / 1000
            details = " ".join(f"{label}={totals[label] / len(samples) / 1000:.3f}" for label in top + [key for key in totals if key not in top])
            print(f"FEL43 CPU {name} {side} frames={len(samples)} added_ms={cost:.3f} "
                  f"stamp_ms={stamps:.3f} predraw_wall_p50_ms={predraw:.3f} {details}")
        print(f"FEL43 ACTION_BITS case={name} distinct_archives={len(parity)} {'PASS' if len(parity) == 1 else 'FAIL'}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("fixture", type=Path)
    parser.add_argument("--order", nargs="+", choices=REVISIONS, default=["r0", "r1", "r2", "r2", "r1", "r0"])
    args = parser.parse_args()
    run(args.output.resolve(), args.fixture.resolve(), args.order)
