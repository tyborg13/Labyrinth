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

BASE = "145f17352"
SCRATCH = Path("/private/tmp/labyrinth_codex/fel43v3-scratch")
ATTACKS = ("hero_melee", "hero_ranged", "enemy_melee", "enemy_ranged", "enemy_turn_three_attackers")


def pin_baseline_sources(project):
    runtime = project / "scripts/maquette_cutout_runtime"
    runtime.unlink()
    runtime.mkdir()
    for source in (cpu.ROOT / "scripts/maquette_cutout_runtime").iterdir():
        (runtime / source.name).symlink_to(source)
    for relative in ("scripts/room_import_image.gd", "scripts/maquette_cutout_runtime/humanoid_continuations.gd"):
        target = project / relative
        target.unlink()
        target.write_bytes(subprocess.check_output(["git", "show", f"{BASE}:{relative}"], cwd=cpu.ROOT))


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
    if "\tvar _warm_reads: Array[int]\n" in code:
        marker = "\tvar _warm_reads: Array[int]\n"
        code = cpu.replace_once(code, marker, marker + "\tvar _measuring_prep_read: bool\n")
        marker = "\t\t\t\t_pixels(texture)\n"
        code = cpu.replace_once(code, marker,
            "\t\t\t\t_measuring_prep_read = true\n" + marker + "\t\t\t\t_measuring_prep_read = false\n")
        code = cpu.replace_once(code, '\t\t\t\tCpuTimes.count("decode.count")\n',
            '\t\t\t\tCpuTimes.count("prep.decode.count" if _measuring_prep_read else "decode.count")\n')
        code = cpu.replace_once(code, 'if image != null: CpuTimes.count("decode.bytes", image.get_data().size())',
            'if image != null: CpuTimes.count("prep.decode.bytes" if _measuring_prep_read else "decode.bytes", image.get_data().size())')
    elif "class SourceImages" in code:
        marker = next((line for line in code.splitlines(keepends=True) if line.lstrip().startswith("pixels = decode(")), "")
        if marker and marker.startswith("\t\tpixels"):
            marker = "\t" + marker
            code = code.replace(marker[1:], "\t\tif not path_for(texture).is_empty():\n" + marker, 1)
        code = cpu.replace_once(code, marker,
            "\t\t\tvar started: int = CpuTimes.start()\n" + marker +
            '\t\t\tCpuTimes.end("decode", started)\n\t\t\tCpuTimes.count("decode.count")\n'
            '\t\t\tif pixels != null: CpuTimes.count("decode.bytes", pixels.get_data().size())\n')
        for label in ("gpu", "async"):
            marker = next((line for line in code.splitlines(keepends=True) if line.strip() == label + "_reads += 1"), "")
            if marker:
                code = cpu.replace_once(code, marker, marker + marker.split(label)[0] + f'CpuTimes.count("{label}.reads")\n')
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
    parser.add_argument("--paced", action="store_true")
    parser.add_argument("--compare", type=Path, metavar="MOTION_JSON")
    args = parser.parse_args()
    args.output.mkdir(parents=True)
    SCRATCH.mkdir(parents=True, exist_ok=True)
    archive = args.output.resolve() / "motion.json"
    with tempfile.TemporaryDirectory(prefix="frame0-", dir=SCRATCH) as tmp:
        project = Path(tmp) / "project"
        cpu.mount(project, None if args.working else BASE)
        if not args.working:
            pin_baseline_sources(project)
        instrument(project)
        motion = project / "fel43_motion_measurement.gd"
        code = (cpu.ROOT / "tools/fel43/motion.gd").read_text()
        # The frame signal covers fixture entry as well as the settle frames.
        hook = """var _prep_board: int
var _prep_entered: int
var _prep_reported: bool

func _probe_preparation() -> void:
	if not is_instance_valid(_board): return
	var id: int = _board.get_instance_id()
	if id != _prep_board:
		_prep_board = id
		_prep_entered = Engine.get_process_frames()
		_prep_reported = false
	var painter: Node = _board.get("_occlusion_silhouettes")
	if painter == null or _prep_reported or _board.combat_state.is_empty(): return
	var raster: RefCounted = painter.alpha_masks._actions
	if not raster._warm_owners.is_empty() and raster._warm_queue.is_empty():
		_prep_reported = true
		print("FEL43 PREPARATION fixture=%s frames=%d actors=%d" %
			[_fixture_name, Engine.get_process_frames() - _prep_entered, raster._warm_owners.size()])

"""
        code = code.replace("func _initialize() -> void:\n", hook + "func _initialize() -> void:\n\tprocess_frame.connect(_probe_preparation)\n", 1)
        motion.write_text(code)
        command = [sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-43", "--stream", "--",
                   "godot", "--headless", "--fixed-fps", "60", "--path", str(project), "--script",
                   "res://fel43_motion_measurement.gd", "--", str(args.fixture.resolve()), str(archive),
                   "res://tools/fel37/encounter.gd", "res://tools/fel43/cpu_probe_model.gd"]
        if args.paced:
            command[command.index("--fixed-fps")] = "--max-fps"
        env = {**os.environ, "LABYRINTH_CEL_LOOK": "all", "LABYRINTH_FEL43_PROFILE": "1"}
        with (args.output / "godot.log").open("w") as log:
            subprocess.run(command, cwd=cpu.ROOT, env=env, stdout=log, stderr=subprocess.STDOUT, check=True)
    cases = json.loads(archive.read_text())["cases"]
    keys = (
        "decode.count", "decode.bytes", "prep.decode.count", "prep.decode.bytes", "gpu.reads", "async.reads", "decode", "raster.capture",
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
