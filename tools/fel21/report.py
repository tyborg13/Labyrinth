#!/usr/bin/env python3
"""Render and cross-check the fel-21 timeline against the fel-19 witnesses."""

from collections import Counter, defaultdict
import json
from pathlib import Path
import re

HERE = Path(__file__).resolve().parent
WORK = HERE / ".work"
EXPECTED = ("4", "8a", "8b", "2", "6", "5", "7a", "7b", "1", "3")
FRAME_MS = 1000 / 60
NAMES = {
    "4": "Killing blow", "8a": "Back-to-back opener", "8b": "Back-to-back follow-up",
    "2": "Single-target ranged", "6": "Movement card", "5": "Self card",
    "7a": "One-tile walk", "7b": "Four-tile walk", "1": "Single-target melee", "3": "Area attack",
}
JOINS = {
    12931: "rail transition",
    22157: "pile flight",
    24246: "death rewards",
    22702: "card play reward",
}
LEAVES = {
    12655: "rail dissolve frames", 12748: "rail initial frame", 12764: "rail echo timer",
    12805: "rail layout frame", 12844: "rail reflow tween", 12846: "rail style timer",
    12931: "rail join frames", 22157: "pile flight join frames", 22840: "popup deadline frames",
    22924: "floating feedback frames",
    23184: "death settle timer", 23435: "post-action settle timer", 23873: "walk settle timer",
    24246: "death reward join frames",
}


def read(name):
    return json.loads((WORK / name).read_text())


def actions(name):
    document = read(name)
    result = {}
    for fixture in document["fixtures"]:
        for action in fixture["actions"]:
            assert action["id"] not in result
            result[action["id"]] = dict(action, fixture=fixture["fixture"])
    assert tuple(result) == EXPECTED, tuple(result)
    return result


def published():
    result = {}
    for line in (HERE.parent / "fel19/census.md").read_text().splitlines():
        fields = [field.strip() for field in line.split("|")[1:-1]]
        if len(fields) == 10 and fields[1].split()[0] in EXPECTED and fields[5].replace(".", "").isdigit():
            result[fields[1].split()[0]] = (float(fields[5]), float(fields[6]))
    assert tuple(result) == EXPECTED
    return result


def link(site):
    path, line = site.split(":")
    return f"[{path.removeprefix('scripts/')}:{line}](../../{path}#L{line})"


def loc(wait):
    return int(wait["site"].split(":")[1])


def span(start, end):
    return f"{start:.1f}–{end:.1f}"


def group_waits(waits):
    """Collapse consecutive suspensions at the same loop site and in the same call."""
    groups = []
    last = {}
    for row in waits:
        key = row["site"], row["parent"], row["fork_id"], row["branch"]
        previous = last.get(key)
        if (previous and previous["end_frame"] == row["start_frame"]
                and row.get("signal") in ("process_frame", "_playback_frame")
                and row.get("end_frame") is not None):
            previous["ids"].append(row["id"])
            previous["end_ms"] = row["end_ms"]
            previous["end_frame"] = row["end_frame"]
        else:
            group = dict(row, ids=[row["id"]], end_frame=row.get("end_frame"))
            groups.append(group)
            last[key] = group
    return groups


def intersect(start, end, lower, upper):
    return max(0.0, min(end, upper) - max(start, lower))


def join_windows(wait, groups, forks):
    if not wait["fork_id"]:
        return []
    fork = forks[wait["fork_id"]]
    return [group for group in groups if JOINS.get(loc(group)) == wait["branch"]
            and (group["parent"] == fork["parent"] or group["fork_id"] == fork["parent_fork_id"] != 0)
            and group["start_ms"] >= fork["start_ms"]
            and group["start_ms"] < wait.get("end_ms", float("inf"))]


def lock_join_intervals(wait, groups, forks):
    """A join inside a detached branch matters only if that branch is joined."""
    start, end = wait["start_ms"], wait.get("end_ms", float("inf"))
    if not wait["branch"]:
        yield start, end
    for join in join_windows(wait, groups, forks):
        for left, right in lock_join_intervals(join, groups, forks):
            lower, upper = max(start, left), min(end, right)
            if lower < upper:
                yield lower, upper


