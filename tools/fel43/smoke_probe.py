"""Run the smoke route with its own cohort tags and modeled pre-draw work."""
import argparse
from collections import Counter
import json
import math
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
from cpu_probe import ATTACKS, ALPHA, ROOT, SILHOUETTES, SOURCE, replace_once, wrap

CLOCK = 'const SmokeClock = preload("res://tools/fel43/smoke_clock.gd")'
SCRATCH = Path("/private/tmp/labyrinth_codex/fel43v3-scratch")
SCRIPTS = (ALPHA, SOURCE, SILHOUETTES, ATTACKS)
REVISIONS = {"base": None, "r3": "12d6b2c04", "v2": "a9542871e", "v2r1": "450a9a03c", "v2r2": "145f17352", "v2r3": None}
REVISIONS.update({"r2": "145f17352", "v2r3-pinned": "99da0bce1", "v3": None,
                  "v3-r0": "28768e793", "v3-r1": None, "v3-r1-pinned": "b645a7a3a", "v3-r2": None})
COHORTS = ("combat_animation", "combat_idle", "combat_targeting")
PROCESS = ("silhouettes._process", "attacks._process")
PREDRAW = ("holes.sample", "atlas._sample_live")
TOP_LEVEL = (*PROCESS, *PREDRAW, "silhouettes.submission_changed")


TIMERS = {
    SOURCE: {"sample": "holes.sample", "_sample_live": "atlas._sample_live",
             "_draw_live_inputs": "holes._draw_live_inputs", "raster_stamp": "atlas.raster_stamp",
             "refresh": "holes.refresh", "refresh_if_changed": "holes.live_inputs", "_collect_unused": "holes._collect_unused",
             "_select_mask": "holes._select_mask"},
    SILHOUETTES: {"_process": "silhouettes._process", "_sync_rims": "rim._sync_rims",
                  "_sync_hidden_mask": "silhouettes._sync_hidden_mask", "_fill_sources": "silhouettes._fill_sources",
                  "_collect_sources": "silhouettes._collect_sources", "_front_bodies": "rim._front_bodies",
                  "_rim_bodies": "rim._rim_bodies", "_unit_coverage": "rim._unit_coverage",
                  "_advance_rims": "rim._advance_rims", "_action_stamps": "rim._action_stamps",
                  "_sync_unit_attacks": "attacks._sync_unit_attacks",
                  "_sync_content": "silhouettes._sync_content", "sync_coverage": "silhouettes.sync_coverage",
                  "_refresh_body_poses": "rim._refresh_body_poses", "_refresh_body_rows": "rim._refresh_body_rows",
                  "submission_changed": "silhouettes.submission_changed"},
    ATTACKS: {"_process": "attacks._process", "_update_rows": "attacks._update_rows",
              "sync": "attacks.sync"},
    ALPHA: {"_rasterize": "action._rasterize", "_capture_inputs": "action._capture_inputs",
            "action_source": "action.action_source", "coverage": "rim.coverage",
            "occupancy": "action.occupancy", "_render_batch": "hole_pass._render_batch"},
}

if os.environ.get("LABYRINTH_FEL43_FIRST_PROFILE") == "1":
    TIMERS[ALPHA].update({"_mesh": "action._mesh", "_sprite": "action._sprite", "_skin": "action._skin",
                          "_finish_raster_queue": "action._finish_raster_queue",
                          "_stamp_classified": "action._stamp_classified", "_finish_block": "action._finish_block",
                          "_classify_uv": "action._classify_uv",
                          "_cells_meet": "rim._cells_meet", "mask_for": "rim.mask_for"})



