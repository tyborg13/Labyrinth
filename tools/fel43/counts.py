"""Model the same-frame native draw queue at fel-38, round 0 and the working tree."""
import argparse
from collections import Counter
import json
import os
from pathlib import Path
import subprocess
import sys

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[2]
REFERENCE = "909115cb6"
ROUND0 = "7ae607f32"
REVISIONS = {"reference": REFERENCE, "round0": ROUND0, "round1": "dcf369168", "branch": None}
SOURCE = Path("scripts/board_occlusion_sources.gd")
SILHOUETTES = Path("scripts/board_occlusion_silhouettes.gd")
ALPHA = Path("scripts/board_occlusion_alpha.gd")
PATCHED_SCRIPTS = (SOURCE, SILHOUETTES, ALPHA)

STATS = """class MotionCounts extends RefCounted:
	static var active: bool = false
	static var model: Callable
	static var requests: Array[Dictionary]
	static var history: Dictionary
	const HISTORY_FRAMES := 28
	static var drawn: Dictionary
	static var forced: int
	static var views: int
	static var computes: int
	static var hits: int
	static var misses: int
	static var scan_usec: int

	static func reset() -> void:
		active = true
		requests.clear()
		drawn.clear()
		forced = 0
		views = 0
		computes = 0
		hits = 0
		misses = 0
		scan_usec = 0

"""


def replace_once(source, before, after):
    if source.count(before) != 1:
        raise ValueError(f"expected exactly one motion counter site for {before!r}")
    return source.replace(before, after, 1)


def instrument(source):
    compare_phase = "\t\t\tif phase.raster != values: continue\n" if "class Phase extends RefCounted:" in source else (
        "\t\t\tif key[2] != values: continue\n")
    append_phase = "\t\tsource.phases.append(phase)\n" if "class Phase extends RefCounted:" in source else (
        "\t\tsource.phases.append(key)\n")
    markers = {
        "class HoleMasks extends Node:": STATS + "class HoleMasks extends Node:",
        "\t\t_gpu = _safe_thread and has_rd\n": """		_gpu = _safe_thread and has_rd
		if MotionCounts.model.is_valid():
			_pass = MotionCounts.model.call()
			_gpu = true
""",
        "\tfunc _request_live_draw(view: SubViewport) -> void:\n": """	func _request_live_draw(view: SubViewport) -> void:
		if MotionCounts.active:
			var visible: bool = false
			var inputs: Array
			for binding: Dictionary in _rims.values():
				var region: Region = binding["source"]
				if region.view == null or region.view.get_ref() != view: continue
				inputs = region.inputs.values
				var rim: Sprite2D = binding["sprite"].get_ref()
				# A team rim uses its own mask without another body's overlap.
				if not is_instance_valid(rim) or not rim.is_visible_in_tree() or rim.self_modulate.a <= 0.0: continue
				var ink: ShaderMaterial = rim.material
				var color: Color = ink.get_shader_parameter("rim_color")
				var over: Variant = ink.get_shader_parameter("over_alpha")
				if color.a * rim.self_modulate.a <= (float(over) if over != null else 0.0): continue
				if rim.get_viewport_rect().intersects(rim.get_global_transform_with_canvas() * rim.get_rect()):
					visible = true
					break
			var id: int = view.get_instance_id()
			var recent: Array = MotionCounts.history.get(id, [])
			var match_at: int = recent.find(inputs)
			if match_at >= 0: recent.remove_at(match_at)
			recent.push_front(inputs.duplicate())
			if recent.size() > MotionCounts.HISTORY_FRAMES: recent.pop_back()
			MotionCounts.history[id] = recent
			MotionCounts.requests.append({"view": id, "name": str(view.get_path()), "visible": visible, "recurs": match_at >= 0})
""",
        compare_phase: compare_phase + "\t\t\tif MotionCounts.active: MotionCounts.hits += 1\n",
        append_phase: "\t\tif MotionCounts.active: MotionCounts.misses += 1\n" + append_phase,
        "\t\t_collect_unused()\n": """		var scan_started: int = Time.get_ticks_usec() if MotionCounts.active else 0
		_collect_unused()
		if MotionCounts.active: MotionCounts.scan_usec += Time.get_ticks_usec() - scan_started
""",
        "\t\tRenderingServer.call_on_render_thread(_batch.dispatch)\n": """		if MotionCounts.active: MotionCounts.computes += _batch.job_count
		RenderingServer.call_on_render_thread(_batch.dispatch)
""",
        "\t\tRenderingServer.force_draw(false, 0.0)\n": """		if MotionCounts.model.is_valid():
			if MotionCounts.active:
				MotionCounts.forced += 1
				MotionCounts.views += _live_draws.size()
				for state: ViewportState in _live_draws.values():
					var target: Viewport = state.view.get_ref()
					MotionCounts.drawn[target.get_instance_id()] = true
			for rid: RID in _live_draws:
				RenderingServer.viewport_set_update_mode(rid, RenderingServer.VIEWPORT_UPDATE_DISABLED)
		else:
			RenderingServer.force_draw(false, 0.0)
""",
    }
    for before, after in markers.items():
        source = replace_once(source, before, after)
    hit = "\t\tif source.phase_revision == revision and _masks.has(source.phase_key): return source.phase_key\n"
    if hit in source:
        source = replace_once(source, hit, hit.replace(": return", ":\n\t\t\tif MotionCounts.active: MotionCounts.hits += 1\n\t\t\treturn"))
    return source


