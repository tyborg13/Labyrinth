#!/usr/bin/env python3
"""Build the forced-movement strips, group sheets and frame report."""

import argparse
import json
import math
from pathlib import Path
from statistics import mean

from PIL import Image, ImageDraw

GROUPS = ("hero-cards", "chains", "board", "enemies", "large", "reduced-motion")
SIZE = (1920, 1080)
CROP = (560, 400)
SCALE = 2
PRE = 4
POST = 16
STEP = 2
LABEL_HEIGHT = 24
MAX_DELAY = 3
HUD_DRIFT_PX = 2.0
OVERSHOOT_FRACTION = 0.02
FEEDBACK = ("hit_flash", "damage_number", "shake", "impact_effect")
IMPACT_CUES = ("push.collision", "trap.trigger", "surface.fire", "surface.ice",
               "surface.electric", "crate.hit", "crate.break")
REVIEW = (*FEEDBACK, "second_frame", "occlusion", "notes")


def label(row):
    return (f"{row['case_id']} | {row['kind']} | {row['distance']}/{row['requested_distance']} tiles"
            f" | {row['stop']} | {row['biome']}")


def build_strip(root, row):
    last = row["rest_frame"] + POST
    frames = list(range(row["start_frame"] - PRE, last + 1, STEP))
    crops = row["crop_images"]
    if row["strip_frames"] != frames or tuple(row["crop_box"][2:]) != CROP:
        raise ValueError(f"{row['case_id']}: invalid strip range or crop box")
    with Image.open(root / row["impact_image"]) as image:
        if image.size != SIZE:
            raise ValueError(f"{row['case_id']}: impact image is not 1920x1080")
        x, y, width, height = row["crop_box"]
        full_crop = image.crop((x, y, x + width, y + height)).convert("RGB")
    with Image.open(root / crops[str(row["impact_frame"])]) as contact:
        if full_crop.tobytes() != contact.convert("RGB").tobytes():
            raise ValueError(f"{row['case_id']}: impact frame and crop differ")
    tile_width, tile_height = (dimension * SCALE for dimension in CROP)
    with Image.new("RGB", (tile_width * len(frames), tile_height)) as strip:
        for column, frame in enumerate(frames):
            with Image.open(root / crops[str(frame)]) as crop:
                if crop.size != CROP:
                    raise ValueError(f"{row['case_id']}: wrong crop size for frame {frame}")
                strip.paste(crop.convert("RGB").resize((tile_width, tile_height), Image.Resampling.NEAREST),
                            (column * tile_width, 0))
        strip.save(root / row["strip_image"])


def build_sheet(root, group, rows):
    if not rows:
        return
    tile_width, tile_height = (dimension * SCALE for dimension in CROP)
    row_height = tile_height + LABEL_HEIGHT
    width = tile_width * max(len(row["strip_frames"]) for row in rows)
    with Image.new("RGB", (width, row_height * len(rows)), "#181818") as sheet:
        ink = ImageDraw.Draw(sheet)
        for index, row in enumerate(rows):
            y = index * row_height
            ink.text((8, y + 6), label(row), fill="white")
            for column, frame in enumerate(row["strip_frames"]):
                offset = frame - row["impact_frame"]
                ink.text((column * tile_width + tile_width - 130, y + 6),
                         f"Frame {frame} ({offset:+d})", fill="white")
            with Image.open(root / row["strip_image"]) as strip:
                sheet.paste(strip, (0, y + LABEL_HEIGHT))
        sheet.save(root / f"{group}.png")