def what(wait, site):
    signal = wait.get("signal")
    emitter = wait.get("emitter", "")
    expression = site["expression"].strip()
    if site["kind"] == "coroutine":
        return f"coroutine `{wait['callee'] or expression}`"
    if site["kind"] == "timer":
        phrase = f"timer `{expression}`"
        if "timer_seconds_left" in wait:
            phrase += f" ({wait['timer_seconds_left']:.3f} s left at await)"
        return phrase
    if site["kind"] == "frame":
        phrase = f"{len(wait['ids'])} frame signal(s), `{signal}` from `{emitter}`"
        if "authored_frames" in wait:
            phrase += f" (sampler {wait['authored_frames']} × {wait['authored_frame_seconds']:.3f} s)"
        return phrase
    if site["kind"] == "tween":
        return f"Tween `{expression}` from `{emitter}`, `{signal}`"
    if site["kind"] == "sampler" and signal:
        return (f"`{signal}` from `{wait['sampler']}`, {wait['authored_frames']} scheduled samples, "
                f"{wait['authored_hold_ms']:.1f} ms authored hold")
    return f"signal `{signal}` from `{emitter}`"


def relation(wait, groups, forks):
    context = f"#{wait['parent']}" if wait["parent"] else "action"
    if wait["branch"]:
        if wait["fork_id"]:
            context = f"fork {wait['fork_id']}" + (f", {context}" if wait["parent"] else "")
        joins = join_windows(wait, groups, forks)
        kind = f"parallel ({wait['branch']})"
        if joins:
            start = joins[0]["start_ms"]
            by = f" within {joins[0]['branch']}" if joins[0]["branch"] else " by lock path"
            kind += f", joined{by} from {start:.1f} ms"
        return f"{kind}, {context}"
    return f"series, {context}"


def leaf_name(wait, site):
    number = loc(wait)
    if site["function"] == "_play_sampled_animation_frames":
        return "timed playback frames"
    return LEAVES.get(number, wait["callee"] or site["expression"].split("(")[0])


def display_key(key):
    category, path = key.split(" | ", 1)
    if category == "rail":
        path = path.split("/TurnOrderBar")[0] + "/TurnOrderBar"
    if category == "hand" and "/HandBox" in path:
        path = path.split("/HandBox")[0] + "/HandBox"
    return category, path


def visual_rows(action):
    frames = [row for row in action["presentation_frames"] if row["ms"] >= action["last_fade_ms"]]
    changes = defaultdict(list)
    present = defaultdict(list)
    tweens = defaultdict(list)
    for frame in frames:
        for key in {display_key(key) for key in frame["changed"]}:
            changes[key].append(frame["ms"])
        for key in {display_key(key) for key in frame["present"]}:
            if key[0] in ("caption", "popup", "held body"):
                present[key].append(frame["ms"])
        for key in set(frame["tweens"]):
            tweens[key].append(frame["ms"])
    sources = {display_key(key): source.replace("; ", " / ")
               for key, source in action["presentation_sources"].items()}
    for (category, path), times in sorted(changes.items()):
        key = category, path
        visibility = ""
        if key in present:
            shown = present.pop(key)
            visibility = f", visible {span(shown[0], shown[-1])} ms"
        yield "Scene state", f"{category}, `{path}` ← {sources[key]}", span(times[0], times[-1]), f"{len(times)} changed samples{visibility}"
    for (category, path), times in sorted(present.items()):
        yield "Visible", f"{category}, `{path}` ← {sources[category, path]}", span(times[0], times[-1]), "held"
    for key, times in sorted(tweens.items()):
        yield "Tween running", f"`{key.split(' | ', 1)[1]}`", span(times[0], times[-1]), f"{len(times)} active samples"
    unknown = {tid for frame in frames for tid in frame["unbound_tween_ids"]}
    if unknown:
        affected = [frame["ms"] for frame in frames if frame["unbound_tween_ids"]]
        yield ("Tween unresolved", "SceneTree reported running tween(s) without exposed target",
               span(affected[0], affected[-1]), f"{len(unknown)} distinct, {len(affected)} sampled frames")


def table_row(*values):
    return "| " + " | ".join(str(value).replace("|", "\\|") for value in values) + " |"


def validate(action, sites):
    track = action["lock_trace"]
    waits = track["waits"]
    edges = track["edges"]
    assert [edge["locked"] for edge in edges] == [True, False], (action["id"], edges)
    frames = action["presentation_frames"]
    assert [f["frame"] for f in frames[1:]] == list(range(frames[1]["frame"], frames[-1]["frame"] + 1))
    assert not frames[0]["locked"] and not frames[-1]["locked"]
    assert frames[-1]["ms"] <= action["input_ready_ms"]
    assert any(row["locked"] for row in frames)
    assert 0 <= action["last_fade_ms"] < edges[-1]["ms"]
    assert abs(action["input_ready_ms"] - action["last_fade_ms"] - action["blocked_tail_ms"]) < 0.001
    for wait in waits:
        assert wait["site"] in sites and edges[0]["ms"] <= wait["start_ms"] <= edges[-1]["ms"]
        if wait["parent"]:
            parent = waits[wait["parent"] - 1]
            assert parent["start_ms"] <= wait["start_ms"]
            if parent.get("end_ms") is not None and wait.get("end_ms") is not None:
                assert wait["end_ms"] <= parent["end_ms"]
        if sites[wait["site"]]["kind"] != "coroutine":
            assert wait.get("signal"), wait
    gate = waits[track["gate_id"] - 1]
    assert gate["callee"] == track["gate"] and gate["end_ms"] <= edges[-1]["ms"]
    assert sites[gate["site"]]["function"] in ("_play_player_card", "_commit_player_movement")
    assert action["dead_ms"] <= action["blocked_tail_ms"]
    return gate