CONSUMERS = """
	func _profile_consumers() -> void:
		var frame: Array
		for rid: RID in _live_draws:
			var state: ViewportState = _live_draws[rid]
			var view: SubViewport = state.view.get_ref()
			var consumers: Array[String]
			if _batch != null:
				for index: int in _batch.job_count:
					var ref: WeakRef = _batch.jobs[index]["view"]
					if ref != null and ref.get_ref() == view: consumers.append("rim_hole_compute")
			var has_display: bool = _draw_displays.has(rid)
			if has_display: consumers.append("dragon_display")
			for raw: RID in _draw_displays:
				if _draw_displays[raw] == rid: consumers.append("dragon_display_submission")
			for node: Node in get_tree().get_nodes_in_group(BodyAtlas.GROUP):
				var atlas := node as BodyAtlas
				if atlas != null and atlas.samples_view(view): consumers.append(str(atlas.name))
			# Normal-frame board sampling is present even when the mask is cached.
			if consumers.is_empty(): consumers.append("ordinary_board_or_unknown_atlas_order")
			var renderer: Node = view.get_parent() if view != null else null
			var clip: String = str(renderer.get("clip")) if renderer != null else ""
			frame.append([str(view.get_path()) if view != null else "", clip, consumers])
		SmokeClock.forced_views.append(frame)
"""

def allocation_counter(value, expression=False):
    kind = value if expression else f'"{value}"'
    return (
        "\t\t\t\tif SmokeClock.enabled:\n"
        f'\t\t\t\t\tSmokeClock.count("count.r8." + {kind} + "." + '
        '("phase" if key.size() > source.key.size() else "live" if source.live else "static"))\n'
    )


