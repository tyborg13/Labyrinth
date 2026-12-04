#!/usr/bin/env python3
"""Compare cold bonfire publication across the seven isolated entry paths."""

import argparse
from bisect import bisect_right
from collections import Counter
import json
import os
from pathlib import Path
import re
import shutil
from statistics import median
import subprocess
import sys

sys.dont_write_bytecode = True
from run import BASE_REVISION, BONFIRE, ROOT, edited_link, perf175, replace_once

CASES = ("automatic", "map-open", "map-travel", "door-cold", "mystery", "resume", "title")
LEDGER = 'preload("res://tools/perf176/publication_ledger.gd").Span'
PREFIX = "PERF176 PUBLICATION "
DECODE_EVENTS = ("loader_decode", "board_decode", "occlusion_decode", "fallback_decode")
FIRST_PUBLICATION_ALLOWANCE_US = 100
RESUME_PAIR_ALLOWANCE_US = 1000
RESUME_PAIRS = 7
RESUME_FULL_PAIR_ALLOWANCE = 0.015
BOARD_PAIRS = 7
BOARD_CASES = ("during-preparation", "preparation-10", "preparation-25", "after-preparation",
               "resume-first", "resume-restoring", "after-eviction", "retained-eviction")
LIFECYCLE_CASES = (*BOARD_CASES, "focus", "invalidated", "suspend", "adoption", "replacement",
                   "pending-adoption", "pending-replacement", "pending-board", "thread-error",
                   "variant-arrives", "fallback-rebuilt", "expired-request", "prepared-stat")
GATE = 'preload("res://tools/perf176/lifecycle_gate.gd")'


def instrument_loader(source, release, lifecycle):
    worker = '\tvar path: String = result.paths[index]\n'
    if release:
        # A worker-private destructor samples the completed slot even on the
        # variant branch's early return.
        header = 'static func _decode_owned_source_image(index: int, result: SourceImageResult) -> void:\n'
        point = header + '\tif result.cancellation.is_cancelled(): return\n' + worker
        source = replace_once(source, point, point + f'''\tvar _bonfire_worker: RefCounted
\tif path == "{BONFIRE}":
\t\t_bonfire_worker = {LEDGER}.new("loader_decode", func() -> bool: return result.images[index] != null)
''')
        if lifecycle:
            source = replace_once(source, point, point + f"\tif path == \"{BONFIRE}\": {GATE}.begin_decode()\n")
        point = "\tfunc join() -> void:\n"
        source = replace_once(source, point, point + f'''		var _bonfire_join: RefCounted
		if (group_id >= 0 or task_id >= 0) and result != null and result.paths.has("{BONFIRE}"):
			_bonfire_join = {LEDGER}.new("join_release_pool")
''')
        upload = '\t\t\t\t_texture_cache[path] = _tag_texture_source(ImageTexture.create_from_image(image), path)'
        source = replace_once(source, upload, f'''\t\t\t\tvar _bonfire_publish: RefCounted
\t\t\t\tif path == "{BONFIRE}": _bonfire_publish = {LEDGER}.new("publish")
{upload}
\t\t\t\t_bonfire_publish = null''')
        head, _, remainder = source.partition("static func load_texture(path: String) -> Texture2D:")
        body, _, tail = remainder.partition("\nstatic func load_texture_source_first")
        point = "\tif prepared != null: return prepared\n"
        body = replace_once(body, point, point + f'''\tvar _bonfire_direct: RefCounted
\tif path == "{BONFIRE}": _bonfire_direct = {LEDGER}.new("board_load")
''')
        return head + "static func load_texture(path: String) -> Texture2D:" + body + "\nstatic func load_texture_source_first" + tail
    board = 'static func load_bonfire_texture(root: Node) -> Texture2D:\n'
    source = replace_once(source, board, board + f'\tvar _bonfire_board := {LEDGER}.new("board_load")\n')
    point = 'static func _publish_bonfire_texture(image: Image, payload: BonfirePayload) -> Texture2D:\n'
    witness = f"\t{GATE}.remember_upload(image)\n" if lifecycle else ""
    source = replace_once(source, point, point + witness + f'\tvar _bonfire_publish := {LEDGER}.new("publish")\n')
    if lifecycle:
        point = "static func _bonfire_fallback(variant: String, token: BonfireJobs.SourceRevision) -> Texture2D:\n"
        if point in source:
            source = replace_once(source, point, point + f'\tvar _fallback := {LEDGER}.new("fallback_decode")\n')
        else:
            point = 'static func _publish_bonfire_result(image: Image, payload: BonfirePayload, board: bool) -> Texture2D:\n'
            source = replace_once(source, point, point + f'''	var _fallback: RefCounted
	if board and image == null: _fallback = {LEDGER}.new("fallback_decode")
''')
    point = 'static func subscribe_bonfire_texture(root: Node, alive: Callable, existing_only: bool = false, checkpoint: bool = false) -> int:\n'
    return replace_once(source, point, point + f'\tvar _bonfire_schedule := {LEDGER}.new("schedule")\n')