def render(census, sites):
    totals = defaultdict(list)
    action_tables = []
    summary = []
    for aid, action in census.items():
        gate = validate(action, sites)
        lock = action["lock_trace"]
        lift = lock["edges"][-1]
        waits = group_waits(lock["waits"])
        forks = {row["fork_id"]: row for row in lock["forks"]}
        tail_start = action["last_fade_ms"]
        tail_end = lift["ms"]
        attributed = Counter()
        exclusive = []
        gate_chain = []
        joined_chain = []
        gate_children = {gate["id"]}
        for wait in waits:
            end = wait.get("end_ms", tail_end)
            if not wait["branch"] and wait["parent"] in gate_children:
                gate_children.update(wait["ids"])
                if wait["end_frame"] is not None and wait["end_frame"] > wait["start_frame"]:
                    target = wait["callee"] or LEAVES.get(loc(wait), sites[wait["site"]]["expression"])
                    gate_chain.append(f"#{wait['parent']} → #{wait['id']} `{target}` {link(wait['site'])} "
                                      f"({end - wait['start_ms']:.1f} ms)")
            if wait["end_frame"] is not None and wait["end_frame"] <= wait["start_frame"]:
                continue
            if wait["branch"]:
                joins = join_windows(wait, waits, forks)
                duration = sum(
                    intersect(left, right, tail_start, tail_end)
                    for left, right in lock_join_intervals(wait, waits, forks))
                for join in joins:
                    overlap = intersect(wait["start_ms"], end, join["start_ms"], join["end_ms"])
                    if overlap and sites[wait["site"]]["kind"] != "coroutine":
                        joined_chain.append((join["id"], f"#{join['id']} joins #{wait['id']} "
                                             f"{link(wait['site'])} for {overlap:.1f} ms"))
            else:
                duration = intersect(wait["start_ms"], end, tail_start, tail_end)
                if duration and sites[wait["site"]]["kind"] != "coroutine":
                    exclusive.append((leaf_name(wait, sites[wait["site"]]), wait["site"], duration))
            if duration:
                attributed[wait["site"]] += duration
        for site, duration in attributed.items():
            totals[site].append(duration)
        brief = "<br>".join(f"{label} {duration:.1f} ms ({link(site)})"
                            for label, site, duration in exclusive)
        summary.append(table_row(f"{aid} {NAMES[aid]}", f"{action['blocked_tail_ms']:.1f}",
                                 f"{action['dead_ms']:.1f}", f"`{gate['callee']}` {link(gate['site'])}", brief))
        title = f"### {aid} {NAMES[aid]}"
        first = lock["edges"][0]
        header = (
            f"Continue `{action['fixture']}` · `{action['card']}` · {action['outcome']['evidence']} · "
            f"{action['input_witness']}\n\n"
            f"Lock set {first['ms']:.1f} ms at {link(first['site'])}. "
            f"Final numeric fade {tail_start:.1f} ms. Lock cleared {tail_end:.1f} ms at {link(lift['site'])}. "
            f"Input accepted {action['input_ready_ms']:.1f} ms."
        )
        rows = [title, "", header, "", "| Type | Await / scene node and driver | From confirm (ms) | Relation / evidence |",
                "|---|---|---:|---|"]
        for wait in waits:
            site = sites[wait["site"]]
            group_id = f"#{wait['id']}" + (f" ×{len(wait['ids'])}" if len(wait["ids"]) > 1 else "")
            timing = span(wait["start_ms"], wait["end_ms"]) if "end_ms" in wait else f"{wait['start_ms']:.1f}–open at acceptance"
            rows.append(table_row("Await", f"{group_id} `{site['function']}` {link(wait['site'])} → {what(wait, site)}",
                                  timing, relation(wait, waits, forks)))
        for fork in forks.values():
            rows.append(table_row("Fork", f"`{fork['callee']}` {link(fork['site'])}", f"{fork['start_ms']:.1f}",
                                  f"fork {fork['fork_id']}, {fork['branch']}, parent #{fork['parent']}"))
        for row in visual_rows(action):
            rows.append(table_row(*row))
        dead = ", ".join(span(*interval) for interval in action["dead_intervals"]) or "None ≥100 ms"
        rows.append(table_row("Dead time", dead, "", f"{action['dead_ms']:.1f} ms"))
        gate_drivers = "<br>".join(gate_chain + [label for ident, label in joined_chain if ident in gate_children])
        if not gate_drivers:
            gate_drivers = "Direct wait"
        rows.append(table_row("Gate", f"#{gate['id']} `{gate['callee']}` {link(gate['site'])}<br>{gate_drivers}",
                              span(gate["start_ms"], gate["end_ms"]),
                              f"{tail_end - gate['end_ms']:.1f} ms synchronous work to clear. "
                              f"{action['input_ready_ms'] - tail_end:.1f} ms from clear to accepted input"))
        action_tables.append("\n".join(rows))
    output = [
        "# Hero action input-lock census",
        "",
        "Times are wall milliseconds from the same fel-19 confirmation input. The blocked tail runs from the "
        "final numeric fade submission to the first accepted input. Series durations below are clipped to the "
        "lock-held part of that tail. Source and frame-sampling details are in [result.md](result.md).",
        "",
        "| Action | Blocked tail (ms) | Dead time (ms) | Gate | Series leaf waits in tail |",
        "|---|---:|---:|---|---|",
        *summary,
        "",
        "## Await sites that hold the lock in a tail",
        "",
        "Each site is counted once per action. Coroutine rows include the waits they enclose. A parallel "
        "branch contributes only during its join. The aggregate rows overlap for nested awaits and joins.",
        "",
        "| Await site and function | Actions | Total inside lock-held tails (ms) |",
        "|---|---:|---:|",
    ]
    for site, durations in sorted(totals.items(), key=lambda pair: -sum(pair[1])):
        output.append(table_row(f"{link(site)} `{sites[site]['function']}` → `{sites[site]['expression']}`",
                                len(durations), f"{sum(durations):.1f}"))
    output += [
        "",
        "## Per-action evidence",
        "",
        "Await rows are sorted by entry time. Consecutive frame awaits at the same site and in the same "
        "call are grouped. `#` identifies the first await in a row and the relation column names its "
        "parent or fork. A start and end that round to the same value denote synchronous completion. "
        "Scene-state rows give the first and last sampled change and the number of frames with changes. "
        "A final change can be removal. Each retained board item is named by its host node path and draw key. "
        "Rail and hand layout changes are shown at their owning container, with exact child paths in the raw timeline.",
        "",
        *("\n" + section for section in action_tables),
    ]
    return "\n".join(output) + "\n"


