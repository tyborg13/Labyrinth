#!/usr/bin/env python3
"""Build one browsable contact sheet per input group from half-size frames."""

import argparse
from collections import defaultdict
from html import escape
import json
from pathlib import Path
from PIL import Image

HALF_SIZE = (960, 540)


def strip(row, root):
    capture = row["capture"]
    end = capture["strip_last"]
    directory = capture.get("directory", row["tag"])
    path = root / directory
    samples = list(range(0, end + 1, capture["strip_stride"]))
    if samples and samples[-1] != end:
        samples.append(end)
    if not samples:
        # An unresolved gate still has diagnostic frames through the timeout.
        samples = sorted(map(int, capture["strip_frames"]))
    if any(str(frame) not in capture["strip_frames"] for frame in samples):
        raise ValueError(f"{row['tag']}: missing strip frames")
    samples = sorted(map(int, capture["strip_frames"]))
    title = f"{row['id']} · {row['board']} · repeat {row['repeat']}"
    pictures = []
    for frame in samples:
        filename = capture["strip_frames"][str(frame)]
        with Image.open(path / filename) as image:
            if image.size != HALF_SIZE:
                raise ValueError(f"{row['tag']}: {filename} is not 960×540")
        marks = [label for key, label in (("main_event", "main"), ("input_free", "free"))
                 if row.get(key) == frame]
        marks.extend(label for key, label in (
            ("response_frame", "follow-through response"), ("execute_frame", "buffered commit"),
            ("cancel_response_frame", "cancel"),
        ) if row.get("follow", {}).get(key) == frame)
        label = f"+{frame} frames" + (" · " + " · ".join(marks) if marks else "")
        pictures.append(
            f'<figure><a href="../{escape(directory)}/{escape(filename)}">'
            f'<img loading="lazy" src="../{escape(directory)}/{escape(filename)}" '
            f'width="{HALF_SIZE[0]}" height="{HALF_SIZE[1]}" alt="{escape(title)} at {label}"></a>'
            f'<figcaption>{label}</figcaption></figure>'
        )
    return f'<section id="{escape(row["tag"])}"><h2>{escape(title)}</h2><div class="strip" tabindex="0">' + "".join(pictures) + "</div></section>"


def write_sheets(root, manifest):
    if not manifest["native"]:
        raise ValueError("contact sheets require native framebuffer evidence")
    groups = defaultdict(list)
    for row in manifest["rows"]:
        if row.get("capture", {}).get("strip_frames"):
            groups[row["group"]].append(row)
    destination = root / "sheets"
    destination.mkdir(exist_ok=True)
    for group, rows in groups.items():
        heading = escape(group)
        body = "\n".join(strip(row, root) for row in rows)
        (destination / f"{group}.html").write_text(
            f"""<!doctype html>
<html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>fel-80 {heading}</title>
<style>
body {{ font: 16px system-ui; margin: 24px; color: #eee; background: #191919; }}
h2 {{ font-size: 16px; font-weight: 500; }}
.strip {{ display: flex; gap: 12px; overflow-x: auto; padding: 4px; }}
figure {{ flex: none; margin: 0; }}
figcaption {{ padding: 4px 0 12px; }}
a {{ color: #9bd3ff; }}
</style>
<h1>{heading}</h1>
<p>Scroll each row for its full 960 × 540 strip, from input to gate release.</p>
{body}
</html>
""",
            encoding="utf-8",
        )
    return sorted(groups)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    manifest = json.loads((args.output / "manifest.json").read_text())
    groups = write_sheets(args.output, manifest)
    print(f"FEL79 SHEETS | {len(groups)} groups | {args.output / 'sheets'}")


if __name__ == "__main__":
    main()
