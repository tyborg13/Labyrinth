#!/usr/bin/env python3
"""Compare the streamed import reader with the checked-in pre-refactor reader."""

import argparse
from collections import Counter
from pathlib import Path
import re
import struct
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
BASE = "b30eb9ff5"
ROOM_ASSETS = ("assets/art/tiles", "assets/placeholders/tiles", "assets/props")
REMAPPED_IMAGE = re.compile(r'^path="res://(.+\.ctex)"', re.MULTILINE)
SAMPLES_PER_FORMAT = 5


def cases():
    seen = set()
    groups = Counter()
    for folder in (*ROOM_ASSETS, "assets"):
        for sidecar in sorted((ROOT / folder).rglob("*.import")):
            asset = sidecar.relative_to(ROOT).as_posix().removesuffix(".import")
            if asset in seen or Path(asset).suffix not in (".png", ".webp", ".jpg"):
                continue
            match = REMAPPED_IMAGE.search(sidecar.read_text())
            if not match or not (ROOT / match[1]).is_file():
                continue
            with (ROOT / match[1]).open("rb") as payload:
                header = payload.read(56)
            if len(header) != 56:
                continue
            key = (Path(asset).suffix, header[36:40], header[48:52],
                   bool(struct.unpack_from("<I", header, 16)[0] & (3 << 22)))
            if folder in ROOM_ASSETS or groups[key] < SAMPLES_PER_FORMAT:
                seen.add(asset)
                groups[key] += 1
                yield "res://" + asset


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    output = args.output.resolve()
    if not output.is_relative_to(ROOT / ".godot"):
        parser.error("Keep the proof files under the worktree's .godot directory")
    output.mkdir(parents=True, exist_ok=False)
    legacy = output / "legacy.gd"
    legacy.write_bytes(subprocess.check_output(
        ["git", "show", f"{BASE}:scripts/room_import_image.gd"], cwd=ROOT))
    inputs = output / "imports.txt"
    inputs.write_text("\n".join(cases()) + "\n")
    command = [sys.executable, str(ROOT / "tools/godot_task_runner.py"), "--task-id", "perf-176b",
               "--stream", "--", "godot", "--headless", "--path", str(ROOT),
               "--script", "tools/perf176/decoder_check.gd", "--", str(legacy), str(inputs)]
    with (output / "decoder.log").open("w") as log:
        return subprocess.run(command, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT).returncode


if __name__ == "__main__":
    raise SystemExit(main())