def comparison(census, live, control):
    original = published()
    rows = ["| Action | Published ready | Live replay ready | Fixed-60 control ready | fel-21 ready | Δ ready | Δ confirm-to-fade | Δ fade-to-ready | Within one frame |",
            "|---|---:|---:|---:|---:|---:|---:|---:|---|"]
    same = 0
    for aid, action in census.items():
        for comparison_action in (live[aid], control[aid]):
            assert (action["fixture"], action["card"], action["outcome"], action["input_witness"]) == (
                comparison_action["fixture"], comparison_action["card"], comparison_action["outcome"],
                comparison_action["input_witness"])
        ready = action["input_ready_ms"]
        published_ready, published_fade = original[aid]
        delta = ready - published_ready
        fade_delta = action["last_fade_ms"] - published_fade
        match = abs(delta) <= FRAME_MS
        same += int(match)
        rows.append(table_row(aid, f"{published_ready:.1f}", f"{live[aid]['input_ready_ms']:.1f}",
                              f"{control[aid]['input_ready_ms']:.1f}", f"{ready:.1f}", f"{delta:+.1f}",
                              f"{fade_delta:+.1f}", f"{delta - fade_delta:+.1f}", "Yes" if match else "No"))
    return "\n".join(rows) + f"\n\n**{same}/10** matched the published fel-19 result within {FRAME_MS:.2f} ms.\n"


if __name__ == "__main__":
    rows = actions("timeline.json")
    baseline = actions("fel19-live.json")
    fixed_control = actions("fel19-fixed.json")
    (HERE / "census.md").write_text(render(rows, read("sites.json")))
    (WORK / "agreement.md").write_text(comparison(rows, baseline, fixed_control))
    print("FEL21 REPORT PASS actions=10 outcomes=10")
