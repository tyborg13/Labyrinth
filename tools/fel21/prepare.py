#!/usr/bin/env python3
"""Generate a probe-only copy with before/after markers on production awaits."""

from pathlib import Path
import json
import re

ROOT = Path(__file__).resolve().parents[2]
WORK = Path("tools/fel21/.work")
HOOK = 'const Fel21Trace = preload("res://tools/fel21/await_trace.gd")'
RUN = "scripts/run_scene.gd"
# Functions on the card, movement, feedback and defeat paths. Unvisited
# alternatives remain in the mirror and produce no rows.
SCRIPTS = {
    RUN: """
        _commit_player_movement _play_player_card _play_reward_reveal
        _begin_locked_hand_render_cache _capture_locked_hand_after_slide
        _animate_card_play_fx _animate_card_to_pile_fx_and_complete
        _animate_card_to_pile_fx _animate_card_consumed_fx _animate_card_proxy_arc
        _animate_player_card_resolution _animate_player_action_step
        _animate_player_move_path _animate_player_blink_step _animate_actor_along_path
        _play_timed_animation_frames _play_sampled_animation_frames
        _animate_player_ground_result _animate_surface_change
        _animate_board_pickup_acquisitions _animate_pickup_acquisition_flair
        _animate_enemy_loss_feedback_between_states _animate_floating_text_presentation
        _finish_player_popup_timeline _animate_defeats_and_terrain_destruction
        _play_death_sequence _animate_turn_order_alongside_defeats
        _animate_turn_order_transition _animate_turn_order_shadow_dissolves
        _animate_death_rewards _animate_death_rewards_and_complete _animate_card_play_reward
        _animate_card_play_reward_and_complete _animate_ember_reward
        _start_overlapping_draw_cards_fx _animate_draw_cards_fx_and_complete _start_overlapping_card_play_reward
        _animate_draw_cards_fx _animate_staged_draw_hand_fx
    """.split(),
    "scripts/locked_hand_render_cache.gd": ["capture"],
    "scripts/enemy_mechanics/reflect_view.gd": ["animate_player"],
    "scripts/protagonist_cutout/ranged_action.gd": ["prepare"],
    "scripts/warband_view.gd": ["animate_break"],
    "scripts/ember_reward_feedback.gd": ["play", "_spawn_gain_label", "_start_counter_pulse"],
}
DETACHED = {
    "_capture_locked_hand_after_slide": "hand capture",
    "_animate_card_to_pile_fx_and_complete": "pile flight",
    "_animate_turn_order_transition": "rail transition",
    "_animate_death_rewards_and_complete": "death rewards",
    "_animate_card_play_reward_and_complete": "card play reward",
    "_animate_draw_cards_fx_and_complete": "draw flight",
}

TOKEN = re.compile(r'''("(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|#[^\n]*)''')
FUNC = re.compile(r"^(?:static )?func (\w+)\(")
AWAIT = re.compile(r"\bawait\s+")


def code_only(line):
    return TOKEN.sub(lambda match: " " * len(match[0]), line)


def change_once(source, before, after):
    if source.count(before) != 1:
        raise ValueError(f"expected one anchor: {before!r}")
    return source.replace(before, after)


def target_of(expr):
    if ".call(" in expr and (match := re.search(r'\.call\("(\w+)"', expr)):
        return match[1]
    expr = re.sub(r'^preload\("[^"]+"\)\.', "", expr)
    match = re.match(r"(?:\w+\.)*(\w+)\(", expr)
    return match[1] if match else ""


def await_kind(expr):
    if expr.startswith("get_tree().create_timer("):
        return "timer"
    if expr == "settle.timeout":
        return "timer"
    if expr == "finished" or (expr.endswith(".finished") and "(" not in expr):
        return "tween"
    if expr.endswith(".process_frame") or expr in ("_combat_pacing.next_playback_frame()", "next_frame.call()"):
        return "frame"
    if expr in ("RenderingServer.frame_post_draw", "hand_box.slide_finished", "get_tree().physics_frame"):
        return "signal"
    if target_of(expr) == "play" and "death_sequence.gd" in expr:
        return "sampler"
    return "coroutine"


def statement_end(lines, index, start):
    end = index
    depth = 0
    # Continue through multiline calls, including an inline render callback.
    while True:
        portion = code_only(lines[end])[start:] if end == index else code_only(lines[end])
        depth += sum(portion.count(ch) for ch in "([{") - sum(portion.count(ch) for ch in ")]}")
        if depth <= 0:
            break
        end += 1
    return end


