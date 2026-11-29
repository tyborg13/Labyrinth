#!/usr/bin/env python3
"""Join raw hunt decisions, win/write observations, and durable analytics."""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
import re

DEFAULT_OUTPUT = Path("/private/tmp/labyrinth_codex/qa-144")
DIAGNOSTIC = re.compile(r"SCRIPT ERROR:|^ERROR:|^WARNING:|^Assertion failed|^Fatal error", re.I)


def read_trace(path):
    if not path.exists():
        return []
    lines = path.read_text().splitlines()
    try:
        return [json.loads(line) for line in lines]
    except json.JSONDecodeError:
        # A running or killed process can leave its final line incomplete.
        return [json.loads(line) for line in lines[:-1]]


def link(path, label, line=None):
    location = f"{path}:{line}" if line else str(path)
    return f"[{label}](<{location}>)"


def case_data(base):
    campaigns = {trace.parent.parent.name: (trace, read_trace(trace))
                 for trace in sorted(base.glob("*/seed-*/trace.jsonl"))}
    focused = {"/".join(trace.relative_to(base).parts): (trace, read_trace(trace))
               for trace in sorted(base.glob("*/*/cut-*.jsonl"))
               if trace.parents[1].name != "patch4-controls"}
    return campaigns, focused


def win_path(win):
    action = win.get("action", {})
    kind = action.get("kind", "unknown")
    step = win.get("last_enemy_action", {})
    if kind == "pass":
        route = "turn start" if step.get("meteorfall") else "enemy turn"
        if step.get("label"):
            route += f" ({step['label']})"
    elif kind == "hero_move" or "tile" in action:
        route = "hero move"
    elif kind == "begin_combat":
        route = "opening"
    elif kind == "unknown":
        route = "unobserved"
    else:
        route = "card"
    context = win["context"]
    room = context.get("room_metadata", {})
    boss = room.get("boss_id", "")
    if context.get("room_kind") in ("boss", "dragon"):
        route = f"dragon ({boss}) / {route}"
    if win.get("splits"):
        route += " / Ooze split"
    return route


def disk_label(state):
    if not state:
        return "unobserved"
    if not state.get("cleared") or not state.get("combat_empty"):
        return f"{state.get('mode')} / fight active"
    if state.get("reward"):
        reward = state["reward"]
        offer = ", ".join(reward.get("cards", [])) or reward.get("boss_id", "reward")
        intro = "intro pending" if reward.get("intro_pending") else "intro ready"
        return f"won / {offer} / {intro}"
    if state.get("pending_relics"):
        return "won / " + ", ".join(state["pending_relics"])
    return "won / " + str(state.get("mode"))


def victory_rows(campaigns, focused):
    yield "## Victory checkpoints"
    yield ""
    yield "| Seed / profile / decision | Section and room | Route | Rail held / portrait removal | VICTORY frames after final death | Saved | Death → write (ms) | First disk state |"
    yield "| --- | --- | --- | --- | ---: | --- | ---: | --- |"
    for name, (trace, events) in {**campaigns, **focused}.items():
        for line, event in enumerate(events, 1):
            if event["event"] != "qa144_victory":
                continue
            win = event["data"]
            c = win["context"]
            write = win["first_won_write"]
            end = write.get("end_us")
            death = win["death_us"]
            interval = f"{(end - death) / 1000:+.1f}" if end and death else "—"
            if name == "demo-pair" and write and death:
                interval = f"≤{(write['observed_us'] - death) / 1000:+.1f}"
            rail = "— / —"
            if death:
                rail = ("no" if win["rail_reflow"] else "yes") + " / " + ("yes" if win["portrait_removal"] else "no")
                if not win["rail_reference"]:
                    rail = "no prior slots sampled"
            frames = win["victory_frame"] - win["death_frame"] if death and win["victory_frame"] >= 0 else "—"
            target = f"{c.get('seed')} / {win.get('run')} / {win.get('decision')}"
            if name.startswith("patch4"):
                target += " (patch 4)"
            where = f"{c.get('section', 0) + 1} {c.get('room', win.get('room'))}"
            if "case" in c:
                where = c["case"]
            elif c.get("room_kind") not in (None, "combat"):
                where += f" ({c['room_kind']})"
            saved = str(write["saved"]).lower() if write else "unobserved"
            disk = disk_label(write.get("disk"))
            yield f"| {link(trace, target, line)} | {where} | {win_path(win)} | {rail} | {frames} | {saved} | {interval} | {disk} |"
    yield ""


