"""Run matched headless idle probes in temporary instrumented projects."""
import argparse
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
REFERENCE = "1f5f73658"
OCCLUSION = {
    "board_occlusion_alpha.gd",
    "board_occlusion_sources.gd",
    "board_occlusion_silhouettes.gd",
}

STATS = """class IdleProfile extends RefCounted:
	static var active: bool = false
	static var model_draws: bool = false
	static var refreshes: int = 0
	static var refresh_usec: int = 0
	static var time_visits: int = 0
	static var code_reads: int = 0
	static var display_lookups: int = 0
	static var live_requests: int = 0
	static var size_reads: int = 0
	static var draw_usec: int = 0
	static var collect_usec: int = 0

"""


def inject(text, marker, added):
    if text.count(marker) != 1:
        raise ValueError(f"expected one profiling location {marker!r}")
    return text.replace(marker, marker + added, 1)


def instrument_sources(text, before):
    text = text.replace("class RasterInputs extends RefCounted:", STATS + "class RasterInputs extends RefCounted:", 1)
    text = inject(text, "\tfunc refresh(view: SubViewport, renderer: Variant) -> void:\n",
                  "\t\tvar started: int = Time.get_ticks_usec() if IdleProfile.active else 0\n")
    text = text.replace("\n\tfunc _put(value: Variant)", """
		if IdleProfile.active:
			IdleProfile.refreshes += 1
			IdleProfile.refresh_usec += Time.get_ticks_usec() - started

	func _put(value: Variant)""", 1)
    visit = ("\tstatic func find_time_coverage(node: Node) -> Shader:\n" if before
             else "\tfunc _watch_tree(node: Node) -> void:\n")
    text = inject(text, visit, "\t\tif IdleProfile.active: IdleProfile.time_visits += 1\n")
    if before:
        text = inject(text, "\tstatic func _coverage_reads_time(shader: Shader) -> bool:\n",
                      "\t\tif IdleProfile.active: IdleProfile.code_reads += 1\n")
    for method, counter in (
        ("\tstatic func body_display(view: SubViewport) -> SubViewport:\n", "display_lookups"),
        ("\tfunc _request_live_draw(view: SubViewport) -> void:\n", "live_requests"),
        ("\tfunc _live_target_size(view: SubViewport) -> Vector2i:\n", "size_reads"),
    ):
        text = inject(text, method, f"\t\tif IdleProfile.active: IdleProfile.{counter} += 1\n")
    text = inject(text, "\tfunc _draw_live_inputs() -> void:\n",
                  "\t\tvar started: int = Time.get_ticks_usec() if IdleProfile.active else 0\n")
    marker = "\t\t_collect_unused()\n"
    if text.count(marker) != 1:
        raise ValueError("expected one unused-mask collection call")
    text = text.replace(marker, """		var collect_started: int = Time.get_ticks_usec() if IdleProfile.active else 0
		_collect_unused()
		if IdleProfile.active: IdleProfile.collect_usec += Time.get_ticks_usec() - collect_started
""", 1)
    # Model valid texture availability while running the real queue and
    # size selection. The dummy backend has no native texture to measure.
    marker = "\t\tif _live_draws.is_empty(): return\n"
    if text.count(marker) != 1:
        raise ValueError("expected one draw-filter exit")
    model = """		if IdleProfile.model_draws:
			if IdleProfile.active: IdleProfile.draw_usec += Time.get_ticks_usec() - started
			_live_draws.clear()
			return
"""
    return text.replace(marker, model + marker, 1)


def instrument_alpha(text, before):
    text = inject(text, "class ShaderCoverage extends RefCounted:\n",
                  "\tstatic var idle_active: bool = false\n\tstatic var idle_code_reads: int = 0\n")
    marker = "\t\treads_time = false\n" if before else "\tstatic func _shader_source(shader: Shader) -> String:\n"
    return inject(text, marker, "\t\tif idle_active: idle_code_reads += 1\n")


def mount_project(destination, before=None, profile=False):
    destination.mkdir(parents=True)
    for path in ROOT.iterdir():
        if not path.name.startswith(".") and path.name not in ("scripts", "tools"):
            (destination / path.name).symlink_to(path)
    cache = destination / ".godot"
    cache.mkdir()
    for name in ("extension_list.cfg", "global_script_class_cache.cfg", "uid_cache.bin", "imported"):
        path = ROOT / ".godot" / name
        if path.exists():
            (cache / name).symlink_to(path)
    for folder, historical in (
        ("scripts", OCCLUSION),
        ("tools", {"fel37"}),
        ("tools/fel37", {"native.sh", "proof.py"}),
    ):
        target = destination / folder
        target.mkdir(exist_ok=True)
        for path in (ROOT / folder).iterdir():
            if folder == "tools" and path.name == "fel37":
                continue
            if path.name not in historical:
                (target / path.name).symlink_to(path)
                continue
            source = subprocess.check_output(
                ["git", "show", f"{before}:{folder}/{path.name}"], cwd=ROOT, text=True
            ) if before else path.read_text()
            if profile and path.name == "board_occlusion_sources.gd":
                source = instrument_sources(source, before == REFERENCE)
            elif profile and path.name == "board_occlusion_alpha.gd":
                source = instrument_alpha(source, before == REFERENCE)
            (target / path.name).write_text(source)
            (target / path.name).chmod(path.stat().st_mode & 0o777)


def run(out, fixture, reference=REFERENCE):
    env = {**os.environ, "LABYRINTH_CEL_LOOK": "all"}
    for side in ("before", "after"):
        mount_project(out / side, before=reference if side == "before" else None, profile=True)
    for fight in ("dragon", "crowd", "iskaldra"):
        for side in ("before", "after"):
            log = out / f"{side}-{fight}.log"
            command = [
                sys.executable, str(ROOT / "tools/godot_task_runner.py"), "--task-id", os.environ.get("FEL37_TASK_ID", "fel-38"),
                "--stream", "--", "godot", "--headless", "--fixed-fps", "60",
                "--path", str(out / side), "--script", str(ROOT / "tools/fel38/idle_profile.gd"),
                "--", fight, str(fixture), side,
            ]
            with log.open("w") as stream:
                result = subprocess.run(command, cwd=ROOT, env=env, stdout=stream, stderr=subprocess.STDOUT)
            lines = [line for line in log.read_text().splitlines() if line.startswith("FEL38 IDLE")]
            for line in lines:
                print(line, flush=True)
            if result.returncode or not lines:
                raise SystemExit(f"{side} {fight} failed. Read {log}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--fixture", type=Path)
    parser.add_argument("--baseline-only", action="store_true")
    parser.add_argument("--reference", default=REFERENCE)
    args = parser.parse_args()
    if args.baseline_only:
        mount_project(args.output.resolve(), before=args.reference)
    elif args.fixture:
        run(args.output.resolve(), args.fixture.resolve(), args.reference)
    else:
        parser.error("--fixture is required for idle profiling")