def instrument_jobs(source, lifecycle, count_sheets=False, prepared_stat=False):
    hooks = {
        "func _wait_for_matching_decode() -> void:": ("join_decode", "\t\t"),
        "func abandon() -> void:": ("abandoned", "\t\t"),
    }
    for hook, (kind, indent) in hooks.items():
        point = indent[:-1] + hook + "\n"
        source = replace_once(source, point, point + f'{indent}var _proof := {LEDGER}.new("{kind}")\n')
    point = "\t\tif thread.is_started(): thread.wait_to_finish()"
    source = replace_once(source, point, f'''		if thread.is_started():
			var _proof := {LEDGER}.new("join_shutdown")
			thread.wait_to_finish()''')
    legacy = "decode.call(entry.variant, entry.token)" not in source
    worker = "decode.call(entry.variant)" if legacy else "decode.call(entry.variant, entry.token)"
    if "decode_source.call(variant, fresh)" in source:
        board = "decode_source.call(variant, fresh)"
    else:
        board = "decode_source.call(variant)" if legacy else "decode_source.call(variant, entry.token)"
    for point, kind in ((f"var value: Dictionary = {worker}", "loader_decode"),
                        (f"input = {board}", "board_decode")):
        indent = "\t\t" if kind == "board_decode" else "\t"
        begin = f'{indent}var _decode := {LEDGER}.new("{kind}")\n'
        if lifecycle and kind == "loader_decode":
            begin = f"{indent}{GATE}.begin_decode()\n" + begin
        source = replace_once(source, indent + point, begin + indent + point + f"\n{indent}_decode = null")
    point = "func _attach_completed_packs() -> void:\n"
    source = replace_once(source, point, point + f'''	var _attachment: RefCounted
	if not packing.is_empty(): _attachment = {LEDGER}.new("attach_and_release")
''')
    if lifecycle:
        point = "static func _pack(entry: Entry, value: Dictionary) -> void:\n"
        source = replace_once(source, point, point + f"\t{GATE}.begin_pack()\n")
        point = "\tentry.finish_pack(record)"
        source = replace_once(source, point, point + f"\n\t{GATE}.finish_pack()")
        if not legacy:
            point = next(line for line in source.splitlines() if line.startswith("static func _restore(")) + "\n"
            guard = "\tif not entry.claim_decode(): return\n"
            source = replace_once(source, point + guard, point + f"\t{GATE}.before_restore()\n"
                                  + guard + f"\t{GATE}.restoring()\n")
    if "resolve_revision(entry.variant)" in source:
        head, separator, tail = source.partition("func _advance_preparation() -> void:\n")
        tail = span_line(tail, "entry.release_pixels()", "\t", "prepared_release")
        source = head + separator + tail
    if prepared_stat:
        point = "\tstatic func read(path: String) -> SourceRevision:\n"
        source = replace_once(source, point, point + f"\t\t{GATE}.revision_snapshots += 1\n")
    if count_sheets:
        point = f"\tvar value: Dictionary = {worker}\n\t_decode = null"
        source = replace_once(source, point, point + f'\n\t{GATE}.record_sheet(-entry.get_instance_id(), value.get("image"))')
        point = "\tvalue.clear()"
        source = replace_once(source, point, point + f"\n\t{GATE}.record_sheet(-entry.get_instance_id(), null)")
        for name in ("abandon", "finish_decode", "finish_pack", "release_pixels", "retain_blocks_only", "finish_restore"):
            start = source.index(f"\tfunc {name}(")
            end = source.find("\n\n", start)
            body = source[start:end]
            unlock = "\t\tlock.unlock()"
            body = replace_once(body, unlock, f"\t\t{GATE}.record_sheet(get_instance_id(), image)\n{unlock}")
            source = source[:start] + body + source[end:]
    return source


