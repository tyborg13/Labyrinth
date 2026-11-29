#!/usr/bin/env python3
"""Build fel-18 evidence from one batch and merge the full matrix."""

import argparse
import json
import math
import os
import shutil
import subprocess
from collections import defaultdict
from pathlib import Path

from measure import FPS, HEIGHT, WIDTH, findings, latency_summary

STRIP_FRAMES = 6
STRIP_LEAD = 3
STRIP_ZOOM = 2
CROP_PADDING = 8
INTERACTIONS = {
    "sweep": "Pointer sweep",
    "select-aim": "Select and aim",
    "drag": "Drag, release and cancel",
    "untargeted": "Self and tile-area plays",
    "turn-edges": "Turn edges",
    "controller": "Steam Deck controller",
}


def read(path):
    return json.loads(path.read_text())


def write(path, data):
    temporary = path.with_suffix(path.suffix + ".tmp")
    temporary.write_text(data)
    temporary.replace(path)


def case_key(case):
    return case["fight"], case["size"], case["interaction"]


def frame_pattern(path):
    return str(path / "frames" / "%06d.png")


def ffmpeg(*args):
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", *map(str, args)], check=True)


def inspect_video(path, count):
    raw = subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0", "-show_streams", "-of", "json", str(path),
    ])
    streams = json.loads(raw)["streams"]
    if len(streams) != 1:
        raise ValueError(f"{path}: expected one video stream")
    info = streams[0]
    if (info["width"], info["height"], info["avg_frame_rate"], int(info["nb_frames"])) != (WIDTH, HEIGHT, f"{FPS}/1", count):
        raise ValueError(f"{path}: video geometry, FPS or sample count mismatch")


def crop_for(frames, cards):
    rects = [c["rect"] for f in frames for c in f["cards"] if c["id"] in cards]
    if not rects:
        return 0, 0, WIDTH, HEIGHT
    left = max(0, min(WIDTH - 1, math.floor(min(r[0] for r in rects)) - CROP_PADDING))
    top = max(0, min(HEIGHT - 1, math.floor(min(r[1] for r in rects)) - CROP_PADDING))
    right = min(WIDTH, max(left + 1, math.ceil(max(r[0] + r[2] for r in rects)) + CROP_PADDING))
    bottom = min(HEIGHT, max(top + 1, math.ceil(max(r[1] + r[3] for r in rects)) + CROP_PADDING))
    return left, top, right - left, bottom - top


def render_evidence(directory, trace, hits):
    frames = trace["frames"]
    expected = {f"{i:06d}.png" for i in range(len(frames))}
    if {p.name for p in (directory / "frames").glob("*.png")} != expected:
        raise ValueError(f"{directory}: renderer frames do not match trace frame indices")
    video = directory / "interaction.mp4"
    ffmpeg("-framerate", FPS, "-i", frame_pattern(directory), "-c:v", "libx264", "-pix_fmt", "yuv420p",
           "-movflags", "+faststart", video)
    inspect_video(video, len(frames))
    strips = directory / "strips"
    strips.mkdir(exist_ok=True)
    emitted = {}
    for hit in hits:
        first, last = hit["bounds"]
        if last - first + 1 < STRIP_FRAMES:
            raise ValueError(f"{directory}: insufficient evidence frames in {hit['segment']}")
        start = max(first, min(hit["frame"] - STRIP_LEAD, last - STRIP_FRAMES + 1))
        x, y, width, height = crop_for(frames[start : start + STRIP_FRAMES], hit["cards"])
        key = (start, x, y, width, height)
        if key not in emitted:
            name = f"{start:06d}-{x}-{y}-{width}-{height}.png"
            path = strips / name
            filters = f"crop={width}:{height}:{x}:{y}:exact=1,scale=iw*{STRIP_ZOOM}:ih*{STRIP_ZOOM}:flags=neighbor,tile={STRIP_FRAMES}x1"
            ffmpeg("-start_number", start, "-framerate", FPS, "-i", frame_pattern(directory),
                   "-vf", filters, "-frames:v", 1, "-update", 1, path)
            if not path.is_file():
                raise ValueError(f"{path}: missing finding strip")
            emitted[key] = path
        hit["strip"] = str(emitted[key].relative_to(directory))
        hit["strip_first_frame"] = start
    return video.name


