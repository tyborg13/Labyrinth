"""Write the hero-turn pacing census from headless and validated native timelines."""

import argparse
import json
from collections import defaultdict
from pathlib import Path
from statistics import median

from native_capture import EXPECTED_FIXTURES, analyze_fixture

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
REPORT = HERE / "census.md"
NATIVE_HEADING = "## Native renderer measurements"
CASES = {
    "1": "Single-target melee",
    "2": "Single-target ranged",
    "3": "Area attack",
    "4": "Killing blow",
    "5": "Self card",
    "6": "Movement card",
    "7a": "One-tile walk",
    "7b": "Four-tile walk",
    "8a": "Back-to-back opener",
    "8b": "Back-to-back follow-up",
}
# Locate current production lines when writing a report, including the case
# where a measured span represents a lifetime or several overlapping waits.
SCENE = "scripts/run_scene.gd"
TEXT = "scripts/floating_combat_text.gd"
SOURCES = {
    "action": (SCENE, "func _animate_player_action_step(", "Dispatch span covering the selected action's playback, outcomes and cleanup."),
    "camera move": ("scripts/combat_pacing.gd", "func shake_seconds(", "The camera-kick tween uses this amplitude-dependent duration."),
    "caption shown": (SCENE, 'func _set_action_banner(', "Retained caption lifetime. The card and movement finish paths clear it after playback. The caption has no independent timer on this path."),
    "card departure lead": (SCENE, "create_timer(0.04 if _reduced_motion_enabled() else 0.08)", "Wait for the first departure frames before starting board resolution."),
    "card flight to pile": (SCENE, "var duration: float = CARD_PILE_SECONDS", "Authored pile flight runs alongside the board consequence."),
    "card launch and hold": (SCENE, "var duration: float = CARD_PLAY_SECONDS", "Card launch tween followed by the center hold timer in the same function."),
    "contact to last number gone": (TEXT, "const ANIMATION_DURATION_SECONDS", "Derived interval from contact to the last numeric popup leaving the board. Also affected by stagger, hit stop and presentation clock sampling."),
    "death animation": ("scripts/maquette_cutout_runtime/death_sequence.gd", "static func play(", "Death sequence uses the longest active unit or burst clock. The production scene selects the unit's cadence and adds the settle."),
    "defeat playback": (SCENE, "func _animate_defeats_and_terrain_destruction(", "Aggregate defeat coroutine, including break effects and any unit or terrain settle."),
    "defeated body held": (SCENE, "func _attack_feedback_death_hold_presentation(", "Retains the defeated actor during the attack feedback before the death sequence."),
    "feedback deadline": (SCENE, "func _finish_player_popup_timeline(", "Waits for the popup timeline and overlapping companions to finish."),
    "floating feedback": (SCENE, "func _animate_floating_text_presentation(", "Chooses feedback duration, overlap advance and elapsed credit."),
    "hand draw": (SCENE, "func _animate_draw_cards_fx(", "Awaits the last incoming card tween."),
    "hand refresh": (SCENE, "func _refresh_hand_panel(", "Synchronous hand UI publication. Close-slide motion can continue after input is accepted."),
    "hit stop": ("scripts/combat_hit_stop.gd", "static func duration_ms(", "Damage and lethality choose the real-time hit-stop length."),
    "locked hand capture": (SCENE, "func _begin_locked_hand_render_cache(", "Commits the current hand layout and may await a draw to capture the locked hand."),
    "post-action settle": (SCENE, "await _finish_player_popup_timeline(animated_state)", "After the popup deadline, redraws and awaits the card resolution's 0.04-second timer."),
    "number on screen": (TEXT, "const ANIMATION_DURATION_SECONDS", "Lifetime of each visible popup, including render sampling and any hit stop."),
    "sampled playback": (SCENE, "func _play_sampled_animation_frames(", "Samples the caller's frame count and cadence on the presentation clock."),
    "surface effect": (SCENE, 'presentation["surface_feedback_progress"] = clampf(feedback_elapsed_seconds / 0.34', "Attack feedback samples the authored surface presentation. The frame span can overlap other board feedback."),
    "turn-order rail": (SCENE, "const TURN_ORDER_DEFEAT_DISSOLVE_SECONDS", "Rail transition combines authored settle, style, and removal/dissolve clocks."),
    "unit move": (SCENE, 'var frame_seconds: float = float(travel_renderer.get_script_constant_map()', "Travel uses the renderer cadence and the frame count calculated for each segment."),
    "wind-up to contact": (SCENE, "func _attack_feedback_start_progress(", "Derived interval from first attack pose to the attack library's feedback threshold."),
}