def span_line(source, line, indent, label):
    point = indent + line
    return replace_once(source, point, f'{indent}var _{label} := {LEDGER}.new("{label}")\n'
                        f'{point}\n{indent}_{label} = null')


def instrument_profile(scratch, release):
    # Profile the boundaries in a separate process from the timing gate.
    # ResourceLoader's native release import is one opaque board_load span.
    imported = scratch / "scripts/room_import_image.gd"
    def import_spans(source):
        head, separator, tail = source.partition("static func decode_file(")
        if release:
            body = head
        else:
            body = tail
        body = span_line(body, "var bytes: PackedByteArray = file.get_buffer(length)", "\t", "file_read")
        body = span_line(body, "var error: Error = image.load_png_from_buffer(bytes) if encoding == PNG else image.load_webp_from_buffer(bytes)",
                         "\t", "native_decode")
        return body + separator + tail if release else head + separator + body
    edited_link(imported, import_spans)
    if release:
        def release_spans(source):
            source = span_line(source, "var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)", "\t", "file_read")
            return span_line(source, "error = image.load_png_from_buffer(bytes)", "\t\t\t", "native_decode")
        edited_link(scratch / "scripts/asset_loader.gd", release_spans)
        return
    def payload_spans(source):
        source = span_line(source, "var bytes: PackedByteArray = FileAccess.get_file_as_bytes(file_path)", "\t\t", "file_read")
        point = "\t\tif image.load_png_from_buffer(bytes) != OK: return {}"
        return replace_once(source, point, f'\t\tvar _native := {LEDGER}.new("native_decode")\n{point}\n\t\t_native = null')
    edited_link(scratch / "scripts/bonfire_texture_payload.gd", payload_spans)
    def handoff_spans(source):
        if "\tentry.set_encoded(" in source:
            source = span_line(source, 'entry.set_encoded(value.get("file", ""), value.get("encoded"))', "\t", "set_encoded")
        point = next(line for line in source.splitlines() if line.startswith("\tfunc finish_decode("))
        source = replace_once(source, point + "\n", point + f'\n\t\tvar _finish := {LEDGER}.new("finish_decode")\n')
        source = replace_once(source, "\tvar input: Dictionary\n", f'\tvar _wake: RefCounted\n\tvar input: Dictionary\n')
        source = replace_once(source, "\t\tinput = entry.board_input()\n",
                              f'\t\tinput = entry.board_input()\n\t\t_wake = {LEDGER}.new("wake_to_publish")\n')
        point = next(line for line in source.splitlines() if line.startswith("\tvar texture: Texture2D = publish.call(image, record, true"))
        return replace_once(source, point + "\n", point + "\n\t_wake = null\n")
    edited_link(scratch / "scripts/bonfire_texture_jobs.gd", handoff_spans)


def instrument_alpha(source, release):
    if release:
        point = "\t\tpixels = decode(path_for(texture), imported_for(texture))"
        return replace_once(source, point, f'''\t\tvar _bonfire_occlusion: RefCounted
\t\tif path_for(texture) == "{BONFIRE}": _bonfire_occlusion = {LEDGER}.new("occlusion_decode")
{point}
\t\t_bonfire_occlusion = null''')
    source = instrument_alpha(source, True)
    point = '\t\t\timage = source.crop(Rect2i(atlas.region))'
    return replace_once(source, point, f'''\t\t\tvar _bonfire_crop := {LEDGER}.new("crop")
{point}''')