def motion_shape(row):
    if row.get("clock", {}).get("contact_frame") is not None:
        return "linear travel, quarter-tile contact bump and return"
    if not row["distance"]:
        return "blocked in place"
    start, rest = row["start_frame"], row["rest_frame"]
    if start == rest:
        return "one-frame relocation"
    ax, ay = row["from_world"]
    bx, by = row["to_world"]
    dx, dy = bx - ax, by - ay
    square = dx * dx + dy * dy
    positions = []
    for frame in row["frames"][start:rest + 1]:
        if frame["world"]:
            x, y = frame["world"]
            positions.append((frame["frame"], ((x - ax) * dx + (y - ay) * dy) / square))
    if any(progress > 1 + OVERSHOOT_FRACTION for _, progress in positions):
        return "overshoot"
    if len({round(progress, 3) for _, progress in positions if 0 < progress < 1}) < 2:
        return "too few in-flight positions to fit easing"
    errors = {"linear": [], "ease-out": [], "ease-in": [], "ease-in-out": []}
    lead = start if row.get("clock") and row["case_id"] != "gust" else start - 1
    for frame, observed in positions:
        t = (frame - lead) / (rest - lead)
        models = (t, 1 - (1 - t) ** 3, t * t, t * t * (3 - 2 * t))
        for curve, expected in zip(errors, models):
            errors[curve].append((observed - expected) ** 2)
    winner = min(errors, key=lambda curve: mean(errors[curve]))
    return f"{winner} closest (position RMSE {math.sqrt(mean(errors[winner])):.3f} of path)"


def _flight(row):
    start, rest = row["start_frame"], row["rest_frame"]
    return row["frames"][start - 1:rest + 1]


def _offsets(geometry, field):
    x, y = geometry["center"]
    return [(rect[0] + rect[2] / 2 - x, rect[1] + rect[3] / 2 - y)
            for rect in geometry.get(field, [])]


def hud_motion(row, field):
    samples = [(frame["frame"], _offsets(frame["geometry"], field))
               for frame in _flight(row) if frame["geometry"]]
    if not any(rects for _, rects in samples):
        if field == "health" and any(frame["geometry"].get("fixed_health") for frame in _flight(row)):
            return "fixed boss health overlay", False
        return "not present in sampled board layout", False
    if not row["distance"]:
        return "no travel", False
    if len(samples) != len(_flight(row)) or any(not rects for _, rects in samples):
        return "visibility changed. Review the frames", True
    base = samples[0][1]
    if any(len(rects) != len(base) for _, rects in samples):
        return "chip count changed. Review the frames", True
    options = [(math.dist(a, b), frame) for frame, rects in samples for a, b in zip(base, rects)]
    drift, frame = max(options)
    return (f"tracks body within {drift:.1f}px" if drift <= HUD_DRIFT_PX else
            f"relative offset changes by {drift:.1f}px at frame {frame}", drift > HUD_DRIFT_PX)


def analysed_spans(row, review):
    for key in FEEDBACK:
        override = review.get(key)
        if override == "absent":
            yield key, None, "pixel review"
        elif isinstance(override, list) and len(override) == 2:
            if not all(str(frame) in row.get("crop_images", {}) for frame in override):
                raise ValueError(f"{row['case_id']}: {key} review references an unavailable crop")
            if override[1] < override[0]:
                raise ValueError(f"{row['case_id']}: {key} review is in reverse order")
            yield key, override, "pixel review"
        else:
            yield key, row[key], row["feedback_basis"]


def _sound_lines(row, impact):
    sounds = row["sounds"]
    if isinstance(sounds, str):
        return [f"- Sound onset {sounds}."], []
    played = [s for s in sounds if s["result"] == "played" and s["frame"] is not None]
    suppressed = [s for s in sounds if s["result"] != "played"]
    lines = []
    if played:
        cues = ", ".join(f"`{s['cue']}` {s['frame']} ({s['frame'] - impact:+d})" for s in played)
        lines.append(f"- Sound play calls and impact offsets {cues}.")
    else:
        lines.append("- No play calls recorded from the cue bank in this window.")
    if suppressed:
        cues = ", ".join(f"`{s['cue']}` {s['result']}" for s in suppressed)
        lines.append(f"- Requests without playback {cues}.")
    flags = [f"{s['cue']} sound onset is {s['frame'] - impact:+d} frames from impact"
             for s in played if (s["cue"] in IMPACT_CUES or s["cue"].startswith(("hit.", "spell.")))
             and not 0 <= s["frame"] - impact <= MAX_DELAY]
    return lines, flags