def instrument(code, path):
    position = code.index("\n", code.index("extends "))
    code = code[:position] + "\n\n" + CLOCK + code[position:]
    if path == SOURCE and "class HoleMasks" in code:
        code = replace_once(code, "\t\t_gpu = _safe_thread and has_rd\n",
                            "\t\t_gpu = _safe_thread and has_rd\n"
                            "\t\tif SmokeClock.factory.is_valid():\n"
                            "\t\t\t_pass = SmokeClock.factory.call()\n"
                            "\t\t\t_gpu = true\n")
        code = replace_once(code, "\t\tRenderingServer.force_draw(false, 0.0)\n", """		if SmokeClock.census: _profile_consumers()
		var forced_started: int = SmokeClock.start()
		if SmokeClock.factory.is_valid():
			for rid: RID in _live_draws:
				RenderingServer.viewport_set_update_mode(rid, RenderingServer.VIEWPORT_UPDATE_DISABLED)
		else:
			RenderingServer.force_draw(false, 0.0)
		SmokeClock.end("holes.force_draw", forced_started)
		if forced_started != 0: SmokeClock.count("count.forced")
""")
        new_mask = "\t\t\t\tmask.texture = Texture2DRD.new()\n"
        if new_mask in code:
            code = replace_once(code, new_mask, new_mask + allocation_counter("new"))
        elif "mask.texture = _take_r8(region.size)" in code:
            marker = "\t\t\tmask.texture = _take_r8(region.size)\n"
            code = replace_once(code, marker,
                "\t\t\tvar pooled: bool = _spare_r8.has(region.size)\n" + marker +
                '\t\t\tSmokeClock.count("count.r8." + ("reuse" if pooled else "new"))\n')
        elif "_take_r8(" in code:
            marker = "\t\t\t\tmask.texture = _take_r8((source.key[1] as Rect2i).size)\n"
            code = replace_once(code, marker, """				var pooled: bool = _spare_r8.has((source.key[1] as Rect2i).size)
""" + marker + allocation_counter('("reuse" if pooled else "new")', expression=True))
        code = replace_once(code, "\tfunc _live_target_size(view: SubViewport) -> Vector2i:",
                            CONSUMERS + "\n\tfunc _live_target_size(view: SubViewport) -> Vector2i:")
    if path == SILHOUETTES:
        for label, allocation in (
            ("factors", 'screen["factors"] = ImageTexture.create_from_image(image)'),
            ("fill_rows", 'ink.set_shader_parameter("fill_objects", ImageTexture.create_from_image(data))'),
            ("edge_rows", 'ink.set_shader_parameter("rim_edge_rows", ImageTexture.create_from_image(rows))'),
            ("rim_rows", 'texture = ImageTexture.create_from_image(image)\n\tentry[parameter] = texture'),
        ):
            marker = "\n\t" + allocation
            if marker in code:
                code = replace_once(code, marker, '\n\tif SmokeClock.enabled: SmokeClock.count("count.image.'
                                    + label + '")' + marker)
        for label, update in (
            ("factors_reuse", '\t\tprevious.update(image)\n\t\treturn'),
            ("rim_rows_reuse", '\t\ttexture.update(image)\n\t\treturn\n\ttexture = ImageTexture.create_from_image(image)\n\tentry[parameter] = texture'),
        ):
            if update in code:
                before = '\t\tif SmokeClock.enabled: SmokeClock.count("count.image.' + label + '")\n'
                code = replace_once(code, update, before + update)
    if path == ALPHA and "class PreparationBudget:" in code:
        code = replace_once(code, "\t\tspent += Time.get_ticks_usec() - started\n",
            "\t\tvar elapsed: int = Time.get_ticks_usec() - started\n\t\tspent += elapsed\n")
        code = code.replace("PreparationBudget.finish(started)",
            'SmokeClock.preparation(Time.get_ticks_usec() - started, "actor")\n\t\tPreparationBudget.finish(started)')
        marker = "\t\treads = 1\n"
        if marker in code:
            code = replace_once(code, marker, marker + '\t\tSmokeClock.count("prep.reads")\n')
        elif "class SourceImages" in code:
            join = "\t\t\tfor job: RefCounted in batch.jobs: job.ready = true\n"
            if join in code:
                code = replace_once(code, join, """			for job: RefCounted in batch.jobs:
				job.ready = true
				if job is Decode: SmokeClock.count("count.site.decode.worker")
""")
            else:
                join = "\t\t\t\treserved_bytes -= job.estimate * 2\n"
                if join in code:
                    code = replace_once(code, join, join + '\t\t\t\tSmokeClock.count("count.site.decode.worker")\n')
            for label, marker, indent in (
                ("source.sync", "gpu_reads += 1", "\t\t\t"),
                ("source.async", "async_reads += 1", "\t\t"),
            ):
                line = indent + marker + "\n"
                if line not in code: continue
                code = replace_once(code, line, line + indent + f'SmokeClock.count("{label}")\n'
                    + indent + 'if SmokeClock.enabled:\n' + indent
                    + '\tvar source: String = texture.get_meta("asset_source_path", texture.resource_path)\n' + indent
                    + '\tSmokeClock.count("' + label + '." + texture.get_class() + ":" + source)\n')
        for label, signature, call, result in (
            ("prep.index", "_index_bindings(renderer: Node, warm: WarmOwner, deadline: int = 0) -> bool",
             "renderer, warm, deadline", True),
            ("prep.read", "_prepare_read(deadline: int) -> void", "deadline", False),
            ("prep.item", "_prepare_item(item: CanvasItem, warm: WarmOwner, deadline: int) -> bool",
             "item, warm, deadline", True),
            ("prep.special", "_prepare_special(entry: Dictionary, warm: WarmOwner, deadline: int) -> bool",
             "entry, warm, deadline", True),
            ("prep.drive", "drive(deadline: int) -> void", "deadline", False),
        ):
            if f"func {signature}:" in code:
                code = wrap(code, label, signature, call, nested=True, result=result, provider="SmokeClock")
    if path == ALPHA and "func _rasterize(" in code:
        signature = "\tfunc capture(view: SubViewport, rig: Node2D, sample_scale: float = MASK_SCALE) -> PackedByteArray:\n"
        code = replace_once(code, signature, signature + """		if not SmokeClock.enabled or single_quad or not collect_cells:
			return _unmeasured_capture(view, rig, sample_scale)
		var kind: String = SmokeClock.actor_kind(view)
		SmokeClock.built = false
		var started: int = SmokeClock.start()
		var bits: PackedByteArray = _unmeasured_capture(view, rig, sample_scale)
		var elapsed: int = SmokeClock.now() - started
		SmokeClock.count("action.capture." + kind, elapsed)
		if SmokeClock.built:
			SmokeClock.count("count.build." + kind)
			SmokeClock.count("action.build." + kind, elapsed)
		else:
			SmokeClock.count("count.hit." + kind)
		SmokeClock.masks.append(bits)
		return bits

""" + signature.replace("func capture(", "func _unmeasured_capture("))
        code = replace_once(code, "\tfunc _rasterize(rig: Node2D) -> PackedByteArray:\n",
                            "\tfunc _rasterize(rig: Node2D) -> PackedByteArray:\n\t\tSmokeClock.built = true\n")
        # Time the traversal once, at its root.
        code = code.replace("for child: Node in node.get_children(): _capture_inputs(",
                            "for child: Node in node.get_children(): _profiled_capture_inputs(")
    for name, label in TIMERS[path].items():
        match = re.search(rf"^(\t?)(static )?func ({name}\(.*?\) -> \w+(?:\[\w+\])?):$", code, re.M | re.S)
        if match is None:
            continue
        signature = match[3]
        parameters = signature[signature.index("(") + 1:signature.rindex(")")]
        call = ", ".join(re.findall(r"(?:^|,)\s*(\w+)\s*:", parameters))
        code = wrap(code, label, signature, call, nested=bool(match[1]),
                    result=not signature.endswith(" -> void"), static=bool(match[2]), provider="SmokeClock")
    if path == SOURCE and "\t\tAlpha.PreparationBudget.finish(started)" in code:
        code = code.replace("\t\tAlpha.PreparationBudget.finish(started)",
            '\t\tSmokeClock.preparation(Time.get_ticks_usec() - started, "R8 output")\n\t\tAlpha.PreparationBudget.finish(started)')
    if path == ALPHA and os.environ.get("LABYRINTH_FEL43_FIRST_PROFILE") == "1":
        end = '\t\tvar classified: bool = topology.classified_image == image and topology.classified_uv == uv\n'
        if end in code:
            start = '\t\tfor point: Vector2 in points:\n'
            begin = code.rfind(start, 0, code.index(end))
            if begin >= 0:
                code = code[:begin] + '\t\tvar proof_started: int = SmokeClock.start()\n' + code[begin:]
                code = replace_once(code, end,
                    '\t\tSmokeClock.end("action.projected_bounds", proof_started)\n' + end)
    return instrument_resources(code, path)