def make_room_fixture(scratch, flag):
    # Shadow only the test import and its payload. All approved files are
    # reached through unchanged symlinks.
    directory = scratch
    for component in ("assets", "art", "tiles"):
        directory /= component
        if directory.is_symlink():
            actual = directory.resolve()
            directory.unlink()
            directory.mkdir()
            for item in actual.iterdir():
                (directory / item.name).symlink_to(item, target_is_directory=item.is_dir())
    sidecar = directory / "campfire_bonfire_idle.png.import"
    config = sidecar.read_text()
    original = re.search(r'^path="res://([^"]+)"', config, re.MULTILINE)[1]
    target = scratch / "perf176-streamed.ctex"
    shutil.copyfile(scratch / original, target)
    with target.open("r+b") as artifact:
        artifact.seek(16)
        bits = int.from_bytes(artifact.read(4), "little")
        artifact.seek(16)
        artifact.write((bits | flag).to_bytes(4, "little"))
    sidecar.unlink()
    sidecar.write_text(config.replace(original, target.name))


def stage_cel_arrival(scratch):
    directory = scratch
    for component in ("cel_look_variants", "assets", "art", "tiles"):
        directory /= component
        if directory.is_symlink():
            actual = directory.resolve()
            directory.unlink()
            directory.mkdir()
            for item in actual.iterdir():
                (directory / item.name).symlink_to(item, target_is_directory=item.is_dir())
    variant = directory / "campfire_bonfire_idle.png.celpng"
    shutil.copyfile(variant, scratch / "perf176-arriving.celpng")
    variant.unlink()


def stage_fallback_rebuild(scratch):
    stream_flag = 1 << 22
    make_room_fixture(scratch, stream_flag)
    sidecar = scratch / "assets/art/tiles/campfire_bonfire.png.import"
    original = re.search(r'^path="res://([^"]+)"', sidecar.read_text(), re.MULTILINE)[1]
    target = scratch / "perf176-rebuilt.ctex"
    shutil.copyfile(scratch / original, target)
    with target.open("r+b") as artifact:
        artifact.seek(16)
        flags = int.from_bytes(artifact.read(4), "little")
        artifact.seek(16)
        artifact.write((flags | stream_flag).to_bytes(4, "little"))