def case_report(row, review, native):
    start, impact, rest = (row[key] for key in ("start_frame", "impact_frame", "rest_frame"))
    lines = [f"### {row['case_id']}", "",
             f"{row['source']} `{row['source_id']}` · {row['mover']} ({row['mover_type']}) · {label(row)}", "",
             f"Start **{start}**, impact/landing **{impact}**, rest **{rest}**. "
             f"Travel **{rest - start}** frame intervals. Observed path shape: {motion_shape(row)}.", ""]
    if native:
        lines += [f"[Impact frame]({row['impact_image']}) · [Strip]({row['strip_image']})", ""]
        depth = row.get("round1", {}).get("depth", {})
        final_crop = row.get("crop_images", {}).get(str(depth.get("last_frame", "")))
        if final_crop:
            lines += [f"[Final standing frame]({final_crop})", ""]
    flags = []
    clock = row.get("clock")
    if clock:
        contact = clock["contact_frame"]
        lines.append(f"- Measured travel {clock['travel_frames']} frames, expected {clock['expected_travel_frames']} for the new clock. "
                     f"Contact peak {contact}, bump {clock['bump_tiles']:.3f} tile.")
        lines.append(f"- Collision event / flash / number / cue / camera at "
                     f"{clock['collision_feedback_frame']} / {clock['collision_flash_frame']} / "
                     f"{clock['collision_number_frame']} / {clock['collision_cue_frame']} / {clock['collision_camera_frame']}. "
                     f"Slide cue {clock['slide_cue_frame']}, Blink cue {clock['blink_cue_frame']}.")
        drift = ", ".join(f"{key} {value:.2f} px" for key, value in clock["hud_offset_change_px"].items())
        lines.append(f"- HUD offset changes during travel {drift}. Slide render submissions {clock['slide_render_calls']}, extra {clock['extra_render_calls']}.")
        if "dependent_contact_frame" in clock:
            waypoint = f" via waypoint at {clock['waypoint_frame']}" if "waypoint_frame" in clock else ""
            lines.append(f"- Dependent mover contacts at {clock['dependent_contact_frame']}{waypoint}.")
        flags.extend(clock["issues"])
    lines.extend(review_findings(row.get("round1", {})))
    spans = list(analysed_spans(row, review))
    for key, span, basis in spans:
        detail = "none observed" if span is None else f"{span[0]}–{span[1]} (onset {span[0] - impact:+d})"
        lines.append(f"- {key.replace('_', ' ').capitalize()} {detail} · {basis}.")
        if span is not None and not 0 <= span[0] - impact <= MAX_DELAY:
            flags.append(f"{key.replace('_', ' ')} onset is {span[0] - impact:+d} frames from impact")
    sound_lines, sound_flags = _sound_lines(row, impact)
    lines.extend(sound_lines)
    flags.extend(sound_flags)
    if row["collision"] and not any(span for _, span, _ in spans):
        flags.append("no hit flash, damage number, shake or impact effect observed at Collision")
    if row["chain"]:
        second = review.get("second_frame")
        if second is None:
            second = row["second_frame"]
        if second is not None:
            gap = second - impact
            lines.append(f"- Chain second event starts at {second}, gap {gap:+d} frames from first impact.")
            if second < impact or second > impact + 1:
                flags.append("chain second event is outside contact +0/+1")
        else:
            lines.append("- Chain second presentation boundary was not observed.")
            flags.append("chain timing unavailable")
    for field in ("health", "block", "intent", "callout", "status"):
        motion, changed = hud_motion(row, field)
        lines.append(f"- {field.capitalize()} HUD {motion}.")
        if changed:
            flags.append(f"{field} HUD placement or visibility changed during the move")
    candidates = sorted({key for frame in _flight(row)[1:-1]
                         for key in frame["geometry"].get("body_overlap_candidates", [])})
    if review.get("occlusion"):
        lines.append(f"- Body layering from pixel review: {review['occlusion']}")
    elif rest <= start:
        lines.append("- Body layering has no intermediate flight frame.")
    elif candidates:
        lines.append(f"- Body overlap candidates from draw order: {', '.join(candidates)}. Pixel review pending.")
    else:
        lines.append("- Body layering pending pixel review. No foreground actor bounds intersect in flight.")
    lines += ["", "**Flagged for review** " + (". ".join(flags) + "." if flags else "None from the sampled signals.")]
    if review.get("notes"):
        lines += ["", str(review["notes"])]
    return lines + [""]