def instrument_resources(code, path):
    """Count calls at the GDScript submission sites, including dummy texture calls."""
    lines = code.splitlines(keepends=True)
    result = []
    for line in lines:
        statement = line.lstrip()
        event = None
        if "ImageTexture.create_from_image(" in statement:
            event = "create"
        elif re.match(r"[\w.]+\.update\((image|holes)\)", statement):
            event = "update"
        elif "RenderingServer.texture_2d_" in statement or "_rd.texture_create(" in statement:
            event = "server"
        elif "mask.create_from_images(planes)" in statement:
            event = "array"
        elif "WorkerThreadPool.add_task(" in statement and not statement.startswith("if "):
            event = "dispatch"
        elif "WorkerThreadPool.add_task(" in statement:
            result.append(line[:len(line) - len(statement)] +
                          'if _submit_blocks and SmokeClock.enabled: SmokeClock.count("count.site.dispatch.raster")\n')
        elif ("pixels = decode(" in statement or "pixels = texture.get_image()" in statement
              or "image = SourceImages.decode(" in statement and path != ALPHA):
            event = "source"
        if event:
            indent = line[:len(line) - len(statement)]
            result.append(f'{indent}if SmokeClock.enabled: SmokeClock.count("count.site.{event}.{path.stem}")\n')
        if "var pixels: Image = source_pixels.call(texture)" in statement or (
                "var image: Image = source_pixels.call(texture)" in statement and "texture_source_image" in statement):
            indent = line[:len(line) - len(statement)]
            result.append(f'{indent}if SmokeClock.enabled and not source_pixels.is_valid(): SmokeClock.count("count.site.source.texture")\n')
        result.append(line)
    return "".join(result)


