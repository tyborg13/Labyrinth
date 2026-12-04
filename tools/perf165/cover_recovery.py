#!/usr/bin/env python3
"""Inject prewarm failures into a disposable headless New Run and Continue."""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys

TOOLS = Path(__file__).resolve().parents[1]
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
from perf173.run import overlay, release_revision

RECIPE = "section map fog"
CASES = ("null-sample", "null-shader", "missing-costs", "deadline", "slow-at-deadline",
         "draw-error", "freed-sample", "fractional-cost", "missing-row", "frame-parity")
SLOW_RUNS = 5
ONE_FRAME_USEC = 16_667
SHADOW_RECIPE = "ground contact shadow mesh"
DEADLINE_USEC = 1_000_000
SHADOW_ESTIMATE_USEC = 48_728
INJECTED_DRAW_USEC = 900_000
FRAME_SLACK_USEC = 150_000


def patch(path, before, after):
    text = path.read_text()
    if text.count(before) != 1:
        raise ValueError(f"{path.name}: expected one injection site for {before!r}")
    if path.is_symlink():
        path.unlink()
    path.write_text(text.replace(before, after))


def inject(project, case):
    scripts = project / "scripts"
    transition = scripts / "menu_run_transition.gd"
    join = '\ttransition._record_performance_phase("presentation_ready_wait", performance_started)'
    patch(transition, join, '''\tprint("PERF174B JOIN: elapsed_us=%d expired=%s" % [
		Time.get_ticks_usec() - transition._canvas_prewarm_join_started_usec
			if transition._canvas_prewarm_join_started_usec > 0 else 0,
		transition._prewarm_deadline_reached()])
	tree.root.remove_meta("perf174b_test_no_present")
''' + join)
    if case in ("null-sample", "null-shader"):
        sample = scripts / "canvas_pipeline_sample.gd"
        witness = f'\tif recipe["name"] == "{RECIPE}":\n\t\tprint("PERF174B INJECTED SAMPLE: {case}")\n'
        if case == "null-sample":
            body = '\tvar path: String = recipe.get("path", "")'
            patch(sample, body, witness + '\t\treturn null\n' + body)
        else:
            body = '\t\tif shader == null:'
            patch(sample, body, '\t' + witness.replace('\n\t', '\n\t\t').rstrip()
                  + '\n\t\t\tshader = _null_sample_shader()\n' + body)
            sample.write_text(sample.read_text() + '\nstatic func _null_sample_shader() -> Shader:\n\treturn null\n')
    if case == "missing-costs":
        (scripts / "canvas_pipeline_costs.json").unlink()
        probe = project / "tools/perf173/probe.gd"
        marker = '\t_fixture = load("res://tools/perf173/fixture.gd").new()'
        patch(probe, marker, '''\tvar recipes = preload("res://scripts/canvas_pipeline_recipes.gd")
	if recipes.cost_data()["source"] != "Fallback estimate":
		_reject("Missing estimate table did not use the fallback")
		return
	for name: String in recipes.catalog()["recipes"]:
		if recipes.estimated_compile_usec({"name": name}) != 470000:
			_reject("Missing estimate table changed fallback for " + name)
			return
	print("PERF174B FALLBACK: all recipes use 470000 us")
''' + marker)
    if case in ("deadline", "slow-at-deadline"):
        marker = '\ttransition._canvas_prewarm_paused = false'
        patch(transition, marker, marker + """
	if tree.root.has_meta("perf174_capture_first_room"):
		PipelinePrewarm.stop(transition)
		tree.root.remove_meta(PipelinePrewarm.WARMED_META)
		transition._canvas_prewarm_paused = true
""")
        marker = '\t\tPipelinePrewarm.finish_before(transition, transition._canvas_prewarm_deadline_usec)'
        patch(transition, marker, marker + """
		if tree.root.has_meta("perf174_capture_first_room"):
			tree.root.set_meta("perf174b_test_no_present", true)
			print("PERF174B PRESENTATION SIGNAL: suppressed during readiness join")
""")
        ready = scripts / "run_scene.gd"
        marker = 'func initial_presentation_is_ready() -> bool:'
        patch(ready, marker, marker + """
	if get_tree().root.has_meta("perf174b_test_no_present"): return false
""")
        marker = '\tawait Shutdown.present_preparation(tree)'
        patch(transition, marker, """\tif tree.root.has_meta("perf174b_test_no_present"):
		await Signal()
		return
""" + marker)
        if case == "slow-at-deadline":
            marker = 'print("PERF174B PRESENTATION SIGNAL: suppressed during readiness join")'
            patch(transition, marker, marker + f"""
			var worker: Node = transition.get_node(PipelinePrewarm.NODE_NAME)
			worker._recipes = preload("res://scripts/typed_arrays.gd").dictionaries([])
			for recipe: Dictionary in PipelinePrewarm.Recipes.for_phase(PipelinePrewarm.Recipes.Phase.LOADING_COVER, false):
				if recipe["name"] == "{SHADOW_RECIPE}": worker._recipes.append(recipe)
			var deadline: int = transition._canvas_prewarm_deadline_usec
			tree.root.set_meta("perf174b_test_slow_deadline", deadline)
			worker._submission_allowed = func() -> bool: return Time.get_ticks_usec() >= deadline - 80000
""")
            # Mesh samples use the geometry script with a built-in draw_mesh command.
            geometry = scripts / "canvas_pipeline_geometry.gd"
            marker = 'func _draw() -> void:'
            patch(geometry, marker, marker + f"""
	if material != null and material.resource_name == "{SHADOW_RECIPE}" and get_tree().root.has_meta("perf174b_test_slow_deadline"):
		var deadline: int = get_tree().root.get_meta("perf174b_test_slow_deadline")
		get_tree().root.remove_meta("perf174b_test_slow_deadline")
		var started: int = Time.get_ticks_usec()
		OS.delay_msec(900)
		print("PERF174B INJECTED SLOW DRAW: remaining_us=%d measured_us=%d" % [deadline - started, Time.get_ticks_usec() - started])
""")
    if case == "draw-error":
        geometry = scripts / "canvas_pipeline_geometry.gd"
        marker = 'func _rect() -> bool:'
        patch(geometry, marker, marker + f"""
	if material != null and material.resource_name == "{RECIPE}":
		print("PERF174B INJECTED SAMPLE: draw-error")
		var empty: Array = []
		var _fault: Variant = empty[0]
""")
    if case == "freed-sample":
        worker = scripts / "canvas_pipeline_prewarm.gd"
        marker = '\tvar presented_usec: int = Time.get_ticks_usec()'
        patch(worker, marker, marker + f"""
	if not _rendered:
		for entry: Dictionary in _batch.values():
			if entry["recipe"]["name"] == "{RECIPE}" and is_instance_valid(entry["sample"]):
				print("PERF174B INJECTED SAMPLE: freed-sample")
				entry["sample"].free()
""")
    if case in ("fractional-cost", "missing-row"):
        costs_path = scripts / "canvas_pipeline_costs.json"
        costs = json.loads(costs_path.read_text())
        if case == "fractional-cost":
            costs["estimates"]["event reward silhouette"]["usec"] = 0.5
        else:
            del costs["estimates"]["event reward silhouette"]
        costs_path.unlink()
        costs_path.write_text(json.dumps(costs))
        directory = project / "tools/perf165"
        directory.unlink()
        directory.mkdir()
        test_script = (TOOLS / "perf165/lifecycle.gd").read_text()
        for field in ("SPENT_BEFORE_DRAW_USEC", "STARTING_SPEND_USEC"):
            test_script = test_script.replace(f"{field} := 1200000", f"{field} := 1000000")
        (directory / "lifecycle.gd").write_text(test_script)