def validate(fixtures):
    if tuple(row["fixture"][:2] for row in fixtures) != EXPECTED_FIXTURES:
        raise ValueError("Expected exactly fixtures 02, 05, 07, 11 and 12")
    ids = [row["id"] for fixture in fixtures for row in fixture["actions"]]
    if len(ids) != len(CASES) or set(ids) != set(CASES):
        raise ValueError("Action coverage differs from the census contract")
    for fixture in fixtures:
        for row in fixture["actions"]:
            if not row["outcome"]["evidence"] or row["input_attempts"] < 1:
                raise ValueError(f"Missing action or input witness for {row['id']}")
            if not 0 <= row["first_feedback_ms"] <= row["input_ready_ms"] or not 0 <= row["contact_ms"] <= row["input_ready_ms"]:
                raise ValueError(f"Invalid timing bounds for {row['id']}")


def display(value):
    return "—" if value is None else f"{value:.1f}"


def cell(value):
    return str(value).replace("|", "\\|")


def source_for(beat, fallback):
    if beat not in SOURCES:
        return f"`{fallback}`"
    path, needle, explanation = SOURCES[beat]
    lines = (PROJECT / path).read_text().splitlines()
    line = next(index for index, content in enumerate(lines, 1) if needle in content)
    return f"{explanation} [`{path}:{line}`](../../{path}#L{line})"


def beats(fixtures):
    durations = defaultdict(list)
    source = {}
    for fixture in fixtures:
        for row in fixture["actions"]:
            for event in row["timeline"]:
                duration = event["end_ms"] - event["start_ms"]
                if not event.get("clipped") and duration > 0:
                    durations[event["type"]].append(duration)
                    source[event["type"]] = event["source"]
    return sorted(
        ((beat, len(values), median(values), max(values), source[beat])
         for beat, values in durations.items()),
        key=lambda row: (-row[2], row[0]),
    )


def flag_rows(fixtures):
    for fixture in fixtures:
        for row in fixture["actions"]:
            for flag, field, limit, comparison in (
                ("first feedback", "first_feedback_ms", 50, ">"),
                ("input ready", "input_ready_ms", row["limit"], ">"),
                ("blocked tail", "blocked_tail_ms", 250, ">"),
            ):
                if flag not in row["flags"]:
                    continue
                start = row["last_fade_ms"] if flag == "blocked tail" else 0.0
                value = row[field]
                yield fixture["fixture"], row, flag, start, start + value, value, f"{comparison}{limit}"
            for still in row.get("still_runs", []):
                yield (
                    fixture["fixture"], row, "still run", still["start_ms"], still["end_ms"],
                    still["duration_ms"], "≥150",
                )