def compare_r3(code, revision):
    """Compare the two painters on the exact same live rig and frame."""
    code = code.replace(CLOCK, CLOCK + '\nconst ReferenceAlpha = preload("res://fel43_r3_alpha.gd")', 1)
    code = replace_once(code, "class ActionRaster extends RefCounted:\n",
                        "class ActionRaster extends RefCounted:\n\tvar _reference := ReferenceAlpha.ActionRaster.new()\n")
    return replace_once(code, "\t\tSmokeClock.masks.append(bits)\n", """		_reference.collect_cells = true
		var compared_started: int = Time.get_ticks_usec()
		var expected: PackedByteArray = _reference.capture(view, rig, sample_scale)
		SmokeClock.comparison_usec += Time.get_ticks_usec() - compared_started
		SmokeClock.count("count.compared")
		if bits != expected:
			SmokeClock.count("count.mismatch")
			push_error("FEL43 action mask differs from pinned revision for " + kind)
		SmokeClock.masks.append(bits)
""")


MODEL = '''
const SmokeClock = preload("res://tools/fel43/smoke_clock.gd")

var samples: Array

func tick(cohorts: Array) -> void:
	if not SmokeClock.enabled: return
	RenderingServer.frame_pre_draw.emit()
	samples.append([cohorts.duplicate(), SmokeClock.totals, SmokeClock.masks, SmokeClock.forced_views])
	SmokeClock.totals = {}
	SmokeClock.masks = []
	SmokeClock.forced_views = []
'''

PASS_MODEL = '''
const Alpha = preload("res://scripts/board_occlusion_alpha.gd")

class PassModel extends Alpha.RimHolePass:
	func _prepare() -> bool:
		return true

	func _source_rd_texture(source: RID) -> RID:
		return source

	func _build_from_texture(_job: Dictionary, _input: RID) -> bool:
		return true

func make_pass() -> PassModel:
	var pass_model := PassModel.new()
	pass_model._scratch_texels = Alpha.RimHolePass.MAX_SIDE * Alpha.RimHolePass.MAX_SIDE
	return pass_model
'''