def probe(project, output, path, cel, release=False, round0=False, profile=False, round1=False):
    output.mkdir(parents=True, exist_ok=False)
    env = dict(os.environ, LABYRINTH_CEL_LOOK=cel, LABYRINTH_DISABLE_STEAM="1",
               LABYRINTH_GROUND_FX="pixel", PERF176_PUBLICATION_CASE=path, PYTHONDONTWRITEBYTECODE="1",
               PERF176_LIFECYCLE_RELEASE=str(int(release)))
    with perf175.overlay(project, False) as scratch:
        if path == "variant-arrives":
            stage_cel_arrival(scratch)
        if path == "fallback-rebuilt":
            stage_fallback_rebuild(scratch)
        # Replace the perf-175 timing manager with the real one. This witness
        # measures only bonfire work across the complete production route.
        manager = scratch / "scripts" / perf175.MANAGER
        if not manager.is_symlink():
            manager.unlink()
            manager.symlink_to(project / "scripts" / perf175.MANAGER)
        if not (scratch / "tools/perf176").exists():
            (scratch / "tools/perf176").symlink_to(ROOT / "tools/perf176", target_is_directory=True)
        if round0 or round1:
            revision = "d6e6a8115" if round1 else "5c41ff377"
            for filename in ("asset_loader.gd", "bonfire_texture_jobs.gd"):
                target = scratch / "scripts" / filename
                edited_link(target, lambda _, name=filename: subprocess.check_output(
                    ["git", "show", f"{revision}:scripts/{name}"], cwd=ROOT, text=True))
        if path == "streamed":
            make_room_fixture(scratch, 1 << 22)
            script = "tools/perf176/region_check.gd"
            args = ["--", "--streamed"]
        else:
            lifecycle = path in LIFECYCLE_CASES
            script = "tools/perf176/lifecycle_probe.gd" if lifecycle else "tools/perf176/publication_probe.gd"
            args = []
            edited_link(scratch / "scripts/asset_loader.gd", lambda s: instrument_loader(s, release, lifecycle))
            if not release:
                edited_link(scratch / "scripts/bonfire_texture_jobs.gd", lambda s: instrument_jobs(
                    s, lifecycle, lifecycle and path not in BOARD_CASES, path == "prepared-stat"))
            if profile:
                instrument_profile(scratch, release)
            edited_link(scratch / "scripts/board_occlusion_alpha.gd", lambda s: instrument_alpha(s, release))
            if path in ("map-open", "map-travel", "mystery", "door-cold"):
                point = "func _maybe_present_section_map(crossfade: bool = true) -> void:\n"
                edited_link(scratch / "scripts/run_scene.gd", lambda s: replace_once(s, point, point + "\treturn\n"))
            if path == "map-travel":
                point = "func _prepare_presentation(scene: Node, kind: String, destination: Dictionary, textures: Dictionary, frame: Callable, alive: Callable) -> void:\n"
                guard = '\tif kind == "campfire" and scene._large_map_view.activation_coord == Graph.INVALID: return\n'
                edited_link(scratch / "scripts/nonfight_room_preparation.gd", lambda s: replace_once(s, point, point + guard))
        command = [sys.executable, str(ROOT / "tools/godot_task_runner.py"), "--project", str(scratch),
                   "--task-id", "perf-176b", "--stream", "--", "godot", "--headless", "--path",
                   str(scratch), "--script", script, *args]
        with (output / "runner.log").open("w") as log:
            result = subprocess.run(command, cwd=scratch, env=env, stdout=log, stderr=subprocess.STDOUT)
        if bool(result.returncode) != round1:
            raise RuntimeError(f"{path} cel={cel} exit={result.returncode}; see {log.name}")
    lines = log_path(output).read_text().splitlines()
    events = [json.loads(line.removeprefix(PREFIX)) for line in lines if line.startswith(PREFIX + "{")]
    if path == "streamed":
        print(next(line for line in lines if line.startswith("PERF176 STREAMED IMPORT PASS")), flush=True)
        return None
    if path in LIFECYCLE_CASES:
        receipt = "PERF176 LIFECYCLE FAIL " if round1 else "PERF176 LIFECYCLE PASS "
        if round1 and not any(line.startswith(("PERF176 R1 FAIL ", "PERF176 R2 FAIL ")) for line in lines):
            raise ValueError(f"No reproduced round-one regression in {output}")
        finished = next(line for line in lines if line.startswith(receipt))
        result = json.loads(finished.removeprefix(receipt))
        result.update(event_counts([e for e in events if e["kind"] != "join_shutdown"], release))
        if path == "fallback-rebuilt":
            # Each CPU attempt declines the stream flag before allocating an
            # image. The two ResourceLoader calls decode and upload natively.
            native_loads = sum(event["kind"] == "fallback_decode" for event in events)
            result.update({"cpu_declines": sum(event["kind"] == "board_decode" for event in events),
                           "whole_sheet_decodes": native_loads, "main_thread_decodes": native_loads,
                           "uploads": native_loads, "retried_loader_decodes": 0})
        if profile:
            phases = ("file_read", "native_decode", "loader_decode", "board_load",
                      "set_encoded", "finish_decode", "join_decode", "wake_to_publish")
            result["phases"] = [event for event in events if event["kind"] in phases]
        return result
    if not any(line.startswith("PERF176 PUBLICATION ROUTE PASS") for line in lines):
        raise ValueError(f"No complete publication receipt for {output}")
    # Shutdown receipts remain in the log but are outside the visit.
    end = next(i for i, event in enumerate(events) if event["kind"] == "frames")
    frames = events[end]["frames"]
    boundaries = [frame["start_us"] for frame in frames]
    for event in events[:end]:
        event["frame"] = max(0, bisect_right(boundaries, event["start_us"]) - 1)
    return metrics(events[:end], frames, path, release)


def log_path(output):
    return output / "runner.log"