def growth_rows(campaigns):
    yield "## Section growth"
    yield ""
    yield "| Run | Section / checkpoint | Decision | Nodes / orphans | Viewports / subviewports | Crawler rigs / death handoff | Trail layers / targets / cell drawings | Tile / self burst / shot slots | Texture bytes |"
    yield "| --- | --- | ---: | --- | --- | --- | --- | --- | ---: |"
    for name, (trace, events) in campaigns.items():
        if name.startswith("patch4"):
            continue
        for line, event in enumerate(events, 1):
            if event["event"] != "qa144_growth":
                continue
            row = event["data"]
            context = row["context"]
            pools = row["pools"]
            viewports = row["viewports"]
            label = f"{name} / {row['run']}"
            yield (f"| {link(trace, label, line)} | {context['section'] + 1} / {row['boundary']} | {context['decision']} "
                   f"| {row['nodes']} / {row['orphans']} | {viewports['viewports']} / {viewports['subviewports']} "
                   f"| {len(row['crawler_rigs'])} / {len(row['crawler_waiting'])} "
                   f"| {pools['trail_layers']} / {pools['trail_runs']} / {pools['trail_cell_layers']} "
                   f"| {pools['tile_burst']} / {pools['self_burst']} / {pools['shot']} | {row['texture_bytes']} |")
    yield ""


def demo_rows(campaigns):
    yield "## Demo outcomes"
    yield ""
    yield "| Campaign | Seed / profile | Decision | Motion | Outcome | Hearth | Panel observed / expected | Restart |"
    yield "| --- | --- | ---: | --- | --- | --- | --- | --- |"
    for name, (trace, events) in campaigns.items():
        if not name.startswith("demo"):
            continue
        context = {}
        wins = defaultdict(list)
        for line, event in enumerate(events, 1):
            row = event["data"]
            if event["event"] == "decision":
                context = row["context"]
            if event["event"] == "qa144_victory":
                wins[row["run"]].append(row["motion_reduced"])
            if event["event"] != "demo_run":
                continue
            _, profile, _, seed = row["run_id"].split(":")
            motion = wins[int(profile)]
            motion_label = "mixed" if len(set(motion)) > 1 else ("reduced" if motion and motion[0] else "normal")
            yield (f"| {link(trace, name, line)} | {seed} / {profile} | {context.get('decision', '—')} | {motion_label} "
                   f"| {row['outcome']} | {row['hearth']} | {row['shown']} / {row['expected']} | {row.get('exit')} |")
    yield ""


def reward_key(state):
    reward = dict(state.get("reward", {}))
    reward.pop("intro_pending", None)
    return reward, state.get("pending_relics"), state.get("guardian_reward")


def resume_rows(focused):
    yield "## Save and Continue"
    yield ""
    yield "| Revision / fixture | Seed / decision | Cut | Disk before action | Continue opened | Settled screen | Same reward as control |"
    yield "| --- | --- | --- | --- | --- | --- | --- |"
    traces = {trace: events for trace, events in focused.values()}
    for _, (trace, events) in focused.items():
        crossing = next((event for event in events if event["event"] in ("save_quit", "kill_now")), None)
        if not crossing:
            continue
        cut = crossing["data"]
        context = cut["context"]
        resume_path = trace.with_name("cut-continue.jsonl") if crossing["event"] == "kill_now" else trace
        resume_events = traces.get(resume_path, [])
        ready = next((event["data"] for event in resume_events if event["event"] == "continued_ready"), {})
        control_path = trace.parent.with_name(f"{context['case']}-control") / "cut-control.jsonl"
        control = next((event["data"] for event in traces.get(control_path, []) if event["event"] == "control_reward"), {})
        expected = control.get("screen")
        actual = ready.get("screen")
        match = "unverified" if not expected or not actual else ("yes" if reward_key(expected) == reward_key(actual) else "no")
        start = ready.get("initial", {}).get("mode", "unobserved")
        if ready:
            start += f" / VICTORY {'shown' if ready['victory_replayed'] else 'absent'} / {ready['death_frames']} death frames"
        point = f"{context['seed']} / {context['decision']}"
        label = f"{trace.parents[1].name} / {context['case']}"
        yield (f"| {link(trace, label)} | {point} | {context['cut']} | {disk_label(cut['disk'])} | "
               f"{link(resume_path, start)} | {disk_label(actual)} | {match} |")
    yield ""