def render(fixtures, native_root=None):
    validate(fixtures)
    native = native_root is not None
    label = "native" if native else "headless"
    lines = []
    if native:
        rel = native_root.relative_to(HERE)
        lines.extend([
            NATIVE_HEADING, "",
            f"Real-renderer captures at 1920×1080 and 100% UI scale. [Capture directory]({rel.as_posix()}/).", "",
            "| Fixture | Video | Frames | Median readback (ms) | Median / max frame interval (ms) | Pixel still runs |",
            "|---|---|---:|---:|---:|---|",
        ])
        for fixture in fixtures:
            name = fixture["fixture"]
            capture = fixture["capture"]
            folder = f"{rel.as_posix()}/{name}"
            lines.append(
                f"| {name} | [MP4 with audio]({folder}/{capture['video']}) | {capture['frames']} | "
                f"{display(capture['median_readback_ms'])} | {display(capture['median_frame_ms'])} / "
                f"{display(capture['max_frame_ms'])} | [Intervals]({folder}/still-runs.txt) |"
            )
    else:
        lines.extend([
            "# Hero-turn pacing census", "",
            "Production Continue, Normal Combat speed, Reduced motion off, 100% UI scale and cel look all. "
            "Measurements are wall milliseconds from the input event that confirms the action. "
            "Headless feedback and contact are presentation submissions at simulated draw boundaries. "
            "The native pass records real draws and supplies whole-frame stillness. See [result.md](result.md) for the method.", "",
            "## Headless measurements",
        ])
    lines.extend([
        "",
        "| Fixture | Action | Card | First feedback (ms) | Contact (ms) | Input ready (ms) | Last fade (ms) | Blocked tail (ms) | Still runs | Flags |",
        "|---|---|---|---:|---:|---:|---:|---:|---:|---|",
    ])
    for fixture in fixtures:
        for row in fixture["actions"]:
            still = len(row.get("still_runs", [])) if native else "pending native"
            lines.append(
                f"| {fixture['fixture']} | {row['id']} {CASES[row['id']]} | {row['card']} | "
                f"{display(row['first_feedback_ms'])} | {display(row['contact_ms'])} | "
                f"{display(row['input_ready_ms'])} | {display(row['last_fade_ms'])} | "
                f"{display(row['blocked_tail_ms'])} | {still} | {', '.join(row['flags']) or '—'} |"
            )
    lines.extend([
        "", f"### {label.capitalize()} setup and input witnesses", "",
        "| Fixture | Action | Setup | Resolved outcome | Accepted next input | Attempts |",
        "|---|---|---|---|---|---:|",
    ])
    for fixture in fixtures:
        for row in fixture["actions"]:
            fade_note = "" if row["last_fade_ms"] is not None else f" ({row['number_fade_witness']})"
            lines.append(
                f"| {fixture['fixture']} | {row['id']} | {cell(row['setup'])} | "
                f"{cell(row['outcome']['evidence'] + fade_note)} | {row['input_witness']} | {row['input_attempts']} |"
            )
    pair = [row for fixture in fixtures for row in fixture["actions"] if row["id"] in ("8a", "8b")]
    gap = (pair[1]["confirm_usec"] - pair[0]["ready_usec"]) / 1000
    after_select = (pair[1]["confirm_usec"] - pair[0]["accept_return_usec"]) / 1000
    lines.extend([
        "", f"The second card was confirmed {gap:.1f} ms after the accepted selection input, "
        f"including its synchronous handler. The gap after that handler returned was {after_select:.1f} ms with no deliberate frame wait.",
        "", f"### {label.capitalize()} flags", "",
        "Times are relative to each action's confirm. The blocked-tail interval starts at the last observed fade. "
        "The brief supplies no input-ready limit for 8a or 8b.", "",
    ])
    flags = list(flag_rows(fixtures))
    if flags:
        heading = "| Fixture | Action | Flag | Start–end (ms) | Measure (ms) | Limit (ms) |"
        rule = "|---|---|---|---:|---:|---:|"
        if native:
            heading += " MP4 start–end (s) |"
            rule += "---:|"
        lines.extend([heading, rule])
        for name, row, flag, start, stop, measure, limit in flags:
            reel = f" {(row['reel_ms'] + start) / 1000:.3f}–{(row['reel_ms'] + stop) / 1000:.3f} |" if native else ""
            lines.append(f"| {name} | {row['id']} | {flag} | {start:.1f}–{stop:.1f} | {measure:.1f} | {limit} |{reel}")
            print(f"FEL19 FLAG mode={label} fixture={name} action={row['id']} kind={flag!r} start_ms={start:.1f} end_ms={stop:.1f} value_ms={measure:.1f}")
    else:
        lines.append("No thresholds were crossed.")
    lines.extend([
        "", f"### {label.capitalize()} beat breakdown", "",
        "Sorted by median. Spans can overlap. Durations that were still active at the input boundary are excluded from the ranking. "
        "The first five rows link to the production code that sets or owns each measured wait.", "",
        "| Beat | Samples | Median (ms) | Max (ms) | Production source |",
        "|---|---:|---:|---:|---|",
    ])
    for rank, (beat, count, middle, maximum, source) in enumerate(beats(fixtures), 1):
        label_ = f"**{beat}**" if rank <= 5 else beat
        lines.append(f"| {label_} | {count} | {middle:.1f} | {maximum:.1f} | {source_for(beat, source)} |")
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    command = parser.add_mutually_exclusive_group(required=True)
    command.add_argument("--headless", type=Path)
    command.add_argument("--fixture", type=Path)
    command.add_argument("--native", type=Path)
    command.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if args.headless:
        document = json.loads(args.headless.read_text())
        if document["mode"] != "headless":
            raise ValueError("Expected a headless witness")
        REPORT.write_text(render(document["fixtures"]) + f"\n{NATIVE_HEADING}\n\nPending the design owner's windowed run.\n")
        print(f"FEL19 HEADLESS REPORT {REPORT}")
    elif args.fixture:
        analyze_fixture(args.fixture)
    elif args.native:
        native_root = args.native.resolve()
        fixtures = [json.loads(path.read_text()) for path in sorted(native_root.glob("*/metrics.json"))]
        native_report = render(fixtures, native_root)
        headless = REPORT.read_text().split(NATIVE_HEADING, 1)[0].rstrip()
        REPORT.write_text(f"{headless}\n\n{native_report}")
        actions = [row for fixture in fixtures for row in fixture["actions"]]
        flagged = sum(bool(row["flags"]) for row in actions)
        still_runs = sum(len(row["still_runs"]) for row in actions)
        print(f"FEL19 NATIVE DONE fixtures={len(fixtures)} actions={len(actions)} flagged={flagged} still_runs={still_runs}")
    else:
        from verify_capture import check
        check(HERE / "captures")


if __name__ == "__main__":
    main()