def rewrite_await(lines, index, match, path, function, sites):
    line = lines[index]
    indent = line[:len(line) - len(line.lstrip())]
    prefix = line[len(indent):match.start()]
    end = statement_end(lines, index, match.end())
    expr = "\n".join([lines[index][match.end():], *lines[index + 1:end + 1]])
    inline_body = ""
    if prefix == "if ":
        expr, inline_body = expr.rsplit(":", 1)
        if inline_body.strip() != "return":
            raise ValueError(f"unsupported conditional await at {path}:{index + 1}")
    elif prefix.startswith("if ") and prefix.endswith(": "):
        indent += "\t"
    elif prefix and not prefix.rstrip().endswith("="):
        raise ValueError(f"unsupported await at {path}:{index + 1}: {line}")
    kind = await_kind(expr)
    target = target_of(expr) if kind == "coroutine" else ""
    site = f"{path}:{index + 1}"
    # Enough of the original expression to identify its wait target.
    sites[site] = {"function": function, "kind": kind, "target": target, "expression": expr.splitlines()[0]}
    token = f"fel21_wait_{index + 1}"
    out = []
    if prefix.startswith("if ") and prefix.endswith(": "):
        out.append(line[:match.start()].rstrip())
        prefix = ""
    out.append(f'{indent}var {token}: Dictionary = Fel21Trace.begin(fel21_parent, "{site}", "{target}")')
    if function == "_play_sampled_animation_frames":
        out.append(
            f'{indent}if not {token}.is_empty(): {token}.merge({{"authored_frames": frame_count, "authored_frame_seconds": frame_seconds}})'
        )
    if kind != "coroutine":
        expr = f"Fel21Trace.observe({token}, {expr})"
    out.append(f"{indent}{'var fel21_condition: bool = ' if inline_body else prefix}await {expr}")
    out.append(f"{indent}Fel21Trace.end({token})")
    if inline_body:
        out.append(f"{indent}if fel21_condition: return")
    return out, end


def instrument(path, source, sites):
    lines = source.splitlines()
    out = []
    function = ""
    in_header = False
    selected = set(SCRIPTS[path])
    found = set()
    index = 0
    while index < len(lines):
        line = lines[index]
        match = FUNC.match(line)
        if match:
            function = match[1]
            in_header = function in selected
            if in_header:
                found.add(function)
        if in_header:
            out.append(line)
            if line.endswith(":"):
                in_header = False
                out.append(f'\tvar fel21_parent: Dictionary = Fel21Trace.enter("{function}")')
        elif function in selected and (match := AWAIT.search(code_only(line))):
            rewritten, index = rewrite_await(lines, index, match, path, function, sites)
            out.extend(rewritten)
        elif path == RUN and (match := re.match(r"^(\t+)_animation_lock = (true|false)$", line)):
            out.extend([line, f'{match[1]}Fel21Trace.lock_edge({match[2]}, "{path}:{index + 1}")'])
        elif path == RUN and function in selected and (match := re.match(r"^(\t+)(\w+)\(", line)) and match[2] in DETACHED:
            indent, callee = match.groups()
            end = statement_end(lines, index, len(indent))
            out.extend([
                f'{indent}Fel21Trace.fork(fel21_parent, "{callee}", "{DETACHED[callee]}", "{path}:{index + 1}")',
                *lines[index:end + 1],
                f"{indent}Fel21Trace.clear_dispatch()",
            ])
            index = end
        elif function in selected or path == RUN:
            tween = re.match(r"^(\t+)(\w+)\.tween_property\((\w+),", line)
            if tween:
                indent, handle, target = tween.groups()
                out.append(f'{indent}Fel21Trace.track_tween({handle}, {target}, "{path}:{index + 1}")')
            out.append(line)
        else:
            out.append(line)
        index += 1
    if selected != found:
        raise ValueError(f"{path}: missing functions {sorted(selected - found)}")
    out.insert(1, "\n" + HOOK)
    return "\n".join(out) + "\n"