def mount(project, source, revision=None, compare=False):
    project.mkdir()
    subdirs = {"scripts", "tools", ".godot"}
    for child in source.iterdir():
        if not child.name.startswith(".") and child.name not in subdirs:
            (project / child.name).symlink_to(child)
    for directory in subdirs:
        (project / directory).mkdir()
    for child in (source / "scripts").iterdir():
        target = project / "scripts" / child.name
        if target.relative_to(project) in SCRIPTS:
            code = (subprocess.check_output(["git", "show", f"{revision}:{target.relative_to(project)}"],
                                            cwd=source, text=True) if revision else child.read_text())
            code = instrument(code, target.relative_to(project))
            if target.relative_to(project) == ALPHA and compare:
                code = compare_r3(code, compare)
                ref = subprocess.check_output(["git", "show", f"{compare}:{ALPHA}"], cwd=ROOT, text=True)
                ref = ref.replace('"_board_action_mask_replay"', '"_board_reference_action_mask_replay"')
                (project / "fel43_r3_alpha.gd").write_text(ref)
            target.write_text(code)
        elif revision and child.name in {"combat_board_view.gd", "room_import_image.gd", "cutout_render_gate.gd"}:
            target.write_bytes(subprocess.check_output(["git", "show", f"{revision}:{target.relative_to(project)}"], cwd=source))
        elif child.name == "maquette_cutout_runtime":
            target.mkdir()
            for entry in child.iterdir():
                destination = target / entry.name
                if entry.name == "humanoid_continuations.gd":
                    code = (subprocess.check_output(["git", "show", f"{revision}:{destination.relative_to(project)}"],
                                                     cwd=source, text=True) if revision else entry.read_text())
                    code = code.replace("extends RefCounted\n", "extends RefCounted\n\n" + CLOCK + "\n", 1)
                    destination.write_text(instrument_resources(code, destination))
                elif revision and entry.name == "rig.gd":
                    destination.write_bytes(subprocess.check_output(
                        ["git", "show", f"{revision}:{destination.relative_to(project)}"], cwd=source))
                else:
                    destination.symlink_to(entry)
        else:
            target.symlink_to(child)
    for child in (source / ".godot").iterdir():
        if child.name in {"imported", "global_script_class_cache.cfg", "extension_list.cfg", "uid_cache.bin"}:
            (project / ".godot" / child.name).symlink_to(child)
    for child in (source / "tools").iterdir():
        if child.name not in {"smoke_recording", "fel43"}:
            (project / "tools" / child.name).symlink_to(child)
    (project / "tools/fel43").symlink_to(ROOT / "tools/fel43")
    smoke = project / "tools/smoke_recording"
    shutil.copytree(source / "tools/smoke_recording", smoke, ignore=shutil.ignore_patterns("__pycache__"))
    record = smoke / "record.py"
    record.write_text(record.read_text().replace('TASK_ID = "cap-09"', 'TASK_ID = "fel-43"'))
    route = smoke / "route.gd"
    route.write_text(replace_once(route.read_text(), '\tawait click_named(scene, "PreBattleStartButton")\n', """
	if dry_run and OS.get_environment("LABYRINTH_FEL43_SMOKE_CPU") == "1":
		if not await until(func() -> bool:
			return scene.get("_pre_battle_panel").focus_behavior_recursive != Control.FOCUS_BEHAVIOR_DISABLED,
			"Pre-battle entry completed"): return
	await click_named(scene, "PreBattleStartButton")
""".lstrip("\n")))
    timing = smoke / "timing.gd"
    content = timing.read_text()
    content += MODEL
    if "class HoleMasks" in (project / SOURCE).read_text():
        content += PASS_MODEL
        content = replace_once(content, "\ttree = owner\n", "\ttree = owner\n\tif SmokeClock.enabled: SmokeClock.factory = make_pass\n")
    content = replace_once(content, "\tsampler.call(\"_process\", float(elapsed) / 1_000_000.0)\n",
                           '\ttick(Array(sampler.get("_active_frame_cohorts")))\n'
                           '\tsampler.call("_process", float(elapsed) / 1_000_000.0)\n')
    content = replace_once(content, "\ttree.process_frame.disconnect(_sample)\n", """	tree.process_frame.disconnect(_sample)
	if SmokeClock.enabled:
		SmokeClock.report_preparation(samples.size())
		var receipt := FileAccess.open(output.path_join("cpu.jsonl"), FileAccess.WRITE)
		for frame: Array in samples:
			var bits: Array[String]
			for mask: PackedByteArray in frame[2]: bits.append(Marshalls.raw_to_base64(mask))
			receipt.store_line(JSON.stringify([frame[0], frame[1], bits, frame[3]]))
""")
    timing.write_text(content)