def run(case, output, task_id="perf-174b"):
    output.mkdir(parents=True)
    with overlay(ROOT, True, first_frames=True) as project:
        inject(project, case)
        script = (["res://tools/perf165/lifecycle.gd"] if case in ("fractional-cost", "missing-row") else [
            "res://tools/perf173/probe.gd", "--", "--capture-dry-run", "--first-session-frames", f"--output={output}"])
        command = [sys.executable, str(TOOLS / "godot_task_runner.py"), "--task-id", task_id,
                   "--project", str(project), "--stream", "--", "godot", "--headless", "--fixed-fps", "60",
                   "--path", str(project), "--script", *script]
        env = dict(os.environ, LABYRINTH_CEL_LOOK="all", LABYRINTH_GROUND_FX="pixel")
        with (output / "runner.log").open("w") as log:
            process = subprocess.run(command, env=env, stdout=log, stderr=subprocess.STDOUT)
    log = (output / "runner.log").read_text()
    if case == "draw-error":
        errors = [line for line in log.splitlines() if line.startswith("SCRIPT ERROR:")]
        assert len(errors) == log.count("PERF174B INJECTED SAMPLE: draw-error") and errors, errors
        assert all("index" in error and ("out of bounds" in error.lower() or "invalid access" in error.lower())
                   for error in errors), errors
    else:
        process.check_returncode()
    if case in ("fractional-cost", "missing-row"):
        expected = "PERF174B COVER ALLOWANCE: PASS (estimate_us=470000 measured_us=900000 charged_us=1900000 later_paid=0)"
        warnings = log.count("Canvas prewarm missing or invalid estimate: event reward silhouette")
        assert warnings == 1, log
        assert expected in log, log
        print(f"PERF174B ESTIMATE RECOVERY: PASS case={case} warnings={warnings} {expected.split(' (')[1].rstrip(')')}", flush=True)
        return
    joins = [(int(usec), expired == "true") for usec, expired in re.findall(r"PERF174B JOIN: elapsed_us=(\d+) expired=(\w+)", log)]
    receipt = json.loads((output / "receipt.json").read_text())
    warmed = receipt["trials"]["cold"]["warmed_canvas_recipes"]
    assert len(joins) == 2 and len(receipt["first_frames"]) == 5 and warmed, (case, joins)
    assert joins[1][0] <= DEADLINE_USEC + FRAME_SLACK_USEC, (case, joins)
    if case == "slow-at-deadline":
        match = re.search(r"PERF174B INJECTED SLOW DRAW: remaining_us=(\d+) measured_us=(\d+)", log)
        assert match, log
        remaining, measured = map(int, match.groups())
        bound = DEADLINE_USEC + measured + ONE_FRAME_USEC
        assert SHADOW_ESTIMATE_USEC + 16_000 <= remaining <= 80_000 and joins[0][1], (remaining, joins)
        assert measured >= INJECTED_DRAW_USEC and joins[0][0] <= bound, (joins, bound)
        print(f"PERF174B DEADLINE OVERRUN: PASS (remaining_us={remaining} measured_us={measured} reveal_us={joins[0][0]} bound_us={bound})",
              flush=True)
    else:
        assert joins[0][0] <= DEADLINE_USEC + FRAME_SLACK_USEC, (case, joins)
    if case in ("deadline", "slow-at-deadline"):
        assert joins[0][1] and not joins[1][1], (case, joins)
        assert "PERF174B PRESENTATION SIGNAL: suppressed during readiness join" in log
        assert any(key.startswith(RECIPE + "/") for key in warmed), warmed
    if case in ("null-sample", "null-shader", "draw-error", "freed-sample"):
        assert 1 <= log.count("PERF174B INJECTED SAMPLE:") <= 2, case
        assert log.count("Canvas prewarm sample failed: " + RECIPE) == 1, case
        assert not any(key.startswith(RECIPE + "/") for key in warmed), warmed
    if case == "missing-costs":
        assert "PERF174B FALLBACK: all recipes use 470000 us" in log, case
    print(f"PERF174B COVER RECOVERY: PASS case={case} first_us={joins[0][0]} "
          f"continue_us={joins[1][0]} deadline_hit={joins[0][1]} later_cover_warmed={len(warmed)}", flush=True)


