#!/usr/bin/env python3
"""Validate the census, attribute observed phases, and write its report."""

import argparse
from collections import defaultdict
from functools import lru_cache
import json
from pathlib import Path
from statistics import median

PROJECT = Path(__file__).resolve().parents[2]
LATE_RESPONSE = 2
PHASE_THRESHOLD = 12
STATIC_THRESHOLD = 30
SLOW_FRAME_MS = 1000 / 60
REPEATS = 3
EXPECTED_IDS = (
    "hover-card", "select-click", "select-number", "aim-melee", "confirm-melee",
    "aim-shot", "confirm-shot", "aim-projectile", "confirm-projectile", "aim-area",
    "confirm-area", "confirm-block", "confirm-block-number", "confirm-draw", "confirm-draw-number",
    "play-targetless", "play-targetless-number", "move-1",
    "move-3", "pass-click", "pass-p", "grimoire-open", "grimoire-close-mouse",
    "grimoire-close-keyboard", "character-open", "character-close-mouse",
    "character-close-keyboard", "cancel-right", "cancel-escape",
    *(f"follow-{name}" for name in (
        "hover", "board-hover", "select-click", "select-key", "aim", "cancel", "confirm", "target-confirm", "move",
        "pass-click", "pass-key", "cancelled", "illegal", "latest", "grimoire", "character",
    )),
    "reduced-block",
)
EXPECTED_BOARDS = ("light", "crowded")
NATIVE_BATCHES = ("hand", "aim", "hit", "self-cards", "self-keys", "movement",
                  "pass", "grimoire", "character", "cancel", "follow-preview", "follow-commits",
                  "follow-menus", "reduced")
METRICS = ("first_response", "main_event", "input_free")
RUN = "scripts/run_scene.gd"
PHASE_SOURCES = {
    "lock and retained-hand capture": [(RUN, "await _begin_locked_hand_render_cache()", "_play_player_card")],
    "card lift tween": [(RUN, "var duration: float = CARD_PLAY_SECONDS", "_animate_card_play_fx")],
    "center-card hold": [(RUN, "var hold: float = CARD_PLAY_HOLD_SECONDS", "_animate_card_play_fx")],
    "pile flight tween": [(RUN, "var duration: float = CARD_PILE_SECONDS", "_animate_card_to_pile_fx")],
    "overlapped board lead": [(RUN, "create_timer(CardFollowThrough.LEAD_SECONDS)", "_play_player_card")],
    "ranged windup": [("scripts/protagonist_cutout/ranged_action.gd", "static func prepare(")],
    "projectile travel": [("scripts/shot_fx.gd", "static func release_for("),
                          ("scripts/shot_fx.gd", "static func contact_for(")],
    "attack anticipation / strike": [(RUN, "await _play_timed_animation_frames(attack_frame_count", "_play_player_action_step")],
    "contact and attack follow-through": [(RUN, "if feedback_elapsed_seconds >= 0.0:", "_play_player_action_step")],
    "hit-stop": [("scripts/combat_hit_stop.gd", "static func duration_ms("),
                 ("scripts/combat_hit_stop.gd", "func request(")],
    "Block / health / damage number playback": [(RUN, "func _animate_floating_text_presentation(")],
    "draw tween": [(RUN, "func _start_overlapping_draw_cards_fx("),
                   (RUN, "func _animate_staged_draw_hand_fx(")],
    "movement travel": [(RUN, "func _animate_actor_along_path(")],
    "movement landing hold / ground result": [(RUN, "create_timer(0.06)", "_play_player_action_step")],
    "enemy phase banner tween": [("scripts/turn_banner.gd", "func show_banner(")],
    "Pass commit / simulation draw boundaries": [(RUN, "func _resolve_enemy_round("),
                                                 (RUN, "var first_activation: Dictionary", "_resolve_enemy_round")],
    "enemy playback": [(RUN, "func _animate_enemy_phase_steps(")],
    "enemy round handoff / draw": [(RUN, "await _animate_draw_cards_fx(", "_resolve_enemy_round"),
                                   (RUN, "func _finish_enemy_round_player_handoff(")],
    "hero playback handoff": [(RUN, "func _finish_hero_playback_naturally("),
                              ("scripts/hero_action_playback.gd", "func make_ready(")],
    "Character arrival tween": [(RUN, "func _play_character_menu_arrival(")],
    "other locked frames": [(RUN, "var _animation_lock: bool")],
}