def diagnostics(base):
    rows = defaultdict(list)
    paths = sorted(base.glob("*/seed-*/godot.log")) + sorted(base.glob("*/*/godot-*.log"))
    paths += [base / name for name in ("export.log", "pack-release/smoke/export.log",
                                     "pack-release/smoke/launch.log", "native-growth-parser.log")
              if (base / name).exists()]
    for path in paths:
        context = {"decision": 0}
        for number, line in enumerate(path.read_text(errors="replace").splitlines(), 1):
            if line.startswith(("RUN_HUNT_EVENT ", "QA144 {")):
                prefix = "RUN_HUNT_EVENT " if line.startswith("RUN_HUNT_EVENT ") else "QA144 "
                try:
                    data = json.loads(line[len(prefix):])["data"]
                    context = data.get("context", context)
                except (ValueError, KeyError):
                    continue
            if DIAGNOSTIC.search(line):
                rows[line].append({"path": str(path), "line": number, "context": context})
    return rows


def analytics_for(trace, events):
    rows = []
    for path in sorted((trace.parent / "analytics").glob("events-*.jsonl")):
        rows.extend(read_trace(path))
    events_by_type = Counter(row["event_type"] for row in rows)
    victory_receipts = [row["combat_id"] for row in rows if row["event_type"] == "combat_ended"
                        and row["payload"].get("outcome") == "victory"]
    paper_wins = [data["data"] for data in events if data["event"] == "qa144_victory"]
    by_combat = defaultdict(Counter)
    by_key = Counter()
    for row in rows:
        if row["combat_id"]:
            by_combat[row["combat_id"]][row["event_type"]] += 1
        if row["idempotency_key"]:
            by_key[row["idempotency_key"]] += 1
    return {
        "events": dict(events_by_type),
        "visible_wins": len(paper_wins),
        "victory_receipts": len(victory_receipts),
        "duplicate_victory_receipts": [key for key, count in Counter(victory_receipts).items() if count > 1],
        "duplicate_idempotency_keys": {key: count for key, count in by_key.items() if count > 1},
        "duplicate_reward_offers": [key for key, counts in by_combat.items() if counts["reward_offered"] > 1],
        "missing_visible_writes": [win["decision"] for win in paper_wins if not win["first_won_write"]],
        "win_writes_older_at_ready": [win["decision"] for win in paper_wins
            if not win["disk_at_ready"].get("cleared") or not win["disk_at_ready"].get("combat_empty")],
        "writes_after_win_that_look_older": [win["decision"] for win in paper_wins
            if any(not write["disk"].get("cleared") or not write["disk"].get("combat_empty")
                   for write in win["writes"] if write["end_us"] > win["first_won_write"].get("end_us", 10**20))],
        "followup_offer_changes": [win["decision"] for win in paper_wins
            if win["first_won_write"] and any(reward_key(state) != reward_key(win["first_won_write"]["disk"])
                for state in [win["disk_at_ready"], *(write["disk"] for write in win["writes"]
                    if write["saved"] and write["end_us"] >= win["first_won_write"]["end_us"])])],
        "failed_worker_writes": [win["decision"] for win in paper_wins
            if any(not write["saved"] and write["end_us"] >= win["opened_us"]
                   for write in win["writes"])],
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, default=DEFAULT_OUTPUT)
    args = parser.parse_args()
    base = args.output_dir.resolve()
    campaigns, focused = case_data(base)
    (base / "tables.md").write_text("\n".join([*demo_rows(campaigns), *victory_rows(campaigns, focused), *resume_rows(focused), *growth_rows(campaigns)]) + "\n")
    (base / "diagnostics.json").write_text(json.dumps(diagnostics(base), indent=2) + "\n")
    (base / "analytics-audit.json").write_text(json.dumps(
        {name: analytics_for(*pair) for name, pair in {**campaigns, **focused}.items()}, indent=2) + "\n")
    print(f"QA144 EVIDENCE campaigns={len(campaigns)} focused_traces={len(focused)}")


if __name__ == "__main__":
    main()