def batch(directory, headless):
    plan = read(directory / "plan.json")
    traces = [read(path) for path in sorted(directory.glob("*/trace.json"))]
    if not traces:
        raise ValueError(f"{directory}: no interaction traces")
    fight, size, _ = case_key(traces[0]["case"])
    expected = {case_key(case) for case in plan if (case["fight"], case["size"]) == (fight, size)}
    if {case_key(trace["case"]) for trace in traces} != expected or len(traces) != len(expected):
        raise ValueError(f"{directory}: sampled interaction matrix is incomplete")
    if not headless:
        manifest = read(directory / "visual-proof.json")
        screenshots = {Path(image["path"]).name for image in manifest["images"]}
        if not manifest["ok"] or any(f"{interaction}-proof.png" not in screenshots for _, _, interaction in expected):
            raise ValueError(f"{directory}: missing validated proof image for an interaction")
    output = {"hand": read(directory / "hand.json"), "cases": [], "headless": headless}
    for trace in traces:
        name = trace["case"]["interaction"]
        frames = trace["frames"]
        if [frame["frame"] for frame in frames] != list(range(len(frames))) or not frames[0]["cards"]:
            raise ValueError(f"{directory / name}: missing initial hand or nonconsecutive samples")
        hits, latencies = findings(trace)
        video = None if headless else render_evidence(directory / name, trace, hits)
        output["cases"].append({**trace["case"], "issues": trace["issues"], "frames": len(frames),
            "hits": hits, "latencies": latencies, "video": video,
            "turn_edges": turn_edges(trace) if name == "turn-edges" else [],
            "greyed": [e for e in trace["events"] if e["kind"] == "greyed witness"]})
    write(directory / "results.json", json.dumps(output, indent=2) + "\n")
    if not headless:
        for case in output["cases"]:
            shutil.rmtree(directory / case["interaction"] / "frames")
    hit_count = sum(len(case["hits"]) for case in output["cases"])
    print(f"FEL18 REPORT PASS fight={fight} hand={size} interactions={len(traces)} findings={hit_count}")


def turn_edges(trace):
    frames = trace["frames"]
    edges = []
    for event in trace["events"]:
        if event["kind"] != "pass":
            continue
        start = event["frame"]
        recorded = [f for f in frames[start:] if f["segment"] == event["segment"]]
        before, after = frames[start - 1], recorded[-1]
        edges.append({
            "segment": event["segment"], "frame": start, "end_frame": after["frame"],
            "start_hand": before["hand_size"], "end_hand": after["hand_size"],
            "turn_advanced": after["turn"] > before["turn"],
            "enemy_locked_frames": sum(f["locked"] and f["enemy_phase"] for f in recorded),
            "cached_hand_frames": sum(f["lock_cache"] for f in recorded),
            "draw_cards": after["draw_revision"] - before["draw_revision"],
            "discard_change": after["discard_size"] - before["discard_size"],
        })
    return edges


def cell(value):
    return str(value).replace("|", r"\|").replace("\n", " ")


def row(*values):
    return "| " + " | ".join(map(cell, values)) + " |"


def summary_cells(values):
    return ("—" if value is None else value for value in latency_summary(values))


def link(path, report, label):
    return f"[{label}]({os.path.relpath(path, report.parent)})"