@lru_cache(maxsize=None)
def source_text(path):
    return (PROJECT / path).read_text(encoding="utf-8")


def source_at(path, anchor, function=None):
    contents = source_text(path)
    offset = contents.index(f"func {function}(") if function else 0
    index = contents.index(anchor, offset)
    return {"file": path, "line": contents.count("\n", 0, index) + 1}


def phase_sources():
    return {label: [source_at(*source) for source in sources] for label, sources in PHASE_SOURCES.items()}


def phases(sample, row):
    state = sample["phase"]
    frame = sample["frame"]
    marks = row["milestones"]
    main = marks.get("main_event", float("inf"))
    free = marks.get("input_free", float("inf"))
    action = row["action"]
    locked = sample["gate"]["_animation_lock"]
    active = []
    if state["card_phase"]:
        active.append(state["card_phase"])
    if action in ("hit", "block", "draw", "heal") and frame < marks.get("caption", 0):
        active.append("overlapped board lead")
    if state["hit_stop"]:
        active.append("hit-stop")
    if state["charge"]:
        active.append("ranged windup")
    if action == "hit" and state["effect"]:
        if frame >= main:
            active.append("contact and attack follow-through")
        elif state["ranged_travel"]:
            active.append("projectile travel")
        else:
            active.append("attack anticipation / strike")
    if state["draw_tween"]:
        active.append("draw tween")
    if state["floating"]:
        active.append("Block / health / damage number playback")
    if action == "move" and "first_step_landed" in marks and main <= frame:
        if frame < marks.get("destination_presented", float("inf")):
            active.append("movement travel")
        elif locked:
            active.append("movement landing hold / ground result")
    if action == "pass" and locked:
        if marks.get("enemy_banner_submitted", float("inf")) <= frame < marks.get("enemy_caption", float("inf")):
            active.append("enemy phase banner tween")
        if not state["handoff"] and frame < marks.get("enemy_caption", float("inf")):
            active.append("Pass commit / simulation draw boundaries")
        if state["handoff"]:
            active.append("enemy playback")
        if not state["handoff"] and frame >= marks.get("enemy_caption", float("inf")):
            active.append("enemy round handoff / draw")
    if state["playback_ready"] and frame <= free:
        active.append("hero playback handoff")
    if state["character_tween"]:
        active.append("Character arrival tween")
    if not active and locked:
        if action in {"hit", "block", "draw", "heal"} and frame < marks.get("first_card_proxy", float("inf")):
            active.append("lock and retained-hand capture")
        else:
            active.append("other locked frames")
    return active


def spans(samples, key):
    """Collect change-point intervals as inclusive start / exclusive end."""
    active = {}
    intervals = []
    previous = None
    for sample in samples:
        frame = sample["frame"]
        labels = set(key(sample))
        if previous is not None and frame != previous + 1:
            intervals.extend((name, start, previous + 1) for name, start in active.items())
            active.clear()
        for ended in active.keys() - labels:
            intervals.append((ended, active.pop(ended), frame))
        for started in labels - active.keys():
            active[started] = frame
        previous = frame
    if previous is not None:
        intervals.extend((name, start, previous + 1) for name, start in active.items())
    return sorted(intervals, key=lambda span: (span[1], span[2], span[0]))