def summarize(path):
    frames = [json.loads(line) for line in (path / "cpu.jsonl").open()]
    results = {}
    for name in COHORTS:
        samples = [timing for cohorts, timing, *_ in frames if name in cohorts]
        n = len(samples)
        if not n: continue
        elapsed = sorted(sum(row.get(label, 0) for label in TOP_LEVEL) for row in samples)
        totals = Counter()
        for row in samples: totals.update(row)
        top = sorted((key for key in totals if not key.startswith(("count.", "action.build."))), key=totals.get, reverse=True)[:8]
        detail = " ".join(f"{key}={totals[key] / n / 1000:.3f}" for key in top)
        mean = sum(elapsed) / n / 1_000
        p95 = elapsed[math.ceil(n * 0.95) - 1] / 1_000
        results[name] = [mean, p95]
        print(f"FEL43 SMOKE_CPU {path.name} {name} frames={n} mean_ms={mean:.3f} "
              f"p95_ms={p95:.3f} {detail}", flush=True)
        allocations = {key: value for key, value in totals.items() if key.startswith(("count.r8.", "count.image.", "count.site."))}
        if allocations:
            details = " ".join(f"{key}={value}" for key, value in sorted(allocations.items()))
            print(f"FEL43 SMOKE_TEXTURES {path.name} {name} {details}", flush=True)
        for actor in ("hero", "enemy", "dragon"):
            builds = totals.get(f"count.build.{actor}", 0)
            hits = totals.get(f"count.hit.{actor}", 0)
            usec = totals.get(f"action.build.{actor}", 0)
            print(f"FEL43 SMOKE_CAPTURE {path.name} {name} {actor} builds={builds} builds_per_frame={builds / n:.4f} "
                  f"ms_per_build={usec / builds / 1000 if builds else 0:.3f} hits={hits}", flush=True)
    prep = [(timing.get("prep.usec", 0), timing.get("prep.reads", 0)) for _, timing, *_ in frames]
    if any(usec or reads for usec, reads in prep):
        max_cpu = max(usec for usec, _ in prep)
        max_reads = max(reads for _, reads in prep)
        over = sum(usec > 1000 or reads > 1 for usec, reads in prep)
        print(f"FEL43 PREP_BUDGET frames={len(prep)} active={sum(usec > 0 for usec, _ in prep)} "
              f"max_usec={max_cpu} max_reads={max_reads} over={over} {'PASS' if not over else 'FAIL'}")
        if over:
            timed = max((timing for _, timing, *_ in frames), key=lambda frame: frame.get("prep.usec", 0))
            stages = " ".join(f"{key}={timed[key]}" for key in sorted(timed) if key.startswith("prep."))
            print(f"FEL43 PREP_BUDGET_WORST {stages}")
    compared = sum(timing.get("count.compared", 0) for _, timing, *_ in frames)
    if compared:
        changed = sum(timing.get("count.mismatch", 0) for _, timing, *_ in frames)
        print(f"FEL43 SMOKE_ACTION_BYTES masks={compared} changed={changed} {'PASS' if changed == 0 else 'FAIL'}")
    for cohort in COHORTS:
        sets = Counter()
        force_count = 0
        for tags, _, _, views in frames:
            if cohort not in tags: continue
            force_count += len(views)
            for draw in views:
                for _, clip, users in draw:
                    sets[(clip not in ("", "rest", "idle", "walk", "death"), "+".join(sorted(set(users))))] += 1
        if force_count:
            for (acting, consumers), n in sorted(sets.items()):
                print(f"FEL43 FORCED_VIEWS {path.name} {cohort} draws={force_count} acting={int(acting)} users={consumers} views={n}")
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("sides", nargs="+", choices=REVISIONS)
    parser.add_argument("--compare", action="store_true", help="Compare each v2 mask to the r3 painter in the same frame")
    parser.add_argument("--census", action="store_true")
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    SCRATCH.mkdir(parents=True, exist_ok=True)
    for side in args.sides:
        with tempfile.TemporaryDirectory(prefix=f"{side}-", dir=SCRATCH) as scratch:
            project = Path(scratch) / "project"
            source = ROOT.with_name("qa-151") if side == "base" else ROOT
            references = {"v3": "99da0bce1", "v3-r1": "28768e793", "v3-r2": "b645a7a3a"}
            reference = references.get(side, "12d6b2c04") if args.compare else None
            mount(project, source, REVISIONS[side], reference if side not in ("base", "r2", "v2r3-pinned", "v3-r0", "v3-r1-pinned") else None)
            path = output / side
            command = [sys.executable, "tools/smoke_recording/record.py", "--dry-run", "--out", str(path)]
            result = subprocess.run(command, cwd=project, env={**os.environ, "LABYRINTH_FEL43_SMOKE_CPU": "1",
                                    "PYTHONDONTWRITEBYTECODE": "1", "LABYRINTH_FEL43_CENSUS": str(int(args.census))})
            if (path / "cpu.jsonl").exists():
                summarize(path)
            result.check_returncode()


if __name__ == "__main__":
    main()