def event_counts(events, release):
    decodes = [e for e in events if e["kind"] in DECODE_EVENTS or (release and e["kind"] == "board_load")]
    return {
        "whole_sheet_decodes": len(decodes),
        "main_thread_decodes": sum(e["main"] for e in decodes),
        "uploads": sum(e["kind"] == "publish" for e in events),
        "abandoned_jobs": sum(e["kind"] == "abandoned" for e in events),
        "retried_loader_decodes": max(0, sum(e["kind"] != "occlusion_decode" for e in decodes) - 1),
        "main_thread_joins": [e for e in events if e["main"] and e["kind"].startswith("join_")],
    }


def metrics(events, frames, path, release):
    main = Counter()
    board_load = next((e for e in events if e["kind"] == "board_load"), None)
    publish = board_load if path == "resume" else next(e for e in events if e["kind"] == "publish")
    for event in events:
        kind = event["kind"]
        if event["main"] and (kind in ("board_load", "crop", "occlusion_decode", "schedule", "attach_and_release", "prepared_release") or
                              (kind == "publish" and not (path == "resume" and not release))):
            main[event["frame"]] += event["us"]
    peak, peak_us = max(main.items(), key=lambda item: item[1])
    frame_times = {row["frame"]: row["us"] for row in frames}
    if len(frame_times) != len(frames):
        raise ValueError("Duplicate publication frame ID")
    return {**event_counts(events, release), "publication_frame": publish["frame"], "publication_main_us": publish["us"],
            "publication_full_frame_us": frame_times[publish["frame"]], "frame_zero_full_us": frame_times[0],
            "frame_zero_process_us": frames[0]["process_us"],
            "visit_peak_full_frame_us": max(frame_times.values()),
            "peak_main_frame": peak, "peak_main_us": peak_us, "total_main_us": sum(main.values())}


def write_table(output, rows, gates):
    text = [
        "# Bonfire publication vs. release", "",
        "Values are release → candidate. Durations are milliseconds. Full frames include unrelated work.",
        "",
        "| Route | Cel | Pair | Publication @ frame | Full publication frame | Frame-zero process | Peak bonfire work @ frame | Sheet decodes | Candidate joins |",
        "|---|---|---:|---:|---:|---:|---:|---:|---:|",
    ]
    for path, cel, pair, before, after in rows:
        publish = " → ".join(f"{arm['publication_main_us'] / 1000:.3f} @ {arm['publication_frame']}" for arm in (before, after))
        full = " → ".join(f"{arm['publication_full_frame_us'] / 1000:.3f}" for arm in (before, after))
        process = " → ".join(f"{arm['frame_zero_process_us'] / 1000:.3f}" for arm in (before, after))
        peak = " → ".join(f"{arm['peak_main_us'] / 1000:.3f} @ {arm['peak_main_frame']}" for arm in (before, after))
        joins = ", ".join(f"{event['us'] / 1000:.3f}" for event in after["main_thread_joins"]) or "0"
        text.append(f"| {path} | {cel} | {pair} | {publish} | {full} | {process} | {peak} | "
                    f"{before['whole_sheet_decodes']} → {after['whole_sheet_decodes']} | {joins} |")
    text.append("")
    for name, issues in gates:
        text.append(f"- {name} {'FAIL' if issues else 'PASS'}")
        text.extend(f"  - {issue}" for issue in issues)
    (output / "publication-table.md").write_text("\n".join(text) + "\n")


