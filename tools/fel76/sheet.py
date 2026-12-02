#!/usr/bin/env python3
"""Render the fel-75 census outputs and assemble the director's before/after sheet."""

import importlib.util
import json
from pathlib import Path
import sys

from PIL import Image, ImageDraw

BEFORE = Path("/private/tmp/labyrinth_codex/fel75-native")
OFFSETS = (-4, -2, 0, 2, 4, 6)
CASES = ("crawler-rake", "reduced-sweep", "reaver-sweep", "sword-front", "stab",
         "heavy", "guardian-rake", "wing-rake", "warden-sweep", "hound-sweep")
CROP_SIZE = (480, 360)
LABEL_HEIGHT = 20


def _run_census_sheet():
    path = Path(__file__).resolve().parents[1] / "fel75" / "sheet.py"
    spec = importlib.util.spec_from_file_location("fel75_sheet", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    # The fel-75 report and sheets consume this directory's measure.py.
    module.main()


def _before_after(root):
    width, height = CROP_SIZE
    row_height = height + LABEL_HEIGHT
    canvas = Image.new("RGB", (len(OFFSETS) * width, len(CASES) * 2 * row_height))
    draw = ImageDraw.Draw(canvas)
    for index, case in enumerate(CASES):
        for row, (source, label) in enumerate(((BEFORE, "Before"), (root, "After"))):
            y = (index * 2 + row) * row_height
            for column, offset in enumerate(OFFSETS):
                x = column * width
                path = source / case / f"frame-{offset:+04d}.png"
                with Image.open(path) as frame:
                    if frame.size != CROP_SIZE:
                        raise ValueError(f"Expected native crop {CROP_SIZE} at {path}")
                    canvas.paste(frame, (x, y + LABEL_HEIGHT))
                draw.text((x + 5, y + 3), f"{case} | {label} | {offset:+04d}", fill="white")
    canvas.save(root / "before-after.png")


def _proof(root):
    rows = json.loads((root / "manifest.json").read_text())["strikes"]
    lines = ["Pixel extents include contact glints and reduced-motion steel. These effects can extend below the trail's knee line. The trail also keeps its full extent if the knee clip would erase it.", "",
             "| Strike | Visible offsets (first to last) | Lowest isolated pixel edge y | Knee y at that frame | Max pixels below knee | Kind drawn | Unmatched frames |",
             "| --- | --- | ---: | ---: | ---: | --- | ---: |"]

    def px(number):
        return "—" if number is None else f"{number:.2f}"

    for row in rows:
        result = row["measurement"]
        frames = result.get("visible_offsets", [])
        misses = len(result.get("unmatched_frames", []))
        span = f"{min(frames):+d} to {max(frames):+d}" if frames else "None measured"
        kind = ", ".join(result.get("kinds_drawn", [])) or "—"
        lines.append(f"| {row['strike_id']} | {span} | {px(result.get('lowest_trail_edge_y'))} | "
                     f"{px(result.get('knee_y_at_lowest_trail'))} | {px(result.get('max_below_knee_px'))} | "
                     f"{kind} | {misses} |")
    (root / "strike-proof.md").write_text("\n".join(lines) + "\n")
    print(f"FEL76 BEFORE/AFTER PASS: {len(CASES)} strikes | {root / 'before-after.png'}")
    print(f"FEL76 STRIKE PROOF: {len(rows)} rows | {root / 'strike-proof.md'}")


if __name__ == "__main__":
    try:
        _run_census_sheet()
        root = Path(sys.argv[1])
        _before_after(root)
        _proof(root)
    except (KeyError, OSError, ValueError) as error:
        sys.exit(f"FEL76 SHEETS ERROR: {error}")