def review_findings(review):
    lines = []
    for key, trace in review.get("alpha", {}).items():
        if not trace["values"]:
            continue
        last = trace["first"] + len(trace["values"]) - 1
        lines.append(f"- Occlusion reveal alpha for `{key}` on frames {trace['first']}–{last} "
                     f"ranges from {min(trace['values']):.3f} to {max(trace['values']):.3f}.")
        if trace.get("recovery", {}).get("advances"):
            lines.append(f"  Recovery advanced on {trace['recovery']['advances']} frames.")
    if "depth" in review:
        depth = review["depth"]
        for label, sample in (("Rest", depth["rest"]), (f"Final frame {depth['last_frame']}", depth["last"])):
            if sample:
                lines.append(f"- {label} body host {sample['host']}, canvas order {sample['body_order']}, "
                             f"x-ray alpha {sample['xray_alpha']:.3f}.")
    if "intent_callout_frames" in review:
        frames = review["intent_callout_frames"]
        lines.append(f"- Frames with visible intent callouts {', '.join(sorted(frames, key=int)) if frames else 'none'}.")
    if "trap_frame" in review:
        lines.append(f"- The Air trap triggers on frame {review['trap_frame']}.")
    if "contacts" in review:
        lines.append(f"- Yoke bump starts {review['starts']}. Contacts {review['contacts']}.")
    if "blast_frames" in review:
        lines.append(f"- Keg blast frames {review['blast_frames']}. Visible center stamps {review['blast_center_frames']}. "
                     f"First terrain loss {review['first_terrain_loss']}.")
    if "rubble_frame" in review:
        lines.append(f"- Millstone Rubble appears on frame {review['rubble_frame']}.")
    if review.get("hud_build"):
        frames = review["hud_build"]
        calls = sum(frame["calls"] for frame in frames)
        elapsed = sum(frame["usec"] for frame in frames)
        lines.append(f"- Crowded push HUD work over {len(frames)} frames used {calls} submissions "
                     f"and averaged {elapsed / len(frames):.1f} µs per frame.")
    return lines


def build_report(root, manifest):
    review_path = root / "review.json"
    review = json.loads(review_path.read_text()) if review_path.exists() else {}
    if manifest["native"] and not review_path.exists():
        review_path.write_text(json.dumps({row["case_id"]: dict.fromkeys(REVIEW) for row in manifest["cases"]},
                                          indent=2) + "\n")
    rows = manifest["cases"]
    source = Path(__file__).with_name("report.md")
    lines = ["# Forced movement frame report", "",
             "Real-time 1920×1080 frame measurements." if manifest.get("realtime") else
             "Native 1920×1080 frame evidence." if manifest["native"] else
             "Headless presentation observations. Frame indices are local to each take.",
             "", "See tools/fel77/report.md in the task worktree for the inventory and capture method."
             if root.resolve() != source.parent.resolve() else "",
             "", "Spans use first and last sampled frames. Offsets are relative to impact.", ""]
    for group in GROUPS:
        grouped = [row for row in rows if row["group"] == group]
        if not grouped:
            continue
        lines += [f"## {group}", ""]
        if manifest["native"]:
            lines += [f"[Contact sheet]({group}.png)", ""]
        for row in grouped:
            lines.extend(case_report(row, review.get(row["case_id"], {}), manifest["native"]))
    (root / "report.md").write_text("\n".join(lines))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="capture directory with manifest.json")
    args = parser.parse_args()
    root = args.output
    manifest = json.loads((root / "manifest.json").read_text())
    rows = manifest["cases"]
    if not rows:
        raise ValueError("Capture manifest is incomplete")
    if tuple(manifest["size"]) != SIZE or manifest["ui_scale"] != 1.0 or manifest["fps"] != 60:
        raise ValueError("Capture requires 1920x1080, 100% UI scale and 60 fps")
    if manifest["native"]:
        for row in rows:
            build_strip(root, row)
        for group in GROUPS:
            build_sheet(root, group, [row for row in rows if row["group"] == group])
    build_report(root, manifest)
    print(f"FEL77 REPORT {len(rows)} cases | {root / 'report.md'}")


if __name__ == "__main__":
    main()