def board_series(base, folder, path, cel, round0, label):
    times = {"release": [], "candidate": []}
    issues = []
    for pair in range(1, BOARD_PAIRS + 1):
        arms = [("release", base, True), ("candidate", ROOT, False)]
        if pair % 2 == 0:
            arms.reverse()
        results = {arm: probe(project, folder / f"pair-{pair}" / arm, path, cel, release, round0 and not release)
                   for arm, project, release in arms}
        after = results["candidate"]
        for arm, result in results.items():
            times[arm].append(result["board_us"])
        print(json.dumps({"path": path, "cel": cel, "series": label, "pair": pair, **results}), flush=True)
        may_join = path in ("during-preparation", "preparation-10", "preparation-25", "resume-restoring")
        if any(not may_join or join["kind"] != "join_decode" for join in after["main_thread_joins"]):
            issues.append(f"{cel}/{path}/{label}/{pair} unexpected joins={after['main_thread_joins']}")
    before, after = times["release"], times["candidate"]
    medians = median(before), median(after)
    spread = max(before) - min(before)
    excesses = [(i, b - a - RESUME_PAIR_ALLOWANCE_US)
                for i, (a, b) in enumerate(zip(before, after), 1) if b - a > RESUME_PAIR_ALLOWANCE_US]
    result = (f"PERF176 K2 cel={cel} case={path} series={label} release_us={before} candidate_us={after} "
              f"medians_us={medians[0]}->{medians[1]} release_spread_us={spread} excess_us={excesses}")
    (folder / "comparison.log").write_text(result + "\n")
    print(result, flush=True)
    return issues, excesses, spread, medians