def enrich(row, sources, root, native):
    samples = [entry for entry in row.get("samples", []) if entry["frame"] >= 0]
    if not samples:
        return
    if any(frame != entry["frame"] for frame, entry in enumerate(samples)):
        raise ValueError(f"{row['tag']}: nonconsecutive frame offsets")
    marks = row["milestones"]
    for key, predicate in (
        ("first_card_proxy", lambda phase: bool(phase["card_phase"])),
        ("enemy_caption", lambda phase: bool(phase["handoff"]) and row["action"] == "pass"),
    ):
        frame = next((sample["frame"] for sample in samples if predicate(sample["phase"])), None)
        if frame is not None:
            marks[key] = frame
    limit = max((row[key] for key in ("main_event", "input_free") if row[key] is not None), default=samples[-1]["frame"])
    if not row["found"]:
        limit = samples[-1]["frame"]
    phases_in_window = spans([s for s in samples if s["frame"] <= limit], lambda s: phases(s, row))
    row["phases"] = [{"name": label, "start": start, "end_exclusive": end, "sources": sources[label]}
                     for label, start, end in phases_in_window]
    row["monitor_summary"] = {}
    for field in ("process_ms", "physics_ms", "wall_ms", "fps", "draw_calls"):
        values = [sample["monitor"][field] for sample in samples if sample["monitor"][field] is not None]
        if values:
            row["monitor_summary"][field] = {"median": median(values), "min": min(values), "max": max(values)}
    row["wall_intervals_over_budget"] = sum(
        sample["monitor"]["wall_ms"] is not None and sample["monitor"]["wall_ms"] > SLOW_FRAME_MS
        for sample in samples
    )
    row["input_free_gate"] = {
        "scope": "opened overlay" if row["action"] == "open" else "combat",
        "primary": "_animation_lock",
        "combat_constraints": ["player_turn", "modal", "_pending_umbra_commit_locked", "mode"],
        "overlay_constraint": "overlay visible with enabled close control" if row["action"] == "open" else None,
    }
    if native and row.get("capture", {}).get("motion_size"):
        from pixels import analyze_pixels

        row["first_visual_frame"], row["static_spans"], row["pixel_samples"] = analyze_pixels(root, row, limit)
        sound = row["first_sound"]["frame"] if row["first_sound"] else None
        responses = (row["first_visual_frame"], sound, marks.get("direct_cursor_sound"))
        row["first_response"] = min((frame for frame in responses if frame is not None), default=None)
    elapsed = 0.0
    row["wall_ms_from_input_frame"] = {}
    for sample in samples:
        if sample["frame"] > 0:
            elapsed += sample["monitor"]["wall_ms"] or 0.0
        for key in METRICS:
            if row.get(key) == sample["frame"]:
                row["wall_ms_from_input_frame"][key] = round(elapsed, 3)
    row["flags"] = []
    if row["first_response"] is None or row["first_response"] > LATE_RESPONSE:
        row["flags"].append("no first response within 2 frames")
    if native and any(end - start > STATIC_THRESHOLD for start, end in row.get("static_spans", [])):
        row["flags"].append("wait over 30 frames without detected action-correlated pixel motion")
    if native:
        idle_frames = {frame for start, end in row.get("static_spans", []) if end - start > STATIC_THRESHOLD
                       for frame in range(start, end)}
        closed = {entry["frame"] for entry in samples if not entry["gate"]["input_free"]}
        idle_closed = idle_frames & closed
        row["closed_gate_static_spans"] = [[start, end] for _, start, end in spans(
            samples, lambda sample: ["closed"] if sample["frame"] in idle_closed else []
        )]
        if row["closed_gate_static_spans"]:
            row["flags"].append("closed gate during a static pixel span. An input attempted here may be dropped")
    if not row["found"] and row["first_response"] is None and not row["gate_before"]["input_free"]:
        label = "unacknowledged measured input at closed gate"
        if native and any(start == 0 and end > STATIC_THRESHOLD for start, end in row.get("static_spans", [])):
            label += " while the screen appeared idle"
        row["flags"].append(label)


