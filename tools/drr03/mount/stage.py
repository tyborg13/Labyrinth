"""Stage the existing renderer and add timing to its original-image calls."""

import argparse
import re
from pathlib import Path
import shutil
import sys


ROOT = Path(__file__).resolve().parents[3]
HERE = Path(__file__).resolve().parent

COUNTERS = """static var drr03_reads: int
static var drr03_raw_reads: int
static var drr03_failed: int
static var drr03_total_usec: int
static var drr03_max_usec: int
static var drr03_frames: Dictionary
static var drr03_setup_usec: int
static var drr03_setup_frame: int
static var drr03_bake_usec: Dictionary

static func original_image(path: String) -> Image:
	var raw: bool = FileAccess.file_exists(path)
	var start: int = Time.get_ticks_usec()
	var image: Image = _drr03_original_image(path)
	var elapsed: int = Time.get_ticks_usec() - start
	drr03_reads += 1
	drr03_raw_reads += int(raw)
	drr03_failed += int(image == null or image.is_empty())
	drr03_total_usec += elapsed
	drr03_max_usec = maxi(drr03_max_usec, elapsed)
	var frame: int = Engine.get_process_frames()
	drr03_frames[frame] = true
	return image

static func _drr03_original_image(path: String) -> Image:
"""

SETUP_TIMING = """func setup(owner_renderer: Node, dragon: String, entry: Dictionary) -> void:
	var start: int = Time.get_ticks_usec()
	_drr03_setup(owner_renderer, dragon, entry)
	Source.drr03_setup_usec = Time.get_ticks_usec() - start
	Source.drr03_setup_frame = Engine.get_process_frames()

func _drr03_setup(owner_renderer: Node, dragon: String, entry: Dictionary) -> void:
"""

BAKE_TIMING = """func _prepare_bake() -> void:
	var start: int = Time.get_ticks_usec()
	_drr03_prepare_bake()
	var frame: int = Engine.get_process_frames()
	Source.drr03_bake_usec[frame] = Source.drr03_bake_usec.get(frame, 0) + Time.get_ticks_usec() - start

func _drr03_prepare_bake() -> void:
"""


def instrument(project):
    source = project / "scripts/dragon_body_fx/source.gd"
    reader = "static func original_image(path: String) -> Image:\n"
    body = source.read_text()
    if body.count(reader) != 1:
        raise ValueError("Original-image timing seam changed")
    source.write_text(body.replace(reader, COUNTERS))
    layer = project / "scripts/dragon_body_fx/layer.gd"
    setup = "func setup(owner_renderer: Node, dragon: String, entry: Dictionary) -> void:\n"
    body = layer.read_text()
    if body.count(setup) != 1:
        raise ValueError("FX mount timing seam changed")
    layer.write_text(body.replace(setup, SETUP_TIMING).replace("func _prepare_bake() -> void:\n", BAKE_TIMING))


def stage_minimal(project, source, compressed):
    paths = [
        "scripts/iskaldra_cutout/renderer.gd", "shaders/dragon_body_glow.gdshader",
        "scripts/room_import_image.gd", "export_presets.cfg",
    ]
    visited = set()
    while paths:
        relative = paths.pop()
        if relative in visited:
            continue
        visited.add(relative)
        target = project / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source / relative, target)
        if target.suffix == ".gd":
            for dependency in re.findall(r'(?:preload\(\s*|^extends\s+)"([^"]+)"', target.read_text(), re.M):
                path = (source / dependency[6:]) if dependency.startswith("res://") else (source / relative).parent / dependency
                paths.append(path.resolve().relative_to(source).as_posix())
    art = "assets/units/iskaldra_cutout"
    from_art = source / art
    to_art = project / art
    shutil.copytree(from_art, to_art, ignore=shutil.ignore_patterns("*.import") if compressed else None)
    shutil.copy2(ROOT / "tools/drr03/pack/project.godot", project / "project.godot")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path)
    parser.add_argument("--source", type=Path, default=ROOT)
    parser.add_argument("--baseline", type=Path, help="Reuse the instrumented sources from a previous mount pack.")
    parser.add_argument("--demo", action="store_true")
    parser.add_argument("--compressed", action="store_true", help="Exercise fallback imports in the minimal pack.")
    args = parser.parse_args()
    project, source = args.project.resolve(), args.source.resolve()
    if args.demo:
        sys.path.insert(0, str(ROOT / "tools"))
        from export_game import stage_project
        stage_project(source, project)
    else:
        stage_minimal(project, source, args.compressed)
    probe = HERE / "probe.gd"
    if args.baseline:
        package = Path("scripts/dragon_body_fx")
        for script in (args.baseline / package).glob("*.gd"):
            shutil.copy2(script, project / package / script.name)
        probe = args.baseline / "scripts/drr03_mount_probe.gd"
    else:
        instrument(project)
    config = project / "project.godot"
    config.write_text(re.sub(r'^run/main_scene=.*$', 'run/main_scene="res://scenes/drr03_mount_probe.tscn"', config.read_text(), flags=re.M))
    (project / "scenes").mkdir(exist_ok=True)
    shutil.copy2(HERE / "probe.tscn", project / "scenes/drr03_mount_probe.tscn")
    shutil.copy2(probe, project / "scripts/drr03_mount_probe.gd")


if __name__ == "__main__":
    main()