def frame_parity(output, task_id="perf-174b"):
    """Compare the release readiness boundary and handoff for a ready fixture."""
    receipts = {}
    revision = release_revision(ROOT)
    for motion in ("normal", "reduced"):
        for arm in ("release", "candidate"):
            directory = output / motion / arm
            directory.mkdir(parents=True)
            with overlay(ROOT, True, first_frames=True, shipping_revision=revision if arm == "release" else None) as project:
                path = project / "scripts/menu_run_transition.gd"
                marker = '\tif _hitch_trace_enabled: transition.hitch_wait = "presentation_readiness"'
                patch(path, marker, '''\tPipelinePrewarm.stop(transition)
	var parity_started_frame: int = Engine.get_process_frames()
''' + marker)
                marker = '\ttransition._set_phase(&"revealing")'
                patch(path, marker, '''\tvar parity_reveal_frame: int = Engine.get_process_frames()
''' + marker)
                marker = '\ttransition._set_phase(&"complete")'
                patch(path, marker, '''\tprint("PERF174B FRAME PARITY: entry=%s ready_frames=%d handoff_frames=%d" % [
		"continue" if transition._new_run_depth < 0 else "new",
		parity_reveal_frame - parity_started_frame, Engine.get_process_frames() - parity_started_frame])
''' + marker)
                source = path.read_text()
                begin = source.index('\twhile true:', source.index('var parity_started_frame:'))
                end = source.index('transition._record_performance_phase("presentation_ready_wait"', begin)
                loop = re.sub(r'if not transition.destination.has_method\("initial_presentation_is_ready"\)[^:]+:', 'if true:',
                              source[begin:end], count=1)
                assert loop != source[begin:end]
                path.write_text(source[:begin] + loop + source[end:])
                command = [sys.executable, str(TOOLS / "godot_task_runner.py"), "--task-id", task_id,
                           "--project", str(project), "--stream", "--", "godot", "--headless", "--fixed-fps", "60",
                           "--path", str(project), "--script", "res://tools/perf173/probe.gd", "--",
                           "--capture-dry-run", "--first-session-frames", f"--output={directory}"]
                if motion == "reduced":
                    command.append("--reduced-motion")
                env = dict(os.environ, LABYRINTH_CEL_LOOK="all", LABYRINTH_GROUND_FX="pixel")
                with (directory / "runner.log").open("w") as log:
                    subprocess.run(command, env=env, stdout=log, stderr=subprocess.STDOUT, check=True)
            rows = re.findall(r"PERF174B FRAME PARITY: entry=(\w+) ready_frames=(\d+) handoff_frames=(\d+)",
                              (directory / "runner.log").read_text())
            receipts[arm, motion] = {entry: (int(ready), int(handoff)) for entry, ready, handoff in rows}
        assert receipts["candidate", motion] == receipts["release", motion], receipts
        assert receipts["release", motion].keys() == {"new", "continue"}, receipts
        for entry, (ready, handoff) in receipts["release", motion].items():
            print(f"PERF174B FRAME PARITY: PASS motion={motion} entry={entry} ready_frames={ready} handoff_frames={handoff}",
                  flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--case", choices=CASES)
    parser.add_argument("--task-id", default="perf-174b")
    args = parser.parse_args()
    for case in (args.case,) if args.case else CASES:
        output = args.output.resolve() / case
        if case == "frame-parity":
            frame_parity(output, args.task_id)
        elif case == "slow-at-deadline":
            for index in range(1, SLOW_RUNS + 1):
                print(f"PERF174B DEADLINE RUN: {index}/{SLOW_RUNS}", flush=True)
                run(case, output / str(index), args.task_id)
        else:
            run(case, output, args.task_id)