def format_metric(values):
    actual = [value for value in values if value is not None]
    if not actual:
        return "—"
    spread = f"{median(actual):g} [{min(actual):g}–{max(actual):g}]"
    return spread if len(values) == len(actual) else f"{spread} ({len(values) - len(actual)} missing)"


def format_cues(rows):
    labels = sorted({row["first_sound"]["cue"] for row in rows if row.get("first_sound")})
    if not labels:
        return "—"
    return " · ".join(f"`{cue}` at {format_metric([row['first_sound']['frame'] for row in rows if row.get('first_sound') and row['first_sound']['cue'] == cue])}"
                     for cue in labels)


def group_rows(manifest):
    groups = defaultdict(list)
    for row in manifest["rows"]:
        groups[row["board"], row["id"]].append(row)
    if not manifest["filtered"]:
        expected = {(board, case) for board in EXPECTED_BOARDS for case in EXPECTED_IDS}
        if set(groups) != expected:
            raise ValueError(f"census matrix mismatch: missing={sorted(expected - groups.keys())}, extra={sorted(groups.keys() - expected)}")
    for key, rows in groups.items():
        if sorted(row["repeat"] for row in rows) != list(range(1, manifest["repeats"] + 1)):
            raise ValueError(f"{key}: missing or duplicated repeats")
    if not manifest["filtered"] and manifest["repeats"] != REPEATS:
        raise ValueError("full census requires three repeats")
    return groups


def bundle_native(output):
    combined = None
    for board in EXPECTED_BOARDS:
        for batch in NATIVE_BATCHES:
            part = Path("parts") / f"{board}-{batch}"
            partial = json.loads((output / part / "manifest.json").read_text(encoding="utf-8"))
            if not partial["native"] or partial["repeats"] != REPEATS:
                raise ValueError(f"{part}: expected native trials with {REPEATS} repeats")
            if combined is None:
                combined = {key: value for key, value in partial.items() if key != "rows"}
                combined.update(filtered=False, rows=[], movies=[])
            combined["movies"].append({"path": (part / "census.avi").as_posix(),
                                       "validation": (part / "runner.json").as_posix()})
            for row in partial["rows"]:
                if row["board"] != board:
                    raise ValueError(f"{part}: unexpected board {row['board']}")
                if "capture" in row:
                    row["capture"]["directory"] = (part / row["tag"]).as_posix()
                combined["rows"].append(row)
    combined["rows"].sort(key=lambda row: (EXPECTED_BOARDS.index(row["board"]),
                                          EXPECTED_IDS.index(row["id"]), row["repeat"]))
    return combined


def source_links(sources, repo_links):
    links = []
    for source in sources:
        file, line = source["file"], source["line"]
        path = f"../../{file}" if repo_links else (PROJECT / file).as_uri()
        links.append(f"[{file}:{line}]({path}#L{line})")
    return " · ".join(links)


def row_waits(row):
    main, free = (row.get(field) for field in ("main_event", "input_free"))
    if main is None or free is None:
        return []
    return [(label, start, end) for label, start, end in (("input → main", 0, main), ("main → free", main, free))
            if end - start > PHASE_THRESHOLD]


TARGETS = {
    "confirm-melee": 21, "confirm-shot": 29, "confirm-projectile": 34, "confirm-area": 31,
    "confirm-block": 8, "confirm-block-number": 8, "play-targetless": 8, "play-targetless-number": 8,
}
BASELINE_REPORT = Path("/private/tmp/labyrinth_codex/fel79-native/report.md")
FRAME_TOLERANCE = 1


def gap(row, start, end):
    marks = row["milestones"]
    return marks[end] - marks[start] if start in marks and end in marks else None