def board_comparison(base, folder, path, cel, round0):
    issues, excesses, spread, medians = board_series(base, folder, path, cel, round0, "initial")
    label = "initial"
    if not issues and len(excesses) == 1 and spread > excesses[0][1]:
        print(f"PERF176 K2 NOISE RERUN cel={cel} case={path} pair={excesses[0][0]} "
              f"excess_us={excesses[0][1]} spread_us={spread}", flush=True)
        label = "confirmation"
        issues, excesses, _, medians = board_series(base, folder / label, path, cel, round0, label)
    if medians[1] > medians[0]:
        issues.append(f"{cel}/{path}/{label} medians {medians[0]} -> {medians[1]} us")
    return issues + [f"{cel}/{path}/{label}/pair-{pair} +{excess} us over allowance" for pair, excess in excesses]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--base", type=Path, default=ROOT.parent / "release")
    parser.add_argument("--cel", choices=("off", "all"), action="append")
    parser.add_argument("--case", choices=(*CASES, "streamed", *LIFECYCLE_CASES), action="append")
    parser.add_argument("--profile-b1", action="store_true", help="instrument cold decode phases outside the timing gate")
    parser.add_argument("--round1", action="store_true", help="reproduce the stale-source failures on d6e6a8115")
    parser.add_argument("--round0", action="store_true", help="use 5c41ff377 for the candidate runtime")
    args = parser.parse_args()
    first, resume, peak, counts, lifecycle = [], [], [], [], []
    rows = []
    cases = args.case or CASES
    if any(path in CASES or path in BOARD_CASES for path in cases):
        revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=args.base, text=True).strip()
        if revision != BASE_REVISION:
            parser.error(f"Release must be {BASE_REVISION}, got {revision}")
    if args.round1:
        for path, cel in (("variant-arrives", "all"), ("fallback-rebuilt", "off")):
            result = probe(ROOT, args.output / path, path, cel, round1=True)
            print(json.dumps({"path": path, "cel": cel, "expected_base_failure": True, **result}), flush=True)
        return False
    if args.profile_b1:
        for cel in args.cel or ("off", "all"):
            for arm in ("release", "round0", "candidate"):
                project = args.base.resolve() if arm == "release" else ROOT
                result = probe(project, args.output / cel / arm, "during-preparation", cel,
                               release=arm == "release", round0=arm == "round0", profile=True)
                print(json.dumps({"cel": cel, "arm": arm, **result}), flush=True)
        return False
    for cel in args.cel or ("off", "all"):
        for path in cases:
            folder = args.output.resolve() / cel / path
            if path == "streamed":
                probe(ROOT, folder, path, cel)
                continue
            if path in BOARD_CASES:
                issues = board_comparison(args.base.resolve(), folder, path, cel, args.round0)
                lifecycle.extend(issues)
                continue
            if path in LIFECYCLE_CASES:
                after = probe(ROOT, folder, path, cel, round0=args.round0)
                print(json.dumps({"path": path, "cel": cel, "candidate": after}), flush=True)
                expected = {"invalidated": (1, 0), "replacement": (2, 1), "pending-replacement": (2, 2),
                            "pending-board": (2, 2), "thread-error": (1, 0), "variant-arrives": (2, 1),
                            "fallback-rebuilt": (2, 2)}.get(path, (1, 1))
                if (after["whole_sheet_decodes"], after["uploads"]) != expected or after["main_thread_joins"]:
                    lifecycle.append(f"{cel}/{path} counts {after}")
                continue
            resume_times = {"release": [], "candidate": []}
            resume_frames = {"release": [], "candidate": []}
            resume_process = {"release": [], "candidate": []}
            for pair in range(1, (RESUME_PAIRS if path == "resume" else 1) + 1):
                arms = [("release", args.base.resolve(), True), ("candidate", ROOT, False)]
                if pair % 2 == 0:
                    arms.reverse()
                results = {arm: probe(project, folder / f"pair-{pair}" / arm, path, cel, release)
                           for arm, project, release in arms}
                before, after = results["release"], results["candidate"]
                rows.append((path, cel, pair, before, after))
                print(json.dumps({"path": path, "cel": cel, "pair": pair, **results}), flush=True)
                label = f"{cel}/{path}/{pair}"
                delta = after["publication_main_us"] - before["publication_main_us"]
                if path == "resume":
                    for arm, result in results.items():
                        resume_times[arm].append(result["publication_main_us"])
                        resume_frames[arm].append(result["frame_zero_full_us"])
                        resume_process[arm].append(result["frame_zero_process_us"])
                    full_delta = after["frame_zero_full_us"] - before["frame_zero_full_us"]
                    process_delta = after["frame_zero_process_us"] - before["frame_zero_process_us"]
                    if (before["publication_frame"] or after["publication_frame"] or
                            max(delta, process_delta) > RESUME_PAIR_ALLOWANCE_US or
                            full_delta > before["frame_zero_full_us"] * RESUME_FULL_PAIR_ALLOWANCE):
                        resume.append(f"{label} publication {delta:+d} us, full frame {full_delta:+d} us, "
                                      f"process {process_delta:+d} us, "
                                      f"frames {before['publication_frame']}/{after['publication_frame']}")
                elif delta > FIRST_PUBLICATION_ALLOWANCE_US or after["main_thread_joins"]:
                    first.append(f"{label} {delta:+d} us, joins={after['main_thread_joins']}")
                if after["peak_main_us"] > before["peak_main_us"]:
                    peak.append(f"{label} {before['peak_main_us']} -> {after['peak_main_us']} us")
                if (after["whole_sheet_decodes"] != 1 or after["uploads"] != 1 or after["abandoned_jobs"] or
                        (path != "resume" and after["main_thread_decodes"] != 0)):
                    counts.append(label)
            if path == "resume":
                before_median, after_median = (median(resume_times[arm]) for arm in ("release", "candidate"))
                before_frame, after_frame = (median(resume_frames[arm]) for arm in ("release", "candidate"))
                before_process, after_process = (median(resume_process[arm]) for arm in ("release", "candidate"))
                print(f"PERF176 RESUME MEDIANS cel={cel} publication_us={before_median}->{after_median} "
                      f"full_frame_us={before_frame}->{after_frame} process_us={before_process}->{after_process}")
                if after_median > before_median or after_frame > before_frame or after_process > before_process:
                    resume.append(f"{cel}/resume medians publication {before_median} -> {after_median} us, "
                                  f"full frame {before_frame} -> {after_frame} us, process {before_process} -> {after_process} us")
    if any(path in CASES for path in cases):
        gates = (("FIRST PUBLICATION", first), ("RESUME FRAME ZERO", resume),
                 ("PEAK BONFIRE", peak), ("VISIT DECODE COUNTS", counts))
        write_table(args.output, rows, gates)
        for label, issues in gates:
            print(f"PERF176 {label} {'FAIL' if issues else 'PASS'} issues={issues}")
    if any(path in LIFECYCLE_CASES for path in cases):
        print(f"PERF176 LIFECYCLE {'FAIL' if lifecycle else 'PASS'} issues={lifecycle}")
    return bool(first or resume or peak or counts or lifecycle)


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError) as error:
        sys.exit(str(error))