def census(directory, report):
    cases, hands = [], []
    matrix = None
    for path in sorted(directory.glob("*/results.json")):
        batch_result = read(path)
        if batch_result["headless"]:
            raise ValueError("native census requires renderer evidence")
        batch_dir = path.parent
        batch_matrix = [case_key(c) for c in read(batch_dir / "plan.json")]
        if matrix is not None and matrix != batch_matrix:
            raise ValueError("batch plans disagree")
        matrix = batch_matrix
        group = batch_result["cases"]
        fight, size, _ = case_key(group[0])
        hands.append((fight, size, batch_result["hand"]))
        cases.extend((case, batch_dir / case["interaction"]) for case in group)
    keys = [case_key(c) for c, _ in cases]
    if not matrix or sorted(keys) != sorted(matrix) or len(set(keys)) != len(keys):
        raise ValueError("native census is missing planned cases")

    lines = ["# Hand feel census", "", f'{WIDTH}×{HEIGHT}, 100% UI scale, {FPS} fps. Frame numbers are zero-based within each interaction video.',
             "", "## Visibility ranking", "",
             "Rank = largest hit in threshold units × number of hits in the same interaction and finding type.",
             "Order overlap and face clipping use a 25% reference. Sweep flicker uses one return or two simultaneous lifts.",
             "", row("Interaction", "Finding", "Hits", "Peak", "Rank score"), row("---", "---", "---:", "---:", "---:")]
    ranking = defaultdict(list)
    for case, _ in cases:
        for hit in case["hits"]:
            ranking[(case["interaction"], hit["kind"])].append(hit)
    ranked = []
    for (interaction, kind), hits in ranking.items():
        peak = max(hits, key=lambda hit: hit["visibility"])
        ranked.append((len(hits) * peak["visibility"], interaction, kind, len(hits), peak))
    for score, interaction, kind, count, peak in sorted(ranked, key=lambda item: (-item[0], item[1], item[2])):
        lines.append(row(INTERACTIONS[interaction], kind, count, f"{peak['size']:.3g} {peak['unit']}", f"{score:.2f}"))

    for name, title in INTERACTIONS.items():
        lines.extend(["", f"## {title}", "", row("Fight", "Hand size", "Finding", "Card", "Frame", "Size", "Strip"),
                      row("---", "---:", "---", "---", "---:", "---:", "---")])
        for case, path in cases:
            if case["interaction"] != name:
                continue
            for hit in case["hits"]:
                detail = " / ".join(filter(None, [hit["segment"], hit["sweep"], hit["detail"]]))
                evidence = link(path / hit["strip"], report, f"6 frames from {hit['strip_first_frame']}")
                lines.append(row(case["fight"], case["size"], f"{hit['kind']} ({detail})", ", ".join(hit["cards"]),
                                 hit["frame"], f"{hit['size']:.3g} {hit['unit']}", evidence))
        if lines[-1].startswith("| ---"):
            lines.append(row("—", "—", "No threshold hits", "—", "—", "—", "—"))

    lines.extend(["", "## Latency", "", "Zero means the first frame rendered after injection. Missing responses are excluded from the median and maximum.",
                  "", row("Interaction", "Input", "Observed", "Missing", "Over 2 frames", "Median", "Max"),
                  row("---", "---", "---:", "---:", "---:", "---:", "---:")])
    latency_groups = defaultdict(list)
    for case, _ in cases:
        for latency in case["latencies"]:
            latency_groups[(case["interaction"], latency["kind"])].append(latency)
    for name in INTERACTIONS:
        grouped = [(kind, entries) for (interaction, kind), entries in latency_groups.items() if interaction == name]
        total = [latency for _, entries in grouped for latency in entries]
        if total:
            lines.append(row(INTERACTIONS[name], "All inputs", *summary_cells(total)))
        for kind, entries in sorted(grouped):
            lines.append(row(INTERACTIONS[name], kind, *summary_cells(entries)))

    lines.extend(["", "## Turn transitions", "",
                  "Discard change is measured after Pass. The discard-then-pass clip also shows a normal play into discard before Pass.",
                  "", row("Fight", "Starting size", "Segment", "Pass frame", "Turn advanced", "Hand before → after",
                          "Enemy lock frames", "Cached hand frames", "Drawn", "Discard change"),
                  row("---", "---:", "---", "---:", "---", "---", "---:", "---:", "---:", "---:")])
    for case, _ in cases:
        for turn in case["turn_edges"]:
            lines.append(row(case["fight"], case["size"], turn["segment"], turn["frame"],
                             "Yes" if turn["turn_advanced"] else "No", f"{turn['start_hand']} → {turn['end_hand']}",
                             turn["enemy_locked_frames"], turn["cached_hand_frames"], turn["draw_cards"], turn["discard_change"]))

    lines.extend(["", "## Greyed-card witnesses", "",
                  row("Fight", "Hand size", "Segment", "Cards"), row("---", "---:", "---", "---")])
    for case, _ in cases:
        for witness in case.get("greyed", []):
            lines.append(row(case["fight"], case["size"], witness["segment"], ", ".join(witness["cards"])))

    lines.extend(["", "## Coverage", ""])
    for case, _ in cases:
        lines.extend(f"- {issue}" for issue in case["issues"])
    lines.extend(["", "## Hands and media", "", row("Fight", "Hand size", "Setup", "Cards"), row("---", "---:", "---", "---")])
    for fight, size, hand in hands:
        setup = 'Inspection `--hand` from the fixture deck' if hand["override"] else "Original hand"
        lines.append(row(fight, size, setup, ", ".join(hand["hand"])))
    lines.append("")
    for case, path in cases:
        media = link(path / case["video"], report, "MP4")
        trace = link(path / "trace.json", report, "frame trace")
        lines.append(f"- {case['fight']}/{case['size']} {INTERACTIONS[case['interaction']]} · {media} · {trace}")
    write(report, "\n".join(lines) + "\n")
    print(f"FEL18 CENSUS PASS cases={len(cases)} report={report}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    one = commands.add_parser("batch")
    one.add_argument("directory", type=Path)
    one.add_argument("--headless", action="store_true")
    all_cases = commands.add_parser("census")
    all_cases.add_argument("directory", type=Path)
    all_cases.add_argument("report", type=Path)
    args = parser.parse_args()
    if args.command == "batch":
        batch(args.directory, args.headless)
    else:
        census(args.directory, args.report)


if __name__ == "__main__":
    main()