def validate_pacing(row):
    if not row["found"]:
        return
    marks = row["milestones"]
    checks = {}
    if row["id"] in TARGETS or "follow" in row:
        checks["board lead"] = (marks.get("caption"), 8)
        checks["main event"] = (row["main_event"], TARGETS.get(row["id"], 21))
    if row["action"] == "draw":
        checks["board lead"] = (marks.get("caption"), 8)
        checks["Draw → Block"] = (gap(row, "main_event", "rider_block"), 19)
        checks["Block → Health cost"] = (gap(row, "rider_block", "rider_cost"), 12)
        checks["draw motion end → Block"] = (gap(row, "draw_motion_end", "rider_block"), 0)
    if row["id"] in TARGETS or "follow" in row or row["action"] == "draw":
        checks["lift end"] = (marks.get("lift_end"), 13)
        checks["pile start"] = (marks.get("pile_start"), 16)
        checks["pile end"] = (marks.get("pile_end"), 30)
    if row.get("reduced_motion"):
        checks["lift end → Block"] = (gap(row, "lift_end", "main_event"), 0)
    failures = []
    for name, (actual, expected) in checks.items():
        tolerance = 0 if name in {"Draw → Block", "Block → Health cost", "draw motion end → Block"} else FRAME_TOLERANCE
        if actual is None or abs(actual - expected) > tolerance:
            failures.append(f"{name}: measured {actual}, expected {expected} ±{tolerance}")
    if row["action"] == "draw" and marks.get("draw_block_overlap") != marks.get("rider_block"):
        failures.append("Draw number was not visible when Block started")
    if failures:
        row["found"] = False
        row["error"] = " | ".join(failures)


def pacing_comparison(groups):
    baseline = {}
    if BASELINE_REPORT.is_file():
        for line in BASELINE_REPORT.read_text(encoding="utf-8").splitlines():
            cells = [cell.strip() for cell in line.strip("|").split("|")]
            if len(cells) == 9 and cells[0] in EXPECTED_BOARDS:
                baseline[cells[0], cells[1]] = cells[3], cells[4]
    lines = ["", "## Card play before and after", "",
             f"Before values are from the [fel-79 native census]({BASELINE_REPORT.as_uri()}).",
             "", "| Board | Input | Main before | Main after | Free before | Free after |",
             "| --- | --- | ---: | ---: | ---: | ---: |"]
    for key, rows in groups.items():
        if key[1] not in TARGETS and rows[0]["action"] != "draw":
            continue
        old_main, old_free = baseline.get(key, ("—", "—"))
        main = format_metric([row["main_event"] for row in rows])
        free = format_metric([row["input_free"] for row in rows])
        lines.append(f"| {key[0]} | {key[1]} | {old_main} | {main} | {old_free} | {free} |")
    lines += ["", "## Multi-rider cards", "",
              "The fel-79 native reference has Draw at frame 21 and Block at frame 64 in the light Reprise fixture, a 43-frame gap.", "",
              "| Board | Input | Card | Draw → Block | Block → Health cost | Draw motion end → Block |",
              "| --- | --- | --- | ---: | ---: | ---: |"]
    for (board, case), rows in groups.items():
        if rows[0]["action"] != "draw":
            continue
        cells = [format_metric([gap(row, start, end) for row in rows]) for start, end in (
            ("main_event", "rider_block"), ("rider_block", "rider_cost"), ("draw_motion_end", "rider_block"),
        )]
        lines.append(f"| {board} | {case} | Reprise | {' | '.join(cells)} |")
    lines += ["", "## Follow-through input", "",
              "Frame offsets use the opening card's confirm as zero. A queued commit records its dispatch frame.",
              "", "| Board | Input | Press | First response | Commit-free | Execution | Cancel response |",
              "| --- | --- | ---: | ---: | ---: | ---: | ---: |"]
    for (board, case), rows in groups.items():
        if "follow" not in rows[0]:
            continue
        cells = [format_metric([row["follow"].get(key) for row in rows]) for key in (
            "input_frame", "response_frame", "free_frame", "execute_frame", "cancel_response_frame",
        )]
        lines.append(f"| {board} | {case} | {' | '.join(cells)} |")
    return lines


