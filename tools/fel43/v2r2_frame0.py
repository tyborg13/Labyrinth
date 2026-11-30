"""Measure the first submitted attack frames in a mounted headless project."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
import cpu_probe as cpu

BASE = "450a9a03c"
SCRATCH = Path("/private/tmp/labyrinth_codex/fel43v2r2-scratch")
ATTACKS = ("hero_melee", "hero_ranged", "enemy_melee", "enemy_ranged", "enemy_turn_three_attackers")


def instrument(project):
    path = project / cpu.ALPHA
    code = path.read_text()
    start = '\t\t\tvar image: Image = source_pixels.call(texture) if source_pixels.is_valid() else preload("res://scripts/asset_loader.gd").texture_source_image(texture)\n'
    if start in code:
        code = cpu.replace_once(code, start, '\t\t\tvar decode_started: int = CpuTimes.start()\n' + start +
            '\t\t\tCpuTimes.end("decode", decode_started)\n\t\t\tif decode_started != 0:\n'
            '\t\t\t\tCpuTimes.count("decode.count")\n\t\t\t\tif image != null: CpuTimes.count("decode.bytes", image.get_data().size())\n')
    for name, label in (("_classify_uv", "classify"), ("_rasterize", "build"), ("_prepare", "pipeline")):
        marker = next((line.strip().removeprefix("static func ").removeprefix("func ").removesuffix(":")
                       for line in code.splitlines() if line.strip().startswith((f"func {name}(", f"static func {name}("))), None)
        if marker:
            args = {"_classify_uv": "topology, image, uv", "_rasterize": "rig", "_prepare": ""}[name]
            code = cpu.wrap(code, label, marker, args, nested=True, result=True, static=f"static func {name}(" in code)
            code = cpu.replace_once(code, f'\t\tCpuTimes.end("{label}", started)\n',
                                    f'\t\tCpuTimes.end("{label}", started)\n\t\tCpuTimes.count("{label}.count")\n')
    prefix = "\t\tvar nonzero := PackedInt32Array()\n"
    if prefix in code:
        code = cpu.replace_once(code, prefix, "\t\tvar prefix_started: int = CpuTimes.start()\n" + prefix)
        after_prefix = "\t\t\t\topaque[row + x] = solid + opaque[row + x - stride]\n"
        code = cpu.replace_once(code, after_prefix, after_prefix +
            '\t\tCpuTimes.end("prefix", prefix_started)\n\t\tCpuTimes.count("prefix.count")\n')
    marker = "\t\tif cached.groups != groups:\n"
    if marker in code:
        code = cpu.replace_once(code, marker, marker + "\t\t\tvar topology_started: int = CpuTimes.start()\n")
        marker = "\t\t\t\t\tcached.triangles.append(indices[index + 1])\n"
        code = cpu.replace_once(code, marker, marker +
            '\t\t\tCpuTimes.end("topology", topology_started)\n\t\t\tCpuTimes.count("topology.count")\n')
    elif "func _prepare_topology(" in code:
        marker = "\t\tif cached.groups == groups: return cached\n"
        code = cpu.replace_once(code, marker, marker + "\t\tvar topology_started: int = CpuTimes.start()\n")
        marker = "\t\tcached.groups = cached.build_groups\n"
        code = cpu.replace_once(code, marker, marker +
            '\t\tCpuTimes.end("topology", topology_started)\n\t\tCpuTimes.count("topology.count")\n')
    if "class PreparationBudget:" in code:
        marker = "\tvar _warm_reads: Array[int]\n"
        code = cpu.replace_once(code, marker, marker + "\tvar _measuring_prep_read: bool\n")
        marker = "\t\t\t\t_pixels(texture)\n"
        code = cpu.replace_once(code, marker,
            "\t\t\t\t_measuring_prep_read = true\n" + marker + "\t\t\t\t_measuring_prep_read = false\n")
        code = cpu.replace_once(code, '\t\t\t\tCpuTimes.count("decode.count")\n',
            '\t\t\t\tCpuTimes.count("prep.decode.count" if _measuring_prep_read else "decode.count")\n')
        code = cpu.replace_once(code, 'if image != null: CpuTimes.count("decode.bytes", image.get_data().size())',
            'if image != null: CpuTimes.count("prep.decode.bytes" if _measuring_prep_read else "decode.bytes", image.get_data().size())')
    code = cpu.replace_once(code, "\t\t\tvar output: RID = _rd.texture_create(format, RDTextureView.new())\n",
        "\t\t\tvar started: int = CpuTimes.start()\n\t\t\tvar output: RID = _rd.texture_create(format, RDTextureView.new())\n"
        '\t\t\tCpuTimes.end("rd.alloc", started)\n\t\t\tCpuTimes.count("rd.alloc.count")\n')
    marker = "\t\t\tbindings = UniformSetCacheRD.get_cache(_shader, 0, uniforms)\n"
    code = cpu.replace_once(code, marker, "\t\t\tvar started: int = CpuTimes.start()\n" + marker +
                            '\t\t\tCpuTimes.end("uniform", started)\n\t\t\tCpuTimes.count("uniform.count")\n')
    path.write_text(code)
    path = project / cpu.SOURCE
    code = path.read_text()
    code = cpu.replace_once(code, "\t\t\t_index_tree(view, false)\n",
        '\t\t\tvar index_started: int = CpuTimes.start()\n\t\t\t_index_tree(view, false)\n'
        '\t\t\tCpuTimes.end("index", index_started)\n\t\t\tCpuTimes.count("index.count")\n')
    code = cpu.replace_once(code, "\t\tif not _spare_r8.has(size): return Texture2DRD.new()\n",
        '\t\tif not _spare_r8.has(size):\n\t\t\tvar started: int = CpuTimes.start()\n'
        '\t\t\tvar new_texture := Texture2DRD.new()\n\t\t\tCpuTimes.end("r8", started)\n'
        '\t\t\tCpuTimes.count("r8.count")\n\t\t\treturn new_texture\n')
    path.write_text(code)
    for path in (project / cpu.SILHOUETTES, project / cpu.ATTACKS):
        code = path.read_text().splitlines()
        lines = []
        for line in code:
            if "ImageTexture.create_from_image(" in line and "return " not in line:
                indent = line[:len(line)-len(line.lstrip())]
                lines.append(indent + "var image_started: int = CpuTimes.start()")
                lines.extend([line, indent + 'CpuTimes.end("image.alloc", image_started)',
                              indent + 'CpuTimes.count("image.alloc.count")'])
            else:
                lines.append(line)
        path.write_text("\n".join(lines) + "\n")


def compare_masks(cases, reference):
    expected = json.loads(reference.read_text())["cases"]
    if cases.keys() != expected.keys():
        raise ValueError("motion archives have different cases")
    masks = 0
    changed = 0
    for name, case in expected.items():
        before = [frame.get("action_masks", []) for frame in case["counts"]]
        after = [frame.get("action_masks", []) for frame in cases[name]["counts"]]
        masks += sum(map(len, before))
        changed += before != after
    print(f"FEL43 V2R1_MOTION_BYTES cases={len(cases)} masks={masks} changed_archives={changed} "
          f"{'PASS' if changed == 0 else 'FAIL'}")
    if not masks or changed:
        raise SystemExit(1)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("fixture", type=Path)
    parser.add_argument("--working", action="store_true")
    parser.add_argument("--compare", type=Path, metavar="MOTION_JSON")
    args = parser.parse_args()
    args.output.mkdir(parents=True)
    SCRATCH.mkdir(parents=True, exist_ok=True)
    archive = args.output.resolve() / "motion.json"
    with tempfile.TemporaryDirectory(prefix="frame0-", dir=SCRATCH) as tmp:
        project = Path(tmp) / "project"
        cpu.mount(project, None if args.working else BASE)
        instrument(project)
        command = [sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-43", "--stream", "--",
                   "godot", "--headless", "--fixed-fps", "60", "--path", str(project), "--script",
                   "res://tools/fel43/motion.gd", "--", str(args.fixture.resolve()), str(archive),
                   "res://tools/fel37/encounter.gd", "res://tools/fel43/cpu_probe_model.gd"]
        env = {**os.environ, "LABYRINTH_CEL_LOOK": "all", "LABYRINTH_FEL43_PROFILE": "1"}
        with (args.output / "godot.log").open("w") as log:
            subprocess.run(command, cwd=cpu.ROOT, env=env, stdout=log, stderr=subprocess.STDOUT, check=True)
    cases = json.loads(archive.read_text())["cases"]
    keys = (
        "decode.count", "decode.bytes", "prep.decode.count", "prep.decode.bytes", "decode", "raster.capture",
        "classify.count", "classify", "prefix.count", "prefix", "index.count", "index",
        "topology.count", "topology", "r8.count", "r8", "image.alloc.count",
        "image.alloc", "rd.alloc.count", "rd.alloc", "uniform.count", "uniform", "pipeline.count", "pipeline",
        "build.count", "build",
    )
    for name in ATTACKS:
        for take in ("_first", "_repeat"):
            frames = (0, 36, 72) if name == "enemy_turn_three_attackers" else (0,)
            for n in frames:
                frame = cases[name + take]["counts"][n]
                total = sum(frame.get(key, 0) for key in cpu.HOOKS)
                print(f"FEL43 FRAME0 {name}{take} frame={n} total_usec={total} " +
                      " ".join(f"{key}={frame.get(key, 0)}" for key in keys))
    if args.compare:
        compare_masks(cases, args.compare)


if __name__ == "__main__":
    main()
