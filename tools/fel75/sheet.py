#!/usr/bin/env python3
"""Build the census strips, four group sheets and the renderer report."""

import argparse
import json
from pathlib import Path
import sys

from PIL import Image, ImageDraw

from measure import measure

GROUPS = ("hero", "enemies", "bespoke", "crowd-floors")
SIZE = (1920, 1080)
CROP = (480, 360)
SCALE = 2
OFFSETS = tuple(range(-6, 15, 2))
LABEL_HEIGHT = 22
OBJECTS = ("target body", "attacker body", "health bars", "intent chips", "damage numbers", "hit flash")
REVIEW_FIELDS = (*OBJECTS, "occluder", "sprite edge", "tile edge", "facing", "strike timing", "notes")
STRIP_SIZE = (CROP[0] * SCALE * len(OFFSETS), CROP[1] * SCALE)


def _label(row):
    motion = f"/{row['motion']}" if row["motion"] else ""
    return (
        f"{row['strike_id']} | {row['kind']}{motion} | {row['element']} | "
        f"{row['facing']}/{row['mirror']} | {row['biome']}"
    )


def build_strip(root, row):
    contact = row["contact_frame"]
    numbers = [contact + offset for offset in OFFSETS]
    if row["strip_frames"] != numbers or tuple(row["crop_box"][2:]) != CROP:
        raise ValueError(f"{row['strike_id']}: unexpected strip frames or crop")
    frames = {entry["frame"]: entry for entry in row["frames"]}
    with Image.open(root / row["contact_image"]) as contact_image:
        if contact_image.size != SIZE:
            raise ValueError(f"{row['strike_id']}: contact image is not 1920×1080")
        x, y, w, h = row["crop_box"]
        contact_crop = contact_image.crop((x, y, x + w, y + h)).convert("RGB")
    strip = Image.new("RGB", STRIP_SIZE)
    for column, frame in enumerate(numbers):
        with Image.open(root / frames[frame]["image"]) as image:
            tile = image.convert("RGB")
        if tile.size != CROP or (frame == contact and tile.tobytes() != contact_crop.tobytes()):
            raise ValueError(f"{row['strike_id']}: invalid crop at frame {frame}")
        enlarged = tile.resize((CROP[0] * SCALE, CROP[1] * SCALE), Image.Resampling.NEAREST)
        strip.paste(enlarged, (column * enlarged.width, 0))
    strip.save(root / row["strip_image"])


def build_geometry_witness(root, row):
    frames = {sample["frame"]: sample for sample in row["frames"]}
    with Image.open(root / frames[row["contact_frame"]]["image"]) as source:
        image = source.convert("RGB")
    x, y = row["crop_box"][:2]
    ink = ImageDraw.Draw(image)
    for diamond in row.get("nearby_floor_tiles", []):
        points = [(px - x, py - y) for px, py in diamond]
        ink.line([*points, points[0]], fill="#7bced1")
    objects = row["object_rects"]
    groups = (
        (objects["bodies"].values(), "#f7e292"),
        (objects["health_bars"].values(), "#9de894"),
        (objects["intent_chips"].values(), "#da9bec"),
        (objects["damage_numbers"], "#f2a693"),
    )
    for boxes, color in groups:
        for left, top, w, h in boxes:
            ink.rectangle((left - x, top - y, left + w - x, top + h - y), outline=color)
    path = Path(row["strike_id"]) / "contact-geometry.png"
    image.save(root / path)
    row["geometry_image"] = path.as_posix()


def build_sheet(root, group, rows):
    if not rows:
        return
    row_height = STRIP_SIZE[1] + LABEL_HEIGHT
    sheet = Image.new("RGB", (STRIP_SIZE[0], row_height * len(rows)), "#181818")
    ink = ImageDraw.Draw(sheet)
    for index, row in enumerate(rows):
        y = index * row_height
        ink.text((8, y + 4), _label(row), fill="white")
        for column, offset in enumerate(OFFSETS):
            ink.text((column * CROP[0] * SCALE + 730, y + 4), f"{offset:+d}", fill="white")
        with Image.open(root / row["strip_image"]) as strip:
            sheet.paste(strip, (0, y + LABEL_HEIGHT))
    sheet.save(root / f"{group}.png")


def _metric(metrics, key):
    value = metrics.get(key)
    return "—" if value is None else f"{value:.3f}".rstrip("0").rstrip(".")


def _depth(result, review, key):
    if review.get(key):
        return review[key]
    observations = result.get("overlap_frames", {}).get(key, {})
    intersecting = [(frame, sample) for frame, sample in observations.items() if sample["bounds_count"]]
    if not observations:
        return "No displayed bounds in paired trail frames" if result.get("overlap_frames") else "Pending pixel review"
    if not intersecting:
        return "No measured intersection with foreground pixels inside bounds"
    frame, sample = max(intersecting, key=lambda pair: pair[1]["bounds_count"])
    return (f"Frame {frame}, {sample['visible_count']}/{sample['bounds_count']} trail pixels visible "
            "in foreground bounds. Depth pending.")