def mount(destination, side):
    destination.mkdir()
    for path in ROOT.iterdir():
        if path.name in (".godot", "scripts"):
            target = destination / path.name
            target.mkdir()
            for child in path.iterdir():
                # Share immutable imports. Keep runner state and UID caches local.
                if path.name == ".godot" and child.name not in ("imported", "global_script_class_cache.cfg", "extension_list.cfg"):
                    continue
                if child.name not in {path.name for path in PATCHED_SCRIPTS}:
                    (target / child.name).symlink_to(child)
        elif not path.name.startswith("."):
            (destination / path.name).symlink_to(path)
    revision = REVISIONS[side]
    for path in PATCHED_SCRIPTS:
        source = (subprocess.check_output(["git", "show", f"{revision}:{path}"], cwd=ROOT, text=True)
                  if revision else (ROOT / path).read_text())
        (destination / path).write_text(instrument(source) if path == SOURCE else source)


def summarize(paths):
    fields = ("live_requests", "forced_draws", "views_drawn", "computes", "phase_hits", "phase_misses")
    results = [json.loads(path.read_text())["cases"] for path in paths]
    if any(set(result) != set(results[0]) for result in results[1:]):
        raise ValueError("case inventories differ")
    print("| Case | Frames | Requests | Forced draws | Views | Computes | Phase hits | Phase misses | Visible requests | Other overlap | Exact recurrences | Scan µs/frame |")
    print("| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |")
    for name, reference in results[0].items():
        totals = []
        for result in results:
            case = result[name]
            if case["frames"] != reference["frames"] or len(case["counts"]) != case["frames"]:
                raise ValueError(f"incomplete frame archive for {name}")
            counts = Counter()
            for frame in case["counts"]:
                for field in fields:
                    counts[field] += frame[field]
                counts["visible"] += sum(body["visible"] for body in frame["bodies"])
                counts["overlap"] += sum(body["other_overlap"] for body in frame["bodies"])
                counts["recurs"] += sum(body["recurs"] for body in frame["bodies"])
                counts["scan_usec"] += frame["scan_usec"]
            totals.append(counts)
        values = " | ".join(" → ".join(str(total[key]) for total in totals)
                            for key in (*fields, "visible", "overlap", "recurs"))
        scan = " → ".join(f"{total['scan_usec'] / reference['frames']:.2f}" for total in totals)
        print(f"| {name} | {reference['frames']} | {values} | {scan} |")


def run(out, fixture, sides):
    out.mkdir(parents=True)
    paths = []
    for side in sides:
        project = out / side
        mount(project, side)
        output = out / f"{side}.json"
        paths.append(output)
        command = [sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-43", "--stream", "--",
                   "godot", "--headless", "--fixed-fps", "60", "--path", str(project),
                   "--script", "res://tools/fel43/motion.gd", "--", str(fixture), str(output),
                   "res://tools/fel37/encounter.gd", "res://tools/fel43/count_model.gd"]
        log = out / f"{side}.log"
        with log.open("w") as stream:
            result = subprocess.run(command, cwd=ROOT, env={**os.environ, "LABYRINTH_CEL_LOOK": "all"},
                                    stdout=stream, stderr=subprocess.STDOUT)
        if result.returncode or not output.exists():
            raise SystemExit(f"{side} failed. Read {log}")
        print(next(line for line in log.read_text().splitlines() if line.startswith("FEL43 MOTION")), flush=True)
    if len(paths) > 1:
        summarize(paths)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("fixture", type=Path)
    parser.add_argument("--reference-only", action="store_true")
    parser.add_argument("--sides", nargs="+", choices=REVISIONS, default=("reference", "round0", "branch"))
    args = parser.parse_args()
    run(args.output.resolve(), args.fixture.resolve(), ("reference",) if args.reference_only else args.sides)