def pace_driver(driver):
    driver = change_once(driver, "extends SceneTree",
                         'extends SceneTree\n\nconst Fel21Pacer = preload("res://tools/fel21/frame_pacer.gd")\n'
                         'var _fel21_pacer := Fel21Pacer.new()')
    return change_once(driver, '\t_native = DisplayServer.get_name() != "headless"',
                       '\tif DisplayServer.get_name() != "headless":\n'
                       '\t\t_fail("requires headless proof")\n\t\treturn\n'
                       '\tprocess_frame.connect(_fel21_pacer.pace)\n\t_native = false')


def main():
    work = ROOT / WORK
    work.mkdir(parents=True, exist_ok=True)
    (work / ".gdignore").touch()
    sites = {}
    for path in SCRIPTS:
        source = instrument(path, (ROOT / path).read_text(), sites)
        for replaced in SCRIPTS:
            source = source.replace(f'"res://{replaced}"', f'"res://{WORK}/{Path(replaced).name}"')
        (work / Path(path).name).write_text(source)
    probe = (ROOT / "tools/fel19/scene_probe.gd").read_text()
    probe = change_once(probe, f'"res://{RUN}"', f'"res://{WORK}/run_scene.gd"')
    (work / "scene_probe.gd").write_text(probe)
    driver = (ROOT / "tools/fel19/census.gd").read_text()
    (work / "control.gd").write_text(pace_driver(driver))
    driver = change_once(driver, '"res://tools/fel19/scene_probe.gd"', f'"res://{WORK}/scene_probe.gd"')
    driver = change_once(driver, 'extends SceneTree', 'extends SceneTree\n\n' + HOOK + '\nconst Fel21Frames = preload("res://tools/fel21/presentation_frames.gd")')
    driver = pace_driver(driver)
    driver = change_once(driver, '\ttrace.origin_usec = Time.get_ticks_usec()', '\tvar fel21_frames := Fel21Frames.new()\n\tvar baseline_usec: int = Time.get_ticks_usec()\n\tfel21_frames.sample(_scene, baseline_usec, baseline_usec)\n\ttrace.origin_usec = Time.get_ticks_usec()\n\tFel21Trace.start(trace.origin_usec)')
    driver = change_once(driver, '\t\twatch.sample(last_boundary)', '\t\twatch.sample(last_boundary)\n\t\tfel21_frames.sample(_scene, last_boundary, origin)')
    driver = change_once(driver, '\t\ttrace.origin_usec = 0', '\t\ttrace.origin_usec = 0\n\t\tFel21Trace.input_dispatch = true')
    driver = change_once(driver, '\t\ttrace.origin_usec = origin', '\t\ttrace.origin_usec = origin\n\t\tFel21Trace.input_dispatch = false')
    driver = change_once(driver, '\tvar ready: float =', '\tvar fel21_waits: Dictionary = Fel21Trace.finish()\n\tvar ready: float =')
    driver = change_once(driver, '\t\t"timeline": trace.events,', '\t\t"timeline": trace.events,\n\t\t"lock_trace": fel21_waits,\n\t\t"presentation_frames": fel21_frames.frames,\n\t\t"presentation_sources": fel21_frames.sources,')
    driver = change_once(driver, 'OS.get_environment("FEL19_HEADLESS_JSON")', 'OS.get_environment("FEL21_JSON")')
    driver = change_once(driver, '"res://tools/fel19/captures/headless/timeline.json"', f'"res://{WORK}/timeline.json"')
    driver = change_once(driver, '\tvar result: Dictionary = {', '\tvar fel21_dead: Array = fel21_frames.dead_intervals(fade, ready)\n\tvar dead_ms: float = 0.0\n\tfor interval: Array in fel21_dead: dead_ms += interval[1] - interval[0]\n\tif fade == null or fel21_waits["gate"].is_empty():\n\t\treturn _fail("missing fade or gate for " + plan["id"])\n\tprint("FEL21 ACTION %s tail_ms=%d dead_ms=%d gate=%s" % [plan["id"], roundi(tail), roundi(dead_ms), fel21_waits["gate"]])\n\tvar result: Dictionary = {\n\t\t"dead_intervals": fel21_dead, "dead_ms": dead_ms,')
    driver = change_once(driver, 'print("FEL19 CENSUS DONE actions=%d flagged=%d" % [count, flagged])', 'print("FEL21 CENSUS DONE actions=%d" % count)')
    (work / "census.gd").write_text(driver)
    (work / "sites.json").write_text(json.dumps(sites, indent=2) + "\n")


if __name__ == "__main__":
    main()