def render_report(root, rows):
    review_path = root / "review.json"
    if not review_path.exists():
        review_path.write_text(json.dumps({
            row["strike_id"]: {**dict.fromkeys(REVIEW_FIELDS, ""), "flags": []} for row in rows
        }, indent=2) + "\n")
    review = json.loads(review_path.read_text())
    lines = [
        "# Melee strike census", "",
        "Native 1920×1080 at 60 fps, 100% UI scale, cel look all. Frame numbers are local to a strike.",
        "Screen-pixel dimensions and linear relative luminance use the method in the source report.",
        "A dash means unavailable. Pending depth or clipping entries require the comparison or full-frame review.", "",
        "| Strike | Contact | Length × width (px) | Visible frames | Trail mean / peak | Floor mean / peak | Δ mean / peak | Flags |",
        "| --- | ---: | --- | --- | --- | --- | --- | --- |",
    ]
    for row in rows:
        result = row["measurement"]
        metrics = result.get("contact") or {}
        num = row["contact_frame"]
        frames = ", ".join(map(str, result["visible_frames"])) or "—"
        pair = lambda mean, peak: f"{_metric(metrics, mean)} / {_metric(metrics, peak)}"
        confirmed = review.get(row["strike_id"], {}).get("flags", [])
        flags = ", ".join([*result["flags"], *confirmed]) or "—"
        link = f"[{row['strike_id']}](#{row['strike_id']})"
        lines.append(
            f"| {link} | {num} | {_metric(metrics, 'length_px')} × {_metric(metrics, 'width_px')} | {frames}"
            f" | {pair('mean_luminance', 'peak_luminance')} | {pair('mean_floor_luminance', 'peak_floor_luminance')}"
            f" | {pair('mean_delta', 'peak_delta')} | {flags} |"
        )
    for row in rows:
        result = row["measurement"]
        name = row["strike_id"]
        notes = review.get(name, {})
        lines += ["", f"## {name}", "", _label(row), "", result["status"], "",
                  f"[Full contact]({row['contact_image']}) · [Frame strip]({row['strip_image']})"
                  f" · [Contact geometry]({row['geometry_image']})"]
        if result.get("comparison_image"):
            lines[-1] += f" · [Pixel comparison]({result['comparison_image']})"
        if result.get("visible_offsets"):
            offsets = result["visible_offsets"]
            lines += ["", f"Visible offset range {min(offsets):+d} through {max(offsets):+d} frames from contact."]
        if result.get("unmatched_frames"):
            lines += ["", f"Unmatched frames {', '.join(map(str, result['unmatched_frames']))}."]
        if row["target_anchor"]:
            lines += ["", "The displayed streak resolved to the target anchor."]
        if row["occluder"]:
            lines += ["", f"Foreground witness {row['occluder']}. {_depth(result, notes, 'occluder')}"]
        lines += ["", "| Contact overlap | Observation |", "| --- | --- |"]
        for item in OBJECTS:
            lines.append(f"| {item} | {_depth(result, notes, item)} |")
        for item in ("sprite edge", "tile edge", "facing", "strike timing"):
            lines.append(f"| {item} | {notes.get(item) or 'Pending pixel review'} |")
        if notes.get("notes"):
            lines += ["", notes["notes"]]
    (root / "report.md").write_text("\n".join(lines) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("capture_dir", type=Path)
    args = parser.parse_args()
    root = args.capture_dir
    capture = json.loads((root / "manifest.json").read_text())
    if not capture["native"] or capture["errors"]:
        raise ValueError("Sheets require a successful native capture")
    if capture["fps"] != 60 or tuple(capture["size"]) != SIZE or capture["ui_scale"] != 1.0:
        raise ValueError("Expected 60 fps at 1920×1080 and 100% UI scale")
    rows = capture["strikes"]
    for row in rows:
        build_strip(root, row)
        build_geometry_witness(root, row)
        result = measure(root, row)
        row["measurement"] = result
        frames = result["visible_frames"]
        row["first_draw_frame"] = min(frames, default=None)
        row["last_draw_frame"] = max(frames, default=None)
    for group in GROUPS:
        build_sheet(root, group, [row for row in rows if row["group"] == group])
    render_report(root, rows)
    (root / "manifest.json").write_text(json.dumps(capture, indent=2) + "\n")
    print(f"FEL75 SHEETS PASS: {len(rows)} strips | {root / 'report.md'}")


if __name__ == "__main__":
    try:
        main()
    except (KeyError, OSError, ValueError) as error:
        sys.exit(f"FEL75 SHEETS ERROR: {error}")