def build_report(manifest, groups, repo_links):
    native = manifest["native"]
    mode = "Native 60 fps MovieWriter" if native else "Headless 60 fps fixed-step run"
    lines = [
        "# fel-80 input-to-response census", "",
        f"**{mode}.** Frames are offsets from viewport input. Each cell shows median [minimum–maximum] across repeats. — means no event was observed.", "",
        "First response is the earlier of input-correlated visual change and SFX playback. The dry run substitutes submitted HUD and board state for pixels. Native samples use the root framebuffer and the SFX bank’s playback signal. The first playback column uses bank cue IDs. Direct cursor sounds contribute to first response through their separate playback counters. Suppressed cue requests remain in the manifest.", "",
        "Main events are the lifted hover, selected card, aimed tile and arrow, submitted enemy damage, visible Block or heal number, first drawn card proxy, first hero displacement, Enemy Turn banner, modal visibility change, or cleared aim. Move landing and hand adoption have separate markers. Mouse confirmation uses the hero tile for Block and draw and a second card click for the targetless heal. The numbered-card key confirms all three.", "",
        "The delivery examples are Quick Stab, Pinning Quarrel, Frostbolt and Cinder Bloom. Brace supplies Block, Reprise supplies Draw and then Block, and Patch Up supplies the targetless heal. Their authored riders stay in the measured playback.", "",
        "Combat input is free on the first sampled player frame with the animation lock clear and no modal or pending Umbra commit. After opening a modal, its enabled close control is the next available input. Combat remains gated until the modal closes.", "",
        "Godot’s TIME_PROCESS and TIME_PHYSICS_PROCESS are sampled counters, so values can repeat. The manifest also includes monotonic sample intervals and synchronous input-dispatch time. Wall intervals include the probe’s collection overhead. Fixed movie time and wall time are reported separately.", "",
        "Vyraketh is sampled with two enemies, Iskaldra with five enemies, terrain and a trap. Fight and load differ together in these fixtures. WAIT +n is the unused-Card-Plays cost on the same Pass control. The Pass fixtures start partway through the hero activation so the enemy phase actually starts.", "",
        "## Measurements", "",
        "| Board | Input | First response | Main event | Input free | First playback | Input free wall ms | Peak Godot process ms | Peak sample wall ms |",
        "| --- | --- | ---: | ---: | ---: | --- | ---: | ---: | ---: |",
    ]
    for (board, case), rows in groups.items():
        cells = [format_metric([row.get(key) for row in rows]) for key in METRICS]
        wall_free = format_metric([round(row["wall_ms_from_input_frame"]["input_free"], 2)
                                   if "input_free" in row.get("wall_ms_from_input_frame", {}) else None
                                   for row in rows])
        peaks = [format_metric([round(row["monitor_summary"][field]["max"], 2) if field in row.get("monitor_summary", {}) else None
                                for row in rows]) for field in ("process_ms", "wall_ms")]
        lines.append(f"| {board} | {case} | {' | '.join(cells)} | {format_cues(rows)} | {wall_free} | {' | '.join(peaks)} |")
    lines.extend(pacing_comparison(groups))
    lines.extend(["", "## Waits longer than 12 frames", "",
                  "Intervals use [start, end) frame offsets. Concurrent phases overlap. “Other locked frames” records the lock where a more specific playback state could not be observed.", ""])
    for (board, case), rows in groups.items():
        waits = [(row, label, start, end) for row in rows for label, start, end in row_waits(row)]
        if not waits:
            continue
        lines.extend([f"### {board} / {case}", ""])
        for row, label, start, end in waits:
            notes = []
            for phase in row["phases"]:
                lo, hi = max(start, phase["start"]), min(end, phase["end_exclusive"])
                if hi <= lo:
                    continue
                source = source_links(phase["sources"], repo_links)
                notes.append(f"{phase['name']} [{lo}, {hi}) {source}")
            lines.append(f"- R{row['repeat']} {label} {end - start}f. " + (" · ".join(notes) if notes else "No attributed phase was sampled."))
        lines.append("")
    lines.extend(["## Flags", ""])
    flagged = [f"- {row['tag']}. {flag}." for row in manifest["rows"] for flag in row.get("flags", [])]
    incomplete = [f"- {row['tag']}. {row['error']}." for row in manifest["rows"] if not row["found"]]
    lines.extend(flagged + incomplete or ["No delayed or unacknowledged measured inputs were flagged."])
    if not native:
        lines.extend(["", "Pixel motion and apparent idleness require the native capture. Headless state changes cannot establish either."])
    else:
        lines.extend(["", "The motion detector masks pixels animated during the eight-frame lead. Static spans and drops are evidence candidates for inspection in the full-frame strips. Follow-through trials send a second input during the measured card play."])
    fixture_source = "[Fixture cases and defaults](cases.gd)" if repo_links else f"[Fixture cases and defaults]({(PROJECT / 'tools/fel79/cases.gd').as_uri()})"
    lines.extend(["", "## Chosen defaults", "",
                  f"- Seed 83, Stone Wardens, a cleared fixture lane, an authored crate and Fire trap on the crowded board, and Pilgrim Boots for the three-tile route. Pass starts at 14 spent Time. The Patch Up fixture starts at 18 HP. The draw pile and card IDs are fixed per case. {fixture_source}",
                  "- The fixture waits for the opening banner to clear, gives setup events 18 frames to settle, records eight lead frames, and samples eight more after the last milestone. Readiness and teardown watchdogs are 60 and 15 seconds. Each input has a 900-frame limit.",
                  "- Native motion analysis uses 240 × 135 RGB samples, a six-level channel change and six changed pixels, with a three-pixel neighborhood filter around lead-in motion. Contact strips preserve the whole 1920 × 1080 viewport at half size and include the input-free boundary when it falls between four-frame samples."])
    lines.extend(["", "## Reproduce", "", "```sh", f"cd {PROJECT} && tools/fel79/native.sh --headless /private/tmp/labyrinth_codex/fel80-dry",
                  f"cd {PROJECT} && tools/fel79/native.sh /private/tmp/labyrinth_codex/fel80-native", "```", "",
                  "Each output directory contains manifest.json and this report. Native batches include census.avi, runner.json, full input frames and half-size samples under parts/. One HTML contact sheet per input group is under sheets/.", ""])
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--repo-report", type=Path, help="also write a copy with repo-relative source links")
    parser.add_argument("--bundle-native", action="store_true", help="collect native batch manifests before analysis")
    args = parser.parse_args()
    path = args.output / "manifest.json"
    manifest = bundle_native(args.output) if args.bundle_native else json.loads(path.read_text(encoding="utf-8"))
    groups = group_rows(manifest)
    sources = phase_sources()
    for row in manifest["rows"]:
        validate_pacing(row)
        enrich(row, sources, args.output, manifest["native"])
    temp = path.with_name("manifest.enriched.json")
    temp.write_text(json.dumps(manifest, separators=(",", ":")) + "\n", encoding="utf-8")
    temp.replace(path)
    report = args.output / "report.md"
    report.write_text(build_report(manifest, groups, False), encoding="utf-8")
    if args.repo_report:
        args.repo_report.write_text(build_report(manifest, groups, True), encoding="utf-8")
    for (board, case), rows in groups.items():
        status = "FOUND" if all(row["found"] for row in rows) else "MISSING"
        cells = " | ".join(f"{key}={format_metric([row.get(key) for row in rows])}" for key in METRICS)
        print(f"FEL80 {status} {board}/{case} | {cells}")
    found = sum(bool(row["found"]) for row in manifest["rows"])
    total = len(manifest["rows"])
    complete = total > 0 and found == total
    print(f"FEL80 {'PASS' if complete else 'INCOMPLETE'} | {found}/{total} trials | {len(groups)} input/board groups | {report}")
    return 0 if complete else 1


if __name__ == "__main__":
    raise SystemExit(main())
